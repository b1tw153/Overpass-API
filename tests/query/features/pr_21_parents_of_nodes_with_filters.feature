Feature: wr(bn) with a tag filter selects the direct parents of the input nodes

  Covers https://github.com/fossgis/Overpass-API/pull/21.
  The wr(bn) statement selects the ways and relations that have an input
  node as a direct member. A tag filter keeps only the matching ones.
  The wr(bn) scenarios show a bug fix. The way(bn) and rel(bn) scenario
  guards against a regression.

  Scenario: A key filter returns the direct parents that have the key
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
