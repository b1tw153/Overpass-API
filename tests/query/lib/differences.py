"""Describes how an actual XML result differs from an expected one."""

from collections import defaultdict
from collections.abc import Callable, Iterable, Mapping
from dataclasses import dataclass, fields

from lib.xml_geometry import (
    Bounds,
    DerivedGeometry,
    GeometryCollection,
    GeometryLine,
    GeometryLines,
    GeometryPoint,
    Member,
    Position,
)
from lib.xml_result import Action, Element, Header, XmlResult

REPORT_LINE_LIMIT = 20
"""The number of difference lines that a report shows. The rest is counted."""

VALUE_LIMIT = 200
"""The number of characters of one value that a report shows."""

POSITION_LIMIT = 3
"""The number of changed positions of one element that a report names."""

_Value = Position | Bounds | int | str | None
"""What a report compares at one place: a position, a bounding box, a count,
or a word such as `present`."""

_Change = tuple[str, _Value, _Value]
"""The name of a place, and the value that was expected and found there."""

_Key = tuple[str, int, int]
"""The type, the ID and the occurrence of an element. Occurrences count from 1.

An action has the key of the element that it concerns.
"""


def describe_differences(
    expected: XmlResult,
    actual: XmlResult,
    line_limit: int = REPORT_LINE_LIMIT,
    compare_header: bool = True,
    compare_order: bool = True,
) -> str | None:
    """Report what differs between an expected and an actual result.

    Elements are matched by type and ID. An element that appears several times
    is matched occurrence by occurrence, in output order. The report lists the
    differences in the header fields, a difference in the `bounds` element after
    the header, a different order of the elements that both results hold, the
    missing elements, the extra elements and the changed elements with the parts
    that changed. These parts include the bounds and the center of an element,
    the positions on its `nd` children and members, and the geometry of a
    derived element. After a first line with the counts, it shows at most
    `line_limit` lines and says how many more there are.

    Actions are matched in the same way, by the type and ID of the element that
    each concerns. The report lists a different order of the actions, the
    missing and extra actions, and the changed actions with the parts that
    changed: the action type, the old element and the new element. The first
    line counts the actions only if either result holds one. It counts the
    `bounds` element of the result only if either result holds one.

    If `compare_header` is false, the header fields are neither compared nor
    mentioned in the report. If `compare_order` is false, the order of the
    elements and of the actions is neither compared nor mentioned.

    Returns:
        The report, or None if the results are equal.
    """
    header_lines = (
        _header_lines(expected.header, actual.header) if compare_header else []
    )
    elements = _compare(
        "elements",
        "element",
        _index(expected.elements, _element_key),
        _index(actual.elements, _element_key),
        compare_order,
    )
    actions = _compare(
        "actions",
        "action",
        _index(expected.actions, _action_key),
        _index(actual.actions, _action_key),
        compare_order,
    )
    bounds_lines = _bounds_lines(expected.bounds, actual.bounds)
    lines = (
        header_lines + bounds_lines + _element_lines(elements) + _action_lines(actions)
    )
    if not lines:
        return None
    summary = (
        f"Header fields that differ: {len(header_lines)}. " if compare_header else ""
    ) + (
        f"Elements missing: {len(elements.missing)}, extra: {len(elements.extra)}, "
        f"changed: {len(elements.changed)}."
    )
    if expected.actions or actual.actions:
        summary += (
            f" Actions missing: {len(actions.missing)}, "
            f"extra: {len(actions.extra)}, changed: {len(actions.changed)}."
        )
    if expected.bounds is not None or actual.bounds is not None:
        summary += f" Result bounds differ: {'yes' if bounds_lines else 'no'}."
    shown = lines[:line_limit]
    if len(lines) > line_limit:
        shown.append(f"... and {len(lines) - line_limit} more differences.")
    return "\n".join([summary, *shown])


