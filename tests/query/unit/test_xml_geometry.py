"""Unit tests for the geometry that `lib.xml_result` parses. No Overpass runs."""

import pytest

from lib.xml_checks import XmlResultError
from lib.xml_geometry import Bounds, Position
from lib.xml_result import parse_xml_result


def _osm(body: str) -> str:
    return f'<osm version="0.6" generator="g">{body}</osm>'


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
    assert way.node_positions == (
        Position("51.0000000", "7.0000000"),
        None,
        Position("51.2000000", "7.2000000"),
    )


def test_a_way_without_geometry_has_no_positions() -> None:
    way = parse_xml_result(_osm('<way id="5"><nd ref="1"/><nd ref="2"/></way>'))
    assert way.elements[0].node_positions == (None, None)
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


def test_coordinates_of_geometry_are_normalized() -> None:
    way = '<way id="5"><bounds minlat="1" minlon="2" maxlat="3.5" maxlon="-0.0"/>'
    result = parse_xml_result(_osm(way + '<nd ref="1" lat="5" lon="6.10"/></way>'))
    element = result.elements[0]
    assert element.bounds == Bounds("1.0000000", "2.0000000", "3.5000000", "0.0000000")
    assert element.node_positions == (Position("5.0000000", "6.1000000"),)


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


def test_a_member_error_names_the_relation_and_the_member() -> None:
    relation = (
        '<relation id="7"><member type="node" ref="1"/>'
        '<member type="way" ref="5"><nd ref="1"/></member></relation>'
    )
    with pytest.raises(XmlResultError) as info:
        parse_xml_result(_osm(relation))
    message = str(info.value)
    assert 'In member 2 of <relation id="7">' in message
    assert "only lat and lon on an <nd> inside a way member" in message


def test_a_geometry_summary_error_names_the_element() -> None:
    way = f'<way id="9"><nd ref="1"/>{UNIT_BOUNDS}</way>'
    with pytest.raises(XmlResultError, match=r'<bounds> in <way id="9">.*before them'):
        parse_xml_result(_osm(way))
