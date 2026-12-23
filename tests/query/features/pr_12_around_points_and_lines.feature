Feature: The around filter selects elements near a point or a line
  Covers https://github.com/fossgis/Overpass-API/pull/12 and guards against
  regressions. The pull request was closed without merging. The around filter
  keeps the elements within its radius of a point or of a line. In a date query
  it measures against the geometry at that date.

  # Near latitude 1, 0.001 degree of latitude or longitude is about 111 m.

  Scenario: Around a point matches relations through node and way members only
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
