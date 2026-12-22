"""Wrapper for the osm3s_query executable."""

from pathlib import Path

from overpass_tests.wrappers import run_executable


def osm3s_query(
    bin_dir: Path,
    db_dir: Path,
    request: Path,
    *,
    rules: bool = False,
    progress: bool = False,
) -> None:
    """Run osm3s_query on a request file.

    Runs the executable from the bin directory with the database
    directory, so it reads the database without a dispatcher. Adds the
    rules and progress flags when they're set. Feeds the request file to
    its standard input and waits for it to exit.

    Raises ValueError for a database directory that doesn't exist and
    for a missing executable or request file. Raises ExecutableError
    when osm3s_query fails.
    """
    if not db_dir.is_dir():
        raise ValueError(f"The {db_dir} database directory doesn't exist.")

    arguments = [f"--db-dir={db_dir}"]
    if rules:
        arguments.append("--rules")
    if progress:
        arguments.append("--progress")
    run_executable(bin_dir / "osm3s_query", arguments, input_path=request)
