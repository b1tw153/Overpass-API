Feature: Augmented diff queries

  Background:
    Given an attic database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z"
              changeset="1" uid="42" user="foo">
          <tag k="amenity" v="cafe"/>
        </node>
        <node id="2" lat="51.0" lon="7.1" version="1" timestamp="2013-07-01T09:00:00Z"
              changeset="1" uid="42" user="foo"/>
        <node id="4" lat="51.1" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z"
              changeset="1" uid="42" user="foo"/>
        <way id="10" version="1" timestamp="2013-07-01T09:00:00Z"
             changeset="1" uid="42" user="foo">
          <nd ref="1"/>
          <nd ref="2"/>
          <tag k="highway" v="path"/>
        </way>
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
        <delete>
          <node id="2" lat="51.0" lon="7.1" version="2" timestamp="2013-07-02T09:00:00Z"
                changeset="2" uid="43" user="bar"/>
        </delete>
        <create>
          <node id="3" lat="51.1" lon="7.1" version="1" timestamp="2013-07-02T09:00:00Z"
                changeset="2" uid="43" user="bar">
            <tag k="shop" v="bakery"/>
          </node>
        </create>
        <modify>
          <way id="10" version="2" timestamp="2013-07-02T09:00:00Z"
               changeset="2" uid="43" user="bar">
            <nd ref="1"/>
            <nd ref="2"/>
            <nd ref="4"/>
            <tag k="highway" v="path"/>
          </way>
        </modify>
      </osmChange>
      """

  Scenario: Every kind of change is reported with its action type
    When I run the query with osm3s_query
      """
      [adiff:"2013-07-01T12:00:00Z"];
      (node(id:1,2,3);way(10););
      out meta;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-02T09:00:00Z"/>

      <action type="modify">
      <old>
        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z" changeset="1" uid="42" user="foo">
          <tag k="amenity" v="cafe"/>
        </node>
      </old>
      <new>
        <node id="1" lat="51.0" lon="7.0" version="2" timestamp="2013-07-02T09:00:00Z" changeset="2" uid="43" user="bar">
          <tag k="amenity" v="pub"/>
        </node>
      </new>
      </action>
      <action type="delete">
      <old>
        <node id="2" lat="51.0" lon="7.1" version="1" timestamp="2013-07-01T09:00:00Z" changeset="1" uid="42" user="foo"/>
      </old>
      <new>
        <node id="2" visible="false" version="2" timestamp="2013-07-02T09:00:00Z" changeset="2" uid="43" user="bar"/>
      </new>
      </action>
      <action type="create">
        <node id="3" lat="51.1" lon="7.1" version="1" timestamp="2013-07-02T09:00:00Z" changeset="2" uid="43" user="bar">
          <tag k="shop" v="bakery"/>
        </node>
      </action>
      <action type="modify">
      <old>
        <way id="10" version="1" timestamp="2013-07-01T09:00:00Z" changeset="1" uid="42" user="foo">
          <nd ref="1"/>
          <nd ref="2"/>
          <tag k="highway" v="path"/>
        </way>
      </old>
      <new>
        <way id="10" version="2" timestamp="2013-07-02T09:00:00Z" changeset="2" uid="43" user="bar">
          <nd ref="1"/>
          <nd ref="2"/>
          <nd ref="4"/>
          <tag k="highway" v="path"/>
        </way>
      </new>
      </action>

      </osm>
      """

  Scenario: A created node has no old element
    When I run the query with osm3s_query
      """
      [adiff:"2013-07-01T12:00:00Z"];
      node(id:3);
      out meta;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-02T09:00:00Z"/>

      <action type="create">
        <node id="3" lat="51.1" lon="7.1" version="1" timestamp="2013-07-02T09:00:00Z" changeset="2" uid="43" user="bar">
          <tag k="shop" v="bakery"/>
        </node>
      </action>

      </osm>
      """

  Scenario: A modified node holds its old and its new version
    When I run the query with osm3s_query
      """
      [adiff:"2013-07-01T12:00:00Z"];
      node(id:1);
      out meta;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-02T09:00:00Z"/>

      <action type="modify">
      <old>
        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z" changeset="1" uid="42" user="foo">
          <tag k="amenity" v="cafe"/>
        </node>
      </old>
      <new>
        <node id="1" lat="51.0" lon="7.0" version="2" timestamp="2013-07-02T09:00:00Z" changeset="2" uid="43" user="bar">
          <tag k="amenity" v="pub"/>
        </node>
      </new>
      </action>

      </osm>
      """

  Scenario: A deleted node holds its last version and a deleted element
    When I run the query with osm3s_query
      """
      [adiff:"2013-07-01T12:00:00Z"];
      node(id:2);
      out meta;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-02T09:00:00Z"/>

      <action type="delete">
      <old>
        <node id="2" lat="51.0" lon="7.1" version="1" timestamp="2013-07-01T09:00:00Z" changeset="1" uid="42" user="foo"/>
      </old>
      <new>
        <node id="2" visible="false" version="2" timestamp="2013-07-02T09:00:00Z" changeset="2" uid="43" user="bar"/>
      </new>
      </action>

      </osm>
      """

  Scenario: A modified way holds its old and its new node list
    When I run the query with osm3s_query
      """
      [adiff:"2013-07-01T12:00:00Z"];
      way(10);
      out meta;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-02T09:00:00Z"/>

      <action type="modify">
      <old>
        <way id="10" version="1" timestamp="2013-07-01T09:00:00Z" changeset="1" uid="42" user="foo">
          <nd ref="1"/>
          <nd ref="2"/>
          <tag k="highway" v="path"/>
        </way>
      </old>
      <new>
        <way id="10" version="2" timestamp="2013-07-02T09:00:00Z" changeset="2" uid="43" user="bar">
          <nd ref="1"/>
          <nd ref="2"/>
          <nd ref="4"/>
          <tag k="highway" v="path"/>
        </way>
      </new>
      </action>

      </osm>
      """

  Scenario: A date after the last change gives an empty body
    When I run the query with osm3s_query
      """
      [adiff:"2013-07-03T12:00:00Z"];
      (node(id:1,2,3);way(10););
      out meta;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-02T09:00:00Z"/>

      </osm>
      """

  Scenario: Two dates compare the data at both dates
    When I run the query with osm3s_query
      """
      [adiff:"2013-07-01T12:00:00Z","2013-07-03T12:00:00Z"];
      node(id:1,2,3);
      out meta;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-02T09:00:00Z"/>

      <action type="modify">
      <old>
        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z" changeset="1" uid="42" user="foo">
          <tag k="amenity" v="cafe"/>
        </node>
      </old>
      <new>
        <node id="1" lat="51.0" lon="7.0" version="2" timestamp="2013-07-02T09:00:00Z" changeset="2" uid="43" user="bar">
          <tag k="amenity" v="pub"/>
        </node>
      </new>
      </action>
      <action type="delete">
      <old>
        <node id="2" lat="51.0" lon="7.1" version="1" timestamp="2013-07-01T09:00:00Z" changeset="1" uid="42" user="foo"/>
      </old>
      <new>
        <node id="2" visible="false" version="2" timestamp="2013-07-02T09:00:00Z" changeset="2" uid="43" user="bar"/>
      </new>
      </action>
      <action type="create">
        <node id="3" lat="51.1" lon="7.1" version="1" timestamp="2013-07-02T09:00:00Z" changeset="2" uid="43" user="bar">
          <tag k="shop" v="bakery"/>
        </node>
      </action>

      </osm>
      """

  Scenario: Out ids writes the IDs inside the actions
    When I run the query with osm3s_query
      """
      [adiff:"2013-07-01T12:00:00Z"];
      node(id:1,2,3);
      out ids;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-02T09:00:00Z"/>

      <action type="modify">
      <old>
        <node id="1"/>
      </old>
      <new>
        <node id="1"/>
      </new>
      </action>
      <action type="delete">
      <old>
        <node id="2"/>
      </old>
      <new>
        <node id="2" visible="false"/>
      </new>
      </action>
      <action type="create">
        <node id="3"/>
      </action>

      </osm>
      """

  Scenario: Out skel writes the coordinates without the tags
    When I run the query with osm3s_query
      """
      [adiff:"2013-07-01T12:00:00Z"];
      node(id:1,2,3);
      out skel;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-02T09:00:00Z"/>

      <action type="modify">
      <old>
        <node id="1" lat="51.0" lon="7.0"/>
      </old>
      <new>
        <node id="1" lat="51.0" lon="7.0"/>
      </new>
      </action>
      <action type="delete">
      <old>
        <node id="2" lat="51.0" lon="7.1"/>
      </old>
      <new>
        <node id="2" visible="false"/>
      </new>
      </action>
      <action type="create">
        <node id="3" lat="51.1" lon="7.1"/>
      </action>

      </osm>
      """

  Scenario: Out tags writes the tags without the coordinates
    When I run the query with osm3s_query
      """
      [adiff:"2013-07-01T12:00:00Z"];
      node(id:1,2,3);
      out tags;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-02T09:00:00Z"/>

      <action type="modify">
      <old>
        <node id="1">
          <tag k="amenity" v="cafe"/>
        </node>
      </old>
      <new>
        <node id="1">
          <tag k="amenity" v="pub"/>
        </node>
      </new>
      </action>
      <action type="delete">
      <old>
        <node id="2"/>
      </old>
      <new>
        <node id="2" visible="false"/>
      </new>
      </action>
      <action type="create">
        <node id="3">
          <tag k="shop" v="bakery"/>
        </node>
      </action>

      </osm>
      """
