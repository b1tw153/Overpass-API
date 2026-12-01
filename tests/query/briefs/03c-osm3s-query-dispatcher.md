# Brief 3c: `osm3s_query` without `--db-dir`

This brief is for the implementer of migration step 3c. It follows "Roles in
each pass" in `plan.md`. Read `plan.md` and `CODING.md` first, and the earlier
briefs in `briefs/` for what the earlier steps built. Where this brief and
`plan.md` disagree, stop and report it.

## The task

Migrate the two cases of the old runner
`src/test-bin/run_testsuite_osm3s_query.sh` that run `osm3s_query` without
`--db-dir`: 1 and 18. They are the last of group 3 of "Proposed order" in
`migration.md`. Build only what they need: the start and stop of a dispatcher
for a scenario, and the form of the `When` step that runs `osm3s_query` without
`--db-dir`.

## The old cases

Everything below comes from reading. None of it has been run in this step.
Your first task is to run the two old cases on the build and check it.

From the runner, lines 148 and 170 to 175:

- **Case 1** runs `osm3s_query` with no argument, before any dispatcher runs.
  The query is that of case 3. The expected standard output is empty. The
  expected standard error, after `normalize_stderr`, is
  `runtime error: The dispatcher (i.e. the database management system) is turned off.`
- **Case 18** starts `dispatcher --osm-base --db-dir=input/update_database/` in
  the background, waits one second, removes `transactions.log` from the
  database directory, runs `osm3s_query` with no argument and the query of case
  3, prints `transactions.log` to the runner's own output, and stops the
  dispatcher with `dispatcher --terminate`. The expected standard output is node
  1, as in case 3. The expected standard error after `normalize_stderr` is
  empty. `transactions.log` is printed, not compared.

From `src/template_db/dispatcher_client.cc`, lines 36 to 84,
`src/template_db/dispatcher.cc`, line 485, and
`src/overpass_api/core/settings.cc`, lines 104 and 163:

- The dispatcher creates the shared memory object `/osm3s_osm_base` and fails to
  start if it exists. Its name is the same for every database on the machine.
- Without the environment variable `OVERPASS_DB_DIR`, the client finds the
  dispatcher through that shared memory object.

Unconfirmed: the exit status of case 1.

## Design

The user decided the design and the wordings below.

**As the old runner does.** The runs use no `OVERPASS_DB_DIR` and no other
isolation. The suite's main use is CI, where no other dispatcher runs. If the
dispatcher does not start, for example because another `osm_base` dispatcher
holds `/osm3s_osm_base`, the scenario is an error in its setup at once, as
`plan.md` "Time and output limits" says. Do not build a guard against another
dispatcher.

The plan's earlier note that dispatcher socket paths must be short may apply to
the database directory. If the dispatcher fails because the path is too long,
stop and report.

**Steps.**

```gherkin
Given a dispatcher for the database
When I run the query with osm3s_query through the dispatcher
```

- `Given a dispatcher for the database` starts
  `dispatcher --osm-base --db-dir=<database>` and waits until it accepts
  clients. The scenario stops it at its end with `dispatcher --terminate`, as
  the old runner does, also when the scenario fails.
  Start and stop have fixed time limits in the code, as `plan.md` "Time and
  output limits" says. A dispatcher that does not start or stop in time is an
  error in the setup of the scenario, not a failed test.
- `When I run the query with osm3s_query through the dispatcher` runs
  `osm3s_query` without `--db-dir`. Case 18 has the dispatcher step before it.
  Case 1 has none, so the dispatcher is turned off.
- Case 1 keeps the database step, as the old runner has a database at that
  point.

## The scenarios

Scenario IDs continue after step 3b, in the order of the cases. Both go in
`features/invocation/osm3s-query.feature`.

- Case 1: the generator step, the `When` step through the dispatcher, then the
  outcome step that the run supports, `And standard error is` with the one
  line, and a check that standard output is empty.
- Case 18: the generator step, the dispatcher step, the `When` step, then
  `Then the query completes`, `And standard error is empty` and the XML result
  of case 3.

## Acceptance criteria

1. `uv run pytest --bin-dir=<install>` collects and passes all scenarios: those
   of the earlier steps and the 2 of this step.
2. `uv run ruff check`, `uv run mypy` and `uv run ruff format` pass.
3. Nothing in `src/test-bin/` or `osm-3s_testing/` changed.
4. No scenario without an old case, and no unit tests.
5. No dispatcher process and no shared memory object of the suite is left over
   after the run, also after a failed scenario.
6. The proof below is in your report.

## The proof

1. Run the two old cases on the build, as the runner does, and show that they
   pass. Report the exit status of case 1.
2. Run the new scenarios and show that they pass.
3. Break each case in the old copy and in the scenario: change the node ID in
   case 18 and the error text in case 1. Show that both fail.
4. Show that case 18 really goes through the dispatcher: for example, that it
   fails when the dispatcher step is removed.
5. Show that no dispatcher is left running after a scenario that fails.
6. Say where the new cases are stricter or looser than the old ones.

Report what you ran and what it printed. Label anything you only read as
unconfirmed.

## Files in scope

- `tests/query/features/invocation/osm3s-query.feature`
- `tests/query/steps/`, `tests/query/lib/` and `tests/query/conftest.py`, for
  the dispatcher and the step

## Out of scope

- The interpreter and the area dispatcher.
- Any other old case.
- Changes to the existing scenarios, to `plan.md` and to `migration.md`.
  Report what should change.

## Stop and report

Stop and report instead of deciding if:

- a case needs something this brief or `plan.md` does not describe;
- the old behavior on the build differs from what this brief says;
- a step wording here does not work in pytest-bdd as written.

Do not commit. The main session commits.
