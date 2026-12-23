"""Steps that check the elements and the response envelope in JSON query
output.

The response envelope is everything in the document outside the
elements that the query returns.

A docstring has its elements separated by commas, without enclosing
brackets. Two elements match when they have the same keys and values,
with nothing missing or extra. The items in arrays must appear in the
same sequence. The order of keys and whitespace outside strings don't
matter. Numbers match without regard to trailing zeros, but a number
with a decimal point doesn't match an integer. For example, 1.50 matches
1.5, but 1.0 doesn't match 1.
"""

import json
from collections import Counter
from typing import Any

import pytest
from pytest_bdd import parsers, then

from overpass_tests.database import Database
from overpass_tests.steps import LICENSE_NOTICE, QueryResult

ENVELOPE_KEYS = ("version", "generator", "osm3s")
OSM_VERSION = 0.6


def _parse_expected_elements(docstring: str) -> list[Any]:
    """Return the elements in the docstring.

    Raises ValueError for malformed JSON.
    """
    try:
        return json.loads(f"[{docstring}]")
    except json.JSONDecodeError as error:
        raise ValueError(
            f"The docstring isn't a well-formed sequence of JSON elements: {error}"
        ) from error


def _parse_actual_document(result: QueryResult) -> dict[str, Any]:
    """Return the top-level object of the output.

    Fails the test for malformed JSON.
    """
    try:
        return json.loads(result.body)
    except json.JSONDecodeError as error:
        pytest.fail(f"The output isn't well-formed JSON: {error}\n{result}")


def _extract_actual_elements(result: QueryResult) -> list[Any]:
    """Return the elements in the output.

    Fails the test for malformed JSON.
    """
    return _parse_actual_document(result)["elements"]


def _extract_actual_envelope(result: QueryResult) -> dict[str, Any]:
    """Return the top-level object of the output with only the envelope.

    Keeps the version, generator and osm3s keys.

    Fails the test for malformed JSON.
    """
    output = _parse_actual_document(result)
    return {key: value for key, value in output.items() if key in ENVELOPE_KEYS}


def _make_canonical_text(value: Any) -> str:
    """Return the value as text that is equal for matching values.

    Sorts the keys of objects. Indents the text and keeps non-ASCII
    characters so that a failed comparison shows a readable diff.
    """
    return json.dumps(value, ensure_ascii=False, indent=2, sort_keys=True)


@then("the JSON output exactly matches the elements in this order")
def then_the_json_output_exactly_matches_the_elements_in_this_order(
    docstring: str, query_result: QueryResult
) -> None:
    """Check that the output has the same elements as the docstring.

    The elements must appear in the same sequence with nothing missing
    or extra. An empty docstring matches output without elements.

    Raises ValueError for a docstring with malformed JSON.
    """
    expected = _make_canonical_text(_parse_expected_elements(docstring))
    actual = _make_canonical_text(_extract_actual_elements(query_result))
    assert actual == expected


@then("the JSON output contains the elements")
def then_the_json_output_contains_the_elements(
    docstring: str, query_result: QueryResult
) -> None:
    """Check that the output has each element in the docstring.

    The output can have other elements, and the elements can appear in
    any sequence. An element that appears more than once in the
    docstring must appear at least as many times in the output.

    Raises ValueError for a docstring with malformed JSON or without
    elements.
    """
    expected = Counter(map(_make_canonical_text, _parse_expected_elements(docstring)))
    if not expected:
        raise ValueError("The step needs JSON elements in its docstring.")

    actual = Counter(map(_make_canonical_text, _extract_actual_elements(query_result)))
    unmatched = "\n".join((expected - actual).elements())
    assert not unmatched, f"These expected elements are unmatched:\n{unmatched}"


@then("the JSON output contains no elements")
def then_the_json_output_contains_no_elements(query_result: QueryResult) -> None:
    """Check that the output is a JSON document without elements.

    Fails the test for malformed JSON, including empty output. This step
    doesn't check whether the query completed.
    """
    elements = _extract_actual_elements(query_result)
    assert not elements, (
        f"The output contains elements:\n{_make_canonical_text(elements)}"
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
    osm3s = {"timestamp_osm_base": database.base_version, "copyright": LICENSE_NOTICE}
    if with_areas:
        if database.area_version is None:
            raise ValueError("The step needs a database with area generation.")
        osm3s["timestamp_areas_base"] = database.area_version

    expected = _make_canonical_text(
        {"version": OSM_VERSION, "generator": generator, "osm3s": osm3s}
    )
    actual = _make_canonical_text(_extract_actual_envelope(query_result))
    assert actual == expected
