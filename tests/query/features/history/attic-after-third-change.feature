Feature: Queries on an attic database after the third change
  The scenarios import attic/init.osm and apply attic/diff_1.osc,
  attic/diff_2.osc and attic/diff_3.osc, in this order. They run the same
  queries as the scenarios after the second change, and then queries with the
  filter changed, with the date after or before the time of the filter. The
  scenarios import without a database timestamp, as the old runner does. Each
  scenario builds its own database, where the old runner builds one for all
  cases.

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for diff_3_query: cat
  # $INPUTDIR/query.ql.
  @id:Q0605 @old:attic-diff_3_query
  Scenario: The query file query.overpassql at the current time, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_3_query.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for diff_3_query_0901: {
  # echo '[date:"2013-07-01T09:01:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0606 @old:attic-diff_3_query_0901
  Scenario: The query file query.overpassql at 09:01, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:01:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_3_query_0901.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for diff_3_query_0902: {
  # echo '[date:"2013-07-01T09:02:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0607 @old:attic-diff_3_query_0902
  Scenario: The query file query.overpassql at 09:02, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:02:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_3_query_0902.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for diff_3_query_0903: {
  # echo '[date:"2013-07-01T09:03:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0608 @old:attic-diff_3_query_0903
  Scenario: The query file query.overpassql at 09:03, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:03:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_3_query_0903.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for diff_3_query_0904: {
  # echo '[date:"2013-07-01T09:04:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0609 @old:attic-diff_3_query_0904
  Scenario: The query file query.overpassql at 09:04, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:04:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_3_query_0904.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for diff_3_query_0905: {
  # echo '[date:"2013-07-01T09:05:00Z"];'; cat $INPUTDIR/query.ql; }.
  @id:Q0610 @old:attic-diff_3_query_0905
  Scenario: The query file query.overpassql at 09:05, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:05:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_3_query_0905.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for
  # diff_3_query_timeline: cat $INPUTDIR/timeline.ql.
  @id:Q0611 @old:attic-diff_3_query_timeline
  Scenario: The timeline of many elements, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/timeline.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_3_query_timeline.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for diff_3_diff_0902:
  # $INPUTDIR/diff_0902.ql on standard input.
  @id:Q0612 @old:attic-diff_3_diff_0902
  Scenario: The difference between 09:02 and the current time, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/diff_0902.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_3_diff_0902.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for diff_3_adiff_0902:
  # $INPUTDIR/adiff_0902.ql on standard input.
  @id:Q0613 @old:attic-diff_3_adiff_0902
  Scenario: The augmented difference between 09:02 and the current time, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/adiff_0902.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_3_adiff_0902.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for diff_3_adiff_0902_03:
  # $INPUTDIR/adiff_0902_03.ql on standard input.
  @id:Q0614 @old:attic-diff_3_adiff_0902_03
  Scenario: The augmented difference between 09:02 and 09:03, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/adiff_0902_03.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/diff_3_adiff_0902_03.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for changed_0902:
  # $INPUTDIR/changed_0902.ql on standard input.
  @id:Q0615 @old:attic-changed_0902
  Scenario: The elements that changed since 09:01, at the date 09:02, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/changed_0902.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/changed_0902.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for changed_0903:
  # $INPUTDIR/changed_0903.ql on standard input.
  @id:Q0616 @old:attic-changed_0903
  Scenario: The elements that changed since 09:02, at the date 09:03, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/changed_0903.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/changed_0903.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for changed_0904:
  # $INPUTDIR/changed_0904.ql on standard input.
  @id:Q0617 @old:attic-changed_0904
  Scenario: The elements that changed since 09:03, at the date 09:04, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/changed_0904.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/changed_0904.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for changed_0905:
  # $INPUTDIR/changed_0905.ql on standard input.
  @id:Q0618 @old:attic-changed_0905
  Scenario: The elements that changed since 09:04, at the date 09:04, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/changed_0905.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/changed_0905.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for changed_fwd_0902:
  # $INPUTDIR/changed_fwd_0902.ql on standard input.
  @id:Q0619 @old:attic-changed_fwd_0902
  Scenario: The elements that changed since 09:02, at the date 09:01, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/changed_fwd_0902.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/changed_fwd_0902.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for changed_fwd_0903:
  # $INPUTDIR/changed_fwd_0903.ql on standard input.
  @id:Q0620 @old:attic-changed_fwd_0903
  Scenario: The elements that changed since 09:03, at the date 09:02, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/changed_fwd_0903.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/changed_fwd_0903.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for changed_fwd_0904:
  # $INPUTDIR/changed_fwd_0904.ql on standard input.
  @id:Q0621 @old:attic-changed_fwd_0904
  Scenario: The elements that changed since 09:04, at the date 09:03, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/changed_fwd_0904.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/changed_fwd_0904.osm"

  # run_unittests_attic.sh, the update_database calls with init.osm, diff_1.osc,
  # diff_2.osc, diff_3.osc and the call of osm3s_query for changed_fwd_0905:
  # $INPUTDIR/changed_fwd_0905.ql on standard input.
  @id:Q0622 @old:attic-changed_fwd_0905
  Scenario: The elements that changed since 09:05, at the date 09:04, after the third change
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    And the change from the file "attic/diff_1.osc"
    And the change from the file "attic/diff_2.osc"
    And the change from the file "attic/diff_3.osc"
    When I run the query from the file "attic/changed_fwd_0905.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/changed_fwd_0905.osm"
