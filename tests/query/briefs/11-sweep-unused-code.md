# Brief 11: the sweep for unused code

This brief is for the implementer of step 11. It follows "Roles in each pass"
in `plan.md`. Read `plan.md`, in particular "What went wrong" and "Order of
work", and `CODING.md` first. Where this brief and `plan.md` disagree, stop and
report it.

This step migrates no case. "What went wrong" says that the framework code
from before the migration stays until the migration is complete, and that code
no migrated case uses is then removed. The migration is complete, and CI runs
the new suite instead of the old one. The user asked for the sweep now.

## What is unused

Code is unused if no scenario of the 690 can reach it, on a pass or on a
failure. Code that runs only when a check fails, such as the report of a
difference, a parse error or a usage error, is used: a scenario reaches it as
soon as Overpass changes. Keep it.

The main session ran the suite under coverage:

```
uv run --with coverage coverage run --source=lib,steps,conftest \
    -m pytest -q -p no:cacheprovider --bin-dir=<install>
uv run --with coverage coverage report -m
```

It found three step definitions that no scenario uses, unconfirmed beyond that
run:

| Step | Where |
| - | - |
| `the change` with a docstring, as `Given` and `When` | `steps/database.py` |
| `each run may take up to {seconds} seconds` | `steps/limits.py` |
| `the query completes with a runtime error` | `steps/query.py` |

Confirm each one with a search of `features/` and remove it. Then remove what
only the removed steps reached, for example `RunSettings.set_time_limit` and
its errors, and any entry for them in `STEP_MARKERS`. Keep the outcome
"completed with a runtime error" itself: the classification and the failure
messages use it.

Then go through every line the coverage report lists as not run, in `lib/`,
`steps/` and `conftest.py`. For each block, decide:

- **Failure path of something used.** Keep it.
- **Reached by nothing**, or only by a removed step: a function, a branch, a
  parameter, an enum value, a constant or a field that no step, hook or used
  function can reach. Remove it.

If you cannot tell which kind a block is, keep it and list it in the report
with the reason. Do not remove a branch that guards against bad input from a
feature file, such as a usage error for a wrong argument, if the step it
belongs to is used.

Run vulture over `lib`, `steps`, `conftest.py` and `tools` as a second check,
with `uvx vulture`. Its hits on step definitions and pytest hooks are false,
because pytest finds them by name. Check every other hit.

## The plan

Remove from `plan.md` the parts that "Order of work" lists as described but not
built because no old case needs them, apart from the known-failure list:

- the popup format, header-only checks, the `contains` and `does not contain`
  checks, the GET form of the interpreter step and the request headers step;
- the other forms of the built steps: rules from a file, the docstring and
  file forms of the JSON check, and the docstring and generator forms of the
  CSV check.

Also remove from `plan.md` the description of each step this sweep removes,
such as the time limit step in "Time and output limits". Where a section then
needs a sentence to stay true, rewrite it. Where a removed part was a
reason for another decision, say so in the report instead of rewriting the
decision. Update "Order of work" so that it lists only the known-failure list
as described but not built. Update the line in "What went wrong" that says the
parts stay until the sweep. Search `plan.md`, `CODING.md`, `migration.md` and
`tests/CLAUDE.md` for every mention of a removed part.

## Acceptance criteria

1. `uv run pytest --bin-dir=<install>` collects and passes 690 scenarios, as
   before.
2. `uv run ruff check`, `uv run mypy` and `uv run ruff format` pass.
3. Nothing in `src/`, `osm-3s_testing/` or `features/` changed.
4. No new scenario, no new step and no unit tests.
5. The proof below is in your report.

## The proof

1. The coverage report before and after, as the table of files with the
   missed lines.
2. A list of every block of not-run lines in the "after" report that you kept,
   grouped by file, each with one phrase on why it is a failure path or why
   you could not tell. Group lines of one kind, such as all the difference
   reports of one module.
3. A list of what you removed, with the reason for each.
4. `-m "not slow"` and the full suite pass, with the time.
5. `pytest --markers` still lists every automatic marker, and collection with
   `--collect-only -q` gives 690.

Report what you ran and what it printed. Label anything you only read as
unconfirmed. Keep the report short.

## Files in scope

- `tests/query/conftest.py`, `tests/query/lib/`, `tests/query/steps/` and
  `tests/query/tools/`
- `tests/query/plan.md`, `tests/query/CODING.md` and `tests/query/migration.md`,
  for mentions of removed parts

## Stop and report

Stop and report instead of deciding if:

- a step this brief lists as unused is used by a feature file;
- removing something makes a scenario fail or no longer collect;
- a removal would change what a used check accepts or rejects;
- the plan describes a removed part as part of the design of something used.

Do not commit. The main session commits. You cannot ask the user anything.
