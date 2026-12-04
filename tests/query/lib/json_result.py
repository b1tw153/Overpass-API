"""Parses Overpass JSON output into the model that the XML parser builds."""

import json
from collections.abc import Collection
from typing import Never

from lib.xml_checks import (
    COORDINATE_ATTRIBUTES,
    META_ATTRIBUTES,
    XmlResultError,
    normalize_coordinate,
)
from lib.xml_geometry import Bounds, Member, Position
from lib.xml_result import Element, Header, XmlResult

_ROOT_KEYS = frozenset({"version", "generator", "osm3s", "elements"})
_OSM3S_KEYS = frozenset({"timestamp_osm_base", "timestamp_areas_base", "copyright"})
_META_KEYS = frozenset({"timestamp", "version", "changeset", "uid"})
_ELEMENT_TYPES = ("node", "way", "relation")
_MEMBER_TYPES = frozenset(_ELEMENT_TYPES)


class JsonResultError(Exception):
    """The text is not valid JSON or not Overpass JSON."""


class _Number(str):
    """The text of a JSON number that has a fraction or an exponent.

    Keeping the text, and not converting it to a float, loses no precision. The
    class tells such a number apart from a JSON string, which is a plain `str`.
    """

    __slots__ = ()


type _Object = dict[str, object]
"""A JSON object. The parser rejects duplicate keys, so a dict holds all of it."""


def parse_json_result(text: str) -> XmlResult:
    """Parse the JSON output of a query into the model of `XmlResult`.

    The mapping to the model is:

    - `version` and `generator` are the header fields of the same name.
    - `osm3s.copyright` is the note, `osm3s.timestamp_osm_base` is `osm_base`
      and `osm3s.timestamp_areas_base`, if present, is `osm_areas` of the
      header `meta`.
    - Each entry of `elements` is an element. Its `lat`, `lon` and metadata
      keys are attributes, written as text, and its `tags` are tags.
    - `nodes` of a way are its node references. `geometry` of a way gives the
      position of each of them, and `null` is a node without a position.
      Whether the way has the key `geometry` is kept as `has_geometry_key`,
      because a way without the key and a way whose `geometry` holds only
      `null` differ.
    - `members` of a relation are its members. A node member has `lat` and
      `lon`, and a way member has `geometry`, as for a way. Whether a way
      member has the key `geometry` is kept in the same way.
    - `bounds` and `center` are the bounds and the center of an element.

    The order of the keys of an object does not matter. The order of the
    elements, of `nodes`, of `members`, of `geometry` and of `tags` does.
    Coordinates must be numbers with a decimal point and are normalized as
    `normalize_coordinate` does.

    Raises:
        JsonResultError: If the text is not valid JSON or has a duplicate key,
            `NaN` or an infinite value. Also if a key is missing or is not one
            that `output_json.cc` writes at that place, if a value has the
            wrong JSON type, if a coordinate is not valid, if the list of
            `geometry` does not match `nodes`, if an element is not a node, a
            way or a relation, or if the key `remark` is present. A remark is
            not supported, as in the XML parser.
    """
    try:
        document = json.loads(
            text,
            object_pairs_hook=_object_without_duplicates,
            parse_float=_Number,
            parse_constant=_reject_constant,
        )
    except json.JSONDecodeError as error:
        raise JsonResultError(f"The text is not valid JSON: {error}") from error
    root = _object(document, "The document")
    if "remark" in root:
        raise JsonResultError('The key "remark" is not supported.')
    _check_keys(root, "The document", _ROOT_KEYS, _ROOT_KEYS)
    header = _parse_header(root)
    elements = [
        _parse_element(item, number)
        for number, item in enumerate(_array(root["elements"], '"elements"'), start=1)
    ]
    return XmlResult(header, elements)


def _object_without_duplicates(pairs: list[tuple[str, object]]) -> _Object:
    """Build an object from its key and value pairs and reject a repeated key."""
    result: _Object = {}
    for key, value in pairs:
        if key in result:
            raise JsonResultError(f"The key {key!r} appears twice in one object.")
        result[key] = value
    return result


def _reject_constant(name: str) -> Never:
    """Fail for `NaN`, `Infinity` and `-Infinity`, which Overpass never writes."""
    raise JsonResultError(f"The value {name} is not supported.")


def _parse_header(root: _Object) -> Header:
    """Read the header fields."""
    osm3s = _object(root["osm3s"], '"osm3s"')
    _check_keys(
        osm3s,
        '"osm3s"',
        _OSM3S_KEYS - {"timestamp_areas_base"},
        _OSM3S_KEYS,
    )
    meta = {"osm_base": _string(osm3s["timestamp_osm_base"], "timestamp_osm_base")}
    if "timestamp_areas_base" in osm3s:
        meta["osm_areas"] = _string(
            osm3s["timestamp_areas_base"], "timestamp_areas_base"
        )
    return Header(
        version=_decimal_text(root["version"], '"version"'),
        generator=_string(root["generator"], '"generator"'),
        note=_string(osm3s["copyright"], '"copyright"'),
        meta=meta,
    )


