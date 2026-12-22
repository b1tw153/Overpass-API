"""Data types that describe a test database."""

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
    """A test database and the versions its query output should report.

    The base version is the timestamp of the latest data. The area
    version is the timestamp of the data that the areas were generated
    from. It is None for a database without area generation.
    """

    directory: Path
    mode: DatabaseMode
    base_version: str
    area_version: str | None
