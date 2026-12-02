"""Normalizes and checks the standard error of a run."""

import re

from lib.run_record import RunRecord, require_no_abnormal_outcome

# The patterns are copied from the awk and sed code of `normalize_stderr` in the
# old runners, such as `src/test-bin/run_testsuite_osm3s_query.sh`.
_REMARK_START = re.compile(r"[a-z]+ remark: ")
_REMARK_END = re.compile(r"([a-z]+ (remark|error)|line [0-9]+:|After)")
_ELAPSED_TIME = re.compile(r"^After [0-9]+h[0-9]+m[0-9]+s: ")
_STACK = re.compile(r" Stack: .*$")

_LINE_LIMIT = 20
"""The number of lines of each kind that a failure message shows."""


def normalize_stderr(text: str) -> list[str]:
    """Return the lines of `text` with the parts that vary between runs removed.

    - `After 1h2m3s: ` at the start of a line becomes `After: `.
    - ` Stack: ` and the rest of the line are removed from every line.

    These rules come from the sed code of `normalize_stderr` in the old
    runners. Remarks are kept, because they do not vary between runs.

    Args:
        text: The standard error of a run.

    Returns:
        The lines, without line ends.
    """
    return [_normalize_line(line) for line in _lines(text)]


def lines_other_than_remarks(text: str) -> list[str]:
    """Return the lines of `text` that are not part of a remark.

    A line that starts with lowercase letters, a space and `remark: ` is
    dropped. The lines after it are dropped too, up to the next line that
    starts with lowercase letters and a space and then `remark` or `error`,
    with `line N:` or with `After`. That line is kept. These rules come from
    the awk code of `normalize_stderr` in the old runners.

    The steps that build the test setup use this to require a run without
    errors. The steps that check standard error compare remarks too.

    Args:
        text: The standard error of a run.

    Returns:
        The remaining lines, without line ends.
    """
    kept: list[str] = []
    skipping = False
    for line in _lines(text):
        if _REMARK_START.match(line):
            skipping = True
            continue
        if _REMARK_END.match(line):
            skipping = False
        if not skipping:
            kept.append(line)
    return kept


def _lines(text: str) -> list[str]:
    """Split `text` into lines, without an empty line after the last line end."""
    lines = text.split("\n")
    if lines[-1] == "":
        lines.pop()
    return lines


def _normalize_line(line: str) -> str:
    """Remove the elapsed time and the stack from a line."""
    line = _ELAPSED_TIME.sub("After: ", line, count=1)
    return _STACK.sub("", line, count=1)


def check_standard_error(expected_text: str, record: RunRecord) -> None:
    """Compare the expected lines with the normalized standard error of a run.

    Args:
        expected_text: The expected lines that remain after normalization. An
            empty text expects no line.
        record: The run that produced the standard error.

    Raises:
        AssertionError: If the run crashed, timed out, reached the output
            limit or is unclassified, or if the remaining lines differ from the
            expected lines. The message holds the expected lines, the remaining
            actual lines and the diagnosis of the run, which has the raw
            standard error.
    """
    require_no_abnormal_outcome(record)
    expected = expected_text.split("\n") if expected_text else []
    actual = normalize_stderr(record.stderr)
    if expected == actual:
        return
    raise AssertionError(
        "Standard error differs after elapsed times and stacks were "
        f"removed.\nExpected lines:\n{_show(expected)}\n"
        f"Remaining actual lines:\n{_show(actual)}\n{record.diagnosis()}"
    )


def check_standard_error_text(expected_text: str, record: RunRecord) -> None:
    """Compare the normalized expected text with the normalized standard error.

    This is `check_standard_error` for an expected text as the old suite stores
    it, with elapsed times and stacks. Both sides are normalized.

    Args:
        expected_text: The expected standard error, before normalization.
        record: The run that produced the standard error.

    Raises:
        AssertionError: As `check_standard_error` does.
    """
    check_standard_error("\n".join(normalize_stderr(expected_text)), record)


def _show(lines: list[str]) -> str:
    """List the first lines and say how many more there are."""
    if not lines:
        return "(none)"
    shown = "\n".join(lines[:_LINE_LIMIT])
    if len(lines) > _LINE_LIMIT:
        shown += f"\n... and {len(lines) - _LINE_LIMIT} more lines."
    return shown
