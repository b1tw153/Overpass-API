"""Parses Overpass XML output into a model of header fields and elements."""

import xml.etree.ElementTree as ET
from dataclasses import dataclass, field

from lib.xml_checks import (
    COORDINATE_ATTRIBUTES,
    XmlResultError,
    check_attributes,
    check_leaf,
    check_wrapper,
    normalize_coordinate,
    parse_integer,
    require_attribute,
)
from lib.xml_geometry import (
    GEOMETRY_TAGS,
    Bounds,
    DerivedGeometry,
    GeometrySummary,
    Member,
    Position,
    parse_bounds,
    parse_derived_geometry,
    parse_geometry_summary,
    parse_member,
    parse_optional_position,
)

UNSUPPORTED_CHILDREN = frozenset({"remark"})
"""Children of `osm` that the parser does not support yet."""

ACTION_TYPES = frozenset({"create", "modify", "delete", "show_initial", "show_final"})
"""The values of the `type` attribute of an `action` element."""

_DIRECT_ACTION_TYPES = frozenset({"create", "show_initial", "show_final"})
"""The action types that hold one element directly, without `old` or `new`."""

_READ_TYPES = ("node", "way", "relation")
"""The element types that a query reads from the database."""

_WRAPPERS = {
    "modify": [["old", "new"]],
    "delete": [["old"], ["old", "new"]],
}
"""The children that a `modify` or `delete` action may hold, in order."""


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

    A derived element can have a `geometry`, a tree of groups, vertices,
    linestrings and a point. It is None if the element has none. Nodes, ways
    and relations never have it.

    `has_geometry_key` is true if a way in JSON has the key `geometry`. JSON
    writes the key for `out geom`, also when every entry is `null`, so a way
    without the key and a way whose positions are all None differ. XML has no
    such marker, and the XML parser leaves it false.
    """

    type: str
    id: int
    attributes: dict[str, str] = field(default_factory=dict)
    tags: list[tuple[str, str]] = field(default_factory=list)
    node_refs: list[int] = field(default_factory=list)
    members: list[Member] = field(default_factory=list)
    bounds: Bounds | None = None
    center: Position | None = None
    node_positions: tuple[Position | None, ...] = ()
    geometry: DerivedGeometry | None = None
    has_geometry_key: bool = False


@dataclass(frozen=True)
class Action:
    """One `action` element of a `diff` or `adiff` result.

    At least one of `old` and `new` is set. `create` has only `new`, the new
    element. `modify` has `old` and `new`, which are the same element in two
    versions. `show_initial` and `show_final` have only `new`, like `create`.
    `delete` has `old`, the last version, and with `adiff` also `new`,
    a deleted element. A deleted element has `visible="false"` if the element
    was deleted, or `visible="true"` if it still exists but left the result, as
    `print_deleted` in `src/overpass_api/output_formats/output_xml.cc` writes
    it for the actions `erase` and `push_away`. It has no coordinates, tags,
    node references or members. No other element has `visible`.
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


def parse_xml_result(text: str, header_required: bool = True) -> XmlResult:
    """Parse the XML output of a query.

    Whitespace between elements and the order of attributes do not matter.
    Coordinates are normalized, so `51.0` and `51.0000000` parse alike.

    Args:
        text: The XML text.
        header_required: Whether the root element must have the `version` and
            `generator` attributes. If false, a missing attribute reads as
            an empty text. The `note` and `meta` elements are optional either
            way.

    Raises:
        XmlResultError: If the text is not well-formed XML, if the root element
            is not `osm`, if it lacks `version` or `generator` and
            `header_required` is true, if `note`, the header `meta` or `bounds`
            appears twice, if these three are not in this order, if one of
            them comes after an element or an action, if the header
            `meta` has no `osm_base`, if a child of `osm` is not supported, if
            an element has an attribute or a child that the model does not
            carry, if there is text other than whitespace outside `note`, if a
            tag comes before an `nd` or a `member`,
            if geometry appears where Overpass never writes it or does not
            follow the forms in `parse_derived_geometry`, if the body mixes
            elements and actions, or if an action does not follow the rules in
            `Action`.
    """
    try:
        root = ET.fromstring(text.strip())
    except ET.ParseError as error:
        raise XmlResultError(f"The text is not well-formed XML: {error}") from error
    if root.tag != "osm":
        raise XmlResultError(
            f"The root element is <{root.tag}>, but Overpass XML has <osm>."
        )
    check_attributes(
        root, required={"version", "generator"} if header_required else None
    )
    check_wrapper(root)
    note: str | None = None
    meta: dict[str, str] | None = None
    bounds: Bounds | None = None
    elements: list[Element] = []
    actions: list[Action] = []
    for child in root:
        if child.tag == "note":
            if note is not None:
                raise XmlResultError("The element <note> appears more than once.")
            if meta is not None or bounds is not None or elements or actions:
                raise XmlResultError(
                    "The element <note> in <osm> comes after <meta>, <bounds> or "
                    "an element, but Overpass writes it first."
                )
            check_attributes(child)
            check_leaf(child, allow_text=True)
            note = child.text or ""
        elif child.tag == "meta" and "id" not in child.attrib:
            # A `meta` element with an id is a derived element, such as the
            # result of `make meta`, and is parsed below like any other.
            if meta is not None:
                raise XmlResultError("The element <meta> appears more than once.")
            if elements or actions:
                raise XmlResultError(
                    "The element <meta> in <osm> comes after an element, "
                    "but Overpass writes it before the body."
                )
            if bounds is not None:
                raise XmlResultError(
                    "The element <meta> in <osm> comes after <bounds>, "
                    "but Overpass writes it before."
                )
            require_attribute(child, "osm_base")
            check_leaf(child, allow_text=False)
            meta = dict(child.attrib)
        elif child.tag == "bounds":
            if bounds is not None:
                raise XmlResultError("The element <bounds> appears more than once.")
            if elements or actions:
                raise XmlResultError(
                    "The element <bounds> in <osm> comes after an element, "
                    "but Overpass writes it before the body."
                )
            check_attributes(child)
            bounds = parse_bounds(child)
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
        version=root.attrib.get("version", ""),
        generator=root.attrib.get("generator", ""),
        note=note,
        meta=meta if meta is not None else {},
    )
    return XmlResult(header, elements, actions, bounds)


