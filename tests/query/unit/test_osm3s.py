"""Unit tests for `lib.osm3s`. They do not run Overpass."""

import pytest

from lib.osm3s import BuildIdError, classify_osm3s_query, parse_build_id
from lib.run_record import Outcome, RunRecord, require_outcome

_OUTPUT = "<osm></osm>"
_STATIC_LINES = [
    "encoding error: bad",
    "line 3: parse error: bad",
    "line 3: static error: bad",
]
_RUNTIME_LINE = "runtime error: bad"
_REMARK_LINES = [
    "encoding remark: hint",
    "line 3: parse remark: hint",
    "line 3: static remark: hint",
    "runtime remark: hint",
    'After 0h0m0s: in "query", part 9, on line 1. Stack: 0 of 0',
]


def _run(stdout: str, stderr: str, exit_status: int = 0) -> RunRecord:
    outcome = Outcome.COMPLETED if exit_status == 0 else Outcome.RUNTIME_FAILURE
    return RunRecord(outcome, exit_status, None, 0.0, stdout, stderr)


def _outcome(stdout: str, stderr: str, exit_status: int = 0) -> Outcome:
    return classify_osm3s_query(_run(stdout, stderr, exit_status)).outcome


@pytest.mark.parametrize("line", _STATIC_LINES)
def test_every_static_prefix_gives_a_static_failure(line: str) -> None:
    assert _outcome("", f"{line}\n") is Outcome.STATIC_FAILURE


def test_a_static_failure_ignores_blank_output() -> None:
    assert _outcome("\n", f"{_STATIC_LINES[1]}\n") is Outcome.STATIC_FAILURE


def test_a_static_error_among_remarks_gives_a_static_failure() -> None:
    stderr = "\n".join([_REMARK_LINES[0], _STATIC_LINES[2], _REMARK_LINES[3], ""])
    assert _outcome("", stderr) is Outcome.STATIC_FAILURE


def test_a_runtime_error_with_a_failing_exit_status_is_a_runtime_failure() -> None:
    for exit_status in (1, 2, 3, 4):
        assert _outcome(_OUTPUT, f"{_RUNTIME_LINE}\n", exit_status) is (
            Outcome.RUNTIME_FAILURE
        )
    assert _outcome("", f"{_RUNTIME_LINE}\n", 1) is Outcome.RUNTIME_FAILURE


def test_a_run_without_error_lines_completes() -> None:
    assert _outcome(_OUTPUT, "") is Outcome.COMPLETED


def test_a_run_without_output_and_without_error_lines_completes() -> None:
    assert _outcome("", "") is Outcome.COMPLETED


@pytest.mark.parametrize("line", _REMARK_LINES)
def test_a_remark_or_other_line_is_not_an_error(line: str) -> None:
    assert _outcome(_OUTPUT, f"{line}\n") is Outcome.COMPLETED
    assert _outcome("", f"{line}\n") is Outcome.COMPLETED


@pytest.mark.parametrize(
    "line",
    [
        "note: runtime error: not at the start",
        "line 3: parse remark: parse error: inside a remark",
        " runtime error: indented",
        "Runtime error: wrong case",
        "runtime error:no space",
        "line x: parse error: not a number",
        "line 3: parse error:",
    ],
)
def test_a_line_that_only_contains_error_text_is_not_an_error(line: str) -> None:
    assert _outcome(_OUTPUT, f"{line}\n") is Outcome.COMPLETED


def test_the_message_after_the_prefix_is_not_read() -> None:
    record = _run(_OUTPUT, "runtime remark: line 1: parse error: runtime error: x\n")
    assert classify_osm3s_query(record).outcome is Outcome.COMPLETED


def test_a_runtime_error_with_output_and_exit_status_zero_does_not_stop_the_query() -> (
    None
):
    assert _outcome(_OUTPUT, f"{_RUNTIME_LINE}\n") is (
        Outcome.COMPLETED_WITH_RUNTIME_ERROR
    )


def test_a_runtime_error_without_output_and_exit_status_zero_is_unclassified() -> None:
    assert _outcome("", f"{_RUNTIME_LINE}\n") is Outcome.UNCLASSIFIED


