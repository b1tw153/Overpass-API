Feature: The around set filter and out count read sets without changing them
  Covers https://github.com/fossgis/Overpass-API/pull/11.
  Guards against a regression. These results must not change.

  Background:
    Given a base database with the elements
      """
      n1 v1 x7.000 y50.000
      n2 v1 x7.000 y50.001
      n3 v1 x7.000 y50.002
      n11 v1 x7.000 y50.100
      n12 v1 x7.010 y50.100
      n13 v1 x7.005 y50.101
      n14 v1 x7.005 y50.103
      n21 v1 x7.000 y50.200
      n22 v1 x7.020 y50.200
      n23 v1 x7.030 y50.200
      n24 v1 x7.000 y50.201
      n25 v1 x7.025 y50.201
      n26 v1 x7.000 y50.203
      w10 v1 Nn11,n12
      w20 v1 Nn22,n23
      r100 v1 Mn21@,w20@
      """

  Scenario: around into its own input set does not chain
    When I run the query with osm3s_query
      """
      [out:json];
      node(1);
      node(around:150);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "node", "id": 1},
      {"type": "node", "id": 2}
      """

  Scenario: around measures from node, way and relation inputs
    When I run the query with osm3s_query
      """
      [out:json];
      (node(1); way(10); rel(100););
      nwr(around:150);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "node", "id": 1},
      {"type": "node", "id": 2},
      {"type": "node", "id": 11},
      {"type": "node", "id": 12},
      {"type": "node", "id": 13},
      {"type": "node", "id": 21},
      {"type": "node", "id": 22},
      {"type": "node", "id": 23},
      {"type": "node", "id": 24},
      {"type": "node", "id": 25},
      {"type": "way", "id": 10},
      {"type": "way", "id": 20},
      {"type": "relation", "id": 100}
      """

  Scenario: around leaves its input set unchanged
    When I run the query with osm3s_query
      """
      [out:json];
      (node(1); way(10); rel(100);)->.a;
      nwr(around.a:150)->.b;
      .a out ids;
      .a out count;
      .b out count;
      nwr(around.a:150)->.a;
      .a out count;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "node", "id": 1},
      {"type": "way", "id": 10},
      {"type": "relation", "id": 100},
      {"type": "count", "id": 0, "tags":
        {"nodes": "1", "ways": "1", "relations": "1", "total": "3"}},
      {"type": "count", "id": 0, "tags":
        {"nodes": "10", "ways": "2", "relations": "1", "total": "13"}},
      {"type": "count", "id": 0, "tags":
        {"nodes": "10", "ways": "2", "relations": "1", "total": "13"}}
      """

  Scenario: out count counts a set and leaves it unchanged
    When I run the query with osm3s_query
      """
      [out:json];
      .nothing out count;
      (node(1); node(2); way(10); rel(100););
      out count;
      out count;
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "count", "id": 0, "tags":
        {"nodes": "0", "ways": "0", "relations": "0", "total": "0"}},
      {"type": "count", "id": 0, "tags":
        {"nodes": "2", "ways": "1", "relations": "1", "total": "4"}},
      {"type": "count", "id": 0, "tags":
        {"nodes": "2", "ways": "1", "relations": "1", "total": "4"}},
      {"type": "node", "id": 1},
      {"type": "node", "id": 2},
      {"type": "way", "id": 10},
      {"type": "relation", "id": 100}
      """

  Scenario: around on a set that was never written selects nothing
    When I run the query with osm3s_query
      """
      [out:json];
      node(1);
      nwr(around.nothing:100000)->.b;
      .b out count;
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "count", "id": 0, "tags":
        {"nodes": "0", "ways": "0", "relations": "0", "total": "0"}},
      {"type": "node", "id": 1}
      """
