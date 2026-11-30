"""Unit tests for `lib.differences`. They do not run Overpass."""

from lib.differences import REPORT_LINE_LIMIT, describe_differences
from lib.xml_result import parse_xml_result

ACTUAL = """<?xml version="1.0" encoding="UTF-8"?>
<osm version="0.6" generator="Overpass API 1.0 abcd1234">
<note>Note.</note>
<meta osm_base="2012-09-12T06:55:00Z"/>

  <node id="1" lat="51.0000000" lon="7.0000000">
    <tag k="a" v="1"/>
    <tag k="b" v="2"/>
  </node>
  <node id="2" lat="51.0000000" lon="7.1000000"/>

</osm>
"""

PLAIN_NODE_1 = '<node id="1" lat="1" lon="1"/>'
PLAIN_NODE_2 = '<node id="2" lat="1" lon="1"/>'

NODE_1_V1 = '<node id="1" lat="51.0" lon="7.0" version="1"/>'
NODE_1_V2 = '<node id="1" lat="51.0" lon="7.0" version="2"><tag k="a" v="b"/></node>'
NODE_2_V1 = '<node id="2" lat="51.0" lon="7.1" version="1"/>'
NODE_2_DELETED = '<node id="2" visible="false" version="2"/>'
NODE_3_V1 = '<node id="3" lat="51.1" lon="7.1" version="1"/>'

CREATE_NODE_3 = f'<action type="create">{NODE_3_V1}</action>'
MODIFY_NODE_1 = (
    f'<action type="modify"><old>{NODE_1_V1}</old><new>{NODE_1_V2}</new></action>'
)
DELETE_NODE_2 = f'<action type="delete"><old>{NODE_2_V1}</old></action>'
DELETE_NODE_2_WITH_NEW = (
    f'<action type="delete"><old>{NODE_2_V1}</old><new>{NODE_2_DELETED}</new></action>'
)


def _osm(body: str) -> str:
    return f'<osm version="0.6" generator="g">{body}</osm>'


ALL_ACTIONS = _osm(MODIFY_NODE_1 + DELETE_NODE_2_WITH_NEW + CREATE_NODE_3)


def _report(expected: str, actual: str = ACTUAL, limit: int = 20) -> str | None:
    return describe_differences(
        parse_xml_result(expected), parse_xml_result(actual), limit
    )


def test_equal_results_have_no_report() -> None:
    assert _report(ACTUAL) is None


def test_whitespace_and_attribute_order_do_not_matter() -> None:
    expected = (
        '<osm generator="Overpass API 1.0 abcd1234" version="0.6">'
        '<note>Note.</note><meta osm_base="2012-09-12T06:55:00Z"/>'
        '<node lon="7.0" lat="51.0" id="1"><tag k="a" v="1"/><tag k="b" v="2"/>'
        '</node><node id="2" lon="7.1" lat="51.0"/></osm>'
    )
    assert _report(expected) is None


def test_the_report_starts_with_the_counts() -> None:
    expected = _osm(PLAIN_NODE_1 + '<way id="9"/>')
    report = _report(expected, _osm(PLAIN_NODE_2 + '<node id="3" lat="1" lon="1"/>'))
    assert report is not None
    assert report.splitlines()[0] == (
        "Header fields that differ: 0. Elements missing: 2, extra: 2, changed: 0."
    )


def test_missing_elements_are_listed() -> None:
    expected = ACTUAL.replace("</osm>", '<way id="9"/><relation id="4"/></osm>')
    report = _report(expected)
    assert report is not None
    assert "Missing: way 9." in report
    assert "Missing: relation 4." in report
    assert "Extra" not in report


def test_extra_elements_are_listed() -> None:
    expected = ACTUAL.replace('<node id="2" lat="51.0000000" lon="7.1000000"/>', "")
    report = _report(expected)
    assert report is not None
    assert "Extra: node 2." in report
    assert "Missing" not in report


def test_a_changed_coordinate_is_named_with_both_values() -> None:
    expected = _osm('<node id="1" lat="51.0000001" lon="7.0"/>')
    actual = _osm('<node id="1" lat="51.0" lon="7.0"/>')
    report = _report(expected, actual)
    assert report is not None
    assert (
        "Changed: node 1: attributes: lat expected '51.0000001', got '51.0000000'."
        in report
    )


