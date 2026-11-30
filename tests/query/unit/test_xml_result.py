"""Unit tests for `lib.xml_result`. They do not run Overpass."""

import pytest

from lib.xml_result import (
    Action,
    Bounds,
    Member,
    Position,
    XmlResultError,
    normalize_coordinate,
    parse_xml_result,
)

OUTPUT = """<?xml version="1.0" encoding="UTF-8"?>
<osm version="0.6" generator="Overpass API 1.0 abcd1234">
<note>Some note.</note>
<meta osm_base="2012-09-12T06:55:00Z"/>

  <node id="1" lat="51.0000000" lon="7.0000000">
    <tag k="amenity" v="cafe"/>
  </node>
  <way id="5">
    <nd ref="1"/>
    <nd ref="2"/>
    <tag k="highway" v="path"/>
  </way>
  <relation id="7">
    <member type="way" ref="5" role="outer"/>
    <member type="node" ref="1"/>
  </relation>
  <count id="0">
    <tag k="total" v="3"/>
  </count>

</osm>
"""


HEADER_ONLY = '<osm version="0.6" generator="g"/>'

NODE_1_V1 = '<node id="1" lat="51.0" lon="7.0" version="1"/>'
NODE_1_V2 = '<node id="1" lat="51.0" lon="7.0" version="2"><tag k="a" v="b"/></node>'
NODE_1_DELETED = '<node id="1" visible="false" version="2"/>'


def _osm(body: str) -> str:
    return f'<osm version="0.6" generator="g">{body}</osm>'


def test_parses_header_fields() -> None:
    header = parse_xml_result(OUTPUT).header
    assert header.version == "0.6"
    assert header.generator == "Overpass API 1.0 abcd1234"
    assert header.note == "Some note."
    assert header.meta == {"osm_base": "2012-09-12T06:55:00Z"}


def test_parses_elements_in_order() -> None:
    elements = parse_xml_result(OUTPUT).elements
    assert [(e.type, e.id) for e in elements] == [
        ("node", 1),
        ("way", 5),
        ("relation", 7),
        ("count", 0),
    ]


def test_parses_node_way_relation_and_derived_content() -> None:
    node, way, relation, count = parse_xml_result(OUTPUT).elements
    assert node.attributes == {"lat": "51.0000000", "lon": "7.0000000"}
    assert node.tags == [("amenity", "cafe")]
    assert way.node_refs == [1, 2]
    assert relation.members == [Member("way", 5, "outer"), Member("node", 1, "")]
    assert count.tags == [("total", "3")]


def test_a_missing_note_and_meta_are_allowed() -> None:
    result = parse_xml_result(HEADER_ONLY)
    assert result.header.note is None
    assert result.header.meta == {}
    assert result.elements == []


def test_coordinates_are_normalized() -> None:
    node = parse_xml_result(_osm('<node id="1" lat="51" lon="-7.5"/>'))
    assert node.elements[0].attributes == {"lat": "51.0000000", "lon": "-7.5000000"}


def test_too_precise_coordinate_is_rejected() -> None:
    with pytest.raises(XmlResultError, match="more than 7 decimal places"):
        parse_xml_result(_osm('<node id="1" lat="51.00000001" lon="7"/>'))


def test_text_that_is_not_xml_is_rejected() -> None:
    with pytest.raises(XmlResultError, match="not well-formed XML"):
        parse_xml_result("node 1 is a cafe")


def test_other_root_element_is_rejected() -> None:
    with pytest.raises(XmlResultError, match="root element is <html>"):
        parse_xml_result("<html></html>")


def test_element_without_id_is_rejected() -> None:
    with pytest.raises(XmlResultError, match="no id attribute"):
        parse_xml_result(_osm("<node/>"))


def test_unsupported_child_is_rejected() -> None:
    with pytest.raises(XmlResultError, match="does not support"):
        parse_xml_result(_osm('<node id="1"><remark/></node>'))


@pytest.mark.parametrize(
    "body",
    [
        '<way id="1"><nd ref="1" extra="x"/></way>',
        '<relation id="1"><member type="node" ref="1" role="" extra="x"/></relation>',
        '<way id="1" version="3" access="x"/>',
        '<relation id="1" user="a" display_name="b"/>',
        '<node id="1" lat="1" lon="1"><tag k="a" v="b" x="c"/></node>',
    ],
)
def test_attribute_the_model_does_not_carry_is_rejected(body: str) -> None:
    with pytest.raises(XmlResultError, match="has the attribute .*does not support"):
        parse_xml_result(_osm(body))


