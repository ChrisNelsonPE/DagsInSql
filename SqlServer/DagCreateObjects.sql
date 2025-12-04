-- Create the basic DAG objects in the database (tables, views, functions).
--
-- To make this script idempotent, we need to first delete the objects it
-- creates (if they already exist).
--
-- We have to drop constraints before the tables that use them.
-- These object types don't have IF EXISTS qualifiers so we need a little magic.
-- Adapted from https://stackoverflow.com/a/13186918/7685
IF (OBJECT_ID('[dag].[FK_ParentID_DagNode]', 'F') IS NOT NULL)
    ALTER TABLE [dag].[DagEdge] DROP CONSTRAINT FK_ParentID_DagNode;

IF (OBJECT_ID('[dag].[FK_ChildID_DagNode]', 'F') IS NOT NULL)
    ALTER TABLE [dag].[DagEdge] DROP CONSTRAINT FK_ChildID_DagNode;


IF (OBJECT_ID('[dag].[FK_NodeID_DagNode]', 'F') IS NOT NULL)
    ALTER TABLE [dag].[DagNodeLeaf] DROP CONSTRAINT FK_NodeID_DagNode;

IF (OBJECT_ID('[dag].[FK_LeafID_DagLeaf]', 'F') IS NOT NULL)
    ALTER TABLE [dag].[DagNodeLeaf] DROP CONSTRAINT FK_LeafID_DagLeaf;


DROP VIEW IF EXISTS [dag].[DagEdge_v];

DROP TABLE IF EXISTS [dag].[DagNode];

DROP TABLE IF EXISTS [dag].[DagEdge];

-- ========================================================================
-- Create the tables to hold DAG nodes and edges.

-- A schema to play in.
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = N'dag')
    EXEC('CREATE SCHEMA dag');
GO


-- Note we do not have a unique constraint on name since it might be
-- valid to use the same name in different DAGs (or even within the
-- same DAG).

