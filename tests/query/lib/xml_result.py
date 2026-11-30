"""Parses Overpass XML output into a model of header fields and elements."""

import re
import xml.etree.ElementTree as ET
from dataclasses import dataclass, field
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
The attribute `visible` is not listed. The parser accepts it only on a deleted
element, and checks it there.
Derived elements and `meta` are not listed. Derived elements keep all their
attributes, and so does `meta`.
"""

UNSUPPORTED_CHILDREN = frozenset({"remark"})
"""Children of `osm` that the parser does not support yet."""

ACTION_TYPES = frozenset({"create", "modify", "delete"})
"""The values of the `type` attribute of an `action` element."""

_WRAPPERS = {
    "modify": [["old", "new"]],
    "delete": [["old"], ["old", "new"]],
}
"""The children that a `modify` or `delete` action may hold, in order."""

_PLAIN_DECIMAL = re.compile(r"[+-]?\d+(\.\d+)?")


class XmlResultError(Exception):
    """The text is not well-formed XML or not Overpass XML."""


@dataclass(frozen=True)
class Position:
    """A latitude and a longitude, each written with seven decimal places."""

    lat: str
    lon: str


@dataclass(frozen=True)
class Bounds:
    """A bounding box, with its coordinates written with seven decimal places."""

    min_lat: str
    min_lon: str
    max_lat: str
    max_lon: str


@dataclass(frozen=True)
class Member:
    """One member of a relation.

    `out geom` adds the geometry of a member. A node member has a `position`.
    A way member has `geometry`, one entry for each `nd` child. An entry is
    None for a node that lies outside the bounding box of `out geom`. A
    relation member has neither. Neither field is part of the representation,
    so that a report names a member by its type, reference and role.
    """

    type: str
    ref: int
    role: str
    position: Position | None = field(default=None, repr=False)
    geometry: tuple[Position | None, ...] = field(default=(), repr=False)


@dataclass(frozen=True)
class Element:
    """An element of the result, identified by its type and ID.

    The type is `node`, `way`, `relation`, or the name of a derived element.
    `attributes` holds all attributes except `id`. Coordinates are written in
    one form with seven decimal places.

    A way or a relation can have `bounds` (`out bb` and `out geom`) or a
    `center` (`out center`), but not both. The positions of the nodes of a way
    are in `node_positions`, with one entry for each reference. An entry is
    None if the output has no position for the node, which happens without
    `out geom` and for a node outside the bounding box of `out geom`.
    """

    type: str
    id: int
    attributes: dict[str, str] = field(default_factory=dict)
    tags: list[tuple[str, str]] = field(default_factory=list)
    node_refs: list[int] = field(default_factory=list)
    members: list[Member] = field(default_factory=list)
    bounds: Bounds | None = None
    center: Position | None = None
    node_positions: list[Position | None] = field(default_factory=list)


@dataclass(frozen=True)
class Action:
    """One `action` element of a `diff` or `adiff` result.

    At least one of `old` and `new` is set. `create` has only `new`, the new
    element. `modify` has `old` and `new`, which are the same element in two
    versions. `delete` has `old`, the last version, and with `adiff` also `new`,
    a deleted element. A deleted element has `visible="false"` and no
    coordinates, tags, node references or members. No other element has
    `visible`.
    """

    type: str
    old: Element | None = None
    new: Element | None = None

    @property
    def subject(self) -> Element:
        """The element that the action concerns: `old` if present, else `new`."""
        element = self.old if self.old is not None else self.new
        if element is None:
            raise ValueError("An action needs an old or a new element.")
        return element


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
    """A parsed result: the header, the bounds and the body in output order.

    `bounds` is the `bounds` element that a global `[bbox:...]` setting writes
    after the header, or None. It is not a header field, because it belongs to
    the query and not to the build or the data.

    The body of a `diff` or `adiff` result is a list of actions. The body of
    any other result is a list of elements. A result never has both.
    """

    header: Header
    elements: list[Element]
    actions: list[Action] = field(default_factory=list)
    bounds: Bounds | None = None


def parse_xml_result(text: str) -> XmlResult:
    """Parse the XML output of a query.

    Whitespace between elements and the order of attributes do not matter.
    Coordinates are normalized, so `51.0` and `51.0000000` parse alike.

    Raises:
        XmlResultError: If the text is not well-formed XML, if the root element
            is not `osm` with the attributes `version` and `generator`, if
            `note`, `meta` or `bounds` appears twice, if `bounds` comes after an
            element or an action, if a child of `osm` is not supported, if an
            element has an attribute or a child that the model does not carry,
            if geometry appears where Overpass never writes it, if the body
            mixes elements and actions, or if an action does not follow the
            rules in `Action`.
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
    bounds: Bounds | None = None
    elements: list[Element] = []
    actions: list[Action] = []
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
        elif child.tag == "bounds":
            if bounds is not None:
                raise XmlResultError("The element <bounds> appears more than once.")
            if elements or actions:
                raise XmlResultError(
                    "The element <bounds> in <osm> comes after an element, "
                    "but Overpass writes it before the body."
                )
            bounds = _parse_bounds(child)
        elif child.tag in UNSUPPORTED_CHILDREN:
            raise XmlResultError(
                f"The element <{child.tag}> in <osm> is not supported."
            )
        elif child.tag == "action":
            actions.append(_parse_action(child))
        else:
            elements.append(_parse_element(child))
    if elements and actions:
        raise XmlResultError(
            "The body has both <action> elements and other elements, "
            "which Overpass never writes."
        )
    header = Header(
        version=root.attrib["version"],
        generator=root.attrib["generator"],
        note=note,
        meta=meta if meta is not None else {},
    )
    return XmlResult(header, elements, actions, bounds)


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
    _check_tail(node)


