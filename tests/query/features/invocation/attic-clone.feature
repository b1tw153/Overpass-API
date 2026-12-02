Feature: Cloning an attic database
  The --clone option of osm3s_query copies the database to a new directory and
  writes nothing to standard output. The clone gives the same results as the
  database. The scenarios import attic/init.osm into an attic database, apply
  attic/diff_1.osc, attic/diff_2.osc and attic/diff_3.osc in this order, and
  clone it with osm3s_query --clone and no other option. The scenarios import
  without a database timestamp, as the old runner does.

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc and diff_3.osc and the call of osm3s_query for clone: osm3s_query
  # --db-dir=./ --clone="clone/".
  @id:Q0623 @old:attic-clone
  Scenario: Cloning the database writes nothing to standard output or standard error
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I clone the database with osm3s_query
    Then the query completes
    And standard output is empty
    And standard error is empty

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc, the call of osm3s_query --clone and the call of
  # osm3s_query for diff_clone_query: cat $INPUTDIR/query.ql.
  @id:Q0624 @old:attic-diff_clone_query
  Scenario: The query file query.overpassql at the current time, on the clone
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    And I clone the database with osm3s_query
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_clone_query.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc, the call of osm3s_query --clone and the call of
  # osm3s_query for diff_clone_query_0901: { echo
  # '[date:"2013-07-01T09:01:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0625 @old:attic-diff_clone_query_0901
  Scenario: The query file query.overpassql at 09:01, on the clone
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    And I clone the database with osm3s_query
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:01:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_clone_query_0901.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc, the call of osm3s_query --clone and the call of
  # osm3s_query for diff_clone_query_0902: { echo
  # '[date:"2013-07-01T09:02:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0626 @old:attic-diff_clone_query_0902
  Scenario: The query file query.overpassql at 09:02, on the clone
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    And I clone the database with osm3s_query
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:02:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_clone_query_0902.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc, the call of osm3s_query --clone and the call of
  # osm3s_query for diff_clone_query_0903: { echo
  # '[date:"2013-07-01T09:03:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0627 @old:attic-diff_clone_query_0903
  Scenario: The query file query.overpassql at 09:03, on the clone
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    And I clone the database with osm3s_query
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:03:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_clone_query_0903.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc, the call of osm3s_query --clone and the call of
  # osm3s_query for diff_clone_query_0904: { echo
  # '[date:"2013-07-01T09:04:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0628 @old:attic-diff_clone_query_0904
  Scenario: The query file query.overpassql at 09:04, on the clone
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    And I clone the database with osm3s_query
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:04:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_clone_query_0904.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc, the call of osm3s_query --clone and the call of
  # osm3s_query for diff_clone_query_0905: { echo
  # '[date:"2013-07-01T09:05:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0629 @old:attic-diff_clone_query_0905
  Scenario: The query file query.overpassql at 09:05, on the clone
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    And I clone the database with osm3s_query
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:05:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_clone_query_0905.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc, the call of osm3s_query --clone and the call of
  # osm3s_query for diff_clone_diff_0902: $INPUTDIR/diff_0902.ql on standard
  # input.
  @id:Q0630 @old:attic-diff_clone_diff_0902
  Scenario: The difference between 09:02 and the current time, on the clone
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    And I clone the database with osm3s_query
    When I run the query from the file "attic/diff_0902.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_clone_diff_0902.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc, the call of osm3s_query --clone and the call of
  # osm3s_query for diff_clone_adiff_0902: $INPUTDIR/adiff_0902.ql on standard
  # input.
  @id:Q0631 @old:attic-diff_clone_adiff_0902
  Scenario: The augmented difference between 09:02 and the current time, on the clone
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    And I clone the database with osm3s_query
    When I run the query from the file "attic/adiff_0902.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_clone_adiff_0902.osm"
