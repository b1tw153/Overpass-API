Feature: Recurse filters
  A recurse filter in a query keeps the elements of the query's type that the
  elements of the input set refer to, or that refer to them. The query then
  applies its other filters to them. The filter `wr(bn)` keeps both the ways
  and the relations that contain a node of the input set.

  @id:Q0691 @old:regressions-wr_bn_tag_filter @issue:810
  Scenario: wr(bn) with a tag filter keeps the parent ways and relations that have the tag
    Given a meta database with
      """
      <?xml version='1.0' encoding='UTF-8'?>
      <osm version="0.6">
        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a"/>
        <node id="2" lat="51.0" lon="7.1" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a"/>
        <node id="3" lat="51.1" lon="7.1" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a"/>
        <node id="4" lat="51.1" lon="7.2" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a"/>
        <way id="1" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a">
          <nd ref="1"/>
          <nd ref="2"/>
          <tag k="highway" v="residential"/>
        </way>
        <way id="2" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a">
          <nd ref="2"/>
          <nd ref="3"/>
          <tag k="building" v="yes"/>
        </way>
        <way id="3" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a">
          <nd ref="3"/>
          <nd ref="4"/>
          <tag k="highway" v="residential"/>
        </way>
        <relation id="1" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a">
          <member type="node" ref="1" role=""/>
          <tag k="type" v="route"/>
        </relation>
        <relation id="2" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a">
          <member type="node" ref="4" role=""/>
          <tag k="type" v="route"/>
        </relation>
      </osm>
      """
    When I run the query with osm3s_query
      """
      node(id:1,2);
      wr(bn)[highway];
      out ids;
      node(id:1,2);
      wr(bn)[type=route];
      out ids;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="mock-up-init"/>

        <way id="1"/>
        <relation id="1"/>

      </osm>
      """

  @id:Q0692 @old:regressions-wr_bn_tag_filter_date @issue:810
  Scenario: wr(bn) with a tag filter at a past date keeps only the parent relations that have the tag
    Given an attic database with
      """
      <?xml version='1.0' encoding='UTF-8'?>
      <osm version="0.6">
        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a"/>
        <node id="2" lat="51.1" lon="7.1" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a"/>
        <way id="1" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a">
          <nd ref="1"/>
          <nd ref="2"/>
        </way>
        <relation id="1" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a">
          <member type="node" ref="1" role=""/>
          <tag k="type" v="route"/>
        </relation>
        <relation id="2" version="1" timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1" user="a">
          <member type="node" ref="2" role=""/>
          <tag k="type" v="route"/>
        </relation>
        <relation id="2" version="2" timestamp="2021-01-01T00:00:00Z" changeset="2" uid="1" user="a">
          <member type="node" ref="2" role=""/>
          <tag k="type" v="route"/>
          <tag k="name" v="B"/>
        </relation>
      </osm>
      """
    When I run the query with osm3s_query
      """
      [date:"2020-06-01T00:00:00Z"];
      node(1);
      wr(bn)[type=route];
      out ids;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="mock-up-init"/>

        <relation id="1"/>

      </osm>
      """
