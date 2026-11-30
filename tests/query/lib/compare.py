"""Compares an expected and an actual Overpass XML result."""

from dataclasses import fields

from lib.runner import RunRecord
from lib.xml_result import (
    Element,
    Header,
    XmlResult,
    XmlResultError,
    parse_xml_result,
)

BUILD_PLACEHOLDER = "{build}"
"""Stands for the version and source hash of the build in an expected result."""


def expand_placeholders(expected_text: str, build_id: str) -> str:
    """Replace the placeholder `{build}` with `build_id`."""
    return expected_text.replace(BUILD_PLACEHOLDER, build_id)


def first_difference(expected: XmlResult, actual: XmlResult) -> str | None:
    """Describe the first difference between two results.

    Header fields are compared first, then the elements in order. Tags, node
    references and relation members are compared in the order given.

    Returns:
        A description with the expected and the actual value, or None if the
        results are equal.
    """
    header_difference = _header_difference(expected.header, actual.header)
    if header_difference is not None:
        return header_difference
    wanted_elements = expected.elements
    found_elements = actual.elements
    for position, (wanted, found) in enumerate(
        zip(wanted_elements, found_elements, strict=False), start=1
    ):
        difference = _element_difference(wanted, found)
        if difference is not None:
            return f"Element {position} of the output: {difference}"
    common = min(len(wanted_elements), len(found_elements))
    if len(found_elements) > common:
        surplus = found_elements[common]
        return (
            f"The output has {len(found_elements)} elements, but "
            f"{len(wanted_elements)} were expected. The first extra element is "
            f"{surplus.type} {surplus.id}, element {common + 1}."
        )
    if len(wanted_elements) > common:
        missing = wanted_elements[common]
        return (
            f"The output has {len(found_elements)} elements, but "
            f"{len(wanted_elements)} were expected. The first missing element "
            f"is {missing.type} {missing.id}, element {common + 1}."
        )
    return None


def _header_difference(expected: Header, actual: Header) -> str | None:
    """Describe the first differing header field, or None."""
    if expected == actual:
        return None
    for header_field in fields(Header):
        wanted = getattr(expected, header_field.name)
        found = getattr(actual, header_field.name)
        if wanted != found:
            return (
                f"Header field {header_field.name}: expected {wanted!r}, got {found!r}."
            )
    return None


def _element_difference(expected: Element, actual: Element) -> str | None:
    """Describe the first difference between two elements, or None."""
    if expected == actual:
        return None
    if (expected.type, expected.id) != (actual.type, actual.id):
        return f"expected {expected.type} {expected.id}, got {actual.type} {actual.id}."
    for element_field in fields(Element):
        wanted = getattr(expected, element_field.name)
        found = getattr(actual, element_field.name)
        if wanted != found:
            return (
                f"{actual.type} {actual.id}, {element_field.name}: "
                f"expected {wanted!r}, got {found!r}."
            )
    return None


def check_xml_result(expected_text: str, record: RunRecord, build_id: str) -> None:
    """Compare the expected XML with the output of a run and raise on a difference.

    Args:
        expected_text: The expected result. It may hold `{build}`.
        record: The run that produced the output.
        build_id: The value for the placeholder `{build}`.

    Raises:
        AssertionError: If the output is not Overpass XML or differs from the
            expected result. The message names the first difference and holds
            the diagnosis of the run.
        XmlResultError: If the expected text is not Overpass XML.
    """
    try:
        expected = parse_xml_result(expand_placeholders(expected_text, build_id))
    except XmlResultError as error:
        raise XmlResultError(f"The expected result is invalid. {error}") from error
    try:
        actual = parse_xml_result(record.stdout)
    except XmlResultError as error:
        raise AssertionError(
            f"The output is not Overpass XML. {error}\n{record.diagnosis()}"
        ) from error
    difference = first_difference(expected, actual)
    if difference is not None:
        raise AssertionError(
            f"The XML result differs. {difference}\n{record.diagnosis()}"
        )
