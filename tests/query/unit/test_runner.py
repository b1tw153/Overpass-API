"""Unit tests for `lib.runner`. They run fake binaries, not Overpass."""

import os
import signal
import sys
import threading
import time
from pathlib import Path

import pytest

from lib import runner as runner_module
from lib.run_record import Outcome, RunRecord
from lib.runner import RunLimits, run_binary

# These limits keep the tests fast.
SHORT = RunLimits(time_seconds=1.0, stdout_bytes=10_000, stderr_bytes=10_000)
SHORT_KILL = RunLimits(
    time_seconds=1.0, stdout_bytes=10_000, stderr_bytes=10_000, kill_grace_seconds=0.3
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
    """Run a shell script that writes `ready` once it is set up, and check that it did.

    The check tells a slow start of the process from a wrong result.
    """
    record = run_binary(["/bin/sh", "-c", script, "sh", str(ready)], "", limits)
    assert ready.exists(), "The fake process did not start within the time limit."
    return record


def test_a_process_that_sleeps_past_the_limit_times_out_after_sigterm(
    tmp_path: Path,
) -> None:
    script = 'echo started; echo ready > "$1"; sleep 30'
    record = _shell(script, tmp_path / "ready", SHORT_KILL)
    assert record.outcome is Outcome.TIMED_OUT
    assert record.signal == 15
    assert record.stdout == "started\n"
    assert "time limit of 1 seconds" in record.stop_reason
    assert SHORT_KILL.time_seconds <= record.elapsed_seconds < 5


def test_a_process_that_ignores_sigterm_is_killed(tmp_path: Path) -> None:
    script = "trap '' TERM; echo started; echo ready > \"$1\"; sleep 30"
    record = _shell(script, tmp_path / "ready", SHORT_KILL)
    assert record.outcome is Outcome.TIMED_OUT
    assert record.signal == 9
    assert record.stdout == "started\n"
    assert (
        SHORT_KILL.time_seconds + SHORT_KILL.kill_grace_seconds
        <= record.elapsed_seconds
        < 5
    )


def test_a_process_that_exits_on_sigterm_with_status_zero_still_timed_out(
    tmp_path: Path,
) -> None:
    script = "trap 'exit 0' TERM; echo ready > \"$1\"; sleep 30 & wait"
    record = _shell(script, tmp_path / "ready", SHORT_KILL)
    assert record.outcome is Outcome.TIMED_OUT
    assert record.exit_status == 0


def _is_running(pid: int) -> bool:
    """Tell whether a process exists and is not a zombie."""
    try:
        stat = Path(f"/proc/{pid}/stat").read_text()
    except FileNotFoundError:
        return False
    return stat.rsplit(")", 1)[1].split()[0] != "Z"


def _wait_until_gone(pid: int) -> bool:
    """Wait up to two seconds for a process to end. Return whether it did."""
    deadline = time.monotonic() + 2
    while time.monotonic() < deadline:
        if not _is_running(pid):
            return True
        time.sleep(0.01)
    return not _is_running(pid)


def test_a_child_that_outlives_the_process_is_killed_and_does_not_delay_the_run(
    tmp_path: Path,
) -> None:
    pid_file = tmp_path / "pid"
    script = 'sleep 30 & echo $! > "$1"; echo done'
    limits = RunLimits(time_seconds=10, kill_grace_seconds=5)
    record = run_binary(["/bin/sh", "-c", script, "sh", str(pid_file)], "", limits)
    assert record.outcome is Outcome.COMPLETED
    assert record.stdout == "done\n"
    assert record.stop_reason == ""
    assert record.elapsed_seconds < 2
    assert _wait_until_gone(int(pid_file.read_text()))


def test_a_child_in_another_session_that_keeps_the_pipe_marks_the_output(
    tmp_path: Path,
) -> None:
    pid_file = tmp_path / "pid"
    script = (
        'setsid sh -c \'echo $$ > "$1"; exec sleep 30\' sh "$1" & '
        'while [ ! -s "$1" ]; do sleep 0.01; done; echo done'
    )
    limits = RunLimits(time_seconds=10, kill_grace_seconds=0.3)
    try:
        record = run_binary(["/bin/sh", "-c", script, "sh", str(pid_file)], "", limits)
    finally:
        if pid_file.exists():
            os.kill(int(pid_file.read_text()), signal.SIGKILL)
    assert record.outcome is Outcome.COMPLETED
    assert record.stdout == "done\n"
    assert "The captured output may be incomplete." in record.stop_reason
    assert record.elapsed_seconds < 5


class _OsWhoseReadsFail:
    """Stands in for `os` and makes reads in daemon threads fail."""

    def __getattr__(self, name: str) -> object:
        return getattr(os, name)

    def read(self, descriptor: int, size: int) -> bytes:
        if threading.current_thread().daemon:
            raise OSError(5, "Input/output error")
        return os.read(descriptor, size)


def test_a_failed_read_is_named_in_the_stop_reason(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(runner_module, "os", _OsWhoseReadsFail())
    record = _python("print('hello')", limits=SHORT)
    assert record.outcome is Outcome.COMPLETED
    assert "Reading the standard output failed: [Errno 5]" in record.stop_reason
    assert "Reading the standard error failed" in record.stop_reason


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
