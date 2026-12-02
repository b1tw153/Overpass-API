# Brief 7b: `attic`

This brief is for the implementer of migration step 7b. It follows "Roles in
each pass" in `plan.md`. Read `plan.md`, `CODING.md` and brief 7a first. Brief
7a and `features/history/local-attic-statements.feature` set the pattern that
this step follows. Where this brief and `plan.md` disagree, stop and report it.

## The task

Migrate the 56 cases of the old runner `src/test-bin/run_unittests_attic.sh`,
as `migration.md`, section `attic`, lists them.

Build only what the cases need. That is two new step forms:

1. **A query file with a line in front.** The runner pipes
   `[date:"2013-07-01T09:0<n>:00Z"];` followed by `query.ql` (1020 lines) to
   `osm3s_query`. Add a form of the file query step that takes the line, for
   example
   `When I run the query from the file "attic/query.ql" with osm3s_query --concise, after the line '[date:"2013-07-01T09:01:00Z"];'`.
   It passes the line, a newline and the file, exactly as `echo` and `cat`
   write them. Choose the wording to fit the existing steps. This avoids five
   copies of `query.ql` that differ only in their first line.
2. **The clone.** The runner runs
   `osm3s_query --db-dir=./ --clone="clone/"` with no other option. Add
   `When I clone the database with osm3s_query`, which runs that command into a
   new directory of the scenario, records the run like a query, so that
   "the query completes", "standard output is empty" and "standard error is
   empty" apply, and makes the clone the database of the later steps. Add the
   same as a `Given` for the scenarios that query the clone. As a `Given` it
   must complete with an empty standard error once remarks are removed, or the
   step fails and shows the run record, as the area step in `plan.md` does.

Document both in `plan.md`, beside the other query and database steps.

## The old cases

From reading the runner, unconfirmed. Your first task is to run the 56 old
cases on the build from a copy of the runner, and to check that they pass.

- The runner imports `osm-3s_testing/input/attic_updater/init.osm` into an
  attic database with `--keep-attic` and no `--version`. It applies
  `diff_1.osc`, `diff_2.osc` and `diff_3.osc` with `--keep-attic`, and runs
  its queries with `--concise` between them, as `migration.md` lists.
- Queries come in three forms: `cat query.ql` alone, the date line followed by
  `query.ql`, and a file on standard input, such as `<diff_0902.ql`.
- All 112 expected `.out` and `.err` files are in
  `osm-3s_testing/expected/attic_updater/`. Every `.err` file is empty, and so
  is `clone.out`. The `.out` files total 27 MB.

## Scenarios

One scenario for each old case, 56 in all, with IDs from `Q0576` in the order
of the runner. The `@old` tags are `@old:attic-<case>`, such as
`@old:attic-init_query_0901`.

- Each scenario starts with `Given the imports have no database timestamp`, the
  attic database from the file `init.osm`, and the changes that the runner has
  applied before the case, in order, as `Given` steps.
- The query runs as the runner runs it, with `--concise`. The checks are "the
  query completes", "standard error is empty" and the XML result from the file.
  The case `clone` checks "the query completes", "standard output is empty" and
  "standard error is empty".
- The scenarios on the clone apply all three changes, clone the database with
  the `Given` step, and run their query.
- Group the scenarios into feature files by the state of the database, as
  `migration.md` does, in `features/history/` and, for the clone and the
  queries on it, `features/invocation/`. Choose the file names.
- Each feature file has an `attic/` directory beside it with the files it uses.
  Files are copied unchanged from `osm-3s_testing/`, except the expected
  results, where `generator="Overpass API"` becomes
  `generator="Overpass API {build}"`, as `plan.md` describes. Each case keeps
  its own expected file, even where two are identical, as `plan.md` decides.
  Show with a script that each copy differs from the old file only there.
- Titles are unique and say what each case shows. A comment above each
  scenario names the runner lines it translates.

Measure how long the 56 scenarios take, and report it. Each scenario builds
its own database, where the old runner builds one.

Update `migration.md`, section `attic`, where it differs from what you build.

## Acceptance criteria

1. `uv run pytest --bin-dir=<install>` collects and passes 631 scenarios: the
   575 from earlier steps and the 56 of this step.
2. `uv run ruff check`, `uv run mypy` and `uv run ruff format` pass.
3. Nothing in `src/` or `osm-3s_testing/` changed.
4. No scenario without an old case, and no unit tests.
5. The proof below is in your report.

## The proof

1. Run the 56 old cases on the build from a copy of the runner, and show that
   they pass.
2. Run the full suite and show that it passes, with the time.
3. Break a sample of cases, in the old copy and in the scenario: change one
   value in the expected file of one case of each query kind (query, dated
   query, timeline, diff, adiff, changed, changed_fwd, a query on the clone),
   and show that it fails. Report the message for one of them.
4. Show that the step with the line in front passes exactly the bytes the
   runner pipes, for example by comparing with the runner's input in a one-off
   script.
5. Show that the clone step fails clearly when the clone fails, for example
   with a target directory that cannot be written.
6. Show the script that compares the copied files with the old ones, and its
   output.
7. Say where the new cases are stricter or looser than the old ones. Check
   each claim against the comparison code in `tests/query/lib/` and the old
   runner.

Report what you ran and what it printed. Label anything you only read as
unconfirmed. Keep the report short.

## Files in scope

- `tests/query/steps/` and `tests/query/lib/`, only for the two steps
- `tests/query/plan.md`, the step descriptions
- `tests/query/migration.md`, section `attic`
- the new feature files and their `attic/` directories

## Stop and report

Stop and report instead of deciding if:

- a case needs something this brief or `plan.md` does not describe;
- the old behavior on the build differs from what this brief says;
- the comparison rejects an expected file, for example an element or attribute
  that the parser does not accept;
- an earlier scenario fails after the change;
- the 56 scenarios take more than ten minutes.

Do not commit. The main session commits. You cannot ask the user anything.