def _parse_element(item: object, number: int) -> Element:
    """Read the entry `number` of `elements`, which counts from 1."""
    where = f"Element {number} of elements"
    node = _object(item, where)
    if "type" not in node:
        raise JsonResultError(f'{where} has no key "type".')
    element_type = node["type"]
    if element_type not in _ELEMENT_TYPES:
        raise JsonResultError(
            f"{where} has the type {element_type!r}, but the parser supports "
            "only node, way and relation."
        )
    assert isinstance(element_type, str)
    if "id" not in node:
        raise JsonResultError(f'{where} has no key "id".')
    element_id = _integer(node["id"], f"The id of {where}")
    where = f"The {element_type} {element_id}"
    allowed = _ELEMENT_KEYS[element_type]
    _check_keys(node, where, {"type", "id"}, allowed)
    attributes = _parse_attributes(node, where)
    bounds, center = _parse_summary(node, where)
    node_refs, node_positions = _parse_way_nodes(node, where)
    return Element(
        element_type,
        element_id,
        attributes,
        _parse_tags(node, where),
        node_refs,
        _parse_members(node, where, f"the {element_type} {element_id}"),
        bounds,
        center,
        node_positions,
        has_geometry_key="geometry" in node,
    )


_META_AND_TAGS = _META_KEYS | {"user", "tags"}
_ELEMENT_KEYS = {
    "node": frozenset({"type", "id", "lat", "lon"} | _META_AND_TAGS),
    "way": frozenset(
        {"type", "id", "bounds", "center", "nodes", "geometry"} | _META_AND_TAGS
    ),
    "relation": frozenset(
        {"type", "id", "bounds", "center", "members"} | _META_AND_TAGS
    ),
}
"""The keys that `output_json.cc` writes for each element type."""


def _parse_attributes(node: _Object, where: str) -> dict[str, str]:
    """Read the position and the metadata of an element as attributes."""
    attributes: dict[str, str] = {}
    _require_together(node, where, COORDINATE_ATTRIBUTES)
    for name in sorted(COORDINATE_ATTRIBUTES & node.keys()):
        attributes[name] = _coordinate(node[name], f'{where} has "{name}", which')
    present = META_ATTRIBUTES & node.keys()
    if present:
        _require_together(node, where, _META_KEYS)
    for name in present:
        value = node[name]
        if name in ("timestamp", "user"):
            attributes[name] = _string(value, f'{where} key "{name}"')
        else:
            attributes[name] = str(_integer(value, f'{where} key "{name}"'))
    return attributes


def _parse_summary(node: _Object, where: str) -> tuple[Bounds | None, Position | None]:
    """Read `bounds` or `center` of a way or a relation. Overpass writes one."""
    if "bounds" in node and "center" in node:
        raise JsonResultError(
            f'{where} has both "bounds" and "center", but Overpass writes one.'
        )
    bounds = None
    if "bounds" in node:
        box = _object(node["bounds"], f'{where} key "bounds"')
        names = ("minlat", "minlon", "maxlat", "maxlon")
        _check_keys(box, f'{where} key "bounds"', set(names), set(names))
        bounds = Bounds(
            *(
                _coordinate(box[name], f'{where} "bounds" key "{name}"')
                for name in names
            )
        )
    center = None
    if "center" in node:
        center = _position(node["center"], f'{where} key "center"')
    return bounds, center


def _parse_way_nodes(
    node: _Object, where: str
) -> tuple[list[int], tuple[Position | None, ...]]:
    """Read `nodes` and `geometry` of a way into references and positions."""
    if "nodes" not in node:
        if "geometry" in node:
            raise JsonResultError(f'{where} has "geometry" but no "nodes".')
        return [], ()
    refs = [
        _integer(ref, f'{where} "nodes" entry {number}')
        for number, ref in enumerate(
            _non_empty_array(node["nodes"], f'{where} key "nodes"'), start=1
        )
    ]
    if "geometry" not in node:
        return refs, (None,) * len(refs)
    positions = _positions(node["geometry"], f'{where} key "geometry"')
    if len(positions) != len(refs):
        raise JsonResultError(
            f'{where} has {len(refs)} entries in "nodes" '
            f'but {len(positions)} in "geometry".'
        )
    return refs, positions


def _parse_members(node: _Object, where: str, name: str) -> list[Member]:
    """Read `members` of a relation. `name` is the relation, as in `the relation 7`."""
    if "members" not in node:
        return []
    entries = _non_empty_array(node["members"], f'{where} key "members"')
    return [
        _parse_member(entry, f"Member {number} of {name}")
        for number, entry in enumerate(entries, start=1)
    ]


