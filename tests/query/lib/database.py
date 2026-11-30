"""Builds Overpass databases from OSM XML and applies changes to them."""

import enum
from dataclasses import dataclass
from pathlib import Path

from lib.run_record import Outcome
from lib.runner import RunLimits, run_binary

DEFAULT_OSM_BASE = "2012-09-12T06:55:00Z"
"""The `osm_base` value of a database when a scenario sets none."""


class DatabaseBuildError(Exception):
    """The import of OSM XML or the application of a change failed."""


class DatabaseType(enum.Enum):
    """The kind of data a database holds.

    The value is the flag that `update_database` needs for the type. A base
    database holds the current elements only and needs no flag. A meta
    database also holds metadata such as version, timestamp and user. An attic
    database also holds earlier versions of elements, and it holds metadata
    too.
    """

    BASE = ""
    META = "--meta"
    ATTIC = "--keep-attic"

    @property
    def flags(self) -> list[str]:
        """The `update_database` arguments for this type."""
        return [self.value] if self.value else []


@dataclass
class Database:
    """A database directory, the type that all its updates use and its changes.

    `changes_applied` counts the changes that `apply_change` has applied.
    """

    path: Path
    db_type: DatabaseType
    changes_applied: int = 0


class OsmBaseSetting:
    """The `osm_base` value for the next imports and changes of a scenario.

    A scenario starts with `DEFAULT_OSM_BASE`. Setting a value affects the
    imports and changes that come after it.
    """

    def __init__(self) -> None:
        """Start with the default value."""
        self.value = DEFAULT_OSM_BASE


def build_database(
    bin_dir: Path,
    db_dir: Path,
    db_type: DatabaseType,
    osm_xml: str,
    osm_base: str = DEFAULT_OSM_BASE,
    limits: RunLimits | None = None,
) -> Database:
    """Create `db_dir` and import `osm_xml` into a new database of `db_type`.

    Args:
        bin_dir: The directory that holds `bin/update_database`.
        db_dir: The database directory. It must not exist yet.
        db_type: The type of the database. Later changes use the same type.
        osm_xml: The elements to import, in OSM XML.
        osm_base: The timestamp that the database reports as `osm_base`.
        limits: The time and output limits of the import. The defaults apply
            if None.

    Returns:
        The new database.

    Raises:
        DatabaseBuildError: If `update_database` does not complete, including
            when it reaches a limit. The message holds the diagnosis of the
            run and the input.
    """
    db_dir.mkdir(parents=True)
    database = Database(db_dir, db_type)
    _run_update(
        bin_dir,
        database,
        osm_xml,
        osm_base,
        limits,
        "update_database failed to import the starting data.",
    )
    return database


def apply_change(
    bin_dir: Path,
    database: Database,
    osc: str,
    osm_base: str = DEFAULT_OSM_BASE,
    limits: RunLimits | None = None,
) -> None:
    """Apply a change in OSC format to `database`.

    Args:
        bin_dir: The directory that holds `bin/update_database`.
        database: The database to change. The change uses its type. A
            successful change raises its `changes_applied` by one.
        osc: The change, in OSC format, which is an `osmChange` element with
            `create`, `modify` and `delete` parts.
        osm_base: The timestamp that the database reports as `osm_base` after
            the change.
        limits: The time and output limits of the change. The defaults apply
            if None.

    Raises:
        DatabaseBuildError: If `update_database` does not complete, including
            when it reaches a limit. The message holds the number of the
            change, the diagnosis of the run and the input.
    """
    number = database.changes_applied + 1
    _run_update(
        bin_dir,
        database,
        osc,
        osm_base,
        limits,
        f"update_database failed to apply change {number} of the scenario.",
    )
    database.changes_applied = number


def _run_update(
    bin_dir: Path,
    database: Database,
    text: str,
    osm_base: str,
    limits: RunLimits | None,
    failure_message: str,
) -> None:
    """Run `update_database` on `database` with `text` on standard input."""
    record = run_binary(
        [
            str(bin_dir / "bin" / "update_database"),
            f"--db-dir={database.path}/",
            *database.db_type.flags,
            f"--version={osm_base}",
        ],
        text.strip(),
        limits,
    )
    if record.outcome is not Outcome.COMPLETED:
        raise DatabaseBuildError(
            f"{failure_message}\n{record.diagnosis()}\nInput:\n{text}"
        )
