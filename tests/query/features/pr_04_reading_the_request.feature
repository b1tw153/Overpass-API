Feature: Reading the query from standard input
  The osm3s_query program reads the query text from standard input. Earlier it
  read line by line and added a newline to the end of the text. The pull
  request makes it keep the text exactly as sent.

  This matters in two cases. An empty request used to turn into a single
  newline, so the error message described an empty request as containing "only
  whitespace". A request without a final newline now reaches the parser without
  one, which must not cause an error.

  The first scenario shows a bug fix. The second guards against a regression.
  Reference: https://github.com/fossgis/Overpass-API/pull/4

  Background:
    Given a base database with the elements
      """
      n1 x7.001 y51.001 Tamenity=bench
      n2 x7.002 y51.002 Tamenity=bench
      n3 x7.003 y51.003 Tamenity=waste_basket
      """

  Scenario: An empty request is reported as empty
    Bug fix. The request has zero bytes. Before the fix, the error was "Your
    input contains only whitespace."

    When I run the query with osm3s_query
      """
      """
    Then the query fails with the errors
      """
      encoding error: Your input is empty.
      """
    And the CSV output is empty

  Scenario: A final line comment without a newline is harmless
    Regression guard. A line comment normally ends at a newline. Here the
    request ends inside the comment without a newline, because pytest-bdd
    drops the newline before the end of the docstring, and the parser must
    accept that. Node 3 is not a bench, so the query must not return it.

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
