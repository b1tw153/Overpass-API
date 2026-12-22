"""Steps that check the elements and the response envelope in XML query
output.

The response envelope is everything in the document outside the
elements that the query returns.
"""

import xml.etree.ElementTree as ET
from collections import Counter

import pytest
from pytest_bdd import parsers, then

from overpass_tests.steps import Database, QueryResult

ENVELOPE_ELEMENTS = ("note", "meta")
OSM_VERSION = "0.6"
NOTE = (
    "The data included in this document is from www.openstreetmap.org. "
    "The data is made available under ODbL."
)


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
    """Return the root element of the output.

    Fails the test for malformed XML.
    """
    try:
        return _parse(result.body)
    except ET.ParseError as error:
        pytest.fail(
            f"The output isn't well-formed XML: {error}\n"
            f"Output:\n{result.body}\n"
            f"Standard error:\n{result.stderr}"
        )


def _output_elements(result: QueryResult) -> ET.Element:
    """Return the root element of the output without the envelope.

    Removes the attributes of the root element and the note and meta
    elements directly under it.

    Fails the test for malformed XML.
    """
    root = _parse_output(result)
    root.attrib.clear()
    root[:] = [child for child in root if child.tag not in ENVELOPE_ELEMENTS]
    return root


def _output_envelope(result: QueryResult) -> ET.Element:
    """Return the root element of the output with only the envelope.

    Keeps the attributes of the root element and the note and meta
    elements directly under it.

    Fails the test for malformed XML.
    """
    root = _parse_output(result)
    root[:] = [child for child in root if child.tag in ENVELOPE_ELEMENTS]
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
    actual = _format(_output_elements(query_result))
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

    actual = Counter(_format(element) for element in _output_elements(query_result))
    unmatched = "\n".join((expected - actual).elements())
    assert not unmatched, (
        f"These expected elements are unmatched:\n{unmatched}\n"
        f"Output:\n{query_result.body}"
    )


@then(
    parsers.re(r"the XML response envelope is correct(?P<with_areas> with areas)?"),
    converters={"with_areas": bool},
)
def then_the_xml_response_envelope_is_correct(
    with_areas: bool, database: Database, query_result: QueryResult, generator: str
) -> None:
    """Check the parts of the output outside the elements.

    The osm element must have the OSM version and the generator of the
    build. It must hold the note and then the meta element. The meta
    element must have the base version of the database. It must have the
    area version of the database when the step specifies areas, and no
    area version otherwise.

    Raises ValueError when the step specifies areas for a database
    without area generation.
    """
    if with_areas and not database.areas:
        raise ValueError("The step needs a database with area generation.")

    root = ET.Element("osm", version=OSM_VERSION, generator=generator)
    ET.SubElement(root, "note").text = NOTE
    meta = ET.SubElement(root, "meta", osm_base=database.base_version)
    if with_areas:
        meta.set("areas", database.area_version)

    expected = _format(_parse(ET.tostring(root, encoding="unicode")))
    actual = _format(_output_envelope(query_result))
    assert actual == expected
