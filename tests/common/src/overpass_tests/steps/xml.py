"""Steps that check the elements in XML query output."""

import xml.etree.ElementTree as ET
from collections import Counter

import pytest
from pytest_bdd import then

from overpass_tests.steps import QueryResult

ENVELOPE_ELEMENTS = ("note", "meta")


def _parse(xml: str) -> ET.Element:
    """Return the root element of the XML in a normal form.

    Sorts attributes and removes whitespace around text. Keeps the
    sequence of the elements.

    Raises ParseError for malformed XML.
    """
    return ET.fromstring(ET.canonicalize(xml, strip_text=True))


def _parse_docstring(docstring: str) -> ET.Element:
    """Return an osm element that holds the elements in the docstring.

    Raises ValueError for malformed XML.
    """
    try:
        return _parse(f"<osm>{docstring}</osm>")
    except ET.ParseError as error:
        raise ValueError(f"The docstring isn't well-formed XML: {error}") from error


def _parse_output(result: QueryResult) -> ET.Element:
    """Return the osm element of the output without its envelope.

    Removes the attributes of the osm element and the note and meta
    elements directly under it.

    Fails the test for malformed XML.
    """
    try:
        root = _parse(result.body)
    except ET.ParseError as error:
        pytest.fail(
            f"The output isn't well-formed XML: {error}\n"
            f"Output:\n{result.body}\n"
            f"Standard error:\n{result.stderr}"
        )
    root.attrib.clear()
    root[:] = [child for child in root if child.tag not in ENVELOPE_ELEMENTS]
    return root


def _format(element: ET.Element) -> str:
    """Indent the element in place and return it as XML."""
    ET.indent(element)
    return ET.tostring(element, encoding="unicode")


@then("the XML output exactly matches the elements")
def then_the_xml_output_exactly_matches_the_elements(
    docstring: str, query_result: QueryResult
) -> None:
    """Check that the output has the same elements as the docstring.

    The elements and their child elements must appear in the same
    sequence with nothing missing or extra. Attribute values must match
    as text. Whitespace outside attribute values and the order of
    attributes don't matter. An empty docstring matches output without
    elements.

    Raises ValueError for a docstring with malformed XML.
    """
    expected = _format(_parse_docstring(docstring))
    actual = _format(_parse_output(query_result))
    assert actual == expected


@then("the XML output contains the elements")
def then_the_xml_output_contains_the_elements(
    docstring: str, query_result: QueryResult
) -> None:
    """Check that the output has each element in the docstring.

    The output can have other elements, and the elements can appear in
    any sequence. An element that appears more than once in the
    docstring must appear at least as many times in the output. Child
    elements must appear in the same sequence with nothing missing or
    extra. Attribute values must match as text. Whitespace outside
    attribute values and the order of attributes don't matter.

    Raises ValueError for a docstring with malformed XML or without
    elements.
    """
    expected = Counter(_format(element) for element in _parse_docstring(docstring))
    if not expected:
        raise ValueError("The step needs XML elements in its docstring.")

    actual = Counter(_format(element) for element in _parse_output(query_result))
    unmatched = "\n".join((expected - actual).elements())
    assert not unmatched, (
        f"These expected elements are unmatched:\n{unmatched}\n"
        f"Output:\n{query_result.body}"
    )
