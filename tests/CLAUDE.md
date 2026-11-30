# Working on the tests

These notes are for Claude sessions that work on the test suites in `tests/`.
They describe how to discuss designs with the user and how to write documents
for this repository.

## Working method

Design work starts as a discussion. Do not change files until the user asks.

### One step at a time

- Settle one decision before moving to the next. The user sets the order.
- Answer the question that was asked. Do not plan the next three steps in the
  same answer.
- Keep answers short. Give a recommendation, not a survey of every option.
- End with one question that moves the current decision forward.
- When asked for a recap, give the whole current state, including what is still
  open.

### State assumptions

- Do not gloss over details. If an answer rests on an assumption, say so.
- When a summary hides details, expect to explain them. List the assumptions in
  a summary, not only the headlines.

### Keep the scope

- Do not narrow the scope to make a design easier. If the user said meta and
  attic data are in scope, they stay in scope.
- Do not drop checks by default. Ignore a part of the output only when there is
  a stated reason. Name each exception and its reason.
- If something seems out of reach, raise it as a question. Do not leave it out
  quietly.

### Check facts

- Check facts against the source before relying on them. For example, read
  another project's repository before saying which tool it uses.
- Measure before claiming that something is large, slow or rare. For example,
  count the lines in the expected output files before deciding how to handle
  large results.
- Look at the code before describing what it does. If you have not checked
  something, say so.

### Justify additions

- Do not add a mechanism without a reason. For example, a cache needs evidence
  that the work it saves is slow.
- When the user questions a choice and there is no good reason for it, drop it.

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
