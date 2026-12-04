Feature: Query statements with a recurse subquery
  The statement query can hold a recurse statement. It then selects the elements
  of its type that the elements of the input set refer to, or that refer to
  them, and applies its other filters to them. The scenarios translate the cases
  query_51 to query_90, query_106 to query_117, query_133 to query_138,
  query_160 to query_169 and query_175 to query_178 of the old runner
  run_unittests_statements.sh. Each query is the XML form of what the C++
  program in src/overpass_api/statements/query.test.cc builds. The cases 51 to
  90, 106 to 117, 160, 163, 165 and 167 call the helper
  perform_query_with_recurse, lines 891 to 997. The cases 133 to 138, 161, 162,
  164, 166, 168 and 169 call the helper perform_query_with_role_recurse, lines
  1043 to 1106. The cases 175 to 178 call the helper perform_recurse_cnt_link,
  lines 1000 to 1040. Each C++ statement becomes the XML element of the same
  statement class with the same attributes, in the order that the program
  executes them. The program writes no header fields, so the results compare
  elements only.

  The helper perform_query_with_recurse first runs an id-query that puts the
  start elements into the set _. Which id-query it runs depends on the recurse
  type, and the comment above each scenario says which one and how its values
  are computed for size 40. The helper calls them pattern_size, which is the
  size 40, and global_node_offset, which is the node offset 10000000000 that the
  runner passes as the last argument. The IDs of the ways and the relations have
  no offset. The IDs of the nodes have it, and the XML gives them with it. If
  the helper gets the flag double_recurse, it runs a second id-query that writes
  into the set elem2, and the query gets a second recurse statement that reads
  from elem2. The query is then an intersection of the two recurse results. Only
  the cases 55, 60, 65, 70, 75, 80, 85 and 90 pass this flag, and they pass no
  key and no bounding box.

  The cases 106 to 117 use the recurse types down, down-rel, up and up-rel. For
  down the first id-query is the relation 10, and for down-rel it is the
  relation 9. For up and up-rel the helper puts two id-queries into a union: the
  node 2 plus the node offset and the way pattern_size*pattern_size/2 - 1 = 799.
  The union writes into the set _. None of these cases passes a key, a bounding
  box or the flag double_recurse.

  Then the helper builds a query with the recurse statement, a has-kv statement
  if the key is not empty, and a bbox-query statement if the south and the north
  are not above 90, in this order. The cases that want no bounding box pass 100
  for the south and the north. The helper passes the key and the value to
  has-kv, and the bbox-query gets n, s, w and e in this order. The helper writes
  these values with the to_string of src/overpass_api/data/utils.h, which gives
  14 significant digits, so 51.0 + 2.0/pattern_size is written as 51.05. The
  comment above the scenario gives each value as the XML has it. After the
  query, the helper prints the set _ with order="id", and so does the XML.

  The cases 160, 163, 165 and 167 use the recurse types relation-nwr,
  relation-nw, relation-wr and relation-nr with the query types nwr, nw, wr and
  nr. The first id-query is the relation 10. They pass no key, no flag
  double_recurse, and 100 for the south and the north, so the query has only the
  recurse statement.

  The helper perform_query_with_role_recurse of the cases 133 to 138, 161, 162,
  164, 166, 168 and 169 first runs an id-query that puts one start element or
  range into the set _. Which one depends on the recurse type, and the comment
  above each scenario says which one and how its values are computed. The node
  IDs of the id-query for node-relation have the node offset 10000000000. Then
  the helper builds a query of the type that the recurse type gives: node for
  relation-node, way for relation-way, nwr, nw, wr and nr for relation-nwr,
  relation-nw, relation-wr and relation-nr, and relation for all other recurse
  types. The query holds a recurse statement with the attributes type and role.
  No call passes a key, so the query has no has-kv, and it has no bbox-query.
  The helper prints the set _ with order="id".

  The helper perform_recurse_cnt_link of the cases 175 to 178 first runs an
  id-query for the ways 761 and 780 in one statement, with the attributes ref
  and ref_1. The helper writes both values with std::to_string of an int. If the
  flag bypass_get_data is set, the helper then runs a bbox-query that writes
  into the set nn. This bbox-query is built with fixed texts for s and w, and
  with std::to_string of a double for n and e, which writes 6 decimals, so 51.5
  + 2./pattern_size is written as 51.550000. This is a different conversion from
  the to_string of src/overpass_api/data/utils.h that the other helpers use. The
  query of type node then has an item that reads from nn if the flag is set, a
  recurse statement with the type way-count or way-link and lower and upper both
  2, and a bbox-query with fixed texts if the flag is not set. The helper prints
  the set _ with order="id".

  Unlike in the cases 1 to 50, none of these helpers builds a second form of the
  result or compares sets, so the scenarios need no symmetric difference.

  Several cases have the same expected result, so the result cannot tell the
  members of a group apart. The groups are 61 and 65, 69 and 79, 78 and 80, 81,
  83 and 85, 82, 84, 87, 88 and 89, and 86 and 90. The cases from 106 to 117 add
  the groups 107 and 110, 108, 112 and 115, and 113 and 116. The cases 107 and
  110 write the same elements as the cases 61 and 65. The cases 108, 112 and 115
  write no element, and so does the case 128 of the other feature file. The
  cases from 133 to 178 add the groups 161 and 164, 162 and 166, and 175 and
  176, and join two more. The case 137 writes the same elements as the cases 81,
  83 and 85. The case 136 writes the same elements as the cases 20 and 159, and
  the case 159 is in the other feature file.

  # query.test.cc, lines 1412 to 1413, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type way-node, lines 904 to 905, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the way (pattern_size-1)*pattern_size/2 = 780.
  @id:Q0261 @old:statements-query_51
  Scenario: Select the nodes of a way
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="780"/>
      <query type="node">
        <recurse type="way-node"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_51 10000000000"

  # query.test.cc, lines 1415 to 1417, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type way-node, lines 904 to 905, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the way (pattern_size-1)*pattern_size/2 = 780.
  @id:Q0262 @old:statements-query_52
  Scenario: Select the nodes of a way filtered by a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="780"/>
      <query type="node">
        <recurse type="way-node"/>
        <has-kv k="node_key_5" v="node_value_5"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_52 10000000000"

  # query.test.cc, lines 1419 to 1420, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type way-node, lines 904 to 905, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the way (pattern_size-1)*pattern_size/2 = 780.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s =
  # 51.5, n = 52, w = 7.5, e = 8.
  @id:Q0263 @old:statements-query_53
  Scenario: Select the nodes of a way filtered by a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="780"/>
      <query type="node">
        <recurse type="way-node"/>
        <bbox-query n="52" s="51.5" w="7.5" e="8"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_53 10000000000"

  # query.test.cc, lines 1422 to 1424, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type way-node, lines 904 to 905, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the way (pattern_size-1)*pattern_size/2 = 780.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s =
  # 51.5, n = 52, w = 7.5, e = 8.
  @id:Q0264 @old:statements-query_54
  Scenario: Select the nodes of a way filtered by a key and a value and a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="780"/>
      <query type="node">
        <recurse type="way-node"/>
        <has-kv k="node_key_5" v="node_value_5"/>
        <bbox-query n="52" s="51.5" w="7.5" e="8"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_54 10000000000"

  # query.test.cc, lines 1426 to 1427, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type way-node, lines 904 to 905 and 942 to 944 for the second
  # id-query, and then lines 965 to 989 for the query and line 990 for the
  # print.
  # The first id-query is the way (pattern_size-1)*pattern_size/2 = 780.
  # The second id-query writes into elem2 and is the way
  # (pattern_size-1)*pattern_size/2 - 1 = 779.
  @id:Q0265 @old:statements-query_55
  Scenario: Select the nodes of a way with a second recurse from a second set
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="780"/>
      <id-query type="way" ref="779" into="elem2"/>
      <query type="node">
        <recurse type="way-node"/>
        <recurse type="way-node" from="elem2"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_55 10000000000"

  # query.test.cc, lines 1431 to 1432, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-node, lines 906 to 907, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the relation 11.
  @id:Q0266 @old:statements-query_56
  Scenario: Select the nodes that a relation holds as members
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="11"/>
      <query type="node">
        <recurse type="relation-node"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_56 10000000000"

  # query.test.cc, lines 1434 to 1436, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-node, lines 906 to 907, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the relation 11.
  @id:Q0267 @old:statements-query_57
  Scenario: Select the nodes that a relation holds as members filtered by a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="11"/>
      <query type="node">
        <recurse type="relation-node"/>
        <has-kv k="node_key_5" v="node_value_5"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_57 10000000000"

  # query.test.cc, lines 1438 to 1439, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-node, lines 906 to 907, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the relation 11.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s =
  # 51.5, n = 52, w = 7.5, e = 8.
  @id:Q0268 @old:statements-query_58
  Scenario: Select the nodes that a relation holds as members filtered by a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="11"/>
      <query type="node">
        <recurse type="relation-node"/>
        <bbox-query n="52" s="51.5" w="7.5" e="8"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_58 10000000000"

  # query.test.cc, lines 1441 to 1443, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-node, lines 906 to 907, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the relation 11.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s =
  # 51.5, n = 52, w = 7.5, e = 8.
  @id:Q0269 @old:statements-query_59
  Scenario: Select the nodes that a relation holds as members filtered by a key and a value and a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="11"/>
      <query type="node">
        <recurse type="relation-node"/>
        <has-kv k="node_key_5" v="node_value_5"/>
        <bbox-query n="52" s="51.5" w="7.5" e="8"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_59 10000000000"

  # query.test.cc, lines 1445 to 1446, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-node, lines 906 to 907 and 945 to 947 for the second
  # id-query, and then lines 965 to 989 for the query and line 990 for the
  # print.
  # The first id-query is the relation 11.
  # The second id-query writes into elem2 and is the relation 1.
  @id:Q0270 @old:statements-query_60
  Scenario: Select the nodes that a relation holds as members with a second recurse from a second set
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="11"/>
      <id-query type="relation" ref="1" into="elem2"/>
      <query type="node">
        <recurse type="relation-node"/>
        <recurse type="relation-node" from="elem2"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_60 10000000000"

  # query.test.cc, lines 1450 to 1451, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-way, lines 908 to 909, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the relation 6.
  @id:Q0271 @old:statements-query_61
  Scenario: Select the ways that a relation holds as members
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="6"/>
      <query type="way">
        <recurse type="relation-way"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_61 10000000000"

  # query.test.cc, lines 1453 to 1455, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-way, lines 908 to 909, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the relation 6.
  @id:Q0272 @old:statements-query_62
  Scenario: Select the ways that a relation holds as members filtered by a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="6"/>
      <query type="way">
        <recurse type="relation-way"/>
        <has-kv k="way_key_2/4" v="way_value_1"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_62 10000000000"

  # query.test.cc, lines 1457 to 1459, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-way, lines 908 to 909, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the relation 6.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.0 + 2.0/pattern_size = 51.05, w = 7, e = 7.5.
  @id:Q0273 @old:statements-query_63
  Scenario: Select the ways that a relation holds as members filtered by a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="6"/>
      <query type="way">
        <recurse type="relation-way"/>
        <bbox-query n="51.05" s="51" w="7" e="7.5"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_63 10000000000"

  # query.test.cc, lines 1461 to 1463, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-way, lines 908 to 909, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the relation 6.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.0 + 2.0/pattern_size = 51.05, w = 7, e = 7.5.
  @id:Q0274 @old:statements-query_64
  Scenario: Select the ways that a relation holds as members filtered by a key and a value and a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="6"/>
      <query type="way">
        <recurse type="relation-way"/>
        <has-kv k="way_key_2/4" v="way_value_1"/>
        <bbox-query n="51.05" s="51" w="7" e="7.5"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_64 10000000000"

  # query.test.cc, lines 1465 to 1466, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-way, lines 908 to 909 and 948 to 950 for the second
  # id-query, and then lines 965 to 989 for the query and line 990 for the
  # print.
  # The first id-query is the relation 6.
  # The second id-query writes into elem2 and is the relation 6.
  @id:Q0275 @old:statements-query_65
  Scenario: Select the ways that a relation holds as members with a second recurse from a second set
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="6"/>
      <id-query type="relation" ref="6" into="elem2"/>
      <query type="way">
        <recurse type="relation-way"/>
        <recurse type="relation-way" from="elem2"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_65 10000000000"

  # query.test.cc, lines 1470 to 1472, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-relation, lines 910 to 911, and then lines 965 to 989
  # for the query and line 990 for the print.
  # The first id-query is the relation 9.
  @id:Q0276 @old:statements-query_66
  Scenario: Select the relations that a relation holds as members
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="9"/>
      <query type="relation">
        <recurse type="relation-relation"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_66 10000000000"

  # query.test.cc, lines 1474 to 1477, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-relation, lines 910 to 911, and then lines 965 to 989
  # for the query and line 990 for the print.
  # The first id-query is the relation 9.
  @id:Q0277 @old:statements-query_67
  Scenario: Select the relations that a relation holds as members filtered by a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="9"/>
      <query type="relation">
        <recurse type="relation-relation"/>
        <has-kv k="relation_key_2/4" v="relation_value_0"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_67 10000000000"

  # query.test.cc, lines 1479 to 1481, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-relation, lines 910 to 911, and then lines 965 to 989
  # for the query and line 990 for the print.
  # The first id-query is the relation 9.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s =
  # 51.75, n = 52, w = 7, e = 8.
  @id:Q0278 @old:statements-query_68
  Scenario: Select the relations that a relation holds as members filtered by a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="9"/>
      <query type="relation">
        <recurse type="relation-relation"/>
        <bbox-query n="52" s="51.75" w="7" e="8"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_68 10000000000"

  # query.test.cc, lines 1483 to 1486, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-relation, lines 910 to 911, and then lines 965 to 989
  # for the query and line 990 for the print.
  # The first id-query is the relation 9.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s =
  # 51.75, n = 52, w = 7, e = 8.
  @id:Q0279 @old:statements-query_69
  Scenario: Select the relations that a relation holds as members filtered by a key and a value and a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="9"/>
      <query type="relation">
        <recurse type="relation-relation"/>
        <has-kv k="relation_key_2/4" v="relation_value_0"/>
        <bbox-query n="52" s="51.75" w="7" e="8"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_69 10000000000"

  # query.test.cc, lines 1488 to 1490, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-relation, lines 910 to 911 and 951 to 952 for the
  # second id-query, and then lines 965 to 989 for the query and line 990 for
  # the print.
  # The first id-query is the relation 9.
  # The second id-query writes into elem2 and is the relation 10.
  @id:Q0280 @old:statements-query_70
  Scenario: Select the relations that a relation holds as members with a second recurse from a second set
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="9"/>
      <id-query type="relation" ref="10" into="elem2"/>
      <query type="relation">
        <recurse type="relation-relation"/>
        <recurse type="relation-relation" from="elem2"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_70 10000000000"

  # query.test.cc, lines 1494 to 1496, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type node-way, lines 915 to 917, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the nodes from pattern_size*pattern_size - 4 + offset
  # = 10000001596 to pattern_size*pattern_size - 1 + offset = 10000001599.
  @id:Q0281 @old:statements-query_71
  Scenario: Select the ways that contain a node
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" lower="10000001596" upper="10000001599"/>
      <query type="way">
        <recurse type="node-way"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_71 10000000000"

  # query.test.cc, lines 1498 to 1500, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type node-way, lines 915 to 917, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the nodes from pattern_size*pattern_size - 4 + offset
  # = 10000001596 to pattern_size*pattern_size - 1 + offset = 10000001599.
  @id:Q0282 @old:statements-query_72
  Scenario: Select the ways that contain a node filtered by a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" lower="10000001596" upper="10000001599"/>
      <query type="way">
        <recurse type="node-way"/>
        <has-kv k="way_key_2/4" v="way_value_0"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_72 10000000000"

  # query.test.cc, lines 1502 to 1504, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type node-way, lines 915 to 917, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the nodes from pattern_size*pattern_size - 4 + offset
  # = 10000001596 to pattern_size*pattern_size - 1 + offset = 10000001599.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.5, w = 8.0 - 3.0/pattern_size = 7.925, e = 8.
  @id:Q0283 @old:statements-query_73
  Scenario: Select the ways that contain a node filtered by a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" lower="10000001596" upper="10000001599"/>
      <query type="way">
        <recurse type="node-way"/>
        <bbox-query n="51.5" s="51" w="7.925" e="8"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_73 10000000000"

  # query.test.cc, lines 1506 to 1508, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type node-way, lines 915 to 917, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the nodes from pattern_size*pattern_size - 4 + offset
  # = 10000001596 to pattern_size*pattern_size - 1 + offset = 10000001599.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.5, w = 8.0 - 3.0/pattern_size = 7.925, e = 8.
  @id:Q0284 @old:statements-query_74
  Scenario: Select the ways that contain a node filtered by a key and a value and a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" lower="10000001596" upper="10000001599"/>
      <query type="way">
        <recurse type="node-way"/>
        <has-kv k="way_key_2/4" v="way_value_0"/>
        <bbox-query n="51.5" s="51" w="7.925" e="8"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_74 10000000000"

  # query.test.cc, lines 1510 to 1512, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type node-way, lines 915 to 917 and 953 to 956 for the second
  # id-query, and then lines 965 to 989 for the query and line 990 for the
  # print.
  # The first id-query is the nodes from pattern_size*pattern_size - 4 + offset
  # = 10000001596 to pattern_size*pattern_size - 1 + offset = 10000001599.
  # The second id-query writes into elem2 and is the nodes from
  # pattern_size*pattern_size - pattern_size - 6 + offset = 10000001554 to
  # pattern_size*pattern_size - pattern_size - 3 + offset = 10000001557.
  @id:Q0285 @old:statements-query_75
  Scenario: Select the ways that contain a node with a second recurse from a second set
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" lower="10000001596" upper="10000001599"/>
      <id-query type="node" into="elem2" lower="10000001554" upper="10000001557"/>
      <query type="way">
        <recurse type="node-way"/>
        <recurse type="node-way" from="elem2"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_75 10000000000"

  # query.test.cc, lines 1516 to 1518, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type node-relation, lines 918 to 920, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the nodes from pattern_size + offset = 10000000040 to
  # pattern_size + 2 + offset = 10000000042.
  @id:Q0286 @old:statements-query_76
  Scenario: Select the relations that hold a node as member
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" lower="10000000040" upper="10000000042"/>
      <query type="relation">
        <recurse type="node-relation"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_76 10000000000"

  # query.test.cc, lines 1520 to 1522, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type node-relation, lines 918 to 920, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the nodes from pattern_size + offset = 10000000040 to
  # pattern_size + 2 + offset = 10000000042.
  @id:Q0287 @old:statements-query_77
  Scenario: Select the relations that hold a node as member filtered by a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" lower="10000000040" upper="10000000042"/>
      <query type="relation">
        <recurse type="node-relation"/>
        <has-kv k="relation_key_2/4" v="relation_value_0"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_77 10000000000"

  # query.test.cc, lines 1524 to 1526, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type node-relation, lines 918 to 920, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the nodes from pattern_size + offset = 10000000040 to
  # pattern_size + 2 + offset = 10000000042.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.0 + 1.0/pattern_size = 51.025, w = 8.0 - 1.0/pattern_size = 7.975, e
  # = 8.
  @id:Q0288 @old:statements-query_78
  Scenario: Select the relations that hold a node as member filtered by a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" lower="10000000040" upper="10000000042"/>
      <query type="relation">
        <recurse type="node-relation"/>
        <bbox-query n="51.025" s="51" w="7.975" e="8"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_78 10000000000"

  # query.test.cc, lines 1528 to 1530, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type node-relation, lines 918 to 920, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the nodes from pattern_size + offset = 10000000040 to
  # pattern_size + 2 + offset = 10000000042.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s =
  # 52.0 - 1.0/pattern_size = 51.975, n = 52, w = 8.0 - 1.0/pattern_size =
  # 7.975, e = 8.
  @id:Q0289 @old:statements-query_79
  Scenario: Select the relations that hold a node as member filtered by a key and a value and a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" lower="10000000040" upper="10000000042"/>
      <query type="relation">
        <recurse type="node-relation"/>
        <has-kv k="relation_key_2/4" v="relation_value_0"/>
        <bbox-query n="52" s="51.975" w="7.975" e="8"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_79 10000000000"

  # query.test.cc, lines 1532 to 1534, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type node-relation, lines 918 to 920 and 957 to 959 for the second
  # id-query, and then lines 965 to 989 for the query and line 990 for the
  # print.
  # The first id-query is the nodes from pattern_size + offset = 10000000040 to
  # pattern_size + 2 + offset = 10000000042.
  # The second id-query writes into elem2 and is the node
  # pattern_size*pattern_size + offset = 10000001600.
  @id:Q0290 @old:statements-query_80
  Scenario: Select the relations that hold a node as member with a second recurse from a second set
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" lower="10000000040" upper="10000000042"/>
      <id-query type="node" into="elem2" ref="10000001600"/>
      <query type="relation">
        <recurse type="node-relation"/>
        <recurse type="node-relation" from="elem2"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_80 10000000000"

  # query.test.cc, lines 1538 to 1540, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type way-relation, lines 921 to 922, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the way 1.
  @id:Q0291 @old:statements-query_81
  Scenario: Select the relations that hold a way as member
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="1"/>
      <query type="relation">
        <recurse type="way-relation"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_81 10000000000"

  # query.test.cc, lines 1542 to 1544, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type way-relation, lines 921 to 922, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the way 1.
  @id:Q0292 @old:statements-query_82
  Scenario: Select the relations that hold a way as member filtered by a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="1"/>
      <query type="relation">
        <recurse type="way-relation"/>
        <has-kv k="relation_key_5" v="relation_value_5"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_82 10000000000"

  # query.test.cc, lines 1546 to 1548, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type way-relation, lines 921 to 922, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the way 1.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.0 + 2.0/pattern_size = 51.05, w = 7, e = 7.0 + 1.0/pattern_size =
  # 7.025.
  @id:Q0293 @old:statements-query_83
  Scenario: Select the relations that hold a way as member filtered by a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="1"/>
      <query type="relation">
        <recurse type="way-relation"/>
        <bbox-query n="51.05" s="51" w="7" e="7.025"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_83 10000000000"

  # query.test.cc, lines 1550 to 1552, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type way-relation, lines 921 to 922, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the way 1.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.0 + 2.0/pattern_size = 51.05, w = 7, e = 7.0 + 1.0/pattern_size =
  # 7.025.
  @id:Q0294 @old:statements-query_84
  Scenario: Select the relations that hold a way as member filtered by a key and a value and a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="1"/>
      <query type="relation">
        <recurse type="way-relation"/>
        <has-kv k="relation_key_5" v="relation_value_5"/>
        <bbox-query n="51.05" s="51" w="7" e="7.025"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_84 10000000000"

  # query.test.cc, lines 1554 to 1556, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type way-relation, lines 921 to 922 and 960 to 961 for the second
  # id-query, and then lines 965 to 989 for the query and line 990 for the
  # print.
  # The first id-query is the way 1.
  # The second id-query writes into elem2 and is the way 2.
  @id:Q0295 @old:statements-query_85
  Scenario: Select the relations that hold a way as member with a second recurse from a second set
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="1"/>
      <id-query type="way" ref="2" into="elem2"/>
      <query type="relation">
        <recurse type="way-relation"/>
        <recurse type="way-relation" from="elem2"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_85 10000000000"

  # query.test.cc, lines 1560 to 1562, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-backwards, lines 923 to 924, and then lines 965 to 989
  # for the query and line 990 for the print.
  # The first id-query is the relation 1.
  @id:Q0296 @old:statements-query_86
  Scenario: Select the relations that hold a relation as member
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="1"/>
      <query type="relation">
        <recurse type="relation-backwards"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_86 10000000000"

  # query.test.cc, lines 1564 to 1567, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-backwards, lines 923 to 924, and then lines 965 to 989
  # for the query and line 990 for the print.
  # The first id-query is the relation 1.
  @id:Q0297 @old:statements-query_87
  Scenario: Select the relations that hold a relation as member filtered by a key and a value
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="1"/>
      <query type="relation">
        <recurse type="relation-backwards"/>
        <has-kv k="relation_key_2/4" v="relation_value_0"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_87 10000000000"

  # query.test.cc, lines 1569 to 1571, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-backwards, lines 923 to 924, and then lines 965 to 989
  # for the query and line 990 for the print.
  # The first id-query is the relation 1.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.0 + 1.0/pattern_size = 51.025, w = 7, e = 7.0 + 1.0/pattern_size =
  # 7.025.
  @id:Q0298 @old:statements-query_88
  Scenario: Select the relations that hold a relation as member filtered by a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="1"/>
      <query type="relation">
        <recurse type="relation-backwards"/>
        <bbox-query n="51.025" s="51" w="7" e="7.025"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_88 10000000000"

  # query.test.cc, lines 1573 to 1576, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-backwards, lines 923 to 924, and then lines 965 to 989
  # for the query and line 990 for the print.
  # The first id-query is the relation 1.
  # The call passes the bounding box as south, north, west and east. The helper
  # writes each value with to_string, which gives 14 significant digits: s = 51,
  # n = 51.0 + 1.0/pattern_size = 51.025, w = 7, e = 7.0 + 1.0/pattern_size =
  # 7.025.
  @id:Q0299 @old:statements-query_89
  Scenario: Select the relations that hold a relation as member filtered by a key and a value and a bounding box
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="1"/>
      <query type="relation">
        <recurse type="relation-backwards"/>
        <has-kv k="relation_key_2/4" v="relation_value_0"/>
        <bbox-query n="51.025" s="51" w="7" e="7.025"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_89 10000000000"

  # query.test.cc, lines 1578 to 1580, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-backwards, lines 923 to 924 and 962 to 963 for the
  # second id-query, and then lines 965 to 989 for the query and line 990 for
  # the print.
  # The first id-query is the relation 1.
  # The second id-query writes into elem2 and is the relation 2.
  @id:Q0300 @old:statements-query_90
  Scenario: Select the relations that hold a relation as member with a second recurse from a second set
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="1"/>
      <id-query type="relation" ref="2" into="elem2"/>
      <query type="relation">
        <recurse type="relation-backwards"/>
        <recurse type="relation-backwards" from="elem2"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_90 10000000000"

  # query.test.cc, lines 1644 to 1645, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type down, lines 925 to 926, and then lines 965 to 989 for the query
  # and line 990 for the print.
  # The first id-query is the relation 10.
  @id:Q0316 @old:statements-query_106
  Scenario: Select nodes with a recurse of type down
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="10"/>
      <query type="node">
        <recurse type="down"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_106 10000000000"

  # query.test.cc, lines 1647 to 1648, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type down, lines 925 to 926, and then lines 965 to 989 for the query
  # and line 990 for the print.
  # The first id-query is the relation 10.
  @id:Q0317 @old:statements-query_107
  Scenario: Select ways with a recurse of type down
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="10"/>
      <query type="way">
        <recurse type="down"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_107 10000000000"

  # query.test.cc, lines 1650 to 1651, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type down, lines 925 to 926, and then lines 965 to 989 for the query
  # and line 990 for the print.
  # The first id-query is the relation 10.
  @id:Q0318 @old:statements-query_108
  Scenario: Select relations with a recurse of type down
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="10"/>
      <query type="relation">
        <recurse type="down"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_108 10000000000"

  # query.test.cc, lines 1655 to 1656, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type down-rel, lines 927 to 928, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the relation 9.
  @id:Q0319 @old:statements-query_109
  Scenario: Select nodes with a recurse of type down-rel
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="9"/>
      <query type="node">
        <recurse type="down-rel"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_109 10000000000"

  # query.test.cc, lines 1658 to 1659, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type down-rel, lines 927 to 928, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the relation 9.
  @id:Q0320 @old:statements-query_110
  Scenario: Select ways with a recurse of type down-rel
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="9"/>
      <query type="way">
        <recurse type="down-rel"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_110 10000000000"

  # query.test.cc, lines 1661 to 1662, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type down-rel, lines 927 to 928, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the relation 9.
  @id:Q0321 @old:statements-query_111
  Scenario: Select relations with a recurse of type down-rel
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="9"/>
      <query type="relation">
        <recurse type="down-rel"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_111 10000000000"

  # query.test.cc, lines 1666 to 1667, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type up, lines 929 to 936, and then lines 965 to 989 for the query
  # and line 990 for the print.
  # The first id-query is the union of the node 2 + offset = 10000000002 and the
  # way pattern_size*pattern_size/2 - 1 = 799.
  @id:Q0322 @old:statements-query_112
  Scenario: Select nodes with a recurse of type up
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <union>
        <id-query type="node" ref="10000000002"/>
        <id-query type="way" ref="799"/>
      </union>
      <query type="node">
        <recurse type="up"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_112 10000000000"

  # query.test.cc, lines 1669 to 1670, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type up, lines 929 to 936, and then lines 965 to 989 for the query
  # and line 990 for the print.
  # The first id-query is the union of the node 2 + offset = 10000000002 and the
  # way pattern_size*pattern_size/2 - 1 = 799.
  @id:Q0323 @old:statements-query_113
  Scenario: Select ways with a recurse of type up
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <union>
        <id-query type="node" ref="10000000002"/>
        <id-query type="way" ref="799"/>
      </union>
      <query type="way">
        <recurse type="up"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_113 10000000000"

  # query.test.cc, lines 1672 to 1673, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type up, lines 929 to 936, and then lines 965 to 989 for the query
  # and line 990 for the print.
  # The first id-query is the union of the node 2 + offset = 10000000002 and the
  # way pattern_size*pattern_size/2 - 1 = 799.
  @id:Q0324 @old:statements-query_114
  Scenario: Select relations with a recurse of type up
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <union>
        <id-query type="node" ref="10000000002"/>
        <id-query type="way" ref="799"/>
      </union>
      <query type="relation">
        <recurse type="up"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_114 10000000000"

  # query.test.cc, lines 1677 to 1678, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type up-rel, lines 929 to 936, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the union of the node 2 + offset = 10000000002 and the
  # way pattern_size*pattern_size/2 - 1 = 799.
  @id:Q0325 @old:statements-query_115
  Scenario: Select nodes with a recurse of type up-rel
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <union>
        <id-query type="node" ref="10000000002"/>
        <id-query type="way" ref="799"/>
      </union>
      <query type="node">
        <recurse type="up-rel"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_115 10000000000"

  # query.test.cc, lines 1680 to 1681, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type up-rel, lines 929 to 936, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the union of the node 2 + offset = 10000000002 and the
  # way pattern_size*pattern_size/2 - 1 = 799.
  @id:Q0326 @old:statements-query_116
  Scenario: Select ways with a recurse of type up-rel
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <union>
        <id-query type="node" ref="10000000002"/>
        <id-query type="way" ref="799"/>
      </union>
      <query type="way">
        <recurse type="up-rel"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_116 10000000000"

  # query.test.cc, lines 1683 to 1684, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type up-rel, lines 929 to 936, and then lines 965 to 989 for the
  # query and line 990 for the print.
  # The first id-query is the union of the node 2 + offset = 10000000002 and the
  # way pattern_size*pattern_size/2 - 1 = 799.
  @id:Q0327 @old:statements-query_117
  Scenario: Select relations with a recurse of type up-rel
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <union>
        <id-query type="node" ref="10000000002"/>
        <id-query type="way" ref="799"/>
      </union>
      <query type="relation">
        <recurse type="up-rel"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_117 10000000000"

  # query.test.cc, lines 1739 to 1740, and the helper
  # perform_query_with_role_recurse, lines 1043 to 1106.
  # The helper sets the query type node from the recurse type relation-node in
  # lines 1047 to 1059, runs the branch of the recurse type relation-node for
  # the id-query, lines 1069 to 1070, and then lines 1087 to 1097 for the query
  # and line 1099 for the print.
  # The id-query is the relation 1. The call passes the role one, and no key and
  # no value, so the helper adds no has-kv.
  @id:Q0343 @old:statements-query_133
  Scenario: Select the nodes of a relation with the role one
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="1"/>
      <query type="node">
        <recurse type="relation-node" role="one"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_133 10000000000"

  # query.test.cc, lines 1743 to 1744, and the helper
  # perform_query_with_role_recurse, lines 1043 to 1106.
  # The helper sets the query type way from the recurse type relation-way in
  # lines 1047 to 1059, runs the branch of the recurse type relation-way for the
  # id-query, lines 1071 to 1072, and then lines 1087 to 1097 for the query and
  # line 1099 for the print.
  # The id-query is the relation 7. The call passes the role two, and no key and
  # no value, so the helper adds no has-kv.
  @id:Q0344 @old:statements-query_134
  Scenario: Select the ways of a relation with the role two
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="7"/>
      <query type="way">
        <recurse type="relation-way" role="two"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_134 10000000000"

  # query.test.cc, lines 1747 to 1748, and the helper
  # perform_query_with_role_recurse, lines 1043 to 1106.
  # The helper sets the query type relation from the recurse type
  # relation-relation in lines 1047 to 1059, runs the branch of the recurse type
  # relation-relation for the id-query, lines 1073 to 1074, and then lines 1087
  # to 1097 for the query and line 1099 for the print.
  # The id-query is the relation 9. The call passes the role one, and no key and
  # no value, so the helper adds no has-kv.
  @id:Q0345 @old:statements-query_135
  Scenario: Select the relations that a relation has as members with the role one
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="9"/>
      <query type="relation">
        <recurse type="relation-relation" role="one"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_135 10000000000"

  # query.test.cc, lines 1751 to 1752, and the helper
  # perform_query_with_role_recurse, lines 1043 to 1106.
  # The helper sets the query type relation from the recurse type node-relation
  # in lines 1047 to 1059, runs the branch of the recurse type node-relation for
  # the id-query, lines 1078 to 1080, and then lines 1087 to 1097 for the query
  # and line 1099 for the print.
  # The id-query is the nodes with the IDs from 1 + node offset = 10000000001 to
  # 4 + node offset = 10000000004, written with to_string. The call passes the
  # role zero, and no key and no value, so the helper adds no has-kv.
  @id:Q0346 @old:statements-query_136
  Scenario: Select the relations that have nodes as members with the role zero
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="node" lower="10000000001" upper="10000000004"/>
      <query type="relation">
        <recurse type="node-relation" role="zero"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_136 10000000000"

  # query.test.cc, lines 1755 to 1756, and the helper
  # perform_query_with_role_recurse, lines 1043 to 1106.
  # The helper sets the query type relation from the recurse type way-relation
  # in lines 1047 to 1059, runs the branch of the recurse type way-relation for
  # the id-query, lines 1081 to 1082, and then lines 1087 to 1097 for the query
  # and line 1099 for the print.
  # The id-query is the way 1. The call passes the role two, and no key and no
  # value, so the helper adds no has-kv.
  @id:Q0347 @old:statements-query_137
  Scenario: Select the relations that have a way as a member with the role two
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="1"/>
      <query type="relation">
        <recurse type="way-relation" role="two"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_137 10000000000"

  # query.test.cc, lines 1759 to 1760, and the helper
  # perform_query_with_role_recurse, lines 1043 to 1106.
  # The helper sets the query type relation from the recurse type
  # relation-backwards in lines 1047 to 1059, runs the branch of the recurse
  # type relation-backwards for the id-query, lines 1083 to 1084, and then lines
  # 1087 to 1097 for the query and line 1099 for the print.
  # The id-query is the relation 3. The call passes the role one, and no key and
  # no value, so the helper adds no has-kv.
  @id:Q0348 @old:statements-query_138
  Scenario: Select the relations that refer to a relation with the role one
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="3"/>
      <query type="relation">
        <recurse type="relation-backwards" role="one"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_138 10000000000"

  # query.test.cc, lines 1853 to 1855, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-nwr, lines 912 to 914, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the relation 10. The call passes 100 for the south and
  # the north, so the helper adds no bbox-query, and no key and no flag
  # double_recurse.
  @id:Q0370 @old:statements-query_160
  Scenario: Select the nodes, ways and relations with a recurse of type relation-nwr
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="10"/>
      <query type="nwr">
        <recurse type="relation-nwr"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_160 10000000000"

  # query.test.cc, lines 1857 to 1858, and the helper
  # perform_query_with_role_recurse, lines 1043 to 1106.
  # The helper sets the query type nwr from the recurse type relation-nwr in
  # lines 1047 to 1059, runs the branch of the recurse type relation-nwr for the
  # id-query, lines 1075 to 1077, and then lines 1087 to 1097 for the query and
  # line 1099 for the print.
  # The id-query is the relation 10. The call passes the role two, and no key
  # and no value, so the helper adds no has-kv.
  @id:Q0371 @old:statements-query_161
  Scenario: Select nodes, ways and relations of a relation with the role two
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="10"/>
      <query type="nwr">
        <recurse type="relation-nwr" role="two"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_161 10000000000"

  # query.test.cc, lines 1860 to 1861, and the helper
  # perform_query_with_role_recurse, lines 1043 to 1106.
  # The helper sets the query type nwr from the recurse type relation-nwr in
  # lines 1047 to 1059, runs the branch of the recurse type relation-nwr for the
  # id-query, lines 1075 to 1077, and then lines 1087 to 1097 for the query and
  # line 1099 for the print.
  # The id-query is the relation 10. The call passes the role three, and no key
  # and no value, so the helper adds no has-kv.
  @id:Q0372 @old:statements-query_162
  Scenario: Select nodes, ways and relations of a relation with the role three
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="10"/>
      <query type="nwr">
        <recurse type="relation-nwr" role="three"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_162 10000000000"

  # query.test.cc, lines 1864 to 1866, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-nw, lines 912 to 914, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the relation 10. The call passes 100 for the south and
  # the north, so the helper adds no bbox-query, and no key and no flag
  # double_recurse.
  @id:Q0373 @old:statements-query_163
  Scenario: Select the nodes and ways with a recurse of type relation-nw
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="10"/>
      <query type="nw">
        <recurse type="relation-nw"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_163 10000000000"

  # query.test.cc, lines 1868 to 1869, and the helper
  # perform_query_with_role_recurse, lines 1043 to 1106.
  # The helper sets the query type nw from the recurse type relation-nw in lines
  # 1047 to 1059, runs the branch of the recurse type relation-nw for the
  # id-query, lines 1075 to 1077, and then lines 1087 to 1097 for the query and
  # line 1099 for the print.
  # The id-query is the relation 10. The call passes the role two, and no key
  # and no value, so the helper adds no has-kv.
  @id:Q0374 @old:statements-query_164
  Scenario: Select nodes and ways of a relation with the role two
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="10"/>
      <query type="nw">
        <recurse type="relation-nw" role="two"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_164 10000000000"

  # query.test.cc, lines 1872 to 1874, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-wr, lines 912 to 914, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the relation 10. The call passes 100 for the south and
  # the north, so the helper adds no bbox-query, and no key and no flag
  # double_recurse.
  @id:Q0375 @old:statements-query_165
  Scenario: Select the ways and relations with a recurse of type relation-wr
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="10"/>
      <query type="wr">
        <recurse type="relation-wr"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_165 10000000000"

  # query.test.cc, lines 1876 to 1877, and the helper
  # perform_query_with_role_recurse, lines 1043 to 1106.
  # The helper sets the query type wr from the recurse type relation-wr in lines
  # 1047 to 1059, runs the branch of the recurse type relation-wr for the
  # id-query, lines 1075 to 1077, and then lines 1087 to 1097 for the query and
  # line 1099 for the print.
  # The id-query is the relation 10. The call passes the role three, and no key
  # and no value, so the helper adds no has-kv.
  @id:Q0376 @old:statements-query_166
  Scenario: Select ways and relations of a relation with the role three
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="10"/>
      <query type="wr">
        <recurse type="relation-wr" role="three"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_166 10000000000"

  # query.test.cc, lines 1880 to 1882, and the helper
  # perform_query_with_recurse, lines 891 to 997. It runs the branch of the
  # recurse type relation-nr, lines 912 to 914, and then lines 965 to 989 for
  # the query and line 990 for the print.
  # The first id-query is the relation 10. The call passes 100 for the south and
  # the north, so the helper adds no bbox-query, and no key and no flag
  # double_recurse.
  @id:Q0377 @old:statements-query_167
  Scenario: Select the nodes and relations with a recurse of type relation-nr
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="10"/>
      <query type="nr">
        <recurse type="relation-nr"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_167 10000000000"

  # query.test.cc, lines 1884 to 1885, and the helper
  # perform_query_with_role_recurse, lines 1043 to 1106.
  # The helper sets the query type nr from the recurse type relation-nr in lines
  # 1047 to 1059, runs the branch of the recurse type relation-nr for the
  # id-query, lines 1075 to 1077, and then lines 1087 to 1097 for the query and
  # line 1099 for the print.
  # The id-query is the relation 10. The call passes the role one, and no key
  # and no value, so the helper adds no has-kv.
  @id:Q0378 @old:statements-query_168
  Scenario: Select nodes and relations of a relation with the role one
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="10"/>
      <query type="nr">
        <recurse type="relation-nr" role="one"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_168 10000000000"

  # query.test.cc, lines 1887 to 1888, and the helper
  # perform_query_with_role_recurse, lines 1043 to 1106.
  # The helper sets the query type nr from the recurse type relation-nr in lines
  # 1047 to 1059, runs the branch of the recurse type relation-nr for the
  # id-query, lines 1075 to 1077, and then lines 1087 to 1097 for the query and
  # line 1099 for the print.
  # The id-query is the relation 10. The call passes the role zero, and no key
  # and no value, so the helper adds no has-kv.
  @id:Q0379 @old:statements-query_169
  Scenario: Select nodes and relations of a relation with the role zero
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="relation" ref="10"/>
      <query type="nr">
        <recurse type="relation-nr" role="zero"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_169 10000000000"

  # query.test.cc, line 1906, and the helper perform_recurse_cnt_link, lines
  # 1000 to 1040.
  # The helper runs lines 1010 to 1011 for the id-query, no bounding box before
  # the query because the flag bypass_get_data is false, lines 1016 to 1018 and
  # 1024 to 1025 for the query and the recurse, lines 1027 to 1029 for the
  # bbox-query in the query, and line 1031 for the execution and line 1033 for
  # the print.
  # The helper writes the IDs of the id-query with std::to_string of an int: ref
  # = pattern_size*(pattern_size/2-1)+1 = 761 and ref_1 =
  # pattern_size/2*(pattern_size-1) = 780. The id-query has no into, so it
  # writes into the set _.
  # The bbox-query inside the query has the fixed text s = 50, w = 6, n = 52 and
  # e = 9.
  # The recurse has lower = 2 and upper = 2.
  @id:Q0385 @old:statements-query_175
  Scenario: Select nodes with a recurse of type way-count and a bounding box in the query
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="761" ref_1="780"/>
      <query type="node">
        <recurse type="way-count" lower="2" upper="2"/>
        <bbox-query s="50" w="6" n="52" e="9"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_175 10000000000"

  # query.test.cc, line 1908, and the helper perform_recurse_cnt_link, lines
  # 1000 to 1040.
  # The helper runs lines 1010 to 1011 for the id-query, lines 1012 to 1014 for
  # the bbox-query that writes into the set nn, lines 1020 to 1022 for the item,
  # lines 1016 to 1018 and 1024 to 1025 for the query and the recurse, line
  # 1031 for the execution and line 1033 for the print.
  # The helper writes the IDs of the id-query with std::to_string of an int: ref
  # = pattern_size*(pattern_size/2-1)+1 = 761 and ref_1 =
  # pattern_size/2*(pattern_size-1) = 780. The id-query has no into, so it
  # writes into the set _.
  # The bbox-query has s = 51.5 and w = 7.5 as fixed text, and n = 51.5 +
  # 2./pattern_size and e = 7.5 + 2./pattern_size, which the helper writes with
  # std::to_string of a double. This gives 6 decimals: n = 51.550000 and e =
  # 7.550000. The item reads from the set nn.
  # The recurse has lower = 2 and upper = 2.
  @id:Q0386 @old:statements-query_176
  Scenario: Select nodes with a recurse of type way-count and a bounding box as an input set
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="761" ref_1="780"/>
      <bbox-query s="51.5" w="7.5" n="51.550000" e="7.550000" into="nn"/>
      <query type="node">
        <item from="nn"/>
        <recurse type="way-count" lower="2" upper="2"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_176 10000000000"

  # query.test.cc, line 1910, and the helper perform_recurse_cnt_link, lines
  # 1000 to 1040.
  # The helper runs lines 1010 to 1011 for the id-query, no bounding box before
  # the query because the flag bypass_get_data is false, lines 1016 to 1018 and
  # 1024 to 1025 for the query and the recurse, lines 1027 to 1029 for the
  # bbox-query in the query, and line 1031 for the execution and line 1033 for
  # the print.
  # The helper writes the IDs of the id-query with std::to_string of an int: ref
  # = pattern_size*(pattern_size/2-1)+1 = 761 and ref_1 =
  # pattern_size/2*(pattern_size-1) = 780. The id-query has no into, so it
  # writes into the set _.
  # The bbox-query inside the query has the fixed text s = 50, w = 6, n = 52 and
  # e = 9.
  # The recurse has lower = 2 and upper = 2.
  @id:Q0387 @old:statements-query_177
  Scenario: Select nodes with a recurse of type way-link and a bounding box in the query
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="761" ref_1="780"/>
      <query type="node">
        <recurse type="way-link" lower="2" upper="2"/>
        <bbox-query s="50" w="6" n="52" e="9"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_177 10000000000"

  # query.test.cc, line 1912, and the helper perform_recurse_cnt_link, lines
  # 1000 to 1040.
  # The helper runs lines 1010 to 1011 for the id-query, lines 1012 to 1014 for
  # the bbox-query that writes into the set nn, lines 1020 to 1022 for the item,
  # lines 1016 to 1018 and 1024 to 1025 for the query and the recurse, line
  # 1031 for the execution and line 1033 for the print.
  # The helper writes the IDs of the id-query with std::to_string of an int: ref
  # = pattern_size*(pattern_size/2-1)+1 = 761 and ref_1 =
  # pattern_size/2*(pattern_size-1) = 780. The id-query has no into, so it
  # writes into the set _.
  # The bbox-query has s = 51.5 and w = 7.5 as fixed text, and n = 51.5 +
  # 2./pattern_size and e = 7.5 + 2./pattern_size, which the helper writes with
  # std::to_string of a double. This gives 6 decimals: n = 51.550000 and e =
  # 7.550000. The item reads from the set nn.
  # The recurse has lower = 2 and upper = 2.
  @id:Q0388 @old:statements-query_178
  Scenario: Select nodes with a recurse of type way-link and a bounding box as an input set
    Given a base database generated by "generate_test_file" with the arguments "40 '' 10000000000"
    When I run the query with osm3s_query
      """
      <osm-script>
      <id-query type="way" ref="761" ref_1="780"/>
      <bbox-query s="51.5" w="7.5" n="51.550000" e="7.550000" into="nn"/>
      <query type="node">
        <item from="nn"/>
        <recurse type="way-link" lower="2" upper="2"/>
      </query>
      <print order="id" from="_"/>
      </osm-script>
      """
    Then the query completes
    And standard error is empty
    And the elements of the XML result are the same as the elements generated by "generate_test_file" with the arguments "40 query_178 10000000000"
