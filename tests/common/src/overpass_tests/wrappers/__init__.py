"""Wrappers that run the installed Overpass API executables."""

import subprocess
from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from enum import Enum
from pathlib import Path
from typing import IO, Any


class DatabaseMode(Enum):
    """The kind of data a database keeps."""

    BASE = "base"
    META = "meta"
    ATTIC = "attic"


@dataclass(frozen=True)
class Database:
    """A database directory and the mode it was built in."""

    directory: Path
    mode: DatabaseMode


class ExecutableError(subprocess.CalledProcessError):
    """An executable exited with a nonzero status.

    Keeps the fields of CalledProcessError. Adds the standard output and
    standard error to the message.
    """

    def __str__(self) -> str:
        """Return the standard message with the output appended."""
        return (
            f"{super().__str__()}\n"
            f"Standard output:\n{self.stdout}\n"
            f"Standard error:\n{self.stderr}"
        )


def run_executable(
    executable: Path,
    arguments: Sequence[str],
    *,
    stdin: int | IO[Any] | None = subprocess.DEVNULL,
    input: str | None = None,
    env: Mapping[str, str] | None = None,
    timeout: float | None = None,
    check: bool = True,
) -> subprocess.CompletedProcess[str]:
    """Run the executable with the arguments and wait for it to exit.

    Passes stdin, input, env and timeout unchanged to subprocess.run.
    Reads standard input from the null device unless the caller passes
    stdin or input. Captures standard output and standard error as text.

    Returns the CompletedProcess object.

    Raises ExecutableError for a nonzero exit status when check is set.
    Raises the exceptions of subprocess.run otherwise, such as
    FileNotFoundError for a missing executable and TimeoutExpired for a
    timeout.
    """
    # subprocess.run rejects input with any stdin but None, so the
    # null device default yields to input.
    if input is not None and stdin is subprocess.DEVNULL:
        stdin = None
    result = subprocess.run(
        [str(executable), *arguments],
        stdin=stdin,
        input=input,
        env=env,
        timeout=timeout,
        capture_output=True,
        text=True,
        check=False,
    )
    if check and result.returncode != 0:
        raise ExecutableError(
            result.returncode, result.args, result.stdout, result.stderr
        )
    return result
