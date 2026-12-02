"""Shared checks and number parsing for the Overpass XML parsers."""

import re
import xml.etree.ElementTree as ET
from decimal import Decimal, InvalidOperation

COORDINATE_ATTRIBUTES = frozenset({"lat", "lon"})
"""Attributes of an element that hold degrees. They are normalized."""

DECIMAL_PLACES = 7
"""Overpass writes coordinates with this many decimal places."""

UNITS_PER_DEGREE = 10**DECIMAL_PLACES
"""The number of whole units of 0.0000001 degrees in one degree."""

META_ATTRIBUTES = frozenset({"version", "timestamp", "changeset", "uid", "user"})
"""The metadata attributes that `out meta` adds to nodes, ways and relations."""

ALLOWED_ATTRIBUTES = {
    "osm": frozenset({"version", "generator"}),
    "note": frozenset(),
    "action": frozenset({"type"}),
    "old": frozenset(),
    "new": frozenset(),
    "node": frozenset({"id", "lat", "lon"}) | META_ATTRIBUTES,
    "way": frozenset({"id"}) | META_ATTRIBUTES,
    "relation": frozenset({"id"}) | META_ATTRIBUTES,
    "tag": frozenset({"k", "v"}),
    "nd": frozenset({"ref", "lat", "lon"}),
    "member": frozenset({"type", "ref", "role", "lat", "lon"}),
    "bounds": frozenset({"minlat", "minlon", "maxlat", "maxlon"}),
    "center": frozenset({"lat", "lon"}),
}
"""The attributes that the model carries. Any other attribute is an error.

Nodes, ways and relations also allow the attributes in `META_ATTRIBUTES`.
The `visible` attribute is not listed. The parser accepts it only on a deleted
element, and checks it there.
Derived elements and `meta` are not listed. Derived elements keep all their
attributes, and so does `meta`.
"""

_PLAIN_DECIMAL = re.compile(r"[+-]?\d+(\.\d+)?")


class XmlResultError(Exception):
    """The text is not well-formed XML or not Overpass XML."""


def check_leaf(node: ET.Element, allow_text: bool) -> None:
    """Fail unless `node` is a leaf: an element without child elements.

    Text inside the element is allowed only if `allow_text` is true. Text after
    the element is never allowed. Whitespace is ignored.
    """
    if len(node) > 0:
        raise XmlResultError(
            f"The element <{node.tag}> contains <{node[0].tag}>, "
            "which the parser does not support."
        )
    if not allow_text and (node.text or "").strip():
        raise XmlResultError(f"The element <{node.tag}> contains text.")
    check_tail(node)


def check_tail(node: ET.Element) -> None:
    """Fail if there is text after the end of `node`."""
    tail = (node.tail or "").strip()
    if tail:
        raise XmlResultError(f"The text {tail!r} after <{node.tag}> is not supported.")


def check_attributes(
    node: ET.Element,
    required: set[str] | None = None,
    extra_allowed: frozenset[str] = frozenset(),
) -> None:
    """Fail if `node` has an attribute that the model does not carry.

    Elements that are not in `ALLOWED_ATTRIBUTES` are not checked. The
    attributes in `extra_allowed` are allowed in addition. A missing attribute
    from `required` also fails.
    """
    allowed = ALLOWED_ATTRIBUTES.get(node.tag)
    if allowed is not None:
        for name in node.attrib:
            if name not in allowed and name not in extra_allowed:
                raise XmlResultError(
                    f"The element <{node.tag}> has the attribute {name}, "
                    "which the parser does not support."
                )
    for name in required or set():
        if name not in node.attrib:
            raise XmlResultError(f"The element <{node.tag}> has no {name} attribute.")


def check_wrapper(node: ET.Element) -> None:
    """Fail if `node` has text inside or after it, but allow child elements.

    It is for elements that exist to hold other elements, such as `<action>`
    and `<member>`. Whitespace is ignored.
    """
    if (node.text or "").strip():
        raise XmlResultError(f"The element <{node.tag}> contains text.")
    check_tail(node)


def require_attribute(node: ET.Element, name: str) -> str:
    """Return a required attribute of `node`."""
    value = node.get(name)
    if value is None:
        raise XmlResultError(f"An element <{node.tag}> has no {name} attribute.")
    return value


def parse_integer(text: str, what: str) -> int:
    """Parse an integer, naming `what` in the error message."""
    try:
        return int(text)
    except ValueError as error:
        raise XmlResultError(f"{what} is not an integer: {text!r}") from error


def normalize_coordinate(text: str) -> str:
    """Write a coordinate with exactly seven decimal places.

    The coordinate is converted to a whole number of units of 0.0000001
    degrees, so `-0.0` and `0.0` give the same text.

    Raises:
        XmlResultError: If the text is not a plain decimal number, such as
            `51.5` or `-7`, or if it has more than seven decimal places that
            are not zero. NaN, infinite values and exponent forms are errors.
    """
    try:
        value = Decimal(text)
    except InvalidOperation as error:
        raise XmlResultError(f"A coordinate is not a number: {text!r}") from error
    if not value.is_finite():
        raise XmlResultError(f"A coordinate is not a finite number: {text!r}")
    if _PLAIN_DECIMAL.fullmatch(text) is None:
        raise XmlResultError(f"A coordinate is not a plain decimal number: {text!r}")
    scaled = value.scaleb(DECIMAL_PLACES)
    units = int(scaled)
    if scaled != units:
        raise XmlResultError(
            f"The coordinate {text!r} has more than {DECIMAL_PLACES} decimal places."
        )
    sign = "-" if units < 0 else ""
    whole, fraction = divmod(abs(units), UNITS_PER_DEGREE)
    return f"{sign}{whole}.{fraction:0{DECIMAL_PLACES}d}"
