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
    for node in root.iter():
        text_value = node.get("timestamp")
        if node.tag not in _ELEMENT_TYPES or text_value is None:
            continue
        moment = _parse_timestamp(text_value, node)
        if newest is None or moment > newest[0]:
            newest = (moment, text_value)
    return newest[1] if newest else None


def _parse_timestamp(text: str, node: ET.Element) -> datetime:
    """Parse one timestamp, naming `node` in the error message."""
    try:
        if _TIMESTAMP_SHAPE.fullmatch(text) is None:
            raise ValueError
        return datetime.strptime(text, _TIMESTAMP_FORMAT).replace(tzinfo=UTC)
    except ValueError:
        raise TimestampError(
            f'The element <{node.tag} id="{node.get("id", "?")}"> has the timestamp '
            f"{text!r}, which is not of the form YYYY-MM-DDTHH:MM:SSZ."
        ) from None
