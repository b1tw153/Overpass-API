"""Step that places nodes on a map by their position in a table."""

import re
from collections.abc import Mapping
from dataclasses import dataclass

from pytest_bdd import given, parsers

DEFAULT_SPACING = "0.0001"
DEFAULT_BOTTOM_LAT = "0"
DEFAULT_LEFT_LON = "0"
DECIMAL_PLACES = 7

NODE_ID = re.compile(r"[1-9][0-9]*")


@dataclass(frozen=True)
class Coordinate:
    """A position in degrees."""

    lat: float
    lon: float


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

    North is at the top of the table and east is at the right. The
    bottom left cell is at the given position. Each cell holds
    space-separated node IDs, and nodes in one cell share a position.
    The spacing defaults to 0.0001 degrees and the bottom left to
    latitude 0, longitude 0. Positions are rounded to seven decimal
    places.

    Returns a mapping from node ID to position.

    Raises ValueError for a zero spacing, a cell that isn't a list of
    positive integers, a node ID that appears twice, and a bottom left
    or node position outside the valid range of latitude and
    longitude.
    """
    spacing_degrees = float(spacing or DEFAULT_SPACING)
    bottom = float(bottom_lat or DEFAULT_BOTTOM_LAT)
    left = float(left_lon or DEFAULT_LEFT_LON)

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
                if not NODE_ID.fullmatch(text):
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
