Feature: Static errors

  A static error is found before any statement runs. osm3s_query then writes
  nothing to standard output.

  Scenario: A tag filter without its closing bracket is a parse error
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
      node[amenity;
      out;
      """
    Then the query fails statically

  Scenario: An unknown element type is a parse error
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
      foo[amenity];
      out;
      """
    Then the query fails statically

  Scenario: A query without any statement that selects elements is rejected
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
      node;
      out;
      """
    Then the query fails statically

  Scenario: A time limit of zero in the settings is a static error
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
      [timeout:0];
      node[amenity];
      out;
      """
    Then the query fails statically
