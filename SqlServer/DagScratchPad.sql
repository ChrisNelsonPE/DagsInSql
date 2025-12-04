-- Find all substitute teachers
-- Substitute 2 is in faculty and assigned to the middle school faculty
-- but this view doesn't show transitive ancestors so it does not
-- show Substitue 2 in Middle School.
SELECT * FROM [dag].[DagNodeLeaf_v] WHERE LeafName LIKE 'sub%';

-- This does show Substitue 2 in Middle School
SELECT 
    n.*
FROM [dag].[fnDagLeafAncestors]((SELECT id FROM [dag].[DagLeaf]
                                 WHERE Name = 'Substitute 2')) AS a
JOIN [dag].[DagNode] AS n on a.NodeID = n.ID;


-- Of the 16 students in the database, only 8 are in high school and none
-- of them are directly in the "High School Students" group.  This shows
-- that we read from "High School Students" through "Freshmen", etc. to
-- the individuals.
SELECT
    l.*
FROM [dag].[fnDagDescendantLeaves]((SELECT id FROM [dag].[DAGNode]
                                    WHERE name = 'High School students')) AS nl
JOIN [dag].[DagLeaf] AS l ON nl.leafid = l.id
ORDER BY Name


-- Find all students in the district (regardless of school), this reads through
-- school to find students, 16 total.
SELECT
    l.*
FROM [dag].[fnDagDescendantLeaves]((SELECT id FROM [dag].[DAGNode]
                                    WHERE name = 'Students')) AS nl
JOIN [dag].[DagLeaf] AS l ON nl.leafid = l.id
ORDER BY Name


-- Show that "Elementary School Faculty" is in both "Elementary School"
-- and "Faculty"
SELECT 
    n.*
FROM [dag].[fnDAGAncestors]((SELECT id FROM [dag].[DAGNode]
                             WHERE Name = 'elementary school faculty')) AS d
JOIN [dag].[DAGNode] AS n ON d.nodeid = n.id


-- Show all groups and subgroups with names.
SELECT * FROM [dag].[DAGEdge_v] ORDER BY ParentName;


 -- Show all descendants of Students.  With distance 0 is
 -- the Students node itself.
SELECT 
    dn.*,
    d.Distance
FROM [dag].[fnDAGDescendants]((SELECT ID FROM [dag].[DAGNode] 
                          WHERE Name = 'Students')) AS d
JOIN [dag].[DAGNode] AS dn ON dn.id = d.nodeid
ORDER BY Distance;


-- Show all ancestors of elementary students.  With distance 0 is
-- the node itself.
SELECT 
   dn.*,
   a.Distance
FROM [dag].[fnDAGAncestors]((SELECT ID FROM [dag].[DAGNode] 
                        WHERE Name = 'Elementary school students')) AS a
JOIN [dag].[DAGNode] AS dn ON dn.id = a.nodeid
ORDER BY Distance;
GO

-- Show all the nodes in the graph and their paths from root
EXEC [dag].[DagDumpDfs];
