Feature: Distance matching of the around filter
  The around filter measures the distance to the segments of ways and lines,
  not only to their nodes. A segment is the shortest arc on the globe, the
  great circle, between its ends.

  The pull request makes the distance and crossing calculations faster by
  changing how they store intermediate values. It is not meant to change any
  result. An error in the calculations would add or drop elements near the edge
  of the radius.

  All scenarios guard against a regression. The matching elements are near a
  segment but far from its ends, except where noted. Only the segment
  calculation can find them.
  Reference: https://github.com/fossgis/Overpass-API/pull/20

  # Distances are on a sphere with a circumference of 40,000 km. Only elements
  # with the tag "probe" are candidates.

  Scenario: Nodes around a way match by distance to its segments
    The filter must measure from a node to the nearest point of the way. That
    point can be in the middle of a segment or at the end of the way. Way 1 has
    two segments, from node 1 to node 2 and from node 2 to node 3. The radius is
    100 m.

    These nodes are within the radius and must be returned:
    - Nodes 10 and 11 are 90 m from the first segment, one on each side.
    - Node 14 is 90 m from the second segment.
    - Node 17 is 60 m past node 3, in line with the second segment.

    These nodes are near misses and must not be returned:
    - Nodes 12 and 13 are 110 m from the first segment, one on each side.
    - Node 15 is 110 m from the second segment.
    - Node 16 is 150 m past node 3, in line with the second segment.

    Given a base database with the elements
      """
      n1 v1 x7.0 y51.0
      n2 v1 x7.0100108 y51.00603
      n3 v1 x7.0257421 y51.0081
      n10 v1 Tprobe=yes x7.0040691 y51.0035723
      n11 v1 Tprobe=yes x7.005849 y51.0024019
      n12 v1 Tprobe=yes x7.0038713 y51.0037023
      n13 v1 Tprobe=yes x7.0060468 y51.0022719
      n14 v1 Tprobe=yes x7.0175865 y51.0078544
      n15 v1 Tprobe=yes x7.0181719 y51.0060925
      n16 v1 Tprobe=yes x7.0278396 y51.008376
      n17 v1 Tprobe=yes x7.0265797 y51.0082102
      w1 v1 Trole=ref Nn1,n2,n3
      """
    When I run the query with osm3s_query
      """
      [out:json];
      way[role=ref]->.r;
      node(around.r:100)[probe];
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "node", "id": 10},
      {"type": "node", "id": 11},
      {"type": "node", "id": 14},
      {"type": "node", "id": 17}
      """

  Scenario: Ways around a point match when a segment passes within the radius
    This is the reverse of the previous scenario. The filter must measure from a
    fixed point to the segments of each way. The radius is 100 m. No way has a
    node within the radius, so a way can match only by the middle of a segment.

    These ways pass within the radius and must be returned:
    - Ways 20 and 21 pass the point at 90 m, one on each side.
    - Way 25 passes at 90 m with its second segment.

    These ways are near misses and must not be returned:
    - Ways 22 and 23 pass the point at 110 m, one on each side.
    - Way 24 ends 201 m from the point. If it continued, it would pass at 20 m.

    Given a base database with the elements
      """
      n201 v1 x7.0364107 y50.997948
      n202 v1 x7.0478516 y51.003348
      n211 v1 x7.0379552 y50.996652
      n212 v1 x7.0493961 y51.002052
      n221 v1 x7.0362391 y50.998092
      n222 v1 x7.04768 y51.003492
      n231 v1 x7.0381268 y50.996508
      n232 v1 x7.0495678 y51.001908
      n241 v1 x7.04502 y51.001224
      n242 v1 x7.0530286 y51.005004
      n251 v1 x7.0328926 y50.9946
      n252 v1 x7.0390993 y50.997192
      w20 v1 Tprobe=yes Nn201,n202
      w21 v1 Tprobe=yes Nn211,n212
      w22 v1 Tprobe=yes Nn221,n222
      w23 v1 Tprobe=yes Nn231,n232
      w24 v1 Tprobe=yes Nn241,n242
      w25 v1 Tprobe=yes Nn251,n252,n212
      """
    When I run the query with osm3s_query
      """
      [out:json];
      way(around:100,51.0,7.0429034)[probe];
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "way", "id": 20},
      {"type": "way", "id": 21},
      {"type": "way", "id": 25}
      """

  Scenario: Ways around a way include ways that cross it between nodes
    Two ways that cross have a distance of zero, even if all their nodes are far
    apart. The filter must detect the crossing. The radius is only 10 m, and no
    node of one way is that close to the other. A way can therefore match only
    because it crosses way 1.

    These ways cross way 1 and must be returned:
    - Way 30 crosses the first segment of way 1.
    - Way 31 crosses the second segment of way 1.
    - Way 32 crosses the first segment of way 1 with its own second segment.

    These ways don't cross way 1 and must not be returned:
    - Way 33 points at way 1 but stops 50 m short of it.
    - Way 34 passes 200 m beyond the end of way 1.
    - Way 35 runs parallel to the first segment of way 1, 50 m away.

    Given a base database with the elements
      """
      n1 v1 x7.0 y51.0
      n2 v1 x7.0100108 y51.00603
      n3 v1 x7.0257421 y51.0081
      n301 v1 x7.0012102 y51.0057123
      n302 v1 x7.0091211 y51.0005109
      n311 v1 x7.0194343 y51.0040519
      n312 v1 x7.0173854 y51.0102185
      n321 v1 x6.9956608 y51.006107
      n322 v1 x6.999144 y51.0044676
      n323 v1 x7.0070549 y50.9992662
      n331 v1 x7.0012102 y51.0057123
      n332 v1 x7.0046713 y51.0034366
      n341 v1 x7.0295639 y51.0053848
      n342 v1 x7.0275151 y51.0115514
      n351 v1 x7.0020441 y51.0006084
      n352 v1 x7.008243 y51.0043422
      w1 v1 Trole=ref Nn1,n2,n3
      w30 v1 Tprobe=yes Nn301,n302
      w31 v1 Tprobe=yes Nn311,n312
      w32 v1 Tprobe=yes Nn321,n322,n323
      w33 v1 Tprobe=yes Nn331,n332
      w34 v1 Tprobe=yes Nn341,n342
      w35 v1 Tprobe=yes Nn351,n352
      """
    When I run the query with osm3s_query
      """
      [out:json];
      way[role=ref]->.r;
      way(around.r:10)[probe];
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "way", "id": 30},
      {"type": "way", "id": 31},
      {"type": "way", "id": 32}
      """

  Scenario: The line form of around matches nodes and ways near or across the line
    The query gives the line as coordinates instead of taking a way from the
    database. The filter must measure to this line as it does to a way. The
    radius is 100 m. All elements are over 300 m from both ends of the line, so
    they can match only by the middle of it.

    These elements are within the radius and must be returned:
    - Node 40 is 90 m from the line.
    - Way 42 crosses the line.
    - Way 43 points at the line and ends 90 m from it.

    These elements are near misses and must not be returned:
    - Node 41 is 110 m from the line.
    - Way 44 points at the line and ends 110 m from it.

    Given a base database with the elements
      """
      n40 v1 Tprobe=yes x7.0056443 y51.0307889
      n41 v1 Tprobe=yes x7.0074003 y51.0293681
      n421 v1 x6.9998746 y51.0314993
      n422 v1 x7.0068986 y51.025816
      n431 v1 x7.0125429 y51.0285787
      n432 v1 x7.0098211 y51.030781
      n441 v1 x7.0055189 y51.034262
      n442 v1 x7.0080651 y51.0322018
      w42 v1 Tprobe=yes Nn421,n422
      w43 v1 Tprobe=yes Nn431,n432
      w44 v1 Tprobe=yes Nn441,n442
      """
    When I run the query with osm3s_query
      """
      [out:json];
      (
        node(around:100,51.027,7.0,51.0333,7.012871)[probe];
        way(around:100,51.027,7.0,51.0333,7.012871)[probe];
      );
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "node", "id": 40},
      {"type": "way", "id": 42},
      {"type": "way", "id": 43}
      """

  Scenario: A long around line follows the great circle, not the parallel
    Both ends of the line are at latitude 60, but the shortest arc between them
    curves north. In the middle, at longitude 5, it reaches latitude 60.0945.
    The filter must measure to this arc and not to the parallel, the line of
    constant latitude 60. All nodes are at longitude 5. The radius is 12 km.

    These nodes are close to the arc and must be returned:
    - Node 50 is 22 m from the arc.
    - Node 51 is 10.5 km from the arc. It is on the parallel.

    This node is too far from the arc and must not be returned:
    - Node 52 is 12.7 km from the arc but only 2.2 km from the parallel.

    The radius is large on purpose. With a small radius, the around filter can
    leave out matches on a long arc. The file pr_13_around_radius_edges.feature
    tests that problem.

    Given a base database with the elements
      """
      n50 v1 Tprobe=yes x5.0 y60.0947
      n51 v1 Tprobe=yes x5.0 y60.0
      n52 v1 Tprobe=yes x5.0 y59.98
      """
    When I run the query with osm3s_query
      """
      [out:json];
      node(around:12000,60.0,0.0,60.0,10.0)[probe];
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {"type": "node", "id": 50},
      {"type": "node", "id": 51}
      """
