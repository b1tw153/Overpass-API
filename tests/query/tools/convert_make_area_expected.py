"""Converts the old expected files of `make_area_1` to `make_area_3`.

The old C++ program writes, for each grid, the elements that it printed at the
first point with an area, and then the grid of area counts. The north row of the
grid comes first. The XML queries of `make_area_queries.py` visit the points
from the south row to the north row. Their result is one `count` element for
each point, and the printed elements follow the `count` element of the first
point with an area.

The query counts the areas only, so a `count` element has the number of areas
in `areas` and `total`, and `nodes`, `ways` and `relations` are 0. The whole
element follows from the old grid.

The new files hold elements without an `osm` root, as the old files do. A
query that is split into several files has one expected file for each of them.

Usage:
    python tools/convert_make_area_expected.py [output_directory]
    python tools/convert_make_area_expected.py --check

The first form writes `<name>.expected.xml` for each query name of
`make_area_queries.py`. The second form converts the old files, converts the
result back and fails unless this gives the old files byte for byte. It also
checks that each old grid has the shape of the grid that the query visits.
"""

import re
import sys
from dataclasses import dataclass
from pathlib import Path

import make_area_queries as queries
from make_area_queries import Grid

REPOSITORY_ROOT = Path(__file__).resolve().parents[3]
OLD_EXPECTED_DIRECTORY = REPOSITORY_ROOT / "osm-3s_testing" / "expected"
DEFAULT_OUTPUT_DIRECTORY = queries.DEFAULT_OUTPUT_DIRECTORY

_ROW = re.compile(r"( \d+)+")
_COUNT = re.compile(
    r'  <count id="0"><tag k="nodes" v="0"/><tag k="ways" v="0"/>'
    r'<tag k="relations" v="0"/><tag k="areas" v="(\d+)"/>'
    r'<tag k="total" v="\1"/></count>'
)


@dataclass
class OldGrid:
    """One grid of an old file.

    `elements` are the printed lines. `rows` are the rows of counts as in the
    old file, with the north row first.
    """

    elements: list[str]
    rows: list[list[int]]


def parse_old_file(text: str) -> list[OldGrid]:
    """Split an old expected file into its grids.

    Raises:
        ValueError: If the text does not end with a line end, or ends with
            printed elements that no grid follows.
    """
    if not text.endswith("\n"):
        raise ValueError("The old file does not end with a line end.")
    grids: list[OldGrid] = []
    elements: list[str] = []
    rows: list[list[int]] = []
    for line in text[:-1].split("\n"):
        if _ROW.fullmatch(line):
            rows.append([int(word) for word in line.split()])
        else:
            if rows:
                grids.append(OldGrid(elements, rows))
                elements, rows = [], []
            elements.append(line)
    if not rows:
        raise ValueError("The old file ends with elements and no grid.")
    grids.append(OldGrid(elements, rows))
    return grids


def format_old_file(grids: list[OldGrid]) -> str:
    """Write grids in the form of the old files."""
    lines: list[str] = []
    for grid in grids:
        lines.extend(grid.elements)
        lines.extend("".join(f" {count}" for count in row) for row in grid.rows)
    return "\n".join(lines) + "\n"


def _count_element(areas: int) -> str:
    """Write the `count` element that `print mode="count"` gives for `areas`."""
    return (
        '  <count id="0"><tag k="nodes" v="0"/><tag k="ways" v="0"/>'
        f'<tag k="relations" v="0"/><tag k="areas" v="{areas}"/>'
        f'<tag k="total" v="{areas}"/></count>'
    )


def _check_shape(grid: OldGrid, expected: Grid, number: int) -> None:
    """Fail unless the old grid has the shape of the grid that the query visits."""
    shape = queries.grid_shape(expected)
    found = (len(grid.rows), {len(row) for row in grid.rows})
    if found != (shape[0], {shape[1]}):
        raise ValueError(
            f"Grid {number} has {found[0]} rows with the lengths {found[1]}, but "
            f"the query visits {shape[0]} rows of {shape[1]} points."
        )