def test_unsupported_attribute_error_names_element_and_attribute() -> None:
    with pytest.raises(XmlResultError) as info:
        parse_xml_result(_osm('<way id="1"><nd ref="1" extra="5"/></way>'))
    assert "<nd>" in str(info.value)
    assert "extra" in str(info.value)


@pytest.mark.parametrize("missing", ["version", "generator"])
def test_missing_osm_attribute_is_rejected(missing: str) -> None:
    attributes = {"version": "0.6", "generator": "g"}
    del attributes[missing]
    text = "<osm " + " ".join(f'{k}="{v}"' for k, v in attributes.items()) + "/>"
    with pytest.raises(XmlResultError, match=f"no {missing} attribute"):
        parse_xml_result(text)


def test_remark_is_unsupported() -> None:
    with pytest.raises(XmlResultError, match=r"<remark>.*not supported"):
        parse_xml_result(_osm("<remark>runtime error</remark>"))


@pytest.mark.parametrize("body", ["<note>a</note><note>b</note>", "<meta/><meta/>"])
def test_repeated_note_or_meta_is_rejected(body: str) -> None:
    with pytest.raises(XmlResultError, match="more than once"):
        parse_xml_result(_osm(body))


def test_note_text_is_kept_exactly() -> None:
    result = parse_xml_result(_osm("<note> padded </note>"))
    assert result.header.note == " padded "


@pytest.mark.parametrize(
    ("text", "normalized"),
    [
        ("51", "51.0000000"),
        ("-0.0", "0.0000000"),
        ("-0.5", "-0.5000000"),
        ("+7.25", "7.2500000"),
        ("0.0000001", "0.0000001"),
    ],
)
def test_normalize_coordinate(text: str, normalized: str) -> None:
    assert normalize_coordinate(text) == normalized


@pytest.mark.parametrize("text", ["NaN", "Infinity", "-inf"])
def test_non_finite_coordinate_is_rejected(text: str) -> None:
    with pytest.raises(XmlResultError, match="not a finite number"):
        normalize_coordinate(text)


@pytest.mark.parametrize("text", ["1e3", "5E-1", "1_0"])
def test_exponent_form_is_rejected(text: str) -> None:
    with pytest.raises(XmlResultError, match="coordinate is not"):
        normalize_coordinate(text)


@pytest.mark.parametrize(
    ("body", "message"),
    [
        ('<note lang="en">a</note>', "has the attribute lang"),
        ("<note><b/></note>", "contains <b>"),
        ("<note>a</note>stray", "after <note>"),
        ("<meta><b/></meta>", "contains <b>"),
        ("<meta>text</meta>", "contains text"),
        ('<meta osm_base="x"/>stray', "after <meta>"),
    ],
)
def test_note_and_meta_content_the_model_does_not_carry_is_rejected(
    body: str, message: str
) -> None:
    with pytest.raises(XmlResultError, match=message):
        parse_xml_result(_osm(body))


@pytest.mark.parametrize("tag", ["node", "way", "relation"])
def test_meta_attributes_are_kept_on_elements(tag: str) -> None:
    body = (
        f'<{tag} id="1" version="2" timestamp="2013-07-02T09:00:00Z" '
        f'changeset="5" uid="43" user="bar"/>'
    )
    element = parse_xml_result(_osm(body)).elements[0]
    assert element.attributes == {
        "version": "2",
        "timestamp": "2013-07-02T09:00:00Z",
        "changeset": "5",
        "uid": "43",
        "user": "bar",
    }


def test_meta_attributes_are_not_allowed_on_other_elements() -> None:
    with pytest.raises(XmlResultError, match="has the attribute uid"):
        parse_xml_result(_osm('<way id="1"><nd ref="1" uid="3"/></way>'))


def _actions(body: str) -> list[Action]:
    return parse_xml_result(_osm(body)).actions