def test_an_attribute_that_is_absent_on_one_side_is_named() -> None:
    report = _report(_osm('<foo id="1" a="x"/>'), _osm('<foo id="1"/>'))
    assert report is not None
    assert "a expected 'x', got <none>" in report


def test_a_changed_tag_is_named_with_both_lists() -> None:
    report = _report(ACTUAL.replace('v="2"', 'v="3"'))
    assert report is not None
    assert "Changed: node 1: tags: expected [('a', '1'), ('b', '3')]" in report
    assert "got [('a', '1'), ('b', '2')]" in report


def test_tag_order_is_significant() -> None:
    swapped = ACTUAL.replace(
        '<tag k="a" v="1"/>\n    <tag k="b" v="2"/>',
        '<tag k="b" v="2"/>\n    <tag k="a" v="1"/>',
    )
    report = _report(swapped)
    assert report is not None
    assert "Changed: node 1: tags" in report


def test_way_node_references_differ_in_value_and_count() -> None:
    way = _osm('<way id="1"><nd ref="1"/><nd ref="2"/></way>')
    report = _report(way, way.replace('"2"', '"3"'))
    assert report is not None
    assert "Changed: way 1: node_refs: expected [1, 2], got [1, 3]." in report
    shorter = _osm('<way id="1"><nd ref="1"/></way>')
    report = _report(way, shorter)
    assert report is not None
    assert "node_refs" in report


def test_relation_members_differ_in_role_and_count() -> None:
    relation = _osm(
        '<relation id="1"><member type="node" ref="1" role="x"/>'
        '<member type="node" ref="2" role="x"/></relation>'
    )
    report = _report(relation, relation.replace('"x"', '"y"'))
    assert report is not None
    assert "Changed: relation 1: members" in report
    shorter = _osm('<relation id="1"><member type="node" ref="1" role="x"/></relation>')
    assert _report(relation, shorter) is not None


def test_elements_in_another_order_are_reported_with_the_first_difference() -> None:
    report = _report(
        _osm(PLAIN_NODE_2 + PLAIN_NODE_1), _osm(PLAIN_NODE_1 + PLAIN_NODE_2)
    )
    assert report is not None
    assert "The order differs." in report
    assert "element 1 should be node 2, but is node 1" in report
    assert "Missing" not in report
    assert "Changed" not in report


def test_the_order_line_names_the_actual_element_from_the_actual_result() -> None:
    report = _report(
        _osm(PLAIN_NODE_2 + PLAIN_NODE_1),
        _osm(PLAIN_NODE_1 + PLAIN_NODE_1 + PLAIN_NODE_2),
    )
    assert report is not None
    assert "should be node 2, but is node 1 (occurrence 1)" in report


def test_order_is_compared_among_the_shared_elements() -> None:
    expected = _osm(PLAIN_NODE_2 + '<way id="9"/>' + PLAIN_NODE_1)
    actual = _osm(PLAIN_NODE_1 + PLAIN_NODE_2)
    report = _report(expected, actual)
    assert report is not None
    assert "element 1 should be node 2, but is node 1" in report
    assert "Missing: way 9." in report


def test_equal_order_gives_no_order_line() -> None:
    report = _report(_osm(PLAIN_NODE_1 + PLAIN_NODE_2), _osm(PLAIN_NODE_1))
    assert report is not None
    assert "order" not in report


def test_duplicates_are_matched_by_occurrence() -> None:
    first = '<count id="0"><tag k="n" v="1"/></count>'
    second = '<count id="0"><tag k="n" v="2"/></count>'
    assert _report(_osm(first + second), _osm(first + second)) is None
    report = _report(_osm(first + second), _osm(first))
    assert report is not None
    assert "Missing: count 0 (occurrence 2)." in report


def test_a_changed_duplicate_names_its_occurrence() -> None:
    first = '<count id="0"><tag k="n" v="1"/></count>'
    second = '<count id="0"><tag k="n" v="2"/></count>'
    third = '<count id="0"><tag k="n" v="3"/></count>'
    report = _report(_osm(first + second), _osm(first + third))
    assert report is not None
    assert "Changed: count 0 (occurrence 2): tags" in report
    assert "occurrence 1" not in report


