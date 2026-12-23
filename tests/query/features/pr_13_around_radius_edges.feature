Feature: The around filter includes exactly the elements within its radius

  The around filter returns the elements that are at least partly within the
  radius. A way segment is the shortest arc on the globe, the great circle,
  between its end nodes.

  The pull request makes the filter faster. It draws a box in latitude and
  longitude around each reference point or way, with the radius as a margin.
  Elements outside the box are skipped without an exact distance test. If the
  box is too small, the filter leaves out elements that are within the radius.

  Four scenarios fail because of a regression that the pull request introduced:
  - The long segment at latitude 60
  - The points west and east of the antimeridian, in one scenario each
  - The points next to the poles

  All four pass without the pull request. Their expected results are correct, so
  don't change them to make the scenarios pass.

  The radius 0 scenario shows a bug fix. The other two scenarios guard against
  a regression.
  Reference: https://github.com/fossgis/Overpass-API/pull/13

  # Distances are on a sphere with a circumference of 40,000 km.

  Scenario: Nodes at the edge of the radius at high latitude
    Regression guard. At latitude 70, a degree of longitude is only about a
    third as long as a degree of latitude. The box must allow for that. Node 1
    is 992 m east and node 2 is 999 m north of the point, just inside the radius
    of 1000 m. Node 3 is 1011 m east and node 4 is 1001 m north, just outside.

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
    Regression guard. Way 201 passes 44 m from the point, but its end nodes are
    over 1 km away. It must match although no node is within the radius of 50 m.
    Relation 301 matches through this way. Way 202 passes at 67 m, so it and
    relation 302 must not match. Relation 303 matches through node 13 at 44 m.
    Relation 304 is a close miss, because node 14 is 50.3 m away.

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
    Fails since the pull request, which introduced a regression. The filter
    leaves out elements that are within the radius. Both end nodes of way 101
    are at latitude 60, but the arc between them curves north. In the middle it
    is 420 m north of latitude 60. The filter draws its box from the end nodes
    only, with a margin of 10 m. The arc starts and ends inside this box, but
    its middle is far outside. Node 3 is 2.4 m from the middle of the arc and
    must match. The filter skips it because it is outside the box. Node 4 lies
    on latitude 60, 420 m from the arc, and must not match. The second statement
    tests the reverse direction. It searches for the way from a point near the
    middle of the arc.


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

  Scenario: A point west of the antimeridian matches the nodes near it
    Fails since the pull request, which introduced a regression. The filter
    leaves out nodes that are within the radius. The antimeridian is the line
    where longitude 180 meets -180. The point is 111 m west of it, so a box with
    a margin of 1000 m extends across the line. All nodes are on the same side
    as the point. Node 1 is at the point and node 2 is 444 m away. Node 3 is
    2111 m away and must not match.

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

  Scenario: A point east of the antimeridian matches the nodes near it
    Fails since the pull request, which introduced a regression. This is the
    mirror image of the previous scenario. The point is 111 m east of the
    antimeridian, so the west edge of the box extends across the line instead of
    the east edge. The filter computes the two edges separately. All nodes are
    on the same side as the point. Node 1 is at the point and node 2 is 444 m
    away. Node 3 is 2111 m away and must not match.

    Given a base database with the elements
      """
      n1 v1 x-179.999 y0.0
      n2 v1 x-179.995 y0.0
      n3 v1 x-179.98 y0.0
      """
    When I run the query with osm3s_query
      """
      [out:json];
      node(around:1000,0.0,-179.999);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "node", "id": 1, "lat": 0.0, "lon": -179.999},
      {"type": "node", "id": 2, "lat": 0.0, "lon": -179.995}
      """

  Scenario: A point next to a pole matches the ways around the pole
    Fails since the pull request, which introduced a regression. The filter
    leaves out ways that are within the radius. All meridians meet at a pole, so
    a circle that contains the pole reaches every longitude. The box must do so
    too, but it extends only about 1.5 degrees to each side of the point. The
    first point is 111 m from the north pole, at longitude 10. The radius is 300
    m. The second point and its ways are the mirror image at the south pole.

    These ways are within the radius and must be returned:
    - Ways 101 and 201 pass at 246 m, between longitudes 100 and 170.
    - Ways 102 and 202 cross the pole, 111 m from the point.

    These ways are too far away and must not be returned:
    - Ways 103 and 203 pass at 382 m, between longitudes 100 and 170.
    - Ways 104 and 204 pass at 442 m, on the same side of the pole as the point.

    The filter returns ways 102 and 202 even with the regression, because they
    extend across the longitude of the point. It leaves out ways 101 and 201.

    Given a base database with the elements
      """
      n1 v1 x100.0 y89.998
      n2 v1 x170.0 y89.998
      n3 v1 x100.0 y89.997
      n4 v1 x-80.0 y89.997
      n5 v1 x100.0 y89.9965
      n6 v1 x170.0 y89.9965
      n7 v1 x5.0 y89.995
      n8 v1 x15.0 y89.995
      n11 v1 x100.0 y-89.998
      n12 v1 x170.0 y-89.998
      n13 v1 x100.0 y-89.997
      n14 v1 x-80.0 y-89.997
      n15 v1 x100.0 y-89.9965
      n16 v1 x170.0 y-89.9965
      n17 v1 x5.0 y-89.995
      n18 v1 x15.0 y-89.995
      w101 v1 Nn1,n2
      w102 v1 Nn3,n4
      w103 v1 Nn5,n6
      w104 v1 Nn7,n8
      w201 v1 Nn11,n12
      w202 v1 Nn13,n14
      w203 v1 Nn15,n16
      w204 v1 Nn17,n18
      """
    When I run the query with osm3s_query
      """
      [out:json];
      (
        way(around:300,89.999,10.0);
        way(around:300,-89.999,10.0);
      );
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "way", "id": 101, "nodes": [1, 2]},
      {"type": "way", "id": 102, "nodes": [3, 4]},
      {"type": "way", "id": 201, "nodes": [11, 12]},
      {"type": "way", "id": 202, "nodes": [13, 14]}
      """

  Scenario: Radius 0 matches only the identical position
    Bug fix. Node 1 is exactly at the point. Node 2 differs by 0.0000001 degree
    of latitude, about 1 cm. That is the smallest difference that the database
    can store. Before the pull request, the filter also returned node 2.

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
