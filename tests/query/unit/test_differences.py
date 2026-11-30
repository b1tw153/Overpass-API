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


def _way(*children: str) -> str:
    return _osm(f'<way id="1">{"".join(children)}</way>')


def _bounds(max_lat: str = "51.2") -> str:
    return f'<bounds minlat="51.0" minlon="7.0" maxlat="{max_lat}" maxlon="7.2"/>'


def _nd(ref: int, position: str = "") -> str:
    return f'<nd ref="{ref}"{position}/>'


def _at(lat: str, lon: str) -> str:
    return f' lat="{lat}" lon="{lon}"'


def _relation(*members: str) -> str:
    return _osm(f'<relation id="1">{"".join(members)}</relation>')


def _way_member(*nds: str) -> str:
    return f'<member type="way" ref="5" role="r">{"".join(nds)}</member>'


def test_equal_geometry_has_no_report() -> None:
    way = _way(_bounds(), _nd(1, _at("51.0", "7.0")), _nd(2))
    assert _report(way, way.replace("51.0", "51.0000000")) is None


def test_a_changed_bounds_of_a_way_is_named() -> None:
    report = _report(_way(_bounds()), _way(_bounds("51.3")))
    assert report is not None
    assert report.splitlines()[1:] == [
        "Changed: way 1: bounds: expected minlat=51.0000000 minlon=7.0000000 "
        "maxlat=51.2000000 maxlon=7.2000000, got minlat=51.0000000 "
        "minlon=7.0000000 maxlat=51.3000000 maxlon=7.2000000."
    ]


def test_bounds_that_are_absent_on_one_side_are_named() -> None:
    report = _report(_way(_bounds()), _way())
    assert report is not None
    assert "got none." in report
    report = _report(_way(), _way(_bounds()))
    assert report is not None
    assert "bounds: expected none, got minlat" in report


def test_a_changed_center_is_named_with_both_positions() -> None:
    expected = _way('<center lat="51.1" lon="7.1"/>')
    actual = _way('<center lat="51.1" lon="7.1000001"/>')
    report = _report(expected, actual)
    assert report is not None
    assert report.splitlines()[1:] == [
        "Changed: way 1: center: expected lat=51.1000000 lon=7.1000000, "
        "got lat=51.1000000 lon=7.1000001."
    ]


def test_a_center_where_a_bounds_is_expected_is_two_differences() -> None:
    report = _report(_way(_bounds()), _way('<center lat="51.1" lon="7.1"/>'))
    assert report is not None
    assert "bounds: expected minlat" in report
    assert "got none." in report
    assert "center: expected none, got lat=51.1000000 lon=7.1000000." in report


def test_a_changed_position_on_an_nd_is_named_by_its_number() -> None:
    expected = _way(_nd(1, _at("51", "7")), _nd(2, _at("51", "7.2")), _nd(3))
    actual = _way(_nd(1, _at("51", "7")), _nd(2, _at("51", "7.3")), _nd(3))
    report = _report(expected, actual)
    assert report is not None
    assert report.splitlines()[1:] == [
        "Changed: way 1: position of nd 2: expected lat=51.0000000 lon=7.2000000, "
        "got lat=51.0000000 lon=7.3000000."
    ]


def test_a_missing_position_on_an_nd_is_named() -> None:
    report = _report(_way(_nd(1, _at("51", "7"))), _way(_nd(1)))
    assert report is not None
    assert (
        "position of nd 1: expected lat=51.0000000 lon=7.0000000, got none." in report
    )


def test_at_most_three_positions_of_an_element_are_named() -> None:
    expected = _way(*(_nd(n, _at("51", "7")) for n in range(1, 6)))
    actual = _way(*(_nd(n, _at("52", "7")) for n in range(1, 6)))
    report = _report(expected, actual)
    assert report is not None
    assert "position of nd 3:" in report
    assert "position of nd 4:" not in report
    assert "2 more positions differ." in report


def test_positions_are_not_compared_for_different_references() -> None:
    report = _report(
        _way(_nd(1, _at("51", "7")), _nd(2, _at("51", "7"))),
        _way(_nd(1, _at("51", "7")), _nd(3, _at("52", "8"))),
    )
    assert report is not None
    assert "node_refs" in report
    assert "position of nd" not in report


def test_a_changed_position_of_a_node_member_is_named() -> None:
    expected = _relation('<member type="node" ref="4" role="s" lat="51" lon="7"/>')
    actual = _relation('<member type="node" ref="4" role="s" lat="51" lon="7.5"/>')
    report = _report(expected, actual)
    assert report is not None
    assert report.splitlines()[1:] == [
        "Changed: relation 1: position of member 1: "
        "expected lat=51.0000000 lon=7.0000000, got lat=51.0000000 lon=7.5000000."
    ]


