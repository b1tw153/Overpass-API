"""Runs Overpass binaries under time and output limits and records each run."""

import contextlib
import dataclasses
import os
import re
import signal
import subprocess
import threading
import time
from dataclasses import dataclass
from pathlib import Path
from typing import IO

from lib.run_record import Outcome, RunRecord

DEFAULT_TIME_LIMIT_SECONDS = 60.0
"""The time limit of one run, unless the user or a scenario sets another."""

KILL_GRACE_SECONDS = 5.0
"""The time between SIGTERM and SIGKILL when a run is stopped."""

STDOUT_LIMIT_BYTES = 64 * 1024 * 1024
"""The size limit of standard output. The largest expected result is about 1 MB."""

STDERR_LIMIT_BYTES = 8 * 1024 * 1024
"""The size limit of standard error. Normal runs write a few lines."""

_POLL_SECONDS = 0.01
_READ_CHUNK_BYTES = 64 * 1024


@dataclass(frozen=True)
class RunLimits:
    """The limits of one run of a binary.

    The run is stopped when it takes longer than `time_seconds` or when one of
    the two outputs holds more than its limit in bytes. A stopped process gets
    SIGTERM first and SIGKILL after `kill_grace_seconds`.
    """

    time_seconds: float = DEFAULT_TIME_LIMIT_SECONDS
    stdout_bytes: int = STDOUT_LIMIT_BYTES
    stderr_bytes: int = STDERR_LIMIT_BYTES
    kill_grace_seconds: float = KILL_GRACE_SECONDS


class _Capture:
    """Reads one stream of a process into memory up to a size limit."""

    def __init__(
        self, name: str, stream: IO[bytes], limit_bytes: int, exceeded: threading.Event
    ) -> None:
        self.name = name
        self.data = bytearray()
        self.limit_bytes = limit_bytes
        self.limit_reached = False
        self._stream = stream
        self._exceeded = exceeded
        self._thread = threading.Thread(target=self._read, daemon=True)
        self._thread.start()

    def _read(self) -> None:
        while True:
            chunk = os.read(self._stream.fileno(), _READ_CHUNK_BYTES)
            if not chunk:
                return
            room = self.limit_bytes - len(self.data)
            self.data += chunk[:room]
            if len(chunk) > room:
                self.limit_reached = True
                self._exceeded.set()
                return

    def finish(self, timeout_seconds: float) -> None:
        """Wait for the reader to reach the end of the stream, then close it."""
        self._thread.join(timeout_seconds)
        self._stream.close()


def _feed(stdin: IO[bytes], text: bytes) -> None:
    """Write `text` to the standard input of a process and close it.

    A process that exits without reading its input is not an error here.
    """
    with contextlib.suppress(BrokenPipeError, ValueError):
        stdin.write(text)
        stdin.close()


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


