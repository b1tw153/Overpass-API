Feature: The around filter includes exactly the elements within its radius
  The around filter returns the elements that are at least partly within the
  radius. A way segment is the shortest arc on the globe, the great circle,
  between its end nodes.

  The pull request makes the filter faster. It draws a box in latitude and
  longitude around each reference point or way, with the radius as a margin.
  Elements outside the box are skipped without an exact distance test. If the
  box is too small, the filter leaves out elements that are within the radius.

  The pull request introduced a regression, so five scenarios fail:
  - The long way at latitude 60, in two scenarios. One searches for nodes near
    the way, and the other searches for the way near a point.
  - The points west and east of the antimeridian, in one scenario each.
  - The ways near a pole at other longitudes than the point, in one scenario.

  They pass without the pull request.

  The scenario with radius 0 shows a bug fix. The other scenarios that pass
  guard against a regression.
  Reference: https://github.com/fossgis/Overpass-API/pull/13

  In the queries, the numbers after "around:" are the radius in meters and then
  the latitude and longitude of the point. Distances are on a sphere with a
  circumference of 40,000 km. Many coordinates are not round, because they put
  an element just inside or just outside the radius.

  Scenario: Nodes just inside the radius match at latitude 70
    Regression guard. At latitude 70, a degree of longitude is only about a
    third as long as a degree of latitude. The box must allow for that. The
    point is at latitude 70, longitude 20. The radius is 1000 m.

    These nodes are just inside the radius and must be returned:
    - Node 1 is 992 m east of the point.
    - Node 2 is 999 m north of the point.

    These nodes are just outside the radius and must not be returned:
    - Node 3 is 1011 m east of the point.
    - Node 4 is 1001 m north of the point.

    Given a base database with the elements
      """
      n1 x20.0261 y70.0
      n2 x20.0 y70.00899
      n3 x20.0266 y70.0
      n4 x20.0 y70.00901
      """
    When osm3s_query runs the query
      """
      [out:json];
      node(around:1000,70.0,20.0);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 1, "lat": 70.0, "lon": 20.0261},
      {"type": "node", "id": 2, "lat": 70.00899, "lon": 20.0}
      """

  Scenario: Ways and relations match by the middle of a segment
    Regression guard. A way must match if any part of it is within the radius,
    even if all its nodes are outside. A relation must match if one of its
    members does. The radius is 50 m.

    These elements are within the radius and must be returned:
    - Way 201 passes 44 m from the point. Its nodes are over 1 km away.
    - Relation 301 contains way 201.
    - Relation 303 contains node 13, which is 44 m from the point.

    These elements are too far away and must not be returned:
    - Way 202 passes 67 m from the point.
    - Relation 302 contains way 202.
    - Relation 304 contains node 14, which is 50.3 m from the point.

    Given a base database with the elements
      """
      # Nodes of way 201
      n11 x9.99 y10.0
      n12 x10.01 y10.0
      # Members of relations 303 and 304
      n13 x10.0004 y10.0004
      n14 x10.00046 y10.0004
      # Nodes of way 202
      n21 x9.99 y10.001
      n22 x10.01 y10.001

      w201 Nn11,n12
      w202 Nn21,n22

      r301 Mw201@
      r302 Mw202@
      r303 Mn13@
      r304 Mn14@
      """
    When osm3s_query runs the query
      """
      [out:json];
      (
        way(around:50,10.0004,10.0);
        rel(around:50,10.0004,10.0);
      );
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 201, "nodes": [11, 12]},
      {
        "type": "relation",
        "id": 301,
        "members": [{"type": "way", "ref": 201, "role": ""}]
      },
      {
        "type": "relation",
        "id": 303,
        "members": [{"type": "node", "ref": 13, "role": ""}]
      }
      """

  @xfail
  Scenario: Nodes near a long way at latitude 60 match along the great circle
    Both end nodes of way 101 are at latitude 60, but the arc between them
    curves north. In the middle, it is 420 m north of latitude 60. The query
    stores the way in set a and searches for nodes within 10 m of it.

    These nodes are within the radius and must be returned:
    - Nodes 1 and 2 are the end nodes of the way.
    - Node 3 is 2.4 m from the middle of the arc.

    This node is too far away and must not be returned:
    - Node 4 lies on latitude 60, 420 m from the middle of the arc.

    The server currently leaves out node 3. It draws the box from the end nodes
    only, with a margin of 10 m. The arc starts and ends inside this box, but
    its middle is far outside.

    Given a base database with the elements
      """
      n1 x10.0 y60.0
      n2 x12.0 y60.0
      n3 x11.0 y60.0038
      n4 x11.0 y60.0
      w101 Nn1,n2
      """
    When osm3s_query runs the query
      """
      [out:json];
      way(101)->.a;
      node(around.a:10);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 1, "lat": 60.0, "lon": 10.0},
      {"type": "node", "id": 2, "lat": 60.0, "lon": 12.0},
      {"type": "node", "id": 3, "lat": 60.0038, "lon": 11.0}
      """

  @xfail
  Scenario: A long way at latitude 60 matches a point near its great circle
    Both end nodes of way 101 are at latitude 60, but the arc between them
    curves north. In the middle, it is 420 m north of latitude 60. The query
    searches for ways within 10 m of a point. The point is 2.4 m from the middle
    of the arc, so the way must be returned.

    The server currently leaves out the way.

    Given a base database with the elements
      """
      n1 x10.0 y60.0
      n2 x12.0 y60.0
      w101 Nn1,n2
      """
    When osm3s_query runs the query
      """
      [out:json];
      way(around:10,60.0038,11.0);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 101, "nodes": [1, 2]}
      """

  @xfail
  Scenario: A point west of the antimeridian matches the nodes near it
    The antimeridian is the line where longitude 180 meets -180. The point is
    556 m west of it. The radius is 1000 m, so the box extends across the line.
    All nodes are on the same side of the line as the point.

    These nodes are within the radius and must be returned:
    - Node 1 is at the point.
    - Node 2 is 556 m from the point.

    This node is too far away and must not be returned:
    - Node 3 is 1112 m from the point.

    The server currently returns no nodes at all.

    Given the grid using 0.005 degree spacing with the bottom left at 0.0 179.985
      | 3 | 2 | 1 |
    And a base database with the elements
      """
      n1
      n2
      n3
      """
    When osm3s_query runs the query
      """
      [out:json];
      node(around:1000,0.0,179.995);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 1, "lat": 0.0, "lon": 179.995},
      {"type": "node", "id": 2, "lat": 0.0, "lon": 179.99}
      """

  @xfail
  Scenario: A point east of the antimeridian matches the nodes near it
    The antimeridian is the line where longitude 180 meets -180. The point is
    556 m east of it. The radius is 1000 m, so the box extends across the line.
    Here the west edge of the box crosses the line. For a point on the other
    side, the east edge crosses it. The filter computes the two edges
    separately. All nodes are on the same side of the line as the point.

    These nodes are within the radius and must be returned:
    - Node 1 is at the point.
    - Node 2 is 556 m from the point.

    This node is too far away and must not be returned:
    - Node 3 is 1112 m from the point.

    The server currently returns no nodes at all.

    Given the grid using 0.005 degree spacing with the bottom left at 0.0 -179.995
      | 1 | 2 | 3 |
    And a base database with the elements
      """
      n1
      n2
      n3
      """
    When osm3s_query runs the query
      """
      [out:json];
      node(around:1000,0.0,-179.995);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 1, "lat": 0.0, "lon": -179.995},
      {"type": "node", "id": 2, "lat": 0.0, "lon": -179.99}
      """

  Scenario: A point next to a pole matches the ways that cross the pole
    Regression guard. The query searches around two points. The first is 111 m
    from the north pole, at longitude 10. The second is the mirror image at the
    south pole. The radius is 300 m. The ways at the south pole mirror the ways
    at the north pole.

    These ways are within the radius and must be returned:
    - Way 101 (north) and way 201 (south) cross the pole, 111 m from the point.

    These ways are too far away and must not be returned:
    - Way 102 (north) and way 202 (south) pass 442 m from the point, on the same
      side of the pole.

    Given a base database with the elements
      """
      # Nodes of the ways at the north pole
      n1 x100.0 y89.997
      n2 x-80.0 y89.997
      n3 x5.0 y89.995
      n4 x15.0 y89.995

      # Nodes of the ways at the south pole
      n11 x100.0 y-89.997
      n12 x-80.0 y-89.997
      n13 x5.0 y-89.995
      n14 x15.0 y-89.995

      # Ways at the north pole
      w101 Nn1,n2
      w102 Nn3,n4

      # Ways at the south pole
      w201 Nn11,n12
      w202 Nn13,n14
      """
    When osm3s_query runs the query
      """
      [out:json];
      (
        way(around:300,89.999,10.0);
        way(around:300,-89.999,10.0);
      );
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 101, "nodes": [1, 2]},
      {"type": "way", "id": 201, "nodes": [11, 12]}
      """

  @xfail
  Scenario: A point next to a pole matches the ways at other longitudes
    All meridians meet at a pole, so a circle that contains the pole reaches
    every longitude. The box must do so too.

    The query searches around two points. The first is 111 m from the north
    pole, at longitude 10. The second is the mirror image at the south pole. The
    radius is 300 m. The ways at the south pole mirror the ways at the north
    pole. All ways are between longitudes 100 and 170.

    These ways are within the radius and must be returned:
    - Way 101 (north) and way 201 (south) pass 246 m from the point.

    These ways are too far away and must not be returned:
    - Way 102 (north) and way 202 (south) pass 382 m from the point.

    The server currently returns no ways. The box extends only about 1.5 degrees
    of longitude to each side of the point.

    Given a base database with the elements
      """
      # Nodes of the ways at the north pole
      n1 x100.0 y89.998
      n2 x170.0 y89.998
      n3 x100.0 y89.9965
      n4 x170.0 y89.9965

      # Nodes of the ways at the south pole
      n11 x100.0 y-89.998
      n12 x170.0 y-89.998
      n13 x100.0 y-89.9965
      n14 x170.0 y-89.9965

      # Ways at the north pole
      w101 Nn1,n2
      w102 Nn3,n4

      # Ways at the south pole
      w201 Nn11,n12
      w202 Nn13,n14
      """
    When osm3s_query runs the query
      """
      [out:json];
      (
        way(around:300,89.999,10.0);
        way(around:300,-89.999,10.0);
      );
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 101, "nodes": [1, 2]},
      {"type": "way", "id": 201, "nodes": [11, 12]}
      """

  Scenario: Radius 0 matches only the identical position
    Bug fix. The query searches around a point with a radius of 0.

    This node must be returned:
    - Node 1 is exactly at the point.

    This node must not be returned:
    - Node 2 differs from the point by 0.0000001 degree of latitude, about 1 cm.
      That is the smallest difference that the database can store.

    Before the pull request, the filter also returned node 2.

    Given the grid using 0.0000001 degree spacing with the bottom left at 44.8697970 -63.0928802
      | 1 |
      | 2 |
    And a base database with the elements
      """
      n1
      n2
      """
    When osm3s_query runs the query
      """
      [out:json];
      node(around:0,44.8697971,-63.0928802);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 1, "lat": 44.8697971, "lon": -63.0928802}
      """
