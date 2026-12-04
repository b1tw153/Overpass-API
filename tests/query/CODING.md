# Coding Guide for the Query Results Test Suite

This guide applies to all Python code in `tests/query/`: the support code in
`lib/`, the step definitions in `steps/` and the generators in `generators/`.
Code reviews check the code against this guide. "Writing" also applies to the
documents of the suite, such as `design.md`, which describes the suite, and
`migration.md`.

## Checks

Every change passes three checks, run in this order:

```bash
uv run ruff check
uv run mypy
uv run ruff format
```

- `ruff check` is the linter. A linter finds likely bugs and style problems
  without running the code.
- `mypy` checks the type hints. A type hint states the type of a variable, a
  parameter or a return value, as in `def parse(text: str) -> Result:`.
- `ruff format` is the formatter. It rewrites the code into one fixed layout.
  Commit the formatted code.

The configuration of all three tools lives in `pyproject.toml`. Do not turn off
a check in the code, for example with `# noqa` or `# type: ignore`, unless the
line also says why. A check that is wrong for the whole project is changed in
`pyproject.toml`, with a comment that gives the reason.

The settings are:

| Tool | Setting |
| - | - |
| Python | 3.12 or later. This may change to match the version of a related project |
| ruff lint | The rule sets `E` and `W` (PEP 8 style), `F` (likely bugs), `I` (import order), `N` (PEP 8 naming), `UP` (current Python forms), `B` (common bugs), `SIM` (simpler forms) and `D` (docstrings, with the Google convention) |
| ruff format | Line length 88, the default |
| mypy | `strict = true` |

## PEP 8

PEP 8 is the style guide for Python code. ruff covers much of it. The rule sets
above check layout, whitespace, naming and import order, and the formatter
fixes most layout.

Some of PEP 8 needs judgment, and no tool checks it. Reviews check these parts
by reading the code:

- Consistency. Code follows the patterns already in the suite. PEP 8 says that
  consistency within a project matters more than consistency with the guide.
- Names that say what a thing is or does. Avoid abbreviations unless they are
  standard, such as `id` or `xml`.
- Comments that are complete sentences and stay true when the code changes.
- The programming recommendations of PEP 8 that ruff does not check. Examples
  are to compare with `None` using `is`, to keep `try` blocks small and to catch
  specific exceptions.

## The Zen of Python

The Zen of Python is PEP 20. It states the values behind Python's design. Reviews
use it to judge choices that no rule decides.

> Beautiful is better than ugly.
> Explicit is better than implicit.
> Simple is better than complex.
> Complex is better than complicated.
> Flat is better than nested.
> Sparse is better than dense.
> Readability counts.
> Special cases aren't special enough to break the rules.
> Although practicality beats purity.
> Errors should never pass silently.
> Unless explicitly silenced.
> In the face of ambiguity, refuse the temptation to guess.
> There should be one-- and preferably only one --obvious way to do it.
> Although that way may not be obvious at first unless you're Dutch.
> Now is better than never.
> Although never is often better than *right* now.
> If the implementation is hard to explain, it's a bad idea.
> If the implementation is easy to explain, it may be a good idea.
> Namespaces are one honking great idea -- let's do more of those!

Some lines matter most for this suite:

- **Explicit is better than implicit.** A test states its data, its query and
  its expected result. Nothing comes from hidden defaults except the ones the
  design names.
- **Errors should never pass silently.** A check that cannot run fails. It does
  not pass. An unknown tag, a missing ID or output in the wrong format stops the
  test with a clear message.
- **In the face of ambiguity, refuse the temptation to guess.** If the parser
  cannot read the output, the step fails. It does not guess what the output
  meant.
- **Readability counts.** Someone who did not write the code should be able to
  follow it.

## Structure

- Keep step definitions thin. A step definition reads its arguments and calls
  code in `lib/`. The logic lives in `lib/`.
- Give each module one purpose. Examples are the runner, the database builder,
  one parser per format and the comparison.
- Keep functions short enough to read at once. When one part of a function does
  a task that you can describe in a few words, move that part into a function of
  its own and name the new function after the task.
- Use dataclasses for records such as the run record. A dataclass is a class
  that holds named fields, declared with `@dataclass`.
- Avoid global state. Pass what a function needs as parameters, or use pytest
  fixtures.
- Use `pathlib.Path` for file paths.
- Run binaries with `subprocess`, with the arguments as a list and without a
  shell. A shell would make quoting and errors harder to control.

## Documentation

- Every module, public class and public function has a docstring. A docstring
  is the string at the start of a module, class or function that describes it.
- Step definitions in `steps/` need no docstring. The step text already says
  what each one does. This is the only exception, and `pyproject.toml` sets it
  for that directory. Any other function in it, such as a helper, is private,
  with a name that starts with an underscore.
- A docstring states the contract: what the code takes, what it returns or
  does, what it raises, and any condition the caller must meet. It does not
  describe how the code works inside, and it does not tell the story of how the
  code came to be.
- The first line of a docstring says what the code does, in one sentence.
- Comments explain why the code is the way it is, where the code alone does not
  show it. Comments don't repeat things that are evident from the code itself.
- Comments never contain development narrative. Examples are what an earlier
  version did, what was tried, what changed in a pass, or who asked for a
  change. That history belongs in commit messages.
- Docstrings, comments and error messages follow "Writing" below: simple,
  direct prose in complete sentences.

## Writing

Documents, docstrings, comments and error messages in this suite are read by
people who did not write them. Write so that a reader can follow them
from the text alone.

- Write simple, direct prose.
- Use complete sentences. Do not join independent clauses with semicolons. Write
  two sentences instead.
- Prefer descriptive phrases over jargon. Write "the database timestamp" rather
  than a field name alone, unless the name is needed.
- Define each term at its first use. This includes tool names, file formats and
  terms that this project uses in a special sense.
- Explain why, not only what. A decision is easier to accept and to revisit
  when its reason is written down.
- Say what is decided and what is still open. Keep open questions in their own
  section.
- Use examples where they help. A short code block often explains a format
  better than a paragraph.
- Use tables for lists of items that share the same attributes.
- Do not refer to documents or repositories that readers cannot reach or that
  are out of scope.

## Error messages

A failed test is read by someone who did not write it. Its message says what was
expected, what happened and where.

- Name the scenario ID and the step.
- For a failed comparison, list the missing, extra and changed elements. Limit
  the list to a readable length and say how many more there are.
- Keep the raw output and standard error with the failure for diagnosis.

## Tests of the suite

The suite has no unit tests of its own. Its scenarios run every part of it
against the build, and they are its tests. Code is added for the scenarios that
need it, and those scenarios test it.
