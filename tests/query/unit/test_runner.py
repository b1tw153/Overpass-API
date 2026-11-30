"""Unit tests for `lib.runner`. They run fake binaries, not Overpass."""

import sys

import pytest

from lib.run_record import Outcome, RunRecord
from lib.runner import (
    BuildIdError,
    RunLimits,
    classify_osm3s_query,
    parse_build_id,
    run_binary,
)

# These limits keep the tests fast.
SHORT = RunLimits(time_seconds=0.3, stdout_bytes=10_000, stderr_bytes=10_000)
SHORT_KILL = RunLimits(
    time_seconds=0.3, stdout_bytes=10_000, stderr_bytes=10_000, kill_grace_seconds=0.3
)


def _python(script: str, stdin: str = "", limits: RunLimits | None = None) -> RunRecord:
    return run_binary([sys.executable, "-c", script], stdin, limits)


def test_run_binary_records_output_and_exit_status() -> None:
    script = "import sys; print(sys.stdin.read().upper()); sys.exit(3)"
    record = _python(script, "abc")
    assert record.exit_status == 3
    assert record.signal is None
    assert record.stdout == "ABC\n"
    assert record.elapsed_seconds >= 0


def test_exit_status_zero_completes() -> None:
    assert _python("pass").outcome is Outcome.COMPLETED


def test_another_exit_status_is_a_runtime_failure() -> None:
    assert _python("import sys; sys.exit(2)").outcome is Outcome.RUNTIME_FAILURE


def test_run_binary_records_standard_error() -> None:
    record = _python("import sys; sys.stderr.write('remark')")
    assert record.stderr == "remark"
    assert record.exit_status == 0


def test_a_signal_that_the_process_raises_is_a_crash() -> None:
    record = _python("import os, signal; os.kill(os.getpid(), signal.SIGSEGV)")
    assert record.outcome is Outcome.CRASHED
    assert record.exit_status is None
    assert record.signal == 11


def test_invalid_utf8_is_replaced() -> None:
    record = _python("import sys; sys.stdout.buffer.write(b'a\\xffb')")
    assert record.stdout == "a\N{REPLACEMENT CHARACTER}b"


def test_a_process_that_sleeps_past_the_limit_times_out_after_sigterm() -> None:
    script = "import sys, time; print('started', flush=True); time.sleep(30)"
    record = _python(script, limits=SHORT_KILL)
    assert record.outcome is Outcome.TIMED_OUT
    assert record.signal == 15
    assert record.stdout == "started\n"
    assert "time limit of 0.3 seconds" in record.stop_reason
    assert record.elapsed_seconds < 5


def test_a_process_that_ignores_sigterm_is_killed() -> None:
    script = (
        "import signal, time; signal.signal(signal.SIGTERM, signal.SIG_IGN); "
        "print('ready', flush=True); time.sleep(30)"
    )
    record = _python(script, limits=SHORT_KILL)
    assert record.outcome is Outcome.TIMED_OUT
    assert record.signal == 9
    assert record.stdout == "ready\n"
    assert record.elapsed_seconds >= 0.6
    assert record.elapsed_seconds < 5


def test_a_process_that_exits_on_sigterm_with_status_zero_still_timed_out() -> None:
    script = (
        "import signal, sys, time; "
        "signal.signal(signal.SIGTERM, lambda *a: sys.exit(0)); time.sleep(30)"
    )
    record = _python(script, limits=SHORT_KILL)
    assert record.outcome is Outcome.TIMED_OUT
    assert record.exit_status == 0


def test_child_processes_of_a_script_do_not_hold_the_run_open() -> None:
    record = run_binary(["/bin/sh", "-c", "sleep 30 & sleep 30"], "", SHORT_KILL)
    assert record.outcome is Outcome.TIMED_OUT
    assert record.elapsed_seconds < 5


def test_endless_standard_output_reaches_the_output_limit() -> None:
    script = "import sys\nwhile True: sys.stdout.write('x' * 1000)"
    record = _python(script, limits=SHORT_KILL)
    assert record.outcome is Outcome.OUTPUT_LIMIT_REACHED
    assert len(record.stdout) == 10_000
    assert "standard output passed the limit of 10000 bytes" in record.stop_reason
    assert record.elapsed_seconds < 5


def test_endless_standard_error_reaches_the_output_limit() -> None:
    script = "import sys\nwhile True: sys.stderr.write('parse error\\n' * 100)"
    record = _python(script, limits=SHORT_KILL)
    assert record.outcome is Outcome.OUTPUT_LIMIT_REACHED
    assert len(record.stderr) == 10_000
    assert "standard error passed the limit" in record.stop_reason
    assert record.elapsed_seconds < 5


def test_output_just_at_the_limit_completes() -> None:
    record = _python("import sys; sys.stdout.write('x' * 10000)", limits=SHORT)
    assert record.outcome is Outcome.COMPLETED
    assert len(record.stdout) == 10_000


def test_output_just_over_the_limit_from_a_finished_process_is_flagged() -> None:
    record = _python("import sys; sys.stdout.write('x' * 10001)", limits=SHORT)
    assert record.outcome is Outcome.OUTPUT_LIMIT_REACHED
    assert len(record.stdout) == 10_000


def test_both_pipes_can_fill_without_a_deadlock() -> None:
    script = (
        "import sys; sys.stderr.write('e' * 500_000); sys.stdout.write('o' * 500_000)"
    )
    record = _python(script, limits=RunLimits(time_seconds=10))
    assert record.outcome is Outcome.COMPLETED
    assert len(record.stdout) == 500_000
    assert len(record.stderr) == 500_000


def test_large_input_reaches_a_process_that_echoes_it() -> None:
    script = "import sys; sys.stdout.write(sys.stdin.read())"
    text = "y" * 1_000_000
    record = _python(script, text, RunLimits(time_seconds=10))
    assert record.stdout == text


def test_input_that_the_process_never_reads_is_not_an_error() -> None:
    record = _python("pass", "y" * 1_000_000, RunLimits(time_seconds=10))
    assert record.outcome is Outcome.COMPLETED


def _completed(stdout: str, exit_status: int = 0) -> RunRecord:
    outcome = Outcome.COMPLETED if exit_status == 0 else Outcome.RUNTIME_FAILURE
    return RunRecord(outcome, exit_status, None, 0.0, stdout, "")


def test_empty_output_with_exit_status_zero_is_a_static_failure() -> None:
    assert classify_osm3s_query(_completed("")).outcome is Outcome.STATIC_FAILURE
    assert classify_osm3s_query(_completed("\n")).outcome is Outcome.STATIC_FAILURE


def test_output_with_exit_status_zero_stays_completed() -> None:
    record = _completed("<osm/>")
    assert classify_osm3s_query(record) is record


def test_a_failing_exit_status_stays_a_runtime_failure_whatever_the_output() -> None:
    for stdout in ("", "<osm></osm>"):
        record = _completed(stdout, 2)
        assert classify_osm3s_query(record) is record


@pytest.mark.parametrize("outcome", [Outcome.TIMED_OUT, Outcome.CRASHED])
def test_abnormal_outcomes_are_not_reclassified(outcome: Outcome) -> None:
    record = RunRecord(outcome, None, 9, 0.0, "", "")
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
