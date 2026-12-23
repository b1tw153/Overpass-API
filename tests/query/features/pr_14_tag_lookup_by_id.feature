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

  Scenario: A key and value filter in a bounding box finds only the matches
    The nodes form groups of 1, 2, 3 and 13 at four latitudes. The groups are
    far enough apart that the server handles each one as a separate list. This
    tests short lists and a longer one. The nodes between the benches are cafes,
    have only a name or have no tags. Node 20 is a bench but lies east of the
    box. Each bench has its own ref value, which shows that every node keeps its
    own tags.

    Given a base database with the elements
      """
      n1 Tamenity=bench,ref=r1 x7.01 y51.01
      n2 Tamenity=bench,ref=r2 x7.01 y51.31
      n3 Tamenity=cafe x7.01 y51.31
      n4 Tamenity=cafe x7.01 y51.61
      n5 x7.01 y51.61
      n6 Tamenity=bench,ref=r6 x7.01 y51.61
      n7 Tamenity=bench,ref=r7 x7.01 y51.91
      n8 Tamenity=bench,ref=r8 x7.01 y51.91
      n9 Tamenity=cafe x7.01 y51.91
      n10 Tname=x x7.01 y51.91
      n11 Tamenity=bench,ref=r11 x7.01 y51.91
      n12 x7.01 y51.91
      n13 Tamenity=bench,ref=r13 x7.01 y51.91
      n14 Tamenity=bench,ref=r14 x7.01 y51.91
      n15 Tamenity=cafe x7.01 y51.91
      n16 Tname=x x7.01 y51.91
      n17 Tamenity=bench,ref=r17 x7.01 y51.91
      n18 x7.01 y51.91
      n19 Tamenity=bench,ref=r19 x7.01 y51.91
      n20 Tamenity=bench,ref=r20 x7.05 y51.01
      """
    When I run the query with osm3s_query
      """
      [out:json];
      node["amenity"="bench"](51.0,7.0,52.0,7.02);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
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
    Areas have their own tag filter code. Relations 1 to 8 are squares that
    become areas. The area id is the relation id plus 3600000000. Squares 1 to 7
    are nested around the point (51.015,7.015), so is_in finds all of them. The
    filter must then drop squares 2 and 6, which have another boundary value,
    and square 5, which has none. Square 8 has the right tag but lies beside the
    point.

    Given a base database with the elements
      """
      n11 x7.014 y51.014
      n12 x7.016 y51.014
      n13 x7.016 y51.016
      n14 x7.014 y51.016
      n21 x7.013 y51.013
      n22 x7.017 y51.013
      n23 x7.017 y51.017
      n24 x7.013 y51.017
      n31 x7.012 y51.012
      n32 x7.018 y51.012
      n33 x7.018 y51.018
      n34 x7.012 y51.018
      n41 x7.011 y51.011
      n42 x7.019 y51.011
      n43 x7.019 y51.019
      n44 x7.011 y51.019
      n51 x7.010 y51.010
      n52 x7.020 y51.010
      n53 x7.020 y51.020
      n54 x7.010 y51.020
      n61 x7.009 y51.009
      n62 x7.021 y51.009
      n63 x7.021 y51.021
      n64 x7.009 y51.021
      n71 x7.008 y51.008
      n72 x7.022 y51.008
      n73 x7.022 y51.022
      n74 x7.008 y51.022
      n81 x7.023 y51.014
      n82 x7.024 y51.014
      n83 x7.024 y51.016
      n84 x7.023 y51.016
      w1 Nn11,n12,n13,n14,n11
      w2 Nn21,n22,n23,n24,n21
      w3 Nn31,n32,n33,n34,n31
      w4 Nn41,n42,n43,n44,n41
      w5 Nn51,n52,n53,n54,n51
      w6 Nn61,n62,n63,n64,n61
      w7 Nn71,n72,n73,n74,n71
      w8 Nn81,n82,n83,n84,n81
      r1 Ttype=multipolygon,name=a1,boundary=test Mw1@outer
      r2 Ttype=multipolygon,name=a2,boundary=other Mw2@outer
      r3 Ttype=multipolygon,name=a3,boundary=test Mw3@outer
      r4 Ttype=multipolygon,name=a4,boundary=test Mw4@outer
      r5 Ttype=multipolygon,name=a5 Mw5@outer
      r6 Ttype=multipolygon,name=a6,boundary=other Mw6@outer
      r7 Ttype=multipolygon,name=a7,boundary=test Mw7@outer
      r8 Ttype=multipolygon,name=a8,boundary=test Mw8@outer
      """
    And area generation using areas.osm3s
    When I run the query with osm3s_query
      """
      [out:json];
      is_in(51.015,7.015);
      area._["boundary"="test"];
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "area", "id": 3600000001,
       "tags": {"type": "multipolygon", "name": "a1", "boundary": "test"}},
      {"type": "area", "id": 3600000003,
       "tags": {"type": "multipolygon", "name": "a3", "boundary": "test"}},
      {"type": "area", "id": 3600000004,
       "tags": {"type": "multipolygon", "name": "a4", "boundary": "test"}},
      {"type": "area", "id": 3600000007,
       "tags": {"type": "multipolygon", "name": "a7", "boundary": "test"}}
      """

  Scenario: A key regular expression filter alone returns matches by quadtile
    The filter needs a key that starts with "name" and a value that starts with
    "A" in the same tag. No other tag filter narrows the candidates first. Node
    4 matches through name:en, although its name does not match. Node 8 matches
    through name_1. Nodes 3, 7 and 10 have a matching value but the wrong key.
    Node 2 has the wrong value, and the value of node 9 starts with a lower-case
    "a". Node 5 has no tags. The "out qt" statement prints elements by quadtile,
    which is an order by location. It collects the tags separately from a plain
    "out". All nodes share one position, so the quadtile order is the id order.

    Given a base database with the elements
      """
      n1 Tname=Alpha x7.01 y51.01
      n2 Tname=Beta x7.01 y51.01
      n3 Tref=A1 x7.01 y51.01
      n4 Tname:en=Apple,name=Zed x7.01 y51.01
      n5 x7.01 y51.01
      n6 Tname=Axe,shop=bakery x7.01 y51.01
      n7 Told_name=Ash x7.01 y51.01
      n8 Tname_1=Arc x7.01 y51.01
      n9 Tname=alpha x7.01 y51.01
      n10 Tshop=Aldi x7.01 y51.01
      n11 Tname=Ant x7.01 y51.01
      """
    When I run the query with osm3s_query
      """
      [out:json];
      node[~"^name"~"^A"](51.0,7.0,51.1,7.02);
      out qt;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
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
    The query asks for mid-2020, before the tags change in 2021. The negated
    filter keeps nodes with another state value and nodes without the key. Nodes
    1, 6 and 9 become closed later and node 8 loses its state later. All four
    must be returned with their tags from 2020. Nodes 4 and 5 never change and
    also match. Nodes 2, 3 and 7 are closed in 2020 and must not be returned.
    Nodes 2 and 7 would match with their current tags.

    Given a attic database with the elements
      """
      n1 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=open x7.01 y51.01
      n2 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=closed x7.01 y51.01
      n3 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=closed x7.01 y51.01
      n4 v1 t2020-01-01T00:00:00Z Tamenity=bench x7.01 y51.01
      n5 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=open x7.01 y51.01
      n6 v1 t2020-01-01T00:00:00Z Tamenity=bench x7.01 y51.01
      n7 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=closed x7.01 y51.01
      n8 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=open x7.01 y51.01
      n9 v1 t2020-01-01T00:00:00Z Tamenity=bench,state=open x7.01 y51.01
      """
    And a change with the elements
      """
      n1 v2 t2021-01-01T00:00:00Z Tamenity=bench,state=closed x7.01 y51.01
      n2 v2 t2021-01-01T00:00:00Z Tamenity=bench,state=open x7.01 y51.01
      n6 v2 t2021-01-01T00:00:00Z Tamenity=bench,state=closed x7.01 y51.01
      n7 v2 t2021-01-01T00:00:00Z Tamenity=bench x7.01 y51.01
      n8 v2 t2021-01-01T00:00:00Z Tamenity=bench x7.01 y51.01
      n9 v2 t2021-01-01T00:00:00Z Tamenity=bench,state=closed x7.01 y51.01
      """
    When I run the query with osm3s_query
      """
      [out:json][date:"2020-06-01T00:00:00Z"];
      node["amenity"="bench"]["state"!="closed"](51.0,7.0,51.1,7.02);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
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

  Scenario: A delta comparison reports only elements whose value differs
    The adiff setting compares the data at a past date with the current data.
    The compare statement with "delta" keeps only the elements for which the
    given value differs, here the name. Nodes 1, 4 and 7 get a new name, and
    node 8 is created after the date. Nodes 3 and 6 also have a new version, but
    it only adds a ref tag or moves the node. They must not be reported. Nodes 2
    and 5 never change.

    # The order of records and of tags is unspecified. The step compares both
    # in sequence, so this lists records by id and tags in the observed order.
    Given a attic database with the elements
      """
      n1 v1 t2020-01-01T00:00:00Z c1 i1 utester Tamenity=bench,name=a1 x7.01 y51.01
      n2 v1 t2020-01-01T00:00:00Z c1 i1 utester Tamenity=bench,name=a2 x7.01 y51.01
      n3 v1 t2020-01-01T00:00:00Z c1 i1 utester Tamenity=bench,name=a3 x7.01 y51.01
      n4 v1 t2020-01-01T00:00:00Z c1 i1 utester Tamenity=bench,name=a4 x7.01 y51.01
      n5 v1 t2020-01-01T00:00:00Z c1 i1 utester Tamenity=bench,name=a5 x7.01 y51.01
      n6 v1 t2020-01-01T00:00:00Z c1 i1 utester Tamenity=bench,name=a6 x7.01 y51.01
      n7 v1 t2020-01-01T00:00:00Z c1 i1 utester Tamenity=bench,name=a7 x7.01 y51.01
      """
    And a change with the elements
      """
      n1 v2 t2021-01-01T00:00:00Z c2 i1 utester Tamenity=bench,name=b1 x7.01 y51.01
      n3 v2 t2021-01-01T00:00:00Z c2 i1 utester Tamenity=bench,name=a3,ref=r x7.01 y51.01
      n4 v2 t2021-01-01T00:00:00Z c2 i1 utester Tamenity=bench,name=b4 x7.01 y51.01
      n6 v2 t2021-01-01T00:00:00Z c2 i1 utester Tamenity=bench,name=a6 x7.0105 y51.0105
      n7 v2 t2021-01-01T00:00:00Z c2 i1 utester Tamenity=bench,name=b7 x7.01 y51.01
      n8 v1 t2021-01-01T00:00:00Z c2 i1 utester Tamenity=bench,name=new x7.01 y51.01
      """
    When I run the query with osm3s_query
      """
      [adiff:"2020-06-01T00:00:00Z"];
      node["amenity"="bench"](51.0,7.0,51.1,7.02);
      compare(delta:t["name"]);
      out meta;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <action type="modify">
        <old>
          <node id="1" lat="51.0100000" lon="7.0100000" version="1"
              timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1"
              user="tester">
            <tag k="name" v="a1"/>
            <tag k="amenity" v="bench"/>
          </node>
        </old>
        <new>
          <node id="1" lat="51.0100000" lon="7.0100000" version="2"
              timestamp="2021-01-01T00:00:00Z" changeset="2" uid="1"
              user="tester">
            <tag k="amenity" v="bench"/>
            <tag k="name" v="b1"/>
          </node>
        </new>
      </action>
      <action type="modify">
        <old>
          <node id="4" lat="51.0100000" lon="7.0100000" version="1"
              timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1"
              user="tester">
            <tag k="name" v="a4"/>
            <tag k="amenity" v="bench"/>
          </node>
        </old>
        <new>
          <node id="4" lat="51.0100000" lon="7.0100000" version="2"
              timestamp="2021-01-01T00:00:00Z" changeset="2" uid="1"
              user="tester">
            <tag k="amenity" v="bench"/>
            <tag k="name" v="b4"/>
          </node>
        </new>
      </action>
      <action type="modify">
        <old>
          <node id="7" lat="51.0100000" lon="7.0100000" version="1"
              timestamp="2020-01-01T00:00:00Z" changeset="1" uid="1"
              user="tester">
            <tag k="name" v="a7"/>
            <tag k="amenity" v="bench"/>
          </node>
        </old>
        <new>
          <node id="7" lat="51.0100000" lon="7.0100000" version="2"
              timestamp="2021-01-01T00:00:00Z" changeset="2" uid="1"
              user="tester">
            <tag k="amenity" v="bench"/>
            <tag k="name" v="b7"/>
          </node>
        </new>
      </action>
      <action type="create">
        <node id="8" lat="51.0100000" lon="7.0100000" version="1"
            timestamp="2021-01-01T00:00:00Z" changeset="2" uid="1"
            user="tester">
          <tag k="amenity" v="bench"/>
          <tag k="name" v="new"/>
        </node>
      </action>
      """