def test_a_create_action_holds_the_new_element() -> None:
    [action] = _actions(f'<action type="create">{NODE_1_V1}</action>')
    assert action.type == "create"
    assert action.old is None
    assert action.new is not None
    assert action.new.id == 1
    assert action.new.attributes["lat"] == "51.0000000"


def test_a_modify_action_holds_the_old_and_new_elements() -> None:
    [action] = _actions(
        f'<action type="modify"><old>{NODE_1_V1}</old><new>{NODE_1_V2}</new></action>'
    )
    assert action.type == "modify"
    assert action.old is not None
    assert action.new is not None
    assert action.old.attributes["version"] == "1"
    assert action.new.attributes["version"] == "2"
    assert action.new.tags == [("a", "b")]


def test_a_delete_action_of_a_diff_holds_only_the_old_element() -> None:
    [action] = _actions(f'<action type="delete"><old>{NODE_1_V1}</old></action>')
    assert action.type == "delete"
    assert action.old is not None
    assert action.new is None


def test_a_delete_action_of_an_adiff_holds_a_deleted_element() -> None:
    [action] = _actions(
        f'<action type="delete"><old>{NODE_1_V1}</old>'
        f"<new>{NODE_1_DELETED}</new></action>"
    )
    assert action.new is not None
    assert action.new.attributes == {"visible": "false", "version": "2"}


def test_deleted_ways_and_relations_are_read() -> None:
    actions = _actions(
        '<action type="delete"><old><way id="2"><nd ref="1"/></way></old>'
        '<new><way id="2" visible="false"/></new></action>'
        '<action type="delete"><old><relation id="3"/></old>'
        '<new><relation id="3" visible="false"/></new></action>'
    )
    assert [(a.subject.type, a.subject.id) for a in actions] == [
        ("way", 2),
        ("relation", 3),
    ]


def test_actions_keep_their_order() -> None:
    result = parse_xml_result(
        _osm(
            '<action type="create"><node id="3"/></action>'
            '<action type="create"><node id="1"/></action>'
        )
    )
    assert [action.subject.id for action in result.actions] == [3, 1]
    assert result.elements == []


def test_an_empty_body_has_no_actions() -> None:
    result = parse_xml_result(_osm(""))
    assert result.actions == []
    assert result.elements == []


def test_whitespace_between_action_parts_does_not_matter() -> None:
    [action] = _actions(
        f'<action type="modify">\n<old>\n  {NODE_1_V1}\n</old>\n'
        f"<new>\n  {NODE_1_V2}\n</new>\n</action>\n"
    )
    assert action.old is not None
    assert action.new is not None


@pytest.mark.parametrize(
    ("body", "message"),
    [
        (f"<action>{NODE_1_V1}</action>", "no type attribute"),
        (f'<action type="remove">{NODE_1_V1}</action>', "must be create, modify"),
        ('<action type="create"/>', "exactly one element"),
        (f'<action type="create"><new>{NODE_1_V1}</new></action>', "exactly one"),
        (f'<action type="create">{NODE_1_V1}{NODE_1_V1}</action>', "exactly one"),
        (
            f'<action type="modify"><old>{NODE_1_V1}</old></action>',
            "must hold <old> and",
        ),
        (
            f'<action type="modify"><new>{NODE_1_V1}</new>'
            f"<old>{NODE_1_V1}</old></action>",
            "must hold <old> and <new>",
        ),
        (f'<action type="modify">{NODE_1_V1}</action>', "but it holds <node>"),
        ('<action type="delete"/>', "but it holds nothing"),
        (
            f'<action type="delete"><new>{NODE_1_DELETED}</new></action>',
            "must hold <old>",
        ),
        (f'<action type="modify"><old/><new>{NODE_1_V1}</new></action>', "exactly one"),
        (
            f'<action type="modify"><old>{NODE_1_V1}{NODE_1_V1}</old>'
            f"<new>{NODE_1_V1}</new></action>",
            "exactly one",
        ),
        (
            f'<action type="modify"><old>{NODE_1_V1}</old>'
            '<new><node id="2" lat="1" lon="1"/></new></action>',
            "but the <new> element is node 2",
        ),
        (
            f'<action type="modify"><old>{NODE_1_V1}</old>'
            '<new><way id="1"/></new></action>',
            "but the <new> element is way 1",
        ),
        (f'<action type="create" extra="x">{NODE_1_V1}</action>', "attribute extra"),
        (
            f'<action type="modify"><old x="1">{NODE_1_V1}</old><new/></action>',
            "attribute x",
        ),
        (f'<action type="create">text{NODE_1_V1}</action>', "contains text"),
    ],
)
def test_a_malformed_action_is_rejected(body: str, message: str) -> None:
    with pytest.raises(XmlResultError, match=message):
        parse_xml_result(_osm(body))


