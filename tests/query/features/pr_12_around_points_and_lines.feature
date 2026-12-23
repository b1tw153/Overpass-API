# TODO: Add generated test data so larger test cases can reach the time limit
# check. It takes about 65,000 comparisons to reach the check.

Feature: The around filter selects elements near a point or a line
  The around filter keeps the elements within its radius of a point or of a
  line. It measures to the segments of a way, not only to its nodes. A relation
  matches through its node and way members. In a date query, the filter uses the
  geometry at that date.

  The pull request made the filter check the time limit of the query while it
  compares elements. The check must not change which elements match. The pull
  request was closed without merging.

  All scenarios guard against a regression in the results. They don't test the
  time limit. The data sets here are too small to reach the check, and the
  outcome would depend on the speed of the machine.
  Reference: https://github.com/fossgis/Overpass-API/pull/12

  In the queries, the numbers after "around:" are the radius in meters and then
  the latitude and longitude of each point. One point is a point, and two points
  are the ends of a line.

  Every query selects only elements with the tag candidate=yes. The other
  elements provide geometry or show that the tag filter still applies. Near
  latitude 1, 0.001 degree of latitude or longitude is about 111 m.

  Scenario: Around a point matches relations through node and way members only
    A relation matches if at least one of its node or way members is within the
    radius. Members that are relations don't count.

    The point is at latitude 1.0, longitude 10.0. The radius is 100 m. The
    grid shows the nodes. The point is half a cell south of node 1. The members
    are at these distances from the point:
    - Node 1 is 56 m away.
    - Node 2 is 389 m away.
    - Way 101 is 56 m away at its middle. Its end nodes are over 200 m away.
    - Way 102 is 278 m away.

    These relations must be returned:
    - Relation 201 contains node 1.
    - Relation 202 contains way 101.
    - Relation 205 contains node 2, which is too far away, and then node 1.

    These relations must not be returned:
    - Relation 203 contains node 2 and way 102, which are both too far away.
    - Relation 204 contains only relation 201.
    - Relation 206 contains node 1 but lacks the tag.

    Given the grid using 0.001 degree spacing with the bottom left at 1.0005 9.998
      |    |   | 2 |   |    |
      | 21 |   |   |   | 22 |
      |    |   |   |   |    |
      | 11 |   | 1 |   | 12 |
    And a base database with the elements
      """
      n1
      n2
      # Nodes of way 101
      n11
      n12
      # Nodes of way 102
      n21
      n22

      w101 Nn11,n12
      w102 Nn21,n22

      r201 Tcandidate=yes Mn1@
      r202 Tcandidate=yes Mw101@
      r203 Tcandidate=yes Mn2@,w102@
      r204 Tcandidate=yes Mr201@
      r205 Tcandidate=yes Mn2@,n1@
      r206 Mn1@
      """
    When osm3s_query runs the query
      """
      [out:csv(::type,::id)];
      rel[candidate](around:100,1.0,10.0);
      out;
      """
    Then the query completes without errors
    And the CSV output exactly matches the rows in this order
      | @type    | @id |
      | relation | 201 |
      | relation | 202 |
      | relation | 205 |

  Scenario: Around a line matches nodes and ways near its segment
    The filter must measure to the whole line, not only to its two end points.
    The line runs east along latitude 1.0, from longitude 10.0 to 10.006. The
    radius is 200 m. In the grid, the line runs along the row of nodes 3 and 4,
    through the first seven cells.

    These elements are within the radius and must be returned:
    - Node 1 is 111 m north of the middle of the line.
    - Node 3 is 111 m past the east end of the line.
    - Way 101 crosses the line. Its end nodes are 333 m away.
    - Way 103 runs parallel to the line, 111 m away.

    These elements are near misses and must not be returned:
    - Node 2 is 333 m north of the middle of the line.
    - Node 4 is 333 m past the east end of the line.
    - Way 102 points at the line but stops 333 m short of it.

    Given the grid using 0.001 degree spacing with the bottom left at 0.997 10.0
      |   |   |    |    | 21 |    |   |   |   |   |
      |   |   | 11 | 2  | 22 |    |   |   |   |   |
      |   |   |    |    |    |    |   |   |   |   |
      |   |   |    | 1  |    |    |   |   |   |   |
      |   |   |    |    |    |    |   | 3 |   | 4 |
      |   |   |    | 31 |    | 32 |   |   |   |   |
      |   |   |    |    |    |    |   |   |   |   |
      |   |   | 12 |    |    |    |   |   |   |   |
    And a base database with the elements
      """
      n1 Tcandidate=yes
      n2 Tcandidate=yes
      n3 Tcandidate=yes
      n4 Tcandidate=yes
      # Nodes of way 101
      n11
      n12
      # Nodes of way 102
      n21
      n22
      # Nodes of way 103
      n31
      n32

      w101 Tcandidate=yes Nn11,n12
      w102 Tcandidate=yes Nn21,n22
      w103 Tcandidate=yes Nn31,n32
      """
    When osm3s_query runs the query
      """
      [out:csv(::type,::id)];
      (
        node[candidate](around:200,1.0,10.0,1.0,10.006);
        way[candidate](around:200,1.0,10.0,1.0,10.006);
      );
      out;
      """
    Then the query completes without errors
    And the CSV output exactly matches the rows in this order
      | @type | @id |
      | node  | 1   |
      | node  | 3   |
      | way   | 101 |
      | way   | 103 |

  Scenario: Around in a date query uses the geometry at that date
    The query asks for the start of 2021. Some nodes move at the start of 2022,
    and the ways and relations that use them move along. The filter must measure
    to the positions from before the move. The point is at latitude 1.0,
    longitude 10.0. The radius is 500 m. In the grids, the point is just south
    of the middle of the bottom row.

    These elements are within the radius in 2021 and must be returned:
    - Node 101 moves away in 2022.
    - Node 103 never moves.
    - Way 201 moves away in 2022, because its nodes move.
    - Relation 301 contains node 101.
    - Relation 303 contains way 201.

    These elements are over 1 km away in 2021 and must not be returned:
    - Node 102 moves to within the radius in 2022.
    - Way 202 moves to within the radius in 2022, because its nodes move.
    - Relation 302 contains way 202.

    The query needs the old positions of the nodes, so the test data uses an
    attic database. It stores the old versions of the elements.

    Given the grid using 0.005 degree spacing with the bottom left at 1.0025 9.9925
      | 113 | 102 |     | 114 |
      |     |     |     |     |
      | 111 | 101 | 103 | 112 |
    And an attic database with the elements
      """
      n101 v1 t2020-01-01T00:00:00Z Tcandidate=yes
      n102 v1 t2020-01-01T00:00:00Z Tcandidate=yes
      n103 v1 t2020-01-01T00:00:00Z Tcandidate=yes
      # Nodes of way 201, which passes within the radius
      n111 v1 t2020-01-01T00:00:00Z
      n112 v1 t2020-01-01T00:00:00Z
      # Nodes of way 202, which passes too far away
      n113 v1 t2020-01-01T00:00:00Z
      n114 v1 t2020-01-01T00:00:00Z

      w201 v1 t2020-01-01T00:00:00Z Tcandidate=yes Nn111,n112
      w202 v1 t2020-01-01T00:00:00Z Tcandidate=yes Nn113,n114

      r301 v1 t2020-01-01T00:00:00Z Tcandidate=yes Mn101@
      r302 v1 t2020-01-01T00:00:00Z Tcandidate=yes Mw202@
      r303 v1 t2020-01-01T00:00:00Z Tcandidate=yes Mw201@
      """
    And the grid using 0.005 degree spacing with the bottom left at 1.0025 9.9925
      | 111 | 101 |     | 112 |
      |     |     |     |     |
      | 113 | 102 | 103 | 114 |
    And a change with the elements
      """
      n101 v2 t2022-01-01T00:00:00Z Tcandidate=yes
      n102 v2 t2022-01-01T00:00:00Z Tcandidate=yes
      # The nodes of way 201 move away.
      n111 v2 t2022-01-01T00:00:00Z
      n112 v2 t2022-01-01T00:00:00Z
      # The nodes of way 202 move closer.
      n113 v2 t2022-01-01T00:00:00Z
      n114 v2 t2022-01-01T00:00:00Z
      """
    When osm3s_query runs the query
      """
      [out:csv(::type,::id)][date:"2021-01-01T00:00:00Z"];
      (
        node[candidate](around:500,1.0,10.0);
        way[candidate](around:500,1.0,10.0);
        rel[candidate](around:500,1.0,10.0);
      );
      out;
      """
    Then the query completes without errors
    And the CSV output exactly matches the rows in this order
      | @type    | @id |
      | node     | 101 |
      | node     | 103 |
      | way      | 201 |
      | relation | 301 |
      | relation | 303 |