@pytest.mark.parametrize("line", _STATIC_LINES)
def test_a_static_error_with_output_is_unclassified(line: str) -> None:
    assert _outcome(_OUTPUT, f"{line}\n") is Outcome.UNCLASSIFIED


@pytest.mark.parametrize("stdout", ["", _OUTPUT])
@pytest.mark.parametrize(
    "stderr", ["", f"{_REMARK_LINES[0]}\n", f"{_STATIC_LINES[0]}\n"]
)
def test_a_failing_exit_status_without_a_runtime_error_is_unclassified(
    stdout: str, stderr: str
) -> None:
    assert _outcome(stdout, stderr, 4) is Outcome.UNCLASSIFIED


def test_an_unclassified_run_lists_its_evidence() -> None:
    stderr = f"{_STATIC_LINES[1]}\n{_RUNTIME_LINE}\n"
    record = classify_osm3s_query(_run(_OUTPUT, stderr, 0))
    assert record.outcome is Outcome.UNCLASSIFIED
    assert "The exit status is 0." in record.stop_reason
    assert "The standard output is not empty." in record.stop_reason
    assert "static and runtime error lines" in record.stop_reason


def test_the_evidence_names_empty_output_and_missing_error_lines() -> None:
    record = classify_osm3s_query(_run("", "", 4))
    assert "The exit status is 4." in record.stop_reason
    assert "The standard output is empty." in record.stop_reason
    assert "no error lines" in record.stop_reason


def test_the_evidence_names_one_kind_of_error_line() -> None:
    record = classify_osm3s_query(_run(_OUTPUT, f"{_STATIC_LINES[2]}\n"))
    assert "static error lines" in record.stop_reason
    assert "runtime" not in record.stop_reason


def test_the_evidence_reaches_the_failure_message_of_every_outcome_step() -> None:
    record = classify_osm3s_query(_run(_OUTPUT, f"{_STATIC_LINES[0]}\n"))
    for expected in (
        Outcome.COMPLETED,
        Outcome.STATIC_FAILURE,
        Outcome.RUNTIME_FAILURE,
        Outcome.COMPLETED_WITH_RUNTIME_ERROR,
    ):
        with pytest.raises(AssertionError, match="The exit status is 0"):
            require_outcome(record, expected)


def test_a_completed_run_with_a_runtime_error_is_not_completed() -> None:
    record = classify_osm3s_query(_run(_OUTPUT, f"{_RUNTIME_LINE}\n"))
    with pytest.raises(AssertionError, match="completed with a runtime error"):
        require_outcome(record, Outcome.COMPLETED)


@pytest.mark.parametrize(
    "outcome", [Outcome.TIMED_OUT, Outcome.OUTPUT_LIMIT_REACHED, Outcome.CRASHED]
)
def test_runs_that_the_suite_stopped_or_a_signal_ended_keep_their_outcome(
    outcome: Outcome,
) -> None:
    record = RunRecord(outcome, None, 9, 0.0, "", f"{_RUNTIME_LINE}\n")
    assert classify_osm3s_query(record) is record


def test_a_stopped_run_keeps_its_outcome_even_with_an_exit_status() -> None:
    record = RunRecord(Outcome.TIMED_OUT, 0, None, 0.0, "", f"{_STATIC_LINES[0]}\n")
    assert classify_osm3s_query(record) is record


def test_parse_build_id_shortens_the_hash() -> None:
    output = "Overpass API version 0.7.62.11 87bfad187673d891327f8bb68de7002a9e0e401d\n"
    assert parse_build_id(output) == "0.7.62.11 87bfad18"


def test_parse_build_id_rejects_other_output() -> None:
    with pytest.raises(BuildIdError, match="Expected the version output"):
        parse_build_id("usage: osm3s_query\n")


def test_parse_build_id_rejects_a_short_or_non_hex_hash() -> None:
    for output in (
        "Overpass API version 1.0 abc123",
        "Overpass API version 1.0 zzzzzzzzzz",
    ):
        with pytest.raises(BuildIdError):
            parse_build_id(output)
