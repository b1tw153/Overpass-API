Feature: The around filter selects elements near a point or a line
  The around filter keeps the elements within its radius of a point or of a
  line. It measures to the segments of a way, not only to its nodes. A relation
  matches through its node and way members. In a date query, the filter uses the
  geometry at that date.

  The pull request was closed without merging. It made the filter check the time
  limit of the query regularly while it compares elements, so that a slow query
  stops on time. The check runs in the middle of the distance tests, but it must
  not change which elements match. A test must reach about 65,000 comparisons to
  reach the time limit check. The data sets here are too small to trigger the
  check.

  TODO: Add generated test data so larger test cases can reach the time limit
  check.

  All scenarios guard against a regression in the results. They don't test the
  time limit, because that depends on the speed of the machine.
  Reference: https://github.com/fossgis/Overpass-API/pull/12

  # Near latitude 1, 0.001 degree of latitude or longitude is about 111 m.
  # Only elements with the tag "cand" are candidates. The other elements
  # provide geometry or show that the tag filter still applies.

  Scenario: Around a point matches relations through node and way members only
    A relation matches if at least one of its node or way members is within the
    radius. Members that are relations don't count.

    The radius is 100 m. The members are at these distances from the point:
    - Node 1 is 56 m away.
    - Node 2 is 556 m away.
    - Way 1 is 56 m away at its middle. Its end nodes are over 200 m away.
    - Way 2 is 222 m away.

    These relations must be returned:
    - Relation 1 contains node 1.
    - Relation 2 contains way 1.
    - Relation 5 contains node 2, which is too far away, and then node 1.

    These relations must not be returned:
    - Relation 3 contains node 2 and way 2, which are both too far away.
    - Relation 4 contains only relation 1.
    - Relation 6 contains node 1 but lacks the tag.

    Given a base database with the elements
      """
      n1 x10.0 y1.0005
      n2 x10.0 y1.005
      n3 x9.998 y1.0005
      n4 x10.002 y1.0005
      n5 x9.998 y1.002
      n6 x10.002 y1.002
      w1 Nn3,n4
      w2 Nn5,n6
      r1 Tcand=yes Mn1@
      r2 Tcand=yes Mw1@
      r3 Tcand=yes Mn2@,w2@
      r4 Tcand=yes Mr1@
      r5 Tcand=yes Mn2@,n1@
      r6 Mn1@
      """
    When I run the query with osm3s_query
      """
      [out:csv(::id;false)];
      rel[cand](around:100,1.0,10.0);
      out;
      """
    Then the query completes without errors
    And the CSV output exactly matches the rows
      | 1 |
      | 2 |
      | 5 |

  Scenario: Around a line matches nodes and ways near its segment
    The filter must measure to the whole line, not only to its two end points.
    The line runs east along latitude 1.0, from longitude 10.0 to 10.02. The
    radius is 20 m.

    These elements are within the radius and must be returned:
    - Node 1 is 11 m north of the middle of the line.
    - Node 3 is 11 m past the east end of the line.
    - Way 1 crosses the line. Its end nodes are 111 m away.
    - Way 3 runs parallel to the line, 11 m away.

    These elements are near misses and must not be returned:
    - Node 2 is 33 m north of the middle of the line.
    - Node 4 is 33 m past the east end of the line.
    - Way 2 points at the line but stops 33 m short of it.

    Given a base database with the elements
      """
      n1 Tcand=yes x10.01 y1.0001
      n2 Tcand=yes x10.01 y1.0003
      n3 Tcand=yes x10.0201 y1.0
      n4 Tcand=yes x10.0203 y1.0
      n11 x10.005 y1.001
      n12 x10.005 y0.999
      n21 x10.015 y1.001
      n22 x10.015 y1.0003
      n31 x10.008 y1.0001
      n32 x10.012 y1.0001
      w1 Tcand=yes Nn11,n12
      w2 Tcand=yes Nn21,n22
      w3 Tcand=yes Nn31,n32
      """
    When I run the query with osm3s_query
      """
      [out:csv(::type,::id;false)];
      (
        node[cand](around:20,1.0,10.0,1.0,10.02);
        way[cand](around:20,1.0,10.0,1.0,10.02);
      );
      out;
      """
    Then the query completes without errors
    And the CSV output exactly matches the rows
      | node | 1 |
      | node | 3 |
      | way  | 1 |
      | way  | 3 |

  Scenario: Around in a date query uses the geometry at that date
    The query asks for the start of 2021. Some nodes move at the start of 2022,
    and the ways and relations that use them move along. The filter must measure
    to the positions from before the move. The radius is 100 m.

    These elements are within the radius in 2021 and must be returned:
    - Node 101 moves away in 2022.
    - Node 103 never moves.
    - Way 201 moves away in 2022, because its nodes move.
    - Relation 301 contains node 101.
    - Relation 303 contains way 201.

    These elements are about 1 km away in 2021 and must not be returned:
    - Node 102 moves to within the radius in 2022.
    - Way 202 moves to within the radius in 2022, because its nodes move.
    - Relation 302 contains way 202.

    Given a attic database with the elements
      """
      n101 v1 t2020-01-01T00:00:00Z Tcand=yes x10.0 y1.0005
      n102 v1 t2020-01-01T00:00:00Z Tcand=yes x10.001 y1.01
      n103 v1 t2020-01-01T00:00:00Z Tcand=yes x10.0005 y1.0
      n111 v1 t2020-01-01T00:00:00Z x9.998 y1.0005
      n112 v1 t2020-01-01T00:00:00Z x10.002 y1.0005
      n113 v1 t2020-01-01T00:00:00Z x9.997 y1.01
      n114 v1 t2020-01-01T00:00:00Z x10.003 y1.01
      w201 v1 t2020-01-01T00:00:00Z Tcand=yes Nn111,n112
      w202 v1 t2020-01-01T00:00:00Z Tcand=yes Nn113,n114
      r301 v1 t2020-01-01T00:00:00Z Tcand=yes Mn101@
      r302 v1 t2020-01-01T00:00:00Z Tcand=yes Mw202@
      r303 v1 t2020-01-01T00:00:00Z Tcand=yes Mw201@
      """
    And a change with the elements
      """
      n101 v2 t2022-01-01T00:00:00Z Tcand=yes x10.0 y1.01
      n102 v2 t2022-01-01T00:00:00Z Tcand=yes x10.001 y1.0004
      n111 v2 t2022-01-01T00:00:00Z x9.998 y1.01
      n112 v2 t2022-01-01T00:00:00Z x10.002 y1.01
      n113 v2 t2022-01-01T00:00:00Z x9.997 y1.0005
      n114 v2 t2022-01-01T00:00:00Z x10.003 y1.0005
      """
    When I run the query with osm3s_query
      """
      [out:csv(::type,::id;false)][date:"2021-01-01T00:00:00Z"];
      (
        node[cand](around:100,1.0,10.0);
        way[cand](around:100,1.0,10.0);
        rel[cand](around:100,1.0,10.0);
      );
      out;
      """
    Then the query completes without errors
    And the CSV output exactly matches the rows
      | node     | 101 |
      | node     | 103 |
      | way      | 201 |
      | relation | 301 |
      | relation | 303 |
