# The Basic DAG

Traditionally, a DAG has two parts:
 * nodes
 * directed edges

Any node may have zero or more incoming and outgoing edges, and we can
move around the graph by moving along an edge that goes from one node to
another.

 * Our "node" has an ID, name, and description.
 * Our "edge" is a pair of node IDs, parent and child, indicating the
  direction of the edge.

In graph theory, a node with only one edge connected to it is
a "leaf."  When building applications based on DAGs, it is useful to 
have node and leaf be distinct entities.

 * Our "leaf" has an ID and a name.

To implement `node`, `edge` and `leaf`, we have several tables.

Two tables support a generic DAG implementation:
 * `DagNode` - Each row is a node in the DAG with its attributes.
 * `DagEdge` - Each row is an edge in the DAG, a pair of IDs from `DAGNode`:  (`parent`, `child`).

One view "decorates" the underlying relation of the same name for easier 
debugging.
 * `DagEdge_v` - IDs and names
 
# Handling Leaves

Two tables support  an example implementation of "leaves."
 * `DagLeaf` - Each row is a leaf node in the DAG.
 * `DagNodeLeaf` - Each row is an edge from a `DagNode` to a `DagLeaf`.

One view "decorates" the underlying relation of the same name for easier 
debugging.
 * `DagNodeLeaf_v` - IDs and names

# Encapsulating Complexity

Querying the graph is complex so we want to encapsulate the logic in 
functions which take a node ID and return the IDs of all the nodes or
leaves with a certain relationsihp to the input node.

 * `fnDAGParents()` - the immediate parents of a node
 * `fnDAGChildren()` - the immediate children of a node
 * `fnDAGAncestors()` - all the ancestors of a node
 * `fnDAGDescendants()` - all the descendants of a node
 * `fnDAGDescendantLeaves()` - all the leaves accesible from a node

These might be implemented in an application library but SQL Server
has table-valued functions which can implement them directly.
