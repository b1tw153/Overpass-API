Feature: User filters

  Background:
    Given a meta database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z"
              changeset="1" uid="42" user="foo"/>
        <node id="2" lat="51.0" lon="7.1" version="1" timestamp="2013-07-01T09:00:00Z"
              changeset="1" uid="43" user="bar"/>
      </osm>
      """

  Scenario: The user filter selects the elements of a user
    When I run the query with osm3s_query
      """
      node(id:1,2)(user:"bar");
      out;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <node id="2" lat="51.0" lon="7.1"/>

      </osm>
      """

  Scenario: The user filter sees the user of a modified element
    Given the change
      """
      <osmChange version="0.6">
        <modify>
          <node id="1" lat="51.0" lon="7.0" version="2" timestamp="2013-07-02T09:00:00Z"
                changeset="2" uid="43" user="bar"/>
        </modify>
      </osmChange>
      """
    When I run the query with osm3s_query
      """
      node(id:1,2)(user:"bar");
      out;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <node id="1" lat="51.0" lon="7.0"/>
        <node id="2" lat="51.0" lon="7.1"/>

      </osm>
      """

  Scenario: The user filter does not return a deleted element
    Given the change
      """
      <osmChange version="0.6">
        <delete>
          <node id="2" lat="51.0" lon="7.1" version="2" timestamp="2013-07-02T09:00:00Z"
                changeset="2" uid="42" user="foo"/>
        </delete>
      </osmChange>
      """
    When I run the query with osm3s_query
      """
      node(id:1,2)(user:"bar");
      out;
      """
    Then the query completes
    # The result holds no elements.
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>



      </osm>
      """

  Scenario: The uid filter selects the elements of a user ID
    When I run the query with osm3s_query
      """
      node(id:1,2)(uid:42);
      out;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <node id="1" lat="51.0" lon="7.0"/>

      </osm>
      """