def _check_tail(node: ET.Element) -> None:
    """Fail if there is text after the end of `node`."""
    tail = (node.tail or "").strip()
    if tail:
        raise XmlResultError(f"The text {tail!r} after <{node.tag}> is not supported.")


def _check_attributes(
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


def _parse_action(node: ET.Element) -> Action:
    """Parse an `action` element and check that it is well formed."""
    _check_attributes(node, required={"type"})
    _check_text(node)
    action_type = node.attrib["type"]
    if action_type not in ACTION_TYPES:
        raise XmlResultError(
            f"The type of <action> is {action_type!r}, "
            "but it must be create, modify or delete."
        )
    if action_type == "create":
        if len(node) != 1 or node[0].tag in ("old", "new"):
            raise XmlResultError(
                'An <action type="create"> must hold exactly one element '
                "directly, without <old> or <new>."
            )
        return Action("create", new=_parse_element(node[0]))
    wrappers = [child.tag for child in node]
    allowed = _WRAPPERS[action_type]
    if wrappers not in allowed:
        wanted = " or ".join(
            " and ".join(f"<{tag}>" for tag in names) for names in allowed
        )
        found = ", ".join(f"<{tag}>" for tag in wrappers) or "nothing"
        raise XmlResultError(
            f'An <action type="{action_type}"> must hold {wanted}, '
            f"but it holds {found}."
        )
    for wrapper in node:
        _check_attributes(wrapper)
        _check_text(wrapper)
    old = _parse_wrapped_element(node[0], deleted=False)
    new = None
    if len(node) == 2:
        new = _parse_wrapped_element(node[1], deleted=action_type == "delete")
        if (old.type, old.id) != (new.type, new.id):
            raise XmlResultError(
                f"The <old> element is {old.type} {old.id}, "
                f"but the <new> element is {new.type} {new.id}."
            )
    return Action(action_type, old, new)


def _parse_wrapped_element(wrapper: ET.Element, deleted: bool) -> Element:
    """Parse the one element inside `<old>` or `<new>`.

    `deleted` says that the element is the deleted element of a `delete`
    action.
    """
    if len(wrapper) != 1:
        raise XmlResultError(
            f"The element <{wrapper.tag}> must hold exactly one element, "
            f"but it holds {len(wrapper)}."
        )
    return _parse_element(wrapper[0], deleted=deleted)


def _check_text(node: ET.Element) -> None:
    """Fail if `node`, a wrapper such as `<action>`, has text or a tail."""
    if (node.text or "").strip():
        raise XmlResultError(f"The element <{node.tag}> contains text.")
    _check_tail(node)


def _parse_element(node: ET.Element, deleted: bool = False) -> Element:
    """Parse a node, way, relation or derived element.

    A deleted element needs `visible="false"` and has no coordinates and no
    children. Any other element must not have `visible`.
    """
    _check_attributes(
        node,
        required={"id"},
        extra_allowed=frozenset({"visible"}) if deleted else frozenset(),
    )
    if deleted:
        _check_deleted(node)
    element_id = _parse_integer(node.attrib["id"], f"the id of <{node.tag}>")
    attributes = {
        name: normalize_coordinate(value) if name in COORDINATE_ATTRIBUTES else value
        for name, value in node.attrib.items()
        if name != "id"
    }
    parts = _ChildParts()
    for child in node:
        _check_attributes(child)
        _parse_child(node, element_id, child, parts)
    return Element(
        node.tag,
        element_id,
        attributes,
        parts.tags,
        parts.node_refs,
        parts.members,
        parts.bounds,
        parts.center,
        parts.node_positions,
    )


@dataclass
class _ChildParts:
    """What the children of one element contribute to the model."""

    tags: list[tuple[str, str]] = field(default_factory=list)
    node_refs: list[int] = field(default_factory=list)
    node_positions: list[Position | None] = field(default_factory=list)
    members: list[Member] = field(default_factory=list)
    bounds: Bounds | None = None
    center: Position | None = None
    body_seen: bool = False
    """True once a `tag`, `nd` or `member` child has been read."""


def _parse_child(
    node: ET.Element, element_id: int, child: ET.Element, parts: _ChildParts
) -> None:
    """Add the child `child` of a node, way or relation to `parts`."""
    if child.tag in ("bounds", "center") and node.tag in ("way", "relation"):
        _parse_geometry_summary(node, child, parts)
        return
    parts.body_seen = True
    if child.tag == "tag":
        parts.tags.append((_required(child, "k"), _required(child, "v")))
    elif child.tag == "nd" and node.tag == "way":
        _check_plain_text(child, allow_text=False)
        parts.node_refs.append(
            _parse_integer(_required(child, "ref"), "the ref of <nd>")
        )
        parts.node_positions.append(_parse_optional_position(child))
    elif child.tag == "member" and node.tag == "relation":
        parts.members.append(_parse_member(child))
    else:
        raise XmlResultError(
            f'The element <{node.tag} id="{element_id}"> contains '
            f"<{child.tag}>, which the parser does not support."
        )


def _parse_geometry_summary(
    node: ET.Element, child: ET.Element, parts: _ChildParts
) -> None:
    """Add a `bounds` or `center` child of a way or relation to `parts`.

    Overpass writes at most one of the two, and before all other children.
    """
    name = f"<{child.tag}> in <{node.tag}>"
    if parts.body_seen:
        raise XmlResultError(
            f"The element {name} comes after a tag, node reference or member, "
            "but Overpass writes it first."
        )
    if parts.bounds is not None or parts.center is not None:
        raise XmlResultError(
            f"The element {name} follows another <bounds> or <center>, "
            "but Overpass writes at most one."
        )
    _check_plain_text(child, allow_text=False)
    if child.tag == "bounds":
        parts.bounds = _parse_bounds(child)
    else:
        parts.center = _parse_position(child)


def _parse_member(node: ET.Element) -> Member:
    """Parse a `member` element with the geometry that `out geom` adds.

    A node member has `lat` and `lon` or neither. A way member has `nd`
    children, which have `lat` and `lon` or neither and no `ref`. A relation
    member has no geometry.
    """
    member_type = _required(node, "type")
    ref = _parse_integer(_required(node, "ref"), "the ref of <member>")
    role = node.get("role", "")
    position = _parse_optional_position(node)
    name = f'<member type="{member_type}" ref="{ref}">'
    if position is not None and member_type != "node":
        raise XmlResultError(f"The element {name} has lat and lon, but is not a node.")
    if len(node) > 0 and member_type != "way":
        raise XmlResultError(f"The element {name} has children, but is not a way.")
    _check_text(node)
    geometry = []
    for child in node:
        if child.tag != "nd":
            raise XmlResultError(
                f"The element {name} contains <{child.tag}>, "
                "which the parser does not support."
            )
        _check_attributes(child)
        if "ref" in child.attrib:
            raise XmlResultError(f"A <nd> in {name} has a ref attribute.")
        _check_plain_text(child, allow_text=False)
        geometry.append(_parse_optional_position(child))
    return Member(member_type, ref, role, position, tuple(geometry))


def _parse_bounds(node: ET.Element) -> Bounds:
    """Parse a `bounds` element, which needs all four coordinates."""
    _check_attributes(node, required={"minlat", "minlon", "maxlat", "maxlon"})
    _check_plain_text(node, allow_text=False)
    return Bounds(
        normalize_coordinate(node.attrib["minlat"]),
        normalize_coordinate(node.attrib["minlon"]),
        normalize_coordinate(node.attrib["maxlat"]),
        normalize_coordinate(node.attrib["maxlon"]),
    )


def _parse_position(node: ET.Element) -> Position:
    """Parse the `lat` and `lon` attributes of `node`, which both must exist."""
    lat = _required(node, "lat")
    lon = _required(node, "lon")
    return Position(normalize_coordinate(lat), normalize_coordinate(lon))


def _parse_optional_position(node: ET.Element) -> Position | None:
    """Parse the `lat` and `lon` attributes of `node`.

    Returns None if both are absent. One without the other is an error.
    """
    if "lat" not in node.attrib and "lon" not in node.attrib:
        return None
    return _parse_position(node)


def _check_deleted(node: ET.Element) -> None:
    """Fail if `node` is not a bare element with `visible="false"`."""
    name = f'<{node.tag} id="{node.get("id")}">'
    if node.get("visible") != "false":
        raise XmlResultError(f'The deleted element {name} must have visible="false".')
    if COORDINATE_ATTRIBUTES & node.attrib.keys() or len(node) > 0:
        raise XmlResultError(
            f"The deleted element {name} must have no coordinates "
            "and no tags, node references or members."
        )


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
