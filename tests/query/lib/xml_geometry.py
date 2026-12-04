"""Parses the geometry that `out bb`, `out center`, `out geom` and `[bbox:]` write.

The geometry is a bounding box (`bounds`), a center, and the positions of
nodes on `nd` children and on relation members. The parsers check that each
part appears only where Overpass writes it, and they read every coordinate
with the rule of `normalize_coordinate`.

A derived element has a different geometry: a tree of groups, vertices,
linestrings and points. `parse_derived_geometry` reads it.
"""

import xml.etree.ElementTree as ET
from dataclasses import dataclass

from lib.xml_checks import (
    XmlResultError,
    check_attributes,
    check_leaf,
    check_wrapper,
    normalize_coordinate,
    parse_integer,
    require_attribute,
)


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
    relation member has neither.

    `has_geometry_key` is true if a way member in JSON has the key `geometry`,
    which JSON writes for `out geom`, also as an empty array. XML has no such
    marker, and the XML parser leaves it false.
    """

    type: str
    ref: int
    role: str
    position: Position | None = None
    geometry: tuple[Position | None, ...] = ()
    has_geometry_key: bool = False


@dataclass(frozen=True)
class GeometryPoint:
    """A geometry that is one `point`."""

    position: Position


@dataclass(frozen=True)
class GeometryLine:
    """A geometry that is a line: `vertex` children in order."""

    vertices: tuple[Position, ...]


@dataclass(frozen=True)
class GeometryLines:
    """A geometry that is a set of lines: `linestring` children in order."""

    lines: tuple[GeometryLine, ...]


@dataclass(frozen=True)
class GeometryCollection:
    """A geometry that is a collection: `group` children in order.

    Each group holds one geometry. A group without children gives an empty
    collection.
    """

    components: tuple["DerivedGeometry", ...]


DerivedGeometry = GeometryPoint | GeometryLine | GeometryLines | GeometryCollection
"""The geometry of a derived element, or of one `group` inside it."""

GEOMETRY_TAGS = frozenset({"group", "vertex", "linestring", "point"})
"""The children that make up the geometry of a derived element."""


@dataclass
class GeometrySummary:
    """The `bounds` or `center` of a way or relation that has been read so far.

    `body_seen` is true once a `tag`, `nd` or `member` child has been read.
    Overpass writes `bounds` and `center` before those.
    """

    bounds: Bounds | None = None
    center: Position | None = None
    body_seen: bool = False


def parse_geometry_summary(
    node: ET.Element, child: ET.Element, summary: GeometrySummary
) -> None:
    """Read a `bounds` or `center` child of a way or relation into `summary`.

    Overpass writes at most one of the two, and before all other children.

    Raises:
        XmlResultError: If `child` comes after another child, after another
            `bounds` or `center`, or is not a leaf with the right attributes.
    """
    where = f'<{child.tag}> in <{node.tag} id="{node.get("id")}">'
    if summary.body_seen:
        raise XmlResultError(
            f"The element {where} comes after a tag, node reference or member, "
            "but Overpass writes it before them."
        )
    if summary.bounds is not None or summary.center is not None:
        raise XmlResultError(
            f"The element {where} follows another <bounds> or <center>, "
            "but Overpass writes at most one of them."
        )
    check_leaf(child, allow_text=False)
    if child.tag == "bounds":
        summary.bounds = parse_bounds(child)
    else:
        summary.center = parse_position(child)


def parse_member(node: ET.Element, relation_id: int, number: int) -> Member:
    """Read a `member` of the relation `relation_id`, which is member `number`.

    A member needs `type`, `ref` and `role`. A node member has `lat` and `lon`
    or neither. A way member has `nd` children, which have `lat` and `lon` or
    neither and no `ref`. A relation member has no geometry. The attributes of
    `node` must already be checked.

    Raises:
        XmlResultError: If the member breaks these rules. The message names
            the relation and the number of the member.
    """
    where = f'member {number} of <relation id="{relation_id}">'
    try:
        return _read_member(node)
    except XmlResultError as error:
        raise XmlResultError(f"In {where}: {error}") from error


def _read_member(node: ET.Element) -> Member:
    """Read a `member`. Its errors do not yet say where the member is."""
    member_type = require_attribute(node, "type")
    ref = parse_integer(require_attribute(node, "ref"), "the ref of <member>")
    position = parse_optional_position(node)
    if position is not None and member_type != "node":
        raise XmlResultError(
            f"Overpass writes lat and lon only on a node member, not on a "
            f"{member_type} member (ref {ref})."
        )
    if len(node) > 0 and member_type != "way":
        raise XmlResultError(
            f"Overpass writes <nd> children only inside a way member, "
            f"not inside a {member_type} member (ref {ref})."
        )
    check_wrapper(node)
    geometry = []
    for child in node:
        if child.tag != "nd":
            raise XmlResultError(
                f"A way member holds only <nd> children, but it holds "
                f"<{child.tag}> (ref {ref})."
            )
        check_attributes(child)
        if "ref" in child.attrib:
            raise XmlResultError(
                f"Overpass writes only lat and lon on an <nd> inside a way "
                f"member, but this <nd> has a ref (member ref {ref})."
            )
        check_leaf(child, allow_text=False)
        geometry.append(parse_optional_position(child))
    role = require_attribute(node, "role")
    return Member(member_type, ref, role, position, tuple(geometry))


def parse_bounds(node: ET.Element) -> Bounds:
    """Read a `bounds` element, which needs all four coordinates.

    The attributes of `node` must already be checked against the allowed ones.
    """
    check_leaf(node, allow_text=False)
    return Bounds(
        normalize_coordinate(require_attribute(node, "minlat")),
        normalize_coordinate(require_attribute(node, "minlon")),
        normalize_coordinate(require_attribute(node, "maxlat")),
        normalize_coordinate(require_attribute(node, "maxlon")),
    )


def parse_position(node: ET.Element) -> Position:
    """Read the `lat` and `lon` attributes of `node`, which both must exist."""
    lat = require_attribute(node, "lat")
    lon = require_attribute(node, "lon")
    return Position(normalize_coordinate(lat), normalize_coordinate(lon))


def parse_optional_position(node: ET.Element) -> Position | None:
    """Read the `lat` and `lon` attributes of `node`.

    Returns None if both are absent. One without the other is an error.
    """
    if "lat" not in node.attrib and "lon" not in node.attrib:
        return None
    return parse_position(node)


def parse_derived_geometry(
    where: str, children: list[ET.Element]
) -> DerivedGeometry | None:
    """Read the geometry children of a derived element or of a `group`.

    The children are all of one form: `group` elements, `vertex` elements,
    `linestring` elements or exactly one `point`. A `group` is read in the same
    way, so groups can nest.

    Args:
        where: Names the parent in error messages, such as `<trace id="2">`.
        children: The geometry children of the parent, in order.

    Returns:
        None if there are no children. A group without children is the empty
        collection, which the caller gets from this function for a group.

    Raises:
        XmlResultError: If the children are of two forms, if there is more than
            one `point`, if a child has an attribute or content that its form
            does not allow, if a child is not a geometry element, or if a
            `linestring` holds anything but `vertex` elements. The message
            names the parent and the child.
    """
    if not children:
        return None
    tags = {child.tag for child in children}
    if len(tags) > 1:
        names = " and ".join(f"<{tag}>" for tag in sorted(tags))
        raise XmlResultError(
            f"The element {where} holds {names} side by side, "
            "but Overpass writes children of one form."
        )
    tag = children[0].tag
    if tag == "point":
        if len(children) > 1:
            raise XmlResultError(
                f"The element {where} holds {len(children)} <point> children, "
                "but Overpass writes one."
            )
        return GeometryPoint(_read_vertex(children[0], where))
    if tag == "vertex":
        return GeometryLine(tuple(_read_vertex(child, where) for child in children))
    if tag == "linestring":
        return GeometryLines(
            tuple(_read_linestring(child, where) for child in children)
        )
    if tag != "group":
        raise XmlResultError(
            f"The element {where} holds <{tag}>, but a geometry holds only "
            "<point>, <vertex>, <linestring> or <group> children."
        )
    return GeometryCollection(tuple(_read_group(child, where) for child in children))


def _read_vertex(node: ET.Element, where: str) -> Position:
    """Read a `point` or `vertex`: a leaf with exactly `lat` and `lon`."""
    if set(node.attrib) != {"lat", "lon"}:
        found = ", ".join(sorted(node.attrib)) or "none"
        raise XmlResultError(
            f"The element <{node.tag}> in {where} must have the attributes "
            f"lat and lon and no others, but it has: {found}."
        )
    check_leaf(node, allow_text=False)
    return parse_position(node)


def _read_linestring(node: ET.Element, where: str) -> GeometryLine:
    """Read a `linestring`, which holds only `vertex` elements."""
    _check_no_attributes(node, where)
    check_wrapper(node)
    for child in node:
        if child.tag != "vertex":
            raise XmlResultError(
                f"The element <linestring> in {where} holds <{child.tag}>, "
                "but a linestring holds only <vertex> children."
            )
    geometry = parse_derived_geometry(f"<linestring> in {where}", list(node))
    return geometry if isinstance(geometry, GeometryLine) else GeometryLine(())


def _read_group(node: ET.Element, where: str) -> DerivedGeometry:
    """Read a `group`, which holds one geometry or nothing."""
    _check_no_attributes(node, where)
    check_wrapper(node)
    geometry = parse_derived_geometry(f"<group> in {where}", list(node))
    return GeometryCollection(()) if geometry is None else geometry


def _check_no_attributes(node: ET.Element, where: str) -> None:
    """Fail if `node` has an attribute."""
    if node.attrib:
        raise XmlResultError(
            f"The element <{node.tag}> in {where} has the attribute "
            f"{sorted(node.attrib)[0]}, but it has no attributes."
        )