def test_a_mixed_body_is_rejected() -> None:
    with pytest.raises(XmlResultError, match="both <action> elements and other"):
        parse_xml_result(_osm(f'<action type="create">{NODE_1_V1}</action>{NODE_1_V1}'))


@pytest.mark.parametrize(
    "body",
    [
        '<node id="1" lat="1" lon="1" visible="false"/>',
        '<node id="1" visible="true"/>',
        '<action type="create"><node id="1" visible="false"/></action>',
        '<action type="delete"><old><node id="1" visible="false"/></old></action>',
        f'<action type="modify"><old>{NODE_1_V1}</old>'
        '<new><node id="1" visible="false"/></new></action>',
    ],
)
def test_visible_is_rejected_outside_a_deleted_element(body: str) -> None:
    with pytest.raises(XmlResultError, match="attribute visible"):
        parse_xml_result(_osm(body))


@pytest.mark.parametrize(
    ("deleted", "message"),
    [
        ('<node id="1"/>', 'must have visible="false"'),
        ('<node id="1" visible="true"/>', 'must have visible="false"'),
        ('<node id="1" visible="false" lat="1.0"/>', "no coordinates"),
        ('<node id="1" visible="false" lon="1.0"/>', "no coordinates"),
        ('<node id="1" visible="false"><tag k="a" v="b"/></node>', "no coordinates"),
    ],
)
def test_a_deleted_element_must_be_a_bare_deleted_element(
    deleted: str, message: str
) -> None:
    body = f'<action type="delete"><old>{NODE_1_V1}</old><new>{deleted}</new></action>'
    with pytest.raises(XmlResultError, match=message):
        parse_xml_result(_osm(body))


def test_a_deleted_way_must_have_no_node_references() -> None:
    body = (
        '<action type="delete"><old><way id="1"/></old>'
        '<new><way id="1" visible="false"><nd ref="1"/></way></new></action>'
    )
    with pytest.raises(XmlResultError, match="no coordinates"):
        parse_xml_result(_osm(body))


BOUNDS = '<bounds minlat="51.0" minlon="7.0" maxlat="51.2" maxlon="7.2"/>'
UNIT_BOUNDS = '<bounds minlat="1" minlon="1" maxlat="1" maxlon="1"/>'
WAY_WITH_GEOMETRY = (
    '<way id="5">'
    f"{BOUNDS}"
    '<nd ref="1" lat="51.0" lon="7.0"/>'
    '<nd ref="2"/>'
    '<nd ref="3" lat="51.2" lon="7.2"/>'
    '<tag k="a" v="b"/>'
    "</way>"
)
RELATION_WITH_GEOMETRY = (
    '<relation id="7">'
    '<center lat="51.1" lon="7.1"/>'
    '<member type="node" ref="4" role="stop" lat="51.2" lon="7.0"/>'
    '<member type="node" ref="9" role="far"/>'
    '<member type="way" ref="5" role="route">'
    '<nd lat="51.0" lon="7.0"/><nd/><nd lat="51.2" lon="7.2"/>'
    "</member>"
    '<member type="relation" ref="8" role="sub"/>'
    "</relation>"
)


def test_parses_the_bounds_of_the_result() -> None:
    result = parse_xml_result(_osm(BOUNDS + '<node id="1" lat="1" lon="2"/>'))
    assert result.bounds == Bounds("51.0000000", "7.0000000", "51.2000000", "7.2000000")
    assert [element.id for element in result.elements] == [1]


def test_a_result_without_bounds_has_none() -> None:
    assert parse_xml_result(_osm("")).bounds is None


def test_the_bounds_of_the_result_can_follow_the_header_fields() -> None:
    result = parse_xml_result(
        _osm('<note>n</note><meta osm_base="2013-07-01T09:00:00Z"/>' + BOUNDS)
    )
    assert result.bounds is not None


