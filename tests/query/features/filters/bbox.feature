Feature: Global bounding box

  Background:
    Given a base database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0"/>
        <node id="2" lat="51.0" lon="7.2"/>
        <node id="3" lat="51.2" lon="7.2"/>
        <way id="10">
          <nd ref="1"/>
          <nd ref="2"/>
          <nd ref="3"/>
        </way>
      </osm>
      """

  Scenario: A global bounding box writes a bounds element after the header
    When I run the query with osm3s_query
      """
      [bbox:50.9,6.9,51.1,7.1];
      node;
      out;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>
        <bounds minlat="50.9" minlon="6.9" maxlat="51.1" maxlon="7.1"/>

        <node id="1" lat="51.0" lon="7.0"/>

      </osm>
      """

  Scenario: A global bounding box writes a bounds element even if nothing lies inside
    When I run the query with osm3s_query
      """
      [bbox:10,20,11,21];
      node;
      out;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>
        <bounds minlat="10" minlon="20" maxlat="11" maxlon="21"/>

      </osm>
      """

  Scenario: A global bounding box keeps the last decimal place
    When I run the query with osm3s_query
      """
      [bbox:50.9999999,6.9999999,51.0000001,7.0000001];
      node;
      out;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>
        <bounds minlat="50.9999999" minlon="6.9999999" maxlat="51.0000001" maxlon="7.0000001"/>

        <node id="1" lat="51.0" lon="7.0"/>

      </osm>
      """

  Scenario: A global bounding box selects a way that has a node inside
    When I run the query with osm3s_query
      """
      [bbox:50.9,6.9,51.1,7.1];
      way;
      out;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>
        <bounds minlat="50.9" minlon="6.9" maxlat="51.1" maxlon="7.1"/>

        <way id="10">
          <nd ref="1"/>
          <nd ref="2"/>
          <nd ref="3"/>
        </way>

      </osm>
      """

  Scenario: A global bounding box does not clip the geometry of out geom
    When I run the query with osm3s_query
      """
      [bbox:50.9,6.9,51.1,7.1];
      way;
      out geom;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>
        <bounds minlat="50.9" minlon="6.9" maxlat="51.1" maxlon="7.1"/>

        <way id="10">
          <bounds minlat="51.0" minlon="7.0" maxlat="51.2" maxlon="7.2"/>
          <nd ref="1" lat="51.0" lon="7.0"/>
          <nd ref="2" lat="51.0" lon="7.2"/>
          <nd ref="3" lat="51.2" lon="7.2"/>
        </way>

      </osm>
      """
