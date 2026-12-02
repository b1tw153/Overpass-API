Feature: Elements touched by a user
  The `uid_touched` filter keeps the elements that a user touched. Each query
  counts the relations that remain after the filter.

  @id:Q0099 @old:regressions-user_touched_relations
  Scenario: uid_touched keeps a relation for its author and drops it for another user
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
          <member type="way" ref="1" role=""/>
        </relation>
      </osm>
      """
    When I run the query with osm3s_query
      """
      rel(1);
      nwr._(uid_touched:999999999);
      out count;
      rel(1);
      nwr._(uid_touched:1);
      out count;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="mock-up-init"/>

        <count id="0">
          <tag k="nodes" v="0"/>
          <tag k="ways" v="0"/>
          <tag k="relations" v="0"/>
          <tag k="total" v="0"/>
        </count>
        <count id="0">
          <tag k="nodes" v="0"/>
          <tag k="ways" v="0"/>
          <tag k="relations" v="1"/>
          <tag k="total" v="1"/>
        </count>

      </osm>
      """