def test_the_bounds_of_the_result_can_not_follow_an_element() -> None:
    with pytest.raises(XmlResultError, match="comes after an element"):
        parse_xml_result(_osm('<node id="1" lat="1" lon="2"/>' + BOUNDS))


def test_the_bounds_of_the_result_can_not_follow_an_action() -> None:
    action = '<action type="create"><node id="1" lat="1" lon="2"/></action>'
    with pytest.raises(XmlResultError, match="comes after an element"):
        parse_xml_result(_osm(action + BOUNDS))


def test_the_bounds_of_the_result_can_not_appear_twice() -> None:
    with pytest.raises(XmlResultError, match="more than once"):
        parse_xml_result(_osm(BOUNDS + BOUNDS))


@pytest.mark.parametrize(
    "bounds",
    [
        '<bounds minlat="1" minlon="2" maxlat="3"/>',
        '<bounds minlat="1" minlon="2" maxlat="3" maxlon="4" extra="5"/>',
        '<bounds minlat="1" minlon="2" maxlat="3" maxlon="4"><x/></bounds>',
        '<bounds minlat="1" minlon="2" maxlat="3" maxlon="4">text</bounds>',
    ],
)
def test_malformed_bounds_are_rejected(bounds: str) -> None:
    with pytest.raises(XmlResultError):
        parse_xml_result(_osm(bounds))


def test_parses_the_bounds_of_a_way() -> None:
    way = parse_xml_result(_osm(WAY_WITH_GEOMETRY)).elements[0]
    assert way.bounds == Bounds("51.0000000", "7.0000000", "51.2000000", "7.2000000")
    assert way.center is None
    assert way.tags == [("a", "b")]


def test_parses_the_center_of_a_way_and_of_a_relation() -> None:
    way = '<way id="5"><center lat="51.1" lon="7.1"/><nd ref="1"/></way>'
    elements = parse_xml_result(_osm(way + RELATION_WITH_GEOMETRY)).elements
    assert [element.center for element in elements] == [
        Position("51.1000000", "7.1000000"),
        Position("51.1000000", "7.1000000"),
    ]
    assert all(element.bounds is None for element in elements)


def test_parses_the_positions_of_way_nodes() -> None:
    way = parse_xml_result(_osm(WAY_WITH_GEOMETRY)).elements[0]
    assert way.node_refs == [1, 2, 3]
    assert way.node_positions == [
        Position("51.0000000", "7.0000000"),
        None,
        Position("51.2000000", "7.2000000"),
    ]


def test_a_way_without_geometry_has_no_positions() -> None:
    way = parse_xml_result(_osm('<way id="5"><nd ref="1"/><nd ref="2"/></way>'))
    assert way.elements[0].node_positions == [None, None]
    assert way.elements[0].bounds is None


def test_parses_the_geometry_of_relation_members() -> None:
    relation = parse_xml_result(_osm(RELATION_WITH_GEOMETRY)).elements[0]
    node, far, way, sub = relation.members
    assert node.position == Position("51.2000000", "7.0000000")
    assert far.position is None
    assert way.position is None
    assert way.geometry == (
        Position("51.0000000", "7.0000000"),
        None,
        Position("51.2000000", "7.2000000"),
    )
    assert sub.position is None
    assert sub.geometry == ()
    assert [m.role for m in relation.members] == ["stop", "far", "route", "sub"]


def test_a_member_is_named_without_its_geometry() -> None:
    member = parse_xml_result(_osm(RELATION_WITH_GEOMETRY)).elements[0].members[0]
    assert repr(member) == "Member(type='node', ref=4, role='stop')"


def test_coordinates_of_geometry_are_normalized() -> None:
    way = '<way id="5"><bounds minlat="1" minlon="2" maxlat="3.5" maxlon="-0.0"/>'
    result = parse_xml_result(_osm(way + '<nd ref="1" lat="5" lon="6.10"/></way>'))
    element = result.elements[0]
    assert element.bounds == Bounds("1.0000000", "2.0000000", "3.5000000", "0.0000000")
    assert element.node_positions == [Position("5.0000000", "6.1000000")]


