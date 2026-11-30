"""Unit tests for `lib.compare`. They do not run Overpass."""

import pytest

from lib.compare import check_xml_result, expand_placeholders, first_difference
from lib.runner import RunRecord
from lib.xml_result import XmlResultError, parse_xml_result

BUILD = "1.0 abcd1234"

ACTUAL = """<?xml version="1.0" encoding="UTF-8"?>
<osm version="0.6" generator="Overpass API 1.0 abcd1234">
<note>Note.</note>
<meta osm_base="2020-01-01T00:00:00Z"/>

  <node id="1" lat="51.0000000" lon="7.0000000">
    <tag k="a" v="1"/>
    <tag k="b" v="2"/>
  </node>
  <node id="2" lat="51.0000000" lon="7.1000000"/>

</osm>
"""


def _osm(body: str) -> str:
    return f'<osm version="0.6" generator="g">{body}</osm>'


def _record(stdout: str, stderr: str = "") -> RunRecord:
    return RunRecord(0, None, 0.1, stdout, stderr)


def _difference(expected: str, actual: str = ACTUAL) -> str | None:
    return first_difference(parse_xml_result(expected), parse_xml_result(actual))


def test_expands_the_build_placeholder() -> None:
    text = expand_placeholders('generator="{build}"', BUILD)
    assert text == 'generator="1.0 abcd1234"'


def test_equal_results_have_no_difference() -> None:
    assert _difference(ACTUAL) is None


def test_whitespace_and_attribute_order_do_not_matter() -> None:
    expected = (
        '<osm generator="Overpass API 1.0 abcd1234" version="0.6">'
        '<note>Note.</note><meta osm_base="2020-01-01T00:00:00Z"/>'
        '<node lon="7.0" lat="51.0" id="1"><tag k="a" v="1"/><tag k="b" v="2"/>'
        '</node><node id="2" lon="7.1" lat="51.0"/></osm>'
    )
    assert _difference(expected) is None


def test_coordinate_differing_by_one_unit_is_a_difference() -> None:
    expected = ACTUAL.replace(
        'lat="51.0000000" lon="7.0000000"', 'lat="51.0000001" lon="7.0"'
    )
    result = _difference(expected)
    assert result is not None
    assert "node 1, attributes" in result


def test_header_version_difference() -> None:
    result = _difference(ACTUAL.replace('version="0.6"', 'version="0.5"'))
    assert result == "Header field version: expected '0.5', got '0.6'."


def test_header_note_difference() -> None:
    result = _difference(ACTUAL.replace("Note.", "Other."))
    assert result is not None
    assert result.startswith("Header field note")


def test_header_meta_difference() -> None:
    result = _difference(ACTUAL.replace("2020-01-01", "2021-01-01"))
    assert result is not None
    assert result.startswith("Header field meta")


def test_changed_tag_value_is_named() -> None:
    result = _difference(ACTUAL.replace('v="2"', 'v="3"'))
    assert result is not None
    assert "Element 1" in result
    assert "node 1, tags" in result


def test_tag_order_is_significant() -> None:
    swapped = ACTUAL.replace(
        '<tag k="a" v="1"/>\n    <tag k="b" v="2"/>',
        '<tag k="b" v="2"/>\n    <tag k="a" v="1"/>',
    )
    assert _difference(swapped) is not None


def test_element_order_is_significant() -> None:
    first = '<node id="1" lat="1" lon="1"/>'
    second = '<node id="2" lat="1" lon="1"/>'
    result = _difference(_osm(second + first), _osm(first + second))
    assert result is not None
    assert "expected node 2, got node 1" in result


def test_missing_element_is_named() -> None:
    expected = ACTUAL.replace("</osm>", '<way id="9"/></osm>')
    result = _difference(expected)
    assert result is not None
    assert "first missing element is way 9, element 3" in result


def test_extra_element_is_named() -> None:
    expected = ACTUAL.replace('<node id="2" lat="51.0000000" lon="7.1000000"/>', "")
    result = _difference(expected)
    assert result is not None
    assert "first extra element is node 2, element 2" in result


def test_way_node_references_differ_in_value_and_count() -> None:
    way = _osm('<way id="1"><nd ref="1"/><nd ref="2"/></way>')
    assert _difference(way, way.replace('"2"', '"3"')) is not None
    shorter = _osm('<way id="1"><nd ref="1"/></way>')
    result = _difference(way, shorter)
    assert result is not None
    assert "way 1, node_refs" in result


def test_relation_members_differ_in_role_and_count() -> None:
    relation = _osm(
        '<relation id="1"><member type="node" ref="1" role="x"/>'
        '<member type="node" ref="2" role="x"/></relation>'
    )
    assert _difference(relation, relation.replace('"x"', '"y"')) is not None
    shorter = _osm('<relation id="1"><member type="node" ref="1" role="x"/></relation>')
    result = _difference(relation, shorter)
    assert result is not None
    assert "relation 1, members" in result


def test_check_expands_the_placeholder() -> None:
    expected = ACTUAL.replace("1.0 abcd1234", "{build}")
    check_xml_result(expected, _record(ACTUAL), BUILD)


def test_check_fails_with_the_difference_and_the_diagnosis() -> None:
    expected = ACTUAL.replace("1.0 abcd1234", "{build}")
    with pytest.raises(AssertionError) as info:
        check_xml_result(expected, _record(ACTUAL, "a remark"), "2.0 ffffffff")
    message = str(info.value)
    assert "Header field generator" in message
    assert "exit status 0" in message
    assert "a remark" in message


def test_check_rejects_output_that_is_not_xml_with_the_diagnosis() -> None:
    with pytest.raises(AssertionError) as info:
        check_xml_result(ACTUAL, _record("not xml", "boom"), BUILD)
    message = str(info.value)
    assert "not Overpass XML" in message
    assert "boom" in message
    assert "not xml" in message


def test_check_rejects_expected_text_that_is_not_xml() -> None:
    with pytest.raises(XmlResultError, match="expected result is invalid"):
        check_xml_result("node 1", _record(ACTUAL), BUILD)
