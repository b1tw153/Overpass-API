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

  Every query selects only elements with the tag candidate=yes. The other
  elements provide geometry. Distances are on a sphere with a circumference of
  40,000 km. The coordinates are not round, because they put each element at the
  stated distance.

  In the queries, "around.r:100" measures from the elements in set r, with a
  radius of 100 m. In the other form, the numbers after "around:" are the radius
  and then the latitude and longitude of each point. One point is a point, and
  two points are the ends of a line.

  Scenario: Nodes around a way match by distance to its segments
    The filter must measure from a node to the nearest point of the way. That
    point can be in the middle of a segment or at the end of the way. The query
    stores way 101 in set r and searches for nodes within 100 m of it. Way 101
    has two segments, from node 1 to node 2 and from node 2 to node 3.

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
      # Nodes of way 101
      n1 x7.0 y51.0
      n2 x7.0100108 y51.00603
      n3 x7.0257421 y51.0081

      n10 Tcandidate=yes x7.0040691 y51.0035723
      n11 Tcandidate=yes x7.005849 y51.0024019
      n12 Tcandidate=yes x7.0038713 y51.0037023
      n13 Tcandidate=yes x7.0060468 y51.0022719
      n14 Tcandidate=yes x7.0175865 y51.0078544
      n15 Tcandidate=yes x7.0181719 y51.0060925
      n16 Tcandidate=yes x7.0278396 y51.008376
      n17 Tcandidate=yes x7.0265797 y51.0082102

      w101 Tkind=reference Nn1,n2,n3
      """
    When osm3s_query runs the query
      """
      [out:json];
      way[kind=reference]->.r;
      node(around.r:100)[candidate];
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 10},
      {"type": "node", "id": 11},
      {"type": "node", "id": 14},
      {"type": "node", "id": 17}
      """

  Scenario: Ways around a point match when a segment passes within the radius
    The filter must measure from a fixed point to the segments of each way. The
    point is at latitude 51.0, longitude 7.0429034. The radius is 100 m. No way
    has a node within the radius, so a way can match only by the middle of a
    segment.

    These ways pass within the radius and must be returned:
    - Ways 20 and 21 pass the point at 90 m, one on each side.
    - Way 25 passes at 90 m with its second segment.

    These ways are near misses and must not be returned:
    - Ways 22 and 23 pass the point at 110 m, one on each side.
    - Way 24 ends 201 m from the point. If it continued, it would pass at 20 m.

    Given a base database with the elements
      """
      # Nodes of way 20
      n201 x7.0364107 y50.997948
      n202 x7.0478516 y51.003348
      # Nodes of way 21
      n211 x7.0379552 y50.996652
      n212 x7.0493961 y51.002052
      # Nodes of way 22
      n221 x7.0362391 y50.998092
      n222 x7.04768 y51.003492
      # Nodes of way 23
      n231 x7.0381268 y50.996508
      n232 x7.0495678 y51.001908
      # Nodes of way 24
      n241 x7.04502 y51.001224
      n242 x7.0530286 y51.005004
      # Nodes of way 25
      n251 x7.0328926 y50.9946
      n252 x7.0390993 y50.997192
      n253 x7.0493961 y51.002052

      w20 Tcandidate=yes Nn201,n202
      w21 Tcandidate=yes Nn211,n212
      w22 Tcandidate=yes Nn221,n222
      w23 Tcandidate=yes Nn231,n232
      w24 Tcandidate=yes Nn241,n242
      w25 Tcandidate=yes Nn251,n252,n253
      """
    When osm3s_query runs the query
      """
      [out:json];
      way(around:100,51.0,7.0429034)[candidate];
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "way", "id": 20},
      {"type": "way", "id": 21},
      {"type": "way", "id": 25}
      """

  Scenario: Ways around a way include ways that cross it between nodes
    Two ways that cross have a distance of zero, even if all their nodes are far
    apart. The filter must detect the crossing. The query stores way 101 in set
    r and searches for ways within 10 m of it. No node of one way is that close
    to the other. A way can therefore match only because it crosses way 101.

    These ways cross way 101 and must be returned:
    - Way 30 crosses the first segment of way 101.
    - Way 31 crosses the second segment of way 101.
    - Way 32 crosses the first segment of way 101 with its own second segment.

    These ways don't cross way 101 and must not be returned:
    - Way 33 points at way 101 but stops 50 m short of it.
    - Way 34 passes 200 m beyond the end of way 101.
    - Way 35 runs parallel to the first segment of way 101, 50 m away.

    Given a base database with the elements
      """
      # Nodes of way 101
      n1 x7.0 y51.0
      n2 x7.0100108 y51.00603
      n3 x7.0257421 y51.0081
      # Nodes of way 30
      n301 x7.0012102 y51.0057123
      n302 x7.0091211 y51.0005109
      # Nodes of way 31
      n311 x7.0194343 y51.0040519
      n312 x7.0173854 y51.0102185
      # Nodes of way 32
      n321 x6.9956608 y51.006107
      n322 x6.999144 y51.0044676
      n323 x7.0070549 y50.9992662
      # Nodes of way 33
      n331 x7.0012102 y51.0057123
      n332 x7.0046713 y51.0034366
      # Nodes of way 34
      n341 x7.0295639 y51.0053848
      n342 x7.0275151 y51.0115514
      # Nodes of way 35
      n351 x7.0020441 y51.0006084
      n352 x7.008243 y51.0043422

      w101 Tkind=reference Nn1,n2,n3
      w30 Tcandidate=yes Nn301,n302
      w31 Tcandidate=yes Nn311,n312
      w32 Tcandidate=yes Nn321,n322,n323
      w33 Tcandidate=yes Nn331,n332
      w34 Tcandidate=yes Nn341,n342
      w35 Tcandidate=yes Nn351,n352
      """
    When osm3s_query runs the query
      """
      [out:json];
      way[kind=reference]->.r;
      way(around.r:10)[candidate];
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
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
      n40 Tcandidate=yes x7.0056443 y51.0307889
      n41 Tcandidate=yes x7.0074003 y51.0293681
      # Nodes of way 42
      n421 x6.9998746 y51.0314993
      n422 x7.0068986 y51.025816
      # Nodes of way 43
      n431 x7.0125429 y51.0285787
      n432 x7.0098211 y51.030781
      # Nodes of way 44
      n441 x7.0055189 y51.034262
      n442 x7.0080651 y51.0322018

      w42 Tcandidate=yes Nn421,n422
      w43 Tcandidate=yes Nn431,n432
      w44 Tcandidate=yes Nn441,n442
      """
    When osm3s_query runs the query
      """
      [out:json];
      (
        node(around:100,51.027,7.0,51.0333,7.012871)[candidate];
        way(around:100,51.027,7.0,51.0333,7.012871)[candidate];
      );
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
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

    The radius is large on purpose. With a small radius, a known regression can
    make the around filter leave out matches on a long arc. This scenario must
    not depend on that problem.

    Given a base database with the elements
      """
      n50 Tcandidate=yes x5.0 y60.0947
      n51 Tcandidate=yes x5.0 y60.0
      n52 Tcandidate=yes x5.0 y59.98
      """
    When osm3s_query runs the query
      """
      [out:json];
      node(around:12000,60.0,0.0,60.0,10.0)[candidate];
      out ids;
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
      """
      {"type": "node", "id": 50},
      {"type": "node", "id": 51}
      """
