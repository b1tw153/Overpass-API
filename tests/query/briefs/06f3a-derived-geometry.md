# Brief 6f3a: geometry of derived elements

This brief is for the implementer of migration step 6f3a, followed by the rest
of step 6f3. It follows "Roles in each pass" in `plan.md`. Read `plan.md`,
`CODING.md`, brief 6f3 and the code in `lib/xml_result.py`,
`lib/xml_geometry.py` and `lib/differences.py` first. Where this brief and
`plan.md` disagree, stop and report it.

## Why

Step 6f3 migrates the `make` cases 91 to 133. Their queries run, but 35 of the
43 scenarios fail in the XML comparison. Their expected results give derived
elements a geometry as child elements, and the parser does not accept those
children. `_parse_child` in `lib/xml_result.py` accepts only `tag`, `nd`,
`member`, `bounds` and `center`. `plan.md` "Derived elements" describes derived
elements with tags only. The user decided to add the geometry of derived
elements to the framework, then to finish step 6f3.

## The format

From the expected results of `generate_test_file 40 make_<n> 10000000000`,
cases 91 to 133. Check it against them, and against the output code of the
build where you need to.

```xml
<make-point id="1">
  <point lat="51.2500000" lon="7.1500000"/>
</make-point>

<make-polygon id="1">
  <linestring>
    <vertex lat="41.0100000" lon="0.0100000"/>
    <vertex lat="41.0066668" lon="0.0066663"/>
  </linestring>
</make-polygon>

<trace id="2">
  <group>
    <point lat="51.5010000" lon="7.0005000"/>
  </group>
</trace>
```

The function `print_geometry` in
`src/overpass_api/output_formats/output_xml.cc`, lines 191 to 290, writes the
geometry. Unconfirmed, from reading: a geometry is exactly one of these four
forms, and the function recurses for the first:

| Form | XML children |
| - | - |
| A collection | one `group` for each component, each holding one geometry |
| A line | `vertex` elements |
| A set of lines | `linestring` elements, each holding `vertex` elements |
| A point | one `point` |

So the children of a derived element, and of a `group`, are all of one form:
groups, vertices, linestrings or one point. A `group` can hold bare `vertex`
elements, as in cases 110 and 116 to 118. A component that is empty gives an
empty `group`. The same function can also write `bounds` or `center` children
in other output modes. No case of step 6f3 has them, so they are out of scope.

`Output_XML::print_item` writes the geometry before the tags. No expected
result of step 6f3 has both, so this order cannot be checked by a case.

## Part 1: the framework

1. **Parsing.** In `lib/xml_result.py`, let a derived element, any type other
   than `node`, `way` and `relation`, hold one geometry, read as a tree of the
   four forms above. The geometry comes before the tags. Positions go through the existing position parser, so
   `51.25` and `51.2500000` parse alike, as for nodes. The model of the
   geometry goes where the other geometry types are, in `lib/xml_geometry.py`,
   unless `CODING.md` says otherwise.
2. **Strictness.** An unknown child still raises an error, as does a geometry
   child of a `node`, a `way` or a `relation`, and a child in a place the format
   does not allow, such as a `point` inside a `linestring`, or children of two
   forms side by side, such as a `vertex` next to a `group`. Name the element
   and the child in the message, as the existing errors do. Check the
   attributes of the geometry children, since `check_attributes` does not
   cover them.
3. **Comparison.** In `lib/differences.py`, compare the geometry as one part of
   the element, like `bounds` and `center`. Order counts at every level. Report
   a difference at the first place where the expected and actual geometry
   differ, with its path, for example `geometry: linestring 1, vertex 3:
   expected lat=… lon=…, got lat=… lon=…`. Report a different shape, such as a
   missing vertex or a `point` in place of a `linestring`, at the first place
   where the shapes part.
4. **Documentation.** Add a paragraph on geometry to `plan.md` "Derived
   elements", with the format above and the comparison rule. Update the
   docstrings of the changed classes.

No unit tests, as `plan.md` decides. The scenarios prove the change. See the
proof below.

## Part 2: step 6f3

Finish step 6f3 as brief 6f3 says. The draft feature file of the first
implementer is in
`/tmp/claude-0/-home-user-Overpass-API/298bcbab-0b34-53b9-8516-f8840c780cc6/scratchpad/impl6f3/make-geometry-statements.feature`,
with its generator `gen.py` and runner copy `runold.sh` beside it. The old cases
were run and pass. Check the draft against brief 6f3 before you use it, then
put it in `features/derived/make-geometry-statements.feature`.

## Acceptance criteria

1. `uv run pytest --bin-dir=<install>` collects and passes 547 scenarios: the
   504 from earlier steps and the 43 of step 6f3.
2. `uv run ruff check`, `uv run mypy` and `uv run ruff format` pass.
3. Nothing in `src/` or `osm-3s_testing/` changed.
4. No scenario without an old case, and no unit tests.
5. The proof below and the proof of brief 6f3 are in your report.

## The proof

1. Run the full suite before your change to the framework, and show that the
   504 earlier scenarios still pass after it.
2. Show that the comparison fails, with a clear message, for each of these
   changes, made in a scratch copy of a 6f3 scenario's query: one changed
   coordinate of a `vertex`, one vertex removed, a point in place of a line,
   and one `linestring` of a polygon removed. Show the messages.
3. Show the parse errors for a `point` inside a `linestring`, a `vertex` next
   to a `group`, and a `point` inside a `way`, by parsing a short text in a one-off script. Do not add it to the
   repository.
4. The proof of brief 6f3, items 3 to 5.

Report what you ran and what it printed. Label anything you only read as
unconfirmed. Keep the report short.

## Files in scope

- `tests/query/lib/xml_result.py`, `tests/query/lib/xml_geometry.py` and
  `tests/query/lib/differences.py`
- `tests/query/plan.md`, section "Derived elements"
- `tests/query/features/derived/make-geometry-statements.feature`

## Stop and report

Stop and report instead of deciding if:

- the expected results hold a geometry form this brief does not describe;
- the change needs other parts of the framework than the files in scope;
- an earlier scenario fails after the change;
- anything that brief 6f3 lists under "Stop and report" happens.

Do not commit. The main session commits. You cannot ask the user anything.