def run_binary(
    args: list[str], stdin: str, limits: RunLimits | None = None
) -> RunRecord:
    """Run a binary with `stdin` as its standard input and record the run.

    The run is stopped when it passes a limit in `limits`. The record then
    keeps the output captured up to that point. Standard output and standard
    error are read at the same time, so a process that fills one pipe cannot
    block the suite.

    Args:
        args: The program and its arguments. They are passed without a shell.
        stdin: The text sent to the standard input of the program.
        limits: The time and output limits. The defaults apply if None.

    Returns:
        The run record. The outcome is `COMPLETED` for exit status 0,
        `RUNTIME_FAILURE` for another exit status, `CRASHED` when a signal that
        the suite did not send ended the process, `TIMED_OUT` or
        `OUTPUT_LIMIT_REACHED` when the suite stopped it. Output that is not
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
    )
    assert process.stdin and process.stdout and process.stderr
    exceeded = threading.Event()
    stdout = _Capture("standard output", process.stdout, limits.stdout_bytes, exceeded)
    stderr = _Capture("standard error", process.stderr, limits.stderr_bytes, exceeded)
    threading.Thread(
        target=_feed, args=(process.stdin, stdin.encode("utf-8")), daemon=True
    ).start()

    outcome: Outcome | None = None
    stop_reason = ""
    deadline = started + limits.time_seconds
    while process.poll() is None:
        if exceeded.is_set():
            _stop(process, limits.kill_grace_seconds)
            break
        if time.monotonic() >= deadline:
            outcome = Outcome.TIMED_OUT
            stop_reason = (
                f"The run did not end within the time limit of "
                f"{limits.time_seconds:g} seconds and was stopped."
            )
            _stop(process, limits.kill_grace_seconds)
            break
        exceeded.wait(_POLL_SECONDS)
    stdout.finish(limits.kill_grace_seconds)
    stderr.finish(limits.kill_grace_seconds)
    if outcome is None and (stdout.limit_reached or stderr.limit_reached):
        outcome = Outcome.OUTPUT_LIMIT_REACHED
        stop_reason = _output_stop_reason(stdout, stderr)
    elapsed = time.monotonic() - started
    return _make_record(
        process.returncode, outcome, stop_reason, elapsed, stdout, stderr
    )


def _output_stop_reason(stdout: _Capture, stderr: _Capture) -> str:
    """Say which output passed its limit."""
    stream = stdout if stdout.limit_reached else stderr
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
    )


def classify_osm3s_query(record: RunRecord) -> RunRecord:
    """Tell a static failure from a completed run of `osm3s_query`.

    `osm3s_query` exits with status 0 after a static failure and writes
    nothing to standard output. So a run that completed with empty standard
    output is a static failure. The standard error is not read.

    Returns:
        The record with the outcome `STATIC_FAILURE` in that case, otherwise
        the record unchanged.
    """
    if record.outcome is Outcome.COMPLETED and not record.stdout.strip():
        return dataclasses.replace(record, outcome=Outcome.STATIC_FAILURE)
    return record


def run_osm3s_query(
    bin_dir: Path, db_dir: Path, query: str, limits: RunLimits | None = None
) -> RunRecord:
    """Run `osm3s_query` on the database in `db_dir` with `query` on stdin.

    Args:
        bin_dir: The directory that holds `bin/osm3s_query`.
        db_dir: The database directory.
        query: The query text.
        limits: The time and output limits. The defaults apply if None.

    Returns:
        The run record, classified by `classify_osm3s_query`.
    """
    record = run_binary(
        [str(bin_dir / "bin" / "osm3s_query"), f"--db-dir={db_dir}/"], query, limits
    )
    return classify_osm3s_query(record)


class BuildIdError(Exception):
    """The build id could not be read from `osm3s_query --version`."""


def read_build_id(bin_dir: Path, limits: RunLimits | None = None) -> str:
    """Return the build id that `osm3s_query --version` reports.

    The build id is the version and the first 8 characters of the source hash,
    as in `0.7.62.11 87bfad18`.

    Raises:
        BuildIdError: If the program fails or its output has an unexpected
            form. The message holds the diagnosis of the run.
    """
    record = run_binary([str(bin_dir / "bin" / "osm3s_query"), "--version"], "", limits)
    if record.outcome is not Outcome.COMPLETED:
        raise BuildIdError(f"osm3s_query --version failed.\n{record.diagnosis()}")
    return parse_build_id(record.stdout)


_VERSION_OUTPUT = re.compile(
    r"Overpass API version (?P<version>\S+) (?P<hash>[0-9a-f]{8,})"
)


def parse_build_id(version_output: str) -> str:
    """Extract the build id from the output of `osm3s_query --version`.

    Raises:
        BuildIdError: If the output has an unexpected form.
    """
    match = _VERSION_OUTPUT.fullmatch(version_output.strip())
    if match is None:
        raise BuildIdError(
            "Expected the version output 'Overpass API version <version> "
            f"<hash>', but got: {version_output!r}"
        )
    return f"{match['version']} {match['hash'][:8]}"
