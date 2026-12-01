# Brief 4: `implicit_areas` and two `regressions` cases

This brief is for the implementer of migration step 4. It follows "Roles in
each pass" in `plan.md`. Read `plan.md` and `CODING.md` first, and the earlier
briefs in `briefs/` for what the earlier steps built. Where this brief and
`plan.md` disagree, stop and report it.

## The task

Migrate group 4 of "Proposed order" in `migration.md`:

- the 34 cases of the old runner `src/test-bin/run_unittests_implicit_areas.sh`;
- the cases `ql_nesting_limit` and `user_touched_relations` of the old runner
  `src/test-bin/run_testsuite_regressions.sh`. Its three CGI cases stay in the
  old suite.

Build only what they need: starting data read from a file, a query read from a
file, an expected standard error read from a file, and the tag `@issue`.

## The old cases

Everything below comes from reading the runners and the files in
`osm-3s_testing/input/` and `osm-3s_testing/expected/`. None of it has been run
in this step. Your first task is to run the 36 old cases on the build and check
it.

### `implicit_areas`

The runner:

1. creates the empty files `area_tags_local.bin` and `area_blocks.bin` in an
   empty database directory;
2. imports `input/area/init.osm` (753 lines, 66 KB) with `update_database` and
   no `--version`, so `osm_base` is empty;
3. runs each of the 34 one-line queries `input/area/<name>.ql` with
   `osm3s_query --db-dir` and no option;
4. compares `<name>.err` with `expected/area/<name>.err` after
   `normalize_stderr`, and `<name>.out` with `expected/area/<name>.out` byte
   for byte, after it removes the version and hash from the `generator`
   attribute.

All expected `.err` files hold only remarks, so every query is expected to
complete with no remaining standard error. The expected `.out` files have at
most 43 lines. `migration.md`, section `implicit_areas`, lists the 34 queries.

It is unconfirmed whether the queries need the two empty area files. Run the
old cases with and without them. If they need them, add a step
`And an empty area database` after the database step, which creates the two
empty files as the runner does. If they do not, leave the step out and report
it.

### `regressions`

The runner runs `osm3s_query` under `timeout 60` and `ulimit -f 10240`, which
match the suite's default limits.

- **`ql_nesting_limit`**, issue #807. There is no `init.osm`, so the runner
  builds no database and runs `osm3s_query` with no `--db-dir` and no
  dispatcher. The query `stdin.log` is one line of 3081 bytes. The expected
  standard output is empty. The expected standard error has 1031 lines: one
  remark and 1030 parse errors, 513 `Unknown type ")"`, 513
  `An empty query is not allowed`, 3 `Nesting of statements is limited to 1023
  levels` and 1 `';' expected - '(' found.`, all on line 1.
- **`user_touched_relations`**. The runner imports `init.osm`, 12 lines, with
  the arguments from `import.args`, which are `--keep-attic`, and with
  `--version=mock-up-init`. It runs the 6-line `stdin.log` with
  `osm3s_query --db-dir`. The expected standard output is two `count`
  elements. There is no expected `stderr.log`, so the runner deletes standard
  error and does not compare it.

## Sections of `plan.md` that apply

- "Test data", for data read from a file.
- "Running queries" and "Output", for the file forms.
- "Tags and markers", for `@issue`.
- "Standard error", "Outcome", "Comparison by meaning" and "Header fields".
- "Migration from the old suite", including the paragraph on large files.

## What to build

The file forms follow the step `Then the XML result is the file "<name>"` from
step 2. A path is relative to the directory of the feature file and must stay
inside `features/`. Share the code that resolves and reads the file.

1. **Starting data from a file.**
   `Given a base database from the file "<name>"`, and the same for `meta` and
   `attic` as the docstring form allows. The file is imported exactly as a
   docstring would be, including the check of the element order.
2. **A query from a file.**
   `When I run the query from the file "<name>" with osm3s_query`, and the same
   for every existing form of the `When` step that the cases need. Here that is
   only the form through the dispatcher:
   `When I run the query from the file "<name>" with osm3s_query through the dispatcher`.
   Build only that form. The file is passed unchanged as standard input.
3. **An expected standard error from a file.**
   `Then standard error is the file "<name>"`. The file holds the expected
   standard error as the old suite has it, remarks included. The step
   normalizes both sides with `normalize_stderr`, as the old runner does.
4. **The tag `@issue:<number>`.** Allow it, zero or more times per scenario,
   as data, as "Tags and markers" says. `ql_nesting_limit` carries
   `@issue:807`.
5. **The empty area database**, only if the implicit area queries need it.

If a case seems to need more, stop and report.

## The scenarios

Scenario IDs continue from `Q0064`: first the 34 `implicit_areas` cases in the
order of `migration.md`, then `ql_nesting_limit`, then
`user_touched_relations`. The `@old` tags are
`@old:implicit_areas-<name>` and `@old:regressions-<name>`.

