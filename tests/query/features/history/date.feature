Feature: Date queries

  Scenario: A date query returns the versions that were current at that date
    Given an attic database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z"
              changeset="1" uid="42" user="foo">
          <tag k="amenity" v="cafe"/>
        </node>
        <node id="2" lat="51.0" lon="7.1" version="1" timestamp="2013-07-01T09:00:00Z"
              changeset="1" uid="42" user="foo"/>
      </osm>
      """
    And the osm_base value of later imports and changes is "2013-07-02T12:00:00Z"
    And the change
      """
      <osmChange version="0.6">
        <modify>
          <node id="1" lat="51.0" lon="7.0" version="2" timestamp="2013-07-02T09:00:00Z"
                changeset="2" uid="43" user="bar">
            <tag k="amenity" v="pub"/>
          </node>
        </modify>
        <delete>
          <node id="2" lat="51.0" lon="7.1" version="2" timestamp="2013-07-02T09:00:00Z"
                changeset="2" uid="43" user="bar"/>
        </delete>
        <create>
          <node id="3" lat="51.1" lon="7.1" version="1" timestamp="2013-07-02T09:00:00Z"
                changeset="2" uid="43" user="bar"/>
        </create>
      </osmChange>
      """
    When I run the query with osm3s_query
      """
      [date:"2013-07-01T12:00:00Z"];
      node(id:1,2,3);
      out meta;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-02T12:00:00Z"/>

        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z" changeset="1" uid="42" user="foo">
          <tag k="amenity" v="cafe"/>
        </node>
        <node id="2" lat="51.0" lon="7.1" version="1" timestamp="2013-07-01T09:00:00Z" changeset="1" uid="42" user="foo"/>

      </osm>
      """
    When I run the query with osm3s_query
      """
      [date:"2013-07-03T12:00:00Z"];
      node(id:1,2,3);
      out meta;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-02T12:00:00Z"/>

        <node id="1" lat="51.0" lon="7.0" version="2" timestamp="2013-07-02T09:00:00Z" changeset="2" uid="43" user="bar">
          <tag k="amenity" v="pub"/>
        </node>
        <node id="3" lat="51.1" lon="7.1" version="1" timestamp="2013-07-02T09:00:00Z" changeset="2" uid="43" user="bar"/>

      </osm>
      """

  Scenario: A date query without a date returns the current versions
    Given an attic database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z"
              changeset="1" uid="42" user="foo">
          <tag k="amenity" v="cafe"/>
        </node>
      </osm>
      """
    And the change
      """
      <osmChange version="0.6">
        <modify>
          <node id="1" lat="51.0" lon="7.0" version="2" timestamp="2013-07-02T09:00:00Z"
                changeset="2" uid="43" user="bar">
            <tag k="amenity" v="pub"/>
          </node>
        </modify>
      </osmChange>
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
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <node id="1" lat="51.0" lon="7.0">
          <tag k="amenity" v="pub"/>
        </node>

      </osm>
      """
