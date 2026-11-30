Feature: Output modes

  Scenario: Out meta writes the metadata of nodes, ways and relations
    Given a meta database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0" version="3" timestamp="2013-07-01T09:00:00Z"
              changeset="10" uid="42" user="foo">
          <tag k="amenity" v="cafe"/>
        </node>
        <node id="2" lat="51.0" lon="7.1" version="1" timestamp="2013-07-02T10:30:00Z"
              changeset="11" uid="43" user="bar"/>
        <way id="5" version="2" timestamp="2013-07-03T11:00:00Z" changeset="12"
             uid="44" user="baz">
          <nd ref="1"/>
          <nd ref="2"/>
          <tag k="highway" v="path"/>
        </way>
        <relation id="7" version="4" timestamp="2013-07-04T12:00:00Z" changeset="13"
                  uid="45" user="qux">
          <member type="way" ref="5" role="outer"/>
        </relation>
      </osm>
      """
    When I run the query with osm3s_query
      """
      (node(id:1,2); way(id:5); rel(id:7););
      out meta;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-04T12:00:00Z"/>

        <node id="1" lat="51.0" lon="7.0" version="3" timestamp="2013-07-01T09:00:00Z" changeset="10" uid="42" user="foo">
          <tag k="amenity" v="cafe"/>
        </node>
        <node id="2" lat="51.0" lon="7.1" version="1" timestamp="2013-07-02T10:30:00Z" changeset="11" uid="43" user="bar"/>
        <way id="5" version="2" timestamp="2013-07-03T11:00:00Z" changeset="12" uid="44" user="baz">
          <nd ref="1"/>
          <nd ref="2"/>
          <tag k="highway" v="path"/>
        </way>
        <relation id="7" version="4" timestamp="2013-07-04T12:00:00Z" changeset="13" uid="45" user="qux">
          <member type="way" ref="5" role="outer"/>
        </relation>

      </osm>
      """

  Scenario: Out without meta writes no metadata even if the database holds it
    Given a meta database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0" version="3" timestamp="2013-07-01T09:00:00Z"
              changeset="10" uid="42" user="foo"/>
      </osm>
      """
    When I run the query with osm3s_query
      """
      node(id:1);
      out;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-01T09:00:00Z"/>

        <node id="1" lat="51.0" lon="7.0"/>

      </osm>
      """

  Scenario: Out meta on a base database fails at runtime
    Given a base database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0"/>
      </osm>
      """
    When I run the query with osm3s_query
      """
      node(id:1);
      out meta;
      """
    Then the query fails at runtime
