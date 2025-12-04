-- =========================================================
-- DAG core tables + view replacements for TVFs (MySQL 8+)
-- =========================================================
-- Translated from SQL Server by ChatGPT and lightly reviewed.
-- Likely illustrative but perhaps not ready for production.

-- Use your target database first, e.g.:
--   CREATE DATABASE IF NOT EXISTS dag;
--   USE dag;

-- 1. Drop existing views/tables in dependency order
-- ---------------------------------------------------------

SET FOREIGN_KEY_CHECKS = 0;

DROP VIEW IF EXISTS DagDescendantLeaves_v;
DROP VIEW IF EXISTS DagDescendants_v;
DROP VIEW IF EXISTS DagAncestors_v;
DROP VIEW IF EXISTS DagChildren_v;
DROP VIEW IF EXISTS DagParents_v;
DROP VIEW IF EXISTS DagNodeLeaf_v;
DROP VIEW IF EXISTS DagEdge_v;

DROP TABLE IF EXISTS DagNodeLeaf;
DROP TABLE IF EXISTS DagLeaf;
DROP TABLE IF EXISTS DagEdge;
DROP TABLE IF EXISTS DagNode;

SET FOREIGN_KEY_CHECKS = 1;

-- 2. Core tables
-- ---------------------------------------------------------

CREATE TABLE DagNode (
    ID          INT AUTO_INCREMENT PRIMARY KEY,
    Name        VARCHAR(50)  NOT NULL,
    Description VARCHAR(250) NULL
) ENGINE = InnoDB;

CREATE TABLE DagEdge (
    ParentID INT NOT NULL,
    ChildID  INT NOT NULL,
    CONSTRAINT PK_DagEdge PRIMARY KEY (ParentID, ChildID),
    CONSTRAINT FK_DagEdge_Parent FOREIGN KEY (ParentID) REFERENCES DagNode(ID),
    CONSTRAINT FK_DagEdge_Child  FOREIGN KEY (ChildID)  REFERENCES DagNode(ID)
) ENGINE = InnoDB;

-- Optional leaf / membership tables, matching the SQL Server script
CREATE TABLE DagLeaf (
    ID   INT AUTO_INCREMENT PRIMARY KEY,
    Name VARCHAR(32) NULL
) ENGINE = InnoDB;

CREATE TABLE DagNodeLeaf (
    NodeID INT NOT NULL,
    LeafID INT NOT NULL,
    CONSTRAINT PK_DagNodeLeaf PRIMARY KEY (NodeID, LeafID),
    CONSTRAINT FK_DagNodeLeaf_Node FOREIGN KEY (NodeID) REFERENCES DagNode(ID) ON DELETE CASCADE,
    CONSTRAINT FK_DagNodeLeaf_Leaf FOREIGN KEY (LeafID) REFERENCES DagLeaf(ID)   ON DELETE CASCADE
) ENGINE = InnoDB;

-- 3. Simple helper views (non-TVF)
-- ---------------------------------------------------------

-- DagEdge with names
CREATE OR REPLACE VIEW DagEdge_v AS
SELECT
    p.Name  AS parentName,
    c.Name  AS childName,
    e.ParentID AS parentID,
    e.ChildID AS childID
FROM DagEdge AS e
JOIN DagNode AS p ON e.ParentID = p.ID
JOIN DagNode AS c ON e.ChildID = c.ID;

-- Node/leaf membership with names
CREATE OR REPLACE VIEW DagNodeLeaf_v AS
SELECT
    n.Name AS NodeName,
    l.Name AS LeafName,
    nl.NodeID,
    nl.LeafID
FROM DagNodeLeaf AS nl
JOIN DagNode AS n ON n.ID = nl.NodeID
JOIN DagLeaf AS l ON l.ID = nl.LeafID;

-- 4. View replacements for the original table-valued functions
-- ---------------------------------------------------------
-- Usage pattern:
--   SELECT ParentID FROM DagParents_v   WHERE ChildID  = ?;  -- fnDagParents(@NodeID)
--   SELECT ChildID  FROM DagChildren_v  WHERE ParentID = ?;  -- fnDagChildren(@NodeID)
--   SELECT NodeID, Distance FROM DagAncestors_v   WHERE RootID = ?; -- fnDagAncestors(@NodeID)
--   SELECT NodeID, Distance FROM DagDescendants_v WHERE RootID = ?; -- fnDagDescendants(@NodeID)
--   SELECT LeafID FROM DagDescendantLeaves_v WHERE NodeID = ?;      -- fnDagDescendantLeaves(@NodeID)

