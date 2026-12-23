Feature: Queries at a past date return the data as of that date
  A query with a date setting sees each element in the state it had at that
  date. Later moves, edits, creations and deletions don't affect it.

  To answer such a query, the server combines the current data with the stored
  history. The pull request makes this step faster by avoiding needless
  copying. It is not meant to change any result. An error in this step could
  return the wrong version of an element, leave an element out or return one
  that did not exist at the date.

  All scenarios guard against a regression. They cover bounding boxes for each
  element type, a lookup by id and a search for parent relations.
  Reference: https://github.com/fossgis/Overpass-API/pull/8

  # T0 is 2020-01-01, the base data. T1 is 2021-01-01 and T2 is 2022-01-01,
  # the two changes. Every query asks for 2021-06-01, between T1 and T2.
  # The expected result therefore includes the change at T1 but not the one
  # at T2.
  # The bounding box (50.0,7.0,53.0,10.0) holds the "inside" positions.
  # Positions around latitude 60, longitude 20 are outside.

  Scenario: A bounding box finds the nodes that were inside at the date
    The query must select each node by its position at the date, not by its
    first or latest position. Each node has a different history.

    These nodes are inside the box at the date and must be returned:
    - Node 1 never changes.
    - Node 2 gets a new tag value at T1 and T2. The T1 value is expected.
    - Node 3 leaves the box at T2.
    - Node 5 is deleted at T2.
    - Node 9 enters the box at T1.

    These nodes are outside or don't exist at the date:
    - Node 4 enters the box at T2.
    - Node 6 is created at T2.
    - Node 7 is deleted at T1.
    - Node 8 leaves the box at T1.
    - Node 10 is always outside.

    Given a attic database with the elements
      """
      n1 v1 t2020-01-01T00:00:00Z x7.5 y50.5
      n2 v1 t2020-01-01T00:00:00Z Tv=1 x8.0 y51.0
      n3 v1 t2020-01-01T00:00:00Z x8.5 y51.5
      n4 v1 t2020-01-01T00:00:00Z x20.0 y60.0
      n5 v1 t2020-01-01T00:00:00Z x9.0 y52.0
      n7 v1 t2020-01-01T00:00:00Z x7.5 y52.5
      n8 v1 t2020-01-01T00:00:00Z x7.5 y52.0
      n9 v1 t2020-01-01T00:00:00Z x20.5 y60.0
      n10 v1 t2020-01-01T00:00:00Z x21.0 y60.0
      """
    And a change with the elements
      """
      n2 v2 t2021-01-01T00:00:00Z Tv=2 x8.0 y51.0
      n7 v2 dD t2021-01-01T00:00:00Z
      n8 v2 t2021-01-01T00:00:00Z x21.5 y60.0
      n9 v2 t2021-01-01T00:00:00Z x9.5 y52.5
      """
    And a change with the elements
      """
      n2 v3 t2022-01-01T00:00:00Z Tv=3 x8.0 y51.0
      n3 v2 t2022-01-01T00:00:00Z x22.0 y60.0
      n4 v2 t2022-01-01T00:00:00Z x9.5 y51.0
      n5 v2 dD t2022-01-01T00:00:00Z
      n6 v1 t2022-01-01T00:00:00Z x9.5 y50.5
      """
    When I run the query with osm3s_query
      """
      [out:xml][date:"2021-06-01T00:00:00Z"];
      node(50.0,7.0,53.0,10.0);
      out body;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <node id="1" lat="50.5000000" lon="7.5000000"/>
      <node id="2" lat="51.0000000" lon="8.0000000">
        <tag k="v" v="2"/>
      </node>
      <node id="3" lat="51.5000000" lon="8.5000000"/>
      <node id="5" lat="52.0000000" lon="9.0000000"/>
      <node id="9" lat="52.5000000" lon="9.5000000"/>
      """

  Scenario: A bounding box finds the ways that were inside at the date
    A way has no position of its own. It can enter or leave the box because its
    nodes move, without a new version of the way itself. The query must
    therefore use both the way and its nodes as they were at the date.

    These ways are inside the box at the date and must be returned:
    - Way 101 never changes.
    - Way 102 gets a new node list at T1 and T2. The T1 list is expected.
    - Way 103 leaves the box at T2, because its nodes move.
    - Way 105 is deleted at T2.
    - Way 108 enters the box at T1, because its nodes move.

    These ways are outside or don't exist at the date:
    - Way 104 enters the box at T2, because its nodes move.
    - Way 106 is created at T2, from nodes that are always inside.
    - Way 107 is deleted at T1.

    Given a attic database with the elements
      """
      n1011 v1 t2020-01-01T00:00:00Z x7.500 y50.5
      n1012 v1 t2020-01-01T00:00:00Z x7.505 y50.5
      n1021 v1 t2020-01-01T00:00:00Z x8.000 y51.0
      n1022 v1 t2020-01-01T00:00:00Z x8.003 y51.0
      n1023 v1 t2020-01-01T00:00:00Z x8.006 y51.0
      n1031 v1 t2020-01-01T00:00:00Z x8.500 y51.5
      n1032 v1 t2020-01-01T00:00:00Z x8.505 y51.5
      n1041 v1 t2020-01-01T00:00:00Z x20.000 y60.0
      n1042 v1 t2020-01-01T00:00:00Z x20.005 y60.0
      n1051 v1 t2020-01-01T00:00:00Z x9.000 y52.0
      n1052 v1 t2020-01-01T00:00:00Z x9.005 y52.0
      n1061 v1 t2020-01-01T00:00:00Z x9.500 y52.5
      n1062 v1 t2020-01-01T00:00:00Z x9.505 y52.5
      n1071 v1 t2020-01-01T00:00:00Z x7.500 y52.5
      n1072 v1 t2020-01-01T00:00:00Z x7.505 y52.5
      n1081 v1 t2020-01-01T00:00:00Z x21.000 y60.0
      n1082 v1 t2020-01-01T00:00:00Z x21.005 y60.0
      w101 v1 t2020-01-01T00:00:00Z Nn1011,n1012
      w102 v1 t2020-01-01T00:00:00Z Nn1021,n1022
      w103 v1 t2020-01-01T00:00:00Z Nn1031,n1032
      w104 v1 t2020-01-01T00:00:00Z Nn1041,n1042
      w105 v1 t2020-01-01T00:00:00Z Nn1051,n1052
      w107 v1 t2020-01-01T00:00:00Z Nn1071,n1072
      w108 v1 t2020-01-01T00:00:00Z Nn1081,n1082
      """
    And a change with the elements
      """
      n1081 v2 t2021-01-01T00:00:00Z x9.000 y50.5
      n1082 v2 t2021-01-01T00:00:00Z x9.005 y50.5
      w102 v2 t2021-01-01T00:00:00Z Nn1021,n1022,n1023
      w107 v2 dD t2021-01-01T00:00:00Z
      """
    And a change with the elements
      """
      n1031 v2 t2022-01-01T00:00:00Z x22.000 y60.0
      n1032 v2 t2022-01-01T00:00:00Z x22.005 y60.0
      n1041 v2 t2022-01-01T00:00:00Z x8.000 y52.5
      n1042 v2 t2022-01-01T00:00:00Z x8.005 y52.5
      w102 v3 t2022-01-01T00:00:00Z Nn1022,n1023
      w105 v2 dD t2022-01-01T00:00:00Z
      w106 v1 t2022-01-01T00:00:00Z Nn1061,n1062
      """
    When I run the query with osm3s_query
      """
      [out:xml][date:"2021-06-01T00:00:00Z"];
      way(50.0,7.0,53.0,10.0);
      out body;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <way id="101">
        <nd ref="1011"/>
        <nd ref="1012"/>
      </way>
      <way id="102">
        <nd ref="1021"/>
        <nd ref="1022"/>
        <nd ref="1023"/>
      </way>
      <way id="103">
        <nd ref="1031"/>
        <nd ref="1032"/>
      </way>
      <way id="105">
        <nd ref="1051"/>
        <nd ref="1052"/>
      </way>
      <way id="108">
        <nd ref="1081"/>
        <nd ref="1082"/>
      </way>
      """

  Scenario: A bounding box finds the relations that were inside at the date
    A relation is inside the box if at least one of its members is inside. The
    query must use the member list and the member positions as they were at the
    date.

    These relations are inside the box at the date and must be returned:
    - Relation 201 never changes.
    - Relation 202 gets a new member role at T1 and T2. The T1 role is expected.
    - Relation 203 leaves the box at T2, because its only member moves.
    - Relation 204 is deleted at T2.

    These relations are outside or don't exist at the date:
    - Relation 205 is created at T2, with a member that is always inside.
    - Relation 206 is deleted at T1.
    - Relation 207 gains its first member inside the box at T2.
    - Relation 208 has only one member, which is always outside.

    Given a attic database with the elements
      """
      n2011 v1 t2020-01-01T00:00:00Z x7.5 y50.5
      n2021 v1 t2020-01-01T00:00:00Z x8.000 y51.0
      n2022 v1 t2020-01-01T00:00:00Z x8.005 y51.0
      n2031 v1 t2020-01-01T00:00:00Z x8.5 y51.5
      n2041 v1 t2020-01-01T00:00:00Z x9.0 y52.0
      n2051 v1 t2020-01-01T00:00:00Z x9.5 y52.5
      n2061 v1 t2020-01-01T00:00:00Z x7.5 y52.5
      n2071 v1 t2020-01-01T00:00:00Z x20.0 y60.0
      n2072 v1 t2020-01-01T00:00:00Z x9.5 y50.5
      n2081 v1 t2020-01-01T00:00:00Z x21.0 y60.0
      w2021 v1 t2020-01-01T00:00:00Z Nn2021,n2022
      r201 v1 t2020-01-01T00:00:00Z Mn2011@
      r202 v1 t2020-01-01T00:00:00Z Mw2021@r1
      r203 v1 t2020-01-01T00:00:00Z Mn2031@
      r204 v1 t2020-01-01T00:00:00Z Mn2041@
      r206 v1 t2020-01-01T00:00:00Z Mn2061@
      r207 v1 t2020-01-01T00:00:00Z Mn2071@
      r208 v1 t2020-01-01T00:00:00Z Mn2081@
      """
    And a change with the elements
      """
      r202 v2 t2021-01-01T00:00:00Z Mw2021@r2
      r206 v2 dD t2021-01-01T00:00:00Z
      """
    And a change with the elements
      """
      n2031 v2 t2022-01-01T00:00:00Z x22.0 y60.0
      r202 v3 t2022-01-01T00:00:00Z Mw2021@r3
      r204 v2 dD t2022-01-01T00:00:00Z
      r205 v1 t2022-01-01T00:00:00Z Mn2051@
      r207 v2 t2022-01-01T00:00:00Z Mn2071@,n2072@
      """
    When I run the query with osm3s_query
      """
      [out:xml][date:"2021-06-01T00:00:00Z"];
      rel(50.0,7.0,53.0,10.0);
      out body;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <relation id="201">
        <member type="node" ref="2011" role=""/>
      </relation>
      <relation id="202">
        <member type="way" ref="2021" role="r2"/>
      </relation>
      <relation id="203">
        <member type="node" ref="2031" role=""/>
      </relation>
      <relation id="204">
        <member type="node" ref="2041" role=""/>
      </relation>
      """

  Scenario: A lookup by id returns the elements that existed at the date
    The query asks for each element by its id, not by its position. It must
    return only the elements that existed at the date. An element with several
    versions must be returned in the version that was valid at the date.

    These elements exist at the date and must be returned:
    - Node 1, way 101 and relation 201 never change.
    - Node 2, way 102 and relation 202 change at T1 and T2.
    - Node 3 moves at T2.
    - Node 5, way 105 and relation 204 are deleted at T2.

    These elements don't exist at the date:
    - Node 6, way 106 and relation 205 are created at T2.
    - Node 7, way 107 and relation 206 are deleted at T1.

    Given a attic database with the elements
      """
      n1 v1 t2020-01-01T00:00:00Z x7.5 y50.5
      n2 v1 t2020-01-01T00:00:00Z Tv=1 x8.0 y51.0
      n3 v1 t2020-01-01T00:00:00Z x8.5 y51.5
      n5 v1 t2020-01-01T00:00:00Z x9.0 y52.0
      n7 v1 t2020-01-01T00:00:00Z x7.5 y52.5
      n1011 v1 t2020-01-01T00:00:00Z x7.500 y50.5
      n1012 v1 t2020-01-01T00:00:00Z x7.505 y50.5
      n1021 v1 t2020-01-01T00:00:00Z x8.000 y51.0
      n1022 v1 t2020-01-01T00:00:00Z x8.003 y51.0
      n1023 v1 t2020-01-01T00:00:00Z x8.006 y51.0
      w101 v1 t2020-01-01T00:00:00Z Nn1011,n1012
      w102 v1 t2020-01-01T00:00:00Z Nn1021,n1022
      w105 v1 t2020-01-01T00:00:00Z Nn1011,n1012
      w107 v1 t2020-01-01T00:00:00Z Nn1011,n1012
      r201 v1 t2020-01-01T00:00:00Z Mn1@
      r202 v1 t2020-01-01T00:00:00Z Mw101@r1
      r204 v1 t2020-01-01T00:00:00Z Mn1@
      r206 v1 t2020-01-01T00:00:00Z Mn1@
      """
    And a change with the elements
      """
      n2 v2 t2021-01-01T00:00:00Z Tv=2 x8.0 y51.0
      n7 v2 dD t2021-01-01T00:00:00Z
      w102 v2 t2021-01-01T00:00:00Z Nn1021,n1022,n1023
      w107 v2 dD t2021-01-01T00:00:00Z
      r202 v2 t2021-01-01T00:00:00Z Mw101@r2
      r206 v2 dD t2021-01-01T00:00:00Z
      """
    And a change with the elements
      """
      n2 v3 t2022-01-01T00:00:00Z Tv=3 x8.0 y51.0
      n3 v2 t2022-01-01T00:00:00Z x22.0 y60.0
      n5 v2 dD t2022-01-01T00:00:00Z
      n6 v1 t2022-01-01T00:00:00Z x9.5 y50.5
      w102 v3 t2022-01-01T00:00:00Z Nn1022,n1023
      w105 v2 dD t2022-01-01T00:00:00Z
      w106 v1 t2022-01-01T00:00:00Z Nn1011,n1012
      r202 v3 t2022-01-01T00:00:00Z Mw101@r3
      r204 v2 dD t2022-01-01T00:00:00Z
      r205 v1 t2022-01-01T00:00:00Z Mn1@
      """
    When I run the query with osm3s_query
      """
      [out:xml][date:"2021-06-01T00:00:00Z"];
      (
        node(id:1,2,3,5,6,7);
        way(id:101,102,105,106,107);
        rel(id:201,202,204,205,206);
      );
      out body;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <node id="1" lat="50.5000000" lon="7.5000000"/>
      <node id="2" lat="51.0000000" lon="8.0000000">
        <tag k="v" v="2"/>
      </node>
      <node id="3" lat="51.5000000" lon="8.5000000"/>
      <node id="5" lat="52.0000000" lon="9.0000000"/>
      <way id="101">
        <nd ref="1011"/>
        <nd ref="1012"/>
      </way>
      <way id="102">
        <nd ref="1021"/>
        <nd ref="1022"/>
        <nd ref="1023"/>
      </way>
      <way id="105">
        <nd ref="1011"/>
        <nd ref="1012"/>
      </way>
      <relation id="201">
        <member type="node" ref="1" role=""/>
      </relation>
      <relation id="202">
        <member type="way" ref="101" role="r2"/>
      </relation>
      <relation id="204">
        <member type="node" ref="1" role=""/>
      </relation>
      """

  Scenario: Recursing to parent relations uses the members held at the date
    The rel(br) statement selects the parents of relation 301. These are the
    relations that have it as a direct member. The query must use the member
    lists as they were at the date.

    These relations are parents at the date and must be returned:
    - Relation 310 always has relation 301 as a member.
    - Relation 313 loses relation 301 at T2.
    - Relation 314 is deleted at T2.

    These relations are not parents or don't exist at the date:
    - Relation 311 gains relation 301 at T2.
    - Relation 312 loses relation 301 at T1.
    - Relation 315 is deleted at T1.
    - Relation 316 has a different relation, 302, as its only member.
    - Relation 320 has relation 310 as its only member, so it is a grandparent.

    Way 3001 is not part of the test. It is in the data because the server
    reports a missing file for this query if the database has no history of any
    way.

    Given a attic database with the elements
      """
      n3001 v1 t2020-01-01T00:00:00Z x7.5 y50.5
      n3002 v1 t2020-01-01T00:00:00Z x8.0 y51.0
      n3003 v1 t2020-01-01T00:00:00Z x8.5 y51.5
      r301 v1 t2020-01-01T00:00:00Z Mn3001@
      r302 v1 t2020-01-01T00:00:00Z Mn3002@
      r310 v1 t2020-01-01T00:00:00Z Mr301@
      r311 v1 t2020-01-01T00:00:00Z Mn3003@
      r312 v1 t2020-01-01T00:00:00Z Mr301@
      r313 v1 t2020-01-01T00:00:00Z Mr301@x
      r314 v1 t2020-01-01T00:00:00Z Mr301@
      r315 v1 t2020-01-01T00:00:00Z Mr301@
      r316 v1 t2020-01-01T00:00:00Z Mr302@
      r320 v1 t2020-01-01T00:00:00Z Mr310@
      w3001 v1 t2020-01-01T00:00:00Z Nn3001,n3002
      """
    And a change with the elements
      """
      w3001 v2 dD t2021-01-01T00:00:00Z
      r312 v2 t2021-01-01T00:00:00Z Mn3003@
      r315 v2 dD t2021-01-01T00:00:00Z
      """
    And a change with the elements
      """
      r311 v2 t2022-01-01T00:00:00Z Mn3003@,r301@
      r313 v2 t2022-01-01T00:00:00Z Mn3003@
      r314 v2 dD t2022-01-01T00:00:00Z
      """
    When I run the query with osm3s_query
      """
      [out:xml][date:"2021-06-01T00:00:00Z"];
      rel(301);
      rel(br);
      out body;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <relation id="310">
        <member type="relation" ref="301" role=""/>
      </relation>
      <relation id="313">
        <member type="relation" ref="301" role="x"/>
      </relation>
      <relation id="314">
        <member type="relation" ref="301" role=""/>
      </relation>
      """
