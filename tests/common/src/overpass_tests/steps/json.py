"""Steps that check the elements and the response envelope in JSON query
output.

The response envelope is everything in the document outside the
elements that the query returns.
"""

import json
from collections import Counter
from typing import Any

import pytest
from pytest_bdd import parsers, then

from overpass_tests.steps import Database, QueryResult

ENVELOPE_KEYS = ("version", "generator", "osm3s")
OSM_VERSION = 0.6
COPYRIGHT = (
    "The data included in this document is from www.openstreetmap.org. "
    "The data is made available under ODbL."
)


def _parse_docstring(docstring: str) -> list[Any]:
    """Return the elements in the docstring.

    Raises ValueError for malformed JSON.
    """
    try:
        elements: list[Any] = json.loads(f"[{docstring}]")
    except json.JSONDecodeError as error:
        raise ValueError(
            f"The docstring isn't a well-formed sequence of JSON elements: {error}"
        ) from error
    return elements


def _parse_output(result: QueryResult) -> dict[str, Any]:
    """Return the top-level object of the output.

    Fails the test for malformed JSON.
    """
    try:
        output: dict[str, Any] = json.loads(result.body)
    except json.JSONDecodeError as error:
        pytest.fail(
            f"The output isn't well-formed JSON: {error}\n"
            f"Output:\n{result.body}\n"
            f"Standard error:\n{result.stderr}"
        )
    return output


def _output_elements(result: QueryResult) -> list[Any]:
    """Return the elements in the output.

    Fails the test for malformed JSON.
    """
    elements: list[Any] = _parse_output(result)["elements"]
    return elements


def _output_envelope(result: QueryResult) -> dict[str, Any]:
    """Return the top-level object of the output with only the envelope.

    Keeps the version, generator and osm3s keys.

    Fails the test for malformed JSON.
    """
    output = _parse_output(result)
    return {key: value for key, value in output.items() if key in ENVELOPE_KEYS}


def _format(value: Any) -> str:
    """Return the value as indented JSON with sorted keys."""
    return json.dumps(value, ensure_ascii=False, indent=2, sort_keys=True)


@then("the JSON output exactly matches the elements")
def then_the_json_output_exactly_matches_the_elements(
    docstring: str, query_result: QueryResult
) -> None:
    """Check that the output has the same elements as the docstring.

    The docstring has the elements separated by commas, without
    enclosing brackets. The elements and the items in their arrays must
    appear in the same sequence with nothing missing or extra. The order
    of keys, whitespace outside strings and trailing zeros after a
    decimal point don't matter. A number with a decimal point doesn't
    match an integer. An empty docstring matches output without
    elements.

    Raises ValueError for a docstring with malformed JSON.
    """
    expected = _format(_parse_docstring(docstring))
    actual = _format(_output_elements(query_result))
    assert actual == expected


@then("the JSON output contains the elements")
def then_the_json_output_contains_the_elements(
    docstring: str, query_result: QueryResult
) -> None:
    """Check that the output has each element in the docstring.

    The docstring has the elements separated by commas, without
    enclosing brackets. The output can have other elements, and the
    elements can appear in any sequence. An element that appears more
    than once in the docstring must appear at least as many times in the
    output. The items in arrays must appear in the same sequence with
    nothing missing or extra. The order of keys, whitespace outside
    strings and trailing zeros after a decimal point don't matter. A
    number with a decimal point doesn't match an integer.

    Raises ValueError for a docstring with malformed JSON or without
    elements.
    """
    expected = Counter(_format(element) for element in _parse_docstring(docstring))
    if not expected:
        raise ValueError("The step needs JSON elements in its docstring.")

    actual = Counter(_format(element) for element in _output_elements(query_result))
    unmatched = "\n".join((expected - actual).elements())
    assert not unmatched, (
        f"These expected elements are unmatched:\n{unmatched}\n"
        f"Output:\n{query_result.body}"
    )


@then(
    parsers.re(r"the JSON response envelope is correct(?P<with_areas> with areas)?"),
    converters={"with_areas": bool},
)
def then_the_json_response_envelope_is_correct(
    with_areas: bool, database: Database, query_result: QueryResult, generator: str
) -> None:
    """Check the parts of the output outside the elements.

    The top-level object must have the OSM version and the generator of
    the build. Its osm3s object must have the copyright and the base
    version of the database. The osm3s object must have the area version
    of the database when the step specifies areas, and no area version
    otherwise.

    Raises ValueError when the step specifies areas for a database
    without area generation.
    """
    if with_areas and not database.areas:
        raise ValueError("The step needs a database with area generation.")

    osm3s = {"timestamp_osm_base": database.base_version, "copyright": COPYRIGHT}
    if with_areas:
        osm3s["timestamp_areas_base"] = database.area_version

    expected = _format({"version": OSM_VERSION, "generator": generator, "osm3s": osm3s})
    actual = _format(_output_envelope(query_result))
    assert actual == expected