@pytest.mark.parametrize(
    "body",
    [
        '<bounds minlat="{}" minlon="1" maxlat="2" maxlon="3"/>',
        '<way id="1"><bounds minlat="{}" minlon="1" maxlat="2" maxlon="3"/></way>',
        '<way id="1"><center lat="{}" lon="1"/></way>',
        '<way id="1"><nd ref="1" lat="{}" lon="1"/></way>',
        '<relation id="1"><member type="node" ref="1" lat="1" lon="{}"/></relation>',
        '<relation id="1"><member type="way" ref="1"><nd lat="{}" lon="1"/></member>'
        "</relation>",
    ],
)
def test_the_precision_limit_applies_to_every_kind_of_geometry(body: str) -> None:
    with pytest.raises(XmlResultError, match="more than 7 decimal places"):
        parse_xml_result(_osm(body.format("51.00000001")))


def test_the_last_decimal_place_is_kept_in_geometry() -> None:
    way = '<way id="1"><center lat="51.0000001" lon="7.0000000"/></way>'
    center = parse_xml_result(_osm(way)).elements[0].center
    assert center == Position("51.0000001", "7.0000000")


@pytest.mark.parametrize(
    "body",
    [
        f'<node id="1" lat="1" lon="1">{UNIT_BOUNDS}</node>',
        '<node id="1" lat="1" lon="1"><center lat="1" lon="1"/></node>',
        '<count id="1"><center lat="1" lon="1"/></count>',
        '<way id="1"><nd ref="1"/><center lat="1" lon="1"/></way>',
        f'<way id="1"><tag k="a" v="b"/>{UNIT_BOUNDS}</way>',
        '<relation id="1"><member type="node" ref="1"/><center lat="1" lon="1"/>'
        "</relation>",
        f'<way id="1">{UNIT_BOUNDS}<center lat="1" lon="1"/></way>',
        '<way id="1"><center lat="1" lon="1"/><center lat="1" lon="1"/></way>',
        '<way id="1"><center lat="1"/></way>',
        '<way id="1"><center lat="1" lon="1"><x/></center></way>',
        '<way id="1"><nd ref="1" lat="1"/></way>',
        '<way id="1"><nd ref="1" lon="1"/></way>',
        '<way id="1"><nd lat="1" lon="1"/></way>',
        '<way id="1"><nd ref="1"><nd/></nd></way>',
        '<relation id="1"><bounds minlat="1" minlon="1" maxlat="1"/></relation>',
    ],
)
def test_geometry_in_a_place_where_it_is_not_written_is_rejected(body: str) -> None:
    with pytest.raises(XmlResultError):
        parse_xml_result(_osm(body))


@pytest.mark.parametrize(
    "member",
    [
        '<member type="way" ref="1" lat="1" lon="1"/>',
        '<member type="relation" ref="1" lat="1" lon="1"/>',
        '<member type="node" ref="1" lat="1"/>',
        '<member type="node" ref="1"><nd/></member>',
        '<member type="relation" ref="1"><nd/></member>',
        '<member type="way" ref="1"><nd ref="1"/></member>',
        '<member type="way" ref="1"><nd lat="1"/></member>',
        '<member type="way" ref="1"><nd><nd/></nd></member>',
        '<member type="way" ref="1"><tag k="a" v="b"/></member>',
        '<member type="way" ref="1">text</member>',
    ],
)
def test_geometry_on_a_member_of_the_wrong_kind_is_rejected(member: str) -> None:
    with pytest.raises(XmlResultError):
        parse_xml_result(_osm(f'<relation id="1">{member}</relation>'))


def test_a_deleted_element_has_no_geometry() -> None:
    deleted = (
        '<action type="delete"><old><way id="1"><nd ref="1"/></way></old>'
        '<new><way id="1" visible="false"><center lat="1" lon="1"/></way></new>'
        "</action>"
    )
    with pytest.raises(XmlResultError, match="deleted element"):
        parse_xml_result(_osm(deleted))


def test_geometry_inside_actions_is_parsed() -> None:
    action = (
        f'<action type="modify"><old>{WAY_WITH_GEOMETRY}</old>'
        f"<new>{WAY_WITH_GEOMETRY}</new></action>"
    )
    old = parse_xml_result(_osm(action)).actions[0].old
    assert old is not None
    assert old.bounds is not None
    assert old.node_positions[1] is None
