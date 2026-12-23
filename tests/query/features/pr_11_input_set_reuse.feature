Feature: The around filter and out count read sets without changing them
  A set is a variable that holds the elements that a statement found. Two
  statements in this feature read a set:
  - The around filter selects the elements within a radius of the elements in
    the set.
  - The "out count" statement prints the number of elements in the set.

  Before the pull request, both copied the whole set first. Now they read the
  original set, which saves time and memory. The risk is that a statement
  changes the set while it reads it, or that a set that was never written is
  handled incorrectly.

  All scenarios guard against a regression. The pull request is not meant to
  change any result.
  Reference: https://github.com/fossgis/Overpass-API/pull/11

  In the queries, "->.a" stores a result in set a and ".a" reads set a. A
  statement that names no set uses the default set. In "around:150", the number
  is the radius in meters.

  Scenario: The around filter measures from nodes, ways and relations
    The input set holds node 1, way 10 and relation 100. The filter must measure
    from all of them. The radius is 150 m.

    These elements are in the input set or belong to it. Their distance is zero,
    so they must be returned:
    - Node 1.
    - Way 10 and its nodes 11 and 12.
    - Relation 100 and its members, node 21 and way 20.
    - Nodes 22 and 23, which are the nodes of way 20.

    These elements are 111 m from the input and must be returned:
    - Node 2 is near node 1.
    - Node 13 is near the middle of way 10, but over 240 m from its nodes.
    - Node 24 is near node 21.
    - Node 25 is near the middle of way 20, but over 240 m from its nodes.

    These elements are too far from the input and must not be returned:
    - Node 3 is 222 m from node 1.
    - Node 14 is 333 m from way 10.
    - Node 26 is 333 m from node 21.

    Given the grid using 0.001 degree spacing with the bottom left at 50.0 7.0
      |    |   |   |    |   |   |    |   |   | 26 |
      |    |   |   | 25 |   |   |    |   |   |    |
      | 22 |   |   |    |   |   | 23 |   |   | 24 |
      |    |   |   |    |   |   |    |   |   | 21 |
      |    |   |   |    |   |   |    |   |   |    |
      |    |   |   | 14 |   |   |    |   |   |    |
      |    |   |   |    |   |   |    |   |   | 3  |
      |    |   |   | 13 |   |   |    |   |   | 2  |
      | 11 |   |   |    |   |   | 12 |   |   | 1  |
    And a base database with the elements
      """
      # Node 1 and the nodes near it
      n1
      n2
      n3

      # The nodes of way 10 and the nodes near it
      n11
      n12
      n13
      n14

      # The nodes of relation 100 and the nodes near it
      n21
      n22
      n23
      n24
      n25
      n26

      w10 Nn11,n12
      w20 Nn22,n23

      r100 Mn21@,w20@
      """
    When osm3s_query runs the query
      """
      [out:json];
      (
        node(1);
        way(10);
        rel(100);
      );
      nwr(around:150);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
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

  Scenario: The around filter does not search again from the nodes it found
    The first statement stores node 1 in the default set. The second one reads
    the default set and writes its result to the same set. The new result must
    not become part of the input. The radius is 150 m.

    These nodes must be returned:
    - Node 1 is the input.
    - Node 2 is 111 m from node 1.

    This node must not be returned:
    - Node 3 is 222 m from node 1. It is only 111 m from node 2, so a search
      that continued from node 2 would find it.

    Given the grid using 0.001 degree spacing with the bottom left at 50.0 7.0
      | 3 |
      | 2 |
      | 1 |
    And a base database with the elements
      """
      n1
      n2
      n3
      """
    When osm3s_query runs the query
      """
      [out:json];
      node(1);
      node(around:150);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 1},
      {"type": "node", "id": 2}
      """

  Scenario: The around filter leaves its input set unchanged
    The query stores node 1, way 10 and relation 100 in set a. The around filter
    reads set a and writes its result to set b. The query then prints set a. It
    must still hold only the three original elements.

    Nodes 2 and 24 are within the radius of 150 m, so set b holds more elements
    than set a. They would appear in the output if the filter changed set a.

    Given the grid using 0.001 degree spacing with the bottom left at 50.0 7.0
      | 2 |   |   |    |   |    |   |   | 24 |
      | 1 |   |   | 11 |   | 12 |   |   | 21 |
    And a base database with the elements
      """
      # Node 1 and a node 111 m from it
      n1
      n2

      # The nodes of way 10
      n11
      n12

      # The member of relation 100 and a node 111 m from it
      n21
      n24

      w10 Nn11,n12

      r100 Mn21@
      """
    When osm3s_query runs the query
      """
      [out:json];
      (
        node(1);
        way(10);
        rel(100);
      )->.a;
      nwr(around.a:150)->.b;
      .a out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 1},
      {"type": "way", "id": 10},
      {"type": "relation", "id": 100}
      """

  Scenario: The around filter can write its result to its input set
    The query stores node 1, way 10 and relation 100 in set a. The around filter
    reads set a and writes its result to set a as well. Set a must then hold the
    complete result. The radius is 150 m.

    These elements must be in the result:
    - Node 1, way 10 and relation 100 are the input.
    - Nodes 11 and 12 are the nodes of way 10.
    - Node 21 is the member of relation 100.
    - Node 2 is 111 m from node 1.
    - Node 24 is 111 m from node 21.

    Given the grid using 0.001 degree spacing with the bottom left at 50.0 7.0
      | 2 |   |   |    |   |    |   |   | 24 |
      | 1 |   |   | 11 |   | 12 |   |   | 21 |
    And a base database with the elements
      """
      # Node 1 and a node 111 m from it
      n1
      n2

      # The nodes of way 10
      n11
      n12

      # The member of relation 100 and a node 111 m from it
      n21
      n24

      w10 Nn11,n12

      r100 Mn21@
      """
    When osm3s_query runs the query
      """
      [out:json];
      (
        node(1);
        way(10);
        rel(100);
      )->.a;
      nwr(around.a:150)->.a;
      .a out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 1},
      {"type": "node", "id": 2},
      {"type": "node", "id": 11},
      {"type": "node", "id": 12},
      {"type": "node", "id": 21},
      {"type": "node", "id": 24},
      {"type": "way", "id": 10},
      {"type": "relation", "id": 100}
      """

  Scenario: The around filter selects nothing near a set that was never written
    No statement writes the set "nothing", so there is nothing to measure from.
    The query stores the result of the around filter in set b and prints the
    number of elements in it. All counts must be zero.

    The query also stores node 1 in the default set. The radius of 100 km covers
    all the data. If the filter read the default set by mistake, it would find
    nodes 1 and 2, and the count would not be zero.

    Given the grid using 0.001 degree spacing with the bottom left at 50.0 7.0
      | 2 |
      | 1 |
    And a base database with the elements
      """
      n1
      n2
      """
    When osm3s_query runs the query
      """
      [out:json];
      node(1);
      nwr(around.nothing:100000)->.b;
      .b out count;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {
        "type": "count",
        "id": 0,
        "tags": {"nodes": "0", "ways": "0", "relations": "0", "total": "0"}
      }
      """

  Scenario: The out count statement leaves the counted set unchanged
    The query stores two nodes, a way and a relation in the default set. It
    counts the set twice and then prints it. Both counts must be the same, and
    the set must still hold all four elements. This shows that counting does not
    change the set.

    Given the grid using 0.001 degree spacing with the bottom left at 50.0 7.0
      | 2 |
      | 1 |
    And a base database with the elements
      """
      n1
      n2
      w10 Nn1,n2
      r100 Mn1@
      """
    When osm3s_query runs the query
      """
      [out:json];
      (
        node(id:1,2);
        way(10);
        rel(100);
      );
      out count;
      out count;
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {
        "type": "count",
        "id": 0,
        "tags": {"nodes": "2", "ways": "1", "relations": "1", "total": "4"}
      },
      {
        "type": "count",
        "id": 0,
        "tags": {"nodes": "2", "ways": "1", "relations": "1", "total": "4"}
      },
      {"type": "node", "id": 1},
      {"type": "node", "id": 2},
      {"type": "way", "id": 10},
      {"type": "relation", "id": 100}
      """

  Scenario: The out count statement reports zero for a set never written
    No statement writes the set "nothing". Its counts must be zero, and the
    query must not report an error. The database holds a node, so a count of
    zero shows that the statement doesn't count the wrong elements.

    Given a base database with the elements
      """
      n1 x7.000 y50.000
      """
    When osm3s_query runs the query
      """
      [out:json];
      node(1);
      .nothing out count;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {
        "type": "count",
        "id": 0,
        "tags": {"nodes": "0", "ways": "0", "relations": "0", "total": "0"}
      }
      """
