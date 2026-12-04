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
    """Return the lines of `text` that the old suite compares.

    This does what the `normalize_stderr` function of the old runners does,
    line for line:

    - A line that starts with lowercase letters, a space and `remark: ` is
      dropped. The lines after it are dropped too, up to the next line that
      starts with lowercase letters and a space and then `remark` or `error`,
      with `line N:` or with `After`. That line is kept. So `line 3: parse
      remark: …` is kept, while `encoding remark: …` and `runtime remark: …`
      are dropped.
    - `After 1h2m3s: ` at the start of a line becomes `After: `.
    - ` Stack: ` and the rest of the line are removed from every line.

    Args:
        text: The standard error of a run.

    Returns:
        The remaining lines, without line ends.
    """
    lines = text.split("\n")
    if lines[-1] == "":
        lines.pop()
    kept: list[str] = []
    skipping = False
    for line in lines:
        if _REMARK_START.match(line):
            skipping = True
            continue
        if _REMARK_END.match(line):
            skipping = False
        if not skipping:
            kept.append(_normalize_line(line))
    return kept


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
        "Standard error differs after remarks, elapsed times and stacks were "
        f"removed.\nExpected lines:\n{_show(expected)}\n"
        f"Remaining actual lines:\n{_show(actual)}\n{record.diagnosis()}"
    )


def check_standard_error_text(expected_text: str, record: RunRecord) -> None:
    """Compare the normalized expected text with the normalized standard error.

    This is `check_standard_error` for an expected text as the old suite stores
    it, with remarks, elapsed times and stacks. The old runners normalize both
    sides, so this does too.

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
