"""Unit tests for `lib.run_record`. They do not run Overpass."""

import pytest

from lib.run_record import (
    Outcome,
    RunRecord,
    require_no_abnormal_outcome,
    require_outcome,
)


def _record(
    outcome: Outcome = Outcome.COMPLETED,
    exit_status: int | None = 0,
    signal: int | None = None,
    stdout: str = "",
    stderr: str = "",
    stop_reason: str = "",
) -> RunRecord:
    return RunRecord(outcome, exit_status, signal, 0.0, stdout, stderr, stop_reason)


def test_record_needs_exactly_one_of_exit_status_and_signal() -> None:
    with pytest.raises(ValueError, match="Exactly one"):
        _record(exit_status=None, signal=None)
    with pytest.raises(ValueError, match="Exactly one"):
        _record(exit_status=0, signal=9)


def test_describe_ending() -> None:
    assert _record(exit_status=2).describe_ending() == "exit status 2"
    assert _record(exit_status=None, signal=9).describe_ending() == "signal 9"


def test_describe_outcome_adds_the_stop_reason() -> None:
    record = _record(Outcome.TIMED_OUT, stop_reason="Too slow.")
    assert record.describe_outcome() == (
        "The run ended with the outcome timed out. Too slow."
    )


def test_diagnosis_holds_outcome_ending_error_and_output() -> None:
    text = _record(Outcome.RUNTIME_FAILURE, 1, stdout="out", stderr="err").diagnosis()
    assert "runtime failure" in text
    assert "exit status 1" in text
    assert "err" in text
    assert "out" in text


def test_diagnosis_cuts_long_output_and_counts_the_rest() -> None:
    text = _record(stdout="x" * 30).diagnosis(limit=10)
    assert "x" * 10 in text
    assert "x" * 11 not in text
    assert "20 more characters" in text


def test_require_outcome_accepts_the_expected_outcome() -> None:
    require_outcome(_record(Outcome.STATIC_FAILURE), Outcome.STATIC_FAILURE)


def test_require_outcome_names_both_outcomes_and_the_diagnosis() -> None:
    record = _record(Outcome.STATIC_FAILURE, stderr="parse error: boom")
    with pytest.raises(AssertionError) as info:
        require_outcome(record, Outcome.COMPLETED)
    message = str(info.value)
    assert "expected to end as completed" in message
    assert "the outcome was static failure" in message
    assert "parse error: boom" in message


@pytest.mark.parametrize(
    "outcome", [Outcome.CRASHED, Outcome.TIMED_OUT, Outcome.OUTPUT_LIMIT_REACHED]
)
def test_abnormal_outcomes_always_fail(outcome: Outcome) -> None:
    with pytest.raises(AssertionError) as info:
        require_no_abnormal_outcome(_record(outcome, None, 9, stderr="last words"))
    message = str(info.value)
    assert message.startswith(f"The outcome of the run is {outcome.value}.")
    assert "last words" in message


@pytest.mark.parametrize(
    "outcome", [Outcome.COMPLETED, Outcome.STATIC_FAILURE, Outcome.RUNTIME_FAILURE]
)
def test_normal_outcomes_pass_the_abnormal_check(outcome: Outcome) -> None:
    require_no_abnormal_outcome(_record(outcome))
