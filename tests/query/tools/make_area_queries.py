"""Writes the XML queries of the migrated `make_area_1` to `make_area_3` cases.

The old C++ program `src/overpass_api/statements/make_area.test.cc` calls
`evaluate_grid` for a list of grids. For each grid point it runs a
`Coord_Query_Statement` and counts the areas of the result. At the first point
whose result holds an area, it also prints the result. This program writes the
same steps as XML queries. Case 1 is split into one query for each scale,
because its points do not fit in one query, as `MAXIMUM_QUERY_LENGTH` says.
Cases 2 and 3 are one query each.

The points use the same `double` arithmetic as `evaluate_grid`. Python floats
are IEEE doubles, as the C++ `double` is.

Usage: python tools/make_area_queries.py [output_directory]

The default output directory is `features/areas/make-area/`, beside the feature
file. The files are named `make_area_<n>.xml`, or `make_area_<n>_<k>.xml` for the
queries of a case that has more than one.
"""

import sys
from collections.abc import Iterator
from dataclasses import dataclass
from pathlib import Path

DEFAULT_OUTPUT_DIRECTORY = (
    Path(__file__).resolve().parent.parent / "features" / "areas" / "make-area"
)


@dataclass(frozen=True)
class Grid:
    """The arguments of one call of `evaluate_grid`."""

    south: float
    north: float
    west: float
    east: float
    step: float


def _axis(start: float, end: float, step: float) -> list[float]:
    """Return the offsets of one loop of `evaluate_grid`, as `double` values.

    The C++ loop is `for (double d = 0; d < end - start + step/2; d += step)`.
    """
    offsets = []
    offset = 0.0
    while offset < end - start + step / 2:
        offsets.append(offset)
        offset += step
    return offsets


def grid_offsets(grid: Grid) -> tuple[list[float], list[float]]:
    """Return the latitude offsets and the longitude offsets of `grid`."""
    return (
        _axis(grid.south, grid.north, grid.step),
        _axis(grid.west, grid.east, grid.step),
    )


def grid_points(grid: Grid) -> Iterator[tuple[str, str]]:
    """Yield the latitude and longitude texts of the points of `grid`.

    The order is the order of the C++ loops: the outer loop runs over the
    latitude from south to north and the inner loop over the longitude from
    west to east. Each text has seven fixed decimals, as the `std::fixed` and
    `std::setprecision(7)` stream of `evaluate_grid` writes it.
    """
    latitude_offsets, longitude_offsets = grid_offsets(grid)
    for dlat in latitude_offsets:
        for dlon in longitude_offsets:
            yield f"{dlat + grid.south:.7f}", f"{dlon + grid.west:.7f}"


def grid_shape(grid: Grid) -> tuple[int, int]:
    """Return the number of rows and of columns of the grid of counts."""
    latitude_offsets, longitude_offsets = grid_offsets(grid)
    return len(latitude_offsets), len(longitude_offsets)


def _scaled_grids(
    south: float, north: float, west_step: float, step: float, count: int
) -> list[Grid]:
    """Return one call of `evaluate_grid` for each `i` below `count`.

    The C++ code writes `evaluate_grid(south, north, 0.0 + w*i, w + w*i, step)`
    with `w` equal to `west_step`.
    """
    return [
        Grid(south, north, 0.0 + west_step * i, west_step + west_step * i, step)
        for i in range(count)
    ]


# The lists below are the calls in `main` of `make_area.test.cc`, lines 154 to
# 193, for the arguments "1", "2" and "3". Each inner list is one query.
CASES: dict[int, list[list[Grid]]] = {
    1: [
        _scaled_grids(0.0, 10.0, 6.0, 1.0, 8),
        _scaled_grids(10.0, 11.0, 0.6, 0.1, 8),
        _scaled_grids(11.0, 11.1, 0.06, 0.01, 8),
        _scaled_grids(11.1, 11.11, 0.006, 0.001, 8),
        _scaled_grids(11.11, 11.111, 0.0006, 0.0001, 8),
        _scaled_grids(11.111, 11.1111, 0.00006, 0.00001, 8),
        _scaled_grids(11.1111, 11.11111, 0.000006, 0.000001, 8),
    ],
    2: [
        [
            Grid(0.0, 5.0, 50.0, 55.0, 1.0),
            Grid(0.0, 3.0, 55.0, 60.0, 1.0),
            Grid(10.0, 10.5, 10.0, 10.5, 0.1),
            Grid(10.0, 10.3, 10.5, 11.0, 0.1),
            Grid(11.0, 11.05, 10.0, 10.05, 0.01),
            Grid(11.0, 11.03, 10.05, 10.1, 0.01),
            Grid(11.1, 11.105, 10.0, 10.005, 0.001),
            Grid(11.1, 11.103, 10.005, 10.01, 0.001),
            Grid(11.11, 11.1105, 10.0, 10.0005, 0.0001),
            Grid(11.11, 11.1103, 10.0005, 10.001, 0.0001),
            Grid(11.111, 11.11105, 10.0, 10.00005, 0.00001),
            Grid(11.111, 11.11103, 10.00005, 10.0001, 0.00001),
            Grid(11.1111, 11.111105, 10.0, 10.000005, 0.000001),
            Grid(11.1111, 11.111103, 10.000005, 10.00001, 0.000001),
        ]
    ],
    3: [
        [
            Grid(10.0, 10.3, 20.0, 20.5, 0.05),
            Grid(10.0, 10.4, 20.5, 20.9, 0.05),
            Grid(10.3, 10.3, 20.6, 20.6, 0.05),
            Grid(10.1, 10.1, 20.8, 20.8, 0.05),
        ]
    ],
}


