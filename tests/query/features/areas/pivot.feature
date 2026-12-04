Feature: The pivot filter
  The `pivot` filter selects the ways and relations that the areas of the input
  set come from. It works with a set named in the query or with the default set.
  In these scenarios the input set holds way 101 of the file
  "implicit-areas.osm", a closed way that Overpass treats as an area at query
  time. pivot returns that way.

  Each scenario creates the two empty area files, because the old runner does
  for every case. These queries do not read them. The scenarios import without a
  database timestamp, as the old cases do.

  @id:Q0076 @old:implicit_areas-pivot_a
  Scenario: Pivot of a named set
    The set a holds way 101. way(pivot.a) returns way 101.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(101)->.a;way(pivot.a);out ids;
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

        <way id="101"/>

      </osm>
      """

  @id:Q0077 @old:implicit_areas-pivot_a_default
  Scenario: Pivot of a named set when the default set holds the same way
    The set a and the default set both hold way 101. The query filters the
    default set with pivot of a, and returns way 101.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(101)->.a;way(101);way._(pivot.a);out ids;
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

        <way id="101"/>

      </osm>
      """

  @id:Q0078 @old:implicit_areas-pivot_a_set_b
  Scenario: Pivot of a named set applied to an empty set
    The set a holds way 101. The query filters the set b, which is empty, with
    pivot of a, so the result is empty.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(101)->.a;way.b(pivot.a);out ids;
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


      </osm>
      """

  @id:Q0079 @old:implicit_areas-pivot_default
  Scenario: Pivot of the default set
    The default set holds way 101. way(pivot) returns way 101.

    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(101);way(pivot);out ids;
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

        <way id="101"/>

      </osm>
      """
