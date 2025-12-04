-- Translated from SQL Server by ChatGPT and lightly reviewed.
-- Likely illustrative but perhaps not ready for production.

-- Find all substitute teachers
-- (simple view: same semantics as original)
SELECT *
FROM DagNodeLeaf_v
WHERE LeafName LIKE 'Sub%';


-- Show all ancestors of a given leaf ("Substitute 2")
-- Replacement for: fnDagLeafAncestors(@LeafID)
-- Logic: ancestors of any node that the leaf is attached to
SELECT DISTINCT
    n.*
FROM DagAncestors_v AS a
JOIN DagNodeLeaf   AS nl ON a.RootID = nl.NodeID
JOIN DagNode       AS n  ON a.NodeID = n.ID
WHERE nl.LeafID = (
    SELECT ID FROM DagLeaf
    WHERE Name = 'Substitute 2'
);


-- Of the 16 students, only 8 are in high school (via Freshmen/Soph/Jr/Sr)
-- Replacement for: fnDagDescendantLeaves(@HighSchoolStudentsNodeID)
SELECT
    l.*
FROM DagDescendantLeaves_v AS nl
JOIN DagLeaf              AS l ON nl.LeafID = l.ID
WHERE nl.NodeID = (
    SELECT ID
    FROM DagNode
    WHERE Name = 'High school students'
)
ORDER BY l.Name;


-- Find all students in the district (all schools, 16 total)
-- Replacement for: fnDagDescendantLeaves(@StudentsNodeID)
SELECT
    l.*
FROM DagDescendantLeaves_v AS nl
JOIN DagLeaf              AS l ON nl.LeafID = l.ID
WHERE nl.NodeID = (
    SELECT ID
    FROM DagNode
    WHERE Name = 'Students'
)
ORDER BY l.Name;


-- Show that "Elementary School Faculty" is in both "Elementary School" and "Faculty"
-- Replacement for: fnDagAncestors(@ElemSchoolFacultyNodeID)
SELECT
    n.*
FROM DagAncestors_v AS a
JOIN DagNode       AS n ON n.ID = a.NodeID
WHERE a.RootID = (
    SELECT ID
    FROM DagNode
    WHERE Name = 'Elementary school faculty'
);


-- Show all groups and subgroups with names
SELECT *
FROM DagEdge_v
ORDER BY parentName;


-- Show all descendants of Students (including Students itself at distance 0)
-- Replacement for: fnDagDescendants(@StudentsNodeID)
SELECT
    dn.*,
    d.Distance
FROM DagDescendants_v AS d
JOIN DagNode          AS dn ON dn.ID = d.NodeID
WHERE d.RootID = (
    SELECT ID
    FROM DagNode
    WHERE Name = 'Students'
)
ORDER BY d.Distance;


-- Show all ancestors of elementary students (including the node itself at distance 0)
-- Replacement for: fnDagAncestors(@ElementaryStudentsNodeID)
SELECT
    dn.*,
    a.Distance
FROM DagAncestors_v AS a
JOIN DagNode        AS dn ON dn.ID = a.NodeID
WHERE a.RootID = (
    SELECT ID
    FROM DagNode
    WHERE Name = 'Elementary school students'
)
ORDER BY a.Distance;


-- Show all the nodes in the graph and their paths from root
-- Replacement for: EXEC [dag].[DagDumpDfs];
CALL DagDumpDfs();
