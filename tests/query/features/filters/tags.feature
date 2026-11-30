Feature: Tag filters

  Scenario: A tag filter selects the nodes that have the key
    Given a base database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0">
          <tag k="amenity" v="cafe"/>
          <tag k="name" v="Corner"/>
        </node>
        <node id="2" lat="51.0" lon="7.1"/>
        <node id="3" lat="51.1" lon="7.1">
          <tag k="shop" v="bakery"/>
        </node>
      </osm>
      """
    When I run the query with osm3s_query
      """
      node[amenity];
      out;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2020-01-01T00:00:00Z"/>

        <node id="1" lat="51.0" lon="7.0">
          <tag k="amenity" v="cafe"/>
          <tag k="name" v="Corner"/>
        </node>

      </osm>
      """
