"""Builds Overpass databases from OSM XML and applies changes to them."""

import enum
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from pathlib import Path

from lib.osm3s import run_osm3s_query_clone, run_osm3s_query_rules
from lib.run_record import Outcome, RunRecord
from lib.runner import RunLimits, run_binary
from lib.standard_error import normalize_stderr

DATABASE_TIMESTAMP = "mock-up-init"
"""The default `--version` value of every import and change.

Overpass reports it as `osm_base` in the header of a result. Most old runners
pass the same value, so that expected results copied from the old suite apply
unchanged. A scenario whose old runner passes none drops it.
"""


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

    @property
    def dispatcher_options(self) -> list[str]:
        """The `dispatcher` options for a database of this type.

        A meta database needs `--meta`. A base database needs no option. No
        old case runs a dispatcher on an attic database, so none is supported.

        Raises:
            ValueError: For an attic database.
        """
        if self is DatabaseType.ATTIC:
            raise ValueError(
                "The suite starts no dispatcher for an attic database, "
                "because no old case needs one."
            )
        return ["--meta"] if self is DatabaseType.META else []


@dataclass
class Database:
    """A database directory, the type that all its updates use and its state.

    `changes_applied` counts the changes that `apply_change` has applied.
    `timestamp` is the `--version` value of every import and change, or None
    for no option.
    """

    path: Path
    db_type: DatabaseType
    changes_applied: int = 0
    timestamp: str | None = DATABASE_TIMESTAMP


def build_database(
    bin_dir: Path,
    db_dir: Path,
    db_type: DatabaseType,
    osm_xml: str,
    limits: RunLimits | None = None,
    timestamp: str | None = DATABASE_TIMESTAMP,
) -> Database:
    """Create `db_dir` and import `osm_xml` into a new database of `db_type`.

    The database reports `timestamp` as `osm_base`. If it is None, the import
    passes no `--version`, and `osm_base` is empty.

    Args:
        bin_dir: The directory that holds `bin/update_database`.
        db_dir: The database directory. It must not exist yet.
        db_type: The type of the database. Later changes use the same type.
        osm_xml: The elements to import, in OSM XML.
        limits: The time and output limits of the import. The defaults apply
            if None.
        timestamp: The `--version` value of the import and of every later
            change, or None for none.

    Returns:
        The new database.

    Raises:
        DatabaseBuildError: If an element comes after one of a later type, or
            if `update_database` does not complete, including when it reaches a
            limit. The message holds the input and, for a run, its diagnosis.
    """
    _check_element_order(osm_xml, "The starting data")
    db_dir.mkdir(parents=True)
    database = Database(db_dir, db_type, timestamp=timestamp)
    _run_update(
        bin_dir,
        database,
        osm_xml,
        limits,
        "update_database failed to import the starting data.",
    )
    return database


def clone_database(
    bin_dir: Path,
    database: Database,
    clone_dir: Path,
    limits: RunLimits | None = None,
) -> RunRecord:
    """Clone `database` into the new directory `clone_dir` with `osm3s_query`.

    If the run completes, `database` then points to the clone, so that later
    runs use it. If it does not, `database` stays as it was.

    Args:
        bin_dir: The directory that holds `bin/osm3s_query`.
        database: The database to clone.
        clone_dir: The directory of the clone. It must not exist yet.
        limits: The time and output limits of the run. The defaults apply if
            None.

    Returns:
        The record of the run.

    Raises:
        DatabaseBuildError: If `clone_dir` exists already or cannot be created.
    """
    try:
        clone_dir.mkdir(parents=True)
    except OSError as error:
        raise DatabaseBuildError(
            f"The directory {clone_dir} for the clone cannot be created. {error}"
        ) from error
    record = run_osm3s_query_clone(bin_dir, database.path, clone_dir, limits)
    if record.outcome is Outcome.COMPLETED:
        database.path = clone_dir
    return record


def clone_database_cleanly(
    bin_dir: Path,
    database: Database,
    clone_dir: Path,
    limits: RunLimits | None = None,
) -> None:
    """Clone `database` as `clone_database` does and require a clean run.

    The run must complete, and its standard error must hold nothing once
    remarks are removed.

    Raises:
        DatabaseBuildError: If the run does not complete, if its standard error
            holds more than remarks, or for the reasons of `clone_database`.
            The message holds the diagnosis of the run, and `database` stays as
            it was.
    """
    original_path = database.path
    record = clone_database(bin_dir, database, clone_dir, limits)
    if record.outcome is Outcome.COMPLETED and not normalize_stderr(record.stderr):
        return
    database.path = original_path
    raise DatabaseBuildError(
        "osm3s_query failed to clone the database. The run must complete with "
        f"an empty standard error, remarks aside.\n{record.diagnosis()}"
    )


AREA_FILES = ("area_tags_local.bin", "area_blocks.bin")
"""The files of an area database that a query opens, also if it is empty."""


