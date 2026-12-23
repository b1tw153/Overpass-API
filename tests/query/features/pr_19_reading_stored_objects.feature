Feature: Queries return stored objects intact
  Every query reads stored objects from the database files, one after the
  other. The pull request makes this faster. It reuses the same piece of memory
  for each object instead of requesting new memory every time. It is not meant
  to change any result.

  The risk is that an object is not cleared properly before the next one takes
  its place. Elements could then have wrong tags, node lists, members, roles or
  user names. The data therefore varies in length and content from one element
  to the next, and each query reads many elements.

  All scenarios guard against a regression. Each reads a different kind of
  stored data.
  Reference: https://github.com/fossgis/Overpass-API/pull/19

  Scenario: A tag search returns tags, members and roles as stored
    The query reads three kinds of stored data in three steps:
    - It finds the bus routes by their tags and prints them.
    - It uses the ">" statement to find the members of these routes and the
      nodes of the member ways, and prints them.
    - It uses rel(bn:"stop") to find the relations that have node 8 as a member
      with the role "stop", and prints their ids.

    Tags, node lists and roles have different lengths, and some are empty. Data
    left over from the previous object would therefore show up in the result.
    Node 8 has the long name "A much longer stop name, Hauptbahnhof (Süd)".

    These elements must be returned:
    - Relations 20 and 21 are bus routes.
    - Ways 10 to 12 and nodes 1 to 8 belong to these routes.
    - Relation 20 is returned again, because it has node 8 in the role "stop".

    These elements must not be returned:
    - Relation 22 is a hiking route.
    - Way 13 and node 9 belong only to the hiking route.

    Given the grid using 0.1 degree spacing with the bottom left at 50.0 7.0
      |   | 2 |   | 4 |   | 6 |   | 8 |   |
      | 1 |   | 3 |   | 5 |   | 7 |   | 9 |
    And a base database with the elements
      """
      n1 Tname=Start
      n2
      n3
      n4
      n5
      n6
      n7
      n8 Tname=A%20%much%20%longer%20%stop%20%name%2c%%20%Hauptbahnhof%20%(Süd)
      n9
      w10 Thighway=residential,name=Alpha Nn1,n2,n3
      w11 Thighway=primary Nn3,n4,n5,n6,n7
      w12 Nn7,n8
      w13 Thighway=service Nn8,n9
      r20 Ttype=route,route=bus Mw10@forward,w11@,n8@stop
      r21 Ttype=route,route=bus,ref=21 Mn1@platform,w12@backward
      r22 Ttype=route,route=hiking Mw13@forward,n9@stop_position
      """
    When osm3s_query runs the query
      """
      [out:json];
      rel["type"="route"]["route"="bus"];
      out body;
      >;
      out body;
      node(8);
      rel(bn:"stop");
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {
        "type": "relation",
        "id": 20,
        "members": [
          {"type": "way", "ref": 10, "role": "forward"},
          {"type": "way", "ref": 11, "role": ""},
          {"type": "node", "ref": 8, "role": "stop"}
        ],
        "tags": {"type": "route", "route": "bus"}
      },
      {
        "type": "relation",
        "id": 21,
        "members": [
          {"type": "node", "ref": 1, "role": "platform"},
          {"type": "way", "ref": 12, "role": "backward"}
        ],
        "tags": {"type": "route", "route": "bus", "ref": "21"}
      },
      {
        "type": "node",
        "id": 1,
        "lat": 50.0,
        "lon": 7.0,
        "tags": {"name": "Start"}
      },
      {"type": "node", "id": 2, "lat": 50.1, "lon": 7.1},
      {"type": "node", "id": 3, "lat": 50.0, "lon": 7.2},
      {"type": "node", "id": 4, "lat": 50.1, "lon": 7.3},
      {"type": "node", "id": 5, "lat": 50.0, "lon": 7.4},
      {"type": "node", "id": 6, "lat": 50.1, "lon": 7.5},
      {"type": "node", "id": 7, "lat": 50.0, "lon": 7.6},
      {
        "type": "node",
        "id": 8,
        "lat": 50.1,
        "lon": 7.7,
        "tags": {"name": "A much longer stop name, Hauptbahnhof (Süd)"}
      },
      {
        "type": "way",
        "id": 10,
        "nodes": [1, 2, 3],
        "tags": {"highway": "residential", "name": "Alpha"}
      },
      {
        "type": "way",
        "id": 11,
        "nodes": [3, 4, 5, 6, 7],
        "tags": {"highway": "primary"}
      },
      {"type": "way", "id": 12, "nodes": [7, 8]},
      {"type": "relation", "id": 20}
      """

  Scenario: A bounding box returns all element types with full geometry
    The query reads nodes, ways and relations by position and prints their
    coordinates. The box extends from latitude 50.0 to 50.5 and from longitude
    7.0 to 7.5. An element that is only partly inside the box must be returned
    with its full geometry, including the points outside. In the grid, the box
    covers the lowest five rows of the columns between nodes 6 and 7.

    These elements are at least partly inside the box and must be returned:
    - Nodes 1 to 4 are inside.
    - Way 10 is inside.
    - Way 11 has one end inside and one outside.
    - Way 12 has both ends outside but crosses the box.
    - Relation 20 contains node 3, which is inside, and way 13.

    These elements are outside the box and must not be returned:
    - Nodes 5 to 9 are outside.
    - Way 13 is outside. It appears only as a member of relation 20.
    - Relation 21 contains only way 13.

    Given the grid using 0.1 degree spacing with the bottom left at 50.05 6.95
      |   |   |   |   |   |   |   |   | 9 |
      |   |   |   | 5 |   |   |   | 8 |   |
      |   |   |   |   |   | 4 |   |   |   |
      |   |   |   |   |   |   |   |   |   |
      | 6 |   |   | 3 |   |   | 7 |   |   |
      |   |   | 2 |   |   |   |   |   |   |
      |   | 1 |   |   |   |   |   |   |   |
    And a base database with the elements
      """
      n1 Tamenity=cafe
      n2
      n3 Tamenity=bank
      n4
      n5
      n6
      n7
      n8
      n9
      w10 Thighway=residential Nn1,n2,n3
      w11 Thighway=path Nn4,n5
      w12 Thighway=track Nn6,n7
      w13 Thighway=primary Nn8,n9
      r20 Ttype=site Mn3@a,w13@b
      r21 Ttype=site Mw13@
      """
    When osm3s_query runs the query
      """
      [out:json];
      nwr(50.0,7.0,50.5,7.5);
      out geom;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {
        "type": "node",
        "id": 1,
        "lat": 50.05,
        "lon": 7.05,
        "tags": {"amenity": "cafe"}
      },
      {"type": "node", "id": 2, "lat": 50.15, "lon": 7.15},
      {
        "type": "node",
        "id": 3,
        "lat": 50.25,
        "lon": 7.25,
        "tags": {"amenity": "bank"}
      },
      {"type": "node", "id": 4, "lat": 50.45, "lon": 7.45},
      {
        "type": "way",
        "id": 10,
        "bounds": {"minlat": 50.05, "minlon": 7.05, "maxlat": 50.25, "maxlon": 7.25},
        "nodes": [1, 2, 3],
        "geometry": [
          {"lat": 50.05, "lon": 7.05},
          {"lat": 50.15, "lon": 7.15},
          {"lat": 50.25, "lon": 7.25}
        ],
        "tags": {"highway": "residential"}
      },
      {
        "type": "way",
        "id": 11,
        "bounds": {"minlat": 50.45, "minlon": 7.25, "maxlat": 50.55, "maxlon": 7.45},
        "nodes": [4, 5],
        "geometry": [{"lat": 50.45, "lon": 7.45}, {"lat": 50.55, "lon": 7.25}],
        "tags": {"highway": "path"}
      },
      {
        "type": "way",
        "id": 12,
        "bounds": {"minlat": 50.25, "minlon": 6.95, "maxlat": 50.25, "maxlon": 7.55},
        "nodes": [6, 7],
        "geometry": [{"lat": 50.25, "lon": 6.95}, {"lat": 50.25, "lon": 7.55}],
        "tags": {"highway": "track"}
      },
      {
        "type": "relation",
        "id": 20,
        "bounds": {"minlat": 50.25, "minlon": 7.25, "maxlat": 50.65, "maxlon": 7.75},
        "members": [
          {"type": "node", "ref": 3, "role": "a", "lat": 50.25, "lon": 7.25},
          {
            "type": "way",
            "ref": 13,
            "role": "b",
            "geometry": [{"lat": 50.55, "lon": 7.65}, {"lat": 50.65, "lon": 7.75}]
          }
        ],
        "tags": {"type": "site"}
      }
      """

  Scenario: A user filter returns each element with its own metadata
    The metadata of an element is its version, timestamp and changeset and the
    id and name of its user. The test data uses a meta database, which stores
    this metadata for the current version of each element.

    The query selects the elements of two users and prints the metadata. One
    user has the short name "al". The other has the long name "Bartholomäus
    Longname-Überlang". The elements of the two users are mixed, so the server
    often reads a short name after a long one. Each element has its own version,
    timestamp and changeset, so metadata from the wrong element would show up in
    the result.

    These elements belong to the two users and must be returned:
    - Nodes 1, 3 and 6, way 11 and relation 20 belong to al.
    - Nodes 2 and 5, way 10 and relation 21 belong to Bartholomäus.

    These elements belong to a third user and must not be returned:
    - Node 4 and way 12 belong to carol.

    Given the grid using 0.1 degree spacing with the bottom left at 50.0 7.0
      |   | 2 |   | 4 |   | 6 |
      | 1 |   | 3 |   | 5 |   |
    And a meta database with the elements
      """
      n1 v1 c101 t2020-01-01T00:00:00Z i1 ual Tref=1
      n2 v2 c102 t2020-01-02T00:00:00Z i2 uBartholomäus%20%Longname-Überlang Tref=2
      n3 v3 c103 t2020-01-03T00:00:00Z i1 ual Tref=3
      n4 v4 c104 t2020-01-04T00:00:00Z i3 ucarol Tref=4
      n5 v5 c105 t2020-01-05T00:00:00Z i2 uBartholomäus%20%Longname-Überlang Tref=5
      n6 v6 c106 t2020-01-06T00:00:00Z i1 ual Tref=6
      w10 v7 c107 t2020-01-07T00:00:00Z i2 uBartholomäus%20%Longname-Überlang Tref=10 Nn1,n2,n3
      w11 v8 c108 t2020-01-08T00:00:00Z i1 ual Tref=11 Nn4,n5
      w12 v9 c109 t2020-01-09T00:00:00Z i3 ucarol Tref=12 Nn5,n6
      r20 v10 c110 t2020-01-10T00:00:00Z i1 ual Tref=20 Mw10@
      r21 v11 c111 t2020-01-11T00:00:00Z i2 uBartholomäus%20%Longname-Überlang Tref=21 Mw11@
      """
    When osm3s_query runs the query
      """
      [out:xml];
      (
        nwr(user:"al");
        nwr(user:"Bartholomäus Longname-Überlang");
      );
      out meta;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
      """
      <node id="1" lat="50.0000000" lon="7.0000000"
          version="1" timestamp="2020-01-01T00:00:00Z"
          changeset="101" uid="1" user="al">
        <tag k="ref" v="1"/>
      </node>
      <node id="2" lat="50.1000000" lon="7.1000000"
          version="2" timestamp="2020-01-02T00:00:00Z"
          changeset="102" uid="2" user="Bartholomäus Longname-Überlang">
        <tag k="ref" v="2"/>
      </node>
      <node id="3" lat="50.0000000" lon="7.2000000"
          version="3" timestamp="2020-01-03T00:00:00Z"
          changeset="103" uid="1" user="al">
        <tag k="ref" v="3"/>
      </node>
      <node id="5" lat="50.0000000" lon="7.4000000"
          version="5" timestamp="2020-01-05T00:00:00Z"
          changeset="105" uid="2" user="Bartholomäus Longname-Überlang">
        <tag k="ref" v="5"/>
      </node>
      <node id="6" lat="50.1000000" lon="7.5000000"
          version="6" timestamp="2020-01-06T00:00:00Z"
          changeset="106" uid="1" user="al">
        <tag k="ref" v="6"/>
      </node>
      <way id="10" version="7" timestamp="2020-01-07T00:00:00Z"
          changeset="107" uid="2" user="Bartholomäus Longname-Überlang">
        <nd ref="1"/>
        <nd ref="2"/>
        <nd ref="3"/>
        <tag k="ref" v="10"/>
      </way>
      <way id="11" version="8" timestamp="2020-01-08T00:00:00Z"
          changeset="108" uid="1" user="al">
        <nd ref="4"/>
        <nd ref="5"/>
        <tag k="ref" v="11"/>
      </way>
      <relation id="20" version="10" timestamp="2020-01-10T00:00:00Z"
          changeset="110" uid="1" user="al">
        <member type="way" ref="10" role=""/>
        <tag k="ref" v="20"/>
      </relation>
      <relation id="21" version="11" timestamp="2020-01-11T00:00:00Z"
          changeset="111" uid="2" user="Bartholomäus Longname-Überlang">
        <member type="way" ref="11" role=""/>
        <tag k="ref" v="21"/>
      </relation>
      """

  Scenario: A date setting returns elements as they were at that time
    A query with a date reads the current data and the stored history together.
    This one asks for the bus routes in the middle of 2020. It then uses the ">"
    statement to find the members of these routes and the nodes of the member
    ways. All changes are from the start of 2021, so every element must be
    returned as version 1. The output includes the metadata, because the server
    reads it from the history too.

    The test data uses an attic database, which stores the old versions of the
    elements.

    These elements are bus routes or their members in 2020 and must be returned:
    - Relation 20 gets a new tag value and new members in 2021.
    - Relation 21 and its member way 11 are deleted in 2021.
    - Way 10 gets a new tag value and a new node list in 2021.
    - Node 1 gets a new name in 2021.
    - Node 2 moves in 2021.
    - Nodes 3 and 4 never change.

    These elements must not be returned:
    - Relation 22 is a bus route but is created in 2021.
    - Node 5 becomes part of way 10 in 2021.
    - Node 6 becomes a member of relations 20 and 22 in 2021.

    Given the grid using 0.1 degree spacing with the bottom left at 50.0 7.0
      | 6 |
      | 5 |
      | 4 |
      | 3 |
      | 2 |
      | 1 |
    And an attic database with the elements
      """
      n1 v1 c1 t2020-01-01T00:00:00Z i1 ual Tname=Old
      n2 v1 c1 t2020-01-01T00:00:00Z i1 ual
      n3 v1 c1 t2020-01-01T00:00:00Z i1 ual
      n4 v1 c1 t2020-01-01T00:00:00Z i1 ual
      n5 v1 c1 t2020-01-01T00:00:00Z i1 ual
      n6 v1 c1 t2020-01-01T00:00:00Z i1 ual
      w10 v1 c1 t2020-01-01T00:00:00Z i1 ual Thighway=residential Nn1,n2,n3
      w11 v1 c1 t2020-01-01T00:00:00Z i1 ual Thighway=service Nn3,n4
      r20 v1 c1 t2020-01-01T00:00:00Z i1 ual Ttype=route,route=bus,ref=A Mw10@forward,n4@stop
      r21 v1 c1 t2020-01-01T00:00:00Z i1 ual Ttype=route,route=bus,ref=B Mw11@
      """
    And the grid using 0.1 degree spacing with the bottom left at 50.0 7.0
      | 6 |   |
      | 5 |   |
      | 4 |   |
      | 3 |   |
      |   | 2 |
      | 1 |   |
    And a change with the elements
      """
      n1 v2 c2 t2021-01-01T00:00:00Z i1 ual Tname=New
      n2 v2 c2 t2021-01-01T00:00:00Z i1 ual
      w10 v2 c2 t2021-01-01T00:00:00Z i1 ual Thighway=primary Nn1,n2,n5
      r20 v2 c2 t2021-01-01T00:00:00Z i1 ual Ttype=route,route=bus,ref=A2 Mw10@backward,n6@stop
      r21 v2 c2 t2021-01-01T00:00:00Z i1 ual dD
      w11 v2 c2 t2021-01-01T00:00:00Z i1 ual dD
      r22 v1 c2 t2021-01-01T00:00:00Z i1 ual Ttype=route,route=bus Mn6@
      """
    When osm3s_query runs the query
      """
      [out:json][date:"2020-06-01T00:00:00Z"];
      rel["route"="bus"];
      out meta;
      >;
      out meta;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {
        "type": "relation",
        "id": 20,
        "timestamp": "2020-01-01T00:00:00Z",
        "version": 1,
        "changeset": 1,
        "user": "al",
        "uid": 1,
        "members": [
          {"type": "way", "ref": 10, "role": "forward"},
          {"type": "node", "ref": 4, "role": "stop"}
        ],
        "tags": {"type": "route", "route": "bus", "ref": "A"}
      },
      {
        "type": "relation",
        "id": 21,
        "timestamp": "2020-01-01T00:00:00Z",
        "version": 1,
        "changeset": 1,
        "user": "al",
        "uid": 1,
        "members": [{"type": "way", "ref": 11, "role": ""}],
        "tags": {"type": "route", "route": "bus", "ref": "B"}
      },
      {
        "type": "node",
        "id": 1,
        "lat": 50.0,
        "lon": 7.0,
        "timestamp": "2020-01-01T00:00:00Z",
        "version": 1,
        "changeset": 1,
        "user": "al",
        "uid": 1,
        "tags": {"name": "Old"}
      },
      {
        "type": "node",
        "id": 2,
        "lat": 50.1,
        "lon": 7.0,
        "timestamp": "2020-01-01T00:00:00Z",
        "version": 1,
        "changeset": 1,
        "user": "al",
        "uid": 1
      },
      {
        "type": "node",
        "id": 3,
        "lat": 50.2,
        "lon": 7.0,
        "timestamp": "2020-01-01T00:00:00Z",
        "version": 1,
        "changeset": 1,
        "user": "al",
        "uid": 1
      },
      {
        "type": "node",
        "id": 4,
        "lat": 50.3,
        "lon": 7.0,
        "timestamp": "2020-01-01T00:00:00Z",
        "version": 1,
        "changeset": 1,
        "user": "al",
        "uid": 1
      },
      {
        "type": "way",
        "id": 10,
        "timestamp": "2020-01-01T00:00:00Z",
        "version": 1,
        "changeset": 1,
        "user": "al",
        "uid": 1,
        "nodes": [1, 2, 3],
        "tags": {"highway": "residential"}
      },
      {
        "type": "way",
        "id": 11,
        "timestamp": "2020-01-01T00:00:00Z",
        "version": 1,
        "changeset": 1,
        "user": "al",
        "uid": 1,
        "nodes": [3, 4],
        "tags": {"highway": "service"}
      }
      """

  Scenario: An area filter returns only the nodes inside the area
    Areas are stored in their own files. The server creates one area from each
    boundary relation. The query stores the area with the name Alpha in set a.
    It then searches for the cafes in that area.

    The grid shows two square areas. Alpha has the corners 1 to 4, and Gamma has
    the corners 9 to 12. Nodes 20 to 23 are cafes.

    These cafes are in Alpha and must be returned:
    - Nodes 20 and 21.

    These cafes are not in Alpha and must not be returned:
    - Node 22 is in Gamma.
    - Node 23 is between Alpha and Gamma.

    Given the grid using 0.1 degree spacing with the bottom left at 50.0 7.0
      | 4 |  |    |  |    | 3 |    | 12 |    | 11 |
      |   |  |    |  | 21 |   |    |    |    |    |
      |   |  |    |  |    |   |    |    |    |    |
      |   |  | 20 |  |    |   | 23 |    | 22 |    |
      |   |  |    |  |    |   |    |    |    |    |
      | 1 |  |    |  |    | 2 |    | 9  |    | 10 |
    And a base database with the elements
      """
      # The corners of Alpha
      n1
      n2
      n3
      n4
      # The corners of Gamma
      n9
      n10
      n11
      n12
      # The cafes
      n20 Tamenity=cafe
      n21 Tamenity=cafe
      n22 Tamenity=cafe
      n23 Tamenity=cafe

      # The outlines of Alpha and Gamma
      w101 Nn1,n2,n3,n4,n1
      w103 Nn9,n10,n11,n12,n9

      r201 Ttype=boundary,boundary=administrative,name=Alpha,admin_level=4 Mw101@outer
      r203 Ttype=boundary,boundary=administrative,name=Gamma,admin_level=4 Mw103@outer
      """
    And areas generated with areas.osm3s
    When osm3s_query runs the query
      """
      [out:json];
      area["name"="Alpha"]->.a;
      node(area.a)["amenity"="cafe"];
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {
        "type": "node",
        "id": 20,
        "lat": 50.2,
        "lon": 7.2,
        "tags": {"amenity": "cafe"}
      },
      {
        "type": "node",
        "id": 21,
        "lat": 50.4,
        "lon": 7.4,
        "tags": {"amenity": "cafe"}
      }
      """

  Scenario: A search at a point finds the areas and closed ways that cover it
    Areas are stored in their own files. The server creates one area from each
    boundary relation. The id of the area is the relation id plus 3600000000.

    The query uses is_in to find everything that covers the point at latitude
    50.2, longitude 7.2. This statement returns areas and also closed ways,
    which are ways that end where they start.

    The grid shows three square areas. Alpha has the corners 1 to 4. Beta has
    the corners 5 to 8 and is inside Alpha. The point is at the center of Beta.
    Gamma has the corners 9 to 12 and is separate.

    These elements cover the point and must be returned:
    - The areas Alpha and Beta.
    - Ways 101 and 102, which are the outlines of Alpha and Beta.

    These elements are elsewhere and must not be returned:
    - The area Gamma and its outline, way 103.

    Given the grid using 0.1 degree spacing with the bottom left at 50.0 7.0
      | 4 |   |  |   |  | 3 |  | 12 |  | 11 |
      |   |   |  |   |  |   |  |    |  |    |
      |   | 8 |  | 7 |  |   |  |    |  |    |
      |   |   |  |   |  |   |  |    |  |    |
      |   | 5 |  | 6 |  |   |  |    |  |    |
      | 1 |   |  |   |  | 2 |  | 9  |  | 10 |
    And a base database with the elements
      """
      # The corners of Alpha
      n1
      n2
      n3
      n4
      # The corners of Beta
      n5
      n6
      n7
      n8
      # The corners of Gamma
      n9
      n10
      n11
      n12

      # The outlines of Alpha, Beta and Gamma
      w101 Nn1,n2,n3,n4,n1
      w102 Nn5,n6,n7,n8,n5
      w103 Nn9,n10,n11,n12,n9

      r201 Ttype=boundary,boundary=administrative,name=Alpha,admin_level=4 Mw101@outer
      r202 Ttype=boundary,boundary=administrative,name=Beta,admin_level=8 Mw102@outer
      r203 Ttype=boundary,boundary=administrative,name=Gamma,admin_level=4 Mw103@outer
      """
    And areas generated with areas.osm3s
    When osm3s_query runs the query
      """
      [out:json];
      is_in(50.2,7.2);
      out tags;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 101},
      {"type": "way", "id": 102},
      {
        "type": "area",
        "id": 3600000201,
        "tags": {
          "type": "boundary",
          "boundary": "administrative",
          "name": "Alpha",
          "admin_level": "4"
        }
      },
      {
        "type": "area",
        "id": 3600000202,
        "tags": {
          "type": "boundary",
          "boundary": "administrative",
          "name": "Beta",
          "admin_level": "8"
        }
      }
      """