def convert_to_new(old_grids: list[OldGrid], grids: list[Grid]) -> str:
    """Write the expected result of the query that visits `grids`.

    Raises:
        ValueError: If the old grids do not have the shapes of `grids`, or if a
            grid prints elements and has no area, or has an area and prints no
            elements.
    """
    if len(old_grids) != len(grids):
        raise ValueError(f"The file has {len(old_grids)} grids, not {len(grids)}.")
    lines: list[str] = []
    for number, (old, grid) in enumerate(zip(old_grids, grids, strict=True), 1):
        _check_shape(old, grid, number)
        counts = [count for row in reversed(old.rows) for count in row]
        first_area = next((i for i, count in enumerate(counts) if count), None)
        if (first_area is None) == bool(old.elements):
            raise ValueError(
                f"Grid {number} has elements if and only if it has no area."
            )
        for index, count in enumerate(counts):
            lines.append(_count_element(count))
            if index == first_area:
                lines.extend(old.elements)
    return "\n".join(lines) + "\n"


def convert_to_old(text: str, grids: list[Grid]) -> list[OldGrid]:
    """Convert the expected result of the query that visits `grids` back.

    Raises:
        ValueError: If the text does not hold the `count` elements of the grids.
    """
    lines = text[:-1].split("\n")
    position = 0
    result: list[OldGrid] = []
    for number, grid in enumerate(grids, 1):
        rows_count, columns = queries.grid_shape(grid)
        counts: list[int] = []
        elements: list[str] = []
        while len(counts) < rows_count * columns:
            if position >= len(lines):
                raise ValueError(f"The text ends inside grid {number}.")
            match = _COUNT.fullmatch(lines[position])
            if match:
                counts.append(int(match[1]))
            else:
                elements.append(lines[position])
            position += 1
        while position < len(lines) and not _COUNT.fullmatch(lines[position]):
            elements.append(lines[position])
            position += 1
        rows = [counts[i : i + columns] for i in range(0, len(counts), columns)]
        result.append(OldGrid(elements, rows[::-1]))
    if position != len(lines):
        raise ValueError("The text has lines after the last grid.")
    return result


def _split_old_grids(
    old_grids: list[OldGrid], case: int
) -> list[tuple[str, list[OldGrid], list[Grid]]]:
    """Cut the old grids of `case` into the parts of its queries."""
    parts = []
    start = 0
    for index, grids in enumerate(queries.CASES[case]):
        stop = start + len(grids)
        parts.append((queries.query_name(case, index), old_grids[start:stop], grids))
        start = stop
    if start != len(old_grids):
        raise ValueError(f"Case {case} has {len(old_grids)} old grids, not {start}.")
    return parts


def _read_old(case: int) -> tuple[str, list[OldGrid]]:
    path = OLD_EXPECTED_DIRECTORY / f"make_area_{case}" / "stdout.log"
    text = path.read_text(encoding="utf-8")
    return text, parse_old_file(text)


def write_expected_files(directory: Path) -> None:
    """Write the expected file of each query into `directory`."""
    directory.mkdir(parents=True, exist_ok=True)
    for case in queries.CASES:
        _, old_grids = _read_old(case)
        for name, part, grids in _split_old_grids(old_grids, case):
            path = directory / f"{name}.expected.xml"
            path.write_text(convert_to_new(part, grids), encoding="utf-8")
            print(f"{path}: {len(grids)} grids")


def check_round_trip() -> None:
    """Convert each old file and back, and fail unless the result is the old file."""
    for case in queries.CASES:
        old_text, old_grids = _read_old(case)
        back: list[OldGrid] = []
        points = 0
        for _, part, grids in _split_old_grids(old_grids, case):
            new_text = convert_to_new(part, grids)
            back.extend(convert_to_old(new_text, grids))
            points += sum(len(list(queries.grid_points(grid))) for grid in grids)
        same = format_old_file(back).encode() == old_text.encode()
        print(
            f"make_area_{case}: {len(old_grids)} grids, {points} points, "
            f"byte for byte equal: {same}"
        )
        if not same:
            raise SystemExit(1)


def main(arguments: list[str]) -> None:
    """Run the conversion or, with `--check`, the round trip."""
    if arguments == ["--check"]:
        check_round_trip()
    else:
        write_expected_files(
            Path(arguments[0]) if arguments else DEFAULT_OUTPUT_DIRECTORY
        )


if __name__ == "__main__":
    main(sys.argv[1:])
