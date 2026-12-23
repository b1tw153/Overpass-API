Feature: The around set filter and out count read sets without changing them
  The around filter can measure from the elements of a set. The out count
  statement counts the elements of a set. Both only read their input set.

  Before the pull request, both copied the whole set first. Now they read the
  original set, which saves time and memory. The risk is that a statement
  changes the set while it reads it, or that a set that was never written is
  handled incorrectly.

  All scenarios guard against a regression. The pull request is not meant to
  change any result.
  Reference: https://github.com/fossgis/Overpass-API/pull/11

  # In this data, 0.001 degree of latitude is about 111 m. The around filters
  # use a radius of 150 m, so one such step is inside and two are outside.
  # Node 2 is 111 m and node 3 is 222 m from node 1.
  # Way 10 connects nodes 11 and 12. Node 13 is 111 m from the middle of the
  # way but over 350 m from its end nodes. Node 14 is 333 m from the way.
  # Relation 100 has node 21 and way 20 as members. Node 24 is 111 m from node
  # 21, and node 25 is 111 m from the middle of way 20. Node 26 is 333 m from
  # node 21.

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
    The filter reads the default set, and the statement writes its result to
    the same set. The result must not feed back into the search. Node 3 is the
    near miss. It is within 150 m of node 2, which is a result, but not of node
    1, which is the input.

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
    The input set holds one element of each type, and the filter must measure
    from all of them. Nodes 13 and 25 match only by distance to the middle of a
    way. Nodes 3, 14 and 26 are too far away and must not be returned.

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
    The first around filter reads set a and writes to set b. Set a must still
    hold its three elements afterwards. The second one reads set a and writes
    to it as well. It must give the same 13 elements as the first.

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
    No statement writes the set "nothing", so its count must be zero and not an
    error. The default set is then counted twice and printed. Equal counts and
    a complete element list show that counting does not change the set.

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
    No statement writes the set "nothing", so there is nothing to measure from.
    The radius of 100 km covers all the data. If the filter used another set by
    mistake, the count would not be zero. The last statement shows that the
    default set still holds node 1.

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
