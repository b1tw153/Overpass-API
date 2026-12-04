Feature: Queries on an attic database after the second change
  The scenarios import attic/init.osm and apply attic/diff_1.osc and
  attic/diff_2.osc, in this order. They run the same queries as the scenarios
  after the first change.
  The scenarios import without a database timestamp, as the old runner
  does. Each scenario builds its own database, where the old runner builds
  one for all cases.

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc and the call of osm3s_query for diff_2_query: cat
  # $INPUTDIR/query.ql.
  @id:Q0595 @old:attic-diff_2_query
  Scenario: The query file query.overpassql at the current time, after the second change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_2_query.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc and the call of osm3s_query for diff_2_query_0901: { echo
  # '[date:"2013-07-01T09:01:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0596 @old:attic-diff_2_query_0901
  Scenario: The query file query.overpassql at 09:01, after the second change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:01:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_2_query_0901.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc and the call of osm3s_query for diff_2_query_0902: { echo
  # '[date:"2013-07-01T09:02:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0597 @old:attic-diff_2_query_0902
  Scenario: The query file query.overpassql at 09:02, after the second change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:02:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_2_query_0902.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc and the call of osm3s_query for diff_2_query_0903: { echo
  # '[date:"2013-07-01T09:03:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0598 @old:attic-diff_2_query_0903
  Scenario: The query file query.overpassql at 09:03, after the second change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:03:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_2_query_0903.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc and the call of osm3s_query for diff_2_query_0904: { echo
  # '[date:"2013-07-01T09:04:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0599 @old:attic-diff_2_query_0904
  Scenario: The query file query.overpassql at 09:04, after the second change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:04:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_2_query_0904.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc and the call of osm3s_query for diff_2_query_0905: { echo
  # '[date:"2013-07-01T09:05:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0600 @old:attic-diff_2_query_0905
  Scenario: The query file query.overpassql at 09:05, after the second change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:05:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_2_query_0905.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc and the call of osm3s_query for diff_2_query_timeline: cat
  # $INPUTDIR/timeline.ql.
  @id:Q0601 @old:attic-diff_2_query_timeline
  Scenario: The timeline of many elements, after the second change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    When I run the query from the file "attic/timeline.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_2_query_timeline.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc and the call of osm3s_query for diff_2_diff_0902:
  # $INPUTDIR/diff_0902.ql on standard input.
  @id:Q0602 @old:attic-diff_2_diff_0902
  Scenario: The difference between 09:02 and the current time, after the second change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    When I run the query from the file "attic/diff_0902.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_2_diff_0902.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc and the call of osm3s_query for diff_2_adiff_0902:
  # $INPUTDIR/adiff_0902.ql on standard input.
  @id:Q0603 @old:attic-diff_2_adiff_0902
  Scenario: The augmented difference between 09:02 and the current time, after the second change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    When I run the query from the file "attic/adiff_0902.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_2_adiff_0902.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc and the call of osm3s_query for diff_2_adiff_0902_03:
  # $INPUTDIR/adiff_0902_03.ql on standard input.
  @id:Q0604 @old:attic-diff_2_adiff_0902_03
  Scenario: The augmented difference between 09:02 and 09:03, after the second change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    When I run the query from the file "attic/adiff_0902_03.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_2_adiff_0902_03.osm"
