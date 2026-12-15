# Output data checks

This note lists the ways a Gherkin test can state the expected output of an
Overpass query. The table covers only how expected output is written in a
test. Other aspects of output checking are in the notes after the table.

Overpass writes output in five formats: XML, JSON, CSV, custom, and popup.
XML is the canonical format, and JSON is a close transformation of it. Each
`out` statement has a mode that decides which parts of an element appear:

| Mode | Parts shown |
|---|---|
| `ids` | ID |
| `skel` | ID, coordinates, way nodes, relation members |
| `tags` | ID, tags |
| `body` | ID, coordinates, way nodes, relation members, tags |
| `meta` | everything in `body`, plus version and metadata |
| `count` | ID, count |

A geometry setting adds to the mode. Full geometry (`geom`) adds geometry
and bounds, `bb` adds bounds, and `center` adds a center point. The `noids`
option removes the ID. These come from `src/overpass_api/statements/print.cc`.

Areas and derived elements, such as the results of `make` and `count`, are
written by the same code. Each has a type name, an ID, optional geometry,
and tags. They have no metadata and no node or member lists. Areas never
have geometry. See `Output_XML::print_item()` for `Derived_Skeleton` in
`src/overpass_api/output_formats/output_xml.cc`.

Sources:

- Overpass source files named in this note, under `src/overpass_api/`.
- Nominatim at commit `29c18d6a1733ec5c890256d19981ff099c002642`, under
  `test/bdd/`.
- OSRM at commit `3954c37043fd3620f7282adcccfc621afecea829`, under
  `features/`.

## Representations

| Method | Representation in Gherkin | Fit to the Overpass output formats | Advantages | Disadvantages |
|---|---|---|---|---|
| Reference and mode | A check names an input element and the expected mode, such as node 1 in `skel` mode. The framework fills in the expected content from the input. | Fits nodes, ways, and relations in XML and JSON. Doesn't cover areas or derived elements, which have no input counterpart. Doesn't cover CSV. | Short. Checks the mode as well as the selection, because attributes the mode leaves out must be absent. | Needs open questions settled: how to name an older version, and how to tell apart the results of several `out` statements. |
| Literal output in an OPL table | A Gherkin table based on OPL fields. The type column accepts any name, such as `area` or a `make` type. A geometry column holds derived geometry. | Fits XML and JSON, including areas and derived elements. Doesn't express diff actions. Doesn't cover CSV. | Covers output with no counterpart in the input. Uses the same form as the input tables. | Repeats content the input already has, when used for input elements. |
| CSV rows | A Gherkin table of expected rows, with columns for the fields the query selects. | Fits CSV only. | Mirrors the shape of CSV output directly. | Commas and `\|` in values need an escape rule. |
| Literal coordinates | A check states longitude and latitude directly. | Fits any computed point. | Exact. Works where nothing else does. | No picture. Long for lines and polygons. |
| WKT | A check states geometry as WKT ("well-known text"), a standard text format for geometry, such as `POINT(7.1 51.2)`. | Fits points, lines, polygons, and probably compound geometry. Doesn't fit partial geometry with gaps, bounding boxes as boxes, or polygon direction. | Compact and standard. | No picture. Needs literal coordinates. |
| Literal Overpass XML | A doc string of expected XML elements. | Fits every XML element and geometry type, including gaps and diff actions. Checks JSON output once parsed into the common model. | Matches the output exactly. Overpass developers know it. | Verbose. |
| Literal Overpass JSON | A doc string of expected JSON elements. | Fits every JSON element and geometry type, including gaps. Checks XML output once parsed into the common model. Can't express diff actions, which are XML only. | Matches the output exactly. | Verbose. |

The WKT fit is judged from the names of the geometry classes in
`src/overpass_api/core/geometry.h`: `Point_Geometry`,
`Linestring_Geometry`, `Free_Polygon_Geometry`, `RHR_Polygon_Geometry`,
`Compound_Geometry`, `Partial_Way_Geometry`, `Partial_Relation_Geometry`,
`Bbox_Geometry`, and `Null_Geometry`. Their code hasn't been read.

Gaps in partial geometry appear as `null` in JSON output
(`output_json.cc`, lines 198 and 265) and as an empty `<nd/>` element in XML
output (`output_xml.cc`, line 355).

## Notes on other aspects of output checking

- **Boilerplate.** One test checks the output headers and footers. Other
  tests ignore them. Custom and popup output still need study.
- **Comment lines.** A standard Gherkin `#` line above a table row explains
  it. The official Gherkin parser (`gherkin-official` 43.1.1) keeps such a
  line as a comment outside the table. It drops text after a row's last `|`
  without recording it.
- **Internal model.** The framework parses XML and JSON into one model
  before checking, so checks don't depend on the format. The OSM data model
  fixes how values compare: tags as a set, and node lists and member lists
  in order. Nominatim's per-column comparison suffixes, such as `!set`, are
  not needed.
- **Geometry against the input layout.** Expected geometry can refer to
  input nodes by label, as in Nominatim's `(1,2,3,4,1)`. This fits geometry
  built from input nodes, not computed or query-supplied geometry.
- **Computed geometry.** Centers and bounding boxes of input elements can be
  computed by the framework from the input. Geometry from coordinates in the
  query, such as `pt()`, `lstr()`, and `poly()`, is checked with literal
  coordinates, WKT, or literal output.
- **Missing attributes.** A marker, such as Nominatim's `-`, says an
  attribute must be absent. CSV may print a missing value and an empty value
  the same way. That hasn't been checked.
- **Containment or exact match.** Containment passes if each expected item
  appears. An exact match also fails on anything extra. Both apply to
  elements and to CSV rows.
- **Diff output.** The `diff`, `adiff`, and `compare` forms wrap elements in
  `<action>` elements of type `create`, `modify`, `delete`, `show_initial`,
  or `show_final`. Modify and delete hold `<old>` and `<new>` parts. Only the
  XML writer produces these. The JSON writer accepts an action but never
  uses it.
- **Layout points that aren't nodes.** Considered and dropped. Computed
  points can come from the input, and points from the query text are easier
  to check with literal coordinates.

## Open questions

- How a reference names an older version for attic queries.
- How a check tells apart the results of several `out` statements with
  different modes.
- Coordinate precision when comparing output to input. Seven decimal places
  is an inference that hasn't been checked.
- The contents of `diff`, `adiff`, and `compare` output, beyond the action
  wrappers.
- The custom and popup formats.
- Whether literal XML or literal JSON reads better in a test.
