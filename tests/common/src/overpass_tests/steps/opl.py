"""Steps that build and change a test database from elements in OPL
format.

A grid step can place nodes by their position in a table. The database
and change steps add those positions to the nodes in their OPL.
"""

import re
import tempfile
from collections.abc import Mapping
from dataclasses import dataclass, replace
from datetime import UTC, datetime
from pathlib import Path

import osmium
import osmium.io
import osmium.osm
import pytest
from pytest_bdd import given, parsers

from overpass_tests.database import Database, DatabaseMode
from overpass_tests.wrappers.update_database import update_database
from overpass_tests.wrappers.update_from_dir import update_from_dir

DEFAULT_GRID_SPACING = "0.0001"
DEFAULT_GRID_BOTTOM_LAT = "0"
DEFAULT_GRID_LEFT_LON = "0"
DECIMAL_PLACES = 7

GRID_NODE_ID = re.compile(r"[1-9][0-9]*")
OPL_NODE_FIELD = re.compile(r"n(?P<id>-?[0-9]+)")
OPL_DELETED_FIELD = "dD"
ELEMENT_TYPE_ORDER = (osmium.osm.Node, osmium.osm.Way, osmium.osm.Relation)

DEFAULT_BASE_VERSION = "2000-01-01T00:00:00Z"
OSM_TIMESTAMP_FORMAT = "%Y-%m-%dT%H:%M:%SZ"

# Osmium stores a timestamp as unsigned 32-bit seconds since the epoch.
# OPL elements processed through osmium can only have timestamps from
# 1970-01-01T00:00:01Z to 2106-02-07T06:28:15Z. A time one second before
# the epoch wraps silently to 2106-02-07T06:28:15Z, and the year 1000
# fails to parse. Osmium reads an element without a timestamp as the
# epoch, and its XML writer leaves out an epoch timestamp.
NO_TIMESTAMP = datetime(1970, 1, 1, tzinfo=UTC)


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
    and for a node outside the grid without values for both x and y
    unless the node is deleted.
    """
    lines = opl.splitlines()
    for index, line in enumerate(lines):
        fields = line.split()
        match = OPL_NODE_FIELD.fullmatch(fields[0]) if fields else None
        if match is None:
            continue

        node_id = int(match["id"])
        position = node_grid.get(node_id)
        if position is not None:
            # An empty field counts too. The line would hold it twice.
            if any(field.startswith(("x", "y")) for field in fields[1:]):
                raise ValueError(
                    f"Node {node_id} is in the grid and must not have an x or y field."
                )
            lines[index] = (
                f"{line.rstrip()} x{position.lon:.{DECIMAL_PLACES}f}"
                f" y{position.lat:.{DECIMAL_PLACES}f}"
            )
        # Overpass ignores the position of a deleted node.
        elif OPL_DELETED_FIELD not in fields[1:]:
            # An empty field doesn't count. It gives the node no
            # position.
            has_x = any(field.startswith("x") and len(field) > 1 for field in fields)
            has_y = any(field.startswith("y") and len(field) > 1 for field in fields)
            if not (has_x and has_y):
                raise ValueError(
                    f"Node {node_id} needs a position from the grid or "
                    "values for both x and y."
                )
    return "\n".join(lines) + "\n"


def _check_element_order(opl: str) -> None:
    """Check that the OPL lists nodes, then ways, then relations.

    The update_database executable drops a node after a way or relation
    and a way after a relation. It still exits with status 0.

    Raises ValueError for an element that is out of order. Raises
    RuntimeError for malformed OPL.
    """
    elements = osmium.FileProcessor(osmium.io.FileBuffer(opl.encode(), "opl"))
    latest_position = 0
    latest_name = ""
    for element in elements:
        if not isinstance(element, osmium.osm.OSMObject):
            continue
        position = ELEMENT_TYPE_ORDER.index(type(element))
        name = f"{type(element).__name__} {element.id}"
        if position < latest_position:
            raise ValueError(
                f"{name} must not come after {latest_name}. List the nodes "
                "first, then the ways, then the relations."
            )
        latest_position = position
        latest_name = name


def _write_osm_file(opl: str, path: Path) -> None:
    """Write the elements in the OPL to a new file.

    The path's suffix selects the format. The .osm suffix selects OSM
    XML and the .osc suffix selects OsmChange.

    Raises RuntimeError for malformed OPL and for a path that already
    exists.
    """
    elements = osmium.FileProcessor(osmium.io.FileBuffer(opl.encode(), "opl"))
    with osmium.SimpleWriter(path) as writer:
        for element in elements:
            writer.add(element)


def _find_latest_timestamp(opl: str) -> datetime | None:
    """Return the latest element timestamp in the OPL.

    Returns None when no element has a timestamp.

    Raises RuntimeError for malformed OPL.
    """
    elements = osmium.FileProcessor(osmium.io.FileBuffer(opl.encode(), "opl"))
    timestamps = [
        element.timestamp
        for element in elements
        if isinstance(element, osmium.osm.OSMObject)
        and element.timestamp != NO_TIMESTAMP
    ]
    return max(timestamps, default=None)


def _format_base_version(latest: datetime | None) -> str:
    """Return the base version for the latest element timestamp.

    Returns the default version when there is no timestamp.
    """
    if latest is None:
        return DEFAULT_BASE_VERSION
    return latest.strftime(OSM_TIMESTAMP_FORMAT)


@given(
    parsers.re(r"a (?P<mode>base|meta) database with the elements"),
    converters={"mode": DatabaseMode},
    target_fixture="database",
)
@given(
    parsers.re(r"an (?P<mode>attic) database with the elements"),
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
    values for both its x and y fields unless it is deleted. Sets the
    base version to the latest element timestamp, or to
    2000-01-01T00:00:00Z when no element has a timestamp.

    Returns a reference to the database.

    Raises ValueError for an empty docstring, for a node without a
    position, for a node with a position both from the grid and in its
    own fields, or for elements that aren't in node, way, relation
    order. Raises RuntimeError for malformed OPL. Raises ExecutableError
    when update_database fails.
    """
    if not docstring.strip():
        raise ValueError("The step needs OPL elements in its docstring.")

    opl = _add_node_coordinates(docstring, node_grid)
    _check_element_order(opl)
    osm_xml_path = tmp_path / "elements.osm"
    _write_osm_file(opl, osm_xml_path)
    base_version = _format_base_version(_find_latest_timestamp(opl))

    db_dir = tmp_path / "db"
    db_dir.mkdir()
    update_database(overpass_bin_dir, db_dir, osm_xml_path, mode, base_version)
    return Database(db_dir, mode, base_version=base_version, area_version=None)


