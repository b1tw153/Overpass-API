"""Runs Overpass binaries under time and output limits and records each run."""

import contextlib
import os
import signal
import subprocess
import threading
import time
from collections.abc import Mapping
from dataclasses import dataclass
from typing import IO

from lib.run_record import Outcome, RunRecord

DEFAULT_TIME_LIMIT_SECONDS = 60.0
"""The time limit of one run, unless the `--query-timeout` option sets another."""

KILL_GRACE_SECONDS = 5.0
"""The time between SIGTERM and SIGKILL when a run is stopped."""

STDOUT_LIMIT_BYTES = 10 * 1024 * 1024
"""The size limit of standard output, as in the old `regressions` runner."""

STDERR_LIMIT_BYTES = 10 * 1024 * 1024
"""The size limit of standard error, the same as for standard output."""

_READ_CHUNK_BYTES = 64 * 1024


@dataclass(frozen=True)
class RunLimits:
    """The limits of one run of a binary.

    The run is stopped when it takes longer than `time_seconds` or when one of
    the two outputs holds more than its limit in bytes. A stopped process gets
    SIGTERM first and SIGKILL after `kill_grace_seconds`.

    With `discard_stdout`, the run reads its standard output and throws it away,
    keeping only the count of bytes. The limit `stdout_limit_bytes` does not apply
    then. The other limits do.
    """

    time_seconds: float = DEFAULT_TIME_LIMIT_SECONDS
    stdout_limit_bytes: int = STDOUT_LIMIT_BYTES
    stderr_limit_bytes: int = STDERR_LIMIT_BYTES
    kill_grace_seconds: float = KILL_GRACE_SECONDS
    discard_stdout: bool = False


class _Capture:
    """Reads one stream of a process into memory up to a size limit.

    A discarding reader counts the bytes and keeps none of them.
    """

    def __init__(
        self,
        name: str,
        stream: IO[bytes],
        limit_bytes: int,
        wakeup: threading.Event,
        discard: bool = False,
    ) -> None:
        self.name = name
        self.data = bytearray()
        self.discarded_byte_count = 0
        self.discard = discard
        self.limit_bytes = limit_bytes
        self.limit_reached = False
        self.read_error: OSError | None = None
        self._stream = stream
        self._wakeup = wakeup
        self._thread = threading.Thread(target=self._read, daemon=True)
        self._thread.start()

    def _read(self) -> None:
        while True:
            try:
                chunk = os.read(self._stream.fileno(), _READ_CHUNK_BYTES)
            except OSError as error:
                self.read_error = error
                return
            if not chunk:
                return
            if self.discard:
                self.discarded_byte_count += len(chunk)
                continue
            room = self.limit_bytes - len(self.data)
            self.data += chunk[:room]
            if len(chunk) > room:
                self.limit_reached = True
                self._wakeup.set()
                return

    def finish(self, timeout_seconds: float) -> bool:
        """Wait for the reader to end, then close the stream.

        Returns:
            True if the reader ended. If it did not end within the timeout,
            the stream stays open and the result is False.
        """
        self._thread.join(timeout_seconds)
        if self._thread.is_alive():
            return False
        self._stream.close()
        return True


def _feed(stdin: IO[bytes], text: bytes) -> None:
    """Write `text` to the standard input of a process and close it.

    A process that exits without reading its input is not an error here.
    """
    try:
        with contextlib.suppress(BrokenPipeError):
            stdin.write(text)
    finally:
        with contextlib.suppress(BrokenPipeError):
            stdin.close()


def _notify_on_exit(process: subprocess.Popen[bytes], wakeup: threading.Event) -> None:
    """Set `wakeup` when the process has ended."""
    process.wait()
    wakeup.set()


def _stop(process: subprocess.Popen[bytes], grace_seconds: float) -> None:
    """Send SIGTERM to the process group, then SIGKILL after the grace time.

    The process leads its own group, so that child processes of a shell script
    stop with it and release the pipes.
    """
    _signal_group(process, signal.SIGTERM)
    try:
        process.wait(grace_seconds)
    except subprocess.TimeoutExpired:
        _signal_group(process, signal.SIGKILL)
        process.wait()


def _signal_group(process: subprocess.Popen[bytes], number: signal.Signals) -> None:
    """Send a signal to the process group of `process`, if it still exists."""
    with contextlib.suppress(ProcessLookupError):
        os.killpg(process.pid, number)


def _pipe(stream: IO[bytes] | None) -> IO[bytes]:
    """Return a pipe of a new process. A missing pipe is a bug in the runner."""
    if stream is None:
        raise RuntimeError("The process was started without the expected pipe.")
    return stream