def create_empty_area_files(database: Database) -> None:
    """Create the files `area_tags_local.bin` and `area_blocks.bin`, empty.

    The files go in the directory of `database`. Together they form an area
    database with no areas. A query with `is_in` or the `area` filter fails
    without them, even when it needs no area. The old runner creates them in
    the same way (run_unittests_implicit_areas.sh, lines 114 and 115).

    Raises:
        DatabaseBuildError: If a file exists already.
    """
    for name in AREA_FILES:
        path = database.path / name
        if path.exists():
            raise DatabaseBuildError(f"The area file {path} exists already.")
        path.touch()


def build_areas(
    bin_dir: Path,
    database: Database,
    rules: str,
    limits: RunLimits | None = None,
) -> None:
    """Build the areas of `database` from `rules` with `osm3s_query --rules`.

    The run must complete, and its standard error must hold nothing once
    remarks are removed. Otherwise a broken area build could be mistaken for a
    wrong query result.

    Args:
        bin_dir: The directory that holds `bin/osm3s_query`.
        database: The database whose areas are built.
        rules: The rules, as an XML query with `make-area` statements.
        limits: The time and output limits of the run. The defaults apply if
            None.

    Raises:
        DatabaseBuildError: If the run does not complete or its standard error
            holds more than remarks. The message holds the rules and the
            diagnosis of the run.
    """
    record = run_osm3s_query_rules(bin_dir, database.path, rules, limits)
    if record.outcome is Outcome.COMPLETED and not normalize_stderr(record.stderr):
        return
    raise DatabaseBuildError(
        "osm3s_query failed to build the areas. The run must complete with an "
        f"empty standard error, remarks aside.\n{record.diagnosis()}\n"
        f"Rules:\n{rules}"
    )


def apply_change(
    bin_dir: Path,
    database: Database,
    osc: str,
    limits: RunLimits | None = None,
) -> None:
    """Apply a change in OSC format to `database`.

    Args:
        bin_dir: The directory that holds `bin/update_database`.
        database: The database to change. The change uses its type. A
            successful change raises its `changes_applied` by one.
        osc: The change, in OSC format, which is an `osmChange` element with
            `create`, `modify` and `delete` parts.
        limits: The time and output limits of the change. The defaults apply
            if None.

    Raises:
        DatabaseBuildError: If an element comes after one of a later type, or
            if `update_database` does not complete, including when it reaches a
            limit. The message holds the number of the change, the input and,
            for a run, its diagnosis. The database stays as it was.
    """
    number = database.changes_applied + 1
    _check_element_order(osc, f"Change {number}")
    _run_update(
        bin_dir,
        database,
        osc,
        limits,
        f"update_database failed to apply change {number} of the scenario.",
    )
    database.changes_applied = number


_TYPE_RANK = {"node": 0, "way": 1, "relation": 2}
"""The position of each element type in the required order of the data."""


def _check_element_order(text: str, where: str) -> None:
    """Fail if an element comes after one of a later type.

    Nodes must come before ways and ways before relations, across all the
    `create`, `modify` and `delete` blocks of a change. `update_database` drops
    a node that comes after a way, without a message. Text that is not
    well-formed XML is not checked here.

    Raises:
        DatabaseBuildError: Naming the data as `where`, the element that is out
            of order and the element of a later type that came before it.
    """
    try:
        root = ET.fromstring(text.strip())
    except ET.ParseError:
        return
    latest: ET.Element | None = None
    for element in root.iter():
        if element.tag not in _TYPE_RANK:
            continue
        if latest is not None and _TYPE_RANK[element.tag] < _TYPE_RANK[latest.tag]:
            raise DatabaseBuildError(
                f"{where}: The element {_describe(element)} comes after "
                f"{_describe(latest)}. Nodes must come before ways, and ways "
                f"before relations.\nInput:\n{text}"
            )
        if latest is None or _TYPE_RANK[element.tag] >= _TYPE_RANK[latest.tag]:
            latest = element


def _describe(element: ET.Element) -> str:
    """Write an element as `node 1`."""
    return f"{element.tag} {element.get('id', '?')}"


def _run_update(
    bin_dir: Path,
    database: Database,
    text: str,
    limits: RunLimits | None,
    failure_message: str,
) -> None:
    """Run `update_database` on `database` with `text` on standard input."""
    record = run_binary(
        [
            str(bin_dir / "bin" / "update_database"),
            f"--db-dir={database.path}/",
            *database.db_type.flags,
            *(
                []
                if database.timestamp is None
                else [f"--version={database.timestamp}"]
            ),
        ],
        text.strip(),
        limits,
    )
    if record.outcome is not Outcome.COMPLETED:
        raise DatabaseBuildError(
            f"{failure_message}\n{record.diagnosis()}\nInput:\n{text}"
        )