@given("a change with the elements", target_fixture="database")
def given_a_change_with_the_elements(
    docstring: str,
    node_grid: Mapping[int, Coordinate],
    database: Database,
    tmp_path: Path,
    overpass_bin_dir: Path,
) -> Database:
    """Apply the OPL in the docstring to the database as a change.

    Puts an element with version 1 in the change's create section. Puts
    an element with a higher version or no version in the modify
    section. Puts an element with the dD field in the delete section.
    Takes node positions from the grid. A node outside the grid
    needs values for both its x and y fields unless it is deleted. Sets
    the base version to the latest element timestamp, or to
    2000-01-01T00:00:00Z when no element has a timestamp.

    Returns a reference to the database with its new base version.

    Raises ValueError for an empty docstring, for a node without a
    position, or for a node with a position both from the grid and in
    its own fields. Raises RuntimeError for malformed OPL. Raises
    ExecutableError when update_from_dir fails.
    """
    if not docstring.strip():
        raise ValueError("The step needs OPL elements in its docstring.")

    opl = _add_node_coordinates(docstring, node_grid)
    # The update_from_dir executable applies every file in its
    # directory. Each change gets a directory of its own.
    osc_dir = Path(tempfile.mkdtemp(prefix="change-", dir=tmp_path))
    _write_osm_file(opl, osc_dir / "change.osc")
    base_version = _format_base_version(_find_latest_timestamp(opl))

    update_from_dir(
        overpass_bin_dir, database.directory, osc_dir, database.mode, base_version
    )
    return replace(database, base_version=base_version)
