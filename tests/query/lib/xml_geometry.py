"""Parses the geometry that `out bb`, `out center`, `out geom` and `[bbox:]` write.

The geometry is a bounding box (`bounds`), a center, and the positions of
nodes on `nd` children and on relation members. The parsers check that each
part appears only where Overpass writes it, and they read every coordinate
with the rule of `normalize_coordinate`.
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
    """

    type: str
    ref: int
    role: str
    position: Position | None = None
    geometry: tuple[Position | None, ...] = ()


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

    A node member has `lat` and `lon` or neither. A way member has `nd`
    children, which have `lat` and `lon` or neither and no `ref`. A relation
    member has no geometry. The attributes of `node` must already be checked.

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
    return Member(member_type, ref, node.get("role", ""), position, tuple(geometry))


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
