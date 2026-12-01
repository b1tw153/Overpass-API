# Brief 3a: `osm3s_query` limit cases

This brief is for the implementer of migration step 3a. It follows "Roles in
each pass" in `plan.md`. Read `plan.md` and `CODING.md` first, and briefs 1 and
2 in `briefs/` for what the earlier steps built. Where this brief and `plan.md`
disagree, stop and report it.

## The task

Migrate the 29 cases of the old runner `src/test-bin/run_testsuite_osm3s_query.sh`
that test the query's own limits: the `timeout` and `element-limit` attributes
of `osm-script`. They are part of group 3 of "Proposed order" in
`migration.md`:

- 20, 22, 23, 25, 26, 29, 32, 35, 37, 38, 40, 41, 43, 44, 46, 47, 49, 50, 52,
  53, 55 and 56. The runner runs them in its loop at lines 182 to 187.
- 58, 59, 60, 62, 63, 64 and 68. The runner runs them with
  `perform_test_stdout_null` at lines 189 to 197, which sends standard output
  to `/dev/null` and compares only standard error.

Build only the one framework part they need that earlier steps did not build:
the step that discards standard output.

## The old cases

Everything below comes from reading the runner and the files in
`osm-3s_testing/input/osm3s_query_<n>/` and
`osm-3s_testing/expected/osm3s_query_<n>/`. None of it has been run in this
step. Your first task is to run the 29 old cases on the build and check it.

The runner sets up the database and runs `osm3s_query --db-dir` as for groups 1
and 2. Every query is in the XML query language, inside an `osm-script` root
with `timeout` and `element-limit` attributes. The column "Standard error"
gives the expected `stderr.log` after the suite's `normalize_stderr`.

| Case | Limits | Expected standard output | Standard error |
| - | - | - | - |
| 20 | `element-limit="1024"` | 38 lines | Empty |
| 22 | `timeout="1"` | 3958 lines | Empty |
| 23 | `element-limit="1024"` | 17 lines | Empty |
| 25 | `timeout="1"` | 7 lines, header and footer | Empty |
| 26 | `element-limit="1024"` | 7 lines | `After: in "query", part 9, on line 4.` and `runtime error: Query run out of memory in "query" at line 4 using about 0 MB of RAM.` |
| 29 | `element-limit="1024"` | 13 lines | Empty |
| 32 | `element-limit="1024"` | 7 lines | Out of memory in `bbox-query`, line 4 |
| 35, 38 | `element-limit="80"` | 7 lines | Out of memory in `recurse`, line 5 |
| 37 | `timeout="1"` | 52 lines | Empty |
| 40, 43 | `timeout="1"` | 7 lines | `runtime error: Query timed out in "recurse" at line 11 after 2 seconds.` after an `After:` line |
| 41, 44 | `element-limit="200"` | 7 lines | Out of memory in `recurse`, line 5 |
| 46, 49, 52, 55 | `timeout="1"` | 7 lines | Timed out in `recurse`, at lines 13, 20, 17 and 18 |
| 47, 50, 53, 56 | `element-limit="280"` | 7 lines | Out of memory in `recurse`, line 5 |
| 58, 59, 60 | `timeout="1"` | Discarded | Empty |
| 62, 63, 64 | `timeout="1"` | Discarded | Timed out in `print`, line 12 |
| 68 | `timeout="1"` | Discarded | Empty |

Copy each expected standard error from the old file through `normalize_stderr`.
Do not retype it from this table.

From `plan.md`, "Failure indications" and "Time and output limits", based on
runs in an earlier session:

- An `osm3s_query` run that stops on a runtime error exits with a non-zero
  status, 2 for cases 26 and 35, and writes the header and the footer only.
  The outcome is "runtime failure".
- Cases 58 to 60 completed with an empty bbox and wrote under 400 bytes. Case
  68 completed and wrote 41 MB. Cases 62 to 64 timed out after writing 43 MB to
  229 MB.

## Sections of `plan.md` that apply

- "Time and output limits", for the step that discards standard output.
- "Failure indications", for the rules of the outcome, including the rule for
  a run that discards its output.
- "Outcome", "Standard error", "Output" and "Comparison by meaning".
- "Feature files", "Tags and markers" and "Scenario IDs".
- "Migration from the old suite" and "For the next session".

## What to build