| Cases | File |
| - | - |
| `area_bbox`, `area_tag` | `features/areas/area-query.feature` |
| `is_in_*` (10 cases) | `features/areas/is-in.feature` |
| `pivot_*` (4 cases) | `features/areas/pivot.feature` |
| `way_*` (18 cases) | `features/areas/area-filter.feature` |
| `ql_nesting_limit` | `features/syntax/parse-errors.feature` |
| `user_touched_relations` | `features/filters/user-touched.feature` |

Files beside the feature files:

- `features/areas/implicit-areas.osm`: a copy of `input/area/init.osm`, used
  by all 34 area scenarios.
- `features/syntax/nesting-limit.ql` and `features/syntax/nesting-limit.err`:
  copies of the query and the expected standard error of `ql_nesting_limit`.

All other queries, data and expected results go into docstrings:

- Each `implicit_areas` scenario: the database from the file, the empty area
  database if needed, the query in a docstring, `Then the query completes`,
  `And standard error is empty` and `And the XML result is`.
- `ql_nesting_limit`: no database step, the query from the file through the
  dispatcher, `Then the query fails statically`, `And standard error is the
  file "nesting-limit.err"`. Check that the rule for a static failure covers
  the empty standard output that the old case compares.
- `user_touched_relations`: `Given an attic database with` the 12 lines of
  `init.osm`, the query in a docstring, `Then the query completes` and
  `And the XML result is`. No standard error step, because the old case does
  not compare standard error.

As before:

- Copy every query, data file and expected result with a script, not by hand.
- Change the expected results only as "Expected results copied from the old
  suite" in `migration.md` says. The `implicit_areas` results have an empty
  `osm_base`, which becomes `mock-up-init`.
- Write the titles and the feature descriptions yourself. Titles must be unique
  within each file.

## Acceptance criteria

1. `uv run pytest --bin-dir=<install>` collects and passes 99 scenarios: the 63
   from earlier steps and the 36 of this step.
2. `uv run ruff check`, `uv run mypy` and `uv run ruff format` pass.
3. Nothing in `src/test-bin/` or `osm-3s_testing/` changed.
4. No scenario without an old case, and no unit tests.
5. The proof below is in your report.

## The proof

1. Run the 36 old cases on the build from copies of the two runners in a
   scratch directory. Show that they pass and that the facts in "The old cases"
   hold. Report any difference before you go on.
2. Run the new scenarios and show that they pass.
3. Break each case, in the old copy and in the scenario, and show that both
   fail. For a case with a result, change one element ID or a count. For
   `ql_nesting_limit`, change one line of the expected standard error file.
4. Show that each new file step fails with a clear message for a missing file.
5. Show by script that every copied file equals its old file, apart from the
   documented changes.
6. Say where the new cases are stricter or looser than the old ones.

Report what you ran and what it printed. Label anything you only read as
unconfirmed.

## Files in scope

- `tests/query/features/areas/`, `tests/query/features/syntax/`,
  `tests/query/features/filters/user-touched.feature`
- `tests/query/steps/`, `tests/query/lib/` and `tests/query/conftest.py`

## Out of scope

- Any other old case, including the three CGI cases of `regressions`.
- Areas built from rules. That is the `areas` runner, a later group.
- Changes to earlier scenarios, to `plan.md` and to `migration.md`. Report what
  should change.

## Stop and report

Stop and report instead of deciding if:

- a case needs something this brief or `plan.md` does not describe;
- the old behavior on the build differs from what this brief says;
- a step wording here does not work in pytest-bdd as written.

Do not commit. The main session commits. You cannot ask the user anything.

## Change after the first run

The first run showed that 30 `implicit_areas` scenarios wrote an `areas`
attribute that the old expected files do not have. The cause was the suite,
not the build: the suite passed `--version=mock-up-init` where the old runner
passes no version. The user decided that the version follows the old runner.
`plan.md` "Header fields" now says so.

1. Add the step `Given the imports have no database timestamp`. It comes before
   the database step, like the time-limit step, and a placement after a
   database step fails the scenario. Every later import and change in the
   scenario runs without `--version`. Without the step, the suite passes
   `--version=mock-up-init` as before.
2. Every `implicit_areas` scenario starts with this step. Its expected results
   are copies of the old files with only the `{build}` change, so `osm_base=""`
   stays. `user_touched_relations` keeps `mock-up-init`, because its old runner
   passes it. `ql_nesting_limit` imports nothing.
3. Add a short note to the feature descriptions of `area-query.feature`,
   `is-in.feature` and `area-filter.feature`. It says that the scenarios import
   without a database timestamp, as the old cases do, and that with a timestamp
   the build would also write `areas` with the value of `osm_base`, because of
   the line `area_timestamp = de_escape(timestamp);` in
   `src/overpass_api/dispatch/dispatcher_stub.cc`, line 336, which should read
   `area_timestamp`.
4. Regenerate the scenarios, rerun the proof steps that the change affects,
   including the script that compares each copy with its old file, and show
   that all 99 scenarios pass. Show that the step placed after the database
   step fails with a clear message.
