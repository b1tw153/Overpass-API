# Brief 2: `osm3s_query` group 2

This brief is for the implementer of the second migration step. It follows
"Roles in each pass" in `plan.md`. Read `plan.md` and `CODING.md` first, and
`briefs/01-osm3s-query-group-1.md` for what step 1 built. Where this brief and
`plan.md` disagree, stop and report it.

## The task

Migrate sixteen cases of the old runner
`src/test-bin/run_testsuite_osm3s_query.sh`: 21, 24, 27, 30, 33, 36, 39, 42, 45,
48, 51, 54, 57, 61, 65 and 69. They are group 2 of "Proposed order" in
`migration.md`. Build only the one framework part they need that step 1 did not
build: an expected result read from a file.

## The old cases

The runner treats these cases as it treats cases 3, 7, 11 and 15 in brief 1:
the same database from `generate_test_file 40` with `--version=mock-up-init`,
`osm3s_query --db-dir=<database>` with no other option, standard output compared
byte for byte after the version and hash are removed, and standard error
compared after `normalize_stderr`. The runner runs 21 to 57 in its loop at
lines 182 to 187, and 61, 65 and 69 at lines 192, 196 and 198.

Every query is in the XML query language, inside
`<osm-script timeout="3600" element-limit="1073741824">`. The queries are 7 to
14 lines long.

| Case | Query | Expected standard output, in lines |
| - | - | - |
| 21 | Nodes with five keys | 14 |
| 24 | Ways with six keys | 17 |
| 27 | Relations with two keys | 62 |
| 30 | Nodes in a bbox with five keys | 7, an empty result |
| 33 | A bbox query, `recurse node-relation`, `print ids_only` | 16 |
| 36 | Node 2, `recurse node-way` | 12 |
| 39 | Node 2, `recurse node-relation`, `print ids_only` | 11 |
| 42 | Way 2, `recurse way-node` | 14 |
| 45 | Way 2, `recurse way-relation` | 44 |
| 48 | Relation 1, `recurse relation-node`, `print ids_only` | 8 |
| 51 | Relation 6, `recurse relation-way`, `print ids_only` | 11 |
| 54 | Relation 9, `recurse relation-relation`, `print ids_only` | 13 |
| 57 | Relation 1, `recurse relation-backwards`, `print ids_only` | 9 |
| 61 | A bbox query, `print ids_only` | 8 |
| 65 | Ways with `way_key=way_few`, `print ids_only` | 106, with 99 ways |
| 69 | Relations 9, 20 and 31, `recurse relation-relation`, `print ids_only` | 25 |

Sources: the runner, and the files in `osm-3s_testing/input/osm3s_query_<n>/`
and `osm-3s_testing/expected/osm3s_query_<n>/`.

The main session ran all sixteen on the build v0.7.62.11 87bfad18, as the old
runner does:

- All exited with status 0.
- Standard output, with the version and hash removed, was equal to the old
  expected `stdout.log` in every case.
- Standard error, after the suite's `normalize_stderr`, was empty in every
  case. So was the old expected `stderr.log` of every case.

## Sections of `plan.md` that apply

- "Output", for the file form of `Then the XML result is`.
- "Feature files", "Tags and markers" and "Scenario IDs".
- "Outcome", "Standard error", "Comparison by meaning" and "Header fields".
- "Migration from the old suite" and "For the next session".

## What to build

**An expected result read from a file.** `plan.md` "Output" gives the form:

```gherkin
Then the XML result is the file "tags-way-few-ids.osm"
```

- The path is relative to the directory of the feature file. A path that
  leaves the `features/` directory, or a file that does not exist, fails the
  step with a clear message.
- The file is treated exactly as the docstring of `Then the XML result is`,
  including the placeholder `{build}`. Share the code with that step.
- Only case 65 needs this. `migration.md` puts results of more than about 100
  lines into a file, and 65 is the only case here above that.

Nothing else is needed. If a case seems to need more, stop and report.

## The scenarios

Scenario IDs continue from `Q0005`, in the order of the cases.

| Cases | File | IDs |
| - | - | - |
| 21, 24, 27, 65 | `features/filters/tags.feature` | 21 `Q0005`, 24 `Q0006`, 27 `Q0007`, 65 `Q0019` |
| 30, 61 | `features/filters/bbox.feature` | 30 `Q0008`, 61 `Q0018` |
| 33, 36, 39, 42, 45, 48, 51, 54, 57, 69 | `features/recursion/recurse.feature` | 33 `Q0009`, 36 `Q0010`, 39 `Q0011`, 42 `Q0012`, 45 `Q0013`, 48 `Q0014`, 51 `Q0015`, 54 `Q0016`, 57 `Q0017`, 69 `Q0020` |

The expected result of case 65 goes in `features/filters/tags-way-few-ids.osm`.

Each scenario has the form of Q0001 in brief 1: the generator step with
`| size | 40 |`, `When I run the query with osm3s_query`, then
`Then the query completes`, `And standard error is empty` and
`And the XML result is`.

- Each query goes into its docstring unchanged, blank lines included, as
  `plan.md` "Migration from the old suite" requires. Do not translate it.
- Each expected result is a copy of the old expected `stdout.log`, changed only
  as "Expected results copied from the old suite" in `migration.md` says.
- Write the titles and the feature descriptions yourself. A title says what the
  case shows.

## Acceptance criteria

1. `uv run pytest --bin-dir=<install>` collects and passes 20 scenarios: the 4
   from step 1 and the 16 of this step.
2. `uv run ruff check`, `uv run mypy` and `uv run ruff format` pass.
3. Nothing in `src/test-bin/` or `osm-3s_testing/` changed.
4. No scenario without an old case, and no unit tests.
5. The proof below is in your report.

## The proof

Follow "Prove each migration" in `plan.md`, as in brief 1:

1. Run the sixteen old cases on the build from a copy of the old runner in a
   scratch directory, and show that they pass. Run the new scenarios and show
   that they pass.
2. Break the expected result of each case, in the old copy and in the
   scenario. Change one element ID. For case 30, whose result is empty, add a
   node. For case 65, break the file. Show that each old case and each scenario
   fails. Restore the scenarios.
3. Show that the file step fails with a clear message for a missing file and
   for a path that leaves `features/`.
4. Say where the new cases are stricter or looser than the old ones, beyond
   the points brief 1 already found.

Report what you ran and what it printed. Label anything you only read as
unconfirmed.

## Files in scope

- `tests/query/features/filters/`, `tests/query/features/recursion/`
- `tests/query/steps/xml_result.py` and the parts of `tests/query/lib/` that the
  file step needs

## Out of scope

- Any other old case.
- Data, queries or changes read from files. Only expected results are.
- Expected results from a generator (`gen-exp`).
- Changes to step 1's scenarios, to `plan.md` and to `migration.md`. Report what
  should change.

## Stop and report

Stop and report instead of deciding if:

- a case needs something this brief or `plan.md` does not describe;
- the old behavior on the build differs from what this brief says;
- a step wording here does not work in pytest-bdd as written.

Do not commit. The main session commits.
