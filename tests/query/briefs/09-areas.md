# Brief 9: `areas`

This brief is for the implementer of migration step 9. It follows "Roles in
each pass" in `plan.md`. Read `plan.md`, `CODING.md`, brief 7b and the
`statements` briefs 6a to 6g first. The `statements` translations set the
pattern for C++ test programs. Where this brief and `plan.md` disagree, stop
and report it.

## The task

Migrate the four cases `make_area_1` to `make_area_4` of the old runner
`src/test-bin/run_unittests_areas.sh`, as `migration.md`, section `areas`,
lists them. The second part of the runner checks nothing and is not migrated.

The user decided the open question on the area grid: cases 1 to 3 are
translated into queries, as described below. Remove the question from the
open questions of `migration.md` and record the decision in its `areas`
section.

Build what the cases need:

1. **The area step**, `Given the areas built from the rules`, with the rules
   in a docstring, exactly as `plan.md` describes it under "Test data". It is
   not built yet. The rules are the `make-area` part of `make_area create` in
   `src/overpass_api/statements/make_area.test.cc`, translated to XML as the
   `statements` cases were: one XML element for each C++ statement, with the
   same attributes. They are the ways tagged `triangle` or `shapes`, each with
   its nodes, and the relations tagged `multpoly`, each with its ways and
   their nodes.
2. **The query of cases 1 to 3.** `evaluate_grid` in `make_area.test.cc` is
   translated into XML, one query for each old case, in a file beside the
   feature. For each grid point, in the order of the C++ loops:
   - `<coord-query lat="…" lon="…"/>`, the XML element of
     `Coord_Query_Statement`, followed by `<print mode="count"/>`. The C++
     code counts the areas of the result, and the `count` element writes that
     number in its `areas` tag.
   - The print at the first point of a grid whose result holds an area: an
     `<if>` over a set that records whether the grid has printed, reset at the
     start of each grid, then `<print/>` of the result. The C++ condition is
     `!areas_printed && !default_->areas.empty()`. Translate it with the same
     meaning. Read `src/overpass_api/statements/if.cc` and the evaluators for
     the XML form. If XML cannot express it, stop and report.
3. **A script that writes the grid points**, in `tests/query/tools/`. It
   reproduces the `double` arithmetic of `evaluate_grid`: the loop
   `dlat = 0; dlat < north - south + step/2; dlat += step`, the same for
   `dlon`, and the formatting with seven fixed decimals of `dlat + south` and
   `dlon + west`. It takes the grid list of each case from `main` in
   `make_area.test.cc`, and it writes the three query files. A reviewer checks
   the script against the C++ code instead of the points. Python floats are
   IEEE doubles, as the C++ `double` is. Show that the number of points of
   each grid matches the old grid in the expected file.
4. **A script that converts the old expected files**, also in
   `tests/query/tools/`. It reads `osm-3s_testing/expected/make_area_<n>/stdout.log`
   and writes the expected result of the query:
   - Each grid of counts becomes one `count` element per point, in the order
     the query visits the points. The old grid lists the north row first, so
     the rows are reversed. The `count` element holds the number of nodes,
     ways, relations and areas and the total, as `print mode="count"` writes
     them. Only the area count comes from the old file. Read the other numbers
     from the code and from a run, and say in the report where each comes
     from. If they cannot be derived without running the new query, stop and
     report.
   - The printed elements of each grid stay as they are, placed after the
     `count` element of the first point with a non-zero count.
   - Show that converting back, from the new file to the old form, gives the
     old file byte for byte.
5. **Comparing elements without a header.** The old outputs of `make_area`
   are bare elements without an `osm` root and without header fields, as are
   the old `statements` outputs. Use the elements-only comparison of
   "Comparison by meaning", the third exception. Add a file form,
   `Then the XML elements are the file "<name>"`, for cases 1 to 3, and use
   the generated form for case 4. If the expected text has no `osm` root, the
   step reads it as the content of one. Document this in `plan.md`.

