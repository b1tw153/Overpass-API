Feature: The around filter includes exactly the elements within its radius
  An around filter returns the elements whose geometry lies within the
  radius. A way segment is the shortest arc between its end nodes.

  This covers https://github.com/fossgis/Overpass-API/pull/13.
  The radius 0 scenario shows a bug fix. The other scenarios guard
  against regressions.

  Scenario: Nodes at the edge of the radius at high latitude
    Given a base database with the elements
      """
      n1 v1 x20.0261 y70.0
      n2 v1 x20.0 y70.00899
      n3 v1 x20.0266 y70.0
      n4 v1 x20.0 y70.00901
      """
    When I run the query with osm3s_query
      """
      [out:json];
      node(around:1000,70.0,20.0);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "node", "id": 1, "lat": 70.0, "lon": 20.0261},
      {"type": "node", "id": 2, "lat": 70.00899, "lon": 20.0}
      """

  Scenario: Ways and relations match by the middle of a segment
    Given a base database with the elements
      """
      n11 v1 x9.99 y10.0
      n12 v1 x10.01 y10.0
      n13 v1 x10.0004 y10.0004
      n14 v1 x10.00046 y10.0004
      n21 v1 x9.99 y10.001
      n22 v1 x10.01 y10.001
      w201 v1 Nn11,n12
      w202 v1 Nn21,n22
      r301 v1 Mw201@
      r302 v1 Mw202@
      r303 v1 Mn13@
      r304 v1 Mn14@
      """
    When I run the query with osm3s_query
      """
      [out:json];
      (
        way(around:50,10.0004,10.0);
        rel(around:50,10.0004,10.0);
      );
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "way", "id": 201, "nodes": [11, 12]},
      {"type": "relation", "id": 301,
       "members": [{"type": "way", "ref": 201, "role": ""}]},
      {"type": "relation", "id": 303,
       "members": [{"type": "node", "ref": 13, "role": ""}]}
      """

  Scenario: A long segment at latitude 60 follows the great circle
    Given a base database with the elements
      """
      n1 v1 x10.0 y60.0
      n2 v1 x12.0 y60.0
      n3 v1 x11.0 y60.0038
      n4 v1 x11.0 y60.0
      w101 v1 Nn1,n2
      """
    When I run the query with osm3s_query
      """
      [out:json];
      way(101)->.a;
      (
        node(around.a:10);
        way(around:10,60.0038,11.0);
      );
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "node", "id": 1, "lat": 60.0, "lon": 10.0},
      {"type": "node", "id": 2, "lat": 60.0, "lon": 12.0},
      {"type": "node", "id": 3, "lat": 60.0038, "lon": 11.0},
      {"type": "way", "id": 101, "nodes": [1, 2]}
      """

  Scenario: A point next to the antimeridian matches the nodes near it
    Given a base database with the elements
      """
      n1 v1 x179.999 y0.0
      n2 v1 x179.995 y0.0
      n3 v1 x179.98 y0.0
      """
    When I run the query with osm3s_query
      """
      [out:json];
      node(around:1000,0.0,179.999);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "node", "id": 1, "lat": 0.0, "lon": 179.999},
      {"type": "node", "id": 2, "lat": 0.0, "lon": 179.995}
      """

  Scenario: Radius 0 matches only the identical position
    Given a base database with the elements
      """
      n1 v1 x-63.0928802 y44.8697971
      n2 v1 x-63.0928802 y44.8697970
      """
    When I run the query with osm3s_query
      """
      [out:json];
      node(around:0,44.8697971,-63.0928802);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "node", "id": 1, "lat": 44.8697971, "lon": -63.0928802}
      """
