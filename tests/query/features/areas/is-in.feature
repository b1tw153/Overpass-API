Feature: The is_in statement
  The statement `is_in` returns the areas that contain a position, or that
  contain the nodes of the input set. The areas come from closed ways. Some
  positions lie on a block boundary or at the antimeridian.
  Each scenario creates the two empty area files. These queries need them.
  The scenarios import without a database timestamp, as the old cases do. With
  a timestamp the build would also write `areas` with the value of `osm_base`,
  because of the line `area_timestamp = de_escape(timestamp);` in
  `src/overpass_api/dispatch/dispatcher_stub.cc`, line 336, which should read
  `area_timestamp`.

  @id:Q0066 @old:implicit_areas-is_in_101_et_al
  Scenario: is_in at a point inside the square and both two-block rectangles
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      is_in(51.2501,7.1501);out geom;
      """
    Then the query completes
    And standard error is empty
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
  Scenario: is_in at a point inside only the west-east rectangle of two blocks
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      is_in(51.2501,7.1599);out geom;
      """
    Then the query completes
    And standard error is empty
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
  Scenario: is_in at a point inside only the south-north rectangle of two blocks
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      is_in(51.2599,7.1501);out geom;
      """
    Then the query completes
    And standard error is empty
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
  Scenario: is_in at longitude 180 returns both rectangles across the antimeridian
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      is_in(51.2501,180.0);out geom;
      """
    Then the query completes
    And standard error is empty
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
  Scenario: is_in of a node inside the square and both two-block rectangles
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      node(10114);is_in;out geom;
      """
    Then the query completes
    And standard error is empty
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
  Scenario: is_in of a node inside only the west-east rectangle of two blocks
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      node(20126);is_in;out geom;
      """
    Then the query completes
    And standard error is empty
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
  Scenario: is_in of a node inside only the south-north rectangle of two blocks
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      node(20242);is_in;out geom;
      """
    Then the query completes
    And standard error is empty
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
  Scenario: is_in of a node at the antimeridian returns both rectangles across it
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      node(20495);is_in;out geom;
      """
    Then the query completes
    And standard error is empty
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
  Scenario: is_in of two nodes returns the diamond and both two-block rectangles
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      node(id:10227,10231);is_in;out geom;
      """
    Then the query completes
    And standard error is empty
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
  Scenario: is_in of two nodes returns the west-east and the south-north rectangles of two blocks
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      node(id:20126,20242);is_in;out geom;
      """
    Then the query completes
    And standard error is empty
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
