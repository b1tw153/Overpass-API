"""Step definitions shared by the Overpass API test suites."""

from dataclasses import dataclass
from enum import Enum
from pathlib import Path


class DatabaseMode(Enum):
    """The kind of data a database keeps."""

    BASE = "base"
    META = "meta"
    ATTIC = "attic"


@dataclass(frozen=True)
class Database:
    """A database directory and the mode the database was built in."""

    directory: Path
    mode: DatabaseMode
    areas: bool
    base_version: str
    area_version: str


@dataclass(frozen=True)
class QueryResult:
    """The result of running a query using osm3s_query or the
    interpreter.
    """

    header: str
    body: str
    returncode: int
    stdout: str
    stderr: str
