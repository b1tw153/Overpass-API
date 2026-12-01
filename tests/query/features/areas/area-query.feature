Feature: Area queries
  The queries `area(bbox)` and `area[tag]` find areas that Overpass derives from
  closed ways at query time. No area database was built. The data is one file
  that all scenarios of the group share.
  Each scenario creates the two empty area files, because the old runner does
  for every case. These queries do not read them.
  The scenarios import without a database timestamp, as the old cases do. With
  a timestamp the build would also write `areas` with the value of `osm_base`,
  because of the line `area_timestamp = de_escape(timestamp);` in
  `src/overpass_api/dispatch/dispatcher_stub.cc`, line 336, which should read
  `area_timestamp`.

  @id:Q0064 @old:implicit_areas-area_bbox
  Scenario: An area query with a bounding box returns the closed way in it
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      area(51.2,8.1,51.3,8.2);out geom;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="602">
          <bounds minlat="51.2500000" minlon="8.1500000" maxlat="51.2500100" maxlon="8.1500200"/>
          <nd ref="60101" lat="51.2500100" lon="8.1500100"/>
          <nd ref="60102" lat="51.2500000" lon="8.1500000"/>
          <nd ref="60103" lat="51.2500000" lon="8.1500200"/>
          <nd ref="60101" lat="51.2500100" lon="8.1500100"/>
          <tag k="foo" v="bar"/>
        </way>

      </osm>
      """

  @id:Q0065 @old:implicit_areas-area_tag
  Scenario: An area query with a tag returns the closed way with that tag
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      area[foo=bar];out geom;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="602">
          <bounds minlat="51.2500000" minlon="8.1500000" maxlat="51.2500100" maxlon="8.1500200"/>
          <nd ref="60101" lat="51.2500100" lon="8.1500100"/>
          <nd ref="60102" lat="51.2500000" lon="8.1500000"/>
          <nd ref="60103" lat="51.2500000" lon="8.1500200"/>
          <nd ref="60101" lat="51.2500100" lon="8.1500100"/>
          <tag k="foo" v="bar"/>
        </way>

      </osm>
      """