CREATE TABLE [dag].[DagNode] (
    [ID] [int] IDENTITY(1,1) NOT NULL,
    [Name] [nvarchar](50) NOT NULL,
    [Description] [nvarchar](250) NULL,
PRIMARY KEY CLUSTERED 
(
    [ID] ASC
) WITH (STATISTICS_NORECOMPUTE = OFF,
        IGNORE_DUP_KEY = OFF,
        OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO


-- Relation between nodes and next-level nodes.
CREATE TABLE [dag].[DagEdge] (
    [ParentID] [int] NOT NULL,
    [ChildID] [int] NOT NULL,
    CONSTRAINT UC_ParentChild UNIQUE(ParentID, ChildID)
)


-- Add some constraints. 
ALTER TABLE [dag].[DagEdge]  WITH CHECK ADD 
CONSTRAINT [FK_ParentID_DagNode] FOREIGN KEY([ParentID])
REFERENCES [dag].[DagNode] ([ID])
GO

ALTER TABLE [dag].[DagEdge]  WITH CHECK ADD 
CONSTRAINT [FK_ChildID_DagNode] FOREIGN KEY([ChildID])
REFERENCES [dag].[DagNode] ([ID])
GO


-- Returns true (1) if Child is an ancestor of Parent.  That is, if 
-- adding a link from Parent to Child would cause a loop.
CREATE OR ALTER FUNCTION [dag].[fnDagIsAncestor] (
    @ParentID INT,
    @ChildID INT
)
RETURNS Bit
BEGIN
    DECLARE @Loop BIT;

    IF EXISTS (
        SELECT NodeID FROM [dag].[fnDagAncestors](@ParentID)

        INTERSECT

        SELECT NodeID FROM [dag].[fnDagDescendants](@ChildID)
    )
        SET @Loop = 1;
    ELSE
        SET @Loop = 0;

    RETURN @Loop;
END;
GO


-- A trigger to prevent loops.
CREATE TRIGGER [dag].[trPreventLoops]
ON [dag].[DagEdge]
INSTEAD OF INSERT
AS
BEGIN
    IF EXISTS (
        SELECT
            ParentID,
            ChildID
        FROM INSERTED
        WHERE ([dag].[fnDagIsAncestor](ParentID, ChildID) = 1)
    )
    BEGIN
        RAISERROR('Potential loop detected.', 1, 1) WITH NOWAIT;
        ROLLBACK TRANSACTION;
        RETURN
    END;

    INSERT [dag].[DagEdge] (ParentID, ChildID)
    SELECT ParentID, ChildID
    FROM INSERTED;
END;
GO

-- A trigger to delete edges when nodes are deleted.  If we try to do
-- ON DELETE CASCADE, SQL Server complains, "Introducing FOREIGN KEY
-- constraint 'FK_ChildID_DAGNode' on table 'DAGEdge' may cause cycles
-- or multiple cascade paths. Specify ON DELETE NO ACTION or ON UPDATE
-- NO ACTION, or modify other FOREIGN KEY constraints."
CREATE TRIGGER [dag].[trDeleteNodeHandleEdges]
ON [dag].[DagNode]
INSTEAD OF DELETE
AS
BEGIN
    DECLARE @ID INT;

    SET NOCOUNT ON;

    SELECT @ID = ID FROM DELETED

    DELETE FROM [dag].[DagEdge]
    WHERE ParentID = @ID OR ChildID = @ID;

    DELETE FROM [dag].[DagNode]
    FROM DELETED AS d
    INNER JOIN [dag].[DagNode] AS dn ON dn.ID = d.ID;
END;
GO


-- DagEdge decorated with node names
CREATE VIEW [dag].[DagEdge_v]
AS
SELECT
    p.Name AS parentName,
    c.Name AS childName,
    e.ParentID AS parentID,
    e.ChildID AS childID
FROM [dag].[DagEdge] AS e
JOIN [dag].[DagNode] AS p
    ON e.ParentID = p.ID
JOIN [dag].[DagNode] AS c
    ON e.ChildID = c.ID;

GO


-- Get immediate parents of specified node
CREATE OR ALTER FUNCTION [dag].[fnDagParents] (
    @NodeID INT
)
RETURNS @Result TABLE (
    ParentID INT
)
AS
BEGIN
    INSERT INTO @Result
    SELECT 
        ParentID 
    FROM [dag].[DagEdge]
    WHERE ChildID = @NodeID;

    RETURN;
END;
GO


-- Get immediate children of specified node
CREATE OR ALTER FUNCTION [dag].[fnDagChildren] (
    @NodeID INT
)
RETURNS @Result TABLE (
    ChildID INT
)
AS
BEGIN
    INSERT INTO @Result
    SELECT 
        ChildID
    FROM [dag].[DagEdge]
    WHERE ParentID = @NodeID;

    RETURN;
END;
GO


-- Get all ancestors (from node up to root) of specified node.
-- If there are multiple paths from a node to an ancestor,
-- Distance is the shortest distance.
CREATE OR ALTER FUNCTION [dag].[fnDagAncestors] (
    @NodeID INT
)
RETURNS @Result TABLE (
    NodeID INT,
    Distance INT
)
AS
BEGIN
    WITH tree(ParentID, ChildID, Level) AS
    (
        SELECT ParentID, ChildID, 1
        FROM [dag].[DagEdge]
        WHERE ChildID = @NodeID

        UNION ALL

        SELECT lr.ParentID, lr.ChildID, t.Level + 1
        FROM [dag].[DagEdge] AS lr
        CROSS JOIN tree AS t
        WHERE lr.ChildID = t.ParentID
    ),
    root AS (
        SELECT 
            @NodeID AS ParentID,
            @NodeID AS ChildID,
            0 AS Level
    ),
    combined AS (
        SELECT * FROM tree
        UNION
        SELECT * FROM root
    )
    INSERT INTO @Result
    SELECT
        ParentID,
        MIN(Level) AS Distance
    FROM combined
    GROUP BY ParentID;

    RETURN;
END;
GO


-- Get all descendants (from node down to leaves) of specified node.
-- If there are multiple paths from a node to a descendant,
-- Distance is the shortest distance.
CREATE OR ALTER FUNCTION [dag].[fnDagDescendants] (
    @NodeID INT
)
RETURNS @Result TABLE (
    NodeID INT,
    Distance INT
)
AS
BEGIN
    WITH tree(ParentID, ChildID, Level) AS
    (
        SELECT ParentID, ChildID, 1
        FROM [dag].[DagEdge]
        WHERE ParentID = @NodeID

        UNION ALL

        SELECT lr.ParentID, lr.ChildID, t.Level + 1
        FROM [dag].[DagEdge] AS lr
        CROSS JOIN tree AS t
        WHERE lr.ParentID = t.ChildID
    ),
    root AS (
        SELECT 
            @NodeID AS ParentID,
            @NodeID AS ChildID,
            0 AS Level
    ),
    combined AS (
        SELECT * FROM tree
        UNION
        SELECT * FROM root
    )
    INSERT INTO @Result
    SELECT
        ChildID, 
        MIN(Level) AS Distance
    FROM combined
    GROUP BY ChildID;

    RETURN;
END;
GO

-- Everything above here is generic DAG support.
-- ========================================================================
-- The rest of this file is an example of how a DAG of a specific database
-- object would be created.

IF (OBJECT_ID('[dag].[FK_LeafID_DagLeaf]', 'F') IS NOT NULL)
    ALTER TABLE [dag].[DagNodeLeaf] DROP CONSTRAINT FK_LeafID_DagLeaf;

IF (OBJECT_ID('[dag].[FK_NodeID_DagNode]', 'F') IS NOT NULL)
    ALTER TABLE [dag].[DagNodeLeaf] DROP CONSTRAINT FK_NodeID_DagNode;

DROP VIEW IF EXISTS [dag].[DagNodeLeaf_v];

DROP TABLE IF EXISTS [dag].[DagLeaf];

DROP TABLE IF EXISTS [dag].[DagNodeLeaf];


--  A leaf object. In an application, it could be anything with an ID.
CREATE TABLE [dag].[DagLeaf] (
    [ID] [int] IDENTITY(1,1) NOT NULL,
    [Name] [nvarchar](32) NULL
PRIMARY KEY CLUSTERED 
(
    [ID] ASC
) WITH (STATISTICS_NORECOMPUTE = OFF,
        IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) 
ON [PRIMARY]
) ON [PRIMARY]
GO


-- For each object (e.g., Leaf) that might be a member of a DAG, we have a 
-- specific table to hold the direct relation (Node, Member).  (Transitive
-- membership is discovered or computed via functions and views.)
CREATE TABLE [dag].[DagNodeLeaf] (
    [NodeID] [int] NOT NULL,
    [LeafID] [int] NOT NULL,
    CONSTRAINT UC_NodeLeaf UNIQUE(NodeID, LeafID)
)


-- NOTE: for the Node/Leaf relation, we can use ON DELETE CASCADE
-- (which we cannot do for internal Node/Node links).  First, 
-- because the two FKs refer to different tables, SQL Server doesn't
-- worry about a cycle.  Second, because we don't need to do anything
-- to a third table if a node is removed.  The leaf membership is 
-- lost so the leaf is an orphan but we couldn't make a trigger
-- smart enough to reparent leaves so the best we can do if a node
-- or a leaf is removed is to remove the link.


-- Add some constraints. 
ALTER TABLE [dag].[DagNodeLeaf]  WITH CHECK ADD 
CONSTRAINT [FK_NodeID_DagNode] FOREIGN KEY([NodeID])
REFERENCES [dag].[DagNode] ([ID]) ON DELETE CASCADE
GO

ALTER TABLE [dag].[DagNodeLeaf] CHECK 
CONSTRAINT [FK_NodeID_DAGNode]
GO


ALTER TABLE [dag].[DagNodeLeaf]  WITH CHECK ADD 
CONSTRAINT [FK_LeafID_DagLeaf] FOREIGN KEY([LeafID])
REFERENCES [dag].[DagLeaf] ([ID]) ON DELETE CASCADE
GO

ALTER TABLE [dag].[DagNodeLeaf] CHECK 
CONSTRAINT [FK_LeafID_DagLeaf]
GO


-- Get leaves that are direct or transitive descendants of a node.
-- NOTE: This leverages fnDagDescendants() for the ugly recursive
-- query.
CREATE OR ALTER FUNCTION [dag].[fnDagDescendantLeaves] (
    @NodeID INT
)
RETURNS @Result TABLE (
    LeafID INT
)
AS
BEGIN
    WITH Nodes AS (
        SELECT
            NodeID
        FROM [dag].[fnDagDescendants](@NodeID)
    )
    INSERT INTO @Result
    SELECT DISTINCT
        LeafID
    FROM [dag].[DagNodeLeaf] AS nl
    JOIN Nodes AS n
        ON (n.NodeID = nl.NodeID);

    RETURN;
END;
GO

-- DAGNodeLeaf "decorated" with the names of the nodes and leaves
-- for easier debugging.
CREATE OR ALTER VIEW [dag].[DagNodeLeaf_v]
AS
SELECT
    n.Name AS NodeName,
    l.Name AS LeafName,
    n.ID AS NodeID,
    l.ID AS LeafID
FROM [dag].[DagNodeLeaf] AS nl
JOIN [dag].[DagNode] AS n
   ON (n.ID = nl.NodeID)
JOIN [dag].[DagLeaf] AS l
   ON (l.ID = nl.LeafID);
GO

-- A "print" function for the DAGs.  Generated by ChatGPT.
CREATE OR ALTER PROCEDURE dag.DagDumpDfs
AS
BEGIN
    SET NOCOUNT ON;

    WITH Roots AS (
        -- Roots = nodes with no parents
        SELECT
            n.ID,
            n.Name,
            CAST(
                RIGHT('000000' + CAST(n.ID AS varchar(6)), 6)
                AS varchar(MAX)
            ) AS Path,
            0 AS Depth
        FROM dag.DagNode AS n
        WHERE NOT EXISTS (
            SELECT 1
            FROM dag.DagEdge AS e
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

        -- Go to children, extending the path
        SELECT
            c.ID,
            c.Name,
            d.Path + '.' +
                RIGHT('000000' + CAST(c.ID AS varchar(6)), 6) AS Path,
            d.Depth + 1 AS Depth
        FROM DFS AS d
        JOIN dag.DagEdge AS e
            ON e.ParentID = d.ID
        JOIN dag.DagNode AS c
            ON c.ID = e.ChildID
    )
    SELECT
        REPLICATE('  ', Depth) + Name AS NodeLabel,
        ID,
        Depth,
        Path
    FROM DFS
    ORDER BY Path;   -- DFS order
END;
GO