def test_two_duplicates_in_swapped_order_are_a_change_not_an_order_error() -> None:
    first = '<count id="0"><tag k="n" v="1"/></count>'
    second = '<count id="0"><tag k="n" v="2"/></count>'
    report = _report(_osm(first + second), _osm(second + first))
    assert report is not None
    assert "Changed: count 0 (occurrence 1)" in report
    assert "Changed: count 0 (occurrence 2)" in report


def test_header_fields_are_listed() -> None:
    expected = ACTUAL.replace('version="0.6"', 'version="0.5"').replace(
        "Note.", "Other."
    )
    report = _report(expected)
    assert report is not None
    assert "Header fields that differ: 2." in report
    assert "Header field version: expected '0.5', got '0.6'." in report
    assert "Header field note: expected 'Other.', got 'Note.'." in report


def test_header_meta_difference() -> None:
    report = _report(ACTUAL.replace("2012-09-12", "2013-09-12"))
    assert report is not None
    assert "Header field meta" in report


def test_the_report_is_cut_at_the_line_limit_and_counts_the_rest() -> None:
    nodes = "".join(f'<node id="{number}" lat="1" lon="1"/>' for number in range(1, 8))
    report = _report(_osm(nodes), _osm(""), limit=3)
    assert report is not None
    lines = report.splitlines()
    assert lines[0].endswith("Elements missing: 7, extra: 0, changed: 0.")
    assert lines[1:4] == [f"Missing: node {number}." for number in (1, 2, 3)]
    assert lines[4] == "... and 4 more differences."
    assert len(lines) == 5


def test_a_report_within_the_limit_has_no_more_line() -> None:
    nodes = "".join(f'<node id="{number}" lat="1" lon="1"/>' for number in range(1, 4))
    report = _report(_osm(nodes), _osm(""), limit=3)
    assert report is not None
    assert "more differences" not in report


def test_the_default_limit_cuts_a_long_report() -> None:
    count = REPORT_LINE_LIMIT + 10
    nodes = "".join(f'<node id="{n}" lat="1" lon="1"/>' for n in range(count))
    report = describe_differences(
        parse_xml_result(_osm(nodes)), parse_xml_result(_osm(""))
    )
    assert report is not None
    assert len(report.splitlines()) == 1 + REPORT_LINE_LIMIT + 1
    assert report.endswith("... and 10 more differences.")


def test_a_long_value_is_cut() -> None:
    long_value = "v" * 500
    expected = _osm(
        f'<node id="1" lat="1" lon="1"><tag k="a" v="{long_value}"/></node>'
    )
    report = _report(expected, _osm(PLAIN_NODE_1))
    assert report is not None
    assert "v" * 500 not in report
    assert "more characters" in report


def test_equal_actions_have_no_report() -> None:
    assert _report(ALL_ACTIONS, ALL_ACTIONS) is None


def test_equal_empty_bodies_have_no_report() -> None:
    assert _report(_osm(""), _osm("")) is None


def test_the_report_counts_actions_only_if_there_are_some() -> None:
    report = _report(_osm(CREATE_NODE_3), _osm(""))
    assert report is not None
    assert report.splitlines()[0] == (
        "Header fields that differ: 0. Elements missing: 0, extra: 0, changed: 0. "
        "Actions missing: 1, extra: 0, changed: 0."
    )
    plain = _report(_osm(PLAIN_NODE_1), _osm(""))
    assert plain is not None
    assert "Actions" not in plain


def test_a_missing_action_is_listed_with_its_type() -> None:
    report = _report(ALL_ACTIONS, _osm(MODIFY_NODE_1 + CREATE_NODE_3))
    assert report is not None
    assert report.splitlines()[1:] == ["Missing action: delete node 2."]


def test_an_extra_action_is_listed_with_its_type() -> None:
    report = _report(_osm(MODIFY_NODE_1 + CREATE_NODE_3), ALL_ACTIONS)
    assert report is not None
    assert report.splitlines()[1:] == ["Extra action: delete node 2."]


def test_a_changed_action_type_is_reported() -> None:
    expected = _osm(f'<action type="create">{NODE_1_V1}</action>')
    actual = _osm(f'<action type="delete"><old>{NODE_1_V1}</old></action>')
    report = _report(expected, actual)
    assert report is not None
    assert report.splitlines()[1:] == [
        "Changed action: node 1: type: expected 'create', got 'delete'. "
        "old: expected no element, got node 1. "
        "new: expected node 1, got no element."
    ]


