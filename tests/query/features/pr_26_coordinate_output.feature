Feature: Coordinate text in query output
  Output writes coordinates with seven decimals. This includes values next
  to zero, at the poles and at the antimeridian.
  Guards against a regression in
  https://github.com/fossgis/Overpass-API/pull/26

  Background:
    Given a base database with the elements
      """
      n1 x-0.0000001 y-0.5000000
      n2 x0.0000000 y0.0000000
      n3 x-0.9999999 y0.0000001
      n4 x-180.0000000 y-90.0000000
      n5 x180.0000000 y90.0000000
      n6 x100.0000000 y-0.0000001
      n7 x-9.0500000 y45.5000000
      n8 x99.9999999 y10.0000000
      n9 x179.9999999 y89.9999999
      n11 x-0.4000000 y-0.0000003
      n12 x0.0000000 y-0.0000001
      n13 x0.0000000 y-0.0000003
      n14 x-1.0000000 y0.0000001
      n21 x179.9999998 y89.9999998
      n22 x-179.9999998 y-89.9999998
      n99 x1.2345678 y1.2345678
      w201 Nn11,n12,n13
      w202 Nn21,n5
      w203 Nn4,n22
      w299 Nn99,n2
      r301 Mn14@a,w201@b
      """

  Scenario: CSV writes node and way center coordinates with seven decimals
    When I run the query with osm3s_query
      """
      [out:csv(::type,::id,::lat,::lon;false)];
      (node(id:1,2,3,4,5,6,7,8,9); way(201););
      out center;
      """
    Then the query completes without errors
    And the CSV output exactly matches the rows
      | node | 1   | -0.5000000  | -0.0000001   |
      | node | 2   | 0.0000000   | 0.0000000    |
      | node | 3   | 0.0000001   | -0.9999999   |
      | node | 4   | -90.0000000 | -180.0000000 |
      | node | 5   | 90.0000000  | 180.0000000  |
      | node | 6   | -0.0000001  | 100.0000000  |
      | node | 7   | 45.5000000  | -9.0500000   |
      | node | 8   | 10.0000000  | 99.9999999   |
      | node | 9   | 89.9999999  | 179.9999999  |
      | way  | 201 | -0.0000002  | -0.2000000   |

  Scenario: XML geometry writes all coordinates with seven decimals
    When I run the query with osm3s_query
      """
      [out:xml];
      (node(id:1,2,3,4,5,6,7,8,9); way(id:201,202,203); rel(301););
      out geom;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <node id="1" lat="-0.5000000" lon="-0.0000001"/>
      <node id="2" lat="0.0000000" lon="0.0000000"/>
      <node id="3" lat="0.0000001" lon="-0.9999999"/>
      <node id="4" lat="-90.0000000" lon="-180.0000000"/>
      <node id="5" lat="90.0000000" lon="180.0000000"/>
      <node id="6" lat="-0.0000001" lon="100.0000000"/>
      <node id="7" lat="45.5000000" lon="-9.0500000"/>
      <node id="8" lat="10.0000000" lon="99.9999999"/>
      <node id="9" lat="89.9999999" lon="179.9999999"/>
      <way id="201">
        <bounds minlat="-0.0000003" minlon="-0.4000000"
                maxlat="-0.0000001" maxlon="0.0000000"/>
        <nd ref="11" lat="-0.0000003" lon="-0.4000000"/>
        <nd ref="12" lat="-0.0000001" lon="0.0000000"/>
        <nd ref="13" lat="-0.0000003" lon="0.0000000"/>
      </way>
      <way id="202">
        <bounds minlat="89.9999998" minlon="179.9999998"
                maxlat="90.0000000" maxlon="180.0000000"/>
        <nd ref="21" lat="89.9999998" lon="179.9999998"/>
        <nd ref="5" lat="90.0000000" lon="180.0000000"/>
      </way>
      <way id="203">
        <bounds minlat="-90.0000000" minlon="-180.0000000"
                maxlat="-89.9999998" maxlon="-179.9999998"/>
        <nd ref="4" lat="-90.0000000" lon="-180.0000000"/>
        <nd ref="22" lat="-89.9999998" lon="-179.9999998"/>
      </way>
      <relation id="301">
        <bounds minlat="-0.0000003" minlon="-1.0000000"
                maxlat="0.0000001" maxlon="0.0000000"/>
        <member type="node" ref="14" role="a"
                lat="0.0000001" lon="-1.0000000"/>
        <member type="way" ref="201" role="b">
          <nd lat="-0.0000003" lon="-0.4000000"/>
          <nd lat="-0.0000001" lon="0.0000000"/>
          <nd lat="-0.0000003" lon="0.0000000"/>
        </member>
      </relation>
      """

  Scenario: JSON geometry keeps the values of all coordinates
    When I run the query with osm3s_query
      """
      [out:json];
      (node(id:1,2,3,4,5,6,7,8,9); way(id:201,202,203); rel(301););
      out geom;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "node", "id": 1, "lat": -0.5000000, "lon": -0.0000001},
      {"type": "node", "id": 2, "lat": 0.0000000, "lon": 0.0000000},
      {"type": "node", "id": 3, "lat": 0.0000001, "lon": -0.9999999},
      {"type": "node", "id": 4, "lat": -90.0000000, "lon": -180.0000000},
      {"type": "node", "id": 5, "lat": 90.0000000, "lon": 180.0000000},
      {"type": "node", "id": 6, "lat": -0.0000001, "lon": 100.0000000},
      {"type": "node", "id": 7, "lat": 45.5000000, "lon": -9.0500000},
      {"type": "node", "id": 8, "lat": 10.0000000, "lon": 99.9999999},
      {"type": "node", "id": 9, "lat": 89.9999999, "lon": 179.9999999},
      {"type": "way", "id": 201,
       "bounds": {"minlat": -0.0000003, "minlon": -0.4000000,
                  "maxlat": -0.0000001, "maxlon": 0.0000000},
       "nodes": [11, 12, 13],
       "geometry": [{"lat": -0.0000003, "lon": -0.4000000},
                    {"lat": -0.0000001, "lon": 0.0000000},
                    {"lat": -0.0000003, "lon": 0.0000000}]},
      {"type": "way", "id": 202,
       "bounds": {"minlat": 89.9999998, "minlon": 179.9999998,
                  "maxlat": 90.0000000, "maxlon": 180.0000000},
       "nodes": [21, 5],
       "geometry": [{"lat": 89.9999998, "lon": 179.9999998},
                    {"lat": 90.0000000, "lon": 180.0000000}]},
      {"type": "way", "id": 203,
       "bounds": {"minlat": -90.0000000, "minlon": -180.0000000,
                  "maxlat": -89.9999998, "maxlon": -179.9999998},
       "nodes": [4, 22],
       "geometry": [{"lat": -90.0000000, "lon": -180.0000000},
                    {"lat": -89.9999998, "lon": -179.9999998}]},
      {"type": "relation", "id": 301,
       "bounds": {"minlat": -0.0000003, "minlon": -1.0000000,
                  "maxlat": 0.0000001, "maxlon": 0.0000000},
       "members": [
         {"type": "node", "ref": 14, "role": "a",
          "lat": 0.0000001, "lon": -1.0000000},
         {"type": "way", "ref": 201, "role": "b",
          "geometry": [{"lat": -0.0000003, "lon": -0.4000000},
                       {"lat": -0.0000001, "lon": 0.0000000},
                       {"lat": -0.0000003, "lon": 0.0000000}]}]}
      """

  Scenario: Centers and bounds keep seven decimals at the coordinate limits
    When I run the query with osm3s_query
      """
      [out:xml];
      (way(id:201,202,203); rel(301);)->.a;
      .a out center;
      .a out bb;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <way id="201">
        <center lat="-0.0000002" lon="-0.2000000"/>
        <nd ref="11"/><nd ref="12"/><nd ref="13"/>
      </way>
      <way id="202">
        <center lat="89.9999999" lon="179.9999999"/>
        <nd ref="21"/><nd ref="5"/>
      </way>
      <way id="203">
        <center lat="-89.9999999" lon="-179.9999999"/>
        <nd ref="4"/><nd ref="22"/>
      </way>
      <relation id="301">
        <center lat="-0.0000001" lon="-0.5000000"/>
        <member type="node" ref="14" role="a"/>
        <member type="way" ref="201" role="b"/>
      </relation>
      <way id="201">
        <bounds minlat="-0.0000003" minlon="-0.4000000"
                maxlat="-0.0000001" maxlon="0.0000000"/>
        <nd ref="11"/><nd ref="12"/><nd ref="13"/>
      </way>
      <way id="202">
        <bounds minlat="89.9999998" minlon="179.9999998"
                maxlat="90.0000000" maxlon="180.0000000"/>
        <nd ref="21"/><nd ref="5"/>
      </way>
      <way id="203">
        <bounds minlat="-90.0000000" minlon="-180.0000000"
                maxlat="-89.9999998" maxlon="-179.9999998"/>
        <nd ref="4"/><nd ref="22"/>
      </way>
      <relation id="301">
        <bounds minlat="-0.0000003" minlon="-1.0000000"
                maxlat="0.0000001" maxlon="0.0000000"/>
        <member type="node" ref="14" role="a"/>
        <member type="way" ref="201" role="b"/>
      </relation>
      """

  Scenario: A derived line geometry and its center keep their values
    When I run the query with osm3s_query
      """
      [out:json];
      way(201);
      convert seg ::geom=geom();
      out geom;
      out center;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "seg", "id": 1,
       "geometry": {"type": "LineString",
                    "coordinates": [[-0.4000000, -0.0000003],
                                    [0.0000000, -0.0000001],
                                    [0.0000000, -0.0000003]]}},
      {"type": "seg", "id": 1,
       "geometry": {"type": "Point",
                    "coordinates": [-0.2000000, -0.0000002]}}
      """
