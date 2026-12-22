"""Steps that check the rows in CSV query output.

The steps parse the output as CSV and compare the value of each cell
with a table. Two rows match when they have the same values in the same
sequence. Values must match as text, including leading and trailing
spaces.

The table holds plain values without CSV quoting. Its cells can use the
escapes of the OPL format, which write a character as its hexadecimal
code point between percent signs. For example, %20% is a space. A space
at the start or end of a cell needs the escape, because Gherkin removes
it otherwise. A percent sign always needs an escape, either %25% or %%.

The separator is a tab unless the step specifies another one. It must be
a single character, because the csv module doesn't support anything
else. The server also accepts a longer or empty separator, but these
steps can't check that output.

The steps don't detect every quoting error. The csv module accepts a
quote inside a value that isn't quoted, so the malformed output x"y
matches the value x"y. Correct output is "x""y".
"""

import csv
import io
import re
from collections import Counter

import pytest
from pytest_bdd import parsers, then

from overpass_tests.steps import QueryResult

DEFAULT_SEPARATOR = "\t"
OPL_ESCAPE = re.compile(r"%(?P<code_point>[0-9a-fA-F]{0,7})%")


def _parse_opl_escape(escape: re.Match[str]) -> str:
    """Return the character that the escape stands for.

    Raises ValueError for an invalid code point.
    """
    # Osmium reads an escape without a code point or with a zero as a
    # percent sign.
    code_point = int(escape["code_point"] or "0", base=16)
    return chr(code_point) if code_point else "%"


def _parse_expected_cell(cell: str) -> str:
    """Return the value of the table cell with its escapes replaced.

    Raises ValueError for a percent sign that isn't part of an escape
    and for an escape with an invalid code point.
    """
    if "%" in OPL_ESCAPE.sub("", cell):
        raise ValueError(
            f"The table cell {cell!r} has a percent sign that isn't part of "
            "an escape. Write a percent sign as %25%."
        )
    return OPL_ESCAPE.sub(_parse_opl_escape, cell)


def _parse_expected_rows(datatable: list[list[str]]) -> list[list[str]]:
    """Return the rows of values in the table.

    Raises ValueError for a malformed escape.
    """
    return [[_parse_expected_cell(cell) for cell in row] for row in datatable]


def _parse_actual_rows(result: QueryResult, separator: str) -> list[list[str]]:
    """Return the rows of values in the output.

    Raises ValueError for a separator that isn't a single character.

    Fails the test for malformed CSV.
    """
    if len(separator) != 1:
        raise ValueError(
            f"The separator {separator!r} must be a single character. "
            "The csv module doesn't support other separators."
        )

    # TODO: Replace the csv module with our own parser that:
    # - Rejects a quote inside a value that isn't quoted.
    # - Supports a separator that is longer than one character.
    # - Returns an empty line as a row with one empty value.
    lines = io.StringIO(result.body, newline="")
    try:
        rows = list(csv.reader(lines, delimiter=separator, strict=True))
    except csv.Error as error:
        pytest.fail(
            f"The output isn't well-formed CSV: {error}\n"
            f"Output:\n{result.body}\n"
            f"Standard error:\n{result.stderr}"
        )

    # The reader returns an empty list for an empty line. In output with
    # one column, that line is a row with an empty value.
    return [row or [""] for row in rows]


@then(
    parsers.re(
        r"the CSV output"
        r'(?: separated by "(?P<separator>.*)")?'
        r" exactly matches the rows"
    )
)
def then_the_csv_output_exactly_matches_the_rows(
    datatable: list[list[str]], separator: str | None, query_result: QueryResult
) -> None:
    """Check that the output has the same rows as the table.

    The rows must appear in the same sequence with nothing missing or
    extra. A header row in the output must be in the table too.

    Raises ValueError for a table with a malformed escape and for a
    separator that isn't a single character.
    """
    if separator is None:
        separator = DEFAULT_SEPARATOR

    expected = _parse_expected_rows(datatable)
    actual = _parse_actual_rows(query_result, separator)
    assert actual == expected


@then(
    parsers.re(
        r"the CSV output"
        r'(?: separated by "(?P<separator>.*)")?'
        r"(?P<without_header> without a header row)?"
        r" contains the rows"
    ),
    converters={"without_header": bool},
)
def then_the_csv_output_contains_the_rows(
    datatable: list[list[str]],
    separator: str | None,
    without_header: bool,
    query_result: QueryResult,
) -> None:
    """Check that the output has each row in the table.

    The first row of the table must match the first row of the output,
    unless the step specifies output without a header row. The output
    can have other rows, and the remaining rows can appear in any
    sequence. A row that appears more than once in the table must appear
    at least as many times in the output.

    Raises ValueError for a table with a malformed escape or without
    rows to find, and for a separator that isn't a single character.
    """
    if separator is None:
        separator = DEFAULT_SEPARATOR

    expected_rows = _parse_expected_rows(datatable)
    actual_rows = _parse_actual_rows(query_result, separator)
    if not without_header:
        expected_header, expected_rows = expected_rows[:1], expected_rows[1:]
        actual_header, actual_rows = actual_rows[:1], actual_rows[1:]
        assert actual_header == expected_header, "The header row doesn't match."
    if not expected_rows:
        raise ValueError("The step needs rows to find in its table.")

    expected = Counter(map(tuple, expected_rows))
    actual = Counter(map(tuple, actual_rows))
    unmatched = "\n".join(map(str, (expected - actual).elements()))
    assert not unmatched, (
        f"These expected rows are unmatched:\n{unmatched}\nOutput:\n{query_result.body}"
    )


@then("the CSV output is empty")
def then_the_csv_output_is_empty(query_result: QueryResult) -> None:
    """Check that the output has no rows, not even a header row.

    A failed query can also have empty output. This step doesn't
    distinguish a failed query from a query that returns nothing.
    """
    assert query_result.body == ""
