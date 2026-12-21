"""Wrappers that run the installed Overpass API executables."""

import os
import subprocess
from collections.abc import Sequence
from dataclasses import dataclass
from enum import Enum
from pathlib import Path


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


class ExecutableError(RuntimeError):
    """An executable exited with a nonzero status."""

    def __init__(self, executable: Path, status: int, stdout: str, stderr: str) -> None:
        """Keep the executable, its exit status and its output."""
        super().__init__(
            f"{executable.name} exited with status {status}.\n"
            f"Standard output:\n{stdout}\n"
            f"Standard error:\n{stderr}"
        )
        self.executable = executable
        self.status = status
        self.stdout = stdout
        self.stderr = stderr


def run_executable(
    executable: Path, arguments: Sequence[str], input_path: Path | None = None
) -> None:
    """Run the executable with the arguments and wait for it to exit.

    Feeds the input file to the executable's standard input when given.

    Raises ValueError for an executable that isn't an executable file
    and for an input path that isn't a file. Raises ExecutableError for
    a nonzero exit status.
    """
    if not executable.is_file() or not os.access(executable, os.X_OK):
        raise ValueError(f"The {executable} file isn't an executable.")
    if input_path is not None and not input_path.is_file():
        raise ValueError(f"The {input_path} input file doesn't exist.")

    command = [str(executable), *arguments]
    with (input_path or Path(os.devnull)).open("rb") as input_file:
        result = subprocess.run(
            command,
            stdin=input_file,
            capture_output=True,
            text=True,
            check=False,
        )
    if result.returncode != 0:
        raise ExecutableError(
            executable, result.returncode, result.stdout, result.stderr
        )
