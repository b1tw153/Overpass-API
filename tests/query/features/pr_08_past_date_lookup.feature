Feature: Queries at a past date return the data as of that date
  A query with a date setting sees each element in the state it had at that
  date. Later moves, edits, creations and deletions don't affect it.

  To answer such a query, the server combines the current data with the stored
  history. The pull request makes this step faster by avoiding needless
  copying. It is not meant to change any result. An error in this step could
  return the wrong version of an element, leave an element out or return one
  that did not exist at the date.

  The scenarios guard against a regression. They cover bounding boxes for each
  element type, a lookup by id and a search for parent relations. The last
  scenario shows a known failure instead.
  Reference: https://github.com/fossgis/Overpass-API/pull/8

  Every scenario except the last has the same timeline:
  - January 2020: The first elements are created.
  - January 2021: A first change edits, moves or deletes some elements.
  - June 2021: The query asks for the data as of this date.
  - January 2022: A second change creates, edits, moves or deletes elements.

  The expected result therefore includes the change from 2021 but not the one
  from 2022. Some elements have a tag or role that names the year of the
  version, such as year=2021. The result must show the one for 2021.

  Scenario: A bounding box finds the nodes that were inside at the date
    The query asks for all nodes in a box in June 2021. The box extends from
    latitude 50 to 53 and from longitude 7 to 10. The query must select each
    node by its position at the date, not by its first or latest position. The
    first three columns of each grid are inside the box.

    These nodes are inside the box at the date and must be returned:
    - Node 1 never changes.
    - Node 2 gets a new tag value in 2021 and 2022.
    - Node 3 leaves the box in 2022.
    - Node 5 is deleted in 2022.
    - Node 9 enters the box in 2021.

    These nodes are outside or don't exist at the date:
    - Node 4 enters the box in 2022.
    - Node 6 is created in 2022.
    - Node 7 is deleted in 2021.
    - Node 8 leaves the box in 2021.
    - Node 10 is always outside.

    Given the grid using 1 degree spacing with the bottom left at 50.5 7.5
      | 7 | 8 |   |   | 10 |
      | 2 | 3 |   |   | 9  |
      | 1 | 5 |   |   | 4  |
    And an attic database with the elements
      """
      n1 v1 t2020-01-01T00:00:00Z
      n2 v1 t2020-01-01T00:00:00Z Tyear=2020
      n3 v1 t2020-01-01T00:00:00Z
      n4 v1 t2020-01-01T00:00:00Z
      n5 v1 t2020-01-01T00:00:00Z
      n7 v1 t2020-01-01T00:00:00Z
      n8 v1 t2020-01-01T00:00:00Z
      n9 v1 t2020-01-01T00:00:00Z
      n10 v1 t2020-01-01T00:00:00Z
      """
    And the grid using 1 degree spacing with the bottom left at 50.5 7.5
      |   |   |   | 8 | 10 |
      | 2 | 3 | 9 |   |    |
      | 1 | 5 |   |   | 4  |
    And a change with the elements
      """
      n2 v2 t2021-01-01T00:00:00Z Tyear=2021
      n7 v2 dD t2021-01-01T00:00:00Z
      n8 v2 t2021-01-01T00:00:00Z
      n9 v2 t2021-01-01T00:00:00Z
      """
    And the grid using 1 degree spacing with the bottom left at 50.5 7.5
      |   |   | 6 | 8 | 10 |
      | 2 |   | 9 | 3 |    |
      | 1 |   | 4 |   |    |
    And a change with the elements
      """
      n2 v3 t2022-01-01T00:00:00Z Tyear=2022
      n3 v2 t2022-01-01T00:00:00Z
      n4 v2 t2022-01-01T00:00:00Z
      n5 v2 dD t2022-01-01T00:00:00Z
      n6 v1 t2022-01-01T00:00:00Z
      """
    When osm3s_query runs the query
      """
      [out:xml][date:"2021-06-01T00:00:00Z"];
      node(50.0,7.0,53.0,10.0);
      out body;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
      """
      <node id="1" lat="50.5000000" lon="7.5000000"/>
      <node id="2" lat="51.5000000" lon="7.5000000">
        <tag k="year" v="2021"/>
      </node>
      <node id="3" lat="51.5000000" lon="8.5000000"/>
      <node id="5" lat="50.5000000" lon="8.5000000"/>
      <node id="9" lat="51.5000000" lon="9.5000000"/>
      """

  Scenario: A bounding box finds the ways that were inside at the date
    The query asks for all ways in a box in June 2021. The box extends from
    latitude 50 to 53 and from longitude 7 to 10.

    A way has no position of its own. It can enter or leave the box because its
    nodes move, without a new version of the way itself. The query must
    therefore use both the way and its nodes as they were at the date.

    These ways are inside the box at the date and must be returned:
    - Way 101 never changes.
    - Way 102 gets a new node list in 2021 and 2022. In 2021, it has three
      nodes.
    - Way 103 leaves the box in 2022, because its nodes move.
    - Way 105 is deleted in 2022.
    - Way 108 enters the box in 2021, because its nodes move.

    These ways are outside or don't exist at the date:
    - Way 104 enters the box in 2022, because its nodes move.
    - Way 106 is created in 2022, from nodes that are always inside.
    - Way 107 is deleted in 2021.

    Given an attic database with the elements
      """
      # Nodes of way 101
      n1011 v1 t2020-01-01T00:00:00Z x7.500 y50.5
      n1012 v1 t2020-01-01T00:00:00Z x7.505 y50.5
      # Nodes of way 102
      n1021 v1 t2020-01-01T00:00:00Z x8.000 y51.0
      n1022 v1 t2020-01-01T00:00:00Z x8.003 y51.0
      n1023 v1 t2020-01-01T00:00:00Z x8.006 y51.0
      # Nodes of way 103
      n1031 v1 t2020-01-01T00:00:00Z x8.500 y51.5
      n1032 v1 t2020-01-01T00:00:00Z x8.505 y51.5
      # Nodes of way 104, outside the box
      n1041 v1 t2020-01-01T00:00:00Z x20.000 y60.0
      n1042 v1 t2020-01-01T00:00:00Z x20.005 y60.0
      # Nodes of way 105
      n1051 v1 t2020-01-01T00:00:00Z x9.000 y52.0
      n1052 v1 t2020-01-01T00:00:00Z x9.005 y52.0
      # Nodes of way 106
      n1061 v1 t2020-01-01T00:00:00Z x9.500 y52.5
      n1062 v1 t2020-01-01T00:00:00Z x9.505 y52.5
      # Nodes of way 107
      n1071 v1 t2020-01-01T00:00:00Z x7.500 y52.5
      n1072 v1 t2020-01-01T00:00:00Z x7.505 y52.5
      # Nodes of way 108, outside the box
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
      # The nodes of way 108 move into the box.
      n1081 v2 t2021-01-01T00:00:00Z x9.000 y50.5
      n1082 v2 t2021-01-01T00:00:00Z x9.005 y50.5

      w102 v2 t2021-01-01T00:00:00Z Nn1021,n1022,n1023
      w107 v2 dD t2021-01-01T00:00:00Z
      """
    And a change with the elements
      """
      # The nodes of way 103 move out of the box.
      n1031 v2 t2022-01-01T00:00:00Z x22.000 y60.0
      n1032 v2 t2022-01-01T00:00:00Z x22.005 y60.0
      # The nodes of way 104 move into the box.
      n1041 v2 t2022-01-01T00:00:00Z x8.000 y52.5
      n1042 v2 t2022-01-01T00:00:00Z x8.005 y52.5

      w102 v3 t2022-01-01T00:00:00Z Nn1022,n1023
      w105 v2 dD t2022-01-01T00:00:00Z
      w106 v1 t2022-01-01T00:00:00Z Nn1061,n1062
      """
    When osm3s_query runs the query
      """
      [out:xml][date:"2021-06-01T00:00:00Z"];
      way(50.0,7.0,53.0,10.0);
      out body;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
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
    The query asks for all relations in a box in June 2021. The box extends from
    latitude 50 to 53 and from longitude 7 to 10.

    A relation is inside the box if at least one of its members is inside. The
    query must use the member list and the member positions as they were at the
    date. The first three columns of each grid are inside the box.

    These relations are inside the box at the date and must be returned:
    - Relation 201 never changes.
    - Relation 202 gets a new role for its member in 2021 and 2022.
    - Relation 203 leaves the box in 2022, because its only member moves.
    - Relation 204 is deleted in 2022.

    These relations are outside or don't exist at the date:
    - Relation 205 is created in 2022, with a member that is always inside.
    - Relation 206 is deleted in 2021.
    - Relation 207 gains its first member inside the box in 2022.
    - Relation 208 has only one member, which is always outside.

    Given the grid using 1 degree spacing with the bottom left at 50.5 7.5
      | 2061 |      | 2051 |   | 2081 |
      |      | 2031 |      |   |      |
      | 2011 | 2041 | 2072 |   | 2071 |
    And an attic database with the elements
      """
      # Nodes of way 120, the member of relation 202. They are inside the box
      # and too close together for the grid.
      n1201 v1 t2020-01-01T00:00:00Z x8.000 y51.0
      n1202 v1 t2020-01-01T00:00:00Z x8.005 y51.0
      # Member of relation 201
      n2011 v1 t2020-01-01T00:00:00Z
      # Member of relation 203
      n2031 v1 t2020-01-01T00:00:00Z
      # Member of relation 204
      n2041 v1 t2020-01-01T00:00:00Z
      # Member of relation 205
      n2051 v1 t2020-01-01T00:00:00Z
      # Member of relation 206
      n2061 v1 t2020-01-01T00:00:00Z
      # Members of relation 207, the first one outside the box
      n2071 v1 t2020-01-01T00:00:00Z
      n2072 v1 t2020-01-01T00:00:00Z
      # Member of relation 208, outside the box
      n2081 v1 t2020-01-01T00:00:00Z

      w120 v1 t2020-01-01T00:00:00Z Nn1201,n1202

      r201 v1 t2020-01-01T00:00:00Z Mn2011@
      r202 v1 t2020-01-01T00:00:00Z Mw120@year2020
      r203 v1 t2020-01-01T00:00:00Z Mn2031@
      r204 v1 t2020-01-01T00:00:00Z Mn2041@
      r206 v1 t2020-01-01T00:00:00Z Mn2061@
      r207 v1 t2020-01-01T00:00:00Z Mn2071@
      r208 v1 t2020-01-01T00:00:00Z Mn2081@
      """
    And a change with the elements
      """
      r202 v2 t2021-01-01T00:00:00Z Mw120@year2021
      r206 v2 dD t2021-01-01T00:00:00Z
      """
    And the grid using 1 degree spacing with the bottom left at 50.5 7.5
      | 2061 |      | 2051 |      | 2081 |
      |      |      |      | 2031 |      |
      | 2011 | 2041 | 2072 |      | 2071 |
    And a change with the elements
      """
      # The member of relation 203 moves out of the box.
      n2031 v2 t2022-01-01T00:00:00Z

      r202 v3 t2022-01-01T00:00:00Z Mw120@year2022
      r204 v2 dD t2022-01-01T00:00:00Z
      r205 v1 t2022-01-01T00:00:00Z Mn2051@
      r207 v2 t2022-01-01T00:00:00Z Mn2071@,n2072@
      """
    When osm3s_query runs the query
      """
      [out:xml][date:"2021-06-01T00:00:00Z"];
      rel(50.0,7.0,53.0,10.0);
      out body;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
      """
      <relation id="201">
        <member type="node" ref="2011" role=""/>
      </relation>
      <relation id="202">
        <member type="way" ref="120" role="year2021"/>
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
    return only the elements that existed in June 2021. An element with several
    versions must be returned in the version that was valid at the date.

    These elements exist at the date and must be returned:
    - Node 1, way 101 and relation 201 never change.
    - Node 2, way 102 and relation 202 change in 2021 and 2022.
    - Node 3 moves in 2022.
    - Node 5, way 105 and relation 204 are deleted in 2022.

    These elements don't exist at the date:
    - Node 6, way 106 and relation 205 are created in 2022.
    - Node 7, way 107 and relation 206 are deleted in 2021.

    Given the grid using 0.005 degree spacing with the bottom left at 50.5 7.5
      | 1    | 2    | 3    | 5 | 7 |   |   |
      | 1011 | 1012 |      |   |   |   |   |
      | 1021 | 1022 | 1023 |   |   |   |   |
    And an attic database with the elements
      """
      n1 v1 t2020-01-01T00:00:00Z
      n2 v1 t2020-01-01T00:00:00Z Tyear=2020
      n3 v1 t2020-01-01T00:00:00Z
      n5 v1 t2020-01-01T00:00:00Z
      n7 v1 t2020-01-01T00:00:00Z
      # Nodes of ways 101, 105, 106 and 107
      n1011 v1 t2020-01-01T00:00:00Z
      n1012 v1 t2020-01-01T00:00:00Z
      # Nodes of way 102
      n1021 v1 t2020-01-01T00:00:00Z
      n1022 v1 t2020-01-01T00:00:00Z
      n1023 v1 t2020-01-01T00:00:00Z

      w101 v1 t2020-01-01T00:00:00Z Nn1011,n1012
      w102 v1 t2020-01-01T00:00:00Z Nn1021,n1022
      w105 v1 t2020-01-01T00:00:00Z Nn1011,n1012
      w107 v1 t2020-01-01T00:00:00Z Nn1011,n1012

      r201 v1 t2020-01-01T00:00:00Z Mn1@
      r202 v1 t2020-01-01T00:00:00Z Mw101@year2020
      r204 v1 t2020-01-01T00:00:00Z Mn1@
      r206 v1 t2020-01-01T00:00:00Z Mn1@
      """
    And a change with the elements
      """
      n2 v2 t2021-01-01T00:00:00Z Tyear=2021
      n7 v2 dD t2021-01-01T00:00:00Z

      w102 v2 t2021-01-01T00:00:00Z Nn1021,n1022,n1023
      w107 v2 dD t2021-01-01T00:00:00Z

      r202 v2 t2021-01-01T00:00:00Z Mw101@year2021
      r206 v2 dD t2021-01-01T00:00:00Z
      """
    And the grid using 0.005 degree spacing with the bottom left at 50.5 7.5
      | 1    | 2    | 6    |   |   |   | 3 |
      | 1011 | 1012 |      |   |   |   |   |
      | 1021 | 1022 | 1023 |   |   |   |   |
    And a change with the elements
      """
      n2 v3 t2022-01-01T00:00:00Z Tyear=2022
      n3 v2 t2022-01-01T00:00:00Z
      n5 v2 dD t2022-01-01T00:00:00Z
      n6 v1 t2022-01-01T00:00:00Z

      w102 v3 t2022-01-01T00:00:00Z Nn1022,n1023
      w105 v2 dD t2022-01-01T00:00:00Z
      w106 v1 t2022-01-01T00:00:00Z Nn1011,n1012

      r202 v3 t2022-01-01T00:00:00Z Mw101@year2022
      r204 v2 dD t2022-01-01T00:00:00Z
      r205 v1 t2022-01-01T00:00:00Z Mn1@
      """
    When osm3s_query runs the query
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
    And the XML output exactly matches the elements in this order
      """
      <node id="1" lat="50.5100000" lon="7.5000000"/>
      <node id="2" lat="50.5100000" lon="7.5050000">
        <tag k="year" v="2021"/>
      </node>
      <node id="3" lat="50.5100000" lon="7.5100000"/>
      <node id="5" lat="50.5100000" lon="7.5150000"/>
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
        <member type="way" ref="101" role="year2021"/>
      </relation>
      <relation id="204">
        <member type="node" ref="1" role=""/>
      </relation>
      """

  Scenario: A search for parent relations uses the members held at the date
    The parents of a relation are the relations that have it as a direct member.
    The query first selects relation 301. The "rel(br)" statement then selects
    the parents of that relation. It must use the member lists as they were in
    June 2021.

    These relations are parents at the date and must be returned:
    - Relation 310 always has relation 301 as a member.
    - Relation 313 has relation 301 as a member with the role "main" and loses
      it in 2022.
    - Relation 314 is deleted in 2022.

    These relations are not parents or don't exist at the date:
    - Relation 311 gains relation 301 in 2022.
    - Relation 312 loses relation 301 in 2021.
    - Relation 315 is deleted in 2021.
    - Relation 316 has a different relation, 302, as its only member.
    - Relation 320 has relation 310 as its only member, so it is a grandparent.

    # Way 101 avoids a known failure in databases without ways. The next
    # scenario shows that failure. Remove the way once the failure is fixed.
    Given the grid using 0.5 degree spacing with the bottom left at 50.5 7.5
      | 1 | 2 | 3 |
    And an attic database with the elements
      """
      n1 v1 t2020-01-01T00:00:00Z
      n2 v1 t2020-01-01T00:00:00Z
      n3 v1 t2020-01-01T00:00:00Z

      # The database needs a way, but the query doesn't use it.
      w101 v1 t2020-01-01T00:00:00Z Nn1,n2

      # Relation 301 is the input of the search.
      r301 v1 t2020-01-01T00:00:00Z Mn1@
      r302 v1 t2020-01-01T00:00:00Z Mn2@

      r310 v1 t2020-01-01T00:00:00Z Mr301@
      r311 v1 t2020-01-01T00:00:00Z Mn3@
      r312 v1 t2020-01-01T00:00:00Z Mr301@
      r313 v1 t2020-01-01T00:00:00Z Mr301@main
      r314 v1 t2020-01-01T00:00:00Z Mr301@
      r315 v1 t2020-01-01T00:00:00Z Mr301@
      r316 v1 t2020-01-01T00:00:00Z Mr302@
      r320 v1 t2020-01-01T00:00:00Z Mr310@
      """
    And a change with the elements
      """
      r312 v2 t2021-01-01T00:00:00Z Mn3@
      r315 v2 dD t2021-01-01T00:00:00Z
      """
    And a change with the elements
      """
      r311 v2 t2022-01-01T00:00:00Z Mn3@,r301@
      r313 v2 t2022-01-01T00:00:00Z Mn3@
      r314 v2 dD t2022-01-01T00:00:00Z
      """
    When osm3s_query runs the query
      """
      [out:xml][date:"2021-06-01T00:00:00Z"];
      rel(301);
      rel(br);
      out body;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
      """
      <relation id="310">
        <member type="relation" ref="301" role=""/>
      </relation>
      <relation id="313">
        <member type="relation" ref="301" role="main"/>
      </relation>
      <relation id="314">
        <member type="relation" ref="301" role=""/>
      </relation>
      """

  @xfail
  Scenario: A past date search finds parent relations in a database without ways
    The parents of a relation are the relations that have it as a direct member.
    Relation 310 has relation 301 as a member, so it must be returned.

    The server currently reports a missing file instead. The search opens a file
    for old versions of ways, which doesn't exist in this database. Real data
    has ways, so the failure affects only small test databases.

    Given an attic database with the elements
      """
      n1 v1 t2020-01-01T00:00:00Z x7.5 y50.5

      r301 v1 t2020-01-01T00:00:00Z Mn1@
      r310 v1 t2020-01-01T00:00:00Z Mr301@
      """
    When osm3s_query runs the query
      """
      [out:xml][date:"2021-06-01T00:00:00Z"];
      rel(301);
      rel(br);
      out body;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
      """
      <relation id="310">
        <member type="relation" ref="301" role=""/>
      </relation>
      """
