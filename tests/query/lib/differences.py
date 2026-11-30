"""Describes how an actual XML result differs from an expected one."""

from collections import defaultdict
from dataclasses import fields

from lib.xml_result import Element, Header, XmlResult

REPORT_LINE_LIMIT = 20
"""The number of difference lines that a report shows. The rest is counted."""

VALUE_LIMIT = 200
"""The number of characters of one value that a report shows."""

_Key = tuple[str, int, int]
"""The type, the ID and the occurrence of an element. Occurrences count from 1."""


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

    Returns:
        The report, or None if the results are equal.
    """
    expected_by_key = _index(expected.elements)
    actual_by_key = _index(actual.elements)
    missing = [key for key in expected_by_key if key not in actual_by_key]
    extra = [key for key in actual_by_key if key not in expected_by_key]
    changed = [
        key
        for key, wanted in expected_by_key.items()
        if key in actual_by_key and wanted != actual_by_key[key]
    ]
    header_lines = _header_lines(expected.header, actual.header)
    order_line = _order_line(expected_by_key, actual_by_key)

    lines = header_lines + ([order_line] if order_line else [])
    lines += [f"Missing: {_name(key, expected_by_key)}." for key in missing]
    lines += [f"Extra: {_name(key, actual_by_key)}." for key in extra]
    lines += [
        f"Changed: {_name(key, actual_by_key)}: "
        f"{_element_changes(expected_by_key[key], actual_by_key[key])}"
        for key in changed
    ]
    if not lines:
        return None
    summary = (
        f"Header fields that differ: {len(header_lines)}. "
        f"Elements missing: {len(missing)}, extra: {len(extra)}, "
        f"changed: {len(changed)}."
    )
    shown = lines[:line_limit]
    if len(lines) > line_limit:
        shown.append(f"... and {len(lines) - line_limit} more differences.")
    return "\n".join([summary, *shown])


def _index(elements: list[Element]) -> dict[_Key, Element]:
    """Map each element to its type, ID and occurrence, in output order."""
    seen: defaultdict[tuple[str, int], int] = defaultdict(int)
    indexed: dict[_Key, Element] = {}
    for element in elements:
        seen[element.type, element.id] += 1
        indexed[element.type, element.id, seen[element.type, element.id]] = element
    return indexed


def _name(key: _Key, elements: dict[_Key, Element]) -> str:
    """Name an element as `node 1`, with its occurrence if the ID repeats."""
    element_type, element_id, occurrence = key
    repeated = (element_type, element_id, 2) in elements
    if repeated or occurrence > 1:
        return f"{element_type} {element_id} (occurrence {occurrence})"
    return f"{element_type} {element_id}"


def _order_line(
    expected_elements: dict[_Key, Element], actual_elements: dict[_Key, Element]
) -> str | None:
    """Describe where the order of the shared elements first differs, or None."""
    expected_keys = list(expected_elements)
    actual_keys = list(actual_elements)
    actual_set = set(actual_keys)
    expected_set = set(expected_keys)
    wanted = [key for key in expected_keys if key in actual_set]
    found = [key for key in actual_keys if key in expected_set]
    for position, (want, got) in enumerate(zip(wanted, found, strict=True), start=1):
        if want != got:
            return (
                "The order differs. Among the elements that both results hold, "
                f"element {position} should be {_name(want, expected_elements)}, "
                f"but is {_name(got, expected_elements)}."
            )
    return None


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
