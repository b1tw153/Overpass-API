Feature: Queries on an attic database after the first change
  The scenarios import attic/init.osm and apply attic/diff_1.osc. They run the
  same queries as the scenarios after the import, and one more with a time span.
  Past dates must still give the data of that time.
  The scenarios import without a database timestamp, as the old runner
  does. Each scenario builds its own database, where the old runner builds
  one for all cases.

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc
  # and the call of osm3s_query for diff_1_query: cat $INPUTDIR/query.ql.
  @id:Q0585 @old:attic-diff_1_query
  Scenario: The query file query.overpassql at the current time, after the first change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_1_query.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc
  # and the call of osm3s_query for diff_1_query_0901: { echo
  # '[date:"2013-07-01T09:01:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0586 @old:attic-diff_1_query_0901
  Scenario: The query file query.overpassql at 09:01, after the first change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:01:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_1_query_0901.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc
  # and the call of osm3s_query for diff_1_query_0902: { echo
  # '[date:"2013-07-01T09:02:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0587 @old:attic-diff_1_query_0902
  Scenario: The query file query.overpassql at 09:02, after the first change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:02:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_1_query_0902.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc
  # and the call of osm3s_query for diff_1_query_0903: { echo
  # '[date:"2013-07-01T09:03:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0588 @old:attic-diff_1_query_0903
  Scenario: The query file query.overpassql at 09:03, after the first change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:03:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_1_query_0903.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc
  # and the call of osm3s_query for diff_1_query_0904: { echo
  # '[date:"2013-07-01T09:04:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0589 @old:attic-diff_1_query_0904
  Scenario: The query file query.overpassql at 09:04, after the first change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:04:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_1_query_0904.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc
  # and the call of osm3s_query for diff_1_query_0905: { echo
  # '[date:"2013-07-01T09:05:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0590 @old:attic-diff_1_query_0905
  Scenario: The query file query.overpassql at 09:05, after the first change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:05:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_1_query_0905.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc
  # and the call of osm3s_query for diff_1_query_timeline: cat
  # $INPUTDIR/timeline.ql.
  @id:Q0591 @old:attic-diff_1_query_timeline
  Scenario: The timeline of many elements, after the first change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    When I run the query from the file "attic/timeline.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_1_query_timeline.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc
  # and the call of osm3s_query for diff_1_diff_0902: $INPUTDIR/diff_0902.ql on
  # standard input.
  @id:Q0592 @old:attic-diff_1_diff_0902
  Scenario: The difference between 09:02 and the current time, after the first change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    When I run the query from the file "attic/diff_0902.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_1_diff_0902.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc
  # and the call of osm3s_query for diff_1_adiff_0902: $INPUTDIR/adiff_0902.ql
  # on standard input.
  @id:Q0593 @old:attic-diff_1_adiff_0902
  Scenario: The augmented difference between 09:02 and the current time, after the first change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    When I run the query from the file "attic/adiff_0902.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_1_adiff_0902.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc
  # and the call of osm3s_query for diff_1_adiff_0902_03:
  # $INPUTDIR/adiff_0902_03.ql on standard input.
  @id:Q0594 @old:attic-diff_1_adiff_0902_03
  Scenario: The augmented difference between 09:02 and 09:03, after the first change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    When I run the query from the file "attic/adiff_0902_03.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_1_adiff_0902_03.osm"
