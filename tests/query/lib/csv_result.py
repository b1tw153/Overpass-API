"""Parses Overpass CSV output into its model of rows."""

from dataclasses import dataclass


class CsvResultError(Exception):
    """The text is not what `output_csv.cc` writes."""


@dataclass(frozen=True)
class CsvResult:
    """The rows of a CSV result, in output order.

    Each row is the text of one line without its line end. Every character of
    it is content, tabs and spaces included. The first row is the header when
    the query asks for one. The model does not split a row into fields,
    because the separator can be empty or can occur in a value.
    """

    rows: tuple[str, ...]


def parse_csv_result(text: str) -> CsvResult:
    r"""Parse the CSV output of a query into its rows.

    `output_csv.cc` ends every line, the last one too, with the single
    character `\n`. So the text is either empty, which is no row, or a
    sequence of lines that each end with `\n`. A line can be empty, as a row
    of empty fields with an empty separator is. A value that holds a line break
    is written in quotes and gives several lines, which the model keeps as
    several rows. A carriage return is part of a row, because a value can hold
    one and the build writes it as it is.

    Raises:
        CsvResultError: If the text is not empty and does not end with `\n`.
            The message shows the end of the text.
    """
    if text == "":
        return CsvResult(())
    if not text.endswith("\n"):
        raise CsvResultError(
            "The text does not end with a line end, but output_csv.cc ends "
            f"every line with one. The text ends with: {text[-80:]!r}"
        )
    return CsvResult(tuple(text[:-1].split("\n")))
