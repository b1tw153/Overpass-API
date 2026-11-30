"""Builds Overpass databases from OSM XML."""

from pathlib import Path

from lib.run_record import Outcome
from lib.runner import RunLimits, run_binary

# TODO: Replace this provisional value once the default is decided.
DEFAULT_OSM_BASE = "2020-01-01T00:00:00Z"
"""The `osm_base` value of a database when a scenario sets none."""


class DatabaseBuildError(Exception):
    """The import of OSM XML into a database failed."""


def build_base_database(
    bin_dir: Path,
    db_dir: Path,
    osm_xml: str,
    osm_base: str = DEFAULT_OSM_BASE,
    limits: RunLimits | None = None,
) -> None:
    """Create `db_dir` and import `osm_xml` into a new base database there.

    A base database holds the current elements only, without metadata.

    Args:
        bin_dir: The directory that holds `bin/update_database`.
        db_dir: The database directory. It must not exist yet.
        osm_xml: The elements to import, in OSM XML.
        osm_base: The timestamp that the database reports as `osm_base`.
        limits: The time and output limits of the import. The defaults apply
            if None.

    Raises:
        DatabaseBuildError: If `update_database` does not complete, including
            when it reaches a limit. The message holds the diagnosis of the
            run and the input.
    """
    db_dir.mkdir(parents=True)
    record = run_binary(
        [
            str(bin_dir / "bin" / "update_database"),
            f"--db-dir={db_dir}/",
            f"--version={osm_base}",
        ],
        osm_xml.strip(),
        limits,
    )
    if record.outcome is not Outcome.COMPLETED:
        raise DatabaseBuildError(
            f"update_database failed.\n{record.diagnosis()}\nInput:\n{osm_xml}"
        )