@dataclass(frozen=True)
class _Comparison[Item]:
    """How two indexes of the same kind of item differ.

    `missing`, `extra` and `changed` hold keys. `order_line` is the sentence
    about the first difference in order, or None.
    """

    expected: Mapping[_Key, Item]
    actual: Mapping[_Key, Item]
    missing: list[_Key]
    extra: list[_Key]
    changed: list[_Key]
    order_line: str | None


def _compare[Item](
    plural: str,
    singular: str,
    expected: Mapping[_Key, Item],
    actual: Mapping[_Key, Item],
    compare_order: bool = True,
) -> _Comparison[Item]:
    """Compare two indexes of items, which are elements or actions."""
    return _Comparison(
        expected,
        actual,
        missing=[key for key in expected if key not in actual],
        extra=[key for key in actual if key not in expected],
        changed=[
            key
            for key, wanted in expected.items()
            if key in actual and wanted != actual[key]
        ],
        order_line=(
            _order_line(plural, singular, expected, actual) if compare_order else None
        ),
    )


def _element_lines(comparison: _Comparison[Element]) -> list[str]:
    """Describe the missing, extra and changed elements, after the order line."""
    expected, actual = comparison.expected, comparison.actual
    lines = [comparison.order_line] if comparison.order_line else []
    lines += [f"Missing: {_name(key, expected)}." for key in comparison.missing]
    lines += [f"Extra: {_name(key, actual)}." for key in comparison.extra]
    lines += [
        f"Changed: {_name(key, actual)}: {_element_changes(expected[key], actual[key])}"
        for key in comparison.changed
    ]
    return lines


def _action_lines(comparison: _Comparison[Action]) -> list[str]:
    """Describe the missing, extra and changed actions, after the order line."""
    expected, actual = comparison.expected, comparison.actual
    lines = [comparison.order_line] if comparison.order_line else []
    lines += [
        f"Missing action: {_action_name(key, expected)}." for key in comparison.missing
    ]
    lines += [f"Extra action: {_action_name(key, actual)}." for key in comparison.extra]
    # A changed action has the same key on both sides. It is named by its
    # element, because its type may be what changed.
    lines += [
        f"Changed action: {_name(key, actual)}: "
        f"{_action_changes(expected[key], actual[key])}"
        for key in comparison.changed
    ]
    return lines


def _element_key(element: Element) -> tuple[str, int]:
    """Return the type and ID of an element."""
    return element.type, element.id


def _action_key(action: Action) -> tuple[str, int]:
    """Return the type and ID of the element that an action concerns."""
    return _element_key(action.subject)


def _index[Item](
    items: Iterable[Item], identify: Callable[[Item], tuple[str, int]]
) -> dict[_Key, Item]:
    """Map each item to the type, ID and occurrence of its element, in order."""
    seen: defaultdict[tuple[str, int], int] = defaultdict(int)
    indexed: dict[_Key, Item] = {}
    for item in items:
        element_type, element_id = identify(item)
        seen[element_type, element_id] += 1
        occurrence = seen[element_type, element_id]
        indexed[element_type, element_id, occurrence] = item
    return indexed


def _name(key: _Key, elements: Mapping[_Key, object]) -> str:
    """Name an element as `node 1`, with its occurrence if the ID repeats."""
    element_type, element_id, occurrence = key
    repeated = (element_type, element_id, 2) in elements
    if repeated or occurrence > 1:
        return f"{element_type} {element_id} (occurrence {occurrence})"
    return f"{element_type} {element_id}"


def _order_line(
    plural: str,
    singular: str,
    expected_items: Mapping[_Key, object],
    actual_items: Mapping[_Key, object],
) -> str | None:
    """Describe where the order of the shared items first differs, or None.

    `plural` and `singular` name the items in the description.
    """
    expected_keys = list(expected_items)
    actual_keys = list(actual_items)
    actual_set = set(actual_keys)
    expected_set = set(expected_keys)
    wanted = [key for key in expected_keys if key in actual_set]
    found = [key for key in actual_keys if key in expected_set]
    for position, (want, got) in enumerate(zip(wanted, found, strict=True), start=1):
        if want != got:
            return (
                f"The order differs. Among the {plural} that both results hold, "
                f"{singular} {position} should be {_name(want, expected_items)}, "
                f"but is {_name(got, actual_items)}."
            )
    return None


