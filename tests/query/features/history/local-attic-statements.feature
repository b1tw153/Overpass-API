Feature: Local statements on attic data
  The local statement gives the same result for a past date as it gave on the
  current data before the data changed. The scenarios translate the six attic
  cases of the old runner run_unittests_vlt.sh. Each scenario imports the file
  vlt/init.osm into an attic database and applies the changes vlt/diff_1.osc
  and vlt/killall.osc in this order. The changes delete and move elements. The
  query then runs with the date 2018-02-01T00:01:00Z, which lies before the
  changes, in front of the text of now.ql and a line with a local statement.
  The scenarios import without a database timestamp, as the old runner does.

  The old runner compared each attic output with the actual output of the
  matching now case from the same run. The scenarios compare it with the
  expected file of the now case, which the scenarios of
  derived/local-statements.feature also check. When the now case passes, the
  two checks are the same. The files in vlt/ are copies of the files of the now
  scenarios.

  # run_unittests_vlt.sh, the update_database calls with diff_1.osc and
  # killall.osc and the call of osm3s_query for attic_global:
  # { echo '[date:"2018-02-01T00:01:00Z"];'; cat now.ql; echo "local; out geom;"; }.
  @id:Q0569 @old:vlt-attic_global
  Scenario: The local statement at a past date, without bounds, gives the result before the changes
    Given the imports have no database timestamp
    And an attic database from the file "vlt/init.osm"
    And the change from the file "vlt/diff_1.osc"
    And the change from the file "vlt/killall.osc"
    When I run the query with osm3s_query --concise
      """
      [date:"2018-02-01T00:01:00Z"];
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

  # run_unittests_vlt.sh, the update_database calls with diff_1.osc and
  # killall.osc and the call of osm3s_query for attic_global_ll:
  # { echo '[date:"2018-02-01T00:01:00Z"];'; cat now.ql; echo "local ll; out geom;"; }.
  @id:Q0570 @old:vlt-attic_global_ll
  Scenario: The local statement with the ll mode at a past date, without bounds, gives the result before the changes
    Given the imports have no database timestamp
    And an attic database from the file "vlt/init.osm"
    And the change from the file "vlt/diff_1.osc"
    And the change from the file "vlt/killall.osc"
    When I run the query with osm3s_query --concise
      """
      [date:"2018-02-01T00:01:00Z"];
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

  # run_unittests_vlt.sh, the update_database calls with diff_1.osc and
  # killall.osc and the call of osm3s_query for attic_global_llb:
  # { echo '[date:"2018-02-01T00:01:00Z"];'; cat now.ql; echo "local llb; out geom;"; }.
  @id:Q0571 @old:vlt-attic_global_llb
  Scenario: The local statement with the llb mode at a past date, without bounds, gives the result before the changes
    Given the imports have no database timestamp
    And an attic database from the file "vlt/init.osm"
    And the change from the file "vlt/diff_1.osc"
    And the change from the file "vlt/killall.osc"
    When I run the query with osm3s_query --concise
      """
      [date:"2018-02-01T00:01:00Z"];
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

  # run_unittests_vlt.sh, the update_database calls with diff_1.osc and
  # killall.osc and the call of osm3s_query for attic_bbox:
  # { echo '[date:"2018-02-01T00:01:00Z"];'; cat now.ql; echo "local (52,8,53,9); out geom;"; }.
  @id:Q0572 @old:vlt-attic_bbox
  Scenario: The local statement at a past date, with a bounding box, gives the result before the changes
    Given the imports have no database timestamp
    And an attic database from the file "vlt/init.osm"
    And the change from the file "vlt/diff_1.osc"
    And the change from the file "vlt/killall.osc"
    When I run the query with osm3s_query --concise
      """
      [date:"2018-02-01T00:01:00Z"];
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

  # run_unittests_vlt.sh, the update_database calls with diff_1.osc and
  # killall.osc and the call of osm3s_query for attic_bbox_ll:
  # { echo '[date:"2018-02-01T00:01:00Z"];'; cat now.ql; echo "local ll(52,8,53,9); out geom;"; }.
  @id:Q0573 @old:vlt-attic_bbox_ll
  Scenario: The local statement with the ll mode at a past date, with a bounding box, gives the result before the changes
    Given the imports have no database timestamp
    And an attic database from the file "vlt/init.osm"
    And the change from the file "vlt/diff_1.osc"
    And the change from the file "vlt/killall.osc"
    When I run the query with osm3s_query --concise
      """
      [date:"2018-02-01T00:01:00Z"];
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

  # run_unittests_vlt.sh, the update_database calls with diff_1.osc and
  # killall.osc and the call of osm3s_query for attic_bbox_llb:
  # { echo '[date:"2018-02-01T00:01:00Z"];'; cat now.ql; echo "local llb(52,8,53,9); out geom;"; }.
  @id:Q0574 @old:vlt-attic_bbox_llb
  Scenario: The local statement with the llb mode at a past date, with a bounding box, gives the result before the changes
    Given the imports have no database timestamp
    And an attic database from the file "vlt/init.osm"
    And the change from the file "vlt/diff_1.osc"
    And the change from the file "vlt/killall.osc"
    When I run the query with osm3s_query --concise
      """
      [date:"2018-02-01T00:01:00Z"];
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
