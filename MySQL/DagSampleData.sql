-- Use your database
-- USE your_database_name;

-- =========================
-- Sample data for DAG demo
-- =========================
-- Translated from SQL Server by ChatGPT and lightly reviewed.
-- Likely illustrative but perhaps not ready for production.

-- Nodes
INSERT INTO DagNode 
    (Name, Description)
VALUES
    ('Elementary school', 'The lowest grade levels'),
    ('Elementary school faculty', 'Teachers in elementary school'),
    ('Elementary school staff', 'Janitors, etc. in elementary school'),
    ('Elementary school students', 'Students in elementary school'),
    ('Freshmen', 'First year high school students'),
    ('High school', 'Grades 9-12'),
    ('High school faculty', 'Teachers in high school'),
    ('High school staff', 'Janitors, etc. in high school'),
    ('High school students', 'Students in high school'),
    ('Juniors', 'Third year high school students'),
    ('Middle school', 'Sometimes called "Junior High"'),
    ('Middle school faculty', 'Teachers in middle school'),
    ('Middle school staff', 'Janitors, etc. in middle school'),
    ('Middle school students', 'Students in middle school'),
    ('Seniors', 'Fourth year high school students'),
    ('Sophomores', 'Second year high school students'),
    ('Faculty', 'Teachers in all schools'),
    ('Staff', 'Staff in all schools'),
    ('Students', 'Students in all schools'),
    ('Young Students', 'Non-HS students');

-- Edges
INSERT INTO DagEdge
    (ParentID, ChildID)
VALUES
    -- Top level groups in each school: faculty, staff, and students
    ((SELECT ID FROM DagNode WHERE Name = 'Elementary school'),
     (SELECT ID FROM DagNode WHERE Name = 'Elementary school faculty')),
    ((SELECT ID FROM DagNode WHERE Name = 'Elementary school'),
     (SELECT ID FROM DagNode WHERE Name = 'Elementary school staff')),
    ((SELECT ID FROM DagNode WHERE Name = 'Elementary school'),
     (SELECT ID FROM DagNode WHERE Name = 'Elementary school students')),

    ((SELECT ID FROM DagNode WHERE Name = 'Middle school'),
     (SELECT ID FROM DagNode WHERE Name = 'Middle school faculty')),
    ((SELECT ID FROM DagNode WHERE Name = 'Middle school'),
     (SELECT ID FROM DagNode WHERE Name = 'Middle school staff')),
    ((SELECT ID FROM DagNode WHERE Name = 'Middle school'),
     (SELECT ID FROM DagNode WHERE Name = 'Middle school students')),

    ((SELECT ID FROM DagNode WHERE Name = 'High school'),
     (SELECT ID FROM DagNode WHERE Name = 'High school faculty')),
    ((SELECT ID FROM DagNode WHERE Name = 'High school'),
     (SELECT ID FROM DagNode WHERE Name = 'High school staff')),
    ((SELECT ID FROM DagNode WHERE Name = 'High school'),
     (SELECT ID FROM DagNode WHERE Name = 'High school students')),

    -- Groups across all schools
    ((SELECT ID FROM DagNode WHERE Name = 'Faculty'),
     (SELECT ID FROM DagNode WHERE Name = 'Elementary school faculty')),
    ((SELECT ID FROM DagNode WHERE Name = 'Faculty'),
     (SELECT ID FROM DagNode WHERE Name = 'Middle school faculty')),
    ((SELECT ID FROM DagNode WHERE Name = 'Faculty'),
     (SELECT ID FROM DagNode WHERE Name = 'High school faculty')),

    ((SELECT ID FROM DagNode WHERE Name = 'Staff'),
     (SELECT ID FROM DagNode WHERE Name = 'Elementary school staff')),
    ((SELECT ID FROM DagNode WHERE Name = 'Staff'),
     (SELECT ID FROM DagNode WHERE Name = 'Middle school staff')),
    ((SELECT ID FROM DagNode WHERE Name = 'Staff'),
     (SELECT ID FROM DagNode WHERE Name = 'High school staff')),

    ((SELECT ID FROM DagNode WHERE Name = 'Students'),
     (SELECT ID FROM DagNode WHERE Name = 'Elementary school students')),
    ((SELECT ID FROM DagNode WHERE Name = 'Students'),
     (SELECT ID FROM DagNode WHERE Name = 'Middle school students')),
    ((SELECT ID FROM DagNode WHERE Name = 'Students'),
     (SELECT ID FROM DagNode WHERE Name = 'High school students')),

    -- An additional group to create multiple paths
    ((SELECT ID FROM DagNode WHERE Name = 'Young Students'),
     (SELECT ID FROM DagNode WHERE Name = 'Elementary school students')),
    ((SELECT ID FROM DagNode WHERE Name = 'Young Students'),
     (SELECT ID FROM DagNode WHERE Name = 'Middle school students')),
    ((SELECT ID FROM DagNode WHERE Name = 'Students'),
     (SELECT ID FROM DagNode WHERE Name = 'Young Students')),

    -- Four classes in high school
    ((SELECT ID FROM DagNode WHERE Name = 'High school students'),
     (SELECT ID FROM DagNode WHERE Name = 'Freshmen')),
    ((SELECT ID FROM DagNode WHERE Name = 'High school students'),
     (SELECT ID FROM DagNode WHERE Name = 'Sophomores')),
    ((SELECT ID FROM DagNode WHERE Name = 'High school students'),
     (SELECT ID FROM DagNode WHERE Name = 'Juniors')),
    ((SELECT ID FROM DagNode WHERE Name = 'High school students'),
     (SELECT ID FROM DagNode WHERE Name = 'Seniors'));

