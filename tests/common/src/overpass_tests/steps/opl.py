"""Steps that build a test database from elements in OPL format.

A grid step can place nodes by their position in a table. The database
step adds those positions to the nodes in its OPL.
"""

import re
from collections.abc import Mapping
from dataclasses import dataclass
from pathlib import Path

import osmium
import osmium.io
import pytest
from pytest_bdd import given, parsers

from overpass_tests.wrappers import Database, DatabaseMode
from overpass_tests.wrappers.update_database import update_database

DEFAULT_GRID_SPACING = "0.0001"
DEFAULT_GRID_BOTTOM_LAT = "0"
DEFAULT_GRID_LEFT_LON = "0"
DECIMAL_PLACES = 7

GRID_NODE_ID = re.compile(r"[1-9][0-9]*")
OPL_NODE_FIELD = re.compile(r"n(?P<id>-?[0-9]+)")


@dataclass(frozen=True)
class Coordinate:
    """A position in degrees."""

    lat: float
    lon: float


@pytest.fixture
def node_grid() -> Mapping[int, Coordinate]:
    """Return an empty grid for a scenario without a grid step."""
    return {}


def _check_position(lat: float, lon: float, what: str) -> None:
    if abs(lat) > 90 or abs(lon) > 180:
        raise ValueError(
            f"The {what} at {lat:.7f} {lon:.7f} is outside the range of "
            "latitude -90 to 90 and longitude -180 to 180."
        )


@given(
    parsers.re(
        r"the grid"
        r"(?: using (?P<spacing>\d{1,2}(?:\.\d{1,7})?) degree spacing)?"
        r"(?: with the bottom left at (?P<bottom_lat>-?\d{1,2}(?:\.\d{1,7})?)"
        r" (?P<left_lon>-?\d{1,3}(?:\.\d{1,7})?))?"
    ),
    target_fixture="node_grid",
)
def given_the_grid(
    datatable: list[list[str]],
    spacing: str | None,
    bottom_lat: str | None,
    left_lon: str | None,
) -> Mapping[int, Coordinate]:
    """Place each node at the position of its cell in the table.

    South is at the bottom of the table and west is at the left. The
    bottom left cell is at latitude 0, longitude 0 or the given
    position. Each cell holds space-separated node IDs, and nodes in one
    cell share a position. The spacing defaults to 0.0001 degrees.
    Positions are rounded to seven decimal places.

    Returns a mapping from node ID to position.

    Raises ValueError for a zero spacing, a cell that isn't a list of
    positive integers, a node ID that appears twice, and a bottom left
    or node position outside the valid range of latitude and longitude.
    """
    spacing_degrees = float(spacing or DEFAULT_GRID_SPACING)
    bottom = float(bottom_lat or DEFAULT_GRID_BOTTOM_LAT)
    left = float(left_lon or DEFAULT_GRID_LEFT_LON)

    if spacing_degrees == 0:
        raise ValueError("The grid spacing must be at least 0.0000001.")
    _check_position(bottom, left, "bottom left of the grid")
    if not datatable:
        raise ValueError("The grid needs a table of node IDs.")

    rows = len(datatable)
    grid: dict[int, Coordinate] = {}
    for row, cells in enumerate(datatable):
        # Rounding removes float error that could push a point on the
        # boundary, such as latitude 90, just outside the valid range.
        lat = round(bottom + (rows - 1 - row) * spacing_degrees, DECIMAL_PLACES)
        for column, cell in enumerate(cells):
            lon = round(left + column * spacing_degrees, DECIMAL_PLACES)
            for text in cell.split():
                if not GRID_NODE_ID.fullmatch(text):
                    raise ValueError(
                        f"The grid cell {cell!r} must hold only "
                        "positive integer node IDs."
                    )
                node_id = int(text)
                if node_id in grid:
                    raise ValueError(
                        f"Node {node_id} appears more than once in the grid."
                    )
                _check_position(lat, lon, f"node {node_id}")
                grid[node_id] = Coordinate(lat, lon)
    return grid


def _add_node_coordinates(opl: str, node_grid: Mapping[int, Coordinate]) -> str:
    """Return the OPL with grid positions added to its node lines.

    Adds the x and y fields to each node that appears in the grid.
    Leaves other lines unchanged.

    Raises ValueError for a grid node that already has an x or y field,
    and for a node outside the grid without values for both x and y.
    """
    lines: list[str] = []
    for line in opl.splitlines():
        fields = line.split()
        match = OPL_NODE_FIELD.fullmatch(fields[0]) if fields else None
        if match is None:
            lines.append(line)
            continue
        node_id = int(match["id"])
        position = node_grid.get(node_id)
        if position is None:
            has_x = any(f.startswith("x") and len(f) > 1 for f in fields)
            has_y = any(f.startswith("y") and len(f) > 1 for f in fields)
            if not (has_x and has_y):
                raise ValueError(
                    f"Node {node_id} needs a position from the grid or "
                    "values for both x and y."
                )
            lines.append(line)
            continue
        if any(f.startswith(("x", "y")) for f in fields[1:]):
            raise ValueError(
                f"Node {node_id} is in the grid and must not have an x or y field."
            )
        lines.append(
            f"{line.rstrip()} x{position.lon:.{DECIMAL_PLACES}f}"
            f" y{position.lat:.{DECIMAL_PLACES}f}"
        )
    return "\n".join(lines) + "\n"


def _write_osm_xml(opl: str, path: Path) -> None:
    """Write the elements in the OPL to a new OSM XML file.

    Raises RuntimeError for malformed OPL and for a path that already
    exists.
    """
    elements = osmium.FileProcessor(osmium.io.FileBuffer(opl.encode(), "opl"))
    with osmium.SimpleWriter(path) as writer:
        for element in elements:
            writer.add(element)


@given(
    parsers.re(r"a (?P<mode>base|meta|attic) database with the elements"),
    converters={"mode": DatabaseMode},
    target_fixture="database",
)
def given_a_database_with_the_elements(
    mode: DatabaseMode,
    docstring: str,
    node_grid: Mapping[int, Coordinate],
    tmp_path: Path,
    overpass_bin_dir: Path,
) -> Database:
    """Build a database in the specified mode from the OPL in the
    docstring.

    Takes node positions from the grid. A node outside the grid needs
    values for both its x and y fields.

    Returns a reference to the database.

    Raises ValueError for an empty docstring, for a node without a
    position, or for a node with a position from both the grid and in
    its own fields. Raises RuntimeError for malformed OPL. Raises
    ExecutableError when update_database fails.
    """
    if not docstring.strip():
        raise ValueError("The step needs OPL elements in its docstring.")

    osm_xml_path = tmp_path / "elements.osm"
    _write_osm_xml(_add_node_coordinates(docstring, node_grid), osm_xml_path)

    db_dir = tmp_path / "db"
    db_dir.mkdir()
    update_database(overpass_bin_dir, db_dir, osm_xml_path, mode)
    return Database(db_dir, mode)
