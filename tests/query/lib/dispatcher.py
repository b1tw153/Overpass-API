"""Starts and stops a dispatcher for a database directory."""

import contextlib
import os
import signal
import subprocess
import time
from dataclasses import dataclass
from pathlib import Path
from typing import IO

from lib.runner import RunLimits, run_binary

START_TIMEOUT_SECONDS = 10.0
"""The time a dispatcher has to accept clients after it was started."""

STOP_TIMEOUT_SECONDS = 10.0
"""The time a dispatcher has to end after it was told to terminate."""

_PROBE_INTERVAL_SECONDS = 0.05
_PROBE_LIMITS = RunLimits(time_seconds=5.0)

SHARED_MEMORY_PATH = Path("/dev/shm/osm3s_osm_base")
"""The shared memory object of the `osm_base` dispatcher, on Linux.

The name is the same for every database on the machine, so only one `osm_base`
dispatcher runs at a time.
"""


class DispatcherError(Exception):
    """A dispatcher did not start or did not stop in time.

    This is a broken test environment, not a wrong result. pytest reports it as
    an error in the setup of the scenario.
    """


@dataclass
class Dispatcher:
    """A running `osm_base` dispatcher and the files that describe it."""

    process: subprocess.Popen[bytes]
    log: IO[bytes]
    log_path: Path
    db_dir: Path
    bin_dir: Path


def start_dispatcher(bin_dir: Path, db_dir: Path, log_path: Path) -> Dispatcher:
    """Start `dispatcher --osm-base` on `db_dir` and wait until it accepts clients.

    The client programs find the dispatcher through its shared memory object,
    so the dispatcher serves the next run of `osm3s_query` without `--db-dir`.

    Args:
        bin_dir: The directory that holds `bin/dispatcher`.
        db_dir: The database directory. It must exist.
        log_path: The file that receives the standard output and the standard
            error of the dispatcher. It must not be inside `db_dir`.

    Returns:
        The running dispatcher. The caller must call `stop_dispatcher`.

    Raises:
        DispatcherError: If the dispatcher ends before it accepts clients, or
            does not accept clients within `START_TIMEOUT_SECONDS`. The message
            holds what the dispatcher wrote. A dispatcher that is still
            running is killed first.
    """
    log = log_path.open("wb")
    process = subprocess.Popen(
        [str(bin_dir / "bin" / "dispatcher"), "--osm-base", f"--db-dir={db_dir}/"],
        stdin=subprocess.DEVNULL,
        stdout=log,
        stderr=subprocess.STDOUT,
        start_new_session=True,
    )
    dispatcher = Dispatcher(process, log, log_path, db_dir, bin_dir)
    try:
        _wait_until_ready(dispatcher)
    except DispatcherError:
        # An ended dispatcher has removed its shared memory object, or never
        # owned it. Only a dispatcher that still runs leaves its own behind.
        if dispatcher.process.poll() is None:
            _kill_and_remove_shared_memory(dispatcher)
        else:
            dispatcher.log.close()
        raise
    return dispatcher


def _wait_until_ready(dispatcher: Dispatcher) -> None:
    """Wait until a client can reach the dispatcher, or raise `DispatcherError`."""
    deadline = time.monotonic() + START_TIMEOUT_SECONDS
    while time.monotonic() < deadline:
        status = dispatcher.process.poll()
        if status is not None:
            raise DispatcherError(
                f"The dispatcher ended with exit status {status} before it "
                f"accepted clients.\n{_log_text(dispatcher.log_path)}"
            )
        if _accepts_clients(dispatcher):
            return
        time.sleep(_PROBE_INTERVAL_SECONDS)
    raise DispatcherError(
        f"The dispatcher did not accept clients within {START_TIMEOUT_SECONDS:g} "
        f"seconds.\n{_log_text(dispatcher.log_path)}"
    )


def _accepts_clients(dispatcher: Dispatcher) -> bool:
    """Ask the dispatcher for its database directory, as a client does."""
    record = run_binary(
        [str(dispatcher.bin_dir / "bin" / "dispatcher"), "--osm-base", "--show-dir"],
        "",
        _PROBE_LIMITS,
    )
    return (
        record.exit_status == 0
        and record.stdout != ""
        and Path(record.stdout) == dispatcher.db_dir
    )


def stop_dispatcher(dispatcher: Dispatcher) -> None:
    """Stop the dispatcher with `dispatcher --terminate` and wait for it to end.

    Raises:
        DispatcherError: If the dispatcher does not end within
            `STOP_TIMEOUT_SECONDS`. It is killed then, and its shared memory
            object is removed, so that later scenarios can start a dispatcher.
    """
    run_binary(
        [str(dispatcher.bin_dir / "bin" / "dispatcher"), "--terminate"],
        "",
        _PROBE_LIMITS,
    )
    try:
        dispatcher.process.wait(STOP_TIMEOUT_SECONDS)
    except subprocess.TimeoutExpired:
        _kill_and_remove_shared_memory(dispatcher)
        raise DispatcherError(
            f"The dispatcher did not end within {STOP_TIMEOUT_SECONDS:g} seconds "
            "after 'dispatcher --terminate' and was killed.\n"
            f"{_log_text(dispatcher.log_path)}"
        ) from None
    finally:
        dispatcher.log.close()


def _kill_and_remove_shared_memory(dispatcher: Dispatcher) -> None:
    """Kill the process group of the dispatcher and remove its shared memory.

    The caller must know that the dispatcher owns the shared memory object.
    """
    with contextlib.suppress(ProcessLookupError):
        os.killpg(dispatcher.process.pid, signal.SIGKILL)
    dispatcher.process.wait()
    dispatcher.log.close()
    with contextlib.suppress(FileNotFoundError):
        SHARED_MEMORY_PATH.unlink()


def _log_text(log_path: Path) -> str:
    """Return what the dispatcher wrote, for a failure message."""
    text = log_path.read_text(encoding="utf-8", errors="replace").strip()
    return f"The dispatcher wrote:\n{text}" if text else "The dispatcher wrote nothing."
