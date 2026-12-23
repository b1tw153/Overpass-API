Feature: Ways in a bounding box
  A bounding box query returns the ways that enter the box. This includes
  ways that cross it without a node inside, and ways with a reference to a
  node that doesn't exist.
  Shows a bug fix for a way with a missing node, and guards against
  regressions for other ways.
  https://github.com/fossgis/Overpass-API/pull/22

  Scenario: A bbox returns exactly the ways that enter it
    Given a base database with the elements
      """
      n11 x7.1 y51.1
      n12 x7.101 y51.101
      n21 x7.100 y51.100
      n22 x7.112 y51.110
      n31 x7.06 y51.06
      n32 x7.11 y51.10
      n41 x7.199 y51.1
      n42 x7.2015 y51.1
      n51 x6.99 y51.1
      n52 x7.21 y51.1
      n61 x7.1 y50.998
      n62 x7.101 y50.999
      n71 x7.1 y51.198
      n72 x7.101 y51.199
      n81 x7.0 y51.1
      n82 x7.001 y51.101
      n91 x7.201 y51.1
      n92 x7.202 y51.101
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
    When I run the query with osm3s_query
      """
      [out:json];
      way(51.0,7.002,51.197,7.2);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "way", "id": 1},
      {"type": "way", "id": 2},
      {"type": "way", "id": 3},
      {"type": "way", "id": 4},
      {"type": "way", "id": 5}
      """

  Scenario: A bbox with negative coordinates returns the ways that enter it
    Given a base database with the elements
      """
      n11 x-70.7 y-33.5
      n12 x-70.701 y-33.501
      n21 x-70.700 y-33.500
      n22 x-70.712 y-33.512
      n31 x-70.74 y-33.54
      n32 x-70.69 y-33.50
      n41 x-70.601 y-33.5
      n42 x-70.5985 y-33.5
      n51 x-70.7 y-33.602
      n52 x-70.701 y-33.601
      n61 x-70.7 y-33.398
      n62 x-70.701 y-33.397
      n71 x-70.803 y-33.5
      n72 x-70.802 y-33.501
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
    When I run the query with osm3s_query
      """
      [out:json];
      way(-33.6,-70.8,-33.4,-70.6);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "way", "id": 1},
      {"type": "way", "id": 2},
      {"type": "way", "id": 3},
      {"type": "way", "id": 4}
      """

  Scenario: Very long ways near 180 degrees match only a bbox they enter
    Given a base database with the elements
      """
      n11 x172 y-20
      n12 x178 y40
      n21 x10 y10
      n22 x10.01 y10.01
      n31 x165 y-20
      n32 x178 y40
      w1 Nn11,n12
      w2 Nn21,n22
      w3 Nn31,n32
      """
    When I run the query with osm3s_query
      """
      [out:json];
      way(-38,0,71,170);
      out ids;
      way(-38,171,71,180);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "way", "id": 2},
      {"type": "way", "id": 3},
      {"type": "way", "id": 1},
      {"type": "way", "id": 3}
      """

  Scenario: The bbox setting returns tagged ways with their full geometry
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
    When I run the query with osm3s_query
      """
      [out:json][bbox:51.0,7.002,51.197,7.2];
      way["highway"];
      out geom;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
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
    Given a base database with the elements
      """
      n1 x7.1 y51.1
      n2 x7.101 y51.101
      n3 x7.102 y51.102
      n4 x7.103 y51.103
      w1 Nn1,n2,n999
      w2 Nn3,n4
      """
    When I run the query with osm3s_query
      """
      [out:json];
      way(51.0,7.002,51.197,7.2);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "way", "id": 1},
      {"type": "way", "id": 2}
      """
