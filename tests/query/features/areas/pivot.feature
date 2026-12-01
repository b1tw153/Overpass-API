Feature: The pivot filter
  The filter `pivot` selects the way that an area was derived from. It
  works with an input set named by the query or with the default set.
  The scenarios import without a database timestamp, as the old cases do. Each
  scenario creates the two empty area files, because the old runner does for
  every case. These queries do not read them.

  @id:Q0076 @old:implicit_areas-pivot_a
  Scenario: pivot of a named set returns its way
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(101)->.a;way(pivot.a);out ids;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="101"/>

      </osm>
      """

  @id:Q0077 @old:implicit_areas-pivot_a_default
  Scenario: pivot of a named set returns its way when the default set holds the same way
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(101)->.a;way(101);way._(pivot.a);out ids;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="101"/>

      </osm>
      """

  @id:Q0078 @old:implicit_areas-pivot_a_set_b
  Scenario: pivot of a named set applied to the empty set b returns nothing
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(101)->.a;way.b(pivot.a);out ids;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>


      </osm>
      """

  @id:Q0079 @old:implicit_areas-pivot_default
  Scenario: pivot of the default set returns its way
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(101);way(pivot);out ids;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="101"/>

      </osm>
      """