def test_a_changed_old_element_is_reported() -> None:
    changed = MODIFY_NODE_1.replace('version="1"', 'version="7"')
    report = _report(_osm(MODIFY_NODE_1), _osm(changed))
    assert report is not None
    assert report.splitlines()[1:] == [
        "Changed action: node 1: old: attributes: version expected '1', got '7'."
    ]


def test_a_changed_new_element_is_reported() -> None:
    changed = MODIFY_NODE_1.replace('<tag k="a" v="b"/>', '<tag k="a" v="c"/>')
    report = _report(_osm(MODIFY_NODE_1), _osm(changed))
    assert report is not None
    assert report.splitlines()[1:] == [
        "Changed action: node 1: new: tags: expected [('a', 'b')], got [('a', 'c')]."
    ]


def test_a_missing_deleted_element_is_reported() -> None:
    report = _report(_osm(DELETE_NODE_2_WITH_NEW), _osm(DELETE_NODE_2))
    assert report is not None
    assert report.splitlines()[1:] == [
        "Changed action: node 2: new: expected node 2, got no element."
    ]


def test_a_changed_deleted_element_is_reported() -> None:
    changed = DELETE_NODE_2_WITH_NEW.replace('version="2"', 'version="3"')
    report = _report(_osm(DELETE_NODE_2_WITH_NEW), _osm(changed))
    assert report is not None
    assert report.splitlines()[1:] == [
        "Changed action: node 2: new: attributes: version expected '2', got '3'."
    ]


def test_several_parts_of_one_action_are_reported_on_one_line() -> None:
    changed = (
        '<action type="delete">'
        '<old><node id="1" lat="51.0" lon="7.0" version="5"/></old>'
        '<new><node id="1" visible="false" version="6"/></new></action>'
    )
    report = _report(_osm(MODIFY_NODE_1), _osm(changed))
    assert report is not None
    assert report.splitlines()[1:] == [
        "Changed action: node 1: type: expected 'modify', got 'delete'. "
        "old: attributes: version expected '1', got '5'. "
        "new: attributes: lat expected '51.0000000', got <none>, "
        "lon expected '7.0000000', got <none>, "
        "version expected '2', got '6', visible expected <none>, got 'false'. "
        "tags: expected [('a', 'b')], got []."
    ]


def test_the_order_of_actions_is_reported() -> None:
    report = _report(
        _osm(MODIFY_NODE_1 + CREATE_NODE_3), _osm(CREATE_NODE_3 + MODIFY_NODE_1)
    )
    assert report is not None
    assert report.splitlines()[1:] == [
        "The order differs. Among the actions that both results hold, "
        "action 1 should be node 1, but is node 3."
    ]


def test_actions_on_the_same_element_are_matched_in_order() -> None:
    create = f'<action type="create">{NODE_1_V1}</action>'
    delete = f'<action type="delete"><old>{NODE_1_V1}</old></action>'
    assert _report(_osm(create + delete), _osm(create + delete)) is None
    report = _report(_osm(create + delete), _osm(create))
    assert report is not None
    assert report.splitlines()[1:] == ["Missing action: delete node 1 (occurrence 2)."]


def test_header_differences_are_reported_beside_actions() -> None:
    other = ALL_ACTIONS.replace('generator="g"', 'generator="h"')
    report = _report(ALL_ACTIONS, other)
    assert report is not None
    assert report.splitlines()[1:] == ["Header field generator: expected 'g', got 'h'."]


def test_the_report_of_actions_is_cut_at_the_line_limit() -> None:
    many = "".join(
        f'<action type="create"><node id="{i}" lat="1" lon="1"/></action>'
        for i in range(1, 31)
    )
    report = _report(_osm(many), _osm(""))
    assert report is not None
    lines = report.splitlines()
    assert len(lines) == 1 + REPORT_LINE_LIMIT + 1
    assert lines[0].endswith("Actions missing: 30, extra: 0, changed: 0.")
    assert lines[-1] == "... and 10 more differences."


def test_actions_and_elements_differ_in_one_report() -> None:
    report = _report(_osm(CREATE_NODE_3), _osm(NODE_3_V1))
    assert report is not None
    lines = report.splitlines()
    assert lines[0].endswith("Actions missing: 1, extra: 0, changed: 0.")
    assert "Extra: node 3." in lines
    assert "Missing action: create node 3." in lines
