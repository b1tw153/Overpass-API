Feature: Query statements
  The query statement selects nodes, ways or relations by their tags and by
  other filters. The scenarios translate the cases query_1 to query_50 of the
  old runner run_unittests_statements.sh, except query_42, which the runner
  skips, and the cases query_91 to query_105, query_118 to query_132, query_139
  to query_159 and query_170 to query_174. The cases query_106 to query_117,
  query_133 to query_138, query_160 to query_169 and query_175 to query_178 are
  in query-recurse-statements.feature. Each query is the XML form of what the
  C++ program in src/overpass_api/statements/query.test.cc builds. Each C++
  statement becomes the XML element of the same statement class with the same
  attributes in the same order. The helpers pass attributes that are empty, such
  as v="" or modv="", and the XML gives them as well. The program writes no
  header fields, so the results compare elements only.

  The program gets the node offset 10000000000 as its last argument. The
  perform_query_with_around helper, its first overload, uses it for the node IDs
  that it computes from the size, and so does the perform_query_with_id_query
  helper of the cases 91 to 105 for the nodes. The
  perform_filter_from_previous_element helper uses it for the start ID of the
  nodes. The XML queries give those IDs with the offset. The nodes of the result
  carry the same offset, because the database has it.

  Where the program passes a number computed from the size to a statement, the
  XML gives the text exactly as the program passes it. The
  perform_query_with_around helper writes the radius with an ostringstream,
  which gives 6 significant digits, so the radius of case 37 is passed as
  32826.9. The comment above the scenario says how each value is computed for
  size 40. Cases 26 and 27 use the fixed radius 200.1. Cases 41 and 43 compute
  theirs without the cosine, and case 44 uses the fixed radius 1. The helper has
  a second overload with a latitude and a longitude, which the cases 127 to 132
  call. It writes the radius in the same way, and the latitude and the longitude
  with the to_string of src/overpass_api/data/utils.h, which gives 14
  significant digits.

  The perform_query and perform_query_with_bbox helpers and the first overload
  of perform_query_with_around build the same set a second way into the named
  sets a, b, c and d, and compare the set _ with one of them in C++ code. If the
  sets differ, the program prints the second set after a line that says so, and
  the case fails. XML has no statement that compares two sets. The queries keep
  the second form exactly as the program builds it. After each comparison of the
  program they compute the symmetric difference of the set _ and the compared
  set with the sets x1, x2 and x, and print it with the same print as the
  program. If the sets are equal, nothing is printed and the result is that of
  the generator. If they differ, the elements that differ are printed and the
  scenario fails. A helper that compares more than once has one such block for
  each comparison, in the order of the program, and each reads the set _ as it
  is at that point. The program's own print of the set _ is the first print of
  each query.

  The program passes the key and the value to the has-kv statement, also when
  the value is empty, and the XML does the same. The perform_query_with_around
  helper leaves the value out when it is empty, and so does
  the perform_multi_query_with_bbox helper for its first has-kv. Its second
  has-kv always has a value, also an empty one.

  The perform_query_with_id_query helper of the cases 91 to 105 puts an id-query
  with a range of IDs into the query, then the has-kv if the key is not empty,
  then the bbox-query if the south and the north are not above 90, and then a
  second id-query with the range 9 to 12 if the call asks for it. The second
  id-query makes the query an intersection. The cases that want no bounding box
  pass 100 for the south and the north. It does not compare sets. For nodes the
  range is 1 to 10 plus the node offset, for ways and relations it is 1 to 10.
  The helper writes the numbers with the to_string of
  src/overpass_api/data/utils.h, which gives 14 significant digits, so 7.0 +
  5.0/pattern_size is written as 7.125.

  The perform_multi_query_with_bbox helper of the cases 118 to 126 and 145 to
  150 builds a query with a first has-kv, a second has-kv if the second key is
  not empty, a third has-kv if the third key is not empty, and a bbox-query. The
  cases 118 to 126 pass no third key. The cases 148 and 150 pass one. The flag
  regex says which keys and values are regular expressions: the bits 0x10, 0x20
  and 0x40 make the first, second and third key a regular expression, which the
  helper gives as regk instead of k. The bits 0x1, 0x2 and 0x4 do the same for
  the first, second and third value, as regv instead of v. The flag straight2
  gives the modv of the second and of the third has-kv, which is empty or not.
  The helper gives the attributes of the bbox-query in the order n, s, e, w. It
  does not compare sets. The cases 145 to 150 pass the bounding box 51, 51.5, 7
  and 8 as south, north, west and east, which the helper writes as s = 51, n =
  51.5, w = 7 and e = 8. They all pass straight2 = true.

  The perform_key_regex_query helper of the cases 139 to 144 builds a query with
  a has-kv for the key and the value if the key is not empty, a has-kv with
  regk, regv and modv for the second key, and a second has-kv of this form if
  the third key is not empty. All calls pass true for both flags, so modv is
  empty. The first has-kv gets its value also when the value is empty, as in the
  cases 143 and 144. The helper does not compare sets.

  The perform_filter_with_bbox, perform_filter_with_key and
  perform_filter_from_previous_element helpers build a filter statement with an
  eval-equal. The first child of the eval-equal, in the order of the
  add_statement calls, is an eval-fixed with the value for the first two
  helpers. For the third helper it is an eval-union with an eval-value with an
  eval-fixed for the second key. The second child is an eval-value with an
  eval-fixed for the first key. The perform_filter_with_bbox helper of the cases
  151 to 153 and 170 puts a bbox-query before the filter and passes the bounding
  box as the texts that the call gives, in the order n, s, e, w. The case 170
  also passes a time limit of 900 and a space limit of 33554432, which the
  helper gives to the resource manager with set_limits before it runs the query.
  The XML gives them as the attributes timeout and element-limit of osm-script,
  which call set_limits with the same values. This makes the limits of the
  resource manager the same. osm3s_query also sets process limits from these
  values (dispatcher_stub.cc, line 143), and it uses the limits 180 and
  536870912 when osm-script has no attributes, while the program sets no limits
  at all. The perform_filter_with_key helper of the cases 154 to 156 puts a
  has-kv with only the key before the filter. The
  perform_filter_from_previous_element helper of the cases 157 to 159 runs an
  id-query, then a query with a has-kv with only the key and the filter, and
  prints the set _. It then builds the same again with the id-query writing into
  the set foo, the query writing into the set b, and the eval-union reading from
  foo. It compares the sets _ and b in C++ code and prints the set b if they
  differ. The XML computes the symmetric difference as described above, with the
  same set names, and prints it.

  Deviation from the old cases 171 to 174: the inner id-query has no attribute
  type. The perform_query_with_two_ids_query helper passes the type of the
  query, nwr, nw, wr or nr, also to the id-query inside it. The id-query allows
  only node, way, relation and area. For any other value the statement records
  the static error "the only allowed values are node, way, relation, or area"
  and gets the type 0, as without the attribute (id_query.cc, lines 261 to 281).
  The program never checks static errors, so it runs the query anyway.
  osm3s_query does check, and it rejects the query with that error. Without the
  attribute, the statement is the same and has no error. The QL parser builds it
  the same way: for a query of type nwr, nw, wr or nr it leaves the type out of
  the id-query (id_query.cc, lines 59 to 60). The comment above each of these
  scenarios says so too.

  Several cases have the same expected result, so the result cannot tell the
  members of a group apart. The cases 5, 9, 16, 24 and 27 write no element. The
  cases 1, 8, 32 and 33 write the same node. The other groups are 7 and 11, 17
  and 36, 18 and 19, 25, 34 and 35, 30 and 40, 45 and 48, 46 and 49, and 47 and
  50. The cases from 91 to 132 join some of these groups. The case 128 writes no
  element, and so do the cases 108, 112 and 115 of the other feature file. The
  case 127 writes the same elements as the case 26, the case 132 as the cases 30
  and 40, the case 129 as the case 37, the case 130 as the case 38, and the case
  131 as the case 39. The cases 118, 120 and 121, 119 and 124, 122 and 123, and
  125 and 126 write the same elements. The case 104 writes the same elements as
  the cases 82, 84, 87, 88 and 89 of the other feature file, and the case 105
  the same as the cases 86 and 90. The cases from 133 to 170 join more groups.
  The case 157 writes the same node as the cases 1, 8, 32 and 33. The case 158
  writes the same element as the case 12, the case 152 the same as the case 28,
  and the case 170 the same as the case 4. The case 153 writes the same elements
  as the cases 30, 40 and 132. The case 159 writes the same elements as the case
  20 and as the case 136 of the other feature file.

  # query.test.cc, line 1211, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0212 @old:statements-query_1
  Scenario: Select nodes by a key and a value that appear only locally
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_11" v="node_value_2"/>
      </query>
      <print order="id" from="_"/>
      <query type="node" into="a">
        <has-kv k="node_key_11" v="node_value_2"/>
      </query>
      <query type="node" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_1 10000000000"

  # query.test.cc, line 1214, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0213 @old:statements-query_2
  Scenario: Select nodes by a key and a value that appear almost everywhere
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_5" v="node_value_5"/>
      </query>
      <print order="id" from="_"/>
      <query type="node" into="a">
        <has-kv k="node_key_5" v="node_value_5"/>
      </query>
      <query type="node" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_2 10000000000"

  # query.test.cc, line 1217, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0214 @old:statements-query_3
  Scenario: Select nodes by a key with multiple values
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_11" v=""/>
      </query>
      <print order="id" from="_"/>
      <query type="node" into="a">
        <has-kv k="node_key_11" v=""/>
      </query>
      <query type="node" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_3 10000000000"

  # query.test.cc, line 1220, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0215 @old:statements-query_4
  Scenario: Select nodes by a key with one value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_15" v=""/>
      </query>
      <print order="id" from="_"/>
      <query type="node" into="a">
        <has-kv k="node_key_15" v=""/>
      </query>
      <query type="node" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_4 10000000000"

  # query.test.cc, line 1223, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0216 @old:statements-query_5
  Scenario: Select nodes by a key that does not appear
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="nowhere" v=""/>
      </query>
      <print order="id" from="_"/>
      <query type="node" into="a">
        <has-kv k="nowhere" v=""/>
      </query>
      <query type="node" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_5 10000000000"

  # query.test.cc, line 1226, and the perform_query helper with two keys and
  # values, lines 127 to 209.
  @id:Q0217 @old:statements-query_6
  Scenario: Select nodes by a key intersected with a local key and value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_7" v=""/>
        <has-kv k="node_key_11" v="node_value_8"/>
      </query>
      <print order="id" from="_"/>
      <query type="node" into="a">
        <has-kv k="node_key_7" v=""/>
      </query>
      <query type="node" into="b">
        <item set="a"/>
        <has-kv k="node_key_11" v="node_value_8"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      <query type="node" into="c">
        <has-kv k="node_key_11" v="node_value_8"/>
      </query>
      <query type="node" into="d">
        <item set="a"/>
        <item set="c"/>
      </query>
      <difference into="x1"><item set="_"/><item set="d"/></difference>
      <difference into="x2"><item set="d"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_6 10000000000"

  # query.test.cc, line 1229, and the perform_query helper with two keys and
  # values, lines 127 to 209.
  @id:Q0218 @old:statements-query_7
  Scenario: Select nodes by a key intersected with a frequent key and value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_7" v=""/>
        <has-kv k="node_key_15" v="node_value_15"/>
      </query>
      <print order="id" from="_"/>
      <query type="node" into="a">
        <has-kv k="node_key_7" v=""/>
      </query>
      <query type="node" into="b">
        <item set="a"/>
        <has-kv k="node_key_15" v="node_value_15"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      <query type="node" into="c">
        <has-kv k="node_key_15" v="node_value_15"/>
      </query>
      <query type="node" into="d">
        <item set="a"/>
        <item set="c"/>
      </query>
      <difference into="x1"><item set="_"/><item set="d"/></difference>
      <difference into="x2"><item set="d"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_7 10000000000"

  # query.test.cc, lines 1232 to 1233, and the perform_query_with_bbox helper,
  # lines 589 to 643.
  @id:Q0219 @old:statements-query_8
  Scenario: Select nodes by a local key and value in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_11" v="node_value_2"/>
        <bbox-query n="51.2" s="51.0" e="8.0" w="7.0"/>
      </query>
      <print order="id" from="_"/>
      <query type="node" into="a">
        <has-kv k="node_key_11" v="node_value_2"/>
      </query>
      <query type="node" into="b">
        <item set="a"/>
        <bbox-query n="51.2" s="51.0" e="8.0" w="7.0"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_8 10000000000"

  # query.test.cc, lines 1236 to 1237, and the perform_query_with_bbox helper,
  # lines 589 to 643.
  @id:Q0220 @old:statements-query_9
  Scenario: Select nodes by a global key and value in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_5" v="node_value_5"/>
        <bbox-query n="-1.0" s="-10.0" e="-3.0" w="-15.0"/>
      </query>
      <print order="id" from="_"/>
      <query type="node" into="a">
        <has-kv k="node_key_5" v="node_value_5"/>
      </query>
      <query type="node" into="b">
        <item set="a"/>
        <bbox-query n="-1.0" s="-10.0" e="-3.0" w="-15.0"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_9 10000000000"

  # query.test.cc, lines 1240 to 1241, and the perform_query_with_bbox helper,
  # lines 589 to 643.
  @id:Q0221 @old:statements-query_10
  Scenario: Select nodes by a key without value in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_7" v=""/>
        <bbox-query n="-1.0" s="-10.0" e="-3.0" w="-15.0"/>
      </query>
      <print order="id" from="_"/>
      <query type="node" into="a">
        <has-kv k="node_key_7" v=""/>
      </query>
      <query type="node" into="b">
        <item set="a"/>
        <bbox-query n="-1.0" s="-10.0" e="-3.0" w="-15.0"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_10 10000000000"

  # query.test.cc, lines 1244 to 1245, and the perform_query helper with three
  # keys and values, lines 211 to 276.
  @id:Q0222 @old:statements-query_11
  Scenario: Select nodes by three keys and values intersected
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_5" v="node_value_5"/>
        <has-kv k="node_key_7" v="node_value_0"/>
        <has-kv k="node_key_15" v="node_value_15"/>
      </query>
      <print order="id" from="_"/>
      <query type="node" into="a">
        <has-kv k="node_key_5" v="node_value_5"/>
      </query>
      <query type="node" into="b">
        <has-kv k="node_key_7" v="node_value_0"/>
      </query>
      <query type="node" into="c">
        <item set="a"/>
        <item set="b"/>
        <has-kv k="node_key_15" v="node_value_15"/>
      </query>
      <difference into="x1"><item set="_"/><item set="c"/></difference>
      <difference into="x2"><item set="c"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_11 10000000000"

  # query.test.cc, line 1250, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0223 @old:statements-query_12
  Scenario: Select ways by a key and a value that appear only locally
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_11" v="way_value_2"/>
      </query>
      <print order="id" from="_"/>
      <query type="way" into="a">
        <has-kv k="way_key_11" v="way_value_2"/>
      </query>
      <query type="way" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_12 10000000000"

  # query.test.cc, line 1253, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0224 @old:statements-query_13
  Scenario: Select ways by a key and a value that appear almost everywhere
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_5" v="way_value_5"/>
      </query>
      <print order="id" from="_"/>
      <query type="way" into="a">
        <has-kv k="way_key_5" v="way_value_5"/>
      </query>
      <query type="way" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_13 10000000000"

  # query.test.cc, line 1256, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0225 @old:statements-query_14
  Scenario: Select ways by a key with multiple values
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_11" v=""/>
      </query>
      <print order="id" from="_"/>
      <query type="way" into="a">
        <has-kv k="way_key_11" v=""/>
      </query>
      <query type="way" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_14 10000000000"

  # query.test.cc, line 1259, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0226 @old:statements-query_15
  Scenario: Select ways by a key with one value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_15" v=""/>
      </query>
      <print order="id" from="_"/>
      <query type="way" into="a">
        <has-kv k="way_key_15" v=""/>
      </query>
      <query type="way" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_15 10000000000"

  # query.test.cc, line 1262, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0227 @old:statements-query_16
  Scenario: Select ways by a key that does not appear
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="nowhere" v=""/>
      </query>
      <print order="id" from="_"/>
      <query type="way" into="a">
        <has-kv k="nowhere" v=""/>
      </query>
      <query type="way" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_16 10000000000"

  # query.test.cc, line 1265, and the perform_query helper with two keys and
  # values, lines 127 to 209.
  @id:Q0228 @old:statements-query_17
  Scenario: Select ways by a key intersected with a local key and value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_7" v=""/>
        <has-kv k="way_key_11" v="way_value_8"/>
      </query>
      <print order="id" from="_"/>
      <query type="way" into="a">
        <has-kv k="way_key_7" v=""/>
      </query>
      <query type="way" into="b">
        <item set="a"/>
        <has-kv k="way_key_11" v="way_value_8"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      <query type="way" into="c">
        <has-kv k="way_key_11" v="way_value_8"/>
      </query>
      <query type="way" into="d">
        <item set="a"/>
        <item set="c"/>
      </query>
      <difference into="x1"><item set="_"/><item set="d"/></difference>
      <difference into="x2"><item set="d"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_17 10000000000"

  # query.test.cc, line 1268, and the perform_query helper with two keys and
  # values, lines 127 to 209.
  @id:Q0229 @old:statements-query_18
  Scenario: Select ways by a key intersected with a frequent key and value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_7" v=""/>
        <has-kv k="way_key_15" v="way_value_15"/>
      </query>
      <print order="id" from="_"/>
      <query type="way" into="a">
        <has-kv k="way_key_7" v=""/>
      </query>
      <query type="way" into="b">
        <item set="a"/>
        <has-kv k="way_key_15" v="way_value_15"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      <query type="way" into="c">
        <has-kv k="way_key_15" v="way_value_15"/>
      </query>
      <query type="way" into="d">
        <item set="a"/>
        <item set="c"/>
      </query>
      <difference into="x1"><item set="_"/><item set="d"/></difference>
      <difference into="x2"><item set="d"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_18 10000000000"

  # query.test.cc, lines 1271 to 1272, and the perform_query helper with three
  # keys and values, lines 211 to 276.
  @id:Q0230 @old:statements-query_19
  Scenario: Select ways by three keys and values intersected
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_5" v="way_value_5"/>
        <has-kv k="way_key_7" v="way_value_0"/>
        <has-kv k="way_key_15" v="way_value_15"/>
      </query>
      <print order="id" from="_"/>
      <query type="way" into="a">
        <has-kv k="way_key_5" v="way_value_5"/>
      </query>
      <query type="way" into="b">
        <has-kv k="way_key_7" v="way_value_0"/>
      </query>
      <query type="way" into="c">
        <item set="a"/>
        <item set="b"/>
        <has-kv k="way_key_15" v="way_value_15"/>
      </query>
      <difference into="x1"><item set="_"/><item set="c"/></difference>
      <difference into="x2"><item set="c"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_19 10000000000"

  # query.test.cc, line 1277, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0231 @old:statements-query_20
  Scenario: Select relations by a key and a value that appear only locally
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_11" v="relation_value_2"/>
      </query>
      <print order="id" from="_"/>
      <query type="relation" into="a">
        <has-kv k="relation_key_11" v="relation_value_2"/>
      </query>
      <query type="relation" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_20 10000000000"

  # query.test.cc, line 1280, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0232 @old:statements-query_21
  Scenario: Select relations by a key and a value that appear almost everywhere
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_2/4" v="relation_value_1"/>
      </query>
      <print order="id" from="_"/>
      <query type="relation" into="a">
        <has-kv k="relation_key_2/4" v="relation_value_1"/>
      </query>
      <query type="relation" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_21 10000000000"

  # query.test.cc, line 1283, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0233 @old:statements-query_22
  Scenario: Select relations by a key with multiple values
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_2/4" v=""/>
      </query>
      <print order="id" from="_"/>
      <query type="relation" into="a">
        <has-kv k="relation_key_2/4" v=""/>
      </query>
      <query type="relation" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_22 10000000000"

  # query.test.cc, line 1286, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0234 @old:statements-query_23
  Scenario: Select relations by a key with one value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_5" v=""/>
      </query>
      <print order="id" from="_"/>
      <query type="relation" into="a">
        <has-kv k="relation_key_5" v=""/>
      </query>
      <query type="relation" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_23 10000000000"

  # query.test.cc, line 1289, and the perform_query helper with one key and value,
  # lines 77 to 125.
  @id:Q0235 @old:statements-query_24
  Scenario: Select relations by a key that does not appear
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="nowhere" v=""/>
      </query>
      <print order="id" from="_"/>
      <query type="relation" into="a">
        <has-kv k="nowhere" v=""/>
      </query>
      <query type="relation" into="b">
        <item set="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_24 10000000000"

  # query.test.cc, lines 1293 to 1294, and the perform_query helper with two keys
  # and values, lines 127 to 209.
  @id:Q0236 @old:statements-query_25
  Scenario: Select relations by two keys and values intersected, including index zero
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_2/4" v="relation_value_0"/>
        <has-kv k="relation_key_5" v="relation_value_5"/>
      </query>
      <print order="id" from="_"/>
      <query type="relation" into="a">
        <has-kv k="relation_key_2/4" v="relation_value_0"/>
      </query>
      <query type="relation" into="b">
        <item set="a"/>
        <has-kv k="relation_key_5" v="relation_value_5"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      <query type="relation" into="c">
        <has-kv k="relation_key_5" v="relation_value_5"/>
      </query>
      <query type="relation" into="d">
        <item set="a"/>
        <item set="c"/>
      </query>
      <difference into="x1"><item set="_"/><item set="d"/></difference>
      <difference into="x2"><item set="d"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_25 10000000000"

  # query.test.cc, line 1298, and the perform_query_with_around helper, lines 361
  # to 505.
  # The program computes the node ID 2*size*size + 1 + node offset = 10000003201
  # for both id-queries.
  @id:Q0237 @old:statements-query_26
  Scenario: Select nodes by a local key within 200.1 m of a node
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" ref="10000003201"/>
      <query type="node">
        <has-kv k="node_key_11"/>
        <around radius="200.1"/>
      </query>
      <print order="id" from="_"/>
      <id-query type="node" ref="10000003201" into="a"/>
      <query type="node" into="b">
        <has-kv k="node_key_11"/>
      </query>
      <query type="node" into="c">
        <item set="b"/>
        <around radius="200.1" from="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="c"/></difference>
      <difference into="x2"><item set="c"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_26 10000000000"

  # query.test.cc, lines 1301 to 1302, and the perform_query_with_around helper,
  # lines 361 to 505.
  # The program computes the node ID 2*size*size + 1 + node offset = 10000003201
  # for both id-queries.
  @id:Q0238 @old:statements-query_27
  Scenario: Select nodes by a global key and value within 200.1 m of a node
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" ref="10000003201"/>
      <query type="node">
        <has-kv k="node_key_7" v="node_value_1"/>
        <around radius="200.1"/>
      </query>
      <print order="id" from="_"/>
      <id-query type="node" ref="10000003201" into="a"/>
      <query type="node" into="b">
        <has-kv k="node_key_7" v="node_value_1"/>
      </query>
      <query type="node" into="c">
        <item set="b"/>
        <around radius="200.1" from="a"/>
      </query>
      <difference into="x1"><item set="_"/><item set="c"/></difference>
      <difference into="x2"><item set="c"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_27 10000000000"

  # query.test.cc, lines 1306 to 1307, and the perform_query_with_bbox helper,
  # lines 589 to 643.
  @id:Q0239 @old:statements-query_28
  Scenario: Select ways by a global key and value in a bounding box with diagonal ways
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_5" v="way_value_5"/>
        <bbox-query n="35.0" s="12.5" e="45.0" w="-15.0"/>
      </query>
      <print order="id" from="_"/>
      <query type="way" into="a">
        <has-kv k="way_key_5" v="way_value_5"/>
      </query>
      <query type="way" into="b">
        <item set="a"/>
        <bbox-query n="35.0" s="12.5" e="45.0" w="-15.0"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_28 10000000000"

  # query.test.cc, lines 1310 to 1311, and the perform_query_with_bbox helper,
  # lines 589 to 643.
  @id:Q0240 @old:statements-query_29
  Scenario: Select ways by a global key and value in a bounding box with horizontal and vertical ways
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_5" v="way_value_5"/>
        <bbox-query n="80.0" s="57.5" e="105.0" w="75.0"/>
      </query>
      <print order="id" from="_"/>
      <query type="way" into="a">
        <has-kv k="way_key_5" v="way_value_5"/>
      </query>
      <query type="way" into="b">
        <item set="a"/>
        <bbox-query n="80.0" s="57.5" e="105.0" w="75.0"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_29 10000000000"

  # query.test.cc, lines 1315 to 1316, and the perform_query_with_bbox helper,
  # lines 589 to 643.
  @id:Q0241 @old:statements-query_30
  Scenario: Select relations by a key in a bounding box with diagonal ways
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_2/4" v=""/>
        <bbox-query n="35.0" s="12.5" e="45.0" w="-15.0"/>
      </query>
      <print order="id" from="_"/>
      <query type="relation" into="a">
        <has-kv k="relation_key_2/4" v=""/>
      </query>
      <query type="relation" into="b">
        <item set="a"/>
        <bbox-query n="35.0" s="12.5" e="45.0" w="-15.0"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_30 10000000000"

  # query.test.cc, lines 1319 to 1320, and the perform_query_with_bbox helper,
  # lines 589 to 643.
  @id:Q0242 @old:statements-query_31
  Scenario: Select relations by a key in a bounding box with horizontal and vertical ways
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_2/4" v=""/>
        <bbox-query n="80.0" s="57.5" e="105.0" w="75.0"/>
      </query>
      <print order="id" from="_"/>
      <query type="relation" into="a">
        <has-kv k="relation_key_2/4" v=""/>
      </query>
      <query type="relation" into="b">
        <item set="a"/>
        <bbox-query n="80.0" s="57.5" e="105.0" w="75.0"/>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_31 10000000000"

  # query.test.cc, lines 1324 to 1326, and the perform_regex_query helper, lines
  # 278 to 321.
  @id:Q0243 @old:statements-query_32
  Scenario: Select nodes by a regular expression that is a plain string
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_11" regv="^node_value_2$" modv=""/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_32 10000000000"

  # query.test.cc, lines 1329 to 1331, and the perform_regex_query helper, lines
  # 278 to 321.
  @id:Q0244 @old:statements-query_33
  Scenario: Select nodes by a regular expression with a wildcard
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_11" regv="^node_.?alue_2$" modv=""/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_33 10000000000"

  # query.test.cc, lines 1334 to 1337, and the perform_regex_query helper, lines
  # 278 to 321.
  @id:Q0245 @old:statements-query_34
  Scenario: Select relations by two regular expressions
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_2/4" regv="^relation_.*_0$" modv=""/>
        <has-kv k="relation_key_5" regv="^relation_.*_5$" modv=""/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_34 10000000000"

  # query.test.cc, lines 1340 to 1343, and the perform_regex_query helper, lines
  # 278 to 321.
  @id:Q0246 @old:statements-query_35
  Scenario: Select relations by a key and value and a regular expression
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_2/4" v="relation_value_0"/>
        <has-kv k="relation_key_5" regv="^relation_.*_5$" modv=""/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_35 10000000000"

  # query.test.cc, lines 1346 to 1347, and the perform_regex_query helper, lines
  # 278 to 321.
  @id:Q0247 @old:statements-query_36
  Scenario: Select ways by a key and a regular expression
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_7" v=""/>
        <has-kv k="way_key_11" regv="^way_.*_8$" modv=""/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_36 10000000000"

  # query.test.cc, line 1351, and the perform_query_with_around helper, lines 361
  # to 505.
  # The program computes the node ID size*size + size - 1 + node offset =
  # 10000001639 and the radius (120/size)/360*40*1000*1000*cos(-10/90*pi/2)*0.1,
  # written with 6 significant digits, as 32826.9.
  @id:Q0248 @old:statements-query_37
  Scenario: Select ways within 32826.9 m of a node
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" ref="10000001639"/>
      <query type="way">
        <around radius="32826.9"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_37 10000000000"

  # query.test.cc, line 1354, and the perform_query_with_around helper, lines 361
  # to 505.
  # The program computes the node ID size*size + 2*size + node offset =
  # 10000001680 and the radius (120/size)/360*40*1000*1000*cos(-10/90*pi/2)*0.5,
  # written with 6 significant digits, as 164135.
  @id:Q0249 @old:statements-query_38
  Scenario: Select ways within 164135 m of a node
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" ref="10000001680"/>
      <query type="way">
        <around radius="164135"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_38 10000000000"

  # query.test.cc, line 1358, and the perform_query_with_around helper, lines 361
  # to 505.
  # The program computes the node ID size*size + 2 + node offset = 10000001602 and
  # the radius (120/size)/360*40*1000*1000*cos(-10/90*pi/2)*1.2, written with 6
  # significant digits, as 393923.
  @id:Q0250 @old:statements-query_39
  Scenario: Select relations within 393923 m of a node that is a member
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" ref="10000001602"/>
      <query type="relation">
        <around radius="393923"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_39 10000000000"

  # query.test.cc, line 1361, and the perform_query_with_around helper, lines 361
  # to 505.
  # The program computes the node ID size*size + size*3/2 + 1 + node offset =
  # 10000001661 and the radius (120/size)/360*40*1000*1000*cos(-10/90*pi/2)*0.9,
  # written with 6 significant digits, as 295442.
  @id:Q0251 @old:statements-query_40
  Scenario: Select relations within 295442 m of a node that is a way member
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" ref="10000001661"/>
      <query type="relation">
        <around radius="295442"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_40 10000000000"

  # query.test.cc, line 1365, and the perform_query_with_around helper, lines 361
  # to 505.
  # The program computes the way ID size*size/2 + size/2 - 2 + 1 = 819 and the
  # radius (120/size)/360*40*1000*1000*1.1, written with 6 significant digits, as
  # 366667.
  @id:Q0252 @old:statements-query_41
  Scenario: Select nodes within 366667 m of a way
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="819"/>
      <query type="node">
        <around radius="366667"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_41 10000000000"

  # query.test.cc, line 1372, and the perform_query_with_around helper, lines 361
  # to 505.
  # The program takes the relation ID 16 and the radius
  # (120/size)/360*40*1000*1000*1.1, written with 6 significant digits, as 366667.
  @id:Q0253 @old:statements-query_43
  Scenario: Select nodes within 366667 m of a relation
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="16"/>
      <query type="node">
        <around radius="366667"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_43 10000000000"

  # query.test.cc, line 1375, and the perform_query_with_around helper, lines 361
  # to 505.
  # The program takes the relation ID 17 and the radius 1.
  @id:Q0254 @old:statements-query_44
  Scenario: Select ways within 1 m of a relation
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="17"/>
      <query type="way">
        <around radius="1"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_44 10000000000"

  # query.test.cc, lines 1379 to 1381, and the perform_regex_query helper, lines
  # 278 to 321.
  @id:Q0255 @old:statements-query_45
  Scenario: Select relations that lack a key with a given value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_7" v="relation_value_2" modv="not"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_45 10000000000"

  # query.test.cc, lines 1384 to 1387, and the perform_regex_query helper, lines
  # 278 to 321.
  @id:Q0256 @old:statements-query_46
  Scenario: Select nodes with a key and without a key with a given value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key" v="node_few"/>
        <has-kv k="node_key_7" v="node_value_0" modv="not"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_46 10000000000"

  # query.test.cc, lines 1390 to 1392, and the perform_regex_query helper, lines
  # 278 to 321.
  @id:Q0257 @old:statements-query_47
  Scenario: Select relations that lack two keys with given values
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_7" v="relation_value_0" modv="not"/>
        <has-kv k="relation_key_7" v="relation_value_2" modv="not"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_47 10000000000"

  # query.test.cc, lines 1395 to 1397, and the perform_regex_query helper, lines
  # 278 to 321.
  @id:Q0258 @old:statements-query_48
  Scenario: Select relations whose key does not match a regular expression
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_7" regv="^relation_value_2$" modv="not"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_48 10000000000"

  # query.test.cc, lines 1400 to 1402, and the perform_regex_query helper, lines
  # 278 to 321.
  @id:Q0259 @old:statements-query_49
  Scenario: Select nodes with a key and a key that does not match a regular expression
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key" v="node_few"/>
        <has-kv k="node_key_7" regv="^node_value_0$" modv="not"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_49 10000000000"

  # query.test.cc, lines 1405 to 1408, and the perform_regex_query helper, lines
  # 278 to 321.
  @id:Q0260 @old:statements-query_50
  Scenario: Select relations whose key matches neither of two regular expressions
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_7" regv="^relation_value_0$" modv="not"/>
        <has-kv k="relation_key_7" regv="^relation_value_2$" modv="not"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_50 10000000000"

  # query.test.cc, lines 1584 to 1585, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 10000000001 to 10000000010 into
  # the query as its first statement. It runs lines 1121 to 1128 for the query
  # and the first id-query, and then lines 1149 to 1151 for the execution and
  # the print.
  # The IDs are 1 + node offset and 10 + node offset, written with to_string.
  @id:Q0301 @old:statements-query_91
  Scenario: Select nodes by an ID range
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <id-query type="node" lower="10000000001" upper="10000000010"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_91 10000000000"

  # query.test.cc, lines 1587 to 1589, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 10000000001 to 10000000010 into
  # the query as its first statement. It runs lines 1121 to 1128 for the query
  # and the first id-query, 1130 to 1132 for the key and the value, and then
  # lines 1149 to 1151 for the execution and the print.
  # The IDs are 1 + node offset and 10 + node offset, written with to_string.
  @id:Q0302 @old:statements-query_92
  Scenario: Select nodes by an ID range with a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <id-query type="node" lower="10000000001" upper="10000000010"/>
        <has-kv k="node_key_5" v="node_value_5"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_92 10000000000"

  # query.test.cc, lines 1591 to 1593, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 10000000001 to 10000000010 into
  # the query as its first statement. It runs lines 1121 to 1128 for the query
  # and the first id-query, 1134 to 1140 for the bounding box, and then lines
  # 1149 to 1151 for the execution and the print.
  # The IDs are 1 + node offset and 10 + node offset, written with to_string.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.5, w = 7, e = 7.0 + 5.0/pattern_size = 7.125.
  @id:Q0303 @old:statements-query_93
  Scenario: Select nodes by an ID range with a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <id-query type="node" lower="10000000001" upper="10000000010"/>
        <bbox-query n="51.5" s="51" w="7" e="7.125"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_93 10000000000"

  # query.test.cc, lines 1595 to 1597, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 10000000001 to 10000000010 into
  # the query as its first statement. It runs lines 1121 to 1128 for the query
  # and the first id-query, 1130 to 1132 for the key and the value, 1134 to 1140
  # for the bounding box, and then lines 1149 to 1151 for the execution and the
  # print.
  # The IDs are 1 + node offset and 10 + node offset, written with to_string.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.5, w = 7, e = 7.0 + 5.0/pattern_size = 7.125.
  @id:Q0304 @old:statements-query_94
  Scenario: Select nodes by an ID range with a key and a value and a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <id-query type="node" lower="10000000001" upper="10000000010"/>
        <has-kv k="node_key_5" v="node_value_5"/>
        <bbox-query n="51.5" s="51" w="7" e="7.125"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_94 10000000000"

  # query.test.cc, lines 1599 to 1600, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 10000000001 to 10000000010 into
  # the query as its first statement. It runs lines 1121 to 1128 for the query
  # and the first id-query, 1142 to 1147 for the second id-query, and then lines
  # 1149 to 1151 for the execution and the print.
  # The IDs are 1 + node offset and 10 + node offset, written with to_string.
  # The second id-query has the range 10000000009 to 10000000012. The two
  # id-queries make the query an intersection.
  @id:Q0305 @old:statements-query_95
  Scenario: Select nodes by two overlapping ID ranges
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <id-query type="node" lower="10000000001" upper="10000000010"/>
        <id-query type="node" lower="10000000009" upper="10000000012"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_95 10000000000"

  # query.test.cc, lines 1604 to 1605, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 1 to 10 into the query as its
  # first statement. It runs lines 1121 to 1128 for the query and the first
  # id-query, and then lines 1149 to 1151 for the execution and the print.
  # The IDs of ways have no offset.
  @id:Q0306 @old:statements-query_96
  Scenario: Select ways by an ID range
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <id-query type="way" lower="1" upper="10"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_96 10000000000"

  # query.test.cc, lines 1607 to 1609, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 1 to 10 into the query as its
  # first statement. It runs lines 1121 to 1128 for the query and the first
  # id-query, 1130 to 1132 for the key and the value, and then lines 1149 to
  # 1151 for the execution and the print.
  # The IDs of ways have no offset.
  @id:Q0307 @old:statements-query_97
  Scenario: Select ways by an ID range with a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <id-query type="way" lower="1" upper="10"/>
        <has-kv k="way_key_5" v="way_value_5"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_97 10000000000"

  # query.test.cc, lines 1611 to 1613, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 1 to 10 into the query as its
  # first statement. It runs lines 1121 to 1128 for the query and the first
  # id-query, 1134 to 1140 for the bounding box, and then lines 1149 to 1151 for
  # the execution and the print.
  # The IDs of ways have no offset.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.5, w = 7, e = 7.0 + 5.0/pattern_size = 7.125.
  @id:Q0308 @old:statements-query_98
  Scenario: Select ways by an ID range with a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <id-query type="way" lower="1" upper="10"/>
        <bbox-query n="51.5" s="51" w="7" e="7.125"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_98 10000000000"

  # query.test.cc, lines 1615 to 1617, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 1 to 10 into the query as its
  # first statement. It runs lines 1121 to 1128 for the query and the first
  # id-query, 1130 to 1132 for the key and the value, 1134 to 1140 for the
  # bounding box, and then lines 1149 to 1151 for the execution and the print.
  # The IDs of ways have no offset.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.5, w = 7, e = 7.0 + 5.0/pattern_size = 7.125.
  @id:Q0309 @old:statements-query_99
  Scenario: Select ways by an ID range with a key and a value and a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <id-query type="way" lower="1" upper="10"/>
        <has-kv k="way_key_5" v="way_value_5"/>
        <bbox-query n="51.5" s="51" w="7" e="7.125"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_99 10000000000"

  # query.test.cc, lines 1619 to 1620, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 1 to 10 into the query as its
  # first statement. It runs lines 1121 to 1128 for the query and the first
  # id-query, 1142 to 1147 for the second id-query, and then lines 1149 to 1151
  # for the execution and the print.
  # The IDs of ways have no offset.
  # The second id-query has the range 9 to 12. The two id-queries make the query
  # an intersection.
  @id:Q0310 @old:statements-query_100
  Scenario: Select ways by two overlapping ID ranges
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <id-query type="way" lower="1" upper="10"/>
        <id-query type="way" lower="9" upper="12"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_100 10000000000"

  # query.test.cc, lines 1624 to 1625, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 1 to 10 into the query as its
  # first statement. It runs lines 1121 to 1128 for the query and the first
  # id-query, and then lines 1149 to 1151 for the execution and the print.
  # The IDs of relations have no offset.
  @id:Q0311 @old:statements-query_101
  Scenario: Select relations by an ID range
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <id-query type="relation" lower="1" upper="10"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_101 10000000000"

  # query.test.cc, lines 1627 to 1629, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 1 to 10 into the query as its
  # first statement. It runs lines 1121 to 1128 for the query and the first
  # id-query, 1130 to 1132 for the key and the value, and then lines 1149 to
  # 1151 for the execution and the print.
  # The IDs of relations have no offset.
  @id:Q0312 @old:statements-query_102
  Scenario: Select relations by an ID range with a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <id-query type="relation" lower="1" upper="10"/>
        <has-kv k="relation_key_5" v="relation_value_5"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_102 10000000000"

  # query.test.cc, lines 1631 to 1633, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 1 to 10 into the query as its
  # first statement. It runs lines 1121 to 1128 for the query and the first
  # id-query, 1134 to 1140 for the bounding box, and then lines 1149 to 1151 for
  # the execution and the print.
  # The IDs of relations have no offset.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.5, w = 7, e = 7.0 + 6.0/pattern_size = 7.15.
  @id:Q0313 @old:statements-query_103
  Scenario: Select relations by an ID range with a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <id-query type="relation" lower="1" upper="10"/>
        <bbox-query n="51.5" s="51" w="7" e="7.15"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_103 10000000000"

  # query.test.cc, lines 1635 to 1637, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 1 to 10 into the query as its
  # first statement. It runs lines 1121 to 1128 for the query and the first
  # id-query, 1130 to 1132 for the key and the value, 1134 to 1140 for the
  # bounding box, and then lines 1149 to 1151 for the execution and the print.
  # The IDs of relations have no offset.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.5, w = 7, e = 7.0 + 6.0/pattern_size = 7.15.
  @id:Q0314 @old:statements-query_104
  Scenario: Select relations by an ID range with a key and a value and a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <id-query type="relation" lower="1" upper="10"/>
        <has-kv k="relation_key_5" v="relation_value_5"/>
        <bbox-query n="51.5" s="51" w="7" e="7.15"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_104 10000000000"

  # query.test.cc, lines 1639 to 1640, and the perform_query_with_id_query
  # helper, lines 1109 to 1158.
  # The helper puts an id-query for the range 1 to 10 into the query as its
  # first statement. It runs lines 1121 to 1128 for the query and the first
  # id-query, 1142 to 1147 for the second id-query, and then lines 1149 to 1151
  # for the execution and the print.
  # The IDs of relations have no offset.
  # The second id-query has the range 9 to 12. The two id-queries make the query
  # an intersection.
  @id:Q0315 @old:statements-query_105
  Scenario: Select relations by two overlapping ID ranges
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <id-query type="relation" lower="1" upper="10"/>
        <id-query type="relation" lower="9" upper="12"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_105 10000000000"

  # query.test.cc, lines 1688 to 1689, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, and lines 876 to 879 for the bounding box
  # and the execution, and line 881 for the print.
  # The call passes the flag regex = 0 and straight2 = true.
  # The first has-kv gets the key and, because the value is empty, no value. The
  # second has-kv gets the key, the value as v and modv="". The third key is
  # empty, so the helper adds no third has-kv.
  # The call passes the bounding box as south, north, west and east: 30.0 +
  # 9.9/pattern_size, 30.0 + 10.1/pattern_size, -120 and -60. The helper writes
  # each value with to_string, which gives 14 significant digits: s = 30.2475, n
  # = 30.2525, w = -120, e = -60. It gives the attributes in the order n, s, e,
  # w.
  @id:Q0328 @old:statements-query_118
  Scenario: Select nodes with two different keys in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_5"/>
        <has-kv k="node_key_7" v="" modv=""/>
        <bbox-query n="30.2525" s="30.2475" e="-60" w="-120"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_118 10000000000"

  # query.test.cc, lines 1691 to 1692, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, and lines 876 to 879 for the bounding box
  # and the execution, and line 881 for the print.
  # The call passes the flag regex = 0 and straight2 = true.
  # The first has-kv gets the key and, because the value is empty, no value. The
  # second has-kv gets the key, the value as v and modv="". The third key is
  # empty, so the helper adds no third has-kv.
  # The call passes the bounding box as south, north, west and east: 30.0 +
  # 9.9/pattern_size, 30.0 + 10.1/pattern_size, -120 and -60. The helper writes
  # each value with to_string, which gives 14 significant digits: s = 30.2475, n
  # = 30.2525, w = -120, e = -60. It gives the attributes in the order n, s, e,
  # w.
  @id:Q0329 @old:statements-query_119
  Scenario: Select nodes with the same key twice in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_7"/>
        <has-kv k="node_key_7" v="" modv=""/>
        <bbox-query n="30.2525" s="30.2475" e="-60" w="-120"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_119 10000000000"

  # query.test.cc, lines 1694 to 1695, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, and lines 876 to 879 for the bounding box
  # and the execution, and line 881 for the print.
  # The call passes the flag regex = 0 and straight2 = true.
  # The first has-kv gets the key and, because the value is empty, no value. The
  # second has-kv gets the key, the value as v and modv="". The third key is
  # empty, so the helper adds no third has-kv.
  # The call passes the bounding box as south, north, west and east: 30.0 +
  # 9.9/pattern_size, 30.0 + 10.1/pattern_size, -120 and -60. The helper writes
  # each value with to_string, which gives 14 significant digits: s = 30.2475, n
  # = 30.2525, w = -120, e = -60. It gives the attributes in the order n, s, e,
  # w.
  @id:Q0330 @old:statements-query_120
  Scenario: Select nodes with two different keys in the other order in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_7"/>
        <has-kv k="node_key_5" v="" modv=""/>
        <bbox-query n="30.2525" s="30.2475" e="-60" w="-120"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_120 10000000000"

  # query.test.cc, lines 1697 to 1698, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, and lines 876 to 879 for the bounding box
  # and the execution, and line 881 for the print.
  # The call passes the flag regex = 2 and straight2 = true.
  # The first has-kv gets the key and, because the value is empty, no value. The
  # second has-kv gets the key, the value as regv and modv="". The third key is
  # empty, so the helper adds no third has-kv.
  # The call passes the bounding box as south, north, west and east: 30.0 +
  # 9.9/pattern_size, 30.0 + 10.1/pattern_size, -120 and -60. The helper writes
  # each value with to_string, which gives 14 significant digits: s = 30.2475, n
  # = 30.2525, w = -120, e = -60. It gives the attributes in the order n, s, e,
  # w.
  @id:Q0331 @old:statements-query_121
  Scenario: Select nodes with a key and a second key with a value that matches any character in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_7"/>
        <has-kv k="node_key_5" regv="." modv=""/>
        <bbox-query n="30.2525" s="30.2475" e="-60" w="-120"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_121 10000000000"

  # query.test.cc, lines 1700 to 1701, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, and lines 876 to 879 for the bounding box
  # and the execution, and line 881 for the print.
  # The call passes the flag regex = 0 and straight2 = false.
  # The first has-kv gets the key and, because the value is empty, no value. The
  # second has-kv gets the key, the value as v and modv="not". The third key is
  # empty, so the helper adds no third has-kv.
  # The call passes the bounding box as south, north, west and east: 30.0 +
  # 9.9/pattern_size, 30.0 + 10.1/pattern_size, -120 and -60. The helper writes
  # each value with to_string, which gives 14 significant digits: s = 30.2475, n
  # = 30.2525, w = -120, e = -60. It gives the attributes in the order n, s, e,
  # w.
  @id:Q0332 @old:statements-query_122
  Scenario: Select nodes with a key and not a value of the same key in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_7"/>
        <has-kv k="node_key_7" v="node_value_0" modv="not"/>
        <bbox-query n="30.2525" s="30.2475" e="-60" w="-120"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_122 10000000000"

  # query.test.cc, lines 1703 to 1704, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, and lines 876 to 879 for the bounding box
  # and the execution, and line 881 for the print.
  # The call passes the flag regex = 2 and straight2 = false.
  # The first has-kv gets the key and, because the value is empty, no value. The
  # second has-kv gets the key, the value as regv and modv="not". The third key
  # is empty, so the helper adds no third has-kv.
  # The call passes the bounding box as south, north, west and east: 30.0 +
  # 9.9/pattern_size, 30.0 + 10.1/pattern_size, -120 and -60. The helper writes
  # each value with to_string, which gives 14 significant digits: s = 30.2475, n
  # = 30.2525, w = -120, e = -60. It gives the attributes in the order n, s, e,
  # w.
  @id:Q0333 @old:statements-query_123
  Scenario: Select nodes with a key and not a regular expression for the value of the same key in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_7"/>
        <has-kv k="node_key_7" regv="node_value_0" modv="not"/>
        <bbox-query n="30.2525" s="30.2475" e="-60" w="-120"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_123 10000000000"

  # query.test.cc, lines 1706 to 1707, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, and lines 876 to 879 for the bounding box
  # and the execution, and line 881 for the print.
  # The call passes the flag regex = 2 and straight2 = false.
  # The first has-kv gets the key and, because the value is empty, no value. The
  # second has-kv gets the key, the value as regv and modv="not". The third key
  # is empty, so the helper adds no third has-kv.
  # The call passes the bounding box as south, north, west and east: 30.0 +
  # 9.9/pattern_size, 30.0 + 10.1/pattern_size, -120 and -60. The helper writes
  # each value with to_string, which gives 14 significant digits: s = 30.2475, n
  # = 30.2525, w = -120, e = -60. It gives the attributes in the order n, s, e,
  # w.
  @id:Q0334 @old:statements-query_124
  Scenario: Select nodes with a key and without a value that matches a regular expression for another key in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_7"/>
        <has-kv k="node_key_11" regv="node_value" modv="not"/>
        <bbox-query n="30.2525" s="30.2475" e="-60" w="-120"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_124 10000000000"

  # query.test.cc, lines 1709 to 1710, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, and lines 876 to 879 for the bounding box
  # and the execution, and line 881 for the print.
  # The call passes the flag regex = 2 and straight2 = true.
  # The first has-kv gets the key and, because the value is empty, no value. The
  # second has-kv gets the key, the value as regv and modv="". The third key is
  # empty, so the helper adds no third has-kv.
  # The call passes the bounding box as south, north, west and east: 30.0 +
  # 9.9/pattern_size, 30.0 + 10.1/pattern_size, -120 and -60. The helper writes
  # each value with to_string, which gives 14 significant digits: s = 30.2475, n
  # = 30.2525, w = -120, e = -60. It gives the attributes in the order n, s, e,
  # w.
  @id:Q0335 @old:statements-query_125
  Scenario: Select nodes with a key and a value of the same key that matches an unanchored regular expression in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_7"/>
        <has-kv k="node_key_7" regv="value_0" modv=""/>
        <bbox-query n="30.2525" s="30.2475" e="-60" w="-120"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_125 10000000000"

  # query.test.cc, lines 1712 to 1713, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, and lines 876 to 879 for the bounding box
  # and the execution, and line 881 for the print.
  # The call passes the flag regex = 3 and straight2 = true.
  # The first has-kv gets the key and the value as regv. The second has-kv gets
  # the key, the value as regv and modv="". The third key is empty, so the
  # helper adds no third has-kv.
  # The call passes the bounding box as south, north, west and east: 30.0 +
  # 9.9/pattern_size, 30.0 + 10.1/pattern_size, -120 and -60. The helper writes
  # each value with to_string, which gives 14 significant digits: s = 30.2475, n
  # = 30.2525, w = -120, e = -60. It gives the attributes in the order n, s, e,
  # w.
  @id:Q0336 @old:statements-query_126
  Scenario: Select nodes with a key whose value matches two regular expressions in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_7" regv="node_....._0"/>
        <has-kv k="node_key_7" regv="value_" modv=""/>
        <bbox-query n="30.2525" s="30.2475" e="-60" w="-120"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_126 10000000000"

  # query.test.cc, line 1717, and the perform_query_with_around helper, second
  # overload, lines 508 to 586.
  # The radius is the fixed text 200.1. The program computes the latitude as
  # 47.9 + 0.1/pattern_size = 47.9025 and the longitude as -0.2 +
  # 0.2/pattern_size = -0.195, each written with to_string, which gives 14
  # significant digits.
  # The helper runs lines 511 to 529 for the radius, lines 538 to 566 for the
  # latitude and the longitude, lines 568 to 577 for the query and line 579 for
  # the print.
  # The helper adds a has-kv with the key only, because the value is empty.
  @id:Q0337 @old:statements-query_127
  Scenario: Select nodes with a local key within a radius of a point
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_11"/>
        <around radius="200.1" lat="47.9025" lon="-0.195"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_127 10000000000"

  # query.test.cc, lines 1720 to 1721, and the perform_query_with_around helper,
  # second overload, lines 508 to 586.
  # The radius is the fixed text 200.1. The program computes the latitude as
  # 47.9 + 0.1/pattern_size = 47.9025 and the longitude as -0.2 +
  # 0.2/pattern_size = -0.195, each written with to_string, which gives 14
  # significant digits.
  # The helper runs lines 511 to 529 for the radius, lines 538 to 566 for the
  # latitude and the longitude, lines 568 to 577 for the query and line 579 for
  # the print.
  # The helper adds a has-kv with the key and the value.
  @id:Q0338 @old:statements-query_128
  Scenario: Select nodes with a key and a value within a radius of a point
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key_7" v="node_value_1"/>
        <around radius="200.1" lat="47.9025" lon="-0.195"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_128 10000000000"

  # query.test.cc, line 1725, and the perform_query_with_around helper, second
  # overload, lines 508 to 586.
  # The program computes the radius as
  # (120.0/pattern_size)/360.0*40*1000*1000*cos(-10.0/90.0*acos(0))*0.1 and
  # writes it with an ostringstream, which gives 6 significant digits: 32826.9.
  # It computes the latitude as -10.0 + 45.0/pattern_size = -8.875 and the
  # longitude as 105.0 - 60.0/pattern_size*3 = 100.5, each written with
  # to_string, which gives 14 significant digits.
  # The helper runs lines 511 to 529 for the radius, lines 538 to 566 for the
  # latitude and the longitude, lines 568 to 577 for the query and line 579 for
  # the print.
  # The helper adds no has-kv, because the key is empty.
  @id:Q0339 @old:statements-query_129
  Scenario: Select ways within a small radius of a point
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <around radius="32826.9" lat="-8.875" lon="100.5"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_129 10000000000"

  # query.test.cc, line 1728, and the perform_query_with_around helper, second
  # overload, lines 508 to 586.
  # The program computes the radius as
  # (120.0/pattern_size)/360.0*40*1000*1000*cos(-10.0/90.0*acos(0))*0.5 and
  # writes it with an ostringstream, which gives 6 significant digits: 164135.
  # It computes the latitude as -10.0 + 45.0/pattern_size*3 = -6.625 and the
  # longitude as 105.0 - 60.0/pattern_size = 103.5, each written with to_string,
  # which gives 14 significant digits.
  # The helper runs lines 511 to 529 for the radius, lines 538 to 566 for the
  # latitude and the longitude, lines 568 to 577 for the query and line 579 for
  # the print.
  # The helper adds no has-kv, because the key is empty.
  @id:Q0340 @old:statements-query_130
  Scenario: Select ways within a big radius of a point
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <around radius="164135" lat="-6.625" lon="103.5"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_130 10000000000"

  # query.test.cc, line 1732, and the perform_query_with_around helper, second
  # overload, lines 508 to 586.
  # The program computes the radius as
  # (120.0/pattern_size)/360.0*40*1000*1000*cos(-10.0/90.0*acos(0))*1.2 and
  # writes it with an ostringstream, which gives 6 significant digits: 393923.
  # It computes the latitude as -10.0 + 45.0/pattern_size = -8.875 and the
  # longitude as -15.0 + 60.0/pattern_size*3 = -10.5, each written with
  # to_string, which gives 14 significant digits.
  # The helper runs lines 511 to 529 for the radius, lines 538 to 566 for the
  # latitude and the longitude, lines 568 to 577 for the query and line 579 for
  # the print.
  # The helper adds no has-kv, because the key is empty.
  @id:Q0341 @old:statements-query_131
  Scenario: Select relations within a radius of a point
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <around radius="393923" lat="-8.875" lon="-10.5"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_131 10000000000"

  # query.test.cc, line 1735, and the perform_query_with_around helper, second
  # overload, lines 508 to 586.
  # The program computes the radius as
  # (120.0/pattern_size)/360.0*40*1000*1000*cos(-10.0/90.0*acos(0))*0.9 and
  # writes it with an ostringstream, which gives 6 significant digits: 295442.
  # It computes the latitude as -10.0 + 45.0/pattern_size = -8.875 and the
  # longitude as 45.0 + 60.0/pattern_size = 46.5, each written with to_string,
  # which gives 14 significant digits.
  # The helper runs lines 511 to 529 for the radius, lines 538 to 566 for the
  # latitude and the longitude, lines 568 to 577 for the query and line 579 for
  # the print.
  # The helper adds no has-kv, because the key is empty.
  @id:Q0342 @old:statements-query_132
  Scenario: Select relations within a smaller radius of a point
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <around radius="295442" lat="-8.875" lon="46.5"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_132 10000000000"

  # query.test.cc, lines 1764 to 1766, and the perform_key_regex_query helper,
  # lines 324 to 358.
  # The helper builds the query in lines 336 to 337.
  # It adds a has-kv with regk, regv and modv in lines 341 to 344.
  # It executes the query in line 349 and prints in line 351.
  # The key is empty, so the helper adds no has-kv with k and v.
  # The third key is empty, so the helper adds no second has-kv with regk and
  # regv.
  # The calls pass straight = true for the regular expressions, so modv is
  # empty.
  @id:Q0349 @old:statements-query_139
  Scenario: Select nodes with a regular expression on the key and the value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv regk="^node_key_11$" regv="^node_value_..$" modv=""/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_139 10000000000"

  # query.test.cc, lines 1769 to 1771, and the perform_key_regex_query helper,
  # lines 324 to 358.
  # The helper builds the query in lines 336 to 337.
  # It adds a has-kv with regk, regv and modv in lines 341 to 344 and a second
  # one in lines 345 to 348.
  # It executes the query in line 349 and prints in line 351.
  # The key is empty, so the helper adds no has-kv with k and v.
  # The calls pass straight = true for the regular expressions, so modv is
  # empty.
  @id:Q0350 @old:statements-query_140
  Scenario: Select nodes with two regular expressions on keys and values
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv regk="^node_key_11$" regv="^node_value_..$" modv=""/>
        <has-kv regk="^node_key_5" regv="^node" modv=""/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_140 10000000000"

  # query.test.cc, lines 1774 to 1776, and the perform_key_regex_query helper,
  # lines 324 to 358.
  # The helper builds the query in lines 336 to 337.
  # It adds a has-kv with the key and the value in lines 338 to 340.
  # It adds a has-kv with regk, regv and modv in lines 341 to 344.
  # It executes the query in line 349 and prints in line 351.
  # The third key is empty, so the helper adds no second has-kv with regk and
  # regv.
  # The calls pass straight = true for the regular expressions, so modv is
  # empty.
  @id:Q0351 @old:statements-query_141
  Scenario: Select ways with a key and a value and a regular expression on the key and the value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_2/4" v="way_value_0"/>
        <has-kv regk="^way_key_11$" regv="^way_value_..$" modv=""/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_141 10000000000"

  # query.test.cc, lines 1779 to 1781, and the perform_key_regex_query helper,
  # lines 324 to 358.
  # The helper builds the query in lines 336 to 337.
  # It adds a has-kv with the key and the value in lines 338 to 340.
  # It adds a has-kv with regk, regv and modv in lines 341 to 344 and a second
  # one in lines 345 to 348.
  # It executes the query in line 349 and prints in line 351.
  # The calls pass straight = true for the regular expressions, so modv is
  # empty.
  @id:Q0352 @old:statements-query_142
  Scenario: Select ways with a key and a value and two regular expressions on keys and values
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_2/4" v="way_value_0"/>
        <has-kv regk="^way_key_11$" regv="^way_value_..$" modv=""/>
        <has-kv regk="^way_key_5" regv="^way" modv=""/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_142 10000000000"

  # query.test.cc, lines 1784 to 1786, and the perform_key_regex_query helper,
  # lines 324 to 358.
  # The helper builds the query in lines 336 to 337.
  # It adds a has-kv with the key and the value in lines 338 to 340, also when
  # the value is empty.
  # It adds a has-kv with regk, regv and modv in lines 341 to 344.
  # It executes the query in line 349 and prints in line 351.
  # The third key is empty, so the helper adds no second has-kv with regk and
  # regv.
  # The calls pass straight = true for the regular expressions, so modv is
  # empty.
  @id:Q0353 @old:statements-query_143
  Scenario: Select ways with a key and a regular expression on the key and the value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_2/4" v=""/>
        <has-kv regk="^way_key_11$" regv="^way_value_..$" modv=""/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_143 10000000000"

  # query.test.cc, lines 1789 to 1791, and the perform_key_regex_query helper,
  # lines 324 to 358.
  # The helper builds the query in lines 336 to 337.
  # It adds a has-kv with the key and the value in lines 338 to 340, also when
  # the value is empty.
  # It adds a has-kv with regk, regv and modv in lines 341 to 344 and a second
  # one in lines 345 to 348.
  # It executes the query in line 349 and prints in line 351.
  # The calls pass straight = true for the regular expressions, so modv is
  # empty.
  @id:Q0354 @old:statements-query_144
  Scenario: Select ways with a key and two regular expressions on keys and values
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_2/4" v=""/>
        <has-kv regk="^way_key_11$" regv="^way_value_..$" modv=""/>
        <has-kv regk="^way_key_5" regv="^way" modv=""/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_144 10000000000"

  # query.test.cc, lines 1795 to 1796, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, and
  # lines 876 to 879 for the bounding box and the execution, and line 881 for
  # the print.
  # The call passes the flag regex = 0x33 and straight2 = true. The flag makes
  # the first key, first value, second key and second value regular expressions:
  # regk or regv instead of k or v. Because straight2 is true, modv is empty.
  # The second key is empty, so the helper adds no second has-kv.
  # The third key is empty, so the helper adds no third has-kv.
  # The call passes the bounding box as south, north, west and east: 51, 51.5, 7
  # and 8. The helper writes each value with to_string, which gives 14
  # significant digits: s = 51, n = 51.5, w = 7, e = 8. It gives the attributes
  # in the order n, s, e, w.
  @id:Q0355 @old:statements-query_145
  Scenario: Select nodes with a regular expression on the key and the value in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv regk="^node_key_11$" regv="^node_value_..$"/>
        <bbox-query n="51.5" s="51" e="8" w="7"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_145 10000000000"

  # query.test.cc, lines 1799 to 1800, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, and lines 876 to 879 for the bounding box
  # and the execution, and line 881 for the print.
  # The call passes the flag regex = 0x33 and straight2 = true. The flag makes
  # the first key, first value, second key and second value regular expressions:
  # regk or regv instead of k or v. Because straight2 is true, modv is empty.
  # The third key is empty, so the helper adds no third has-kv.
  # The call passes the bounding box as south, north, west and east: 51, 51.5, 7
  # and 8. The helper writes each value with to_string, which gives 14
  # significant digits: s = 51, n = 51.5, w = 7, e = 8. It gives the attributes
  # in the order n, s, e, w.
  @id:Q0356 @old:statements-query_146
  Scenario: Select nodes with two regular expressions on keys and values in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv regk="^node_key_11$" regv="^node_value_..$"/>
        <has-kv regk="^node_key_5" regv="^node" modv=""/>
        <bbox-query n="51.5" s="51" e="8" w="7"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_146 10000000000"

  # query.test.cc, lines 1803 to 1804, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, and lines 876 to 879 for the bounding box
  # and the execution, and line 881 for the print.
  # The call passes the flag regex = 0x22 and straight2 = true. The flag makes
  # the second key and second value regular expressions: regk or regv instead of
  # k or v. Because straight2 is true, modv is empty.
  # The third key is empty, so the helper adds no third has-kv.
  # The call passes the bounding box as south, north, west and east: 51, 51.5, 7
  # and 8. The helper writes each value with to_string, which gives 14
  # significant digits: s = 51, n = 51.5, w = 7, e = 8. It gives the attributes
  # in the order n, s, e, w.
  @id:Q0357 @old:statements-query_147
  Scenario: Select ways with a key and a value and a regular expression on the key and the value in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_2/4" v="way_value_0"/>
        <has-kv regk="^way_key_11$" regv="^way_value_..$" modv=""/>
        <bbox-query n="51.5" s="51" e="8" w="7"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_147 10000000000"

  # query.test.cc, lines 1807 to 1808, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, lines 861 to 874 for the third has-kv, and
  # lines 876 to 879 for the bounding box and the execution, and line 881 for
  # the print.
  # The call passes the flag regex = 0x66 and straight2 = true. The flag makes
  # the second key, second value, third key and third value regular expressions:
  # regk or regv instead of k or v. Because straight2 is true, modv is empty.
  # The call passes the bounding box as south, north, west and east: 51, 51.5, 7
  # and 8. The helper writes each value with to_string, which gives 14
  # significant digits: s = 51, n = 51.5, w = 7, e = 8. It gives the attributes
  # in the order n, s, e, w.
  @id:Q0358 @old:statements-query_148
  Scenario: Select ways with a key and a value and two regular expressions on keys and values in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_2/4" v="way_value_0"/>
        <has-kv regk="^way_key_11$" regv="^way_value_..$" modv=""/>
        <has-kv regk="^way_key_5" regv="^way" modv=""/>
        <bbox-query n="51.5" s="51" e="8" w="7"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_148 10000000000"

  # query.test.cc, lines 1811 to 1812, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, and lines 876 to 879 for the bounding box
  # and the execution, and line 881 for the print.
  # The call passes the flag regex = 0x22 and straight2 = true. The flag makes
  # the second key and second value regular expressions: regk or regv instead of
  # k or v. Because straight2 is true, modv is empty.
  # The first value is empty, so the first has-kv has only the key.
  # The third key is empty, so the helper adds no third has-kv.
  # The call passes the bounding box as south, north, west and east: 51, 51.5, 7
  # and 8. The helper writes each value with to_string, which gives 14
  # significant digits: s = 51, n = 51.5, w = 7, e = 8. It gives the attributes
  # in the order n, s, e, w.
  @id:Q0359 @old:statements-query_149
  Scenario: Select ways with a key and a regular expression on the key and the value in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_2/4"/>
        <has-kv regk="^way_key_11$" regv="^way_value_..$" modv=""/>
        <bbox-query n="51.5" s="51" e="8" w="7"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_149 10000000000"

  # query.test.cc, lines 1815 to 1816, and the perform_multi_query_with_bbox
  # helper, lines 816 to 888.
  # The helper runs lines 828 to 844 for the query and the first has-kv, lines
  # 846 to 859 for the second has-kv, lines 861 to 874 for the third has-kv, and
  # lines 876 to 879 for the bounding box and the execution, and line 881 for
  # the print.
  # The call passes the flag regex = 0x66 and straight2 = true. The flag makes
  # the second key, second value, third key and third value regular expressions:
  # regk or regv instead of k or v. Because straight2 is true, modv is empty.
  # The first value is empty, so the first has-kv has only the key.
  # The call passes the bounding box as south, north, west and east: 51, 51.5, 7
  # and 8. The helper writes each value with to_string, which gives 14
  # significant digits: s = 51, n = 51.5, w = 7, e = 8. It gives the attributes
  # in the order n, s, e, w.
  @id:Q0360 @old:statements-query_150
  Scenario: Select ways with a key and two regular expressions on keys and values in a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key_2/4"/>
        <has-kv regk="^way_key_11$" regv="^way_value_..$" modv=""/>
        <has-kv regk="^way_key_5" regv="^way" modv=""/>
        <bbox-query n="51.5" s="51" e="8" w="7"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_150 10000000000"

  # query.test.cc, lines 1820 to 1821, and the perform_filter_with_bbox helper,
  # lines 646 to 686.
  # The helper builds the query with the bbox-query, lines 663 to 664, and a
  # filter, lines 667 to 676. The filter holds an eval-equal with an eval-fixed
  # for the value as its first child, and an eval-value with an eval-fixed for
  # the key as its second child, in the order of the add_statement calls. The
  # helper has a has-kv in a comment, lines 665 to 666, and does not run it. It
  # executes the query in line 677 and prints in line 679.
  # The call passes the bounding box as the texts south = 12.5, north = 35.0,
  # west = -15.0 and east = 45.0. The helper passes the texts as they are, in
  # the order n, s, e, w.
  @id:Q0361 @old:statements-query_151
  Scenario: Select nodes with a bounding box and a filter on a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <bbox-query n="35.0" s="12.5" e="45.0" w="-15.0"/>
        <filter>
          <eval-equal>
            <eval-fixed v="node_value_5"/>
            <eval-value>
              <eval-fixed v="node_key_5"/>
            </eval-value>
          </eval-equal>
        </filter>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_151 10000000000"

  # query.test.cc, lines 1824 to 1825, and the perform_filter_with_bbox helper,
  # lines 646 to 686.
  # The helper builds the query with the bbox-query, lines 663 to 664, and a
  # filter, lines 667 to 676. The filter holds an eval-equal with an eval-fixed
  # for the value as its first child, and an eval-value with an eval-fixed for
  # the key as its second child, in the order of the add_statement calls. The
  # helper has a has-kv in a comment, lines 665 to 666, and does not run it. It
  # executes the query in line 677 and prints in line 679.
  # The call passes the bounding box as the texts south = 12.5, north = 35.0,
  # west = -15.0 and east = 45.0. The helper passes the texts as they are, in
  # the order n, s, e, w.
  @id:Q0362 @old:statements-query_152
  Scenario: Select ways with a bounding box and a filter on a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <bbox-query n="35.0" s="12.5" e="45.0" w="-15.0"/>
        <filter>
          <eval-equal>
            <eval-fixed v="way_value_5"/>
            <eval-value>
              <eval-fixed v="way_key_5"/>
            </eval-value>
          </eval-equal>
        </filter>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_152 10000000000"

  # query.test.cc, lines 1828 to 1829, and the perform_filter_with_bbox helper,
  # lines 646 to 686.
  # The helper builds the query with the bbox-query, lines 663 to 664, and a
  # filter, lines 667 to 676. The filter holds an eval-equal with an eval-fixed
  # for the value as its first child, and an eval-value with an eval-fixed for
  # the key as its second child, in the order of the add_statement calls. The
  # helper has a has-kv in a comment, lines 665 to 666, and does not run it. It
  # executes the query in line 677 and prints in line 679.
  # The call passes the bounding box as the texts south = 12.5, north = 35.0,
  # west = -15.0 and east = 45.0. The helper passes the texts as they are, in
  # the order n, s, e, w.
  @id:Q0363 @old:statements-query_153
  Scenario: Select relations with a bounding box and a filter on a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <bbox-query n="35.0" s="12.5" e="45.0" w="-15.0"/>
        <filter>
          <eval-equal>
            <eval-fixed v="relation_value_0"/>
            <eval-value>
              <eval-fixed v="relation_key_2/4"/>
            </eval-value>
          </eval-equal>
        </filter>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_153 10000000000"

  # query.test.cc, line 1833, and the perform_filter_with_key helper, lines 689
  # to 722.
  # The helper builds the query with a has-kv that has only the key, lines 701
  # to 702, and a filter, lines 703 to 712. The filter holds an eval-equal with
  # an eval-fixed for the value as its first child, and an eval-value with an
  # eval-fixed for the key as its second child, in the order of the
  # add_statement calls. It executes the query in line 713 and prints in line
  # 715.
  @id:Q0364 @old:statements-query_154
  Scenario: Select nodes with a key and a filter on another key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="node">
        <has-kv k="node_key"/>
        <filter>
          <eval-equal>
            <eval-fixed v="node_value_5"/>
            <eval-value>
              <eval-fixed v="node_key_5"/>
            </eval-value>
          </eval-equal>
        </filter>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_154 10000000000"

  # query.test.cc, line 1836, and the perform_filter_with_key helper, lines 689
  # to 722.
  # The helper builds the query with a has-kv that has only the key, lines 701
  # to 702, and a filter, lines 703 to 712. The filter holds an eval-equal with
  # an eval-fixed for the value as its first child, and an eval-value with an
  # eval-fixed for the key as its second child, in the order of the
  # add_statement calls. It executes the query in line 713 and prints in line
  # 715.
  @id:Q0365 @old:statements-query_155
  Scenario: Select ways with a key and a filter on another key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="way">
        <has-kv k="way_key"/>
        <filter>
          <eval-equal>
            <eval-fixed v="way_value_5"/>
            <eval-value>
              <eval-fixed v="way_key_5"/>
            </eval-value>
          </eval-equal>
        </filter>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_155 10000000000"

  # query.test.cc, lines 1839 to 1840, and the perform_filter_with_key helper,
  # lines 689 to 722.
  # The helper builds the query with a has-kv that has only the key, lines 701
  # to 702, and a filter, lines 703 to 712. The filter holds an eval-equal with
  # an eval-fixed for the value as its first child, and an eval-value with an
  # eval-fixed for the key as its second child, in the order of the
  # add_statement calls. It executes the query in line 713 and prints in line
  # 715.
  @id:Q0366 @old:statements-query_156
  Scenario: Select relations with a key and a filter on another key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="relation">
        <has-kv k="relation_key_2/4"/>
        <filter>
          <eval-equal>
            <eval-fixed v="relation_value_5"/>
            <eval-value>
              <eval-fixed v="relation_key_5"/>
            </eval-value>
          </eval-equal>
        </filter>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_156 10000000000"

  # query.test.cc, line 1844, and the perform_filter_from_previous_element
  # helper, lines 725 to 813.
  # The helper first runs an id-query, lines 735 to 740, a query with a has-kv
  # with only the key and a filter, lines 741 to 761, and prints the set _ in
  # line 762. The filter holds an eval-equal with an eval-union that has an
  # eval-value with an eval-fixed for the second key as its first child, and an
  # eval-value with an eval-fixed for the first key as its second child. The
  # eval-union has no attribute from, so it reads the set _.
  # Then it builds the same again, lines 764 to 793: the id-query writes into
  # the set foo, the query writes into the set b, and the eval-union gets
  # from="foo". The from_set parameter of the helper, which the call passes as
  # _, is not used: line 764 declares a new variable of the same name with the
  # value foo.
  # The start ID is 14 + node offset = 10000000014. The helper writes it with
  # to_string.
  # The helper compares the sets _ and b in lines 795 to 806, and prints the set
  # b after a line that says so if they differ. The XML computes their symmetric
  # difference and prints it, as the description of the feature says.
  @id:Q0367 @old:statements-query_157
  Scenario: Select nodes whose value of a key equals the value of another key in the previous element
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" ref="10000000014"/>
      <query type="node">
        <has-kv k="node_key_11"/>
        <filter>
          <eval-equal>
            <eval-union>
              <eval-value>
                <eval-fixed v="node_key_7"/>
              </eval-value>
            </eval-union>
            <eval-value>
              <eval-fixed v="node_key_11"/>
            </eval-value>
          </eval-equal>
        </filter>
      </query>
      <print order="id" from="_"/>
      <id-query type="node" ref="10000000014" into="foo"/>
      <query type="node" into="b">
        <has-kv k="node_key_11"/>
        <filter>
          <eval-equal>
            <eval-union from="foo">
              <eval-value>
                <eval-fixed v="node_key_7"/>
              </eval-value>
            </eval-union>
            <eval-value>
              <eval-fixed v="node_key_11"/>
            </eval-value>
          </eval-equal>
        </filter>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_157 10000000000"

  # query.test.cc, line 1847, and the perform_filter_from_previous_element
  # helper, lines 725 to 813.
  # The helper first runs an id-query, lines 735 to 740, a query with a has-kv
  # with only the key and a filter, lines 741 to 761, and prints the set _ in
  # line 762. The filter holds an eval-equal with an eval-union that has an
  # eval-value with an eval-fixed for the second key as its first child, and an
  # eval-value with an eval-fixed for the first key as its second child. The
  # eval-union has no attribute from, so it reads the set _.
  # Then it builds the same again, lines 764 to 793: the id-query writes into
  # the set foo, the query writes into the set b, and the eval-union gets
  # from="foo". The from_set parameter of the helper, which the call passes as
  # _, is not used: line 764 declares a new variable of the same name with the
  # value foo.
  # The start ID is 14. The helper writes it with to_string.
  # The helper compares the sets _ and b in lines 795 to 806, and prints the set
  # b after a line that says so if they differ. The XML computes their symmetric
  # difference and prints it, as the description of the feature says.
  @id:Q0368 @old:statements-query_158
  Scenario: Select ways whose value of a key equals the value of another key in the previous element
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="14"/>
      <query type="way">
        <has-kv k="way_key_11"/>
        <filter>
          <eval-equal>
            <eval-union>
              <eval-value>
                <eval-fixed v="way_key_7"/>
              </eval-value>
            </eval-union>
            <eval-value>
              <eval-fixed v="way_key_11"/>
            </eval-value>
          </eval-equal>
        </filter>
      </query>
      <print order="id" from="_"/>
      <id-query type="way" ref="14" into="foo"/>
      <query type="way" into="b">
        <has-kv k="way_key_11"/>
        <filter>
          <eval-equal>
            <eval-union from="foo">
              <eval-value>
                <eval-fixed v="way_key_7"/>
              </eval-value>
            </eval-union>
            <eval-value>
              <eval-fixed v="way_key_11"/>
            </eval-value>
          </eval-equal>
        </filter>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_158 10000000000"

  # query.test.cc, line 1850, and the perform_filter_from_previous_element
  # helper, lines 725 to 813.
  # The helper first runs an id-query, lines 735 to 740, a query with a has-kv
  # with only the key and a filter, lines 741 to 761, and prints the set _ in
  # line 762. The filter holds an eval-equal with an eval-union that has an
  # eval-value with an eval-fixed for the second key as its first child, and an
  # eval-value with an eval-fixed for the first key as its second child. The
  # eval-union has no attribute from, so it reads the set _.
  # Then it builds the same again, lines 764 to 793: the id-query writes into
  # the set foo, the query writes into the set b, and the eval-union gets
  # from="foo". The from_set parameter of the helper, which the call passes as
  # _, is not used: line 764 declares a new variable of the same name with the
  # value foo.
  # The start ID is 14. The helper writes it with to_string.
  # The helper compares the sets _ and b in lines 795 to 806, and prints the set
  # b after a line that says so if they differ. The XML computes their symmetric
  # difference and prints it, as the description of the feature says.
  @id:Q0369 @old:statements-query_159
  Scenario: Select relations whose value of a key equals the value of another key in the previous element
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="14"/>
      <query type="relation">
        <has-kv k="relation_key_11"/>
        <filter>
          <eval-equal>
            <eval-union>
              <eval-value>
                <eval-fixed v="relation_key_7"/>
              </eval-value>
            </eval-union>
            <eval-value>
              <eval-fixed v="relation_key_11"/>
            </eval-value>
          </eval-equal>
        </filter>
      </query>
      <print order="id" from="_"/>
      <id-query type="relation" ref="14" into="foo"/>
      <query type="relation" into="b">
        <has-kv k="relation_key_11"/>
        <filter>
          <eval-equal>
            <eval-union from="foo">
              <eval-value>
                <eval-fixed v="relation_key_7"/>
              </eval-value>
            </eval-union>
            <eval-value>
              <eval-fixed v="relation_key_11"/>
            </eval-value>
          </eval-equal>
        </filter>
      </query>
      <difference into="x1"><item set="_"/><item set="b"/></difference>
      <difference into="x2"><item set="b"/><item set="_"/></difference>
      <union into="x"><item set="x1"/><item set="x2"/></union>
      <print from="x" order="id"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_159 10000000000"

  # query.test.cc, lines 1893 to 1894, and the perform_filter_with_bbox helper,
  # lines 646 to 686.
  # The helper builds the query with the bbox-query, lines 663 to 664, and a
  # filter, lines 667 to 676. The filter holds an eval-equal with an eval-fixed
  # for the value as its first child, and an eval-value with an eval-fixed for
  # the key as its second child, in the order of the add_statement calls. The
  # helper has a has-kv in a comment, lines 665 to 666, and does not run it. It
  # executes the query in line 677 and prints in line 679.
  # The call passes the bounding box as the texts south = -90.0, north = 90.0,
  # west = -120.0 and east = 105.0. The helper passes the texts as they are, in
  # the order n, s, e, w.
  # The call passes the time limit 900 and the space limit 33554432. The helper
  # then calls rman.set_limits in lines 657 to 658 before the query. The XML
  # gives the same limits as the attributes timeout and element-limit of
  # osm-script, which call rman.set_limits with the same two values at the start
  # of the execution. The feature description says what osm3s_query does in
  # addition.
  @id:Q0380 @old:statements-query_170
  Scenario: Select nodes with a large bounding box and a filter under a time and space limit
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script timeout="900" element-limit="33554432">
      <query type="node">
        <bbox-query n="90.0" s="-90.0" e="105.0" w="-120.0"/>
        <filter>
          <eval-equal>
            <eval-fixed v="node_value_15"/>
            <eval-value>
              <eval-fixed v="node_key_15"/>
            </eval-value>
          </eval-equal>
        </filter>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_170 10000000000"

  # query.test.cc, line 1898, and the perform_query_with_two_ids_query helper,
  # lines 1161 to 1189.
  # The helper builds the query, lines 1171 to 1172, with an id-query that has
  # the attributes type, ref and ref_1, lines 1174 to 1178, executes it in line
  # 1180 and prints in line 1182.
  # The call passes the type nwr to the id-query. osm3s_query rejects that
  # value, because the id-query allows only node, way, relation and area. The
  # program ignores that static error and the statement gets the type 0, the same
  # as without the attribute type. The XML therefore leaves out the attribute
  # type.
  # The helper writes ref as to_string(10) = 10 and ref_1 as
  # to_string(global_node_offset + 10) = 10000000010.
  @id:Q0381 @old:statements-query_171
  Scenario: Select nodes, ways and relations with an id-query of two IDs
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="nwr">
        <id-query ref="10" ref_1="10000000010"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_171 10000000000"

  # query.test.cc, line 1900, and the perform_query_with_two_ids_query helper,
  # lines 1161 to 1189.
  # The helper builds the query, lines 1171 to 1172, with an id-query that has
  # the attributes type, ref and ref_1, lines 1174 to 1178, executes it in line
  # 1180 and prints in line 1182.
  # The call passes the type nw to the id-query. osm3s_query rejects that
  # value, because the id-query allows only node, way, relation and area. The
  # program ignores that static error and the statement gets the type 0, the same
  # as without the attribute type. The XML therefore leaves out the attribute
  # type.
  # The helper writes ref as to_string(10) = 10 and ref_1 as
  # to_string(global_node_offset + 10) = 10000000010.
  @id:Q0382 @old:statements-query_172
  Scenario: Select nodes and ways with an id-query of two IDs
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="nw">
        <id-query ref="10" ref_1="10000000010"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_172 10000000000"

  # query.test.cc, line 1902, and the perform_query_with_two_ids_query helper,
  # lines 1161 to 1189.
  # The helper builds the query, lines 1171 to 1172, with an id-query that has
  # the attributes type, ref and ref_1, lines 1174 to 1178, executes it in line
  # 1180 and prints in line 1182.
  # The call passes the type wr to the id-query. osm3s_query rejects that
  # value, because the id-query allows only node, way, relation and area. The
  # program ignores that static error and the statement gets the type 0, the same
  # as without the attribute type. The XML therefore leaves out the attribute
  # type.
  # The helper writes ref as to_string(10) = 10 and ref_1 as
  # to_string(global_node_offset + 10) = 10000000010.
  @id:Q0383 @old:statements-query_173
  Scenario: Select ways and relations with an id-query of two IDs
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="wr">
        <id-query ref="10" ref_1="10000000010"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_173 10000000000"

  # query.test.cc, line 1904, and the perform_query_with_two_ids_query helper,
  # lines 1161 to 1189.
  # The helper builds the query, lines 1171 to 1172, with an id-query that has
  # the attributes type, ref and ref_1, lines 1174 to 1178, executes it in line
  # 1180 and prints in line 1182.
  # The call passes the type nr to the id-query. osm3s_query rejects that
  # value, because the id-query allows only node, way, relation and area. The
  # program ignores that static error and the statement gets the type 0, the same
  # as without the attribute type. The XML therefore leaves out the attribute
  # type.
  # The helper writes ref as to_string(10) = 10 and ref_1 as
  # to_string(global_node_offset + 10) = 10000000010.
  @id:Q0384 @old:statements-query_174
  Scenario: Select nodes and relations with an id-query of two IDs
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <query type="nr">
        <id-query ref="10" ref_1="10000000010"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_174 10000000000"