def _supervise(
    process: subprocess.Popen[bytes],
    limits: RunLimits,
    started: float,
    wakeup: threading.Event,
    captures: tuple[_Capture, _Capture],
) -> tuple[Outcome | None, str]:
    """Wait until the process ends or a limit is passed, and stop it if needed.

    Args:
        process: The running process.
        limits: The limits of the run.
        started: The `time.monotonic()` value at the start of the run.
        wakeup: The event that is set when the process ends or a reader
            reaches its size limit.
        captures: The readers of standard output and standard error.

    Returns:
        The outcome and the reason if the suite stopped the process:
        `OUTPUT_LIMIT_REACHED` if a reader reached its size limit, otherwise
        `TIMED_OUT`. If the process ended by itself, the outcome is None and
        the reason is empty.
    """
    wakeup.wait(max(started + limits.time_seconds - time.monotonic(), 0))
    if process.poll() is not None:
        return None, ""
    _stop(process, limits.kill_grace_seconds)
    if any(capture.limit_reached for capture in captures):
        return Outcome.OUTPUT_LIMIT_REACHED, _output_stop_reason(captures)
    return Outcome.TIMED_OUT, (
        f"The run did not end within the time limit of "
        f"{limits.time_seconds:g} seconds and was stopped."
    )


def run_binary(
    args: list[str],
    stdin: str,
    limits: RunLimits | None = None,
    env: Mapping[str, str] | None = None,
) -> RunRecord:
    """Run a binary with `stdin` as its standard input and record the run.

    The run is stopped when it passes a limit in `limits`. The record then
    keeps the output captured up to that point. Standard output and standard
    error are read at the same time, so a process that fills one pipe cannot
    block the suite. When the process has ended, its whole process group is
    killed, so that a stray child process cannot hold the pipes open.

    Args:
        args: The program and its arguments. They are passed without a shell.
        stdin: The text sent to the standard input of the program.
        limits: The time and output limits. The defaults apply if None.
        env: The whole environment of the program. If None, the program
            inherits the environment of the suite.

    Returns:
        The run record. The outcome is `COMPLETED` for exit status 0,
        `RUNTIME_FAILURE` for another exit status, `CRASHED` when a signal that
        the suite did not send ended the process, `TIMED_OUT` or
        `OUTPUT_LIMIT_REACHED` when the suite stopped it. With
        `limits.discard_stdout`, the record holds no standard output, only the
        count of bytes, and the size limit of standard output does not apply.
        If an output reader failed or did not end in time, the stop reason
        says so, and that the output may be incomplete. Output that is not
        valid UTF-8 is decoded with replacement characters.
    """
    limits = limits or RunLimits()
    started = time.monotonic()
    process = subprocess.Popen(
        args,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        start_new_session=True,
        env=env,
    )
    wakeup = threading.Event()
    stdout = _Capture(
        "standard output",
        _pipe(process.stdout),
        limits.stdout_limit_bytes,
        wakeup,
        discard=limits.discard_stdout,
    )
    stderr = _Capture(
        "standard error", _pipe(process.stderr), limits.stderr_limit_bytes, wakeup
    )
    feeder = threading.Thread(
        target=_feed, args=(_pipe(process.stdin), stdin.encode("utf-8")), daemon=True
    )
    feeder.start()
    threading.Thread(
        target=_notify_on_exit, args=(process, wakeup), daemon=True
    ).start()

    outcome, stop_reason = _supervise(
        process, limits, started, wakeup, (stdout, stderr)
    )
    _signal_group(process, signal.SIGKILL)
    ended = [capture.finish(limits.kill_grace_seconds) for capture in (stdout, stderr)]
    if outcome is None and (stdout.limit_reached or stderr.limit_reached):
        # The process ended by itself while a reader reached its limit.
        outcome = Outcome.OUTPUT_LIMIT_REACHED
        stop_reason = _output_stop_reason((stdout, stderr))
    notes = [stop_reason] if stop_reason else []
    notes += [
        f"Reading the {capture.name} failed: {capture.read_error}."
        for capture in (stdout, stderr)
        if capture.read_error is not None
    ]
    if not all(ended):
        notes.append("The captured output may be incomplete.")
    stop_reason = " ".join(notes)
    elapsed = time.monotonic() - started
    return _make_record(
        process.returncode, outcome, stop_reason, elapsed, stdout, stderr
    )


def _output_stop_reason(captures: tuple[_Capture, _Capture]) -> str:
    """Say which output passed its limit."""
    stream = captures[0] if captures[0].limit_reached else captures[1]
    return f"The {stream.name} passed the limit of {stream.limit_bytes} bytes."


def _make_record(
    returncode: int,
    outcome: Outcome | None,
    stop_reason: str,
    elapsed_seconds: float,
    stdout: _Capture,
    stderr: _Capture,
) -> RunRecord:
    """Build the run record. A negative return code means a signal."""
    if outcome is None:
        if returncode < 0:
            outcome = Outcome.CRASHED
        elif returncode == 0:
            outcome = Outcome.COMPLETED
        else:
            outcome = Outcome.RUNTIME_FAILURE
    return RunRecord(
        outcome=outcome,
        exit_status=returncode if returncode >= 0 else None,
        signal=-returncode if returncode < 0 else None,
        elapsed_seconds=elapsed_seconds,
        stdout=bytes(stdout.data).decode("utf-8", errors="replace"),
        stderr=bytes(stderr.data).decode("utf-8", errors="replace"),
        stop_reason=stop_reason,
        discarded_stdout_bytes=stdout.discarded_byte_count,
        stdout_discarded=stdout.discard,
    )
