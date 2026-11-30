Feature: CSV output

  Scenario: A CSV query without a header row and without results completes
    Given a base database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0">
          <tag k="amenity" v="cafe"/>
        </node>
      </osm>
      """
    When I run the query with osm3s_query
      """
      [out:csv(::id; false)];
      node[shop];
      out;
      """
    Then the query completes
