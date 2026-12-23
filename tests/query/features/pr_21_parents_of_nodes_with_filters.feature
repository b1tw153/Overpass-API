Feature: Parent searches with a tag filter select direct parents of nodes
  The direct parents of a node are the ways and relations that have the node as
  a member. A relation that contains only a way with the node is not a direct
  parent.

  A query finds the direct parents with the "bn" filter. It takes the nodes from
  a set, which holds the result of an earlier statement. The wr(bn) statement
  selects ways and relations, way(bn) selects only ways and rel(bn) selects only
  relations. A tag filter after the statement keeps only the parents with a
  matching tag.

  Before the pull request, wr(bn) did not work together with another filter.
  Depending on the filter, the query failed with an error, returned nothing or
  returned wrong relations. The pull request makes the combination work.

  The four wr(bn) scenarios show the bug fix. The scenario with way(bn) and
  rel(bn) guards against a regression.
  Reference: https://github.com/fossgis/Overpass-API/pull/21

  Scenario: A key filter returns the direct parents that have the key
    Bug fix. The query stores nodes 1 and 2 in set s and searches for their
    direct parents. The filter accepts any value of the highway key. Before the
    fix, a filter for a key without a value failed with the error "Filters too
    weak in query statement".

    These elements are direct parents with the key and must be returned:
    - Way 101 contains node 1.
    - Relation 201 contains node 2.

    These elements each fail one condition and must not be returned:
    - Way 102 and relation 202 are direct parents but lack the highway key.
    - Way 103 and relation 203 have the key but contain neither node 1 nor node
      2.
    - Relation 204 has the key but contains only way 101, not node 1 or node 2.

    Given the grid using 0.001 degree spacing with the bottom left at 51.0 7.0
      | 1 | 2 | 3 | 4 |
    And a base database with the elements
      """
      n1
      n2
      n3
      n4

      w101 Thighway=residential Nn1,n3
      w102 Tbuilding=yes Nn2,n3
      w103 Thighway=residential Nn3,n4

      r201 Thighway=bus_stop Mn2@
      r202 Ttype=route Mn1@
      r203 Thighway=bus_stop Mn4@
      r204 Thighway=residential Mw101@
      """
    When osm3s_query runs the query
      """
      [out:xml];
      node(id:1,2)->.s;
      wr(bn.s)["highway"];
      out ids;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
      """
      <way id="101"/>
      <relation id="201"/>
      """

  Scenario: A value filter returns only the direct parents with that value
    Bug fix. The query searches for the direct parents of node 1. The filter
    accepts only the value A of the ref key. Before the fix, a filter for a key
    and value returned nothing, without an error.

    These elements are direct parents with the value and must be returned:
    - Way 101 and relation 201 contain node 1.

    These elements each fail one condition and must not be returned:
    - Way 102 and relation 202 are direct parents but have the value B.
    - Way 103 and relation 203 have the value A but don't contain node 1.
    - Relation 204 has the value A but contains only way 101, not node 1.

    Given the grid using 0.001 degree spacing with the bottom left at 51.0 7.0
      | 1 | 2 | 3 |
    And a base database with the elements
      """
      n1
      n2
      n3

      w101 Tref=A Nn1,n2
      w102 Tref=B Nn1,n3
      w103 Tref=A Nn2,n3

      r201 Tref=A Mn1@
      r202 Tref=B Mn1@
      r203 Tref=A Mn2@
      r204 Tref=A Mw101@
      """
    When osm3s_query runs the query
      """
      [out:xml];
      node(1);
      wr(bn)["ref"="A"];
      out ids;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
      """
      <way id="101"/>
      <relation id="201"/>
      """

  Scenario: Parents that span a large area are found from one of their nodes
    Bug fix. The query searches for the direct parents of node 1 with the value
    A of the ref key. Before the fix, this query returned nothing.

    The server stores large elements apart from small ones. It works out from
    the position of node 1 where the parents can be stored. It must look in the
    places for large elements as well as for small ones.

    These elements contain node 1 and must be returned:
    - Way 101 spans several degrees.
    - Way 102 is short.
    - Relation 201 has members on two continents.

    These elements are large but don't contain node 1:
    - Way 103 connects the two distant nodes 2 and 3.
    - Relation 202 contains the same two nodes.

    Given a base database with the elements
      """
      n1 x7.000 y51.0
      n2 x20.0 y58.0
      n3 x151.0 y-33.0
      n4 x7.001 y51.0

      w101 Tref=A Nn1,n2
      w102 Tref=A Nn1,n4
      w103 Tref=A Nn2,n3

      r201 Tref=A Mn1@,n3@
      r202 Tref=A Mn2@,n3@
      """
    When osm3s_query runs the query
      """
      [out:xml];
      node(1);
      wr(bn)["ref"="A"];
      out ids;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
      """
      <way id="101"/>
      <way id="102"/>
      <relation id="201"/>
      """

  Scenario: A past date uses the memberships and node positions of that date
    Bug fix. The query asks for the middle of 2020, and all changes are from the
    start of 2021. It searches for the direct parents of nodes 1 and 2. It must
    find the parents that these nodes had in 2020, starting from the positions
    that the nodes had then.

    These elements contain node 1 or node 2 in 2020 and must be returned:
    - Way 101 contains node 1 and loses it in 2021.
    - Way 103 contains node 2, which moves far away in 2021.
    - Relation 201 contains node 1 and never changes.
    - Relation 203 contains node 1 and loses it in 2021.

    These elements contain neither node in 2020 and must not be returned:
    - Way 102 gains node 1 in 2021.
    - Relation 202 gets a new tag in 2021 but never contains node 1 or node 2.
    - Relation 204 gains node 1 in 2021.

    Before the fix, this query returned no ways and the wrong relations.
    Relation 201 was missing, and relation 204 was returned.

    The query needs the old memberships and positions, so the test data uses an
    attic database. It stores the old versions of the elements.

    Given the grid using 0.001 degree spacing with the bottom left at 51.0 7.0
      | 1 | 2 | 3 | 4 | 5 |
    And an attic database with the elements
      """
      n1 v1 t2020-01-01T00:00:00Z
      n2 v1 t2020-01-01T00:00:00Z
      n3 v1 t2020-01-01T00:00:00Z
      n4 v1 t2020-01-01T00:00:00Z
      n5 v1 t2020-01-01T00:00:00Z

      w101 v1 t2020-01-01T00:00:00Z Tref=A Nn1,n3
      w102 v1 t2020-01-01T00:00:00Z Tref=A Nn3,n4
      w103 v1 t2020-01-01T00:00:00Z Tref=A Nn2,n5

      r201 v1 t2020-01-01T00:00:00Z Tref=A Mn1@
      r202 v1 t2020-01-01T00:00:00Z Tref=A Mn4@
      r203 v1 t2020-01-01T00:00:00Z Tref=A Mn1@
      r204 v1 t2020-01-01T00:00:00Z Tref=A Mn4@
      """
    And the grid with the bottom left at 10.0 100.0
      | 2 |
    And a change with the elements
      """
      n2 v2 t2021-01-01T00:00:00Z

      w101 v2 t2021-01-01T00:00:00Z Tref=A Nn3,n4
      w102 v2 t2021-01-01T00:00:00Z Tref=A Nn1,n3

      r202 v2 t2021-01-01T00:00:00Z Tref=A,name=B Mn4@
      r203 v2 t2021-01-01T00:00:00Z Tref=A Mn4@
      r204 v2 t2021-01-01T00:00:00Z Tref=A Mn1@
      """
    When osm3s_query runs the query
      """
      [out:xml][date:"2020-06-01T00:00:00Z"];
      node(id:1,2);
      wr(bn)["ref"="A"];
      out ids;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
      """
      <way id="101"/>
      <way id="103"/>
      <relation id="201"/>
      <relation id="203"/>
      """

  Scenario: Separate searches for ways and relations return the direct parents
    Regression guard. The query stores nodes 1 and 2 in set s. It searches for
    their parent ways with way(bn) and for their parent relations with rel(bn).
    The filter accepts any value of the highway key. These statements already
    worked with a filter. They share code with wr(bn), so the fix must not break
    them.

    These elements are direct parents with the key and must be returned:
    - Way 101 contains node 1.
    - Relation 201 contains node 2.

    These elements each fail one condition and must not be returned:
    - Way 102 and relation 202 are direct parents but lack the highway key.
    - Way 103 and relation 203 have the key but contain neither node 1 nor node
      2.
    - Relation 204 has the key but contains only way 101, not node 1 or node 2.

    Given the grid using 0.001 degree spacing with the bottom left at 51.0 7.0
      | 1 | 2 | 3 | 4 |
    And a base database with the elements
      """
      n1
      n2
      n3
      n4

      w101 Thighway=residential Nn1,n3
      w102 Tbuilding=yes Nn2,n3
      w103 Thighway=residential Nn3,n4

      r201 Thighway=bus_stop Mn2@
      r202 Ttype=route Mn1@
      r203 Thighway=bus_stop Mn4@
      r204 Thighway=residential Mw101@
      """
    When osm3s_query runs the query
      """
      [out:xml];
      node(id:1,2)->.s;
      (
        way(bn.s)["highway"];
        rel(bn.s)["highway"];
      );
      out ids;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
      """
      <way id="101"/>
      <relation id="201"/>
      """
