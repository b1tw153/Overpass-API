Feature: Coordinate text in query output
  Query output writes coordinates with seven decimals, which is the precision
  of the database. The pull request replaces the general number formatting with
  a faster routine for coordinates in XML, JSON and CSV output. It is not meant
  to change any output.

  An error in the routine could lose a minus sign, drop a zero after the
  decimal point or round a value up. The data has values where such errors
  would show.

  All scenarios guard against a regression. The CSV and XML scenarios compare
  coordinates as text. The JSON scenarios compare them as numbers because that's
  how the standard JSON library handles them, so they detect a wrong value but
  not a missing trailing zero.
  Reference: https://github.com/fossgis/Overpass-API/pull/26

  Scenario: CSV output writes coordinates with seven decimals
    The query prints the type, id, latitude and longitude of nine nodes and a
    way. The "out center" statement prints the center of the way, which is the
    middle of its bounding box.

    Each element has a value where an error would show:
    - Nodes 1 and 6 have a value just below zero, -0.0000001. The digits before
      the decimal point are zero, so only the sign shows that it is negative.
    - Node 2 is at zero.
    - Node 3 has a value just above zero.
    - Nodes 4 and 5 are at the smallest and largest valid coordinates.
    - Node 7 has a zero right after the decimal point in -9.05.
    - Node 8 has the longitude 99.9999999, which must not be rounded to 100.
    - Node 9 is 0.0000001 degree away from the largest valid coordinates.
    - Way 201 has a center that the server computes. Its latitude is just below
      zero.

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

      # Nodes of way 201, near zero
      n11 x-0.4000000 y-0.0000003
      n12 x0.0000000 y-0.0000001
      n13 x0.0000000 y-0.0000003

      w201 Nn11,n12,n13
      """
    When osm3s_query runs the query
      """
      [out:csv(::type,::id,::lat,::lon)];
      (
        node(id:1,2,3,4,5,6,7,8,9);
        way(201);
      );
      out center;
      """
    Then the query completes without errors
    And the CSV output exactly matches the rows in this order
      | @type | @id | @lat        | @lon         |
      | node  | 1   | -0.5000000  | -0.0000001   |
      | node  | 2   | 0.0000000   | 0.0000000    |
      | node  | 3   | 0.0000001   | -0.9999999   |
      | node  | 4   | -90.0000000 | -180.0000000 |
      | node  | 5   | 90.0000000  | 180.0000000  |
      | node  | 6   | -0.0000001  | 100.0000000  |
      | node  | 7   | 45.5000000  | -9.0500000   |
      | node  | 8   | 10.0000000  | 99.9999999   |
      | node  | 9   | 89.9999999  | 179.9999999  |
      | way   | 201 | -0.0000002  | -0.2000000   |

  Scenario: XML geometry writes all coordinates with seven decimals
    The "out geom" statement writes coordinates in several places. These are
    nodes, the nodes of ways, bounds and the members of relations. Each place
    must use the same format.

    Each element has a value where an error would show:
    - Nodes 1 and 6 have a value just below zero, -0.0000001. The digits before
      the decimal point are zero, so only the sign shows that it is negative.
    - Node 2 is at zero.
    - Node 3 has a value just above zero.
    - Nodes 4 and 5 are at the smallest and largest valid coordinates.
    - Node 7 has a zero right after the decimal point in -9.05.
    - Node 8 has the longitude 99.9999999, which must not be rounded to 100.
    - Node 9 is 0.0000001 degree away from the largest valid coordinates.
    - Way 201 is near zero.
    - Ways 202 and 203 are at the largest and smallest valid coordinates.
    - Relation 301 contains node 14, just above zero, and way 201.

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

      # Nodes of way 201, near zero
      n11 x-0.4000000 y-0.0000003
      n12 x0.0000000 y-0.0000001
      n13 x0.0000000 y-0.0000003
      # Member of relation 301
      n14 x-1.0000000 y0.0000001
      # Nodes of ways 202 and 203, next to nodes 5 and 4
      n21 x179.9999998 y89.9999998
      n22 x-179.9999998 y-89.9999998

      w201 Nn11,n12,n13
      w202 Nn21,n5
      w203 Nn4,n22

      r301 Mn14@a,w201@b
      """
    When osm3s_query runs the query
      """
      [out:xml];
      (
        node(id:1,2,3,4,5,6,7,8,9);
        way(id:201,202,203);
        rel(301);
      );
      out geom;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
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
    The "out geom" statement writes coordinates in several places. These are
    nodes, the nodes of ways, bounds and the members of relations. JSON output
    has its own code for each of these places. None of them may change a value.

    Each element has a value where an error would show:
    - Nodes 1 and 6 have a value just below zero, -0.0000001. The digits before
      the decimal point are zero, so only the sign shows that it is negative.
    - Node 2 is at zero.
    - Node 3 has a value just above zero.
    - Nodes 4 and 5 are at the smallest and largest valid coordinates.
    - Node 7 has a zero right after the decimal point in -9.05.
    - Node 8 has the longitude 99.9999999, which must not be rounded to 100.
    - Node 9 is 0.0000001 degree away from the largest valid coordinates.
    - Way 201 is near zero.
    - Ways 202 and 203 are at the largest and smallest valid coordinates.
    - Relation 301 contains node 14, just above zero, and way 201.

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

      # Nodes of way 201, near zero
      n11 x-0.4000000 y-0.0000003
      n12 x0.0000000 y-0.0000001
      n13 x0.0000000 y-0.0000003
      # Member of relation 301
      n14 x-1.0000000 y0.0000001
      # Nodes of ways 202 and 203, next to nodes 5 and 4
      n21 x179.9999998 y89.9999998
      n22 x-179.9999998 y-89.9999998

      w201 Nn11,n12,n13
      w202 Nn21,n5
      w203 Nn4,n22

      r301 Mn14@a,w201@b
      """
    When osm3s_query runs the query
      """
      [out:json];
      (
        node(id:1,2,3,4,5,6,7,8,9);
        way(id:201,202,203);
        rel(301);
      );
      out geom;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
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
    The query prints each element twice. The "out center" statement writes the
    centers, and then the "out bb" statement writes the bounding boxes. A center
    is the middle of the bounding box.

    Each element has a value where an error would show:
    - Ways 202 and 203 are at the largest and smallest valid coordinates. Their
      centers are 0.0000001 degree away from these limits and must not be
      rounded to them.
    - Way 201 and relation 301 have a center with a latitude just below zero. It
      must keep its minus sign.

    Given a base database with the elements
      """
      # The smallest and largest valid coordinates
      n4 x-180.0000000 y-90.0000000
      n5 x180.0000000 y90.0000000

      # Nodes of way 201, near zero
      n11 x-0.4000000 y-0.0000003
      n12 x0.0000000 y-0.0000001
      n13 x0.0000000 y-0.0000003
      # Member of relation 301
      n14 x-1.0000000 y0.0000001
      # Nodes of ways 202 and 203, next to nodes 5 and 4
      n21 x179.9999998 y89.9999998
      n22 x-179.9999998 y-89.9999998

      w201 Nn11,n12,n13
      w202 Nn21,n5
      w203 Nn4,n22

      r301 Mn14@a,w201@b
      """
    When osm3s_query runs the query
      """
      [out:xml];
      (
        way(id:201,202,203);
        rel(301);
      )->.a;
      .a out center;
      .a out bb;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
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

  Scenario: A new element made from a way keeps the coordinates of the way
    The convert statement creates a new element. Here, the element has the type
    "seg" and the geometry of way 201. The query prints it twice. The first
    output is the line, and the second is the center of the line.

    JSON output writes such geometry in GeoJSON form, with the longitude before
    the latitude. All latitudes are just below zero and must keep their minus
    sign.

    Given a base database with the elements
      """
      n11 x-0.4000000 y-0.0000003
      n12 x0.0000000 y-0.0000001
      n13 x0.0000000 y-0.0000003
      w201 Nn11,n12,n13
      """
    When osm3s_query runs the query
      """
      [out:json];
      way(201);
      convert seg ::geom=geom();
      out geom;
      out center;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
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
