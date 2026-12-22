"""Wrapper for the update_from_dir executable."""

from pathlib import Path

from overpass_tests.wrappers import DatabaseMode, run_executable

MODE_FLAGS = {
    DatabaseMode.BASE: "--data-only",
    DatabaseMode.META: "--meta",
    DatabaseMode.ATTIC: "--keep-attic",
}


def update_from_dir(
    bin_dir: Path, db_dir: Path, osc_dir: Path, mode: DatabaseMode, version: str
) -> None:
    """Apply the OsmChange files in a directory to a database.

    Applies every file in the OsmChange directory. Writes the version to
    the database's version file.

    Raises ValueError for a database or OsmChange directory that doesn't
    exist, for an empty version, and for a missing executable. Raises
    ExecutableError when update_from_dir fails.
    """
    if not db_dir.is_dir():
        raise ValueError(f"The {db_dir} database directory doesn't exist.")
    if not osc_dir.is_dir():
        raise ValueError(f"The {osc_dir} OsmChange directory doesn't exist.")
    if not version:
        raise ValueError("The database version must not be empty.")

    run_executable(
        bin_dir / "update_from_dir",
        [
            f"--osc-dir={osc_dir}",
            f"--db-dir={db_dir}",
            MODE_FLAGS[mode],
            f"--version={version}",
        ],
    )
