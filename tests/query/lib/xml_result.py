"""Parses Overpass XML output into a model of header fields and elements."""

import re
import xml.etree.ElementTree as ET
from dataclasses import dataclass, field
from decimal import Decimal, InvalidOperation

COORDINATE_ATTRIBUTES = frozenset({"lat", "lon"})
"""Attributes that hold degrees. They are normalized to seven decimal places."""

DECIMAL_PLACES = 7
"""Overpass writes coordinates with this many decimal places."""

UNITS_PER_DEGREE = 10**DECIMAL_PLACES
"""The number of whole units of 0.0000001 degrees in one degree."""

META_ATTRIBUTES = frozenset({"version", "timestamp", "changeset", "uid", "user"})
"""The metadata attributes that `out meta` adds to nodes, ways and relations."""

ALLOWED_ATTRIBUTES = {
    "osm": frozenset({"version", "generator"}),
    "note": frozenset(),
    "node": frozenset({"id", "lat", "lon"}) | META_ATTRIBUTES,
    "way": frozenset({"id"}) | META_ATTRIBUTES,
    "relation": frozenset({"id"}) | META_ATTRIBUTES,
    "tag": frozenset({"k", "v"}),
    "nd": frozenset({"ref"}),
    "member": frozenset({"type", "ref", "role"}),
}
"""The attributes that the model carries. Any other attribute is an error.

Nodes, ways and relations also allow the attributes in `META_ATTRIBUTES`.
Derived elements and `meta` are not listed. Derived elements keep all their
attributes, and so does `meta`.
"""

UNSUPPORTED_CHILDREN = frozenset({"remark", "bounds"})
"""Children of `osm` that the parser does not support yet."""

_PLAIN_DECIMAL = re.compile(r"[+-]?\d+(\.\d+)?")


class XmlResultError(Exception):
    """The text is not well-formed XML or not Overpass XML."""


@dataclass(frozen=True)
class Member:
    """One member of a relation."""

    type: str
    ref: int
    role: str


@dataclass(frozen=True)
class Element:
    """An element of the result, identified by its type and ID.

    The type is `node`, `way`, `relation`, or the name of a derived element.
    `attributes` holds all attributes except `id`. Coordinates are written in
    one form with seven decimal places.
    """

    type: str
    id: int
    attributes: dict[str, str] = field(default_factory=dict)
    tags: list[tuple[str, str]] = field(default_factory=list)
    node_refs: list[int] = field(default_factory=list)
    members: list[Member] = field(default_factory=list)


@dataclass(frozen=True)
class Header:
    """The header fields of a result.

    `meta` holds the attributes of the `meta` element, such as `osm_base`.
    `note` is the exact text of the `note` element, or None if there is none.
    """

    version: str
    generator: str
    note: str | None
    meta: dict[str, str]


@dataclass(frozen=True)
class XmlResult:
    """A parsed result: the header and the elements in output order."""

    header: Header
    elements: list[Element]


def parse_xml_result(text: str) -> XmlResult:
    """Parse the XML output of a query.

    Whitespace between elements and the order of attributes do not matter.
    Coordinates are normalized, so `51.0` and `51.0000000` parse alike.

    Raises:
        XmlResultError: If the text is not well-formed XML, if the root element
            is not `osm` with the attributes `version` and `generator`, if
            `note` or `meta` appears twice, if a child of `osm` is not
            supported, or if an element has an attribute or a child that the
            model does not carry.
    """
    try:
        root = ET.fromstring(text.strip())
    except ET.ParseError as error:
        raise XmlResultError(f"The text is not well-formed XML: {error}") from error
    if root.tag != "osm":
        raise XmlResultError(
            f"The root element is <{root.tag}>, but Overpass XML has <osm>."
        )
    _check_attributes(root, required={"version", "generator"})
    note: str | None = None
    meta: dict[str, str] | None = None
    elements: list[Element] = []
    for child in root:
        if child.tag == "note":
            if note is not None:
                raise XmlResultError("The element <note> appears more than once.")
            _check_attributes(child)
            _check_plain_text(child, allow_text=True)
            note = child.text or ""
        elif child.tag == "meta":
            if meta is not None:
                raise XmlResultError("The element <meta> appears more than once.")
            _check_plain_text(child, allow_text=False)
            meta = dict(child.attrib)
        elif child.tag in UNSUPPORTED_CHILDREN:
            raise XmlResultError(
                f"The element <{child.tag}> in <osm> is not supported."
            )
        else:
            elements.append(_parse_element(child))
    header = Header(
        version=root.attrib["version"],
        generator=root.attrib["generator"],
        note=note,
        meta=meta if meta is not None else {},
    )
    return XmlResult(header, elements)


def _check_plain_text(node: ET.Element, allow_text: bool) -> None:
    """Fail if `node` has a child element, stray text or text it may not have.

    Whitespace after the element is allowed. Text inside the element is allowed
    only if `allow_text` is true.
    """
    if len(node) > 0:
        raise XmlResultError(
            f"The element <{node.tag}> contains <{node[0].tag}>, "
            "which the parser does not support."
        )
    if not allow_text and (node.text or "").strip():
        raise XmlResultError(f"The element <{node.tag}> contains text.")
    tail = (node.tail or "").strip()
    if tail:
        raise XmlResultError(f"The text {tail!r} after <{node.tag}> is not supported.")


def _check_attributes(node: ET.Element, required: set[str] | None = None) -> None:
    """Fail if `node` has an attribute that the model does not carry.

    Elements that are not in `ALLOWED_ATTRIBUTES` are not checked. A missing
    attribute from `required` also fails.
    """
    allowed = ALLOWED_ATTRIBUTES.get(node.tag)
    if allowed is not None:
        for name in node.attrib:
            if name not in allowed:
                raise XmlResultError(
                    f"The element <{node.tag}> has the attribute {name}, "
                    "which the parser does not support."
                )
    for name in required or set():
        if name not in node.attrib:
            raise XmlResultError(f"The element <{node.tag}> has no {name} attribute.")


def _parse_element(node: ET.Element) -> Element:
    """Parse a node, way, relation or derived element."""
    _check_attributes(node, required={"id"})
    element_id = _parse_integer(node.attrib["id"], f"the id of <{node.tag}>")
    attributes = {
        name: normalize_coordinate(value) if name in COORDINATE_ATTRIBUTES else value
        for name, value in node.attrib.items()
        if name != "id"
    }
    tags: list[tuple[str, str]] = []
    node_refs: list[int] = []
    members: list[Member] = []
    for child in node:
        _check_attributes(child)
        if child.tag == "tag":
            tags.append((_required(child, "k"), _required(child, "v")))
        elif child.tag == "nd" and node.tag == "way":
            node_refs.append(_parse_integer(_required(child, "ref"), "the ref of <nd>"))
        elif child.tag == "member" and node.tag == "relation":
            members.append(
                Member(
                    _required(child, "type"),
                    _parse_integer(_required(child, "ref"), "the ref of <member>"),
                    child.get("role", ""),
                )
            )
        else:
            raise XmlResultError(
                f'The element <{node.tag} id="{element_id}"> contains '
                f"<{child.tag}>, which the parser does not support."
            )
    return Element(node.tag, element_id, attributes, tags, node_refs, members)


def _required(node: ET.Element, name: str) -> str:
    """Return a required attribute of `node`."""
    value = node.get(name)
    if value is None:
        raise XmlResultError(f"An element <{node.tag}> has no {name} attribute.")
    return value


def _parse_integer(text: str, what: str) -> int:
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