-- Leaves
INSERT INTO DagLeaf 
    (Name)
VALUES
    ('Faculty 1'),
    ('Faculty 2'),
    ('Faculty 3'),
    ('Faculty 4'),
    ('Faculty 5'),
    ('Faculty 6'),
    ('Faculty 7'),
    ('Faculty 8'),

    ('Substitute 1'),
    ('Substitute 2'),
    ('Substitute 3'),
    ('Substitute 4'),

    ('Staff 1'),
    ('Staff 2'),
    ('Staff 3'),
    ('Staff 4'),
    ('Staff 5'),
    ('Staff 6'),
    ('Staff 7'),
    ('Staff 8'),

    ('Student 1'),
    ('Student 2'),
    ('Student 3'),
    ('Student 4'),
    ('Student 5'),
    ('Student 6'),
    ('Student 7'),
    ('Student 8'),
    ('Student 9'),
    ('Student 10'),
    ('Student 11'),
    ('Student 12'),
    ('Student 13'),
    ('Student 14'),
    ('Student 15'),
    ('Student 16');

-- Node/Leaf membership
INSERT INTO DagNodeLeaf
    (NodeID, LeafID)
VALUES
    ((SELECT ID FROM DagNode WHERE Name = 'Elementary school students'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 1')),
    ((SELECT ID FROM DagNode WHERE Name = 'Elementary school students'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 2')),
    ((SELECT ID FROM DagNode WHERE Name = 'Elementary school students'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 3')),
    ((SELECT ID FROM DagNode WHERE Name = 'Elementary school students'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 4')),
    ((SELECT ID FROM DagNode WHERE Name = 'Middle school students'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 5')),
    ((SELECT ID FROM DagNode WHERE Name = 'Middle school students'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 6')),
    ((SELECT ID FROM DagNode WHERE Name = 'Middle school students'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 7')),
    ((SELECT ID FROM DagNode WHERE Name = 'Middle school students'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 8')),

    ((SELECT ID FROM DagNode WHERE Name = 'Freshmen'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 9')),
    ((SELECT ID FROM DagNode WHERE Name = 'Freshmen'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 10')),
    ((SELECT ID FROM DagNode WHERE Name = 'Freshmen'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 11')),

    ((SELECT ID FROM DagNode WHERE Name = 'Sophomores'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 12')),
    ((SELECT ID FROM DagNode WHERE Name = 'Sophomores'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 13')),
    ((SELECT ID FROM DagNode WHERE Name = 'Juniors'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 14')),
    ((SELECT ID FROM DagNode WHERE Name = 'Juniors'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 15')),
    ((SELECT ID FROM DagNode WHERE Name = 'Seniors'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Student 16')),

    ((SELECT ID FROM DagNode WHERE Name = 'Elementary school faculty'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Faculty 1')),
    ((SELECT ID FROM DagNode WHERE Name = 'Elementary school faculty'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Faculty 2')),
    ((SELECT ID FROM DagNode WHERE Name = 'Elementary school faculty'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Faculty 3')),

    ((SELECT ID FROM DagNode WHERE Name = 'Middle school faculty'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Faculty 4')),
    ((SELECT ID FROM DagNode WHERE Name = 'Middle school faculty'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Faculty 5')),
    ((SELECT ID FROM DagNode WHERE Name = 'Middle school faculty'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Faculty 6')),

    ((SELECT ID FROM DagNode WHERE Name = 'High school faculty'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Faculty 7')),
    ((SELECT ID FROM DagNode WHERE Name = 'High school faculty'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Faculty 8')),

    -- Substitute teachers aren't attached to a specific school
    ((SELECT ID FROM DagNode WHERE Name = 'Faculty'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Substitute 1')),
    ((SELECT ID FROM DagNode WHERE Name = 'Faculty'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Substitute 2')),
    ((SELECT ID FROM DagNode WHERE Name = 'Faculty'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Substitute 3')),

    -- But Substitute 2 is currently at the middle school
    -- NOTE: This creates a second parent for Substitute 2
    ((SELECT ID FROM DagNode WHERE Name = 'Middle school faculty'),
     (SELECT ID FROM DagLeaf WHERE Name = 'Substitute 2'));
