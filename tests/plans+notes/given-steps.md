# Given steps

This note records the wording and behavior of the Given steps that
describe input data. It draws on the methods in `input-data-forms.md`.

## Table grid

A table grid places nodes on a map. Each label in a cell is a node ID, and
the step creates a node with that ID at the cell's position. Later steps
can add tags to these nodes or use them in ways and relations. The grid
can't show ways or relations, because their geometry comes from their
nodes and members.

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
  default center is 0,0.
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
