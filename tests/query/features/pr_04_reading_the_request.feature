Feature: Reading the query from standard input
  Covers https://github.com/fossgis/Overpass-API/pull/4.
  The empty request scenario shows a bug fix. An empty request is reported as
  empty. The line comment scenario guards against a regression. A request can
  end with a line comment and no newline.

  Background:
    Given a base database with the elements
      """
      n1 x7.001 y51.001 Tamenity=bench
      n2 x7.002 y51.002 Tamenity=bench
      n3 x7.003 y51.003 Tamenity=waste_basket
      """

  Scenario: An empty request is reported as empty
    When I run the query with osm3s_query
      """
      """
    Then the query fails with the errors
      """
      encoding error: Your input is empty.
      """
    And the CSV output is empty

  Scenario: A final line comment without a newline is harmless
    When I run the query with osm3s_query
      """
      [out:json];
      node[amenity=bench];out; // benches
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements
      """
      {
        "type": "node",
        "id": 1,
        "lat": 51.001,
        "lon": 7.001,
        "tags": {"amenity": "bench"}
      },
      {
        "type": "node",
        "id": 2,
        "lat": 51.002,
        "lon": 7.002,
        "tags": {"amenity": "bench"}
      }
      """
