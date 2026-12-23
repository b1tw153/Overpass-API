Feature: Ways in a bounding box
  A bounding box query returns the ways that enter the box. This includes ways
  that cross it without a node inside.

  The database groups ways by location into index blocks. These are rectangles
  in a fixed grid. Longer ways are in larger blocks. The smallest blocks measure
  0.0065536 degree on each side. The pull request adds a
  shortcut. If a whole block is inside the bounding box, the server returns its
  ways without loading their geometry. If a block is only partly inside, the
  server still tests the geometry of each way.

  The shortcut has two effects. A way that refers to a node that doesn't exist
  is now returned if its block is inside the box. Before, it was missing from
  the result. The risk is that the server takes a block to be inside when it
  isn't, and returns ways outside the box.

  The two scenarios with a nonexistent node show the bug fix. The others guard
  against a regression.
  Reference: https://github.com/fossgis/Overpass-API/pull/22

  In the queries, the four numbers of a bounding box are its south, west, north
  and east edges, in that order.

  Scenario: A bounding box returns exactly the ways that enter it
    Regression guard. The query asks for all ways in a box. The box extends from
    latitude 51.0 to 51.197 and from longitude 7.002 to 7.2.

    The shortcut must apply only to blocks that are completely
    inside the box. The edges of the box cut through the blocks of the ways just
    outside it. If the server took such a block to be inside, it would return
    these ways by mistake.

    These ways enter the box and must be returned:
    - Ways 1 to 3 are inside the box and have different lengths.
    - Way 4 crosses the east edge.
    - Way 5 crosses the whole box and has no node inside.

    These ways don't enter the box and must not be returned:
    - Way 6 is just south of the box.
    - Way 7 is just north of the box.
    - Way 8 is just west of the box.
    - Way 9 is just east of the box.
    - Way 10 passes just outside the northeast corner.

    Given a base database with the elements
      """
      # Nodes of ways 1 to 3, inside the box
      n11 x7.1 y51.1
      n12 x7.101 y51.101
      n21 x7.100 y51.100
      n22 x7.112 y51.110
      n31 x7.06 y51.06
      n32 x7.11 y51.10
      # Nodes of way 4, inside and east of the box
      n41 x7.199 y51.1
      n42 x7.2015 y51.1
      # Nodes of way 5, west and east of the box
      n51 x6.99 y51.1
      n52 x7.21 y51.1
      # Nodes of way 6, south of the box
      n61 x7.1 y50.998
      n62 x7.101 y50.999
      # Nodes of way 7, north of the box
      n71 x7.1 y51.198
      n72 x7.101 y51.199
      # Nodes of way 8, west of the box
      n81 x7.0 y51.1
      n82 x7.001 y51.101
      # Nodes of way 9, east of the box
      n91 x7.201 y51.1
      n92 x7.202 y51.101
      # Nodes of way 10, east and north of the box
      n101 x7.21 y51.19
      n102 x7.19 y51.21

      w1 Nn11,n12
      w2 Nn21,n22
      w3 Nn31,n32
      w4 Nn41,n42
      w5 Nn51,n52
      w6 Nn61,n62
      w7 Nn71,n72
      w8 Nn81,n82
      w9 Nn91,n92
      w10 Nn101,n102
      """
    When osm3s_query runs the query
      """
      [out:json];
      way(51.0,7.002,51.197,7.2);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 1},
      {"type": "way", "id": 2},
      {"type": "way", "id": 3},
      {"type": "way", "id": 4},
      {"type": "way", "id": 5}
      """

  Scenario: A bounding box with negative coordinates returns the ways in it
    Regression guard. The query asks for all ways in a box. The box extends from
    latitude -33.6 to -33.4 and from longitude -70.8 to -70.6. This is south of
    the equator and west of Greenwich, where coordinates are negative. The
    server computes the limits of the blocks from these coordinates. An error in
    sign or rounding could make a block seem to be inside the box when it isn't.

    These ways enter the box and must be returned:
    - Ways 1 to 3 are inside the box and have different lengths.
    - Way 4 crosses the east edge.

    These ways don't enter the box and must not be returned:
    - Way 5 is just south of the box.
    - Way 6 is just north of the box.
    - Way 7 is just west of the box.
    - Way 8 is just east of the box.

    Given a base database with the elements
      """
      # Nodes of ways 1 to 3, inside the box
      n11 x-70.7 y-33.5
      n12 x-70.701 y-33.501
      n21 x-70.700 y-33.500
      n22 x-70.712 y-33.512
      n31 x-70.74 y-33.54
      n32 x-70.69 y-33.50
      # Nodes of way 4, inside and east of the box
      n41 x-70.601 y-33.5
      n42 x-70.5985 y-33.5
      # Nodes of way 5, south of the box
      n51 x-70.7 y-33.602
      n52 x-70.701 y-33.601
      # Nodes of way 6, north of the box
      n61 x-70.7 y-33.398
      n62 x-70.701 y-33.397
      # Nodes of way 7, west of the box
      n71 x-70.803 y-33.5
      n72 x-70.802 y-33.501
      # Nodes of way 8, east of the box
      n81 x-70.598 y-33.5
      n82 x-70.597 y-33.501

      w1 Nn11,n12
      w2 Nn21,n22
      w3 Nn31,n32
      w4 Nn41,n42
      w5 Nn51,n52
      w6 Nn61,n62
      w7 Nn71,n72
      w8 Nn81,n82
      """
    When osm3s_query runs the query
      """
      [out:json];
      way(-33.6,-70.8,-33.4,-70.6);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 1},
      {"type": "way", "id": 2},
      {"type": "way", "id": 3},
      {"type": "way", "id": 4}
      """

  Scenario: A bounding box leaves out a very long way to the east of it
    Regression guard. The query asks for all ways in a box. The box extends from
    latitude -38 to 71 and from longitude 0 to 170.

    Ways 1 and 3 are so long that their index block extends past longitude 180.
    If the server read the east edge of that block as a negative longitude, the
    block would seem to be inside the box. Way 1 would then be returned by
    mistake.

    These ways enter the box and must be returned:
    - Way 2 is a short way inside the box.
    - Way 3 starts inside the box, at longitude 165, and ends outside.

    This way doesn't enter the box and must not be returned:
    - Way 1 is east of the box, from longitude 172 to 178.

    Given a base database with the elements
      """
      # Nodes of way 1
      n11 x172 y-20
      n12 x178 y40
      # Nodes of way 2
      n21 x10 y10
      n22 x10.01 y10.01
      # Nodes of way 3
      n31 x165 y-20
      n32 x178 y40

      w1 Nn11,n12
      w2 Nn21,n22
      w3 Nn31,n32
      """
    When osm3s_query runs the query
      """
      [out:json];
      way(-38,0,71,170);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 2},
      {"type": "way", "id": 3}
      """

  Scenario: A bounding box up to longitude 180 returns the very long ways in it
    Regression guard. The query asks for all ways in a box. The box extends from
    latitude -38 to 71 and from longitude 171 to 180.

    Ways 1 and 3 are so long that their index block extends past longitude 180,
    the east edge of the box. The server must still find them.

    These ways enter the box and must be returned:
    - Way 1 is inside the box, from longitude 172 to 178.
    - Way 3 starts outside the box, at longitude 165, and ends inside.

    This way doesn't enter the box and must not be returned:
    - Way 2 is far west of the box, at longitude 10.

    Given a base database with the elements
      """
      # Nodes of way 1
      n11 x172 y-20
      n12 x178 y40
      # Nodes of way 2
      n21 x10 y10
      n22 x10.01 y10.01
      # Nodes of way 3
      n31 x165 y-20
      n32 x178 y40

      w1 Nn11,n12
      w2 Nn21,n22
      w3 Nn31,n32
      """
    When osm3s_query runs the query
      """
      [out:json];
      way(-38,171,71,180);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 1},
      {"type": "way", "id": 3}
      """

  Scenario: A bounding box across longitude 180 returns the ways on both sides
    Regression guard. The query asks for all ways in a box. The box extends from
    latitude -18 to -16. It starts at longitude 178, runs east across longitude
    180 and ends at longitude -178. The server doesn't use the shortcut for such
    a box. It tests the geometry of each way instead.

    These ways are inside the box and must be returned:
    - Way 1 is west of longitude 180.
    - Way 2 is east of longitude 180.

    These ways are outside the box and must not be returned:
    - Way 3 is just west of the box.
    - Way 4 is just east of the box.
    - Way 5 is far away, at longitude 10.

    Given a base database with the elements
      """
      # Nodes of way 1
      n11 x179 y-17
      n12 x179.001 y-17.001
      # Nodes of way 2
      n21 x-179 y-17
      n22 x-179.001 y-17.001
      # Nodes of way 3
      n31 x177 y-17
      n32 x177.001 y-17.001
      # Nodes of way 4
      n41 x-177 y-17
      n42 x-177.001 y-17.001
      # Nodes of way 5
      n51 x10 y-17
      n52 x10.001 y-17.001

      w1 Nn11,n12
      w2 Nn21,n22
      w3 Nn31,n32
      w4 Nn41,n42
      w5 Nn51,n52
      """
    When osm3s_query runs the query
      """
      [out:json];
      way(-18,178,-16,-178);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 1},
      {"type": "way", "id": 2}
      """

  Scenario: A bounding box wider than half the globe returns the ways in it
    Regression guard. The query asks for all ways in a box. The box extends from
    latitude -18 to -16 and from longitude -100 to 100, so it is 200 degrees
    wide. The server doesn't use the shortcut for a box that is at least 180
    degrees wide. It tests the geometry of each way instead.

    These ways enter the box and must be returned:
    - Way 1 is near the middle of the box.
    - Way 2 is inside the box, near the west edge.
    - Way 3 crosses the east edge.

    These ways are outside the box and must not be returned:
    - Way 4 is east of the box, at longitude 179.
    - Way 5 is west of the box, at longitude -179.

    Given a base database with the elements
      """
      # Nodes of way 1
      n11 x10 y-17
      n12 x10.001 y-17.001
      # Nodes of way 2
      n21 x-95 y-17
      n22 x-95.001 y-17.001
      # Nodes of way 3
      n31 x99.99 y-17
      n32 x100.01 y-17
      # Nodes of way 4
      n41 x179 y-17
      n42 x179.001 y-17.001
      # Nodes of way 5
      n51 x-179 y-17
      n52 x-179.001 y-17.001

      w1 Nn11,n12
      w2 Nn21,n22
      w3 Nn31,n32
      w4 Nn41,n42
      w5 Nn51,n52
      """
    When osm3s_query runs the query
      """
      [out:json];
      way(-18,-100,-16,100);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 1},
      {"type": "way", "id": 2},
      {"type": "way", "id": 3}
      """

  Scenario: The bounding box setting returns tagged ways with full geometry
    Regression guard. The shortcut selects ways without loading their geometry,
    but this query prints the geometry. The server must still load it for the
    output.

    The query sets the bounding box in its first line instead of in a filter.
    The box extends from latitude 51.0 to 51.197 and from longitude 7.002 to
    7.2. The query asks for the ways in the box that have the highway key.

    These ways enter the box, have the key and must be returned:
    - Ways 1 and 2 are inside the box.
    - Way 3 crosses the east edge. Its geometry includes the node outside.

    These ways each fail one condition and must not be returned:
    - Way 4 is inside the box but lacks the highway key.
    - Way 5 has the key but is just east of the box.

    Given a base database with the elements
      """
      n11 x7.1 y51.1
      n12 x7.101 y51.101
      n21 x7.100 y51.100
      n22 x7.112 y51.110
      n31 x7.199 y51.1
      n32 x7.2015 y51.1
      n41 x7.102 y51.102
      n42 x7.103 y51.103
      n51 x7.201 y51.1
      n52 x7.202 y51.101
      w1 Thighway=residential Nn11,n12
      w2 Thighway=primary Nn21,n22
      w3 Thighway=service Nn31,n32
      w4 Tbuilding=yes Nn41,n42
      w5 Thighway=residential Nn51,n52
      """
    When osm3s_query runs the query
      """
      [out:json][bbox:51.0,7.002,51.197,7.2];
      way["highway"];
      out geom;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {
        "type": "way",
        "id": 1,
        "bounds": {
          "minlat": 51.1, "minlon": 7.1,
          "maxlat": 51.101, "maxlon": 7.101
        },
        "nodes": [11, 12],
        "geometry": [
          {"lat": 51.1, "lon": 7.1},
          {"lat": 51.101, "lon": 7.101}
        ],
        "tags": {"highway": "residential"}
      },
      {
        "type": "way",
        "id": 2,
        "bounds": {
          "minlat": 51.1, "minlon": 7.1,
          "maxlat": 51.11, "maxlon": 7.112
        },
        "nodes": [21, 22],
        "geometry": [
          {"lat": 51.1, "lon": 7.1},
          {"lat": 51.11, "lon": 7.112}
        ],
        "tags": {"highway": "primary"}
      },
      {
        "type": "way",
        "id": 3,
        "bounds": {
          "minlat": 51.1, "minlon": 7.199,
          "maxlat": 51.1, "maxlon": 7.2015
        },
        "nodes": [31, 32],
        "geometry": [
          {"lat": 51.1, "lon": 7.199},
          {"lat": 51.1, "lon": 7.2015}
        ],
        "tags": {"highway": "service"}
      }
      """

  Scenario: A way with a nonexistent node matches by its other nodes
    Bug fix. The query asks for all ways in a box. The box extends from latitude
    51.0 to 51.197 and from longitude 7.002 to 7.2. Before the fix, the server
    left out a way if one of its nodes was not in the database. With the
    shortcut, it returns the way if its block is inside the box.

    Both ways are inside the box and must be returned:
    - Way 1 refers to node 999, which doesn't exist. Its other nodes do.
    - Way 2 has all its nodes. It was also returned before the fix.

    The fix is partial. The shortcut applies only to a bounding box that
    contains the whole block, and only to the current version of a way. The
    server still leaves out way 1 in some cases. In this table, the large box is
    a box that contains the whole block of way 1:

    | Query for way 1                             | Before   | After    |
    | ------------------------------------------- | -------- | -------- |
    | Large box                                   | Left out | Returned |
    | Tight box around its nodes                  | Left out | Left out |
    | Polygon with the same area as the large box | Left out | Left out |
    | Search around one of its nodes              | Left out | Left out |
    | Large box, past date, way not edited since  | Left out | Returned |
    | Large box, past date, way edited since      | Left out | Left out |

    This scenario tests the large box without a date. A separate scenario tests
    the large box at a past date, for a way that was not edited since. The pull
    request doesn't change the result in the cases that are still left out, so
    they are not tested.

    Long ways are not affected. The database stores their geometry from the
    nodes that exist, so they were also returned before the fix.

    Given the grid using 0.001 degree spacing with the bottom left at 51.1 7.1
      | 21 | 22 |
      | 11 | 12 |
    And a base database with the elements
      """
      # Nodes of way 1
      n11
      n12
      # Nodes of way 2
      n21
      n22

      # Node 999 is missing on purpose.
      w1 Nn11,n12,n999
      w2 Nn21,n22
      """
    When osm3s_query runs the query
      """
      [out:json];
      way(51.0,7.002,51.197,7.2);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 1},
      {"type": "way", "id": 2}
      """

  Scenario: An unedited way with a nonexistent node matches at a past date
    Bug fix. The query asks for all ways that were in a box in June 2020. The
    box extends from latitude 51.0 to 51.197 and from longitude 7.002 to 7.2.
    Before the fix, the server left out a way if one of its nodes was not in the
    database.

    The shortcut applies only to the current version of a way. A way that was
    not edited since the date still has the same version, so the shortcut
    applies to it.

    Both ways are inside the box in June 2020 and must be returned:
    - Way 1 refers to node 999, which doesn't exist. The way was not edited
      since.
    - Way 2 has all its nodes. It was also returned before the fix, although it
      was edited in January 2021.

    The query asks for a past date, so the test data uses an attic database. It
    stores the old versions of the elements. The field v is the version, and t
    is the time from which it is valid.

    Given the grid using 0.001 degree spacing with the bottom left at 51.1 7.1
      | 21 | 22 |
      | 11 | 12 |
    And an attic database with the elements
      """
      # Nodes of way 1
      n11 v1 t2020-01-01T00:00:00Z
      n12 v1 t2020-01-01T00:00:00Z
      # Nodes of way 2
      n21 v1 t2020-01-01T00:00:00Z
      n22 v1 t2020-01-01T00:00:00Z

      # Node 999 is missing on purpose.
      w1 v1 t2020-01-01T00:00:00Z Nn11,n12,n999
      w2 v1 t2020-01-01T00:00:00Z Nn21,n22
      """
    And a change with the elements
      """
      w2 v2 t2021-01-01T00:00:00Z Tedited=yes Nn21,n22
      """
    When osm3s_query runs the query
      """
      [out:json][date:"2020-06-01T00:00:00Z"];
      way(51.0,7.002,51.197,7.2);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 1},
      {"type": "way", "id": 2}
      """