-- Immediate parents of each node (fnDagParents)
CREATE OR REPLACE VIEW DagParents_v AS
SELECT
    ChildID,
    ParentID
FROM DagEdge;

-- Immediate children of each node (fnDagChildren)
CREATE OR REPLACE VIEW DagChildren_v AS
SELECT
    ParentID,
    ChildID
FROM DagEdge;

-- All ancestors (including self) for every node (fnDagAncestors)
CREATE OR REPLACE VIEW DagAncestors_v AS
WITH RECURSIVE tree AS (
    -- Direct parent relationships: child -> parent (distance 1)
    SELECT
        e.ChildID  AS RootID,
        e.ParentID AS NodeID,
        1          AS Distance
    FROM DagEdge AS e

    UNION ALL

    -- Climb upwards: parent of current ancestor
    SELECT
        t.RootID,
        e.ParentID AS NodeID,
        t.Distance + 1 AS Distance
    FROM DagEdge AS e
    JOIN tree AS t
      ON e.ChildID = t.NodeID
),
self_nodes AS (
    -- Each node is its own ancestor (distance 0)
    SELECT
        n.ID AS RootID,
        n.ID AS NodeID,
        0    AS Distance
    FROM DagNode AS n
),
combined AS (
    SELECT * FROM tree
    UNION ALL
    SELECT * FROM self_nodes
)
SELECT
    RootID,          -- original @NodeID
    NodeID,          -- ancestor
    MIN(Distance) AS Distance
FROM combined
GROUP BY RootID, NodeID;

-- All descendants (including self) for every node (fnDagDescendants)
CREATE OR REPLACE VIEW DagDescendants_v AS
WITH RECURSIVE tree AS (
    -- Direct child relationships: parent -> child (distance 1)
    SELECT
        e.ParentID AS RootID,
        e.ChildID  AS NodeID,
        1          AS Distance
    FROM DagEdge AS e

    UNION ALL

    -- Go downwards: children of each descendant
    SELECT
        t.RootID,
        e.ChildID AS NodeID,
        t.Distance + 1 AS Distance
    FROM DagEdge AS e
    JOIN tree AS t
      ON e.ParentID = t.NodeID
),
self_nodes AS (
    -- Each node is its own descendant (distance 0)
    SELECT
        n.ID AS RootID,
        n.ID AS NodeID,
        0    AS Distance
    FROM DagNode AS n
),
combined AS (
    SELECT * FROM tree
    UNION ALL
    SELECT * FROM self_nodes
)
SELECT
    RootID,          -- original @NodeID
    NodeID,          -- descendant
    MIN(Distance) AS Distance
FROM combined
GROUP BY RootID, NodeID;

-- All leaf members that are descendants of a node (fnDagDescendantLeaves)
CREATE OR REPLACE VIEW DagDescendantLeaves_v AS
SELECT DISTINCT
    d.RootID AS NodeID,
    nl.LeafID
FROM DagDescendants_v AS d
JOIN DagNodeLeaf    AS nl
  ON nl.NodeID = d.NodeID;


DROP PROCEDURE IF EXISTS DagDumpDfs;
DELIMITER $$

CREATE PROCEDURE DagDumpDfs()
BEGIN
    WITH RECURSIVE Roots AS (
        -- Roots = nodes that have no parent
        SELECT
            n.ID,
            n.Name,
            CAST(LPAD(n.ID, 6, '0') AS CHAR(255)) AS Path,
            0 AS Depth
        FROM DagNode AS n
        WHERE NOT EXISTS (
            SELECT 1
            FROM DagEdge AS e
            WHERE e.ChildID = n.ID
        )
    ),
    DFS AS (
        -- Start at each root
        SELECT
            r.ID,
            r.Name,
            r.Path,
            r.Depth
        FROM Roots AS r

        UNION ALL

        -- Depth-first walk down to children, extending the path
        SELECT
            c.ID,
            c.Name,
            CONCAT(d.Path, '.', LPAD(c.ID, 6, '0')) AS Path,
            d.Depth + 1 AS Depth
        FROM DFS AS d
        JOIN DagEdge AS e ON e.ParentID = d.ID
        JOIN DagNode AS c ON c.ID = e.ChildID
    )
    SELECT
        CONCAT(REPEAT('  ', Depth), Name) AS NodeLabel,
        ID,
        Depth,
        Path
    FROM DFS
    ORDER BY Path;  -- DFS order
END$$

DELIMITER ;
