# Brief 10: automatic markers

This brief is for the implementer of step 10. It follows "Roles in each pass"
in `plan.md`. Read `plan.md`, in particular "Tags and markers" and "Automatic
markers", and `CODING.md` first. Where this brief and `plan.md` disagree, stop
and report it.

This step migrates no case. The user asked for it, because `-k` and paths do
not select scenarios, so a maintainer can only run the whole suite. It adds no
scenario and changes no scenario.

## The task

Build the automatic markers that "Automatic markers" in `plan.md` describes.
At collection, a hook reads the path and the steps of each scenario and adds
pytest markers:

| Marker | Comes from | Values |
| - | - | - |
| The feature directory | The first directory under `features/` | `areas`, `control`, `derived`, `filters`, `history`, `invocation`, `limits`, `output`, `recursion`, `sets`, `syntax` |
| The binary | The `When` and `Given` steps that run a binary | `osm3s_query`, `interpreter` |
| The database type | The database steps | `base`, `meta`, `attic` |
| The output format | The `Then` steps that check a result | `xml`, `json`, `csv`, `html` |

- **Values.** The table in `plan.md` lists `popup` as a format. No step checks
  popup output, so no scenario gets it. The HTML error page step is a result
  check, so it gives `html`. Change the table in `plan.md` to these values,
  and say that the HTML marker comes from the error page step.
- **Several values.** A scenario gets every value its steps show. For example,
  a scenario that runs `osm3s_query` and clones the database gets
  `osm3s_query` once. The clone step runs `osm3s_query`, so it counts. The
  build steps of a database, such as `update_database` for an import or the
  area rules, do not count as running a query binary.
- **No value.** A scenario whose steps show no value of a kind gets no marker
  of that kind. For example, a scenario that checks only standard error has no
  format marker. This is not an error.
- **The source of a value.** Read the steps that pytest-bdd parsed for the
  scenario, not the feature file again. Decide each value from the step that
  matched, not from free text. One way is a table in one module that maps step
  patterns or step definitions to markers. Choose the way that keeps a new step
  from being missed silently, and say how in `plan.md`. If a step that runs a
  binary, builds a database or checks a result matches no entry, collection
  fails with a message that names the step.
- **Registration.** Register every marker, with a one-line description, so
  that `pytest --markers` lists them and `--strict-markers` would accept them.
  Keep `slow` as it is.
- **Selection.** `-m` must select the right scenarios, for example `-m attic`,
  `-m "interpreter and json"` and `-m "not slow"`. A selection of a subset must
  run only that subset. Measure the time of a few selections.

Update "Automatic markers" in `plan.md` with what you build, and remove the
automatic markers from the list of parts still to build in "Order of work".
Add a short paragraph on running a subset to the part of `plan.md` that tells
a maintainer how to run the suite, if there is one.

## Acceptance criteria

1. `uv run pytest --bin-dir=<install>` collects and passes 690 scenarios, as
   before.
2. `uv run ruff check`, `uv run mypy` and `uv run ruff format` pass.
3. Nothing in `src/`, `osm-3s_testing/` or `features/` changed.
4. No new scenario and no unit tests.
5. The proof below is in your report.

## The proof

1. A script that counts, from the feature files alone, how many scenarios each
   marker value should select. It is independent of the hook. Show its counts
   beside the counts that `pytest --collect-only -q -m <marker>` gives, for
   every value. They must agree. Keep the script out of the repository.
2. Run three selections in full and show that they pass, with the time:
   `-m csv`, `-m attic` and `-m "areas and not interpreter"`.
3. Show that a step that runs a binary, builds a database or checks a result
   and matches no entry fails collection with a clear message. Use a trimmed
   copy of the suite in the scratchpad, with a step that you add there only.
4. Run the full suite and show that it passes, with the time.

Report what you ran and what it printed. Label anything you only read as
unconfirmed. Keep the report short.

## Files in scope

- `tests/query/conftest.py`, `tests/query/lib/` and `tests/query/steps/`, as
  the hook needs
- `tests/query/pyproject.toml`, only for the registration of markers
- `tests/query/plan.md`, "Automatic markers", "Order of work" and how to run
  the suite

## Stop and report

Stop and report instead of deciding if:

- the plan's description cannot be built as written;
- pytest-bdd does not give the hook the parsed steps of a scenario;
- a marker value clashes with an existing marker or fixture name;
- an earlier scenario fails or is no longer collected after the change.

Do not commit. The main session commits. You cannot ask the user anything.
