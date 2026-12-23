Feature: The touched filters select the elements that a user edited
  A user touched an element if the user created or edited any version of it, not
  only the latest. Two filters select the elements that a user touched:
  - The uid_touched filter takes the id of the user.
  - The user_touched filter takes the name of the user.

  A filter can check the elements of a set. A set is a named variable that holds
  the elements that an earlier statement found. Before the pull request, these
  filters ignored relations when the set held relations but no nodes. Relations
  that the user never touched stayed in the result. The pull request makes the
  filters check the relations in every set.

  The first three scenarios show the bug fix, with a set of only relations. The
  last two guard against a regression in cases that already worked.
  Reference: https://github.com/fossgis/Overpass-API/pull/7

  The filters need the old versions of the elements. An attic database stores
  them, together with the user who made each version.

  Scenario: The uid_touched filter keeps only the touched relations of a set
    Bug fix. The first statement of the query stores relations 10, 11 and 12 in
    set r. The second one keeps the relations in set r that user 1001 touched.
    This is the id of alice.

    These relations must be returned:
    - Relation 10 was created by alice, although bob made the latest edit.
    - Relation 12 was created by alice.

    This relation must not be returned:
    - Relation 11 was touched only by carol.

    Given an attic database with the elements
      """
      n1 v1 c1 t2020-01-01T00:00:00Z i1002 ubob x7.001 y51.001
      r10 v1 c2 t2020-01-01T00:00:00Z i1001 ualice Ttype=test Mn1@
      r11 v1 c3 t2020-01-01T00:00:00Z i1003 ucarol Ttype=test Mn1@
      r12 v1 c2 t2020-01-01T00:00:00Z i1001 ualice Ttype=test Mn1@
      """
    And a change with the elements
      """
      r10 v2 c4 t2021-01-01T00:00:00Z i1002 ubob Ttype=test,edited=yes Mn1@
      """
    When osm3s_query runs the query
      """
      [out:json];
      rel(id:10,11,12)->.r;
      rel.r(uid_touched:1001);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "relation", "id": 10},
      {"type": "relation", "id": 12}
      """

  Scenario: The user_touched filter keeps only the touched relations of a set
    Bug fix. This query selects the user by name instead of by id. The first
    statement stores relations 10, 11 and 12 in the default set, which is
    written "_". The second one keeps the elements in this set that bob touched.
    It uses nwr, which accepts nodes, ways and relations.

    This relation must be returned:
    - Relation 10 was edited by bob in 2021.

    These relations must not be returned:
    - Relation 11 was touched only by carol.
    - Relation 12 was touched only by alice.

    Given an attic database with the elements
      """
      n1 v1 c1 t2020-01-01T00:00:00Z i1002 ubob x7.001 y51.001
      r10 v1 c2 t2020-01-01T00:00:00Z i1001 ualice Ttype=test Mn1@
      r11 v1 c3 t2020-01-01T00:00:00Z i1003 ucarol Ttype=test Mn1@
      r12 v1 c2 t2020-01-01T00:00:00Z i1001 ualice Ttype=test Mn1@
      """
    And a change with the elements
      """
      r10 v2 c4 t2021-01-01T00:00:00Z i1002 ubob Ttype=test,edited=yes Mn1@
      """
    When osm3s_query runs the query
      """
      [out:json];
      rel(id:10,11,12);
      nwr._(user_touched:"bob");
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "relation", "id": 10}
      """

  Scenario: The user_touched filter keeps no relation for an unknown user
    Bug fix. No user in the data has the name "zz_nobody". Nobody with this name
    touched relation 10, 11 or 12, so the result must be empty. The unknown name
    must not cause an error.

    Given an attic database with the elements
      """
      n1 v1 c1 t2020-01-01T00:00:00Z i1002 ubob x7.001 y51.001
      r10 v1 c2 t2020-01-01T00:00:00Z i1001 ualice Ttype=test Mn1@
      r11 v1 c3 t2020-01-01T00:00:00Z i1003 ucarol Ttype=test Mn1@
      r12 v1 c2 t2020-01-01T00:00:00Z i1001 ualice Ttype=test Mn1@
      """
    When osm3s_query runs the query
      """
      [out:json];
      rel(id:10,11,12);
      rel._(user_touched:"zz_nobody");
      out ids;
      """
    Then the query completes without errors
    And the JSON output contains no elements

  Scenario: The uid_touched filter checks nodes, ways and relations in one set
    Regression guard. The set holds nodes as well as relations, so the bug did
    not occur here. The query keeps the elements that user 1001 touched. This is
    the id of alice.

    These elements were created by alice and must be returned:
    - Node 2, way 30 and relations 10 and 12.

    These elements were never touched by alice and must not be returned:
    - Node 1 was created by bob.
    - Node 3, way 31 and relation 11 were created by carol.

    Given the grid using 0.001 degree spacing with the bottom left at 51.001 7.001
      | 1 | 2 | 3 |
    And an attic database with the elements
      """
      n1 v1 c1 t2020-01-01T00:00:00Z i1002 ubob
      n2 v1 c2 t2020-01-01T00:00:00Z i1001 ualice
      n3 v1 c3 t2020-01-01T00:00:00Z i1003 ucarol
      w30 v1 c2 t2020-01-01T00:00:00Z i1001 ualice Thighway=path Nn1,n3
      w31 v1 c3 t2020-01-01T00:00:00Z i1003 ucarol Thighway=path Nn1,n3
      r10 v1 c2 t2020-01-01T00:00:00Z i1001 ualice Ttype=test Mn1@
      r11 v1 c3 t2020-01-01T00:00:00Z i1003 ucarol Ttype=test Mn1@
      r12 v1 c2 t2020-01-01T00:00:00Z i1001 ualice Ttype=test Mw31@
      """
    And a change with the elements
      """
      r10 v2 c4 t2021-01-01T00:00:00Z i1002 ubob Ttype=test,edited=yes Mn1@
      """
    When osm3s_query runs the query
      """
      [out:json];
      (
        node(id:1,2,3);
        way(id:30,31);
        rel(id:10,11,12);
      );
      nwr._(uid_touched:1001);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 2},
      {"type": "way", "id": 30},
      {"type": "relation", "id": 10},
      {"type": "relation", "id": 12}
      """

  Scenario: The uid_touched filter finds touched relations without an input set
    Regression guard. This query names no set. The server searches the whole
    database for the relations that user 1001 touched. This is the id of alice.
    This search already worked before the pull request.

    These relations must be returned:
    - Relation 10 was created by alice, although bob made the latest edit.
    - Relation 12 was created by alice.

    This relation must not be returned:
    - Relation 11 was touched only by carol.

    Given an attic database with the elements
      """
      n1 v1 c1 t2020-01-01T00:00:00Z i1002 ubob x7.001 y51.001
      r10 v1 c2 t2020-01-01T00:00:00Z i1001 ualice Ttype=test Mn1@
      r11 v1 c3 t2020-01-01T00:00:00Z i1003 ucarol Ttype=test Mn1@
      r12 v1 c2 t2020-01-01T00:00:00Z i1001 ualice Ttype=test Mn1@
      """
    And a change with the elements
      """
      r10 v2 c4 t2021-01-01T00:00:00Z i1002 ubob Ttype=test,edited=yes Mn1@
      """
    When osm3s_query runs the query
      """
      [out:json];
      rel(uid_touched:1001);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "relation", "id": 10},
      {"type": "relation", "id": 12}
      """
