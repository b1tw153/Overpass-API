Feature: The touched filters select relations from a set and the database
  Covers https://github.com/fossgis/Overpass-API/pull/7.
  Shows a bug fix for the uid_touched and user_touched filters on a set of
  relations. Also guards against a regression for mixed sets and for
  relations read from the database. A filter matches an element when the
  user edited any of its versions.

  # Users are alice (1001), bob (1002) and carol (1003). Relation 10 was
  # touched by alice and bob, relation 11 by carol and relation 12 by alice.

  Background:
    Given a attic database with the elements
      """
      n1 v1 c1 t2020-01-01T00:00:00Z i1002 ubob x7.001 y51.001
      n2 v1 c2 t2020-01-01T00:00:00Z i1001 ualice x7.002 y51.002
      n3 v1 c3 t2020-01-01T00:00:00Z i1003 ucarol x7.003 y51.003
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

  Scenario: uid_touched on a set of relations keeps only the touched ones
    When I run the query with osm3s_query
      """
      [out:json];
      rel(id:10,11,12)->.r;
      rel.r(uid_touched:1001);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "relation", "id": 10},
      {"type": "relation", "id": 12}
      """

  Scenario: user_touched on a set of relations matches by user name
    When I run the query with osm3s_query
      """
      [out:json];
      rel(id:10,11,12);
      nwr._(user_touched:"bob");
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "relation", "id": 10}
      """

  Scenario: An unknown user matches no relation from a set
    When I run the query with osm3s_query
      """
      [out:json];
      rel(id:10,11,12);
      rel._(user_touched:"zz_nobody");
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      """

  Scenario: uid_touched filters a mixed set of nodes, ways and relations
    When I run the query with osm3s_query
      """
      [out:json];
      (node(id:1,2,3); way(id:30,31); rel(id:10,11,12););
      nwr._(uid_touched:1001);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "node", "id": 2},
      {"type": "way", "id": 30},
      {"type": "relation", "id": 10},
      {"type": "relation", "id": 12}
      """

  Scenario: uid_touched selects relations read from the database
    When I run the query with osm3s_query
      """
      [out:json];
      rel(uid_touched:1001);
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "relation", "id": 10},
      {"type": "relation", "id": 12}
      """
