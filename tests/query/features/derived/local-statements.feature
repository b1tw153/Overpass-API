Feature: Local statements
  The local statement turns elements into derived elements that describe how
  their geometry relates to the geometry of the other elements: vertex, link,
  trigraph, equal_geom and equal_tags, with point, linestring and group
  children. The scenarios translate the cases of the old runner
  run_unittests_vlt.sh. They share one attic database, built from the file
  vlt/init.osm. The old runner imports it without a database timestamp, so the
  scenarios start with the step that does the same, and the expected results
  keep the empty osm_base. The queries run with --concise, as the old runner
  runs them.

  Each of the first six scenarios cases runs the text of now.ql, a union of
  bounding box and ID queries, followed by one line that holds a local statement
  and out geom. The variants differ in the mode of the local statement and in
  whether the line has a bounding box. The last scenario translates the case
  delta_test. It applies the two changes vlt/diff_1.osc and vlt/killall.osc and
  then runs the query vlt/delta_test.overpassql, which uses a diff query, make,
  convert and compare.

  # run_unittests_vlt.sh, the update_database call with init.osm and the call
  # of osm3s_query for now_global: { cat now.ql; echo "local; out geom;"; }.
  @id:Q0563 @old:vlt-now_global
  Scenario: The local statement on the current data, without bounds
    Given the imports have no database timestamp
    And an attic database from the file "vlt/init.osm"
    When I run the query with osm3s_query --concise
      """
      ( node(50,8,53,9);
        way(50,8,53,9);
        way(1003);
        rel(50,8,53,9);
        rel(id:1141,1500,1501);  );
      local; out geom;
      """
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "vlt/now_global.osm"

  # run_unittests_vlt.sh, the update_database call with init.osm and the call
  # of osm3s_query for now_global_ll: { cat now.ql; echo "local ll; out geom;"; }.
  @id:Q0564 @old:vlt-now_global_ll
  Scenario: The local statement with the ll mode on the current data, without bounds
    Given the imports have no database timestamp
    And an attic database from the file "vlt/init.osm"
    When I run the query with osm3s_query --concise
      """
      ( node(50,8,53,9);
        way(50,8,53,9);
        way(1003);
        rel(50,8,53,9);
        rel(id:1141,1500,1501);  );
      local ll; out geom;
      """
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "vlt/now_global_ll.osm"

  # run_unittests_vlt.sh, the update_database call with init.osm and the call
  # of osm3s_query for now_global_llb: { cat now.ql; echo "local llb; out geom;"; }.
  @id:Q0565 @old:vlt-now_global_llb
  Scenario: The local statement with the llb mode on the current data, without bounds
    Given the imports have no database timestamp
    And an attic database from the file "vlt/init.osm"
    When I run the query with osm3s_query --concise
      """
      ( node(50,8,53,9);
        way(50,8,53,9);
        way(1003);
        rel(50,8,53,9);
        rel(id:1141,1500,1501);  );
      local llb; out geom;
      """
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "vlt/now_global_llb.osm"

  # run_unittests_vlt.sh, the update_database call with init.osm and the call
  # of osm3s_query for now_bbox: { cat now.ql; echo "local (52,8,53,9); out geom;"; }.
  @id:Q0566 @old:vlt-now_bbox
  Scenario: The local statement on the current data, with a bounding box
    Given the imports have no database timestamp
    And an attic database from the file "vlt/init.osm"
    When I run the query with osm3s_query --concise
      """
      ( node(50,8,53,9);
        way(50,8,53,9);
        way(1003);
        rel(50,8,53,9);
        rel(id:1141,1500,1501);  );
      local (52,8,53,9); out geom;
      """
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "vlt/now_bbox.osm"

  # run_unittests_vlt.sh, the update_database call with init.osm and the call
  # of osm3s_query for now_bbox_ll: { cat now.ql; echo "local ll(52,8,53,9); out geom;"; }.
  @id:Q0567 @old:vlt-now_bbox_ll
  Scenario: The local statement with the ll mode on the current data, with a bounding box
    Given the imports have no database timestamp
    And an attic database from the file "vlt/init.osm"
    When I run the query with osm3s_query --concise
      """
      ( node(50,8,53,9);
        way(50,8,53,9);
        way(1003);
        rel(50,8,53,9);
        rel(id:1141,1500,1501);  );
      local ll(52,8,53,9); out geom;
      """
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "vlt/now_bbox_ll.osm"

  # run_unittests_vlt.sh, the update_database call with init.osm and the call
  # of osm3s_query for now_bbox_llb: { cat now.ql; echo "local llb(52,8,53,9); out geom;"; }.
  @id:Q0568 @old:vlt-now_bbox_llb
  Scenario: The local statement with the llb mode on the current data, with a bounding box
    Given the imports have no database timestamp
    And an attic database from the file "vlt/init.osm"
    When I run the query with osm3s_query --concise
      """
      ( node(50,8,53,9);
        way(50,8,53,9);
        way(1003);
        rel(50,8,53,9);
        rel(id:1141,1500,1501);  );
      local llb(52,8,53,9); out geom;
      """
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "vlt/now_bbox_llb.osm"

  # run_unittests_vlt.sh, the update_database calls with init.osm
  # and the call of osm3s_query for delta_test: cat delta_test.ql.
  @id:Q0575 @old:vlt-delta_test
  Scenario: Statements compare the data before and after the changes with a diff query
    Given the imports have no database timestamp
    And an attic database from the file "vlt/init.osm"
    And the change from the file "vlt/diff_1.osc"
    And the change from the file "vlt/killall.osc"
    When I run the query from the file "vlt/delta_test.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "vlt/delta_test.osm"
