"""Unit tests for `lib.runner`. They run fake binaries, not Overpass."""

import sys
from pathlib import Path

from lib.run_record import Outcome, RunRecord
from lib.runner import RunLimits, run_binary

# These limits keep the tests fast.
SHORT = RunLimits(time_seconds=0.5, stdout_bytes=10_000, stderr_bytes=10_000)
SHORT_KILL = RunLimits(
    time_seconds=0.5, stdout_bytes=10_000, stderr_bytes=10_000, kill_grace_seconds=0.3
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


def _shell(script: str, ready: Path, limits: RunLimits) -> RunRecord:
    """Run a shell script that writes `ready` first, and check that it did.

    The check tells a slow start of the process from a wrong result.
    """
    record = run_binary(["/bin/sh", "-c", script, "sh", str(ready)], "", limits)
    assert ready.exists(), "The fake process did not start within the time limit."
    return record


def test_a_process_that_sleeps_past_the_limit_times_out_after_sigterm(
    tmp_path: Path,
) -> None:
    script = 'echo ready > "$1"; echo started; sleep 30'
    record = _shell(script, tmp_path / "ready", SHORT_KILL)
    assert record.outcome is Outcome.TIMED_OUT
    assert record.signal == 15
    assert record.stdout == "started\n"
    assert "time limit of 0.5 seconds" in record.stop_reason
    assert record.elapsed_seconds < 5


def test_a_process_that_ignores_sigterm_is_killed(tmp_path: Path) -> None:
    script = "trap '' TERM; echo ready > \"$1\"; echo started; sleep 30"
    record = _shell(script, tmp_path / "ready", SHORT_KILL)
    assert record.outcome is Outcome.TIMED_OUT
    assert record.signal == 9
    assert record.stdout == "started\n"
    assert record.elapsed_seconds >= SHORT_KILL.time_seconds
    assert record.elapsed_seconds < 5


def test_a_process_that_exits_on_sigterm_with_status_zero_still_timed_out(
    tmp_path: Path,
) -> None:
    script = "trap 'exit 0' TERM; echo ready > \"$1\"; sleep 30 & wait"
    record = _shell(script, tmp_path / "ready", SHORT_KILL)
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


def test_a_process_that_exits_while_a_large_input_is_written_is_not_an_error() -> None:
    record = _python("import sys; sys.exit(0)", "y" * 20_000_000, RunLimits(10))
    assert record.outcome is Outcome.COMPLETED
