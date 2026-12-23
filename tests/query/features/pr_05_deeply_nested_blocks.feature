Feature: Nesting limit of union blocks
  The parser limits how deeply statements can nest. The limit is 1023 levels,
  and each union block "( ... );" counts as two. A statement can therefore sit
  inside 511 nested unions but not inside 512.

  A query that nests too deeply must report a parse error, return no elements
  and end. Before the pull request, the parser never got past the statement
  that was too deep. It repeated the same error without limit, and the query
  never ended. The pull request makes the parser stop.

  The two scenarios test both sides of the limit. The one with 511 unions
  guards against a regression. The one with 512 unions shows the bug fix.
  Reference: https://github.com/fossgis/Overpass-API/pull/5

  Background:
    Given a base database with the elements
      """
      n1 x0.0 y0.0 Tname=target
      n2 x0.001 y0.001 Ttourism=camp_site,name=other
      """

  Scenario: 511 nested unions return the innermost result
    Regression guard. This is the deepest nesting that the parser accepts. The
    result of the innermost statement must pass through all the unions. Node 2
    is never selected.

    When I run the query with osm3s_query
      """
      [out:xml];
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      (((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      node(1);
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      );););););););););););););););););););););););););););););););
      out;
      """
    Then the query completes without errors
    And the XML output exactly matches the elements
      """
      <node id="1" lat="0.0000000" lon="0.0000000">
        <tag k="name" v="target"/>
      </node>
      """

  Scenario: 512 nested unions are rejected
    Bug fix. One more union puts the innermost statement over the limit. Before
    the fix, this query never ended. The errors after the nesting errors are
    follow-up errors, because the parser stops in the middle of the query.

    When I run the query with osm3s_query
      """
      [out:xml];
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      ((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((((
      node(1);
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      ););););););););););););););););););););););););););););););););
      out;
      """
    Then the query fails with the errors
      """
      line *: parse error: Nesting of statements is limited to 1023 levels
      line *: parse error: Nesting of statements is limited to 1023 levels
      line *: parse error: Nesting of statements is limited to 1023 levels
      line *: parse error: ';' expected - '(' found.
      line *: parse error: Unknown type ")"
      line *: parse error: An empty query is not allowed
      """
    And the CSV output is empty
