Feature: Queries at a past date return the data as of that date
  Covers https://github.com/fossgis/Overpass-API/pull/8 and guards against
  regressions. A query with a date setting sees each element in the state it
  had then. Later moves, edits, creations and deletions don't affect it.

  # T0 is 2020-01-01, the base data. T1 is 2021-01-01 and T2 is 2022-01-01,
  # the two changes. Every query asks for 2021-06-01, between T1 and T2.
  # The bounding box (50.0,7.0,53.0,10.0) holds the "inside" positions.
  # Positions around latitude 60, longitude 20 are outside.

  Scenario: A bounding box finds the nodes that were inside at the date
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
