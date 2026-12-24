# TODO: Add a step that generates large requests. The program reads a request in
# chunks of 64 KB and rejects one larger than 1 MB. Test a request that spans
# several chunks and requests on both sides of the limit.

Feature: Reading the query from standard input
  The osm3s_query program reads the text of a query from standard input. It
  must pass the text to the parser exactly as sent.

  Before the pull request, the program read the text line by line and added a
  newline at the end. This matters in two cases:
  - An empty request turned into a single newline. The error message then said
    that the request contained "only whitespace" instead of being empty.
  - A request without a final newline now reaches the parser without one. This
    must not cause an error.

  The first scenario shows a bug fix. The second guards against a regression.
  Reference: https://github.com/fossgis/Overpass-API/pull/4

  Background:
    Given the grid using 0.001 degree spacing with the bottom left at 51.001 7.001
      | 1 | 2 | 3 |
    And a base database with the elements
      """
      n1 Tamenity=bench
      n2 Tamenity=bench
      n3 Tamenity=waste_basket
      """

  Scenario: An empty request is reported as empty
    Bug fix. The request has no characters at all. Before the fix, the error was
    "Your input contains only whitespace."

    When osm3s_query runs the query
      """
      """
    Then the query fails with the errors
      """
      encoding error: Your input is empty.
      """
    And the query output is empty

  Scenario: A request can end inside a line comment
    Regression guard. A line comment starts with "//" and normally ends at a
    newline. This request ends inside the comment, without a newline. The parser
    must accept that and run the query.

    The query asks for all benches. Nodes 1 and 2 are benches and must be
    returned. Node 3 is a waste basket and must not be returned.

    # The request has no final newline because pytest-bdd drops the newline
    # before the closing quotes.
    When osm3s_query runs the query
      """
      [out:json];
      node[amenity=bench];
      out; // benches
      """
    Then the query completes without errors
    And the JSON output exactly matches the elements in this order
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
        "lat": 51.001,
        "lon": 7.002,
        "tags": {"amenity": "bench"}
      }
      """
