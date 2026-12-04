Feature: Queries on an attic database after the import
  The scenarios import the file attic/init.osm into an attic database and run
  the query files at the current time and at past dates, timeline, diff and
  adiff queries. The same query file query.overpassql runs with a date setting
  in front of it, as the old runner pipes it. The scenarios import without a
  database timestamp, as the old runner does. Each scenario builds its own
  database, where the old runner builds one for all cases.

  # run_unittests_attic.sh, the update_database call with init.osm and the call
  # of osm3s_query for init_query: cat $INPUTDIR/query.ql.
  @id:Q0576 @old:attic-init_query
  Scenario: The query file query.overpassql at the current time, after the import
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/init_query.osm"

  # run_unittests_attic.sh, the update_database call with init.osm and the call
  # of osm3s_query for init_query_0901: { echo '[date:"2013-07-01T09:01:00Z"];';
  # cat $INPUTDIR/query.ql; }.
  @id:Q0577 @old:attic-init_query_0901
  Scenario: The query file query.overpassql at 09:01, after the import
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:01:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/init_query_0901.osm"

  # run_unittests_attic.sh, the update_database call with init.osm and the call
  # of osm3s_query for init_query_0902: { echo '[date:"2013-07-01T09:02:00Z"];';
  # cat $INPUTDIR/query.ql; }.
  @id:Q0578 @old:attic-init_query_0902
  Scenario: The query file query.overpassql at 09:02, after the import
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:02:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/init_query_0902.osm"

  # run_unittests_attic.sh, the update_database call with init.osm and the call
  # of osm3s_query for init_query_0903: { echo '[date:"2013-07-01T09:03:00Z"];';
  # cat $INPUTDIR/query.ql; }.
  @id:Q0579 @old:attic-init_query_0903
  Scenario: The query file query.overpassql at 09:03, after the import
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:03:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/init_query_0903.osm"

  # run_unittests_attic.sh, the update_database call with init.osm and the call
  # of osm3s_query for init_query_0904: { echo '[date:"2013-07-01T09:04:00Z"];';
  # cat $INPUTDIR/query.ql; }.
  @id:Q0580 @old:attic-init_query_0904
  Scenario: The query file query.overpassql at 09:04, after the import
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:04:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/init_query_0904.osm"

  # run_unittests_attic.sh, the update_database call with init.osm and the call
  # of osm3s_query for init_query_0905: { echo '[date:"2013-07-01T09:05:00Z"];';
  # cat $INPUTDIR/query.ql; }.
  @id:Q0581 @old:attic-init_query_0905
  Scenario: The query file query.overpassql at 09:05, after the import
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    When I run the query from the file "attic/query.overpassql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:05:00Z"];'
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/init_query_0905.osm"

  # run_unittests_attic.sh, the update_database call with init.osm and the call
  # of osm3s_query for init_query_timeline: cat $INPUTDIR/timeline.ql.
  @id:Q0582 @old:attic-init_query_timeline
  Scenario: The timeline of many elements, after the import
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    When I run the query from the file "attic/timeline.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/init_query_timeline.osm"

  # run_unittests_attic.sh, the update_database call with init.osm and the call
  # of osm3s_query for init_diff_0902: $INPUTDIR/diff_0902.ql on standard input.
  @id:Q0583 @old:attic-init_diff_0902
  Scenario: The difference between 09:02 and the current time, after the import
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    When I run the query from the file "attic/diff_0902.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/init_diff_0902.osm"

  # run_unittests_attic.sh, the update_database call with init.osm and the call
  # of osm3s_query for init_adiff_0902: $INPUTDIR/adiff_0902.ql on standard
  # input.
  @id:Q0584 @old:attic-init_adiff_0902
  Scenario: The augmented difference between 09:02 and the current time, after the import
    Given the imports have no database timestamp
    And an attic database from the file "attic/init.osm"
    When I run the query from the file "attic/adiff_0902.overpassql" with osm3s_query --concise
    Then the query completes
    And standard error is empty
    And the XML result is the same as the file "attic/init_adiff_0902.osm"
