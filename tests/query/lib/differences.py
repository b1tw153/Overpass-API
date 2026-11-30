"""Describes how an actual XML result differs from an expected one."""

from collections import defaultdict
from collections.abc import Callable, Iterable, Mapping
from dataclasses import fields

from lib.xml_result import Action, Element, Header, XmlResult

REPORT_LINE_LIMIT = 20
"""The number of difference lines that a report shows. The rest is counted."""

VALUE_LIMIT = 200
"""The number of characters of one value that a report shows."""

_Key = tuple[str, int, int]
"""The type, the ID and the occurrence of an element. Occurrences count from 1.

An action has the key of the element that it concerns.
"""


def describe_differences(
    expected: XmlResult, actual: XmlResult, line_limit: int = REPORT_LINE_LIMIT
) -> str | None:
    """Report what differs between an expected and an actual result.

    Elements are matched by type and ID. An element that appears several times
    is matched occurrence by occurrence, in output order. The report lists the
    differences in the header fields, a different order of the elements that
    both results hold, the missing elements, the extra elements and the changed
    elements with the parts that changed. After a first line with the counts,
    it shows at most `line_limit` lines and says how many more there are.

    Actions are matched in the same way, by the type and ID of the element that
    each concerns. The report lists a different order of the actions, the
    missing and extra actions, and the changed actions with the parts that
    changed: the action type, the old element and the new element. The first
    line counts the actions only if either result holds one.

    Returns:
        The report, or None if the results are equal.
    """
    expected_by_key = _index(expected.elements, _element_key)
    actual_by_key = _index(actual.elements, _element_key)
    missing = [key for key in expected_by_key if key not in actual_by_key]
    extra = [key for key in actual_by_key if key not in expected_by_key]
    changed = [
        key
        for key, wanted in expected_by_key.items()
        if key in actual_by_key and wanted != actual_by_key[key]
    ]
    header_lines = _header_lines(expected.header, actual.header)
    order_line = _order_line("elements", expected_by_key, actual_by_key)
    expected_actions = _index(expected.actions, _action_key)
    actual_actions = _index(actual.actions, _action_key)
    missing_actions = [key for key in expected_actions if key not in actual_actions]
    extra_actions = [key for key in actual_actions if key not in expected_actions]
    changed_actions = [
        key
        for key, wanted_action in expected_actions.items()
        if key in actual_actions and wanted_action != actual_actions[key]
    ]
    action_order_line = _order_line("actions", expected_actions, actual_actions)

    lines = header_lines + ([order_line] if order_line else [])
    lines += [f"Missing: {_name(key, expected_by_key)}." for key in missing]
    lines += [f"Extra: {_name(key, actual_by_key)}." for key in extra]
    lines += [
        f"Changed: {_name(key, actual_by_key)}: "
        f"{_element_changes(expected_by_key[key], actual_by_key[key])}"
        for key in changed
    ]
    if action_order_line:
        lines.append(action_order_line)
    lines += [
        f"Missing action: {_action_name(key, expected_actions)}."
        for key in missing_actions
    ]
    lines += [
        f"Extra action: {_action_name(key, actual_actions)}." for key in extra_actions
    ]
    lines += [
        f"Changed action: {_name(key, actual_actions)}: "
        f"{_action_changes(expected_actions[key], actual_actions[key])}"
        for key in changed_actions
    ]
    if not lines:
        return None
    summary = (
        f"Header fields that differ: {len(header_lines)}. "
        f"Elements missing: {len(missing)}, extra: {len(extra)}, "
        f"changed: {len(changed)}."
    )
    if expected.actions or actual.actions:
        summary += (
            f" Actions missing: {len(missing_actions)}, "
            f"extra: {len(extra_actions)}, changed: {len(changed_actions)}."
        )
    shown = lines[:line_limit]
    if len(lines) > line_limit:
        shown.append(f"... and {len(lines) - line_limit} more differences.")
    return "\n".join([summary, *shown])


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
        identity = identify(item)
        seen[identity] += 1
        indexed[*identity, seen[identity]] = item
    return indexed


def _name(key: _Key, elements: Mapping[_Key, object]) -> str:
    """Name an element as `node 1`, with its occurrence if the ID repeats."""
    element_type, element_id, occurrence = key
    repeated = (element_type, element_id, 2) in elements
    if repeated or occurrence > 1:
        return f"{element_type} {element_id} (occurrence {occurrence})"
    return f"{element_type} {element_id}"


def _order_line(
    noun: str,
    expected_elements: Mapping[_Key, object],
    actual_elements: Mapping[_Key, object],
) -> str | None:
    """Describe where the order of the shared items first differs, or None.

    `noun` is `elements` or `actions`. It names the items in the description.
    """
    expected_keys = list(expected_elements)
    actual_keys = list(actual_elements)
    actual_set = set(actual_keys)
    expected_set = set(expected_keys)
    wanted = [key for key in expected_keys if key in actual_set]
    found = [key for key in actual_keys if key in expected_set]
    for position, (want, got) in enumerate(zip(wanted, found, strict=True), start=1):
        if want != got:
            return (
                f"The order differs. Among the {noun} that both results hold, "
                f"{noun[:-1]} {position} should be {_name(want, expected_elements)}, "
                f"but is {_name(got, actual_elements)}."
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


def _element_changes(expected: Element, actual: Element) -> str:
    """Describe the parts of an element that differ."""
    parts = []
    if expected.attributes != actual.attributes:
        parts.append(_attribute_changes(expected.attributes, actual.attributes))
    for name in ("tags", "node_refs", "members"):
        wanted = getattr(expected, name)
        found = getattr(actual, name)
        if wanted != found:
            parts.append(f"{name}: expected {_short(wanted)}, got {_short(found)}.")
    return " ".join(parts)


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
    text = repr(value)
    if len(text) <= VALUE_LIMIT:
        return text
    return f"{text[:VALUE_LIMIT]}... ({len(text) - VALUE_LIMIT} more characters)"
