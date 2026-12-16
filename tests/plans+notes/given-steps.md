# Given steps

This note records the wording and behavior of the Given steps that
describe input data. It draws on the methods in `input-data-forms.md`.

## Table grid

A table grid places nodes on a map. Each label in a cell is a node ID, and
the step creates a node with that ID at the cell's position. Later steps
can add tags to these nodes or use them in ways and relations.

```gherkin
Given the grid
  | 1 |   | 2   |
  |   | 5 |     |
  | 4 |   | 3,6 |

Given the grid centered at 51.2 7.1
  | 10 | 11 |

Given the grid with cell size 0.001 centered at 51.2 7.1
  | 20 |
  | 21 |
```

### Rules

- A cell can hold a comma-separated list of node IDs. Those nodes share a
  position. An empty cell creates nothing.
- Columns run west to east, and rows run north to south.
- The center of the grid sits at the point given after `centered at`. The
  default center is `0 0`.
- The cell size is in degrees. The default cell size is 0.0001°, which is
  about 11 m at the equator.
- Coordinates in the step text give latitude first, then longitude. This
  matches Overpass query syntax, such as `around:100,51.2,7.1`, and the
  order of the `lat` and `lon` attributes in Overpass XML output.
- A scenario can have several grids. Grids can overlap, because nodes with
  different IDs can share a position anyway.
- A node ID that appears twice, in one grid or across grids, is an error.

### Placement

For a grid with W columns and H rows, the node at column c and row r,
counting from 0, gets these coordinates:

- lon = center lon + (c − (W−1)/2) × cell size
- lat = center lat − (r − (H−1)/2) × cell size

With an odd number of columns or rows, the center falls on a cell. With an
even number, it falls between cells.

In the first example, node 5 sits at 0,0, and node 1 sits at lat 0.0001,
lon −0.0001. In the second example, nodes 10 and 11 sit half a cell either
side of the center, at lon 7.09995 and lon 7.10005.

## Element tables

Three steps describe elements, one for each element type. Each row is one
element. A test that wants all its data in one place can use raw OPL in a
doc string instead.

```gherkin
Given the nodes
  | id | lat  | lon | tags                     |
  | 1  |      |     | amenity=cafe,name=Corner |
  | 7  | 51.2 | 7.1 | name=A%2c%%20%B          |

Given the ways
  | id | nodes       | tags                |
  | 10 | n1,n2,n3,n4 | highway=residential |

Given the relations
  | id  | members                 | tags              |
  | 100 | w10@outer,w11@inner,n7@ | type=multipolygon |
```

### Rules

- The `id` cell holds a plain number, such as `1`. The step names the
  element type, so the cell doesn't repeat OPL's type letter.
- A row for a node that a grid created adds to that node, such as its
  tags. Its `lat` and `lon` cells must be empty.
- A row for a node that no grid created must have values in `lat` and
  `lon`. These columns let a test give explicit coordinates instead of
  using a grid.
- The other cells follow strict OPL syntax. Each cell holds what follows
  OPL's field letter. A `tags` cell holds what follows `T`, a `nodes` cell
  holds what follows `N`, and a `members` cell holds what follows `M`.
- A cell has no spaces inside it. The Gherkin parser removes the padding
  at each end of a cell.
- Tag values use OPL escaping. To put a literal `|` in a cell, write `\|`.

### Metadata columns

All 3 tables accept a column for each OPL metadata field. Cells hold strict
OPL, the same as the other columns.

| Column | OPL field | Example cell |
|---|---|---|
| `version` | `v` | `2` |
| `visible` | `d` | `V` or `D` |
| `changeset` | `c` | `1234` |
| `timestamp` | `t` | `2024-01-01T00:00:00Z` |
| `uid` | `i` | `42` |
| `user` | `u` | `alice` |

```gherkin
Given the nodes
  | id | version | visible | timestamp            | user  | tags         |
  | 1  | 1       | V       | 2024-01-01T00:00:00Z | alice | amenity=cafe |
  | 1  | 2       | D       | 2024-06-01T00:00:00Z | bob   |              |
```

- In the `visible` column, `V` marks a visible version and `D` marks a
  deleted version.
- Several rows with the same ID and different versions describe the
  history of one element. An ID and version pair can appear only once.
- A version is a positive integer.
- The framework leaves an omitted attribute out of the loaded data. It
  doesn't fill in a default, so every value a test loads appears in the
  test. The synthetic timestamp is the one exception.

### Synthetic timestamp

If a row gives a version and no timestamp, the framework sets the
timestamp to 2020-01-01T00:00:00Z plus (version − 1) days. Version 1 gets
2020-01-01T00:00:00Z, and version 3 gets 2020-01-03T00:00:00Z.

Overpass drops earlier versions of an element unless their timestamps are
strictly increasing. The synthetic timestamp lets a test give a history
with versions alone.

### OPL details

These details were measured with pyosmium 4.4.0, which uses libosmium, and
with the cell parser in `gherkin-official` 43.1.1.

- OPL escapes a character as its hex code between `%` signs. A comma is
  `%2c%`, a space is `%20%`, `=` is `%3d%`, `@` is `%40%`, and `%` is
  `%25%`. OPL doesn't escape `|`.
- Every member needs `@`, even with an empty role. The reader rejects
  `w11` and accepts `w11@`.
- Way node references need the `n` prefix. The reader rejects `1,2` and
  accepts `n1,n2`.
- The reader rejects a space after a comma, as in `n1, n2`.
- In a Gherkin cell, `\|` becomes `|`, `\\` becomes `\`, and `\n` becomes
  a newline. A backslash before any other character stays as written, so
  OPL escapes pass through unchanged.

Strict OPL lets any cell be pasted into an OPL file unchanged. The
framework can then parse cells with libosmium instead of its own parser.

## Raw OPL

A doc string of OPL passes to the loaded data unchanged. A test can use it
to keep all its data in one place.

```gherkin
Given the OPL data
  """
  n1 v1 x7.1 y51.2 Tamenity=cafe
  n2 v1 x7.2 y51.2
  w10 v1 Thighway=residential Nn1,n2
  """
```

### Rules

- The framework doesn't change the OPL. It doesn't fill in coordinates
  from a grid, and it doesn't add synthetic timestamps. Nominatim fills in
  node coordinates from its grid, which works because its OPL omits the
  node fields. Doing the same here would mean parsing more OPL fields.
- Raw OPL can refer to elements from a grid or an element table, such as
  a way that lists grid nodes.
- An element in raw OPL that a grid or an element table already gives is
  an error.
