"""Runs Overpass binaries and records each run."""

import re
import subprocess
import time
from dataclasses import dataclass
from pathlib import Path

DIAGNOSIS_LIMIT = 2000
"""The number of characters of each output that a failure message shows."""


@dataclass(frozen=True)
class RunRecord:
    """What one run of a binary produced.

    Exactly one of `exit_status` and `signal` is set. Creating a record with
    both or neither raises a `ValueError`.
    """

    exit_status: int | None
    signal: int | None
    elapsed_seconds: float
    stdout: str
    stderr: str

    def __post_init__(self) -> None:
        """Check that exactly one of `exit_status` and `signal` is set."""
        if (self.exit_status is None) == (self.signal is None):
            raise ValueError(
                "Exactly one of exit_status and signal must be set, but got "
                f"exit_status={self.exit_status!r} and signal={self.signal!r}."
            )

    def describe_ending(self) -> str:
        """Say how the run ended, as in `exit status 0` or `signal 9`."""
        if self.exit_status is not None:
            return f"exit status {self.exit_status}"
        return f"signal {self.signal}"

    def diagnosis(self, limit: int = DIAGNOSIS_LIMIT) -> str:
        """Describe the run for a failure message.

        The text holds how the run ended, the standard error and the start of
        the standard output. Each output is cut after `limit` characters, and
        the text says how many more there are.
        """
        return (
            f"The run ended with {self.describe_ending()}.\n"
            f"Standard error:\n{_excerpt(self.stderr, limit)}\n"
            f"Standard output:\n{_excerpt(self.stdout, limit)}"
        )


def _excerpt(text: str, limit: int) -> str:
    """Return the first `limit` characters of `text` and the count of the rest."""
    if len(text) <= limit:
        return text
    return f"{text[:limit]}\n... and {len(text) - limit} more characters."


def run_binary(args: list[str], stdin: str) -> RunRecord:
    """Run a binary with `stdin` as its standard input and record the run.

    Args:
        args: The program and its arguments. They are passed without a shell.
        stdin: The text sent to the standard input of the program.

    Returns:
        The run record. Output that is not valid UTF-8 is decoded with
        replacement characters, so that the record always holds text.
    """
    started = time.monotonic()
    completed = subprocess.run(
        args, input=stdin.encode("utf-8"), capture_output=True, check=False
    )
    elapsed = time.monotonic() - started
    return record_from_completed(completed, elapsed)


def record_from_completed(
    completed: subprocess.CompletedProcess[bytes], elapsed_seconds: float
) -> RunRecord:
    """Build a run record from a finished process.

    A negative return code means that a signal ended the process.
    """
    returncode = completed.returncode
    return RunRecord(
        exit_status=returncode if returncode >= 0 else None,
        signal=-returncode if returncode < 0 else None,
        elapsed_seconds=elapsed_seconds,
        stdout=completed.stdout.decode("utf-8", errors="replace"),
        stderr=completed.stderr.decode("utf-8", errors="replace"),
    )


def run_osm3s_query(bin_dir: Path, db_dir: Path, query: str) -> RunRecord:
    """Run `osm3s_query` on the database in `db_dir` with `query` on stdin.

    Args:
        bin_dir: The directory that holds `bin/osm3s_query`.
        db_dir: The database directory.
        query: The query text.
    """
    return run_binary(
        [str(bin_dir / "bin" / "osm3s_query"), f"--db-dir={db_dir}/"], query
    )


class BuildIdError(Exception):
    """The build id could not be read from `osm3s_query --version`."""


def read_build_id(bin_dir: Path) -> str:
    """Return the build id that `osm3s_query --version` reports.

    The build id is the version and the first 8 characters of the source hash,
    as in `0.7.62.11 87bfad18`.

    Raises:
        BuildIdError: If the program fails or its output has an unexpected
            form. The message holds the exit status and the standard error.
    """
    record = run_binary([str(bin_dir / "bin" / "osm3s_query"), "--version"], "")
    if record.exit_status != 0:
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