Document the area step, the elements file step and the translation of
`evaluate_grid` in `plan.md`. The translation goes beside the paragraphs on
the `statements` translation in "Running queries".

## The old cases

From reading the runner, unconfirmed. Your first task is to run the four cases
on the build from a copy of the runner, and to check that they pass. Run the
copy from a short path such as `/tmp/o9`. Stop the copy before the second
part, which starts dispatchers and compares nothing.

- The runner imports `generate_test_file_areas 40 input` into a base database
  with `--version=mock-up-init`, and runs `make_area create 40 <db>`.
- It runs `make_area <n> 40 <db>` for `n` from 1 to 4. It compares standard
  output with `expected/make_area_<n>/stdout.log`, fixed files for 1 to 3 and
  `generate_test_file_areas 40 result` for 4, and standard error with an empty
  file.
- `plan.md` reports that the old programs give their old output on areas
  built with `osm3s_query --db-dir --rules`. Repeat that check with the rules
  of the step.

## Scenarios

One scenario for each old case, 4 in all, with IDs from `Q0687` in the order
of the runner. The `@old` tags are `@old:areas-make_area_<n>`.

- Each scenario has the base database generated by `generate_test_file_areas`
  with the arguments `40 input`, the areas built from the rules, and its query
  with `osm3s_query`, without an option.
- Case 4 runs `<area-query ref="2400000121"/><print/>` in a docstring.
- Each checks "the query completes", "standard error is empty" and the
  elements from the file or the generator.
- All go to `features/areas/`, as `migration.md` says. Choose the file name
  and the name of the directory of files beside it.
- Titles are unique and say what each case shows. A comment above each
  scenario names the C++ lines it translates and the runner lines.

Measure how long each of the four scenarios takes. If one takes more than two
minutes, stop and report.

## Acceptance criteria

1. `uv run pytest --bin-dir=<install>` collects and passes 690 scenarios: the
   686 from earlier steps and the 4 of this step.
2. `uv run ruff check`, `uv run mypy` and `uv run ruff format` pass, and they
   cover the scripts in `tools/`.
3. Nothing in `src/` or `osm-3s_testing/` changed.
4. No scenario without an old case, and no unit tests.
5. The proof below is in your report.

## The proof

1. Run the four cases on the build from a copy of the runner, and show that
   they pass, also on areas built with the rules of the step.
2. Run the full suite and show that it passes, with the time of each new
   scenario.
3. Show that the points of each grid match the old grids in number and
   shape, and that converting the new expected files back gives the old files
   byte for byte.
4. Break the expected result on purpose and show that the scenario fails with
   a clear message, and that the old case fails too: one area count in case 1,
   one tag of a printed area in case 2, a printed element moved to another
   point in case 3, and one element of case 4.
5. Break the rules: leave out the relation part, and show that cases 1 and 4
   fail.
6. Say where the new cases are stricter or looser than the old ones. Check
   each claim against the comparison code in `tests/query/lib/` and the old
   programs.

Report what you ran and what it printed. Label anything you only read as
unconfirmed. Keep the report short.

## Files in scope

- `tests/query/steps/` and `tests/query/lib/`, for the parts above
- `tests/query/tools/`, the two scripts
- `tests/query/pyproject.toml`, only if the checks need it to cover `tools/`
- `tests/query/plan.md`, the steps and the translation
- `tests/query/migration.md`, section `areas` and the open questions
- the new feature file and its directory of files

## Stop and report

Stop and report instead of deciding if:

- a case needs something this brief or `plan.md` does not describe;
- the old behavior on the build differs from what this brief says;
- XML cannot express the condition of the print;
- the numbers of a `count` element other than the areas cannot be derived;
- a scenario takes more than two minutes;
- an earlier scenario fails after the change.

Do not commit. The main session commits. You cannot ask the user anything.
