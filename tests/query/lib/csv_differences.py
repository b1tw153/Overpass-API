"""Describes how an actual CSV result differs from an expected one."""

from collections import Counter
from difflib import SequenceMatcher

from lib.csv_result import CsvResult
from lib.differences import REPORT_LINE_LIMIT, cut_value


def describe_csv_differences(
    expected: CsvResult, actual: CsvResult, line_limit: int = REPORT_LINE_LIMIT
) -> str | None:
    """Report what differs between an expected and an actual CSV result.

    The rows are aligned in order, so that one missing or extra row does not
    change every row after it. A row of the expected result with no partner in
    the actual result is missing, and a row of the actual result with no
    partner is extra. Where a block of expected rows and a block of actual rows
    stand in the same place, the rows are paired in order, and a pair with
    different text is a changed row. The rest of such a block is missing or
    extra.

    The first line counts the missing, extra and changed rows. If both results
    hold the same rows in another order, the report says so and names the first
    row that differs. Then each difference follows, with its row number and
    its text, cut after `VALUE_LIMIT` characters. Row numbers count from 1 and
    include the header row. The report shows at most `line_limit` lines after
    the first and says how many more there are.

    Returns:
        The report, or None if the results are equal.
    """
    if expected.rows == actual.rows:
        return None
    lines: list[str] = []
    counts = {"missing": 0, "extra": 0, "changed": 0}
    matcher = SequenceMatcher(None, expected.rows, actual.rows, autojunk=False)
    for tag, i1, i2, j1, j2 in matcher.get_opcodes():
        if tag == "equal":
            continue
        paired = min(i2 - i1, j2 - j1)
        for offset in range(paired):
            counts["changed"] += 1
            lines.append(
                _changed_line(
                    i1 + offset + 1,
                    j1 + offset + 1,
                    expected.rows[i1 + offset],
                    actual.rows[j1 + offset],
                )
            )
        for index in range(i1 + paired, i2):
            counts["missing"] += 1
            lines.append(f"Missing row {index + 1}: {_text(expected.rows[index])}.")
        for index in range(j1 + paired, j2):
            counts["extra"] += 1
            lines.append(f"Extra row {index + 1}: {_text(actual.rows[index])}.")
    summary = (
        f"Rows missing: {counts['missing']}, extra: {counts['extra']}, "
        f"changed: {counts['changed']}."
    )
    if Counter(expected.rows) == Counter(actual.rows):
        lines.insert(0, _order_line(expected, actual))
    shown = lines[:line_limit]
    if len(lines) > line_limit:
        shown.append(f"... and {len(lines) - line_limit} more differences.")
    return "\n".join([summary, *shown])


def _changed_line(
    expected_number: int, actual_number: int, expected: str, actual: str
) -> str:
    """Describe a pair of rows with different text."""
    place = f"Changed row {expected_number}"
    if actual_number != expected_number:
        place += f" (row {actual_number} of the output)"
    return f"{place}: expected {_text(expected)}, got {_text(actual)}."


def _order_line(expected: CsvResult, actual: CsvResult) -> str:
    """Name the first row whose place differs, for results with the same rows."""
    number = next(
        index
        for index, (wanted, found) in enumerate(
            zip(expected.rows, actual.rows, strict=True), start=1
        )
        if wanted != found
    )
    return (
        "Both results have the same rows in a different order. "
        f"The first row that differs is row {number}."
    )


def _text(row: str) -> str:
    """Write a row with `repr`, so that tabs and spaces show, cut if long."""
    return cut_value(repr(row))
