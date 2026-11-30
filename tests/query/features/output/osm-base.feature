Feature: A change updates osm_base in the header

  Scenario Outline: A change with newer elements moves osm_base forward
    Given a <database> database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z"
              changeset="1" uid="42" user="foo"/>
      </osm>
      """
    And the change
      """
      <osmChange version="0.6">
        <create>
          <node id="2" lat="51.0" lon="7.1" version="1" timestamp="2013-07-02T09:00:00Z"
                changeset="2" uid="43" user="bar"/>
        </create>
      </osmChange>
      """
    When I run the query with osm3s_query
      """
      node(id:1);
      out;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-02T09:00:00Z"/>

        <node id="1" lat="51.0" lon="7.0"/>

      </osm>
      """

    Examples:
      | database |
      | base     |
      | meta     |
      | attic    |

  Scenario Outline: A change without timestamps keeps the previous osm_base
    Given a <database> database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z"
              changeset="1" uid="42" user="foo"/>
      </osm>
      """
    And the change
      """
      <osmChange version="0.6">
        <create>
          <node id="2" lat="51.0" lon="7.1" version="1"
                changeset="2" uid="43" user="bar"/>
        </create>
      </osmChange>
      """
    When I run the query with osm3s_query
      """
      node(id:1);
      out;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-07-01T09:00:00Z"/>

        <node id="1" lat="51.0" lon="7.0"/>

      </osm>
      """

    Examples:
      | database |
      | base     |
      | meta     |
      | attic    |

  Scenario Outline: An explicit osm_base value overrides the value from the data
    Given a <database> database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z"
              changeset="1" uid="42" user="foo"/>
      </osm>
      """
    And the osm_base value of later imports and changes is "2013-08-01T00:00:00Z"
    And the change
      """
      <osmChange version="0.6">
        <create>
          <node id="2" lat="51.0" lon="7.1" version="1" timestamp="2013-07-02T09:00:00Z"
                changeset="2" uid="43" user="bar"/>
        </create>
      </osmChange>
      """
    When I run the query with osm3s_query
      """
      node(id:1);
      out;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-08-01T00:00:00Z"/>

        <node id="1" lat="51.0" lon="7.0"/>

      </osm>
      """

    Examples:
      | database |
      | base     |
      | meta     |
      | attic    |

  Scenario: An explicit osm_base value before the database overrides the starting data
    Given the osm_base value of later imports and changes is "2013-08-01T00:00:00Z"
    And a meta database with
      """
      <osm>
        <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z"
              changeset="1" uid="42" user="foo"/>
      </osm>
      """
    When I run the query with osm3s_query
      """
      node(id:1);
      out;
      """
    Then the query completes
    And the XML result is
      """
      <?xml version="1.0" encoding="UTF-8"?>
      <osm version="0.6" generator="Overpass API {build}">
      <note>The data included in this document is from www.openstreetmap.org. The data is made available under ODbL.</note>
      <meta osm_base="2013-08-01T00:00:00Z"/>

        <node id="1" lat="51.0" lon="7.0"/>

      </osm>
      """
