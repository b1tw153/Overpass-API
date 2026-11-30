"""Derives the `osm_base` value of an import or a change from its elements."""

import re
import xml.etree.ElementTree as ET
from datetime import UTC, datetime

_TIMESTAMP_FORMAT = "%Y-%m-%dT%H:%M:%SZ"
_TIMESTAMP_SHAPE = re.compile(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z")
_ELEMENT_TYPES = frozenset({"node", "way", "relation"})


class TimestampError(Exception):
    """The data has a timestamp that is not valid, or is not well-formed XML."""


def newest_timestamp(text: str) -> str | None:
    """Return the newest `timestamp` attribute of the elements in `text`.

    `text` is OSM XML or OSC. All nodes, ways and relations count, wherever they
    are, including those inside `delete`. The timestamps are compared as times.

    Returns:
        The newest timestamp, written as it is in `text`, or None if no element
        has a timestamp.

    Raises:
        TimestampError: If `text` is not well-formed XML, or if a timestamp is
            not of the form `YYYY-MM-DDTHH:MM:SSZ` or not a valid date and time.
    """
    try:
        root = ET.fromstring(text.strip())
    except ET.ParseError as error:
        raise TimestampError(f"The data is not well-formed XML: {error}") from error
    newest: tuple[datetime, str] | None = None
    for element in root.iter():
        timestamp = element.get("timestamp")
        if element.tag not in _ELEMENT_TYPES or timestamp is None:
            continue
        where = f'The element <{element.tag} id="{element.get("id", "?")}">'
        moment = parse_timestamp(timestamp, where)
        if newest is None or moment > newest[0]:
            newest = (moment, timestamp)
    return newest[1] if newest else None


def parse_timestamp(text: str, where: str) -> datetime:
    """Parse a timestamp of the form `YYYY-MM-DDTHH:MM:SSZ`.

    Args:
        text: The timestamp.
        where: What has the timestamp. It starts the error message.

    Returns:
        The time, in UTC.

    Raises:
        TimestampError: If `text` is not of that form or not a valid date and
            time.
    """
    if _TIMESTAMP_SHAPE.fullmatch(text) is None:
        raise _invalid(text, where)
    try:
        return datetime.strptime(text, _TIMESTAMP_FORMAT).replace(tzinfo=UTC)
    except ValueError:
        raise _invalid(text, where) from None


def _invalid(text: str, where: str) -> TimestampError:
    """Return the error for the invalid timestamp `text` of `where`."""
    return TimestampError(
        f"{where} has the timestamp {text!r}, "
        "which is not of the form YYYY-MM-DDTHH:MM:SSZ."
    )