def _parse_action(node: ET.Element) -> Action:
    """Parse an `action` element and check that it is well formed."""
    check_attributes(node, required={"type"})
    check_wrapper(node)
    action_type = node.attrib["type"]
    if action_type not in ACTION_TYPES:
        raise XmlResultError(
            f"The type of <action> is {action_type!r}, "
            "but it must be create, modify, delete, show_initial or show_final."
        )
    if action_type in _DIRECT_ACTION_TYPES:
        if len(node) != 1 or node[0].tag in ("old", "new"):
            raise XmlResultError(
                f'An <action type="{action_type}"> must hold exactly one element '
                "directly, without <old> or <new>."
            )
        return Action(action_type, new=_parse_element(node[0]))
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
        check_attributes(wrapper)
        check_wrapper(wrapper)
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


def _parse_element(node: ET.Element, deleted: bool = False) -> Element:
    """Parse a node, way, relation or derived element.

    A deleted element needs `visible="false"` or `visible="true"` and has no
    coordinates and no children. Any other element must not have `visible`.
    """
    if node.tag in _READ_TYPES:
        check_attributes(
            node,
            required={"id"},
            extra_allowed=frozenset({"visible"}) if deleted else frozenset(),
        )
    elif "id" not in node.attrib:
        # A derived element may be named like a child element, such as `center`,
        # so the table of allowed attributes must not apply to it.
        raise XmlResultError(f"The element <{node.tag}> has no id attribute.")
    if deleted:
        _check_deleted(node)
    check_wrapper(node)
    element_id = parse_integer(node.attrib["id"], f"the id of <{node.tag}>")
    attributes = {
        name: normalize_coordinate(value) if name in COORDINATE_ATTRIBUTES else value
        for name, value in node.attrib.items()
        if name != "id"
    }
    parts = _ChildParts()
    for child in node:
        check_attributes(child)
        _parse_child(node, element_id, child, parts)
    geometry = parse_derived_geometry(
        f'<{node.tag} id="{element_id}">', parts.geometry_children
    )
    return Element(
        node.tag,
        element_id,
        attributes,
        parts.tags,
        parts.node_refs,
        parts.members,
        parts.summary.bounds,
        parts.summary.center,
        tuple(parts.node_positions),
        geometry,
    )


@dataclass
class _ChildParts:
    """What the children of one element contribute to the model."""

    tags: list[tuple[str, str]] = field(default_factory=list)
    node_refs: list[int] = field(default_factory=list)
    node_positions: list[Position | None] = field(default_factory=list)
    members: list[Member] = field(default_factory=list)
    summary: GeometrySummary = field(default_factory=GeometrySummary)
    geometry_children: list[ET.Element] = field(default_factory=list)


def _parse_child(
    node: ET.Element, element_id: int, child: ET.Element, parts: _ChildParts
) -> None:
    """Add one child of an element to `parts`.

    A derived element is any element that is not a node, a way or a relation.
    Its geometry children are collected and read together.
    """
    if child.tag in ("bounds", "center") and node.tag in ("way", "relation"):
        parse_geometry_summary(node, child, parts.summary)
        return
    parts.summary.body_seen = True
    if child.tag in GEOMETRY_TAGS and node.tag not in _READ_TYPES:
        if parts.tags:
            raise XmlResultError(
                f'The element <{node.tag} id="{element_id}"> has <{child.tag}> '
                "after a tag, but Overpass writes the geometry before the tags."
            )
        parts.geometry_children.append(child)
    elif child.tag in ("nd", "member") and parts.tags:
        raise XmlResultError(
            f'The element <{node.tag} id="{element_id}"> has <{child.tag}> '
            "after a tag, but Overpass writes the tags last."
        )
    elif child.tag == "tag":
        check_leaf(child, allow_text=False)
        parts.tags.append(
            (require_attribute(child, "k"), require_attribute(child, "v"))
        )
    elif child.tag == "nd" and node.tag == "way":
        check_leaf(child, allow_text=False)
        parts.node_refs.append(
            parse_integer(require_attribute(child, "ref"), "the ref of <nd>")
        )
        parts.node_positions.append(parse_optional_position(child))
    elif child.tag == "member" and node.tag == "relation":
        parts.members.append(parse_member(child, element_id, len(parts.members) + 1))
    else:
        raise XmlResultError(
            f'The element <{node.tag} id="{element_id}"> contains '
            f"<{child.tag}>, which the parser does not support."
        )


def _check_deleted(node: ET.Element) -> None:
    """Fail if `node` is not a bare element with `visible` true or false."""
    name = f'<{node.tag} id="{node.get("id")}">'
    if node.get("visible") not in ("false", "true"):
        raise XmlResultError(
            f'The deleted element {name} must have visible="false" or visible="true".'
        )
    if COORDINATE_ATTRIBUTES & node.attrib.keys() or len(node) > 0:
        raise XmlResultError(
            f"The deleted element {name} must have no coordinates "
            "and no tags, node references or members."
        )
