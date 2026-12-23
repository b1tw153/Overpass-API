Feature: The touched filters select relations from a set and the database
  The uid_touched and user_touched filters keep an element if the given user
  edited any version of it, not only the latest. They select the user by id or
  by name.

  Before the pull request, these filters ignored relations when the input set
  held relations but no nodes. Relations that the user never touched stayed in
  the result. The pull request makes the filters check the relations in every
  set.

  The first three scenarios show the bug fix, with a set of only relations. The
  last two guard against a regression in cases that already worked.
  Reference: https://github.com/fossgis/Overpass-API/pull/7

  # The users are alice (1001), bob (1002) and carol (1003).
  # Relation 10: version 1 by alice, version 2 by bob. Both touched it.
  # Relation 11: touched only by carol.
  # Relation 12: touched only by alice.
  # The filters need the edit history, so this is an attic database.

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
    Bug fix. The filter asks for alice. Relation 10 matches through its older
    version, although bob made the latest edit. Relation 11 must not be
    returned, because alice never touched it.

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
    Bug fix. This is the same condition with a user name instead of a user id.
    The filter reads the default set through an nwr statement. Bob touched only
    relation 10, so relations 11 and 12 must not be returned.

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
    Bug fix. No user in the data has this name. The result must be empty, and
    the unknown name must not cause an error.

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
    Regression guard. The set also holds nodes, so the bug did not occur here.
    Each type has elements that alice never touched. These are nodes 1 and 3,
    way 31 and relation 11. The filter must remove all of them.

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
    Regression guard. Without an input set, the server looks up the relations
    that alice touched directly. This path was already correct. It must give
    the same result as the filter on a set.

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
