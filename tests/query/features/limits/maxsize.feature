Feature: The memory limit of a query

  Scenario: A query that needs more memory than the limit fails at runtime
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
      [maxsize:1];
      node[amenity];
      out;
      """
    Then the query fails at runtime
