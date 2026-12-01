# Brief 6d3: `statements`, `query` 91 to 132

This brief is for the implementer of migration step 6d3. It follows "Roles in
each pass" in `plan.md`. Read `plan.md`, `CODING.md` and briefs 6d1 and 6d2
first. Brief 6d1 and `features/filters/query-statements.feature` set the
pattern that this step follows. Where this brief and `plan.md` disagree, stop and report it.

## The task

Migrate the cases `query_91` to `query_132` of the old runner
`src/test-bin/run_unittests_statements.sh`, lines 195 to 198. That is 42
cases. The program is `src/overpass_api/statements/query.test.cc`.
`migration.md`, section `statements`, subsection `query`, lists each case with
its comment and call.

Unconfirmed, from a script over `main`. Check each case by reading it.

| Cases | Helper | Lines |
| - | - | - |
| 91 to 105 | `perform_query_with_id_query` | 1109 to 1158 |
| 106 to 117 | `perform_query_with_recurse`, as in step 6d2 | 891 to 997 |
| 118 to 126 | `perform_multi_query_with_bbox` | 816 to 888 |
| 127 to 132 | `perform_query_with_around`, the second overload | 508 to 586 |

The helpers choose statements by their arguments, and some take a flag at the
end. Translate the branch that each case runs.

Nothing new should be needed in the framework. If a case needs something, stop
and report.

## The old cases

As in step 6d1: the database `generate_test_file 40 '' 10000000000` imported
with `--version=mock-up-init`, the expected result
`generate_test_file 40 query_<n> 10000000000`, and an empty expected standard
error. Your first task is to run the 42 old cases on the build from a copy of
the runner, and to check that they pass.

## Translation

As in step 6d1, and as `plan.md` "Running queries" says:

- Each case becomes one XML query. Each C++ statement becomes the XML element of
  the same statement class with the same attributes, in the order the program
  executes them. Translate what the program executes, not what its comment
  says.
- Values computed from the size or the node offset: give the text the program
  passes, and say in a comment how it is computed. Check which conversion the
  program uses for each value, as step 6d1 did.
- Where the program builds a set in its own code, use the statement that gives
  the same set and say so in a comment.
- If the helper compares sets, translate the comparison as `plan.md` describes
  and as step 6d1 does, with the set names `x1`, `x2` and `x`.
- Reduce loops over IDs to size 40.
- Where a C++ statement has no XML counterpart, stop and report it.

## Scenarios

- Each scenario has the form of Q0212.
- A comment above each scenario names the source lines it translates, the
  helper and the call in `main`. Shared notes go once in the feature
  description.
- Scenario IDs continue from `Q0301`, in case order, 42 IDs. The `@old` tags
  are `@old:statements-query_<n>`.
- Cases 106 to 117 go at the end of
  `features/filters/query-recurse-statements.feature`, beside the cases of the
  same helper. The others go at the end of
  `features/filters/query-statements.feature`. Extend the feature
  descriptions where the new cases need it.
- Titles must be unique within the file and say what each case shows.

## Acceptance criteria

1. `uv run pytest --bin-dir=<install>` collects and passes 342 scenarios: the
   300 from earlier steps and the 42 of this step.
2. `uv run ruff check`, `uv run mypy` and `uv run ruff format` pass.
3. Nothing in `src/` or `osm-3s_testing/` changed.
4. No scenario without an old case, and no unit tests.
5. The proof below is in your report.

## The proof

1. Run the 42 old cases on the build from a copy of the runner, and show that
   they pass.
2. Run the new scenarios and show that they pass.
3. Break each case, in the old copy and in the scenario, by changing the case
   name of the expected result to one whose expected result differs. Report
   every group of cases with identical expected results.
4. Give the C++ statements and the XML statements side by side once for each
   branch of the helper that a case runs, and for each case only its arguments
   and the values computed from the size.
5. Say where the new cases are stricter or looser than the old ones.

Report what you ran and what it printed. Label anything you only read as
unconfirmed. Keep the report short.

## Files in scope

- `tests/query/features/filters/query-statements.feature`
- `tests/query/features/filters/query-recurse-statements.feature`

## Out of scope

- Any other `statements` case.
- Changes to the framework, to earlier scenarios and their comments, to `plan.md` and to
  `migration.md`. Report what should change.

## Stop and report

Stop and report instead of deciding if:

- a case needs something this brief or `plan.md` does not describe;
- a C++ statement has no XML counterpart;
- the old behavior on the build differs from what this brief says.

Do not commit. The main session commits. You cannot ask the user anything.
