"""Steps that check whether a query completes, which errors it reports,
its exit status and whether it writes any output.

A query can report errors and still complete. It fails when it reports a
fatal error or when the executable exits with a nonzero status. Every
error is fatal unless it's one of the known non-fatal errors.

The docstring has the expected errors as osm3s_query writes them,
including their prefixes and line breaks. The errors must appear in the
same sequence with nothing missing or extra.

An asterisk in the docstring matches any text within one line, including
none. All other text must match exactly. The docstring can use the
escapes of the OPL format. An asterisk written as %2a% matches only an
asterisk. A percent sign always needs an escape, either %25% or %%.
"""

# TODO: Update the module docstring when we support the interpreter.
# Describe how the errors in its responses are matched, including the
# line breaks added between errors in JSON.

import re

from pytest_bdd import parsers, then

from overpass_tests.steps import QueryResult
from overpass_tests.steps.opl_escapes import decode_opl_escapes

NON_FATAL_ERRORS = re.compile(
    r"^runtime error: (?:"
    r"Filters too weak in query statement: "
    r"specify in addition a bbox, a tag filter, or similar\."
    r"|A print statement cannot be executed in a loop in a diff setting\."
    r"|\w+ \d+ cannot be expanded at timestamp .+"
    r")$",
    re.MULTILINE,
)


def _extract_actual_errors(result: QueryResult) -> str:
    """Return the errors that the query reported as text.

    Each error starts on a new line.
    """
    # TODO: Support verbosity levels above concise. Standard error then
    # has remarks and progress lines too. Remarks need steps of their
    # own.
    # TODO: Support the interpreter, which reports errors in the body:
    # - An HTML page for errors before the payload, in any format.
    # - The remark elements without attributes in XML. A remark element
    #   with an ID is a derived element.
    # - The remark string in JSON. It has no delimiter between errors.
    #   Add a line break before each "runtime error: " prefix.
    # - Nothing in a CSV, custom or popup payload. Raise an error for
    #   these, because the outcome is unknown.
    return result.stderr.strip()


def _make_error_pattern(docstring: str) -> str:
    """Return a regular expression that matches the expected errors.

    Raises ValueError for an empty docstring and for a malformed escape.
    """
    if not docstring.strip():
        raise ValueError("The step needs errors in its docstring.")

    # Splitting before decoding keeps an escaped asterisk literal.
    literals = [decode_opl_escapes(part) for part in docstring.strip().split("*")]
    return r"[^\n]*".join(map(re.escape, literals))


def _check_errors(docstring: str, actual: str) -> None:
    """Check that the actual errors match the errors in the docstring.

    Raises ValueError for an empty docstring and for a malformed escape.
    """
    assert re.fullmatch(_make_error_pattern(docstring), actual), (
        f"The errors don't match.\nExpected:\n{docstring}\nActual:\n{actual}"
    )


def _extract_fatal_errors(errors: str) -> str:
    """Return the errors without the known non-fatal errors."""
    return NON_FATAL_ERRORS.sub("", errors).strip()


def query_failed(result: QueryResult) -> bool:
    """Return whether the query failed instead of completing.

    A query that reports only non-fatal errors completes.
    """
    fatal_errors = _extract_fatal_errors(_extract_actual_errors(result))
    return result.returncode != 0 or fatal_errors != ""


@then("the query completes without errors")
def then_the_query_completes_without_errors(query_result: QueryResult) -> None:
    """Check that the query completed and reported no errors."""
    errors = _extract_actual_errors(query_result)
    assert not errors, f"The query reported errors:\n{errors}"
    assert query_result.returncode == 0


@then("the query completes with the errors")
def then_the_query_completes_with_the_errors(
    docstring: str, query_result: QueryResult
) -> None:
    """Check that the query completed and reported the errors.

    Raises ValueError for an empty docstring and for a malformed escape.
    """
    errors = _extract_actual_errors(query_result)
    _check_errors(docstring, errors)

    fatal_errors = _extract_fatal_errors(errors)
    assert not fatal_errors, f"The query reported fatal errors:\n{fatal_errors}"
    assert query_result.returncode == 0


@then("the query fails with the errors")
def then_the_query_fails_with_the_errors(
    docstring: str, query_result: QueryResult
) -> None:
    """Check that the query failed and reported the errors.

    Raises ValueError for an empty docstring and for a malformed escape.
    """
    errors = _extract_actual_errors(query_result)
    _check_errors(docstring, errors)

    assert query_failed(query_result), (
        "The query completed. All of its errors are non-fatal."
    )


@then(parsers.parse("the query exit status is {status:d}"))
def then_the_query_exit_status_is(status: int, query_result: QueryResult) -> None:
    """Check the exit status of the executable that ran the query.

    The status is negative for an executable that a signal terminated.
    For example, -11 is a segmentation fault. This step doesn't check
    whether the query completed.
    """
    assert query_result.returncode == status


@then("the query output is empty")
def then_the_query_output_is_empty(query_result: QueryResult) -> None:
    """Check that the query wrote no output at all, in any format.

    XML and JSON output without elements isn't empty, because it still
    has the response envelope. This step doesn't check whether the query
    completed.
    """
    assert query_result.body == ""
