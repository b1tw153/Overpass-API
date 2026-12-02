"""Splits the output of a CGI program and checks its response headers."""

import re
from collections import Counter

from lib.run_record import (
    CgiResponse,
    RunRecord,
    require_no_abnormal_outcome,
    require_stdout_kept,
)

_HEADER_LINE = re.compile(r"(?P<name>[A-Za-z0-9-]+): (?P<value>.*)")


class CgiError(Exception):
    """Text does not start with a block of CGI response headers."""


def split_cgi_output(text: str) -> CgiResponse:
    """Split `text` into the CGI response headers and the body.

    The headers are the lines before the first blank line. Each of them must
    have the form `Name: value`. The body is everything after the blank line.

    Raises:
        CgiError: If no blank line ends the headers, or if a line before it is
            not a header. The message names the line.
    """
    header_text, separator, body = text.partition("\n\n")
    if not separator:
        raise CgiError(
            "No blank line ends a block of headers. The text starts with: "
            f"{text[:80]!r}"
        )
    headers = []
    for line in header_text.split("\n"):
        match = _HEADER_LINE.fullmatch(line)
        if match is None:
            raise CgiError(
                f"The line {line[:80]!r} before the first blank line is not a "
                "header of the form 'Name: value'."
            )
        headers.append((match["name"], match["value"]))
    return CgiResponse(header_text, tuple(headers), body)


def body_of_expected_output(expected: str, record: RunRecord) -> str:
    """Return the part of expected text that a run's result is compared to.

    Expected text from a generator or a file may be the whole old output. The
    old generator for interpreter results writes the CGI headers first, and so
    do the old expected files. If the run is an interpreter run, the headers
    are split off, and the body is returned. Another run has no headers, and
    the text is returned unchanged.

    Raises:
        CgiError: If the run has CGI headers and the expected text does not
            start with a block of them.
    """
    if record.cgi is None:
        return expected
    try:
        return split_cgi_output(expected).body
    except CgiError as error:
        raise CgiError(
            f"The expected output must start with CGI headers, as the "
            f"interpreter's output does. {error}"
        ) from error


def check_cgi_headers(expected_text: str, record: RunRecord) -> None:
    """Compare the CGI response headers of a run with the expected ones.

    The names are compared without regard to case, and the order of the headers
    is not compared. A header that is missing, extra or has another value
    fails the check. HTTP gives no meaning to the case of a name or to the
    order.

    Args:
        expected_text: The expected headers, one `Name: value` line each.
        record: The run of the interpreter.

    Raises:
        AssertionError: If the run ended abnormally, discarded its output, has
            no CGI headers, or if the headers differ. The message lists the
            missing, extra and changed headers and holds the diagnosis of the
            run.
        CgiError: If the expected text is not a list of headers.
    """
    require_no_abnormal_outcome(record)
    require_stdout_kept(record)
    if record.cgi is None:
        raise AssertionError(
            "The step checks CGI headers, but the run has none. Only a run of "
            f"the interpreter has them.\n{record.diagnosis()}"
        )
    try:
        expected = split_cgi_output(expected_text.strip() + "\n\n").headers
    except CgiError as error:
        raise CgiError(f"The expected CGI headers are invalid. {error}") from error
    report = describe_header_differences(expected, record.cgi.headers)
    if report is not None:
        raise AssertionError(
            f"The CGI headers differ.\n{report}\n"
            f"Actual headers:\n{record.cgi.header_text}\n{record.diagnosis()}"
        )


def describe_header_differences(
    expected: tuple[tuple[str, str], ...], actual: tuple[tuple[str, str], ...]
) -> str | None:
    """List the headers that are missing, extra or changed, or None if equal."""
    expected_count = Counter((name.lower(), value) for name, value in expected)
    actual_count = Counter((name.lower(), value) for name, value in actual)
    missing = expected_count - actual_count
    extra = actual_count - expected_count
    if not missing and not extra:
        return None
    expected_by_name = _values_by_name(missing)
    actual_by_name = _values_by_name(extra)
    lines = []
    for name in sorted(expected_by_name.keys() | actual_by_name.keys()):
        wanted = expected_by_name.get(name, [])
        found = actual_by_name.get(name, [])
        if wanted and found:
            lines.append(f"Changed header {name}: expected {wanted}, got {found}.")
        elif wanted:
            lines.append(f"Missing header {name}: expected {wanted}.")
        else:
            lines.append(f"Extra header {name}: got {found}.")
    return "\n".join(lines)


def _values_by_name(counts: Counter[tuple[str, str]]) -> dict[str, list[str]]:
    """Group the values of the counted headers by their lowercase name."""
    grouped: dict[str, list[str]] = {}
    for (name, value), count in sorted(counts.items()):
        grouped.setdefault(name, []).extend([value] * count)
    return grouped