def test_a_changed_nd_of_a_way_member_is_named_with_both_numbers() -> None:
    expected = _relation(
        '<member type="node" ref="4" role="s"/>',
        _way_member('<nd lat="51" lon="7"/>', "<nd/>"),
    )
    actual = _relation(
        '<member type="node" ref="4" role="s"/>',
        _way_member('<nd lat="51" lon="7"/>', '<nd lat="52" lon="8"/>'),
    )
    report = _report(expected, actual)
    assert report is not None
    assert report.splitlines()[1:] == [
        "Changed: relation 1: position of nd 2 of member 2: expected none, "
        "got lat=52.0000000 lon=8.0000000."
    ]


def test_a_different_number_of_nd_positions_of_a_member_is_named() -> None:
    expected = _relation(_way_member('<nd lat="51" lon="7"/>', "<nd/>"))
    actual = _relation(_way_member('<nd lat="51" lon="7"/>'))
    report = _report(expected, actual)
    assert report is not None
    assert "number of nd positions of member 1: expected 2, got 1." in report


def test_member_geometry_is_not_compared_for_different_members() -> None:
    expected = _relation('<member type="node" ref="4" role="s" lat="51" lon="7"/>')
    actual = _relation('<member type="node" ref="5" role="s" lat="52" lon="8"/>')
    report = _report(expected, actual)
    assert report is not None
    assert "members:" in report
    assert "position of member" not in report


def test_a_member_is_named_without_its_geometry_in_the_member_list() -> None:
    expected = _relation('<member type="node" ref="4" role="a" lat="51" lon="7"/>')
    actual = _relation('<member type="node" ref="4" role="b" lat="51" lon="7"/>')
    report = _report(expected, actual)
    assert report is not None
    assert "expected [Member(type='node', ref=4, role='a')]" in report
    assert "lat=" not in report


def test_geometry_of_the_old_and_new_element_of_an_action_is_reported() -> None:
    def modify(center: str) -> str:
        return _osm(
            '<action type="modify">'
            f'<old><way id="1">{center}<nd ref="1"/></way></old>'
            f'<new><way id="1">{center}<nd ref="1"/></way></new>'
            "</action>"
        )

    expected = modify('<center lat="51" lon="7"/>')
    actual = expected.replace('lon="7"', 'lon="8"', 2)
    report = _report(expected, actual)
    assert report is not None
    assert "Changed action: way 1: old: center: expected lat=51.0000000" in report


def test_bounds_of_the_result_are_compared() -> None:
    bounds = '<bounds minlat="50.9" minlon="6.9" maxlat="51.1" maxlon="7.1"/>'
    assert _report(_osm(bounds), _osm(bounds)) is None
    report = _report(_osm(bounds), _osm(bounds.replace("51.1", "51.2")))
    assert report is not None
    assert report.splitlines() == [
        "Header fields that differ: 0. Elements missing: 0, extra: 0, changed: 0. "
        "Result bounds differ: yes.",
        "Result bounds: expected minlat=50.9000000 minlon=6.9000000 "
        "maxlat=51.1000000 maxlon=7.1000000, got minlat=50.9000000 "
        "minlon=6.9000000 maxlat=51.2000000 maxlon=7.1000000.",
    ]


def test_missing_and_extra_bounds_of_the_result_are_reported() -> None:
    bounds = '<bounds minlat="1" minlon="2" maxlat="3" maxlon="4"/>'
    missing = _report(_osm(bounds), _osm(""))
    assert missing is not None
    assert "Result bounds: expected minlat=1.0000000" in missing
    assert "got none." in missing
    extra = _report(_osm(""), _osm(bounds))
    assert extra is not None
    assert "Result bounds: expected none, got minlat=1.0000000" in extra


def test_the_report_counts_the_bounds_only_if_there_are_some() -> None:
    plain = _report(_osm(PLAIN_NODE_1), _osm(""))
    assert plain is not None
    assert "Result bounds" not in plain
    bounds = '<bounds minlat="1" minlon="2" maxlat="3" maxlon="4"/>'
    report = _report(_osm(bounds + PLAIN_NODE_1), _osm(bounds))
    assert report is not None
    assert report.splitlines()[0].endswith("Result bounds differ: no.")


def test_the_bounds_line_follows_the_header_lines_and_counts_in_the_limit() -> None:
    bounds = '<bounds minlat="1" minlon="2" maxlat="3" maxlon="4"/>'
    other = _osm("").replace('generator="g"', 'generator="h"')
    report = _report(_osm(bounds), other)
    assert report is not None
    lines = report.splitlines()
    assert lines[1].startswith("Header field generator")
    assert lines[2].startswith("Result bounds")
    limited = describe_differences(
        parse_xml_result(_osm(bounds)), parse_xml_result(other), 1
    )
    assert limited is not None
    assert limited.splitlines()[-1] == "... and 1 more differences."
