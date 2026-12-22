"""Wrapper for the update_database executable."""

from pathlib import Path

from overpass_tests.wrappers import DatabaseMode, run_executable

MODE_FLAGS = {
    DatabaseMode.BASE: "--data-only",
    DatabaseMode.META: "--meta",
    DatabaseMode.ATTIC: "--keep-attic",
}


def update_database(
    bin_dir: Path, db_dir: Path, osm_xml: Path, mode: DatabaseMode, version: str
) -> None:
    """Load the elements in an OSM XML file into a database.

    Writes the version to the database's version file.

    Raises ValueError for a database directory that doesn't exist, for
    an empty version, and for a missing executable or input file. Raises
    ExecutableError when update_database fails.
    """
    if not db_dir.is_dir():
        raise ValueError(f"The {db_dir} database directory doesn't exist.")
    if not version:
        raise ValueError("The database version must not be empty.")

    run_executable(
        bin_dir / "update_database",
        [f"--db-dir={db_dir}", MODE_FLAGS[mode], f"--version={version}"],
        input_path=osm_xml,
    )
