"""Builds Overpass databases from OSM XML and applies changes to them."""

import enum
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from pathlib import Path

from lib.osm_base import TimestampError, newest_timestamp, parse_timestamp
from lib.run_record import Outcome
from lib.runner import RunLimits, run_binary

DEFAULT_OSM_BASE = "2012-09-12T06:55:00Z"
"""The `osm_base` value of an import whose elements have no timestamp."""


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
    """A database directory, the type that all its updates use and its state.

    `changes_applied` counts the changes that `apply_change` has applied.
    `osm_base` is the value that the database reports after its last update.
    """

    path: Path
    db_type: DatabaseType
    changes_applied: int = 0
    osm_base: str = DEFAULT_OSM_BASE


class OsmBaseSetting:
    """An explicit `osm_base` value that a scenario may set.

    While `override` is None, each import and change derives its `osm_base`
    from its elements. Once a value is set, it applies to the imports and
    changes that come after it.
    """

    def __init__(self) -> None:
        """Start without an override."""
        self.override: str | None = None


def build_database(
    bin_dir: Path,
    db_dir: Path,
    db_type: DatabaseType,
    osm_xml: str,
    osm_base_override: str | None = None,
    limits: RunLimits | None = None,
) -> Database:
    """Create `db_dir` and import `osm_xml` into a new database of `db_type`.

    The database reports the newest timestamp of the elements as `osm_base`,
    or `DEFAULT_OSM_BASE` if no element has a timestamp.

    Args:
        bin_dir: The directory that holds `bin/update_database`.
        db_dir: The database directory. It must not exist yet.
        db_type: The type of the database. Later changes use the same type.
        osm_xml: The elements to import, in OSM XML.
        osm_base_override: The value for `osm_base` instead of the derived one,
            or None to derive it.
        limits: The time and output limits of the import. The defaults apply
            if None.

    Returns:
        The new database.

    Raises:
        DatabaseBuildError: If an element comes after one of a later type, if
            a timestamp in `osm_xml` is not valid, or if `update_database` does
            not complete, including when it reaches a limit. The message holds
            the input and, for a run, its diagnosis.
    """
    _check_element_order(osm_xml, "The starting data")
    osm_base = _choose_osm_base(
        osm_base_override, osm_xml, "The starting data", DEFAULT_OSM_BASE
    )
    db_dir.mkdir(parents=True)
    database = Database(db_dir, db_type, osm_base=osm_base)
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
    osm_base_override: str | None = None,
    limits: RunLimits | None = None,
) -> None:
    """Apply a change in OSC format to `database`.

    The database then reports the newest timestamp of the elements in `osc`,
    including those in `delete`, as `osm_base`. If no element has a timestamp,
    the value stays as it was.
    Without an override, the newest timestamp must not be older than the
    current `osm_base`.

    Args:
        bin_dir: The directory that holds `bin/update_database`.
        database: The database to change. The change uses its type. A
            successful change raises its `changes_applied` by one and sets its
            `osm_base`.
        osc: The change, in OSC format, which is an `osmChange` element with
            `create`, `modify` and `delete` parts.
        osm_base_override: The value for `osm_base` instead of the derived one,
            or None to derive it.
        limits: The time and output limits of the change. The defaults apply
            if None.

    Raises:
        DatabaseBuildError: If an element comes after one of a later type, if
            a timestamp in `osc` is not valid, or if `update_database` does not
            complete, including when it reaches a limit. The message holds the
            number of the change, the input and, for a run, its diagnosis. The
            database stays as it was.
    """
    number = database.changes_applied + 1
    _check_element_order(osc, f"Change {number}")
    osm_base = _choose_osm_base(
        osm_base_override,
        osc,
        f"Change {number}",
        database.osm_base,
        check_not_older=True,
    )
    _run_update(
        bin_dir,
        database,
        osc,
        osm_base,
        limits,
        f"update_database failed to apply change {number} of the scenario.",
    )
    database.changes_applied = number
    database.osm_base = osm_base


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


def _choose_osm_base(
    override: str | None,
    text: str,
    where: str,
    fallback: str,
    check_not_older: bool = False,
) -> str:
    """Return the `osm_base` value for an import or a change with data `text`.

    An explicit `override`, even an empty one, wins over the newest timestamp
    in `text`. Without either, the value is `fallback`.

    Raises:
        DatabaseBuildError: If a timestamp in `text` is not valid, or if
            `check_not_older` is true, there is no override and the newest
            timestamp is older than `fallback`. `where` names the data in the
            message.
    """
    if override is not None:
        return override
    try:
        derived = newest_timestamp(text)
    except TimestampError as error:
        raise DatabaseBuildError(f"{where}: {error}\nInput:\n{text}") from error
    if derived is None:
        return fallback
    if check_not_older and _is_older(derived, fallback, where, text):
        raise DatabaseBuildError(
            f"{where} has newest timestamp {derived}, which is older than the "
            f"current osm_base {fallback}. The timestamps of a change must not "
            f"go back in time.\nInput:\n{text}"
        )
    return derived


def _is_older(timestamp: str, reference: str, where: str, text: str) -> bool:
    """Tell whether `timestamp` is earlier than `reference`, compared as times."""
    try:
        return parse_timestamp(timestamp, where) < parse_timestamp(
            reference, "The current osm_base"
        )
    except TimestampError as error:
        raise DatabaseBuildError(f"{where}: {error}\nInput:\n{text}") from error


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
