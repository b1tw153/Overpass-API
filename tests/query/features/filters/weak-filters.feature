Feature: Filters that are too weak

  A query statement whose filters select too much of the database reports a
  runtime error. The query keeps running and writes its output.

  Scenario: A query with only an evaluator filter completes with a runtime error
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
      node(if:id() > 0);
      out;
      """
    Then the query completes with a runtime error