def _action_name(key: _Key, actions: Mapping[_Key, Action]) -> str:
    """Name an action as `create node 3`, with the occurrence if it repeats."""
    return f"{actions[key].type} {_name(key, actions)}"


def _header_lines(expected: Header, actual: Header) -> list[str]:
    """Describe each header field that differs."""
    lines = []
    for header_field in fields(Header):
        wanted = getattr(expected, header_field.name)
        found = getattr(actual, header_field.name)
        if wanted != found:
            lines.append(
                f"Header field {header_field.name}: expected {_short(wanted)}, "
                f"got {_short(found)}."
            )
    return lines


def _bounds_lines(expected: Bounds | None, actual: Bounds | None) -> list[str]:
    """Describe a difference in the `bounds` element after the header."""
    if expected == actual:
        return []
    return [f"Result bounds: expected {_describe(expected)}, got {_describe(actual)}."]


def _element_changes(expected: Element, actual: Element) -> str:
    """Describe the parts of an element that differ."""
    parts = []
    if expected.attributes != actual.attributes:
        parts.append(_attribute_changes(expected.attributes, actual.attributes))
    for name in ("tags", "node_refs"):
        wanted = getattr(expected, name)
        found = getattr(actual, name)
        if wanted != found:
            parts.append(f"{name}: expected {_short(wanted)}, got {_short(found)}.")
    if _member_identities(expected.members) != _member_identities(actual.members):
        parts.append(
            f"members: expected {_describe_members(expected.members)}, "
            f"got {_describe_members(actual.members)}."
        )
    for name in ("bounds", "center"):
        wanted = getattr(expected, name)
        found = getattr(actual, name)
        if wanted != found:
            parts.append(
                f"{name}: expected {_describe(wanted)}, got {_describe(found)}."
            )
    if expected.geometry != actual.geometry:
        parts.append(f"{_geometry_difference(expected.geometry, actual.geometry)}.")
    if expected.has_geometry_key != actual.has_geometry_key:
        parts.append(
            f'key "geometry": expected {_presence(expected.has_geometry_key)}, '
            f"got {_presence(actual.has_geometry_key)}."
        )
    parts += _position_lines(
        _node_position_changes(expected, actual)
        + _member_geometry_changes(expected.members, actual.members)
    )
    return " ".join(parts)


def _node_position_changes(expected: Element, actual: Element) -> list[_Change]:
    """Describe the positions of the `nd` children that differ.

    Only the references at the same place in both ways are compared. A
    different list of references is reported on its own.
    """
    changes: list[_Change] = []
    shared = min(len(expected.node_refs), len(actual.node_refs))
    for number in range(1, shared + 1):
        index = number - 1
        if expected.node_refs[index] != actual.node_refs[index]:
            continue
        wanted = expected.node_positions[index]
        found = actual.node_positions[index]
        if wanted != found:
            changes.append((f"position of nd {number}", wanted, found))
    return changes


def _member_geometry_changes(
    expected: list[Member], actual: list[Member]
) -> list[_Change]:
    """Describe the positions of the members that differ.

    Only the members at the same place with the same type, reference and role
    are compared. A different list of members is reported on its own.
    """
    changes: list[_Change] = []
    shared = min(len(expected), len(actual))
    for number in range(1, shared + 1):
        wanted, found = expected[number - 1], actual[number - 1]
        if _member_identity(wanted) != _member_identity(found):
            continue
        label = f"member {number}"
        if wanted.position != found.position:
            changes.append((f"position of {label}", wanted.position, found.position))
        if wanted.has_geometry_key != found.has_geometry_key:
            changes.append(
                (
                    f'key "geometry" of {label}',
                    _presence(wanted.has_geometry_key),
                    _presence(found.has_geometry_key),
                )
            )
        if len(wanted.geometry) != len(found.geometry):
            changes.append(
                (
                    f"number of nd positions of {label}",
                    len(wanted.geometry),
                    len(found.geometry),
                )
            )
            continue
        changes += [
            (f"position of nd {nd_number} of {label}", wanted_nd, found_nd)
            for nd_number, (wanted_nd, found_nd) in enumerate(
                zip(wanted.geometry, found.geometry, strict=True), start=1
            )
            if wanted_nd != found_nd
        ]
    return changes