def _parse_member(entry: object, where: str) -> Member:
    """Read one member. `where` names it in error messages."""
    member = _object(entry, where)
    allowed = {"type", "ref", "role", "lat", "lon", "geometry"}
    _check_keys(member, where, {"type", "ref", "role"}, allowed)
    member_type = _string(member["type"], f'{where} key "type"')
    if member_type not in _MEMBER_TYPES:
        raise JsonResultError(f"{where} has the type {member_type!r}.")
    ref = _integer(member["ref"], f'{where} key "ref"')
    role = _string(member["role"], f'{where} key "role"')
    position = None
    if "lat" in member or "lon" in member:
        if member_type != "node":
            raise JsonResultError(
                f"{where} is a {member_type}, but Overpass writes "
                '"lat" and "lon" only on a node member.'
            )
        position = _position(member, where)
    geometry: tuple[Position | None, ...] = ()
    if "geometry" in member:
        if member_type != "way":
            raise JsonResultError(
                f"{where} is a {member_type}, but Overpass writes "
                '"geometry" only on a way member.'
            )
        geometry = _positions(member["geometry"], f'{where} key "geometry"')
    return Member(
        member_type,
        ref,
        role,
        position,
        geometry,
        has_geometry_key="geometry" in member,
    )


def _parse_tags(node: _Object, where: str) -> list[tuple[str, str]]:
    """Read `tags` in the order of the object."""
    if "tags" not in node:
        return []
    tags = _object(node["tags"], f'{where} key "tags"')
    if not tags:
        raise JsonResultError(f'{where} has an empty "tags" object.')
    return [
        (key, _string(value, f'{where} tag "{key}"')) for key, value in tags.items()
    ]


def _positions(value: object, where: str) -> tuple[Position | None, ...]:
    """Read an array of positions, where `null` is a node without a position."""
    return tuple(
        None if entry is None else _position(entry, f"{where} entry {number}")
        for number, entry in enumerate(_array(value, where), start=1)
    )


def _position(value: object, where: str) -> Position:
    """Read an object with the keys `lat` and `lon` and no others."""
    place = _object(value, where)
    _check_keys(place, where, {"lat", "lon"}, {"lat", "lon"})
    return Position(
        _coordinate(place["lat"], f'{where} key "lat"'),
        _coordinate(place["lon"], f'{where} key "lon"'),
    )


def _coordinate(value: object, what: str) -> str:
    """Normalize a coordinate. `what` names it and ends before a verb."""
    text = _decimal_text(value, what)
    try:
        return normalize_coordinate(text)
    except XmlResultError as error:
        raise JsonResultError(f"{what}: {error}") from error


def _decimal_text(value: object, what: str) -> str:
    """Return the text of a JSON number with a decimal point."""
    if type(value) is not _Number:
        raise JsonResultError(
            f"{what} must be a number with a decimal point, but is {value!r}."
        )
    return str(value)


def _require_together(node: _Object, where: str, names: Collection[str]) -> None:
    """Fail if `node` has some of `names` but not all."""
    present = [name for name in sorted(names) if name in node]
    if present and len(present) != len(names):
        raise JsonResultError(
            f"{where} has {', '.join(present)}, but Overpass writes "
            f"{', '.join(sorted(names))} together."
        )


def _check_keys(
    node: _Object, where: str, required: Collection[str], allowed: Collection[str]
) -> None:
    """Fail if `node` lacks a required key or has a key that is not allowed."""
    for key in node:
        if key not in allowed:
            raise JsonResultError(
                f'{where} has the key "{key}", which the parser does not support.'
            )
    for key in sorted(required):
        if key not in node:
            raise JsonResultError(f'{where} has no key "{key}".')


def _object(value: object, what: str) -> _Object:
    """Return `value` if it is a JSON object."""
    if not isinstance(value, dict):
        raise JsonResultError(f"{what} must be a JSON object, but is {value!r}.")
    return value


def _array(value: object, what: str) -> list[object]:
    """Return `value` if it is a JSON array."""
    if not isinstance(value, list):
        raise JsonResultError(f"{what} must be a JSON array, but is {value!r}.")
    return value


def _non_empty_array(value: object, what: str) -> list[object]:
    """Return `value` if it is a JSON array with an entry."""
    entries = _array(value, what)
    if not entries:
        raise JsonResultError(f"{what} is empty, but Overpass writes it only if not.")
    return entries


def _string(value: object, what: str) -> str:
    """Return `value` if it is a JSON string."""
    if type(value) is not str:
        raise JsonResultError(f"{what} must be a JSON string, but is {value!r}.")
    return value


def _integer(value: object, what: str) -> int:
    """Return `value` if it is a JSON integer, which `true` and `false` are not."""
    if type(value) is not int:
        raise JsonResultError(f"{what} must be a JSON integer, but is {value!r}.")
    return value
