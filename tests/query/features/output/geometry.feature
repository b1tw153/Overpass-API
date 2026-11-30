Feature: Geometry output

  The data is a way with three nodes, a node at the far corner and four
  relations. The way runs from (51.0, 7.0) over (51.0, 7.2) to (51.2, 7.2).
  The node at (51.4, 6.8) lies outside the box of the way.

  Background:
    Given a base database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0"/>
        <node id="2" lat="51.0" lon="7.2"/>
        <node id="3" lat="51.2" lon="7.2"/>
        <node id="4" lat="51.4" lon="6.8"/>
        <way id="10">
          <nd ref="1"/>
          <nd ref="2"/>
          <nd ref="3"/>
          <tag k="highway" v="path"/>
        </way>
        <relation id="20">
          <member type="node" ref="4" role="stop"/>
          <member type="way" ref="10" role="route"/>
        </relation>
        <relation id="21">
          <member type="node" ref="4" role="stop"/>
        </relation>
        <relation id="22">
          <member type="way" ref="10" role="route"/>
        </relation>
        <relation id="23">
          <member type="relation" ref="22" role="sub"/>
        </relation>
      </osm>
      """

  Scenario: Out bb writes the bounding box of a way
    When I run the query with osm3s_query
      """
      way(id:10);
      out bb;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <way id="10">
          <bounds minlat="51.0" minlon="7.0" maxlat="51.2" maxlon="7.2"/>
          <nd ref="1"/>
          <nd ref="2"/>
          <nd ref="3"/>
          <tag k="highway" v="path"/>
        </way>

      </osm>
      """

  Scenario: Out bb writes the bounding box of a relation that has a node and a way
    When I run the query with osm3s_query
      """
      rel(id:20);
      out bb;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <relation id="20">
          <bounds minlat="51.0" minlon="6.8" maxlat="51.4" maxlon="7.2"/>
          <member type="node" ref="4" role="stop"/>
          <member type="way" ref="10" role="route"/>
        </relation>

      </osm>
      """

  Scenario: Out center writes the center of a way
    When I run the query with osm3s_query
      """
      way(id:10);
      out center;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <way id="10">
          <center lat="51.1" lon="7.1"/>
          <nd ref="1"/>
          <nd ref="2"/>
          <nd ref="3"/>
          <tag k="highway" v="path"/>
        </way>

      </osm>
      """

  Scenario: Out center writes the center of a relation that has a node and a way
    When I run the query with osm3s_query
      """
      rel(id:20);
      out center;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <relation id="20">
          <center lat="51.2" lon="7.0"/>
          <member type="node" ref="4" role="stop"/>
          <member type="way" ref="10" role="route"/>
        </relation>

      </osm>
      """

  Scenario: Out center adds nothing to a node
    When I run the query with osm3s_query
      """
      node(id:4);
      out center;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <node id="4" lat="51.4" lon="6.8"/>

      </osm>
      """

  Scenario: Out geom writes the bounding box and the position of each node of a way
    When I run the query with osm3s_query
      """
      way(id:10);
      out geom;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <way id="10">
          <bounds minlat="51.0" minlon="7.0" maxlat="51.2" maxlon="7.2"/>
          <nd ref="1" lat="51.0" lon="7.0"/>
          <nd ref="2" lat="51.0" lon="7.2"/>
          <nd ref="3" lat="51.2" lon="7.2"/>
          <tag k="highway" v="path"/>
        </way>

      </osm>
      """

  Scenario: Out geom writes the position of a node member
    When I run the query with osm3s_query
      """
      rel(id:21);
      out geom;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <relation id="21">
          <bounds minlat="51.4" minlon="6.8" maxlat="51.4" maxlon="6.8"/>
          <member type="node" ref="4" role="stop" lat="51.4" lon="6.8"/>
        </relation>

      </osm>
      """

  Scenario: Out geom writes the positions of the nodes of a way member
    When I run the query with osm3s_query
      """
      rel(id:22);
      out geom;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <relation id="22">
          <bounds minlat="51.0" minlon="7.0" maxlat="51.2" maxlon="7.2"/>
          <member type="way" ref="10" role="route">
            <nd lat="51.0" lon="7.0"/>
            <nd lat="51.0" lon="7.2"/>
            <nd lat="51.2" lon="7.2"/>
          </member>
        </relation>

      </osm>
      """

  Scenario: Out geom writes nothing for a relation member
    When I run the query with osm3s_query
      """
      rel(id:23);
      out geom;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <relation id="23">
          <member type="relation" ref="22" role="sub"/>
        </relation>

      </osm>
      """

  Scenario: Out geom writes both a node member and a way member
    When I run the query with osm3s_query
      """
      rel(id:20);
      out geom;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <relation id="20">
          <bounds minlat="51.0" minlon="6.8" maxlat="51.4" maxlon="7.2"/>
          <member type="node" ref="4" role="stop" lat="51.4" lon="6.8"/>
          <member type="way" ref="10" role="route">
            <nd lat="51.0" lon="7.0"/>
            <nd lat="51.0" lon="7.2"/>
            <nd lat="51.2" lon="7.2"/>
          </member>
        </relation>

      </osm>
      """

  Scenario: Out ids geom writes the bounding box and no positions
    When I run the query with osm3s_query
      """
      way(id:10);
      out ids geom;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <way id="10">
          <bounds minlat="51.0" minlon="7.0" maxlat="51.2" maxlon="7.2"/>
        </way>

      </osm>
      """

  Scenario: Out geom with a bounding box leaves out the node that the box does not reach
    When I run the query with osm3s_query
      """
      way(id:10);
      out geom(50.9,6.9,51.1,7.1);
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <way id="10">
          <bounds minlat="51.0" minlon="7.0" maxlat="51.0" maxlon="7.2"/>
          <nd ref="1" lat="51.0" lon="7.0"/>
          <nd ref="2" lat="51.0" lon="7.2"/>
          <nd ref="3"/>
          <tag k="highway" v="path"/>
        </way>

      </osm>
      """

  Scenario: Out geom with a bounding box leaves out a node of a way member
    When I run the query with osm3s_query
      """
      rel(id:22);
      out geom(50.9,6.9,51.1,7.1);
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <relation id="22">
          <bounds minlat="51.0" minlon="7.0" maxlat="51.0" maxlon="7.2"/>
          <member type="way" ref="10" role="route">
            <nd lat="51.0" lon="7.0"/>
            <nd lat="51.0" lon="7.2"/>
            <nd/>
          </member>
        </relation>

      </osm>
      """

  Scenario: Out geom with a bounding box leaves out a node member
    When I run the query with osm3s_query
      """
      rel(id:21);
      out geom(50.9,6.9,51.1,7.1);
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <relation id="21">
          <member type="node" ref="4" role="stop"/>
        </relation>

      </osm>
      """

  Scenario: Out geom with a bounding box that the way does not touch writes no geometry
    When I run the query with osm3s_query
      """
      way(id:10);
      out geom(40,0,41,1);
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2012-09-12T06:55:00Z"/>

        <way id="10">
          <nd ref="1"/>
          <nd ref="2"/>
          <nd ref="3"/>
          <tag k="highway" v="path"/>
        </way>

      </osm>
      """
