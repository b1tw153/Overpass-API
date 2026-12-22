"""Wrapper for the update_from_dir executable."""

from pathlib import Path

from overpass_tests.database import DatabaseMode
from overpass_tests.wrappers import UPDATE_MODE_FLAGS, run_executable


def update_from_dir(
    bin_dir: Path, db_dir: Path, osc_dir: Path, mode: DatabaseMode, version: str
) -> None:
    """Run update_from_dir on an OsmChange directory.

    Runs the executable from the bin directory with the database
    directory, so it writes the database without a dispatcher. Adds the
    OsmChange directory, the flag for the mode and the version. Feeds it
    no standard input and waits for it to exit.

    Raises ValueError for a database or OsmChange directory that doesn't
    exist and for an empty version. Raises FileNotFoundError for a
    missing executable. Raises ExecutableError when update_from_dir
    fails.
    """
    if not db_dir.is_dir():
        raise ValueError(f"The {db_dir} database directory doesn't exist.")
    if not osc_dir.is_dir():
        raise ValueError(f"The {osc_dir} OsmChange directory doesn't exist.")
    if not version:
        raise ValueError("The base version must not be empty.")

    run_executable(
        bin_dir / "update_from_dir",
        [
            f"--osc-dir={osc_dir}",
            f"--db-dir={db_dir}",
            UPDATE_MODE_FLAGS[mode],
            f"--version={version}",
        ],
    )
