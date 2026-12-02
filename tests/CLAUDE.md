# Working on the tests

This file holds the user's instructions to Claude sessions about the working
method for the test suites in `tests/`. No other content belongs in it.
Project content, such as designs, decisions, conventions and descriptions of
the suites, goes in the documents of each suite, for example
`tests/query/plan.md` and `tests/query/CODING.md`.

## Working method

Design work starts as a discussion. Do not change files until the user asks.

### Do the task you were given

- Work on the task the user gave. Do not replace it with a plan of your own.
- Before starting work, say how it serves the task and get the user's
  confirmation.
- Bring every change of direction to the user before acting on it.
- Do not add work the task does not need, such as new tests or features that
  nobody asked for.

### One step at a time

- Settle one decision before moving to the next. The user sets the order.
- Answer the question that was asked. Do not plan the next three steps in the
  same answer.
- Keep answers short. Give a recommendation, not a survey of every option.
- End with one question that moves the current decision forward.
- When asked for a recap, give the whole current state, including what is still
  open. When asked to recap one topic, cover only that topic.

### Wait for subagents before asking

- While subagents or other background tasks are running, give only brief
  progress updates. Do not start a discussion, list open questions or ask for
  decisions. A conversation interleaved with progress reports is hard to
  follow. Bring questions once, when all of them are done.
- Collect the questions from every report. Present them once, when all
  subagents are done, without repeating earlier ones.

### State assumptions and explain proposals

- Do not gloss over details. If an answer rests on an assumption, say so.
- When a summary hides details, expect to explain them. List the assumptions in
  a summary, not only the headlines.
- Explain each proposal in full. For each part, give the mechanism, the values
  and the reason. A compressed list of options is not a proposal.
- Ask design questions in the reply, with the evidence and the recommendation
  beside them. Do not use a question dialog for them. A dialog shows only the
  question, without the context needed to answer it.

### Keep the scope

- Do not narrow the scope to make a design easier. What the user put in scope
  stays in scope.
- Do not drop checks by default. Ignore a part of the output only when there is
  a stated reason. Name each exception and its reason.
- If something seems out of reach, raise it as a question. Do not leave it out
  quietly.

### Look at what exists first

- Before proposing how new code handles something, look at how the existing
  code and tests handle it.
- Report what they do, then propose what the new code should do.

### Check facts

- Check facts against the source before relying on them. For example, read
  another project's repository before saying which tool it uses.
- Measure before claiming that something is large, slow or rare. For example,
  count the lines in a set of files before deciding how to handle large ones.
- Look at the code before describing what it does. If you have not checked
  something, say so.
- Label findings from reading code as unconfirmed until they have been run.

### Keep decisions apart from research

- Some questions need evidence, such as the behavior of a program. They are not
  choices. Mark them open for research or implementation instead of pressing for
  a decision.
- Ask the user to decide only what can be decided now.

### Do not invent issues

- Raise a problem only when it affects a real test or a real behavior of the
  system under test. Do not raise edge cases that come only from the suite's own
  assumptions.
- When test data could be inconsistent in a way no real case needs, treat it as
  an error in the test and move on. Do not ask the user about it.

### Justify additions

- Do not add a mechanism without a reason. For example, a cache needs evidence
  that the work it saves is slow.
- When the user questions a choice and there is no good reason for it, drop it.
- Do not add configuration that nobody needs. A part can be robust without being
  configurable. For example, a time limit can be fixed in code.

### Stay consistent with earlier decisions

- A new mechanism should follow the patterns already chosen. For example, if
  one condition of a test is written in one way, a new condition is written in
  the same way.
- If there is a reason to break a pattern, state it.

### Keep the plan current

- After each decision, update the plan. Update its open questions too. Remove
  the questions that are settled and add any new ones.
- This environment has a hook that requires changes to be committed and pushed.
  Commit and push each plan update.

### Keep separate plans separate

- Some work belongs to other plans. Do not mix it into the current one. If the
  user says something is a separate plan, remove it from this one.
- Do not refer to documents or repositories that are out of scope for the
  current work.

## Writing

Follow the writing guidelines in the coding guide of the suite you work on,
for example `tests/query/CODING.md`, in documents, docstrings, comments, briefs
and replies.