def _presence(present: bool) -> str:
    """Write whether a key is present."""
    return "present" if present else "absent"


def _member_identity(member: Member) -> tuple[str, int, str]:
    """Return the type, reference and role of a member."""
    return member.type, member.ref, member.role


def _describe_members(members: list[Member]) -> str:
    """Write members as `[node 4 role "stop", way 10 role "route"]`."""
    names = [f'{m.type} {m.ref} role "{m.role}"' for m in members]
    return cut_value(f"[{', '.join(names)}]")


def _member_identities(members: list[Member]) -> list[tuple[str, int, str]]:
    """Return the type, reference and role of each member."""
    return [_member_identity(member) for member in members]


def _position_lines(changes: list[_Change]) -> list[str]:
    """Write changed positions, at most `POSITION_LIMIT`, and count the rest."""
    lines = [
        f"{label}: expected {_describe(wanted)}, got {_describe(found)}."
        for label, wanted, found in changes[:POSITION_LIMIT]
    ]
    if len(changes) > POSITION_LIMIT:
        lines.append(f"{len(changes) - POSITION_LIMIT} more positions differ.")
    return lines


def _describe(value: _Value) -> str:
    """Write a position, a bounding box, a count, a word or an absence."""
    if value is None:
        return "none"
    if isinstance(value, Position):
        return f"lat={value.lat} lon={value.lon}"
    if isinstance(value, Bounds):
        return (
            f"minlat={value.min_lat} minlon={value.min_lon} "
            f"maxlat={value.max_lat} maxlon={value.max_lon}"
        )
    return str(value)


def _action_changes(expected: Action, actual: Action) -> str:
    """Describe the parts of an action that differ."""
    parts = []
    if expected.type != actual.type:
        parts.append(
            f"type: expected {_short(expected.type)}, got {_short(actual.type)}."
        )
    for part in ("old", "new"):
        wanted = getattr(expected, part)
        found = getattr(actual, part)
        if wanted == found:
            continue
        if wanted is None or found is None:
            parts.append(
                f"{part}: expected {_optional_element(wanted)}, "
                f"got {_optional_element(found)}."
            )
        else:
            parts.append(f"{part}: {_element_changes(wanted, found)}")
    return " ".join(parts)


def _optional_element(element: Element | None) -> str:
    """Write an element as `node 1`, or `no element` if it is absent."""
    return "no element" if element is None else f"{element.type} {element.id}"


def _attribute_changes(expected: dict[str, str], actual: dict[str, str]) -> str:
    """Describe the attributes that differ, naming each one."""
    names = [
        name
        for name in {**expected, **actual}
        if expected.get(name) != actual.get(name)
    ]
    changes = ", ".join(
        f"{name} expected {_attribute_value(expected, name)}, "
        f"got {_attribute_value(actual, name)}"
        for name in names
    )
    return f"attributes: {changes}."


def _attribute_value(attributes: dict[str, str], name: str) -> str:
    """Write an attribute value, or `<none>` without quotes if it is absent."""
    if name not in attributes:
        return "<none>"
    return _short(attributes[name])


def _short(value: object) -> str:
    """Write a value with `repr`, cut after `VALUE_LIMIT` characters."""
    return cut_value(repr(value))


def cut_value(text: str) -> str:
    """Cut `text` after `VALUE_LIMIT` characters and count what is left out."""
    if len(text) <= VALUE_LIMIT:
        return text
    return f"{text[:VALUE_LIMIT]}... ({len(text) - VALUE_LIMIT} more characters)"


