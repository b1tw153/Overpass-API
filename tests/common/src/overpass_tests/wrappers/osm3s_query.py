"""Wrapper for the osm3s_query executable."""

import subprocess
from enum import Enum
from pathlib import Path
from typing import IO, Any

from overpass_tests.wrappers import run_executable


class Verbosity(Enum):
    """How much osm3s_query writes to standard error."""

    CONCISE = "--concise"
    PROGRESS = "--progress"


def osm3s_query(
    bin_dir: Path,
    db_dir: Path,
    *,
    stdin: int | IO[Any] | None = subprocess.DEVNULL,
    input: str | None = None,
    rules: bool = False,
    verbosity: Verbosity | None = None,
    timeout: float | None = None,
    check: bool = True,
) -> subprocess.CompletedProcess[str]:
    """Run osm3s_query on a request from its standard input.

    Runs the executable from the bin directory with the database
    directory, so it reads the database without a dispatcher. Adds the
    rules flag when it's set and the flag for the verbosity when one is
    given. Passes stdin, input, timeout and check unchanged to
    run_executable and waits for osm3s_query to exit.

    Returns the CompletedProcess object. The exit status alone doesn't
    show whether the request failed. A request with a parse error exits
    with status 0 and reports the error on standard error.

    Raises ValueError for a database directory that doesn't exist.
    Raises FileNotFoundError for a missing executable. Raises
    ExecutableError for a nonzero exit status when check is set.
    """
    if not db_dir.is_dir():
        raise ValueError(f"The {db_dir} database directory doesn't exist.")

    arguments = [f"--db-dir={db_dir}"]
    if rules:
        arguments.append("--rules")
    if verbosity is not None:
        arguments.append(verbosity.value)
    return run_executable(
        bin_dir / "osm3s_query",
        arguments,
        stdin=stdin,
        input=input,
        timeout=timeout,
        check=check,
    )
