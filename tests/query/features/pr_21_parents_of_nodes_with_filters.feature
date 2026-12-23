Feature: wr(bn) with a tag filter selects the direct parents of the input nodes
  The wr(bn) statement selects the ways and relations that have an input node
  as a direct member. These are the direct parents of the node. A tag filter
  keeps only the parents with a matching tag. A relation that contains only a
  way with the node is not a direct parent.

  Before the pull request, wr(bn) did not work together with another filter.
  Depending on the filter, the query failed with an error, returned nothing or
  returned wrong relations. The pull request makes the combination work.

  The four wr(bn) scenarios show the bug fix. The scenario with way(bn) and
  rel(bn) guards against a regression.
  Reference: https://github.com/fossgis/Overpass-API/pull/21

  Scenario: A key filter returns the direct parents that have the key
    Bug fix. Before the fix, a filter for a key without a value failed with the
    error "Filters too weak in query statement".

    The input is nodes 1 and 2. The filter accepts any value of the highway key.

    These elements are direct parents with the key and must be returned:
    - Way 1 contains node 1.
    - Relation 1 contains node 2.

    These elements each fail one condition and must not be returned:
    - Way 2 and relation 2 are direct parents but lack the highway key.
    - Way 3 and relation 3 have the key but contain neither input node.
    - Relation 4 has the key but contains only way 1, not an input node.

    Given a base database with the elements
      """
      n1 v1 x7.000 y51.0
      n2 v1 x7.001 y51.0
      n3 v1 x7.002 y51.0
      n4 v1 x7.003 y51.0
      w1 v1 Thighway=residential Nn1,n3
      w2 v1 Tbuilding=yes Nn2,n3
      w3 v1 Thighway=residential Nn3,n4
      r1 v1 Thighway=bus_stop Mn2@
      r2 v1 Ttype=route Mn1@
      r3 v1 Thighway=bus_stop Mn4@
      r4 v1 Thighway=residential Mw1@
      """
    When I run the query with osm3s_query
      """
      [out:xml];
      node(id:1,2)->.s;
      wr(bn.s)["highway"];
      out ids;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <way id="1"/>
      <relation id="1"/>
      """

  Scenario: A value filter returns only the matching direct parents
    Bug fix. Before the fix, a filter for a key and value returned nothing,
    without an error.

    The input is node 1. The filter accepts only the value A of the ref key.

    These elements are direct parents with the value and must be returned:
    - Way 1 and relation 1 contain node 1.

    These elements each fail one condition and must not be returned:
    - Way 2 and relation 2 are direct parents but have the value B.
    - Way 3 and relation 3 have the value A but don't contain node 1.
    - Relation 4 has the value A but contains only way 1, not node 1.

    Given a base database with the elements
      """
      n1 v1 x7.000 y51.0
      n2 v1 x7.001 y51.0
      n3 v1 x7.002 y51.0
      w1 v1 Tref=A Nn1,n2
      w2 v1 Tref=B Nn1,n3
      w3 v1 Tref=A Nn2,n3
      r1 v1 Tref=A Mn1@
      r2 v1 Tref=B Mn1@
      r3 v1 Tref=A Mn2@
      r4 v1 Tref=A Mw1@
      """
    When I run the query with osm3s_query
      """
      [out:xml];
      node(1);
      wr(bn)["ref"="A"];
      out ids;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <way id="1"/>
      <relation id="1"/>
      """

  Scenario: Parents that span a large area are found from one of their nodes
    Bug fix. Before the fix, this query returned nothing.

    The server stores large elements apart from small ones. It works out from
    the position of the input node where its parents can be stored. It must look
    in the places for large elements as well as for small ones. The input is
    node 1.

    These elements contain node 1 and must be returned:
    - Way 1 spans several degrees.
    - Way 2 is short.
    - Relation 1 has members on two continents.

    These elements are large but don't contain node 1:
    - Way 3 connects the two distant nodes 2 and 3.
    - Relation 2 contains the same two nodes.

    Given a base database with the elements
      """
      n1 v1 x7.000 y51.0
      n2 v1 x20.0 y58.0
      n3 v1 x151.0 y-33.0
      n4 v1 x7.001 y51.0
      w1 v1 Tref=A Nn1,n2
      w2 v1 Tref=A Nn1,n4
      w3 v1 Tref=A Nn2,n3
      r1 v1 Tref=A Mn1@,n3@
      r2 v1 Tref=A Mn2@,n3@
      """
    When I run the query with osm3s_query
      """
      [out:xml];
      node(1);
      wr(bn)["ref"="A"];
      out ids;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <way id="1"/>
      <way id="2"/>
      <relation id="1"/>
      """

  Scenario: A past date uses the memberships and node positions of that date
    Bug fix. Before the fix, this query returned no ways and the wrong
    relations. Relation 1 was missing, and relation 4 was returned.

    The query asks for the middle of 2020, and all changes are from the start of
    2021. The input is nodes 1 and 2. The query must find the parents that these
    nodes had in 2020, starting from the positions that the nodes had then.

    These elements contain an input node in 2020 and must be returned:
    - Way 1 contains node 1 and loses it in 2021.
    - Way 3 contains node 2, which moves far away in 2021.
    - Relation 1 contains node 1 and never changes.
    - Relation 3 contains node 1 and loses it in 2021.

    These elements contain no input node in 2020 and must not be returned:
    - Way 2 gains node 1 in 2021.
    - Relation 2 gets a new tag in 2021 but never contains an input node.
    - Relation 4 gains node 1 in 2021.

    Given a attic database with the elements
      """
      n1 v1 t2020-01-01T00:00:00Z x7.000 y51.0
      n2 v1 t2020-01-01T00:00:00Z x7.001 y51.0
      n3 v1 t2020-01-01T00:00:00Z x7.002 y51.0
      n4 v1 t2020-01-01T00:00:00Z x7.003 y51.0
      n5 v1 t2020-01-01T00:00:00Z x7.004 y51.0
      w1 v1 t2020-01-01T00:00:00Z Tref=A Nn1,n3
      w2 v1 t2020-01-01T00:00:00Z Tref=A Nn3,n4
      w3 v1 t2020-01-01T00:00:00Z Tref=A Nn2,n5
      r1 v1 t2020-01-01T00:00:00Z Tref=A Mn1@
      r2 v1 t2020-01-01T00:00:00Z Tref=A Mn4@
      r3 v1 t2020-01-01T00:00:00Z Tref=A Mn1@
      r4 v1 t2020-01-01T00:00:00Z Tref=A Mn4@
      """
    And a change with the elements
      """
      n2 v2 t2021-01-01T00:00:00Z x100.0 y10.0
      w1 v2 t2021-01-01T00:00:00Z Tref=A Nn3,n4
      w2 v2 t2021-01-01T00:00:00Z Tref=A Nn1,n3
      r2 v2 t2021-01-01T00:00:00Z Tref=A,name=B Mn4@
      r3 v2 t2021-01-01T00:00:00Z Tref=A Mn4@
      r4 v2 t2021-01-01T00:00:00Z Tref=A Mn1@
      """
    When I run the query with osm3s_query
      """
      [out:xml][date:"2020-06-01T00:00:00Z"];
      node(id:1,2);
      wr(bn)["ref"="A"];
      out ids;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <way id="1"/>
      <way id="3"/>
      <relation id="1"/>
      <relation id="3"/>
      """

  Scenario: way(bn) and rel(bn) with a key filter return the direct parents
    Regression guard. The separate statements for ways and relations already
    worked with a filter. They share code with wr(bn), so the fix must not break
    them.

    The data is the same as in the key filter scenario for wr(bn). Together, the
    two statements must return the same elements as wr(bn) does there.

    These elements are direct parents with the key and must be returned:
    - Way 1 contains node 1.
    - Relation 1 contains node 2.

    These elements each fail one condition and must not be returned:
    - Way 2 and relation 2 are direct parents but lack the highway key.
    - Way 3 and relation 3 have the key but contain neither input node.
    - Relation 4 has the key but contains only way 1, not an input node.

    Given a base database with the elements
      """
      n1 v1 x7.000 y51.0
      n2 v1 x7.001 y51.0
      n3 v1 x7.002 y51.0
      n4 v1 x7.003 y51.0
      w1 v1 Thighway=residential Nn1,n3
      w2 v1 Tbuilding=yes Nn2,n3
      w3 v1 Thighway=residential Nn3,n4
      r1 v1 Thighway=bus_stop Mn2@
      r2 v1 Ttype=route Mn1@
      r3 v1 Thighway=bus_stop Mn4@
      r4 v1 Thighway=residential Mw1@
      """
    When I run the query with osm3s_query
      """
      [out:xml];
      node(id:1,2)->.s;
      (way(bn.s)["highway"]; rel(bn.s)["highway"];);
      out ids;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <way id="1"/>
      <relation id="1"/>
      """
