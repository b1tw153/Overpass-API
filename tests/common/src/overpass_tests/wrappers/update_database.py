"""Wrapper for the update_database executable."""

from pathlib import Path

from overpass_tests.steps import DatabaseMode
from overpass_tests.wrappers import run_executable

MODE_FLAGS = {
    DatabaseMode.BASE: "--data-only",
    DatabaseMode.META: "--meta",
    DatabaseMode.ATTIC: "--keep-attic",
}


def update_database(
    bin_dir: Path, db_dir: Path, osm_xml: Path, mode: DatabaseMode, version: str
) -> None:
    """Run update_database on an OSM XML file.

    Runs the executable from the bin directory with the database
    directory, so it writes the database without a dispatcher. Adds the
    flag for the mode and the version. Feeds the OSM XML file to its
    standard input and waits for it to exit.

    Raises ValueError for a database directory that doesn't exist and
    for an empty version. Raises FileNotFoundError for a missing
    executable or input file. Raises ExecutableError when
    update_database fails.
    """
    if not db_dir.is_dir():
        raise ValueError(f"The {db_dir} database directory doesn't exist.")
    if not version:
        raise ValueError("The database version must not be empty.")

    with osm_xml.open("rb") as osm_xml_file:
        run_executable(
            bin_dir / "update_database",
            [f"--db-dir={db_dir}", MODE_FLAGS[mode], f"--version={version}"],
            stdin=osm_xml_file,
        )
