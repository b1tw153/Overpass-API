"""Unit tests for `lib.xml_result`. They do not run Overpass."""

import pytest

from lib.xml_result import (
    Member,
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
        parse_xml_result(_osm('<node id="1"><center/></node>'))


@pytest.mark.parametrize(
    "body",
    [
        '<way id="1"><nd ref="1" lat="5" lon="6"/></way>',
        '<relation id="1"><member type="node" ref="1" role="" extra="x"/></relation>',
        '<node id="1" lat="1" lon="1" visible="false"/>',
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
        parse_xml_result(_osm('<way id="1"><nd ref="1" lat="5"/></way>'))
    assert "<nd>" in str(info.value)
    assert "lat" in str(info.value)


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