**The step that discards standard output.** `plan.md` "Time and output limits"
gives the form and the rules:

```gherkin
Given the standard output of each run is discarded
```

- The wrapper reads standard output and throws it away, keeping only the count
  of bytes. The output limit does not apply to it. The time limit and the limit
  on standard error still do.
- The step applies to the runs after it. Put it after the database step in each
  scenario, so the generator's output is still read.
- In the outcome rules, "empty output" means zero bytes written.
- A step that checks the output fails the scenario, because there is no output
  to check. Say so in its message.

Nothing else is needed. If a case seems to need more, stop and report.

## The scenarios

Scenario IDs continue from `Q0021`, in the order of the cases.

| Cases | File |
| - | - |
| 20, 23, 26, 29, 32, 35, 38, 41, 44, 47, 50, 53, 56 | `features/limits/element-limit.feature` |
| 22, 25, 37, 40, 43, 46, 49, 52, 55, 58, 59, 60, 62, 63, 64, 68 | `features/limits/timeout.feature` |

The expected result of case 22 goes in a file beside its feature file, because
it has 3958 lines. All others go in docstrings.

Each scenario uses the generator step with `| size | 40 |` and
`When I run the query with osm3s_query`. Then:

- A case that completes: `Then the query completes`,
  `And standard error is empty` and `And the XML result is`.
- A case that stops on a runtime error: `Then the query fails at runtime`,
  `And standard error is` with the remaining lines and `And the XML result is`
  with the header and the footer.
- A case that discards output: the discard step after the database step, then
  the outcome step and the standard error step. Cases 58 to 60 and 68 complete.
  Cases 62 to 64 fail at runtime.

As before:

- Each query goes into its docstring unchanged, blank lines included.
- Each expected result is a copy of the old expected file, changed only as
  "Expected results copied from the old suite" in `migration.md` says.
- Write the titles and the feature descriptions yourself. A title says what the
  case shows.

## Cases that depend on the speed of the machine

The `timeout="1"` cases depend on the speed of the machine, as the notes under
`osm3s_query` in `migration.md` say. The old runner skips six of them for that
reason, and runs the rest. The new suite runs the same cases as the old one.

The timeout errors say `after 2 seconds`. The old suite compares that text, and
so does the new one. Do not loosen the check. If you see the text or the outcome
of a case vary between runs, run it ten times, report what you saw, and go on.

## Acceptance criteria

1. `uv run pytest --bin-dir=<install>` collects and passes 49 scenarios: the 20
   from earlier steps and the 29 of this step.
2. `uv run ruff check`, `uv run mypy` and `uv run ruff format` pass.
3. Nothing in `src/test-bin/` or `osm-3s_testing/` changed.
4. No scenario without an old case, and no unit tests.
5. The proof below is in your report.

## The proof

Follow "Prove each migration" in `plan.md`, as in the earlier briefs:

1. Run the 29 old cases on the build from a copy of the old runner in a scratch
   directory. Use `perform_test_stdout_null` for 58 to 60, 62 to 64 and 68, as
   the runner does. Show that they pass and that the facts in "The old cases"
   hold. Report any difference before you go on.
2. Run the new scenarios and show that they pass.
3. Break each case, in the old copy and in the scenario, and show that both
   fail:
   - for a case with an expected result, change one element ID, or add a node
     to a result with no elements;
   - for a case with an error, change the line number in the error;
   - for a discard case with no error, add an error line to the expected
     standard error.
4. Show that an output step in a scenario that discards its output fails with
   a clear message. Do this in a scratch copy.
5. Report the standard output size and the time of each discard case.
6. Say where the new cases are stricter or looser than the old ones, beyond
   the points of the earlier steps.

Report what you ran and what it printed. Label anything you only read as
unconfirmed.

## Files in scope

- `tests/query/features/limits/`
- `tests/query/steps/` and `tests/query/lib/`, for the discard step and the
  rules that depend on it

## Out of scope

- Any other old case, including the option cases and cases 1 and 18. They are
  the next briefs.
- Changes to earlier scenarios, to `plan.md` and to `migration.md`. Report what
  should change.

## Stop and report

Stop and report instead of deciding if:

- a case needs something this brief or `plan.md` does not describe;
- the old behavior on the build differs from what this brief says;
- a step wording here does not work in pytest-bdd as written.

Do not commit. The main session commits.
