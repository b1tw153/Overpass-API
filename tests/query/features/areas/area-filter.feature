Feature: The area filter
  The filter `area` selects the elements in the areas of the input set. The
  areas come from closed ways. The ways differ in shape and in position to the
  block boundaries of the database.
  Each scenario creates the two empty area files. These queries need them.
  The scenarios import without a database timestamp, as the old cases do. With
  a timestamp the build would also write `areas` with the value of `osm_base`,
  because of the line `area_timestamp = de_escape(timestamp);` in
  `src/overpass_api/dispatch/dispatcher_stub.cc`, line 336, which should read
  `area_timestamp`.

  @id:Q0080 @old:implicit_areas-way_101
  Scenario: The area filter on a square within a block selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(101);node(area)(if:id()>=10100 && id()<=10199);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="10101" lat="51.2500001" lon="7.1500001"/>
        <node id="10102" lat="51.2500001" lon="7.1510001"/>
        <node id="10103" lat="51.2510001" lon="7.1510001"/>
        <node id="10104" lat="51.2510001" lon="7.1500001"/>
        <node id="10113" lat="51.2500001" lon="7.1500002"/>
        <node id="10114" lat="51.2500002" lon="7.1500002"/>
        <node id="10115" lat="51.2500002" lon="7.1500001"/>
        <node id="10125" lat="51.2500002" lon="7.1510001"/>
        <node id="10126" lat="51.2500002" lon="7.1510000"/>
        <node id="10127" lat="51.2500001" lon="7.1510000"/>
        <node id="10131" lat="51.2510000" lon="7.1510001"/>
        <node id="10137" lat="51.2510001" lon="7.1510000"/>
        <node id="10138" lat="51.2510000" lon="7.1510000"/>
        <node id="10141" lat="51.2510000" lon="7.1500001"/>
        <node id="10142" lat="51.2510000" lon="7.1500002"/>
        <node id="10143" lat="51.2510001" lon="7.1500002"/>

      </osm>
      """

  @id:Q0081 @old:implicit_areas-way_101_r
  Scenario: The area filter on a square within a block selects relations
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(101);rel(area)(if:id()>=10100 && id()<=10199);out geom;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <relation id="10101">
          <bounds minlat="51.2500002" minlon="7.1500002" maxlat="51.2500002" maxlon="7.1500002"/>
          <member type="node" ref="10114" role="" lat="51.2500002" lon="7.1500002"/>
        </relation>
        <relation id="10103">
          <bounds minlat="51.2500000" minlon="7.1500000" maxlat="51.2500002" maxlon="7.1500002"/>
          <member type="node" ref="10118" role="" lat="51.2500000" lon="7.1500000"/>
          <member type="node" ref="10114" role="" lat="51.2500002" lon="7.1500002"/>
        </relation>
        <relation id="10105">
          <bounds minlat="51.2500002" minlon="7.1500001" maxlat="51.2500002" maxlon="7.1500002"/>
          <member type="node" ref="10115" role="" lat="51.2500002" lon="7.1500001"/>
          <member type="node" ref="10114" role="" lat="51.2500002" lon="7.1500002"/>
        </relation>
        <relation id="10151">
          <bounds minlat="51.2505000" minlon="7.1500000" maxlat="51.2505000" maxlon="7.1500002"/>
          <member type="way" ref="10101" role="">
            <nd lat="51.2505000" lon="7.1500000"/>
            <nd lat="51.2505000" lon="7.1500002"/>
          </member>
        </relation>
        <relation id="10153">
          <bounds minlat="51.2500001" minlon="7.1500000" maxlat="51.2505000" maxlon="7.1510002"/>
          <member type="way" ref="10141" role="">
            <nd lat="51.2501001" lon="7.1510002"/>
            <nd lat="51.2500001" lon="7.1510002"/>
          </member>
          <member type="way" ref="10101" role="">
            <nd lat="51.2505000" lon="7.1500000"/>
            <nd lat="51.2505000" lon="7.1500002"/>
          </member>
        </relation>

      </osm>
      """

  @id:Q0082 @old:implicit_areas-way_101_w
  Scenario: The area filter on a square within a block selects ways
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(101);way(area)(if:id()>=10100 && id()<=10199);out geom;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <way id="10101">
          <bounds minlat="51.2505000" minlon="7.1500000" maxlat="51.2505000" maxlon="7.1500002"/>
          <nd ref="101011" lat="51.2505000" lon="7.1500000"/>
          <nd ref="101021" lat="51.2505000" lon="7.1500002"/>
        </way>
        <way id="10102">
          <bounds minlat="51.2505000" minlon="7.1500000" maxlat="51.2505000" maxlon="7.1500002"/>
          <nd ref="101021" lat="51.2505000" lon="7.1500002"/>
          <nd ref="101011" lat="51.2505000" lon="7.1500000"/>
        </way>
        <way id="10103">
          <bounds minlat="51.2505000" minlon="7.1510000" maxlat="51.2505000" maxlon="7.1510002"/>
          <nd ref="101031" lat="51.2505000" lon="7.1510002"/>
          <nd ref="101041" lat="51.2505000" lon="7.1510000"/>
        </way>
        <way id="10104">
          <bounds minlat="51.2505000" minlon="7.1510000" maxlat="51.2505000" maxlon="7.1510002"/>
          <nd ref="101041" lat="51.2505000" lon="7.1510000"/>
          <nd ref="101031" lat="51.2505000" lon="7.1510002"/>
        </way>
        <way id="10151">
          <bounds minlat="51.2505000" minlon="7.1500000" maxlat="51.2505000" maxlon="7.1510002"/>
          <nd ref="101511" lat="51.2505000" lon="7.1500000"/>
          <nd ref="101512" lat="51.2505000" lon="7.1510002"/>
        </way>
        <way id="10152">
          <bounds minlat="51.2500000" minlon="7.1505000" maxlat="51.2510002" maxlon="7.1505000"/>
          <nd ref="101521" lat="51.2500000" lon="7.1505000"/>
          <nd ref="101522" lat="51.2510002" lon="7.1505000"/>
        </way>
        <way id="10153">
          <bounds minlat="51.2500000" minlon="7.1500000" maxlat="51.2510002" maxlon="7.1510002"/>
          <nd ref="101531" lat="51.2500000" lon="7.1510002"/>
          <nd ref="101532" lat="51.2510002" lon="7.1500000"/>
        </way>

      </osm>
      """

  @id:Q0083 @old:implicit_areas-way_102
  Scenario: The area filter on a diamond within a block, probed at vertices and edges, selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(102);node(area)(if:id()>=10200 && id()<=10299);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="10201" lat="51.2500001" lon="7.1510001"/>
        <node id="10202" lat="51.2510001" lon="7.1520001"/>
        <node id="10203" lat="51.2520001" lon="7.1510001"/>
        <node id="10204" lat="51.2510001" lon="7.1500001"/>
        <node id="10214" lat="51.2500002" lon="7.1510002"/>
        <node id="10215" lat="51.2500002" lon="7.1510001"/>
        <node id="10216" lat="51.2500002" lon="7.1510000"/>
        <node id="10226" lat="51.2510002" lon="7.1520000"/>
        <node id="10227" lat="51.2510001" lon="7.1520000"/>
        <node id="10228" lat="51.2510000" lon="7.1520000"/>
        <node id="10231" lat="51.2520000" lon="7.1510001"/>
        <node id="10232" lat="51.2520000" lon="7.1510002"/>
        <node id="10238" lat="51.2520000" lon="7.1510000"/>
        <node id="10242" lat="51.2510000" lon="7.1500002"/>
        <node id="10243" lat="51.2510001" lon="7.1500002"/>
        <node id="10244" lat="51.2510002" lon="7.1500002"/>
        <node id="10254" lat="51.2505002" lon="7.1515002"/>
        <node id="10255" lat="51.2505002" lon="7.1515001"/>
        <node id="10256" lat="51.2505002" lon="7.1515000"/>
        <node id="10257" lat="51.2505001" lon="7.1515000"/>
        <node id="10258" lat="51.2505000" lon="7.1515000"/>
        <node id="10261" lat="51.2515000" lon="7.1515001"/>
        <node id="10262" lat="51.2515000" lon="7.1515002"/>
        <node id="10266" lat="51.2515002" lon="7.1515000"/>
        <node id="10267" lat="51.2515001" lon="7.1515000"/>
        <node id="10268" lat="51.2515000" lon="7.1515000"/>
        <node id="10271" lat="51.2515000" lon="7.1505001"/>
        <node id="10272" lat="51.2515000" lon="7.1505002"/>
        <node id="10273" lat="51.2515001" lon="7.1505002"/>
        <node id="10274" lat="51.2515002" lon="7.1505002"/>
        <node id="10278" lat="51.2515000" lon="7.1505000"/>
        <node id="10282" lat="51.2505000" lon="7.1505002"/>
        <node id="10283" lat="51.2505001" lon="7.1505002"/>
        <node id="10284" lat="51.2505002" lon="7.1505002"/>
        <node id="10285" lat="51.2505002" lon="7.1505001"/>
        <node id="10286" lat="51.2505002" lon="7.1505000"/>

      </osm>
      """

  @id:Q0084 @old:implicit_areas-way_103
  Scenario: The area filter on a square at a western and a southern block boundary selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(103);node(area)(if:id()>=10300 && id()<=10399);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="10301" lat="51.2458880" lon="7.1499776"/>
        <node id="10302" lat="51.2458880" lon="7.1532544"/>
        <node id="10303" lat="51.2491648" lon="7.1532544"/>
        <node id="10304" lat="51.2491648" lon="7.1499776"/>
        <node id="10313" lat="51.2458880" lon="7.1499777"/>
        <node id="10314" lat="51.2458881" lon="7.1499777"/>
        <node id="10315" lat="51.2458881" lon="7.1499776"/>
        <node id="10325" lat="51.2458881" lon="7.1532544"/>
        <node id="10326" lat="51.2458881" lon="7.1532543"/>
        <node id="10327" lat="51.2458880" lon="7.1532543"/>
        <node id="10331" lat="51.2491647" lon="7.1532544"/>
        <node id="10337" lat="51.2491648" lon="7.1532543"/>
        <node id="10338" lat="51.2491647" lon="7.1532543"/>
        <node id="10341" lat="51.2491647" lon="7.1499776"/>
        <node id="10342" lat="51.2491647" lon="7.1499777"/>
        <node id="10343" lat="51.2491648" lon="7.1499777"/>

      </osm>
      """

  @id:Q0085 @old:implicit_areas-way_201
  Scenario: The area filter on a rectangle across two blocks west to east selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(201);node(area)(if:id()>=20100 && id()<=20199);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="20101" lat="51.2500001" lon="7.1500001"/>
        <node id="20102" lat="51.2500001" lon="7.1600001"/>
        <node id="20103" lat="51.2510001" lon="7.1600001"/>
        <node id="20104" lat="51.2510001" lon="7.1500001"/>
        <node id="20113" lat="51.2500001" lon="7.1500002"/>
        <node id="20114" lat="51.2500002" lon="7.1500002"/>
        <node id="20115" lat="51.2500002" lon="7.1500001"/>
        <node id="20125" lat="51.2500002" lon="7.1600001"/>
        <node id="20126" lat="51.2500002" lon="7.1600000"/>
        <node id="20127" lat="51.2500001" lon="7.1600000"/>
        <node id="20131" lat="51.2510000" lon="7.1600001"/>
        <node id="20137" lat="51.2510001" lon="7.1600000"/>
        <node id="20138" lat="51.2510000" lon="7.1600000"/>
        <node id="20141" lat="51.2510000" lon="7.1500001"/>
        <node id="20142" lat="51.2510000" lon="7.1500002"/>
        <node id="20143" lat="51.2510001" lon="7.1500002"/>

      </osm>
      """

  @id:Q0086 @old:implicit_areas-way_202
  Scenario: The area filter on a rectangle across two blocks south to north selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(202);node(area)(if:id()>=20200 && id()<=20299);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="20201" lat="51.2500001" lon="7.1500001"/>
        <node id="20202" lat="51.2500001" lon="7.1510001"/>
        <node id="20203" lat="51.2600001" lon="7.1510001"/>
        <node id="20204" lat="51.2600001" lon="7.1500001"/>
        <node id="20213" lat="51.2500001" lon="7.1500002"/>
        <node id="20214" lat="51.2500002" lon="7.1500002"/>
        <node id="20215" lat="51.2500002" lon="7.1500001"/>
        <node id="20225" lat="51.2500002" lon="7.1510001"/>
        <node id="20226" lat="51.2500002" lon="7.1510000"/>
        <node id="20227" lat="51.2500001" lon="7.1510000"/>
        <node id="20231" lat="51.2600000" lon="7.1510001"/>
        <node id="20237" lat="51.2600001" lon="7.1510000"/>
        <node id="20238" lat="51.2600000" lon="7.1510000"/>
        <node id="20241" lat="51.2600000" lon="7.1500001"/>
        <node id="20242" lat="51.2600000" lon="7.1500002"/>
        <node id="20243" lat="51.2600001" lon="7.1500002"/>

      </osm>
      """

  @id:Q0087 @old:implicit_areas-way_203
  Scenario: The area filter on a trapeze with its southwestern vertex on a block boundary selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(203);node(area)(if:id()>=20300 && id()<=20399);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="20301" lat="51.2458880" lon="7.1499776"/>
        <node id="20302" lat="51.2458880" lon="7.1532544"/>
        <node id="20303" lat="51.2491648" lon="7.1532544"/>
        <node id="20304" lat="51.2491648" lon="7.1483392"/>
        <node id="20313" lat="51.2458880" lon="7.1499777"/>
        <node id="20314" lat="51.2458881" lon="7.1499777"/>
        <node id="20315" lat="51.2458881" lon="7.1499776"/>
        <node id="20325" lat="51.2458881" lon="7.1532544"/>
        <node id="20326" lat="51.2458881" lon="7.1532543"/>
        <node id="20327" lat="51.2458880" lon="7.1532543"/>
        <node id="20331" lat="51.2491647" lon="7.1532544"/>
        <node id="20337" lat="51.2491648" lon="7.1532543"/>
        <node id="20338" lat="51.2491647" lon="7.1532543"/>
        <node id="20342" lat="51.2491647" lon="7.1483393"/>
        <node id="20343" lat="51.2491648" lon="7.1483393"/>

      </osm>
      """

  @id:Q0088 @old:implicit_areas-way_204
  Scenario: The area filter on a rectangle across the antimeridian, one block high, selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(204);node(area)(if:id()>=20400 && id()<=20499);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="20401" lat="51.2500001" lon="179.9990001"/>
        <node id="20402" lat="51.2500001" lon="-179.9990001"/>
        <node id="20403" lat="51.2510001" lon="-179.9990001"/>
        <node id="20404" lat="51.2510001" lon="179.9990001"/>
        <node id="20413" lat="51.2500001" lon="179.9990002"/>
        <node id="20414" lat="51.2500002" lon="179.9990002"/>
        <node id="20415" lat="51.2500002" lon="179.9990001"/>
        <node id="20425" lat="51.2500002" lon="-179.9990001"/>
        <node id="20426" lat="51.2500002" lon="-179.9990002"/>
        <node id="20427" lat="51.2500001" lon="-179.9990002"/>
        <node id="20431" lat="51.2510000" lon="-179.9990001"/>
        <node id="20437" lat="51.2510001" lon="-179.9990002"/>
        <node id="20438" lat="51.2510000" lon="-179.9990002"/>
        <node id="20441" lat="51.2510000" lon="179.9990001"/>
        <node id="20442" lat="51.2510000" lon="179.9990002"/>
        <node id="20443" lat="51.2510001" lon="179.9990002"/>
        <node id="20495" lat="51.2500002" lon="180.0000000"/>

      </osm>
      """

  @id:Q0089 @old:implicit_areas-way_205
  Scenario: The area filter on a rectangle across the antimeridian, three blocks high, selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(205);node(area)(if:id()>=20500 && id()<=20599);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="20501" lat="51.2500001" lon="179.9990001"/>
        <node id="20502" lat="51.2500001" lon="-179.9990001"/>
        <node id="20503" lat="51.2700001" lon="-179.9990001"/>
        <node id="20504" lat="51.2700001" lon="179.9990001"/>
        <node id="20513" lat="51.2500001" lon="179.9990002"/>
        <node id="20514" lat="51.2500002" lon="179.9990002"/>
        <node id="20515" lat="51.2500002" lon="179.9990001"/>
        <node id="20525" lat="51.2500002" lon="-179.9990001"/>
        <node id="20526" lat="51.2500002" lon="-179.9990002"/>
        <node id="20527" lat="51.2500001" lon="-179.9990002"/>
        <node id="20531" lat="51.2700000" lon="-179.9990001"/>
        <node id="20537" lat="51.2700001" lon="-179.9990002"/>
        <node id="20538" lat="51.2700000" lon="-179.9990002"/>
        <node id="20541" lat="51.2700000" lon="179.9990001"/>
        <node id="20542" lat="51.2700000" lon="179.9990002"/>
        <node id="20543" lat="51.2700001" lon="179.9990002"/>

      </osm>
      """

  @id:Q0090 @old:implicit_areas-way_311
  Scenario: The area filter on a triangle with a southwest to northeast edge just south of a block boundary point and a southeast vertex selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(311);node(area)(if:id()>=30600 && id()<=30699);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="30620" lat="51.2458880" lon="7.1499808"/>
        <node id="30621" lat="51.2458879" lon="7.1499808"/>
        <node id="30622" lat="51.2458879" lon="7.1499809"/>
        <node id="30623" lat="51.2458880" lon="7.1499809"/>
        <node id="30624" lat="51.2458881" lon="7.1499809"/>
        <node id="30625" lat="51.2458881" lon="7.1499808"/>
        <node id="30626" lat="51.2458881" lon="7.1499807"/>
        <node id="30627" lat="51.2458880" lon="7.1499807"/>
        <node id="30628" lat="51.2458879" lon="7.1499807"/>
        <node id="30630" lat="51.2458848" lon="7.1499776"/>
        <node id="30631" lat="51.2458847" lon="7.1499776"/>
        <node id="30632" lat="51.2458847" lon="7.1499777"/>
        <node id="30633" lat="51.2458848" lon="7.1499777"/>
        <node id="30634" lat="51.2458849" lon="7.1499777"/>
        <node id="30635" lat="51.2458849" lon="7.1499776"/>
        <node id="30636" lat="51.2458849" lon="7.1499775"/>
        <node id="30637" lat="51.2458848" lon="7.1499775"/>
        <node id="30638" lat="51.2458847" lon="7.1499775"/>

      </osm>
      """

  @id:Q0091 @old:implicit_areas-way_312
  Scenario: The area filter on a triangle with a southwest to northeast edge just north of a block boundary point and a southeast vertex selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(312);node(area)(if:id()>=30600 && id()<=30699);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="30600" lat="51.2458880" lon="7.1499776"/>
        <node id="30601" lat="51.2458879" lon="7.1499776"/>
        <node id="30602" lat="51.2458879" lon="7.1499777"/>
        <node id="30603" lat="51.2458880" lon="7.1499777"/>
        <node id="30604" lat="51.2458881" lon="7.1499777"/>
        <node id="30605" lat="51.2458881" lon="7.1499776"/>
        <node id="30606" lat="51.2458881" lon="7.1499775"/>
        <node id="30607" lat="51.2458880" lon="7.1499775"/>
        <node id="30608" lat="51.2458879" lon="7.1499775"/>
        <node id="30620" lat="51.2458880" lon="7.1499808"/>
        <node id="30621" lat="51.2458879" lon="7.1499808"/>
        <node id="30622" lat="51.2458879" lon="7.1499809"/>
        <node id="30623" lat="51.2458880" lon="7.1499809"/>
        <node id="30624" lat="51.2458881" lon="7.1499809"/>
        <node id="30625" lat="51.2458881" lon="7.1499808"/>
        <node id="30626" lat="51.2458881" lon="7.1499807"/>
        <node id="30627" lat="51.2458880" lon="7.1499807"/>
        <node id="30628" lat="51.2458879" lon="7.1499807"/>
        <node id="30630" lat="51.2458848" lon="7.1499776"/>
        <node id="30631" lat="51.2458847" lon="7.1499776"/>
        <node id="30632" lat="51.2458847" lon="7.1499777"/>
        <node id="30633" lat="51.2458848" lon="7.1499777"/>
        <node id="30634" lat="51.2458849" lon="7.1499777"/>
        <node id="30635" lat="51.2458849" lon="7.1499776"/>
        <node id="30636" lat="51.2458849" lon="7.1499775"/>
        <node id="30637" lat="51.2458848" lon="7.1499775"/>
        <node id="30638" lat="51.2458847" lon="7.1499775"/>

      </osm>
      """

  @id:Q0092 @old:implicit_areas-way_313
  Scenario: The area filter on a triangle with a southwest to northeast edge just south of a block boundary point and a northwest vertex selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(313);node(area)(if:id()>=30600 && id()<=30699);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="30600" lat="51.2458880" lon="7.1499776"/>
        <node id="30601" lat="51.2458879" lon="7.1499776"/>
        <node id="30602" lat="51.2458879" lon="7.1499777"/>
        <node id="30603" lat="51.2458880" lon="7.1499777"/>
        <node id="30604" lat="51.2458881" lon="7.1499777"/>
        <node id="30605" lat="51.2458881" lon="7.1499776"/>
        <node id="30606" lat="51.2458881" lon="7.1499775"/>
        <node id="30607" lat="51.2458880" lon="7.1499775"/>
        <node id="30608" lat="51.2458879" lon="7.1499775"/>
        <node id="30610" lat="51.2458880" lon="7.1499744"/>
        <node id="30611" lat="51.2458879" lon="7.1499744"/>
        <node id="30612" lat="51.2458879" lon="7.1499745"/>
        <node id="30613" lat="51.2458880" lon="7.1499745"/>
        <node id="30614" lat="51.2458881" lon="7.1499745"/>
        <node id="30615" lat="51.2458881" lon="7.1499744"/>
        <node id="30616" lat="51.2458881" lon="7.1499743"/>
        <node id="30617" lat="51.2458880" lon="7.1499743"/>
        <node id="30618" lat="51.2458879" lon="7.1499743"/>
        <node id="30640" lat="51.2458912" lon="7.1499776"/>
        <node id="30641" lat="51.2458911" lon="7.1499776"/>
        <node id="30642" lat="51.2458911" lon="7.1499777"/>
        <node id="30643" lat="51.2458912" lon="7.1499777"/>
        <node id="30644" lat="51.2458913" lon="7.1499777"/>
        <node id="30645" lat="51.2458913" lon="7.1499776"/>
        <node id="30646" lat="51.2458913" lon="7.1499775"/>
        <node id="30647" lat="51.2458912" lon="7.1499775"/>
        <node id="30648" lat="51.2458911" lon="7.1499775"/>

      </osm>
      """

  @id:Q0093 @old:implicit_areas-way_314
  Scenario: The area filter on a triangle with a southwest to northeast edge just north of a block boundary point and a northwest vertex selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(314);node(area)(if:id()>=30600 && id()<=30699);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="30610" lat="51.2458880" lon="7.1499744"/>
        <node id="30611" lat="51.2458879" lon="7.1499744"/>
        <node id="30612" lat="51.2458879" lon="7.1499745"/>
        <node id="30613" lat="51.2458880" lon="7.1499745"/>
        <node id="30614" lat="51.2458881" lon="7.1499745"/>
        <node id="30615" lat="51.2458881" lon="7.1499744"/>
        <node id="30616" lat="51.2458881" lon="7.1499743"/>
        <node id="30617" lat="51.2458880" lon="7.1499743"/>
        <node id="30618" lat="51.2458879" lon="7.1499743"/>
        <node id="30640" lat="51.2458912" lon="7.1499776"/>
        <node id="30641" lat="51.2458911" lon="7.1499776"/>
        <node id="30642" lat="51.2458911" lon="7.1499777"/>
        <node id="30643" lat="51.2458912" lon="7.1499777"/>
        <node id="30644" lat="51.2458913" lon="7.1499777"/>
        <node id="30645" lat="51.2458913" lon="7.1499776"/>
        <node id="30646" lat="51.2458913" lon="7.1499775"/>
        <node id="30647" lat="51.2458912" lon="7.1499775"/>
        <node id="30648" lat="51.2458911" lon="7.1499775"/>

      </osm>
      """

  @id:Q0094 @old:implicit_areas-way_321
  Scenario: The area filter on a triangle with a southeast to northwest edge just south of a block boundary point and a southwest vertex selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(321);node(area)(if:id()>=30600 && id()<=30699);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="30610" lat="51.2458880" lon="7.1499744"/>
        <node id="30611" lat="51.2458879" lon="7.1499744"/>
        <node id="30612" lat="51.2458879" lon="7.1499745"/>
        <node id="30613" lat="51.2458880" lon="7.1499745"/>
        <node id="30614" lat="51.2458881" lon="7.1499745"/>
        <node id="30615" lat="51.2458881" lon="7.1499744"/>
        <node id="30616" lat="51.2458881" lon="7.1499743"/>
        <node id="30617" lat="51.2458880" lon="7.1499743"/>
        <node id="30618" lat="51.2458879" lon="7.1499743"/>
        <node id="30630" lat="51.2458848" lon="7.1499776"/>
        <node id="30631" lat="51.2458847" lon="7.1499776"/>
        <node id="30632" lat="51.2458847" lon="7.1499777"/>
        <node id="30633" lat="51.2458848" lon="7.1499777"/>
        <node id="30634" lat="51.2458849" lon="7.1499777"/>
        <node id="30635" lat="51.2458849" lon="7.1499776"/>
        <node id="30636" lat="51.2458849" lon="7.1499775"/>
        <node id="30637" lat="51.2458848" lon="7.1499775"/>
        <node id="30638" lat="51.2458847" lon="7.1499775"/>

      </osm>
      """

  @id:Q0095 @old:implicit_areas-way_322
  Scenario: The area filter on a triangle with a southeast to northwest edge just north of a block boundary point and a southwest vertex selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(322);node(area)(if:id()>=30600 && id()<=30699);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="30600" lat="51.2458880" lon="7.1499776"/>
        <node id="30601" lat="51.2458879" lon="7.1499776"/>
        <node id="30602" lat="51.2458879" lon="7.1499777"/>
        <node id="30603" lat="51.2458880" lon="7.1499777"/>
        <node id="30604" lat="51.2458881" lon="7.1499777"/>
        <node id="30605" lat="51.2458881" lon="7.1499776"/>
        <node id="30606" lat="51.2458881" lon="7.1499775"/>
        <node id="30607" lat="51.2458880" lon="7.1499775"/>
        <node id="30608" lat="51.2458879" lon="7.1499775"/>
        <node id="30610" lat="51.2458880" lon="7.1499744"/>
        <node id="30611" lat="51.2458879" lon="7.1499744"/>
        <node id="30612" lat="51.2458879" lon="7.1499745"/>
        <node id="30613" lat="51.2458880" lon="7.1499745"/>
        <node id="30614" lat="51.2458881" lon="7.1499745"/>
        <node id="30615" lat="51.2458881" lon="7.1499744"/>
        <node id="30616" lat="51.2458881" lon="7.1499743"/>
        <node id="30617" lat="51.2458880" lon="7.1499743"/>
        <node id="30618" lat="51.2458879" lon="7.1499743"/>
        <node id="30630" lat="51.2458848" lon="7.1499776"/>
        <node id="30631" lat="51.2458847" lon="7.1499776"/>
        <node id="30632" lat="51.2458847" lon="7.1499777"/>
        <node id="30633" lat="51.2458848" lon="7.1499777"/>
        <node id="30634" lat="51.2458849" lon="7.1499777"/>
        <node id="30635" lat="51.2458849" lon="7.1499776"/>
        <node id="30636" lat="51.2458849" lon="7.1499775"/>
        <node id="30637" lat="51.2458848" lon="7.1499775"/>
        <node id="30638" lat="51.2458847" lon="7.1499775"/>

      </osm>
      """

  @id:Q0096 @old:implicit_areas-way_323
  Scenario: The area filter on a triangle with a southeast to northwest edge just south of a block boundary point and a northeast vertex selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(323);node(area)(if:id()>=30600 && id()<=30699);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="30600" lat="51.2458880" lon="7.1499776"/>
        <node id="30601" lat="51.2458879" lon="7.1499776"/>
        <node id="30602" lat="51.2458879" lon="7.1499777"/>
        <node id="30603" lat="51.2458880" lon="7.1499777"/>
        <node id="30604" lat="51.2458881" lon="7.1499777"/>
        <node id="30605" lat="51.2458881" lon="7.1499776"/>
        <node id="30606" lat="51.2458881" lon="7.1499775"/>
        <node id="30607" lat="51.2458880" lon="7.1499775"/>
        <node id="30608" lat="51.2458879" lon="7.1499775"/>
        <node id="30620" lat="51.2458880" lon="7.1499808"/>
        <node id="30621" lat="51.2458879" lon="7.1499808"/>
        <node id="30622" lat="51.2458879" lon="7.1499809"/>
        <node id="30623" lat="51.2458880" lon="7.1499809"/>
        <node id="30624" lat="51.2458881" lon="7.1499809"/>
        <node id="30625" lat="51.2458881" lon="7.1499808"/>
        <node id="30626" lat="51.2458881" lon="7.1499807"/>
        <node id="30627" lat="51.2458880" lon="7.1499807"/>
        <node id="30628" lat="51.2458879" lon="7.1499807"/>
        <node id="30640" lat="51.2458912" lon="7.1499776"/>
        <node id="30641" lat="51.2458911" lon="7.1499776"/>
        <node id="30642" lat="51.2458911" lon="7.1499777"/>
        <node id="30643" lat="51.2458912" lon="7.1499777"/>
        <node id="30644" lat="51.2458913" lon="7.1499777"/>
        <node id="30645" lat="51.2458913" lon="7.1499776"/>
        <node id="30646" lat="51.2458913" lon="7.1499775"/>
        <node id="30647" lat="51.2458912" lon="7.1499775"/>
        <node id="30648" lat="51.2458911" lon="7.1499775"/>

      </osm>
      """

  @id:Q0097 @old:implicit_areas-way_324
  Scenario: The area filter on a triangle with a southeast to northwest edge just north of a block boundary point and a northeast vertex selects nodes
    Given the imports have no database timestamp
    And a base database from the file "implicit-areas.osm"
    And an empty area database
    When I run the query with osm3s_query
      """
      way(324);node(area)(if:id()>=30600 && id()<=30699);out;
      """
    Then the query completes
    And standard error is empty
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base=""/>

        <node id="30620" lat="51.2458880" lon="7.1499808"/>
        <node id="30621" lat="51.2458879" lon="7.1499808"/>
        <node id="30622" lat="51.2458879" lon="7.1499809"/>
        <node id="30623" lat="51.2458880" lon="7.1499809"/>
        <node id="30624" lat="51.2458881" lon="7.1499809"/>
        <node id="30625" lat="51.2458881" lon="7.1499808"/>
        <node id="30626" lat="51.2458881" lon="7.1499807"/>
        <node id="30627" lat="51.2458880" lon="7.1499807"/>
        <node id="30628" lat="51.2458879" lon="7.1499807"/>
        <node id="30640" lat="51.2458912" lon="7.1499776"/>
        <node id="30641" lat="51.2458911" lon="7.1499776"/>
        <node id="30642" lat="51.2458911" lon="7.1499777"/>
        <node id="30643" lat="51.2458912" lon="7.1499777"/>
        <node id="30644" lat="51.2458913" lon="7.1499777"/>
        <node id="30645" lat="51.2458913" lon="7.1499776"/>
        <node id="30646" lat="51.2458913" lon="7.1499775"/>
        <node id="30647" lat="51.2458912" lon="7.1499775"/>
        <node id="30648" lat="51.2458911" lon="7.1499775"/>

      </osm>
      """
