# Working on the tests

These notes are for Claude sessions that work on the test suites in `tests/`.
They describe how to discuss designs with the user and how to write documents
for this repository.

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

- Do not narrow the scope to make a design easier. If the user said meta and
  attic data are in scope, they stay in scope.
- Do not drop checks by default. Ignore a part of the output only when there is
  a stated reason. Name each exception and its reason.
- If something seems out of reach, raise it as a question. Do not leave it out
  quietly.

### Look at the old suite first

- Before proposing how the new suite handles something, look at how the old
  suite handles it. Examples are which binaries it runs, whether it starts a
  dispatcher and how it guards against hangs.
- Report what the old suite does, then propose what the new suite should do.

### Check facts

- Check facts against the source before relying on them. For example, read
  another project's repository before saying which tool it uses.
- Measure before claiming that something is large, slow or rare. For example,
  count the lines in the expected output files before deciding how to handle
  large results.
- Look at the code before describing what it does. If you have not checked
  something, say so.
- Label findings from reading code as unconfirmed until they have been run.

### Keep decisions apart from research

- Some questions need evidence, such as the behavior of a build. They are not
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
  configurable. For example, dispatcher start and stop limits are fixed in code.

### Stay consistent with earlier decisions

- A new mechanism should follow the patterns already chosen. For example, run
  conditions such as discarding the standard output are Gherkin steps, so a new
  run condition is a step too, not a tag.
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

## Writing guidelines

Documents in this repository are read by maintainers who were not part of the
discussion that produced them. Write so that they can follow it without that
context.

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

## Existing plans

- `tests/query/plan.md` describes the query results test suite.
