Feature: Tag filters return every element that satisfies all of them
  A query with several tag filters returns exactly the elements that satisfy
  every filter.

  The server applies the filters one after the other. Each filter works on the
  ids that the previous one kept, and it needs these ids in sorted order. The
  previous filter can deliver them in the order of the tag values instead. The
  pull request makes the server faster by sorting the ids only if they are out
  of order. If a needed sort were skipped, matching elements would be missing
  from the result.

  The data is made to need the sort. The values of the key alpha run backwards
  while the ids run forwards, so the order by value is not the order by id. The
  elements are close together, because the server sorts the ids of each map
  tile separately.

  All scenarios guard against a regression. The pull request is not meant to
  change any result.
  Reference: https://github.com/fossgis/Overpass-API/pull/15

  In the queries, the filter "[alpha]" keeps the elements that have the key
  alpha, whatever its value. Most queries search in a bounding box. It extends
  from latitude 51.49 to 51.51 and from longitude 7.49 to 7.51. The query gives
  the south, west, north and east edges, in that order.

  Scenario: Two key filters in a bounding box return all matching nodes
    This is the simplest query that needs the sort. The alpha filter delivers
    the nodes in the order of their alpha values, which is the reverse of their
    id order. The server must sort the ids before it applies the beta filter.

    These nodes are in the box, have both keys and must be returned:
    - Nodes 101 to 106 have alpha values that run from f down to a.

    These nodes each fail one condition and must not be returned:
    - Node 107 lacks beta.
    - Node 108 lacks alpha.
    - Node 109 has both keys but is north of the box.

    Given the grid using 0.0001 degree spacing with the bottom left at 51.5001 7.5001
      | 101 | 102 | 103 | 104 | 105 | 106 | 107 | 108 |
    And a base database with the elements
      """
      n101 Talpha=f,beta=yes
      n102 Talpha=e,beta=yes
      n103 Talpha=d,beta=yes
      n104 Talpha=c,beta=yes
      n105 Talpha=b,beta=yes
      n106 Talpha=a,beta=yes

      # Nodes that must not be returned
      n107 Talpha=a
      n108 Tbeta=yes
      # North of the box, outside the grid
      n109 Talpha=c,beta=yes x7.5005 y51.5200
      """
    When osm3s_query runs the query
      """
      [out:json];
      node[alpha][beta](51.49,7.49,51.51,7.51);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 101, "lat": 51.5001, "lon": 7.5001,
       "tags": {"alpha": "f", "beta": "yes"}},
      {"type": "node", "id": 102, "lat": 51.5001, "lon": 7.5002,
       "tags": {"alpha": "e", "beta": "yes"}},
      {"type": "node", "id": 103, "lat": 51.5001, "lon": 7.5003,
       "tags": {"alpha": "d", "beta": "yes"}},
      {"type": "node", "id": 104, "lat": 51.5001, "lon": 7.5004,
       "tags": {"alpha": "c", "beta": "yes"}},
      {"type": "node", "id": 105, "lat": 51.5001, "lon": 7.5005,
       "tags": {"alpha": "b", "beta": "yes"}},
      {"type": "node", "id": 106, "lat": 51.5001, "lon": 7.5006,
       "tags": {"alpha": "a", "beta": "yes"}}
      """

  Scenario: Three tag filters in a bounding box select ways and relations
    The query uses wr, which selects ways and relations. The server filters the
    two types separately. The first filter needs the key alpha. The second needs
    a beta value that starts with "v". The third needs the key gamma.

    A third filter means that the ids can be out of order twice. The alpha
    values run backwards, so the ids need sorting before the beta filter. The
    beta values are in mixed order, so the ids need sorting again before the
    gamma filter.

    These elements satisfy all three filters and must be returned:
    - Ways 201 to 206 have beta values from v1 to v6.
    - Relations 301 to 304 have beta values from v1 to v4.

    These elements each fail one filter and must not be returned:
    - Way 207 has a beta value that doesn't start with "v".
    - Way 208 lacks gamma.
    - Relation 305 lacks beta.

    Given the grid using 0.0001 degree spacing with the bottom left at 51.5001 7.5001
      | 1 | 2 | 3 |
    And a base database with the elements
      """
      # Nodes of the ways
      n1
      n2
      # Member of the relations
      n3

      w201 Talpha=f,beta=v3,gamma=x Nn1,n2
      w202 Talpha=e,beta=v6,gamma=x Nn1,n2
      w203 Talpha=d,beta=v1,gamma=x Nn1,n2
      w204 Talpha=c,beta=v5,gamma=x Nn1,n2
      w205 Talpha=b,beta=v2,gamma=x Nn1,n2
      w206 Talpha=a,beta=v4,gamma=x Nn1,n2
      # Ways that must not be returned
      w207 Talpha=a,beta=other,gamma=x Nn1,n2
      w208 Talpha=a,beta=v1 Nn1,n2

      r301 Talpha=d,beta=v2,gamma=x Mn3@
      r302 Talpha=c,beta=v4,gamma=x Mn3@
      r303 Talpha=b,beta=v1,gamma=x Mn3@
      r304 Talpha=a,beta=v3,gamma=x Mn3@
      # Relation that must not be returned
      r305 Talpha=a,gamma=x Mn3@
      """
    When osm3s_query runs the query
      """
      [out:json];
      wr[alpha][beta~"^v"][gamma](51.49,7.49,51.51,7.51);
      out body;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 201, "nodes": [1, 2],
       "tags": {"alpha": "f", "beta": "v3", "gamma": "x"}},
      {"type": "way", "id": 202, "nodes": [1, 2],
       "tags": {"alpha": "e", "beta": "v6", "gamma": "x"}},
      {"type": "way", "id": 203, "nodes": [1, 2],
       "tags": {"alpha": "d", "beta": "v1", "gamma": "x"}},
      {"type": "way", "id": 204, "nodes": [1, 2],
       "tags": {"alpha": "c", "beta": "v5", "gamma": "x"}},
      {"type": "way", "id": 205, "nodes": [1, 2],
       "tags": {"alpha": "b", "beta": "v2", "gamma": "x"}},
      {"type": "way", "id": 206, "nodes": [1, 2],
       "tags": {"alpha": "a", "beta": "v4", "gamma": "x"}},
      {"type": "relation", "id": 301,
       "members": [{"type": "node", "ref": 3, "role": ""}],
       "tags": {"alpha": "d", "beta": "v2", "gamma": "x"}},
      {"type": "relation", "id": 302,
       "members": [{"type": "node", "ref": 3, "role": ""}],
       "tags": {"alpha": "c", "beta": "v4", "gamma": "x"}},
      {"type": "relation", "id": 303,
       "members": [{"type": "node", "ref": 3, "role": ""}],
       "tags": {"alpha": "b", "beta": "v1", "gamma": "x"}},
      {"type": "relation", "id": 304,
       "members": [{"type": "node", "ref": 3, "role": ""}],
       "tags": {"alpha": "a", "beta": "v3", "gamma": "x"}}
      """

  Scenario: Two key filters and a key pattern filter select nodes from a set
    The first statement stores all nodes in the box in set s. The second one
    filters that set instead of searching the box. Its third filter has a
    pattern for the key. It accepts any key that starts with "ref:" if its value
    starts with "x". The server applies it after the filters for alpha and beta,
    so it depends on their result.

    These nodes satisfy all three filters and must be returned:
    - Nodes 401 to 405 have the key ref:one or ref:two.

    These nodes each fail one filter and must not be returned:
    - Node 406 has a ref:one value that doesn't start with "x".
    - Node 407 has no key that starts with "ref:".
    - Node 408 lacks beta.
    - Node 409 lacks alpha.

    Given the grid using 0.0001 degree spacing with the bottom left at 51.5001 7.5001
      | 401 | 402 | 403 | 404 | 405 | 406 | 407 | 408 | 409 |
    And a base database with the elements
      """
      n401 Talpha=e,beta=n2,ref:one=x1
      n402 Talpha=d,beta=n5,ref:two=x2
      n403 Talpha=c,beta=n1,ref:one=x3
      n404 Talpha=b,beta=n4,ref:two=x4
      n405 Talpha=a,beta=n3,ref:one=x5

      # Nodes that must not be returned
      n406 Talpha=a,beta=n1,ref:one=other
      n407 Talpha=a,beta=n1
      n408 Talpha=a,ref:one=x6
      n409 Tbeta=n1,ref:one=x7
      """
    When osm3s_query runs the query
      """
      [out:json];
      node(51.49,7.49,51.51,7.51)->.s;
      node.s[alpha][beta][~"^ref:"~"^x"];
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 401, "lat": 51.5001, "lon": 7.5001,
       "tags": {"alpha": "e", "beta": "n2", "ref:one": "x1"}},
      {"type": "node", "id": 402, "lat": 51.5001, "lon": 7.5002,
       "tags": {"alpha": "d", "beta": "n5", "ref:two": "x2"}},
      {"type": "node", "id": 403, "lat": 51.5001, "lon": 7.5003,
       "tags": {"alpha": "c", "beta": "n1", "ref:one": "x3"}},
      {"type": "node", "id": 404, "lat": 51.5001, "lon": 7.5004,
       "tags": {"alpha": "b", "beta": "n4", "ref:two": "x4"}},
      {"type": "node", "id": 405, "lat": 51.5001, "lon": 7.5005,
       "tags": {"alpha": "a", "beta": "n3", "ref:one": "x5"}}
      """

  Scenario: Two key filters select areas from a set of areas
    The server reaches the filter code for areas in a different way than for
    nodes, ways and relations. The first statement stores the areas with the tag
    kind=probe in set a. The second one selects those with alpha and beta. The
    alpha values run backwards, so the ids need sorting before the beta filter.

    The server creates one area from each relation. The id of the area is the
    relation id plus 3600000000. The grid shows the corners of the areas. They
    are seven small squares side by side. Their positions don't affect the
    result.

    These areas satisfy all filters and must be returned:
    - The areas of relations 201 to 205 have all three tags.

    These areas must not be returned:
    - The area of relation 206 is in set a but lacks beta.
    - The area of relation 207 has alpha and beta but is not in set a.

    Given the grid using 0.00005 degree spacing with the bottom left at 51.5001 7.5001
      | 4 | 3 | 8 | 7 | 12 | 11 | 16 | 15 | 20 | 19 | 24 | 23 | 28 | 27 |
      | 1 | 2 | 5 | 6 | 9  | 10 | 13 | 14 | 17 | 18 | 21 | 22 | 25 | 26 |
    And a base database with the elements
      """
      # The corners of the squares, at their positions in the grid
      n1
      n2
      n3
      n4
      n5
      n6
      n7
      n8
      n9
      n10
      n11
      n12
      n13
      n14
      n15
      n16
      n17
      n18
      n19
      n20
      n21
      n22
      n23
      n24
      n25
      n26
      n27
      n28

      # The outlines of the squares
      w101 Nn1,n2,n3,n4,n1
      w102 Nn5,n6,n7,n8,n5
      w103 Nn9,n10,n11,n12,n9
      w104 Nn13,n14,n15,n16,n13
      w105 Nn17,n18,n19,n20,n17
      w106 Nn21,n22,n23,n24,n21
      w107 Nn25,n26,n27,n28,n25

      # The squares
      r201 Ttype=multipolygon,name=A1,kind=probe,alpha=e,beta=yes Mw101@outer
      r202 Ttype=multipolygon,name=A2,kind=probe,alpha=d,beta=yes Mw102@outer
      r203 Ttype=multipolygon,name=A3,kind=probe,alpha=c,beta=yes Mw103@outer
      r204 Ttype=multipolygon,name=A4,kind=probe,alpha=b,beta=yes Mw104@outer
      r205 Ttype=multipolygon,name=A5,kind=probe,alpha=a,beta=yes Mw105@outer
      # Squares that must not be returned
      r206 Ttype=multipolygon,name=A6,kind=probe,alpha=a Mw106@outer
      r207 Ttype=multipolygon,name=A7,alpha=a,beta=yes Mw107@outer
      """
    And areas generated with areas.osm3s
    When osm3s_query runs the query
      """
      [out:json];
      area[kind=probe]->.a;
      area.a[alpha][beta];
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "area", "id": 3600000201,
       "tags": {"type": "multipolygon", "name": "A1",
                "kind": "probe", "alpha": "e", "beta": "yes"}},
      {"type": "area", "id": 3600000202,
       "tags": {"type": "multipolygon", "name": "A2",
                "kind": "probe", "alpha": "d", "beta": "yes"}},
      {"type": "area", "id": 3600000203,
       "tags": {"type": "multipolygon", "name": "A3",
                "kind": "probe", "alpha": "c", "beta": "yes"}},
      {"type": "area", "id": 3600000204,
       "tags": {"type": "multipolygon", "name": "A4",
                "kind": "probe", "alpha": "b", "beta": "yes"}},
      {"type": "area", "id": 3600000205,
       "tags": {"type": "multipolygon", "name": "A5",
                "kind": "probe", "alpha": "a", "beta": "yes"}}
      """

  Scenario: Two key filters at a past date use the tags of that time
    Queries with a date use separate filter code. The pull request removed a
    sort there because the ids were already sorted. The query asks for the
    middle of January 2020, and the changes are from the start of February. The
    filters must use the tags from January, and the result must show the tags
    and positions from January.

    These nodes have both keys in January and must be returned:
    - Node 601 never changes.
    - Node 602 loses beta in February.
    - Node 603 moves in February.
    - Node 604 gets a different alpha value in February.
    - Node 605 is deleted in February.

    This node lacks a key in January and must not be returned:
    - Node 606 gains beta in February.

    The query needs the old tags, so the test data uses an attic database. It
    stores the old versions of the elements.

    Given the grid using 0.0001 degree spacing with the bottom left at 51.5001 7.5001
      | 601 | 602 | 603 | 604 | 605 | 606 |
    And an attic database with the elements
      """
      n601 v1 t2020-01-01T00:00:00Z Talpha=e,beta=yes
      n602 v1 t2020-01-01T00:00:00Z Talpha=d,beta=yes
      n603 v1 t2020-01-01T00:00:00Z Talpha=c,beta=yes
      n604 v1 t2020-01-01T00:00:00Z Talpha=b,beta=yes
      n605 v1 t2020-01-01T00:00:00Z Talpha=a,beta=yes
      n606 v1 t2020-01-01T00:00:00Z Talpha=a
      """
    And the grid using 0.0001 degree spacing with the bottom left at 51.5001 7.5001
      |     |     | 603 |     |   |     |
      | 601 | 602 |     | 604 |   | 606 |
    And a change with the elements
      """
      n602 v2 t2020-02-01T00:00:00Z Talpha=d
      n603 v2 t2020-02-01T00:00:00Z Talpha=c,beta=yes
      n604 v2 t2020-02-01T00:00:00Z Talpha=z,beta=yes
      n605 v2 dD t2020-02-01T00:00:00Z
      n606 v2 t2020-02-01T00:00:00Z Talpha=a,beta=yes
      """
    When osm3s_query runs the query
      """
      [out:json][date:"2020-01-15T00:00:00Z"];
      node[alpha][beta](51.49,7.49,51.51,7.51);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 601, "lat": 51.5001, "lon": 7.5001,
       "tags": {"alpha": "e", "beta": "yes"}},
      {"type": "node", "id": 602, "lat": 51.5001, "lon": 7.5002,
       "tags": {"alpha": "d", "beta": "yes"}},
      {"type": "node", "id": 603, "lat": 51.5001, "lon": 7.5003,
       "tags": {"alpha": "c", "beta": "yes"}},
      {"type": "node", "id": 604, "lat": 51.5001, "lon": 7.5004,
       "tags": {"alpha": "b", "beta": "yes"}},
      {"type": "node", "id": 605, "lat": 51.5001, "lon": 7.5005,
       "tags": {"alpha": "a", "beta": "yes"}}
      """
