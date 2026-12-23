Feature: Queries that filter by tags return exactly the matching elements
  To apply a tag filter or to print tags, the server repeatedly looks up
  element ids in sorted lists. The pull request replaces the search method for
  these lookups with a faster one. It is not meant to change any result.

  A faulty lookup could miss an id or find one that isn't in the list. A query
  would then lack matching elements, return wrong ones or lose tags in the
  output. Such faults typically depend on the length of the list and on the
  position of the id. The matches are therefore spread over the first, middle
  and last ids, with elements that don't match between them.

  All scenarios guard against a regression. Each covers a different kind of
  query that uses the lookup.
  Reference: https://github.com/fossgis/Overpass-API/pull/14

  Some queries search in a bounding box. The four numbers of a box are its
  south, west, north and east edges, in that order.

  Scenario: A key and value filter in a bounding box finds only the matches
    The query asks for all benches in a box. The box extends from latitude 51 to
    52 and from longitude 7.0 to 7.02.

    The nodes form groups of 1, 2, 3 and 13 at four latitudes. The groups are
    far enough apart that the server handles each one as a separate list. This
    tests short lists and a longer one. In the grid, each cell in the first
    column is a group. The nodes of a group share one position.

    These nodes are benches in the box and must be returned:
    - Nodes 1, 2, 6, 7, 8, 11, 13, 14, 17 and 19. Each has its own ref value,
      which shows that every node keeps its own tags.

    These nodes must not be returned:
    - Nodes 3, 4, 9 and 15 are cafes.
    - Nodes 10 and 16 have only a name.
    - Nodes 5, 12 and 18 have no tags.
    - Node 20 is a bench but lies east of the box.

    Given the grid using 0.3 degree spacing with the bottom left at 51.01 7.01
      | 7 8 9 10 11 12 13 14 15 16 17 18 19 |    |
      | 4 5 6                               |    |
      | 2 3                                 |    |
      | 1                                   | 20 |
    And a base database with the elements
      """
      # Group of 1
      n1 Tamenity=bench,ref=r1

      # Group of 2
      n2 Tamenity=bench,ref=r2
      n3 Tamenity=cafe

      # Group of 3
      n4 Tamenity=cafe
      n5
      n6 Tamenity=bench,ref=r6

      # Group of 13
      n7 Tamenity=bench,ref=r7
      n8 Tamenity=bench,ref=r8
      n9 Tamenity=cafe
      n10 Tname=x
      n11 Tamenity=bench,ref=r11
      n12
      n13 Tamenity=bench,ref=r13
      n14 Tamenity=bench,ref=r14
      n15 Tamenity=cafe
      n16 Tname=x
      n17 Tamenity=bench,ref=r17
      n18
      n19 Tamenity=bench,ref=r19

      # East of the box
      n20 Tamenity=bench,ref=r20
      """
    When osm3s_query runs the query
      """
      [out:json];
      node["amenity"="bench"](51.0,7.0,52.0,7.02);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 1, "lat": 51.01, "lon": 7.01,
       "tags": {"amenity": "bench", "ref": "r1"}},
      {"type": "node", "id": 2, "lat": 51.31, "lon": 7.01,
       "tags": {"amenity": "bench", "ref": "r2"}},
      {"type": "node", "id": 6, "lat": 51.61, "lon": 7.01,
       "tags": {"amenity": "bench", "ref": "r6"}},
      {"type": "node", "id": 7, "lat": 51.91, "lon": 7.01,
       "tags": {"amenity": "bench", "ref": "r7"}},
      {"type": "node", "id": 8, "lat": 51.91, "lon": 7.01,
       "tags": {"amenity": "bench", "ref": "r8"}},
      {"type": "node", "id": 11, "lat": 51.91, "lon": 7.01,
       "tags": {"amenity": "bench", "ref": "r11"}},
      {"type": "node", "id": 13, "lat": 51.91, "lon": 7.01,
       "tags": {"amenity": "bench", "ref": "r13"}},
      {"type": "node", "id": 14, "lat": 51.91, "lon": 7.01,
       "tags": {"amenity": "bench", "ref": "r14"}},
      {"type": "node", "id": 17, "lat": 51.91, "lon": 7.01,
       "tags": {"amenity": "bench", "ref": "r17"}},
      {"type": "node", "id": 19, "lat": 51.91, "lon": 7.01,
       "tags": {"amenity": "bench", "ref": "r19"}}
      """

  Scenario: A tag filter on the areas at a point returns only tagged matches
    Areas have their own tag filter code. The query uses is_in to find all areas
    that cover the point at latitude 51.015, longitude 7.015. It then keeps the
    areas with the tag boundary=test.

    The server creates one area from each relation. The id of the area is the
    relation id plus 3600000000. Relations 201 to 208 are squares. The grid
    shows the corners of the squares. The first digit of a corner is the number
    of the square, so nodes 11 to 14 are the corners of the first square,
    relation 201. The first seven squares are nested around the point. The point
    is at the empty center of the first square.

    These squares cover the point, have the tag and must be returned:
    - Relations 201, 203, 204 and 207.

    These squares must not be returned:
    - Relations 202 and 206 have another boundary value.
    - Relation 205 has no boundary tag.
    - Relation 208 has the tag but lies beside the point.

    Given the grid using 0.001 degree spacing with the bottom left at 51.008 7.008
      | 74 |    |    |    |    |    |    |    |    |    |    |    |    |    | 73 |    |    |
      |    | 64 |    |    |    |    |    |    |    |    |    |    |    | 63 |    |    |    |
      |    |    | 54 |    |    |    |    |    |    |    |    |    | 53 |    |    |    |    |
      |    |    |    | 44 |    |    |    |    |    |    |    | 43 |    |    |    |    |    |
      |    |    |    |    | 34 |    |    |    |    |    | 33 |    |    |    |    |    |    |
      |    |    |    |    |    | 24 |    |    |    | 23 |    |    |    |    |    |    |    |
      |    |    |    |    |    |    | 14 |    | 13 |    |    |    |    |    |    | 84 | 83 |
      |    |    |    |    |    |    |    |    |    |    |    |    |    |    |    |    |    |
      |    |    |    |    |    |    | 11 |    | 12 |    |    |    |    |    |    | 81 | 82 |
      |    |    |    |    |    | 21 |    |    |    | 22 |    |    |    |    |    |    |    |
      |    |    |    |    | 31 |    |    |    |    |    | 32 |    |    |    |    |    |    |
      |    |    |    | 41 |    |    |    |    |    |    |    | 42 |    |    |    |    |    |
      |    |    | 51 |    |    |    |    |    |    |    |    |    | 52 |    |    |    |    |
      |    | 61 |    |    |    |    |    |    |    |    |    |    |    | 62 |    |    |    |
      | 71 |    |    |    |    |    |    |    |    |    |    |    |    |    | 72 |    |    |
    And a base database with the elements
      """
      # The corners of the squares, at their positions in the grid
      n11
      n12
      n13
      n14
      n21
      n22
      n23
      n24
      n31
      n32
      n33
      n34
      n41
      n42
      n43
      n44
      n51
      n52
      n53
      n54
      n61
      n62
      n63
      n64
      n71
      n72
      n73
      n74
      n81
      n82
      n83
      n84

      # The outlines of the squares
      w101 Nn11,n12,n13,n14,n11
      w102 Nn21,n22,n23,n24,n21
      w103 Nn31,n32,n33,n34,n31
      w104 Nn41,n42,n43,n44,n41
      w105 Nn51,n52,n53,n54,n51
      w106 Nn61,n62,n63,n64,n61
      w107 Nn71,n72,n73,n74,n71
      w108 Nn81,n82,n83,n84,n81

      # The squares
      r201 Ttype=multipolygon,name=a1,boundary=test Mw101@outer
      r202 Ttype=multipolygon,name=a2,boundary=other Mw102@outer
      r203 Ttype=multipolygon,name=a3,boundary=test Mw103@outer
      r204 Ttype=multipolygon,name=a4,boundary=test Mw104@outer
      r205 Ttype=multipolygon,name=a5 Mw105@outer
      r206 Ttype=multipolygon,name=a6,boundary=other Mw106@outer
      r207 Ttype=multipolygon,name=a7,boundary=test Mw107@outer
      r208 Ttype=multipolygon,name=a8,boundary=test Mw108@outer
      """
    And areas generated with areas.osm3s
    When osm3s_query runs the query
      """
      [out:json];
      is_in(51.015,7.015);
      area._["boundary"="test"];
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "area", "id": 3600000201,
       "tags": {"type": "multipolygon", "name": "a1", "boundary": "test"}},
      {"type": "area", "id": 3600000203,
       "tags": {"type": "multipolygon", "name": "a3", "boundary": "test"}},
      {"type": "area", "id": 3600000204,
       "tags": {"type": "multipolygon", "name": "a4", "boundary": "test"}},
      {"type": "area", "id": 3600000207,
       "tags": {"type": "multipolygon", "name": "a7", "boundary": "test"}}
      """

  Scenario: A filter on key and value patterns returns only the matching nodes
    The query asks for nodes that have a tag with a key that starts with "name"
    and a value that starts with "A". Both must be true of the same tag. No
    other tag filter narrows the candidates first.

    These nodes have a matching tag and must be returned:
    - Nodes 1, 6 and 11 match through the name key.
    - Node 4 matches through the name:en key, although its name doesn't match.
    - Node 8 matches through the name_1 key.

    These nodes must not be returned:
    - Nodes 3, 7 and 10 have a matching value but the wrong key.
    - Node 2 has a value that starts with "B".
    - Node 9 has a value that starts with a lower-case "a".
    - Node 5 has no tags.

    The "out qt" statement prints elements in order of their location instead of
    their id. It collects the tags separately from a plain "out" statement. All
    nodes share one position, so they still appear in the order of their ids.

    Given the grid with the bottom left at 51.01 7.01
      | 1 2 3 4 5 6 7 8 9 10 11 |
    And a base database with the elements
      """
      n1 Tname=Alpha
      n2 Tname=Beta
      n3 Tref=A1
      n4 Tname:en=Apple,name=Zed
      n5
      n6 Tname=Axe,shop=bakery
      n7 Told_name=Ash
      n8 Tname_1=Arc
      n9 Tname=alpha
      n10 Tshop=Aldi
      n11 Tname=Ant
      """
    When osm3s_query runs the query
      """
      [out:json];
      node[~"^name"~"^A"](51.0,7.0,51.1,7.02);
      out qt;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 1, "lat": 51.01, "lon": 7.01,
       "tags": {"name": "Alpha"}},
      {"type": "node", "id": 4, "lat": 51.01, "lon": 7.01,
       "tags": {"name:en": "Apple", "name": "Zed"}},
      {"type": "node", "id": 6, "lat": 51.01, "lon": 7.01,
       "tags": {"name": "Axe", "shop": "bakery"}},
      {"type": "node", "id": 8, "lat": 51.01, "lon": 7.01,
       "tags": {"name_1": "Arc"}},
      {"type": "node", "id": 11, "lat": 51.01, "lon": 7.01,
       "tags": {"name": "Ant"}}
      """

  Scenario: A negated tag filter on a past date uses the tags held then
    The query asks for benches in June 2020 that are not closed. The filter
    state!=closed keeps nodes with another state value and nodes without the
    state key. Some tags change in January 2021. The query must use the tags
    from 2020 and print them.

    These nodes are not closed in 2020 and must be returned:
    - Nodes 1 and 9 are open and become closed in 2021.
    - Node 4 never has a state.
    - Node 5 is always open.
    - Node 6 has no state and becomes closed in 2021.
    - Node 8 is open and loses its state in 2021.

    These nodes are closed in 2020 and must not be returned:
    - Node 2 becomes open in 2021.
    - Node 3 is always closed.
    - Node 7 loses its state in 2021.

    The query needs the old tags, so the test data uses an attic database. It
    stores the old versions of the elements.

    Given the grid with the bottom left at 51.01 7.01
      | 1 2 3 4 5 6 7 8 9 |
    And an attic database with the elements
      """
      n1 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=open
      n2 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=closed
      n3 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=closed
      n4 v1 t2020-01-01T00:00:00Z Tamenity=bench
      n5 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=open
      n6 v1 t2020-01-01T00:00:00Z Tamenity=bench
      n7 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=closed
      n8 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=open
      n9 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=open
      """
    And a change with the elements
      """
      n1 v2 t2021-01-01T00:00:00Z Tamenity=bench,state=closed
      n2 v2 t2021-01-01T00:00:00Z Tamenity=bench,state=open
      n6 v2 t2021-01-01T00:00:00Z Tamenity=bench,state=closed
      n7 v2 t2021-01-01T00:00:00Z Tamenity=bench
      n8 v2 t2021-01-01T00:00:00Z Tamenity=bench
      n9 v2 t2021-01-01T00:00:00Z Tamenity=bench,state=closed
      """
    When osm3s_query runs the query
      """
      [out:json][date:"2020-06-01T00:00:00Z"];
      node["amenity"="bench"]["state"!="closed"](51.0,7.0,51.1,7.02);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 1, "lat": 51.01, "lon": 7.01,
       "tags": {"amenity": "bench", "state": "open"}},
      {"type": "node", "id": 4, "lat": 51.01, "lon": 7.01,
       "tags": {"amenity": "bench"}},
      {"type": "node", "id": 5, "lat": 51.01, "lon": 7.01,
       "tags": {"amenity": "bench", "state": "open"}},
      {"type": "node", "id": 6, "lat": 51.01, "lon": 7.01,
       "tags": {"amenity": "bench"}},
      {"type": "node", "id": 8, "lat": 51.01, "lon": 7.01,
       "tags": {"amenity": "bench", "state": "open"}},
      {"type": "node", "id": 9, "lat": 51.01, "lon": 7.01,
       "tags": {"amenity": "bench", "state": "open"}}
      """

  Scenario: A comparison of two dates reports only nodes whose name differs
    The adiff setting compares the data at a past date with the current data.
    The date is in June 2020, and all changes are from January 2021. The compare
    statement keeps only the elements for which a given value differs, here the
    value of the name key. For each of these, the output shows the old and the
    new state.

    These nodes must be reported:
    - Nodes 1, 4 and 7 get a new name.
    - Node 8 is created after the date.

    These nodes must not be reported:
    - Nodes 2 and 5 never change.
    - Node 3 has a new version that only adds a ref tag.
    - Node 6 has a new version that only moves it.

    The query needs the old names, so the test data uses an attic database. It
    stores the old versions of the elements.

    # The order of records and of tags is unspecified. The step compares both
    # in sequence, so this lists records by id and tags in the observed order.
    Given the grid using 0.0005 degree spacing with the bottom left at 51.01 7.01
      |               |   |
      | 1 2 3 4 5 6 7 |   |
    And an attic database with the elements
      """
      n1 v1 t2020-01-01T00:00:00Z Tamenity=bench,name=old1
      n2 v1 t2020-01-01T00:00:00Z Tamenity=bench,name=old2
      n3 v1 t2020-01-01T00:00:00Z Tamenity=bench,name=old3
      n4 v1 t2020-01-01T00:00:00Z Tamenity=bench,name=old4
      n5 v1 t2020-01-01T00:00:00Z Tamenity=bench,name=old5
      n6 v1 t2020-01-01T00:00:00Z Tamenity=bench,name=old6
      n7 v1 t2020-01-01T00:00:00Z Tamenity=bench,name=old7
      """
    And the grid using 0.0005 degree spacing with the bottom left at 51.01 7.01
      |               | 6 |
      | 1 2 3 4 5 7 8 |   |
    And a change with the elements
      """
      n1 v2 t2021-01-01T00:00:00Z Tamenity=bench,name=new1
      n3 v2 t2021-01-01T00:00:00Z Tamenity=bench,name=old3,ref=r
      n4 v2 t2021-01-01T00:00:00Z Tamenity=bench,name=new4
      n6 v2 t2021-01-01T00:00:00Z Tamenity=bench,name=old6
      n7 v2 t2021-01-01T00:00:00Z Tamenity=bench,name=new7
      n8 v1 t2021-01-01T00:00:00Z Tamenity=bench,name=new8
      """
    When osm3s_query runs the query
      """
      [adiff:"2020-06-01T00:00:00Z"];
      node["amenity"="bench"](51.0,7.0,51.1,7.02);
      compare(delta:t["name"]);
      out;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements in this order
      """
      <action type="modify">
        <old>
          <node id="1" lat="51.0100000" lon="7.0100000">
            <tag k="name" v="old1"/>
            <tag k="amenity" v="bench"/>
          </node>
        </old>
        <new>
          <node id="1" lat="51.0100000" lon="7.0100000">
            <tag k="amenity" v="bench"/>
            <tag k="name" v="new1"/>
          </node>
        </new>
      </action>
      <action type="modify">
        <old>
          <node id="4" lat="51.0100000" lon="7.0100000">
            <tag k="name" v="old4"/>
            <tag k="amenity" v="bench"/>
          </node>
        </old>
        <new>
          <node id="4" lat="51.0100000" lon="7.0100000">
            <tag k="amenity" v="bench"/>
            <tag k="name" v="new4"/>
          </node>
        </new>
      </action>
      <action type="modify">
        <old>
          <node id="7" lat="51.0100000" lon="7.0100000">
            <tag k="name" v="old7"/>
            <tag k="amenity" v="bench"/>
          </node>
        </old>
        <new>
          <node id="7" lat="51.0100000" lon="7.0100000">
            <tag k="amenity" v="bench"/>
            <tag k="name" v="new7"/>
          </node>
        </new>
      </action>
      <action type="create">
        <node id="8" lat="51.0100000" lon="7.0100000">
          <tag k="amenity" v="bench"/>
          <tag k="name" v="new8"/>
        </node>
      </action>
      """