def _geometry_difference(
    expected: DerivedGeometry | None, actual: DerivedGeometry | None
) -> str:
    """Describe the first place where two different geometries part.

    The geometries must differ. The text starts with `geometry:` and names the
    path to the place, such as `linestring 1, vertex 3`.
    """
    difference = _geometry_step(expected, actual, [])
    if difference is None:
        raise ValueError("The geometries do not differ.")
    return difference


def _geometry_step(
    expected: DerivedGeometry | None,
    actual: DerivedGeometry | None,
    path: list[str],
) -> str | None:
    """Return the first difference below `path`, or None if there is none."""
    if expected is None or actual is None or type(expected) is not type(actual):
        return (
            f"{_geometry_place(path)}: expected {_geometry_form(expected)}, "
            f"got {_geometry_form(actual)}"
        )
    if isinstance(expected, GeometryPoint) and isinstance(actual, GeometryPoint):
        if expected == actual:
            return None
        return (
            f"{_geometry_place([*path, 'point'])}: "
            f"expected {_describe(expected.position)}, "
            f"got {_describe(actual.position)}"
        )
    if isinstance(expected, GeometryLine) and isinstance(actual, GeometryLine):
        return _item_step("vertex", expected.vertices, actual.vertices, path)
    if isinstance(expected, GeometryLines) and isinstance(actual, GeometryLines):
        return _item_step("linestring", expected.lines, actual.lines, path)
    if isinstance(expected, GeometryCollection) and isinstance(
        actual, GeometryCollection
    ):
        return _item_step("group", expected.components, actual.components, path)
    raise TypeError("Unknown geometry form.")


def _item_step(
    noun: str,
    expected: tuple[Position, ...]
    | tuple[GeometryLine, ...]
    | tuple[DerivedGeometry, ...],
    actual: tuple[Position, ...]
    | tuple[GeometryLine, ...]
    | tuple[DerivedGeometry, ...],
    path: list[str],
) -> str | None:
    """Compare the items of a list in order, then their number."""
    for number, (wanted, found) in enumerate(
        zip(expected, actual, strict=False), start=1
    ):
        if wanted == found:
            continue
        here = [*path, f"{noun} {number}"]
        if isinstance(wanted, Position) and isinstance(found, Position):
            return (
                f"{_geometry_place(here)}: expected {_describe(wanted)}, "
                f"got {_describe(found)}"
            )
        if isinstance(wanted, Position) or isinstance(found, Position):
            raise TypeError("A list of geometry items mixes positions and geometries.")
        return _geometry_step(wanted, found, here)
    if len(expected) == len(actual):
        return None
    shortest = min(len(expected), len(actual))
    which = "missing" if len(expected) > len(actual) else "extra"
    return (
        f"{_geometry_place(path)}: expected {_count(len(expected), noun)}, "
        f"got {len(actual)}, so {noun} {shortest + 1} is {which}"
    )


def _count(number: int, noun: str) -> str:
    """Write a number with a geometry noun, such as `1 vertex` or `2 groups`."""
    if number == 1:
        return f"1 {noun}"
    plural = "vertices" if noun == "vertex" else f"{noun}s"
    return f"{number} {plural}"


def _geometry_place(path: list[str]) -> str:
    """Write `geometry` followed by the path to a place in it."""
    return f"geometry: {', '.join(path)}" if path else "geometry"


def _geometry_form(geometry: DerivedGeometry | None) -> str:
    """Name the form of a geometry in plain words."""
    if geometry is None:
        return "no geometry"
    if isinstance(geometry, GeometryPoint):
        return "a point"
    if isinstance(geometry, GeometryLine):
        return f"a line of {_count(len(geometry.vertices), 'vertex')}"
    if isinstance(geometry, GeometryLines):
        return _count(len(geometry.lines), "linestring")
    return _count(len(geometry.components), "group")