def query_name(case: int, index: int) -> str:
    """Return the file stem of query `index` (from 0) of `case`."""
    if len(CASES[case]) == 1:
        return f"make_area_{case}"
    return f"make_area_{case}_{index + 1}"


# `evaluate_grid` counts only `default_->areas`, but the result of `coord-query`
# also holds the closed ways that cover the point. The set `c` holds the result
# of `coord-query`. The set `a` holds the same result without its ways, so that
# `print mode="count"` counts the areas and nothing else. A result of
# `coord-query` has no nodes and no relations. The `query` inside the
# `difference` writes the default set, so the result is kept in `c`.
#
# The condition of the print is `!areas_printed && !default_->areas.empty()`.
# The set `printed` is empty until the first print of the grid, and then holds
# the printed result. The condition is true if `printed` is empty and `c` holds
# an area. `eval-set-count` with the type `deriveds` counts the areas and the
# derived elements of a set, and the result of `coord-query` holds no derived
# element. Both counts are numbers, and `eval-not` and `eval-and` treat 0 as
# false and any other number as true. The print writes the whole result, ways
# included, as the C++ `Print_Statement` does. The text is short on purpose,
# because `osm3s_query` rejects a query of more than 1 MiB.
POINT_TEMPLATE = (
    '<coord-query lat="{lat}" lon="{lon}" into="c"/>'
    '<difference into="a"><item set="c"/>'
    '<query type="way"><item set="c"/></query></difference>'
    '<print mode="count" from="a"/>'
    "<if>"
    "<eval-and>"
    '<eval-not><eval-set-count from="printed" type="deriveds"/></eval-not>'
    '<eval-set-count from="c" type="deriveds"/>'
    "</eval-and>"
    '<print from="c"/>'
    '<item from="c" into="printed"/>'
    "</if>"
)

MAXIMUM_QUERY_LENGTH = 1024 * 1024
"""The longest query that `osm3s_query` accepts, in characters."""


def query_text(grids: list[Grid]) -> str:
    """Write the XML query of a list of grids.

    For each grid, the query empties the set `printed`. Then it has one block
    for each grid point, in the order of the C++ loops.

    Raises:
        ValueError: If the query is longer than `MAXIMUM_QUERY_LENGTH`.
    """
    lines = ["<osm-script>"]
    for grid in grids:
        lines.append('<union into="printed"/>')
        lines.extend(
            POINT_TEMPLATE.format(lat=lat, lon=lon) for lat, lon in grid_points(grid)
        )
    lines.append("</osm-script>")
    text = "\n".join(lines) + "\n"
    if len(text) > MAXIMUM_QUERY_LENGTH:
        raise ValueError(
            f"The query has {len(text)} characters, but osm3s_query accepts at "
            f"most {MAXIMUM_QUERY_LENGTH}. Split the case into more queries."
        )
    return text


def main(arguments: list[str]) -> None:
    """Write the query files of the cases 1 to 3 into the output directory."""
    directory = Path(arguments[0]) if arguments else DEFAULT_OUTPUT_DIRECTORY
    directory.mkdir(parents=True, exist_ok=True)
    for case, queries in CASES.items():
        for index, grids in enumerate(queries):
            path = directory / f"{query_name(case, index)}.xml"
            text = query_text(grids)
            path.write_text(text, encoding="utf-8")
            print(f"{path}: {len(grids)} grids, {len(text)} characters")


if __name__ == "__main__":
    main(sys.argv[1:])
