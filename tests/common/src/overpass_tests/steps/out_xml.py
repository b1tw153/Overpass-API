"""Steps that check the elements and the response envelope in XML query
output.

The response envelope is everything in the document outside the
elements that the query returns.

Two elements match when they have the same attributes and the same child
elements in the same sequence, with nothing missing or extra. Attribute
values must match as text. Whitespace outside attribute values and the
order of attributes don't matter.
"""

import xml.etree.ElementTree as ET
from collections import Counter

import pytest
from pytest_bdd import parsers, then

from overpass_tests.database import Database
from overpass_tests.steps import LICENSE_NOTICE, QueryResult

ENVELOPE_ELEMENTS = ("note", "meta")
OSM_VERSION = "0.6"


def _parse_expected_elements(docstring: str) -> ET.Element:
    """Return an osm element that holds the elements in the docstring.

    Raises ValueError for malformed XML.
    """
    try:
        return ET.fromstring(f"<osm>{docstring}</osm>")
    except ET.ParseError as error:
        raise ValueError(f"The docstring isn't well-formed XML: {error}") from error


def _parse_actual_document(result: QueryResult) -> ET.Element:
    """Return the root element of the output.

    Fails the test for malformed XML.
    """
    try:
        return ET.fromstring(result.body)
    except ET.ParseError as error:
        pytest.fail(f"The output isn't well-formed XML: {error}\n{result}")


def _extract_actual_elements(result: QueryResult) -> ET.Element:
    """Return the root element of the output without the envelope.

    Removes the attributes of the root element and the note and meta
    elements directly under it.

    Fails the test for malformed XML.
    """
    root = _parse_actual_document(result)
    root.attrib.clear()
    # TODO: Skip the remark elements without attributes when we support
    # the interpreter. They hold errors. A remark element with an ID is
    # a derived element.
    root[:] = [child for child in root if child.tag not in ENVELOPE_ELEMENTS]
    return root


def _extract_actual_envelope(result: QueryResult) -> ET.Element:
    """Return the root element of the output with only the envelope.

    Keeps the attributes of the root element and the note and meta
    elements directly under it.

    Fails the test for malformed XML.
    """
    root = _parse_actual_document(result)
    root[:] = [child for child in root if child.tag in ENVELOPE_ELEMENTS]
    return root


def _make_canonical_text(element: ET.Element) -> str:
    """Return the element as text that is equal for matching elements.

    Sorts attributes and removes whitespace around text. Puts each
    element on its own line so that a failed comparison shows a readable
    diff.
    """
    xml = ET.tostring(element, encoding="unicode")
    canonical_element = ET.fromstring(ET.canonicalize(xml, strip_text=True))
    ET.indent(canonical_element)
    return ET.tostring(canonical_element, encoding="unicode")


@then("the XML output exactly matches the elements in this order")
def then_the_xml_output_exactly_matches_the_elements_in_this_order(
    docstring: str, query_result: QueryResult
) -> None:
    """Check that the output has the same elements as the docstring.

    The elements must appear in the same sequence with nothing missing
    or extra. An empty docstring matches output without elements.

    Raises ValueError for a docstring with malformed XML.
    """
    expected = _make_canonical_text(_parse_expected_elements(docstring))
    actual = _make_canonical_text(_extract_actual_elements(query_result))
    assert actual == expected


@then("the XML output contains the elements")
def then_the_xml_output_contains_the_elements(
    docstring: str, query_result: QueryResult
) -> None:
    """Check that the output has each element in the docstring.

    The output can have other elements, and the elements can appear in
    any sequence. An element that appears more than once in the
    docstring must appear at least as many times in the output.

    Raises ValueError for a docstring with malformed XML or without
    elements.
    """
    expected = Counter(map(_make_canonical_text, _parse_expected_elements(docstring)))
    if not expected:
        raise ValueError("The step needs XML elements in its docstring.")

    actual = Counter(map(_make_canonical_text, _extract_actual_elements(query_result)))
    unmatched = "\n".join((expected - actual).elements())
    assert not unmatched, f"These expected elements are unmatched:\n{unmatched}"


@then("the XML output contains no elements")
def then_the_xml_output_contains_no_elements(query_result: QueryResult) -> None:
    """Check that the output is an XML document without elements.

    The note and meta elements of the response envelope don't count.

    Fails the test for malformed XML, including empty output. This step
    doesn't check whether the query completed.
    """
    root = _extract_actual_elements(query_result)
    assert len(root) == 0, (
        f"The output contains elements:\n{_make_canonical_text(root)}"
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
    root = ET.Element("osm", version=OSM_VERSION, generator=generator)
    ET.SubElement(root, "note").text = LICENSE_NOTICE
    meta = ET.SubElement(root, "meta", osm_base=database.base_version)
    if with_areas:
        if database.area_version is None:
            raise ValueError("The step needs a database with area generation.")
        meta.set("areas", database.area_version)

    expected = _make_canonical_text(root)
    actual = _make_canonical_text(_extract_actual_envelope(query_result))
    assert actual == expected
