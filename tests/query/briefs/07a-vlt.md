# Brief 7a: `vlt`

This brief is for the implementer of migration step 7a. It follows "Roles in
each pass" in `plan.md`. Read `plan.md`, `CODING.md` and brief 4 first. Brief
4 set the pattern for scenarios that read their data, query and expected
result from files. Where this brief and `plan.md` disagree, stop and report it.

## The task

Migrate the 13 cases of the old runner `src/test-bin/run_unittests_vlt.sh`, as
`migration.md`, section `vlt`, lists them. Group 7 of "Proposed order" is split
into step 7a, `vlt`, and step 7b, `attic`, which gets its own brief.

Build only what the cases need. That is two new step forms, each the file form
of a step that exists:

1. `When I run the query from the file "<name>" with osm3s_query`, with the
   same optional `--verbose`, `--concise` or `--quiet` as the docstring form.
   It sits beside the docstring form and the dispatcher file form in
   `steps/query.py`, and reads the file with `read_scenario_file`.
2. `Given the change from the file "<name>"` and the same as a `When`, beside
   the change steps in `steps/database.py`.

Document both in `plan.md`, where the docstring forms are described.

## The old cases

From reading the runner, unconfirmed. Your first task is to run the 13 old
cases on the build from a copy of the runner, and to check that they pass.

1. The runner imports `osm-3s_testing/input/vlt_model/init.osm` into an attic
   database with `--keep-attic` and no `--version`.
2. It runs six queries with `osm3s_query --concise --db-dir`. Each is the text
   of `now.ql` followed by one line, as `{ cat now.ql; echo "<line>"; }` writes
   it. The lines are `local; out geom;`, `local ll; out geom;`,
   `local llb; out geom;`, `local (52,8,53,9); out geom;`,
   `local ll(52,8,53,9); out geom;` and `local llb(52,8,53,9); out geom;`.
3. It applies `diff_1.osc` and then `killall.osc`, each with `--keep-attic`.
4. It runs the same six queries with the line `[date:"2018-02-01T00:01:00Z"];`
   in front of `now.ql`. It deletes each attic output that equals the matching
   `now` output. An attic output that differs is then compared with an
   expected file that does not exist, and fails.
5. It runs `delta_test.ql` alone.
6. It compares each `.err` file after removing remarks. All expected `.err`
   files are empty. It compares each `.out` file after removing the version
   from the generator attribute.

## Scenarios

One scenario for each old case, 13 in all, with IDs from `Q0563` in the order
of the runner: the six `now` cases, the six `attic` cases, then `delta_test`.
The `@old` tags are `@old:vlt-<case>`, such as `@old:vlt-now_global`. Check
the tag form against `plan.md` and earlier scenarios.

- Every scenario starts with `Given the imports have no database timestamp`
  and the attic database from the file `init.osm`.
- **`now_*`:** the query is a docstring that holds exactly the text the runner
  pipes in: `now.ql` and the extra line. It runs with `--concise`. The checks
  are "the query completes", "standard error is empty" and
  `Then the XML result is the file "vlt/now_<variant>.osm"`.
- **`attic_*`:** apply both changes from their files, in the runner's order,
  then run the dated query and check it against the same file as the matching
  `now` scenario. The old runner compared the attic output with the actual
  `now` output of the same run. When the `now` case passes, this is the same
  check. Say so in the feature description.
- **`delta_test`:** apply both changes, then run the query from the file
  `vlt/delta_test.ql` with `--concise`, and check against
  `vlt/delta_test.osm`.
- The `now` and `delta_test` scenarios go in
  `features/derived/local-statements.feature`. The attic scenarios go in a
  new `features/history/local-attic-statements.feature`. If the content of
  `delta_test` fits another name better, choose it and say why. Each feature
  file has a `vlt/` directory beside it with the files it uses.
- Files are copied unchanged from `osm-3s_testing/`, except the expected
  results: `generator="Overpass API"` becomes `generator="Overpass API
  {build}"`, as `plan.md` describes. `osm_base=""` stays, because the runner
  passes no version. Show with a script that each copy differs from the old
  file only there.
- Titles are unique and say what each case shows. A comment above each
  scenario names the runner lines it translates.

Update `migration.md`, section `vlt`: each case is its own scenario, and the
attic scenarios check against the `now` files.

## Acceptance criteria

1. `uv run pytest --bin-dir=<install>` collects and passes 575 scenarios: the
   562 from earlier steps and the 13 of this step.
2. `uv run ruff check`, `uv run mypy` and `uv run ruff format` pass.
3. Nothing in `src/` or `osm-3s_testing/` changed.
4. No scenario without an old case, and no unit tests.
5. The proof below is in your report.

## The proof

1. Run the 13 old cases on the build from a copy of the runner, and show that
   they pass.
2. Run the full suite and show that it passes.
3. Break each case, in the old copy and in the scenario: change one value in
   the expected file of each `now` case and of `delta_test`, and show that the
   cases that use it fail. Report the message for one of them.
4. Show that the new file steps fail clearly for a missing file.
5. Show the script that compares the copied files with the old ones, and its
   output.
6. Say where the new cases are stricter or looser than the old ones. Check
   each claim against the comparison code in `tests/query/lib/` and the old
   runner.

Report what you ran and what it printed. Label anything you only read as
unconfirmed. Keep the report short.

## Files in scope

- `tests/query/steps/query.py` and `tests/query/steps/database.py`, and
  `lib/` only where a step needs it
- `tests/query/plan.md`, the step descriptions
- `tests/query/migration.md`, section `vlt`
- the two feature files and their `vlt/` directories

## Stop and report

Stop and report instead of deciding if:

- a case needs something this brief or `plan.md` does not describe;
- the old behavior on the build differs from what this brief says;
- the comparison rejects an expected file, for example a derived element or
  geometry that the parser does not accept;
- an earlier scenario fails after the change.

Do not commit. The main session commits. You cannot ask the user anything.
