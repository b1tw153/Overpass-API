Feature: Tag filters return every element that satisfies all of them
  Queries that combine several tag filters return exactly the elements
  that satisfy every filter. Each element keeps its own tags, in id
  order within each type.

  This guards against a regression from
  https://github.com/fossgis/Overpass-API/pull/15.

  Scenario: Two key filters in a bbox return all matching nodes
    Given a base database with the elements
      """
      n101 v1 Talpha=f,beta=yes x7.5001 y51.5001
      n102 v1 Talpha=e,beta=yes x7.5002 y51.5001
      n103 v1 Talpha=d,beta=yes x7.5003 y51.5001
      n104 v1 Talpha=c,beta=yes x7.5004 y51.5001
      n105 v1 Talpha=b,beta=yes x7.5005 y51.5001
      n106 v1 Talpha=a,beta=yes x7.5006 y51.5001
      n107 v1 Talpha=a x7.5007 y51.5001
      n108 v1 Tbeta=yes x7.5008 y51.5001
      n109 v1 Talpha=c,beta=yes x7.5005 y51.5200
      """
    When I run the query with osm3s_query
      """
      [out:json];
      node[alpha][beta](51.49,7.49,51.51,7.51);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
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

  Scenario: Three tag filters select ways and relations in a bbox
    Given a base database with the elements
      """
      n1 v1 x7.5001 y51.5001
      n2 v1 x7.5002 y51.5001
      n3 v1 x7.5003 y51.5001
      w201 v1 Talpha=f,beta=v3,gamma=x Nn1,n2
      w202 v1 Talpha=e,beta=v6,gamma=x Nn1,n2
      w203 v1 Talpha=d,beta=v1,gamma=x Nn1,n2
      w204 v1 Talpha=c,beta=v5,gamma=x Nn1,n2
      w205 v1 Talpha=b,beta=v2,gamma=x Nn1,n2
      w206 v1 Talpha=a,beta=v4,gamma=x Nn1,n2
      w207 v1 Talpha=a,beta=w1,gamma=x Nn1,n2
      w208 v1 Talpha=a,beta=v1 Nn1,n2
      r301 v1 Talpha=d,beta=v2,gamma=x Mn3@
      r302 v1 Talpha=c,beta=v4,gamma=x Mn3@
      r303 v1 Talpha=b,beta=v1,gamma=x Mn3@
      r304 v1 Talpha=a,beta=v3,gamma=x Mn3@
      r305 v1 Talpha=a,gamma=x Mn3@
      """
    When I run the query with osm3s_query
      """
      [out:json];
      wr[alpha][beta~"^v"][gamma](51.49,7.49,51.51,7.51);
      out body;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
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

  Scenario: Two key filters and a key regex filter an input set
    Given a base database with the elements
      """
      n401 v1 Talpha=e,beta=n2,ref:one=x1 x7.5001 y51.5001
      n402 v1 Talpha=d,beta=n5,ref:two=x2 x7.5002 y51.5001
      n403 v1 Talpha=c,beta=n1,ref:one=x3 x7.5003 y51.5001
      n404 v1 Talpha=b,beta=n4,ref:two=x4 x7.5004 y51.5001
      n405 v1 Talpha=a,beta=n3,ref:one=x5 x7.5005 y51.5001
      n406 v1 Talpha=a,beta=n1,ref:one=y1 x7.5006 y51.5001
      n407 v1 Talpha=a,beta=n1 x7.5007 y51.5001
      n408 v1 Talpha=a,ref:one=x6 x7.5008 y51.5001
      n409 v1 Tbeta=n1,ref:one=x7 x7.5009 y51.5001
      """
    When I run the query with osm3s_query
      """
      [out:json];
      node(51.49,7.49,51.51,7.51)->.s;
      node.s[alpha][beta][~"^ref:"~"^x"];
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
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

  Scenario: Tag filters select from a set of areas
    Given a base database with the elements
      """
      n1 v1 x7.50010 y51.50010
      n2 v1 x7.50015 y51.50010
      n3 v1 x7.50015 y51.50015
      n4 v1 x7.50010 y51.50015
      n5 v1 x7.50020 y51.50010
      n6 v1 x7.50025 y51.50010
      n7 v1 x7.50025 y51.50015
      n8 v1 x7.50020 y51.50015
      n9 v1 x7.50030 y51.50010
      n10 v1 x7.50035 y51.50010
      n11 v1 x7.50035 y51.50015
      n12 v1 x7.50030 y51.50015
      n13 v1 x7.50040 y51.50010
      n14 v1 x7.50045 y51.50010
      n15 v1 x7.50045 y51.50015
      n16 v1 x7.50040 y51.50015
      n17 v1 x7.50050 y51.50010
      n18 v1 x7.50055 y51.50010
      n19 v1 x7.50055 y51.50015
      n20 v1 x7.50050 y51.50015
      n21 v1 x7.50060 y51.50010
      n22 v1 x7.50065 y51.50010
      n23 v1 x7.50065 y51.50015
      n24 v1 x7.50060 y51.50015
      n25 v1 x7.50070 y51.50010
      n26 v1 x7.50075 y51.50010
      n27 v1 x7.50075 y51.50015
      n28 v1 x7.50070 y51.50015
      w501 v1 Nn1,n2,n3,n4,n1
      w502 v1 Nn5,n6,n7,n8,n5
      w503 v1 Nn9,n10,n11,n12,n9
      w504 v1 Nn13,n14,n15,n16,n13
      w505 v1 Nn17,n18,n19,n20,n17
      w506 v1 Nn21,n22,n23,n24,n21
      w507 v1 Nn25,n26,n27,n28,n25
      r501 v1 Ttype=multipolygon,name=A501,kind=probe,alpha=e,beta=yes Mw501@outer
      r502 v1 Ttype=multipolygon,name=A502,kind=probe,alpha=d,beta=yes Mw502@outer
      r503 v1 Ttype=multipolygon,name=A503,kind=probe,alpha=c,beta=yes Mw503@outer
      r504 v1 Ttype=multipolygon,name=A504,kind=probe,alpha=b,beta=yes Mw504@outer
      r505 v1 Ttype=multipolygon,name=A505,kind=probe,alpha=a,beta=yes Mw505@outer
      r506 v1 Ttype=multipolygon,name=A506,kind=probe,alpha=a Mw506@outer
      r507 v1 Ttype=multipolygon,name=A507,alpha=a,beta=yes Mw507@outer
      """
    And area generation using areas.osm3s
    When I run the query with osm3s_query
      """
      [out:json];
      area[kind=probe]->.a;
      area.a[alpha][beta];
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "area", "id": 3600000501,
       "tags": {"type": "multipolygon", "name": "A501",
                "kind": "probe", "alpha": "e", "beta": "yes"}},
      {"type": "area", "id": 3600000502,
       "tags": {"type": "multipolygon", "name": "A502",
                "kind": "probe", "alpha": "d", "beta": "yes"}},
      {"type": "area", "id": 3600000503,
       "tags": {"type": "multipolygon", "name": "A503",
                "kind": "probe", "alpha": "c", "beta": "yes"}},
      {"type": "area", "id": 3600000504,
       "tags": {"type": "multipolygon", "name": "A504",
                "kind": "probe", "alpha": "b", "beta": "yes"}},
      {"type": "area", "id": 3600000505,
       "tags": {"type": "multipolygon", "name": "A505",
                "kind": "probe", "alpha": "a", "beta": "yes"}}
      """

  Scenario: Two key filters at a past date use the tags of that time
    Given a attic database with the elements
      """
      n601 v1 t2020-01-01T00:00:00Z Talpha=e,beta=yes x7.5001 y51.5001
      n602 v1 t2020-01-01T00:00:00Z Talpha=d,beta=yes x7.5002 y51.5001
      n603 v1 t2020-01-01T00:00:00Z Talpha=c,beta=yes x7.5003 y51.5001
      n604 v1 t2020-01-01T00:00:00Z Talpha=b,beta=yes x7.5004 y51.5001
      n605 v1 t2020-01-01T00:00:00Z Talpha=a,beta=yes x7.5005 y51.5001
      n606 v1 t2020-01-01T00:00:00Z Talpha=a x7.5006 y51.5001
      """
    And a change with the elements
      """
      n602 v2 t2020-02-01T00:00:00Z Talpha=d x7.5002 y51.5001
      n603 v2 t2020-02-01T00:00:00Z Talpha=c,beta=yes x7.5003 y51.5002
      n604 v2 t2020-02-01T00:00:00Z Talpha=z,beta=yes x7.5004 y51.5001
      n605 v2 dD t2020-02-01T00:00:00Z
      n606 v2 t2020-02-01T00:00:00Z Talpha=a,beta=yes x7.5006 y51.5001
      """
    When I run the query with osm3s_query
      """
      [out:json][date:"2020-01-15T00:00:00Z"];
      node[alpha][beta](51.49,7.49,51.51,7.51);
      out;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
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
