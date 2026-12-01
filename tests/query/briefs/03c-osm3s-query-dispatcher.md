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

From `src/template_db/dispatcher_client.cc`, lines 36 to 84, and
`src/overpass_api/core/settings.cc`, lines 104 and 163:

- Without `OVERPASS_DB_DIR`, the client finds the dispatcher through the shared
  memory object `/osm3s_osm_base`. Its name is the same for every database on
  the machine. So without more, a scenario would reach any `osm_base`
  dispatcher running on the machine, including a real one, and two dispatchers
  could not run at once.
- With the environment variable `OVERPASS_DB_DIR`, the client skips the shared
  memory and opens the socket `osm3s_osm_base` in that directory, or in
  `OVERPASS_SOCKET_DIR` if that is set.

Unconfirmed: whether the dispatcher itself needs the shared memory object,
whether a second dispatcher fails while one runs, what case 1 writes when
`OVERPASS_DB_DIR` names a directory where no dispatcher runs, and the exit
status of case 1.

## Design

<!-- The wordings and the isolation below are pending with the user. The main
session updates this section before the implementer starts. -->

**Isolation.** Every run through a dispatcher sets `OVERPASS_DB_DIR` to the
scenario's database directory, so that the scenario reaches only its own
dispatcher. The old case does not set it. The query still goes through the
dispatcher, which is what case 18 tests. Investigate first, and stop and report
if:

- case 1 with `OVERPASS_DB_DIR` gives a different error from the old expected
  one, or
- the dispatcher cannot start while another `osm_base` dispatcher runs on the
  machine.

The plan's earlier note that dispatcher socket paths must be short applies.
Use a short directory under `/tmp` for the socket if the database path is too
long, through `OVERPASS_SOCKET_DIR`.

**Steps.**

```gherkin
Given a dispatcher for the database
When I run the query with osm3s_query through the dispatcher
```

- `Given a dispatcher for the database` starts
  `dispatcher --osm-base --db-dir=<database>` and waits until it accepts
  clients. The scenario stops it at its end, also when the scenario fails.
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
