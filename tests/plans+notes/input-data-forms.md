# Input data forms

This note lists the ways a Gherkin test can describe OSM input data. The
methods come from the behavior-driven tests in Nominatim and OSRM, and from
the OPL and OSM XML formats. Each method is checked against the OSM data
model:

- Tags are an unlimited set of `key=value` pairs for each element. Each key
  is unique within the element.
- A way has an ordered list of node IDs.
- A relation has an ordered list of members. Each member has a type (node,
  way, or relation), an ID, and a role.

Sources:

- Nominatim at commit `29c18d6a1733ec5c890256d19981ff099c002642`, under
  `test/bdd/`.
- OSRM at commit `3954c37043fd3620f7282adcccfc621afecea829`, under
  `features/`.
- The OPL field letters from libosmium's
  `include/osmium/io/detail/opl_parser_functions.hpp`.

## Methods

| Method | Representation in Gherkin | Fit to the OSM data model | Advantages | Disadvantages |
|---|---|---|---|---|
| Table grid | A Gherkin table where each cell is one position. A label in a cell is a node ID. Steps can set the cell size and origin. Used by Nominatim. | Fits. Sets node coordinates. | Labels can be any length. A cell could hold several labels, which would allow coincident nodes. | Table borders crowd the picture. It shows where points sit but not the lines between them. |
| ASCII drawing | A doc string where each letter or digit is a point. Other characters are decoration. Two characters across equal one cell. Steps can set the cell size and origin. Used by OSRM. | Fits. Sets node coordinates. Letters need a mapping to node IDs. | The most readable picture. Drawn lines show the shape of ways. | Single-character labels limit a test to 36 points. Two nodes can't share a position. Nothing checks the drawn lines against the data. Large shapes, such as multipolygons, grow fast. |
| Coordinate table | A Gherkin table with one row per node, giving its name, longitude, and latitude. Used by OSRM as a fallback. | Fits. Sets node coordinates. | Exact positions. Allows coincident nodes and any number of nodes. | No picture. The reader has to work out spatial relations from numbers. |
| Inline coordinates | Coordinates written in the element data: `x` and `y` fields in OPL, or `lat` and `lon` attributes in OSM XML. Supported by Nominatim's OPL loader. | Fits. Sets node coordinates. | Exact positions with no separate placement step. Allows coincident nodes. | No picture. Adds two numbers to every node. |
| Coordinates or WKT in a geometry cell | A `geometry` cell that holds a longitude and latitude, such as `7.1 51.2`, or WKT, such as `POINT(7.1 51.2)`. WKT ("well-known text") is a standard text format for geometry. Used by Nominatim's `places` step. | Fits for a single node. A WKT line or polygon doesn't fit, because it gives an element a shape directly instead of building it from nodes. | One row can skip the grid. Exact positions. | No picture. A WKT line or polygon has no node IDs. |
| Random placement | Nodes that no other method places get random coordinates. Used by Nominatim's OPL loader. | Fits. Sets node coordinates. | The test needs no placement at all when position doesn't matter. | Positions change from run to run. A test that depends on position by mistake can pass or fail at random. |
| Automatic layout | The framework builds each table row as a way with a fixed shape and spaces the ways apart. OSRM builds five nodes per way along one line. Used by OSRM's routability steps. | Fits. Creates nodes with coordinates and ways with node lists. | The test needs no placement at all when shape doesn't matter. The ways can't interact by accident. | The shape is fixed. The framework assigns node IDs that the test never writes. |
| Geometry from point lists | A `geometry` column that lists grid points. One point makes a point, `7, 8` makes a line, and `(1,2,3,4,1)` makes a closed ring. Grid labels are node IDs. Used by Nominatim. | Fits for ways, where the list is the way's node list. Doesn't fit for relations. Nominatim gives relation `R1` a ring directly, but an OSM relation gets its shape from its member ways. | The shape reads directly against the grid. Every node ID appears in the test. | Relies on a separate method to place the nodes, and takes on that method's disadvantages. |
| Way named by its nodes | A way is written as its node names joined together, such as `icde`. The name is both its node list and its identity. Used by OSRM. | Partial fit. The node list fits. Using the node list as the way's identity replaces the way ID. | Needs no way IDs. Output that names ways reads directly against the drawing. | Two ways with the same nodes can't be told apart. Overpass tests often need explicit way IDs, as in `way(123)`. |
| Relation table with role columns | A Gherkin table where each column header names a member type and role, such as `way:outer`. A cell holds a comma-separated list of member names. Used by OSRM. | Doesn't fit. It groups members by role, but OSM members form one ordered list. The member-list form below fits instead. | Readable. Roles appear once, in the header. | Members are added column by column, so roles can't interleave, such as outer, inner, outer. Overpass output shows member order. |
| Member list in one cell | A `members` cell with an ordered list such as `W1:outer, W2:inner, N3`, or a `nodes` cell with an ordered list of node IDs. Used by Nominatim. | Fits. Each member has a type, an ID, and an optional role, in order. | Keeps member order. Handles any number of members and roles. | Long relations make wide cells. |
| Tags as columns | A Gherkin table with one row per element and one column per tag key. An empty cell means the tag is absent. Used by both projects. | Partial fit. Each column is a key. Column names such as `nodes` or `id` are reserved, so a tag with that key can't be written. | Easy to read. Cells can refer to drawn or grid points. | Needs a column for each tag key, which doesn't suit open-ended OSM tags. An empty cell can't mean an empty value. |
| Default tags and special values | Every element gets default tags unless the test overrides them. The value `(nil)` removes a tag, and `""` sets an empty value. Used by OSRM, which gives every way `highway=primary`. | Fits. Defaults and special values add or remove pairs in the tag set. | Tests stay short when most elements share a tag. Tells an absent tag apart from an empty value. | Default tags are hidden from the reader. In Overpass, they would appear in output and match tag filters. |
| Tag list in one cell | A single cell that holds all of an element's tags as a list of pairs. Recast from Nominatim's `name` cell, which holds a dictionary literal such as `'name': 'A', 'ref': 'B'`. | Fits once recast. Nominatim's prefixed headers, such as `name+ref` and `addr+street`, model Nominatim's own `place` table, not OSM tags. | Handles any number of tags with no reserved names. | Commas, `=`, and `\|` in tag values need an escape rule. |
| Generated tags | The framework adds tags the test didn't write. OSRM adds `name=<letter>` to drawn nodes and `name=<node sequence>` to ways. Nominatim adds a random `name` in `the named places`. | Fits. Adds pairs to the tag set. | Gives elements readable names without extra typing. | Hidden from the reader. In Overpass, the tags would appear in output and match tag filters. |
| Tags and IDs for drawn nodes | A Gherkin table with a `node` column naming a drawn label, an optional `id` column, and tag columns. Used by OSRM's `the nodes` step. | Fits for IDs. Tags have the same reserved-name issue as tags as columns. | Gives drawn nodes explicit IDs, which links names to the IDs in output. | Adds a second table for data the drawing can't hold. |
| Fixed metadata | Every element gets the same user, user ID, and timestamp from the framework's settings. Used by OSRM. | Fits. Sets element metadata. | Tests that don't care about metadata never mention it. | Gives no way to vary metadata per element. OSRM hasn't been searched for a step that does. |
| Changes as later steps | A later step changes the data. OSRM's `node "x" is removed from OSM data` drops the node. Nominatim's `updating osm data` loads a second block of OPL, where `dD` marks a deletion, as in `n34 v2 dD`. | Nominatim's form fits, because it adds new versions and deletions. OSRM's doesn't fit. It erases the node with no deleted version. | The order of steps shows the order of changes. | History spreads over several steps instead of one place. |
| OPL in a table | A Gherkin table with one column per OPL field, such as `id`, `version`, `user`, `tags`, `nodes`, and `members`. A test includes only the columns it needs. | Fits. Tags and members each sit in one cell, so no tag key is reserved. | Named columns are clearer than OPL's letters. Missing columns get defaults. Handles any tags, metadata, and history, with one row per version. The `nodes` and `members` cells can refer to drawn names. | Long tag or member lists make wide rows. Commas, `=`, and `\|` in tag values need an escape rule. |
| OPL | A doc string with one element per line. A way lists its nodes after `N`, and a relation lists its members as `type+id@role` after `M`. Used by Nominatim. | Fits. | Expresses everything, including metadata, deleted elements, exact coordinates, and history. The most compact form. | Dense and hard to read at a glance. The single-letter prefixes need learning. |
| OSM XML | A doc string with `<node>`, `<way>`, and `<relation>` elements. A way lists its nodes as `<nd>` elements, and a relation lists `<member>` elements. The framework adds the `<osm>` wrapper. | Fits. | Expresses everything OPL does. Overpass reads it directly, so no conversion is needed. Overpass developers know it. | Takes many lines. A way with three nodes and two tags takes seven lines instead of one. Shows no geometry. |

## Open questions

- How names in drawings map to the numeric IDs that Overpass shows in
  output.
- Whether implicit IDs need a reserved range so they can't collide with
  explicit IDs.
- Whether one naming convention should hold across drawings, element
  tables, and output checks.
- Which attributes Overpass requires when it loads data. That decides which
  defaults the framework must fill in.
