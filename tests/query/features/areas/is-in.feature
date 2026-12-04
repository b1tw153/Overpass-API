Feature: The is_in statement
  The `is_in` statement returns the areas that contain a position given in the
  query, or that contain the nodes of the input set. The areas come from closed
  ways in the file "implicit-areas.osm". A node or position on an outline, at a
  vertex or on an edge, is in the area.

  The scenarios use six of the ways. A square, 0.001 degrees on each side, and a
  diamond, 0.002 degrees wide and high, lie inside one index tile. A rectangle
  0.01 degrees wide and 0.001 degrees high runs from west to east across two
  index tiles. A rectangle 0.001 degrees wide and 0.01 degrees high runs from
  south to north across three index tiles. The square and these two rectangles
  share their southwestern vertex at 51.2500001 7.1500001. Two rectangles 0.002
  degrees wide cross the antimeridian. One is 0.001 degrees high and lies in one
  row of index tiles. The other is 0.02 degrees high and crosses four rows.

  Overpass stores coordinates in steps of 0.0000001 degrees. An index tile is a
  cell of the spatial index of Overpass, 65536 steps or 0.0065536 degrees on
  each side.

  Each scenario creates the two empty area files. These queries need them. The
  scenarios import without a database timestamp, as the old cases do.

  @id:Q0066 @old:implicit_areas-is_in_101_et_al
  Scenario: Areas at a position near the shared vertex of the square and two rectangles
    The position 51.2501 7.1501 lies about 0.0001 degrees north and east of the
    southwestern vertex that the square and the two rectangles share. is_in
    returns the square and both rectangles. It does not return the diamond,
    whose southwestern edge passes northeast of the position.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      is_in(51.2501,7.1501);out geom;
      """
    Then the query completes
    And standard error is
      """
      encoding remark: Please enter your query and terminate it with CTRL+D.
      runtime remark: Timeout is 180 and maxsize is 536870912.
      """
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="101">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2510001" maxlon="7.1510001"/>
          <nd ref="10101" lat="51.2500001" lon="7.1500001"/>
          <nd ref="10102" lat="51.2500001" lon="7.1510001"/>
          <nd ref="10103" lat="51.2510001" lon="7.1510001"/>
          <nd ref="10104" lat="51.2510001" lon="7.1500001"/>
          <nd ref="10101" lat="51.2500001" lon="7.1500001"/>
        </way>
        <way id="201">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2510001" maxlon="7.1600001"/>
          <nd ref="20101" lat="51.2500001" lon="7.1500001"/>
          <nd ref="20102" lat="51.2500001" lon="7.1600001"/>
          <nd ref="20103" lat="51.2510001" lon="7.1600001"/>
          <nd ref="20104" lat="51.2510001" lon="7.1500001"/>
          <nd ref="20101" lat="51.2500001" lon="7.1500001"/>
        </way>
        <way id="202">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2600001" maxlon="7.1510001"/>
          <nd ref="20201" lat="51.2500001" lon="7.1500001"/>
          <nd ref="20202" lat="51.2500001" lon="7.1510001"/>
          <nd ref="20203" lat="51.2600001" lon="7.1510001"/>
          <nd ref="20204" lat="51.2600001" lon="7.1500001"/>
          <nd ref="20201" lat="51.2500001" lon="7.1500001"/>
        </way>

      </osm>
      """

  @id:Q0067 @old:implicit_areas-is_in_201
  Scenario: Areas at a position in the eastern index tile of the west-to-east rectangle
    The position 51.2501 7.1599 lies about 0.0001 degrees inside the
    southeastern vertex of the west-to-east rectangle, in the eastern of its two
    index tiles. is_in returns that rectangle only.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      is_in(51.2501,7.1599);out geom;
      """
    Then the query completes
    And standard error is
      """
      encoding remark: Please enter your query and terminate it with CTRL+D.
      runtime remark: Timeout is 180 and maxsize is 536870912.
      """
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="201">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2510001" maxlon="7.1600001"/>
          <nd ref="20101" lat="51.2500001" lon="7.1500001"/>
          <nd ref="20102" lat="51.2500001" lon="7.1600001"/>
          <nd ref="20103" lat="51.2510001" lon="7.1600001"/>
          <nd ref="20104" lat="51.2510001" lon="7.1500001"/>
          <nd ref="20101" lat="51.2500001" lon="7.1500001"/>
        </way>

      </osm>
      """

  @id:Q0068 @old:implicit_areas-is_in_202
  Scenario: Areas at a position in the northern index tile of the south-to-north rectangle
    The position 51.2599 7.1501 lies about 0.0001 degrees inside the
    northwestern vertex of the south-to-north rectangle, in the northernmost of
    its three index tiles. is_in returns that rectangle only.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      is_in(51.2599,7.1501);out geom;
      """
    Then the query completes
    And standard error is
      """
      encoding remark: Please enter your query and terminate it with CTRL+D.
      runtime remark: Timeout is 180 and maxsize is 536870912.
      """
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="202">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2600001" maxlon="7.1510001"/>
          <nd ref="20201" lat="51.2500001" lon="7.1500001"/>
          <nd ref="20202" lat="51.2500001" lon="7.1510001"/>
          <nd ref="20203" lat="51.2600001" lon="7.1510001"/>
          <nd ref="20204" lat="51.2600001" lon="7.1500001"/>
          <nd ref="20201" lat="51.2500001" lon="7.1500001"/>
        </way>

      </osm>
      """

  @id:Q0069 @old:implicit_areas-is_in_204_205
  Scenario: Areas at a position on the antimeridian
    The position 51.2501 180.0 lies on the antimeridian, inside both rectangles
    that cross it. is_in returns both rectangles.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      is_in(51.2501,180.0);out geom;
      """
    Then the query completes
    And standard error is
      """
      encoding remark: Please enter your query and terminate it with CTRL+D.
      runtime remark: Timeout is 180 and maxsize is 536870912.
      """
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="204">
          <bounds minlat="51.2500001" minlon="179.9990001" maxlat="51.2510001" maxlon="-179.9990001"/>
          <nd ref="20401" lat="51.2500001" lon="179.9990001"/>
          <nd ref="20402" lat="51.2500001" lon="-179.9990001"/>
          <nd ref="20403" lat="51.2510001" lon="-179.9990001"/>
          <nd ref="20404" lat="51.2510001" lon="179.9990001"/>
          <nd ref="20401" lat="51.2500001" lon="179.9990001"/>
        </way>
        <way id="205">
          <bounds minlat="51.2500001" minlon="179.9990001" maxlat="51.2700001" maxlon="-179.9990001"/>
          <nd ref="20501" lat="51.2500001" lon="179.9990001"/>
          <nd ref="20502" lat="51.2500001" lon="-179.9990001"/>
          <nd ref="20503" lat="51.2700001" lon="-179.9990001"/>
          <nd ref="20504" lat="51.2700001" lon="179.9990001"/>
          <nd ref="20501" lat="51.2500001" lon="179.9990001"/>
        </way>

      </osm>
      """

  @id:Q0070 @old:implicit_areas-is_in_n_101_et_al
  Scenario: Areas of a node one step inside the shared vertex of the square and two rectangles
    The node lies one step north and one step east of the southwestern vertex
    that the square and the two rectangles share. is_in returns the square and
    both rectangles.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      node(10114);is_in;out geom;
      """
    Then the query completes
    And standard error is
      """
      encoding remark: Please enter your query and terminate it with CTRL+D.
      runtime remark: Timeout is 180 and maxsize is 536870912.
      """
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="101">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2510001" maxlon="7.1510001"/>
          <nd ref="10101" lat="51.2500001" lon="7.1500001"/>
          <nd ref="10102" lat="51.2500001" lon="7.1510001"/>
          <nd ref="10103" lat="51.2510001" lon="7.1510001"/>
          <nd ref="10104" lat="51.2510001" lon="7.1500001"/>
          <nd ref="10101" lat="51.2500001" lon="7.1500001"/>
        </way>
        <way id="201">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2510001" maxlon="7.1600001"/>
          <nd ref="20101" lat="51.2500001" lon="7.1500001"/>
          <nd ref="20102" lat="51.2500001" lon="7.1600001"/>
          <nd ref="20103" lat="51.2510001" lon="7.1600001"/>
          <nd ref="20104" lat="51.2510001" lon="7.1500001"/>
          <nd ref="20101" lat="51.2500001" lon="7.1500001"/>
        </way>
        <way id="202">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2600001" maxlon="7.1510001"/>
          <nd ref="20201" lat="51.2500001" lon="7.1500001"/>
          <nd ref="20202" lat="51.2500001" lon="7.1510001"/>
          <nd ref="20203" lat="51.2600001" lon="7.1510001"/>
          <nd ref="20204" lat="51.2600001" lon="7.1500001"/>
          <nd ref="20201" lat="51.2500001" lon="7.1500001"/>
        </way>

      </osm>
      """

  @id:Q0071 @old:implicit_areas-is_in_n_201
  Scenario: Areas of a node in the eastern index tile of the west-to-east rectangle
    The node lies one step inside the southeastern vertex of the west-to-east
    rectangle, in the eastern of its two index tiles. is_in returns that
    rectangle only.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      node(20126);is_in;out geom;
      """
    Then the query completes
    And standard error is
      """
      encoding remark: Please enter your query and terminate it with CTRL+D.
      runtime remark: Timeout is 180 and maxsize is 536870912.
      """
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="201">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2510001" maxlon="7.1600001"/>
          <nd ref="20101" lat="51.2500001" lon="7.1500001"/>
          <nd ref="20102" lat="51.2500001" lon="7.1600001"/>
          <nd ref="20103" lat="51.2510001" lon="7.1600001"/>
          <nd ref="20104" lat="51.2510001" lon="7.1500001"/>
          <nd ref="20101" lat="51.2500001" lon="7.1500001"/>
        </way>

      </osm>
      """

  @id:Q0072 @old:implicit_areas-is_in_n_202
  Scenario: Areas of a node in the northern index tile of the south-to-north rectangle
    The node lies one step inside the northwestern vertex of the south-to-north
    rectangle, in the northernmost of its three index tiles. is_in returns that
    rectangle only.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      node(20242);is_in;out geom;
      """
    Then the query completes
    And standard error is
      """
      encoding remark: Please enter your query and terminate it with CTRL+D.
      runtime remark: Timeout is 180 and maxsize is 536870912.
      """
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="202">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2600001" maxlon="7.1510001"/>
          <nd ref="20201" lat="51.2500001" lon="7.1500001"/>
          <nd ref="20202" lat="51.2500001" lon="7.1510001"/>
          <nd ref="20203" lat="51.2600001" lon="7.1510001"/>
          <nd ref="20204" lat="51.2600001" lon="7.1500001"/>
          <nd ref="20201" lat="51.2500001" lon="7.1500001"/>
        </way>

      </osm>
      """

  @id:Q0073 @old:implicit_areas-is_in_n_204_205
  Scenario: Areas of a node on the antimeridian
    The node lies on the antimeridian, one step north of the southern edges of
    both rectangles that cross it. is_in returns both rectangles.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      node(20495);is_in;out geom;
      """
    Then the query completes
    And standard error is
      """
      encoding remark: Please enter your query and terminate it with CTRL+D.
      runtime remark: Timeout is 180 and maxsize is 536870912.
      """
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="204">
          <bounds minlat="51.2500001" minlon="179.9990001" maxlat="51.2510001" maxlon="-179.9990001"/>
          <nd ref="20401" lat="51.2500001" lon="179.9990001"/>
          <nd ref="20402" lat="51.2500001" lon="-179.9990001"/>
          <nd ref="20403" lat="51.2510001" lon="-179.9990001"/>
          <nd ref="20404" lat="51.2510001" lon="179.9990001"/>
          <nd ref="20401" lat="51.2500001" lon="179.9990001"/>
        </way>
        <way id="205">
          <bounds minlat="51.2500001" minlon="179.9990001" maxlat="51.2700001" maxlon="-179.9990001"/>
          <nd ref="20501" lat="51.2500001" lon="179.9990001"/>
          <nd ref="20502" lat="51.2500001" lon="-179.9990001"/>
          <nd ref="20503" lat="51.2700001" lon="-179.9990001"/>
          <nd ref="20504" lat="51.2700001" lon="179.9990001"/>
          <nd ref="20501" lat="51.2500001" lon="179.9990001"/>
        </way>

      </osm>
      """

  @id:Q0074 @old:implicit_areas-is_in_nn_102
  Scenario: Areas of two nodes inside the diamond and on the outlines of the two rectangles
    One node lies one step west of the eastern vertex of the diamond, on the
    northern edge of the west-to-east rectangle. The other lies one step south
    of the northern vertex of the diamond, on the eastern edge of the
    south-to-north rectangle. is_in returns the diamond and both rectangles,
    because a node on an outline is in the area.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      node(id:10227,10231);is_in;out geom;
      """
    Then the query completes
    And standard error is
      """
      encoding remark: Please enter your query and terminate it with CTRL+D.
      runtime remark: Timeout is 180 and maxsize is 536870912.
      """
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="102">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2520001" maxlon="7.1520001"/>
          <nd ref="10201" lat="51.2500001" lon="7.1510001"/>
          <nd ref="10202" lat="51.2510001" lon="7.1520001"/>
          <nd ref="10203" lat="51.2520001" lon="7.1510001"/>
          <nd ref="10204" lat="51.2510001" lon="7.1500001"/>
          <nd ref="10201" lat="51.2500001" lon="7.1510001"/>
        </way>
        <way id="201">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2510001" maxlon="7.1600001"/>
          <nd ref="20101" lat="51.2500001" lon="7.1500001"/>
          <nd ref="20102" lat="51.2500001" lon="7.1600001"/>
          <nd ref="20103" lat="51.2510001" lon="7.1600001"/>
          <nd ref="20104" lat="51.2510001" lon="7.1500001"/>
          <nd ref="20101" lat="51.2500001" lon="7.1500001"/>
        </way>
        <way id="202">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2600001" maxlon="7.1510001"/>
          <nd ref="20201" lat="51.2500001" lon="7.1500001"/>
          <nd ref="20202" lat="51.2500001" lon="7.1510001"/>
          <nd ref="20203" lat="51.2600001" lon="7.1510001"/>
          <nd ref="20204" lat="51.2600001" lon="7.1500001"/>
          <nd ref="20201" lat="51.2500001" lon="7.1500001"/>
        </way>

      </osm>
      """

  @id:Q0075 @old:implicit_areas-is_in_nn_201_202
  Scenario: Areas of two nodes in the rectangles that cross index tile boundaries
    One node lies one step inside the southeastern vertex of the west-to-east
    rectangle, in the eastern of its two index tiles. The other lies one step
    inside the northwestern vertex of the south-to-north rectangle, in the
    northernmost of its three index tiles. is_in returns both rectangles.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      node(id:20126,20242);is_in;out geom;
      """
    Then the query completes
    And standard error is
      """
      encoding remark: Please enter your query and terminate it with CTRL+D.
      runtime remark: Timeout is 180 and maxsize is 536870912.
      """
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="201">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2510001" maxlon="7.1600001"/>
          <nd ref="20101" lat="51.2500001" lon="7.1500001"/>
          <nd ref="20102" lat="51.2500001" lon="7.1600001"/>
          <nd ref="20103" lat="51.2510001" lon="7.1600001"/>
          <nd ref="20104" lat="51.2510001" lon="7.1500001"/>
          <nd ref="20101" lat="51.2500001" lon="7.1500001"/>
        </way>
        <way id="202">
          <bounds minlat="51.2500001" minlon="7.1500001" maxlat="51.2600001" maxlon="7.1510001"/>
          <nd ref="20201" lat="51.2500001" lon="7.1500001"/>
          <nd ref="20202" lat="51.2500001" lon="7.1510001"/>
          <nd ref="20203" lat="51.2600001" lon="7.1510001"/>
          <nd ref="20204" lat="51.2600001" lon="7.1500001"/>
          <nd ref="20201" lat="51.2500001" lon="7.1500001"/>
        </way>

      </osm>
      """
