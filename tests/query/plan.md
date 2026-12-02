# Query Results Test Suite: Plan

Status: the framework runs XML queries with `osm3s_query` on base, meta and
attic databases. No case of the old suite has been migrated yet. See "What went
wrong" under "Implementation".

## Purpose

This suite tests the results of Overpass QL queries. It will replace the parts
of the old test suite that check query results.

The old suite is the upstream test suite in `src/test-bin/` and
`osm-3s_testing/`. The fork restored it, and CI runs it. It is written in bash.
It compares output byte for byte against stored files. CI decides whether it
passed by searching the log for words such as `FAILED`. This makes the suite
brittle. A harmless change in output, such as whitespace, fails a test. A
change in a log message can hide a real failure.

The new suite checks the meaning of the output instead of its exact bytes. It
reports a clear pass or fail for each test case.

## Scope

The suite covers:

- Base, meta and attic databases. A base database holds the current elements
  only. A meta database also holds metadata such as version, timestamp, user and
  changeset. An attic database also holds earlier versions of elements, so
  queries can ask about past dates.
- The output formats XML, JSON, CSV and popup. The custom format is excluded,
  because its content depends on server templates outside the query.
- Failed queries, including queries that crash or never finish.

The suite does not test the CGI programs as such. Examples are JSONP callbacks,
the `redirect` parameter and the `url` parameter. These belong to a separate
CGI test group. When a scenario runs the interpreter, the suite still sets its
request headers and can check all of its output, including its response
headers.

## Tools

The tests are written in Gherkin. Gherkin is a plain-text format for test
cases. Each test case is a scenario. A scenario is a list of steps. Each step
starts with a keyword:

- `Given` sets up the starting conditions.
- `When` performs the action under test.
- `Then` checks the outcome.

`And` and `But` continue the previous kind of step. Scenarios are grouped in
files with the extension `.feature`.

The runner is pytest-bdd, version 9. pytest-bdd is a plugin for pytest,
the standard Python test runner. It turns each scenario into a pytest test.
Step definitions are Python functions that carry out each step. Version 8 is
the first version that supports tables and multi-line text in steps. This suite
depends on both. The suite also reads two registries of pytest-bdd that are not
public API, in `lib/scenario_tags.py` and `lib/automatic_markers.py`. They were
checked against version 9.0.1, so the version is pinned below 10. Collection
fails with a message if they no longer give a scenario its steps.

We chose pytest-bdd over behave, the other common Python runner for Gherkin.
pytest-bdd gives us pytest's test selection, fixtures, command-line options,
parallel runs and reports. Nominatim made the same move from behave to
pytest-bdd in its release 5.2.0. osm2pgsql uses behave. OSRM uses cucumber-js,
which is JavaScript. All of these use the same Gherkin format, so maintainers
who know those projects can read and write these tests.

All support code is Python. The tests run with `uv run pytest`.

## Layout

The suite lives in the fork at `tests/query/`.

| Path | Contents |
| - | - |
| `pyproject.toml` | The Python project, with pytest and pytest-bdd, and the settings of ruff and mypy |
| `uv.lock` | The exact versions of all dependencies, written by uv |
| `conftest.py` | The `--bin-dir` option, the checks of tags and the automatic markers |
| `test_features.py` | Collects every feature file |
| `features/` | The `.feature` files |
| `steps/` | Step definitions |
| `generators/` | Python programs that generate test data |
| `tools/` | Scripts that write files of the suite from the old suite, such as the queries and expected results of the old `areas` cases. They are checked like the other code |
| `lib/` | Support code: the query runner, the database builder, the output parsers and the comparison. It holds no Gherkin |
| `known-failures/` | Lists of test cases that are known to fail |
| `coverage.md` | A measurement of the code that the old `statements` runner executes at data sizes 40, 200 and 2000 |
| `briefs/` | The brief of each migration step, kept as a record of what each implementer was asked to do |

The tests use Overpass binaries that are already built. The option `--bin-dir`
names the directory that holds them. In CI, this is the install directory of the
existing build step.

To run a subset, select scenarios with `-m` and the automatic markers of
"Automatic markers". Pytest then collects all scenarios and runs only the
selected ones, so a selection takes the time of its scenarios and not of the
whole suite. For example:

```
uv run pytest --bin-dir=<install directory> -m attic
uv run pytest --bin-dir=<install directory> -m "interpreter and json"
uv run pytest --bin-dir=<install directory> -m "areas and not interpreter"
uv run pytest --bin-dir=<install directory> -m "not slow"
```

On one machine, the whole suite of 690 scenarios took 150 seconds. `-m csv`
took 9 seconds for 30 scenarios, `-m attic` 49 seconds for 70, and
`-m "areas and not interpreter"` 8 seconds for 38. `pytest --markers` lists
the markers.

### Feature files

The feature files are grouped in directories by feature of the query language.
Each directory holds one feature file per topic. For example:

```
features/
  output/       modes.feature, formats-json.feature, formats-csv.feature, count.feature
  filters/      tags.feature, bbox.feature, ids.feature, users.feature
  recursion/    members.feature, way-links.feature
  sets/         union.feature, difference.feature
  areas/        area-filter.feature, is-in.feature
  history/      date.feature, diff.feature, adiff.feature
  derived/      make.feature, convert.feature
  limits/       maxsize.feature, run-time-limit.feature
  syntax/       static-errors.feature
```

`syntax/` holds parse errors and static errors. `limits/` holds the query's own
limits, such as `[maxsize:]`, and the run time limit. A check that a query
completes stays in the feature of the language element under test. The other
names are examples. The directories will settle as the old runners migrate.

This grouping lets a maintainer who changes a feature find its tests in one
place. The old suite is grouped by runner instead. One runner mixes many
features, and one feature appears in several runners. The migration is also
temporary, so the grouping should not follow it.

There are no directories for the binary or the database type. The same feature
can be tested with both binaries and with all three database types. The steps
of each scenario already name them. A split by binary or database type would
scatter the tests of one feature.

### Tags and markers

A Gherkin tag is a word that starts with `@` and stands on the line before a
scenario. pytest-bdd turns each tag into a pytest marker. A marker is a label on
a test that `-m` can select, as in `-m "not slow"`. A hook in pytest-bdd,
`pytest_bdd_apply_tag`, lets the suite handle a tag in its own way instead.

The suite allows four tags and no others:

| Tag | Number per scenario | Purpose |
| - | - | - |
| `@id:Q0001` | Exactly one | A stable ID for reports and for the known-failure list |
| `@old:osm3s_query-22` | Zero or more | The case or cases in the old suite that this scenario replaces |
| `@issue:807` | Zero or more | The issue whose bug this scenario tests |
| `@slow` | Zero or one | Marks a long scenario for selection |

pytest-bdd merges identical tags before the suite sees them, so a tag written
twice on one scenario counts once. An unknown tag fails collection. Collection is the phase in which pytest gathers
the tests before it runs them. This keeps a misspelled tag from doing nothing
without notice.

`@id`, `@old` and `@issue` are data, not markers. The hook reads them into the
properties of the scenario. Without the hook, every ID would become its own
pytest marker, and each would need to be registered.

- `@id` names the scenario in reports and in the known-failure list.
- `@old` keeps the link to the old suite. An option such as
  `--old-runner=osm3s_query` selects or reports all scenarios that replace one
  runner. This helps decide when the runner can be retired.
- `@issue` links a bug-fix scenario to its issue. Tests from pull requests build
  up over time, and the tag traces each one back to its bug.

#### Scenario IDs

An ID is `Q` followed by a four-digit number, numbered across the whole suite.
A number is never reused, even after its scenario is deleted. An ID carries no
meaning. A scenario keeps its ID when its file moves or its title changes. A new
scenario takes the next free number.

Collection fails if a scenario has no ID, if two scenarios share an ID, or if
the known-failure list names an ID that does not exist. Two pull requests can
pick the same next number. The duplicate check in CI catches this, and one of
the pull requests renumbers before it merges.

Two scenarios in one feature file must not share a title. pytest-bdd 9.0.1
collects them as one test, and the later scenario replaces the earlier one
without a warning. The check for repeated IDs cannot see this, because the
replaced scenario never reaches it. So collection reads the titles from the
feature files and fails if one repeats within a file. The message names the
file and the title. The same title in two different feature files is allowed,
because pytest-bdd collects both.

#### Automatic markers

Some markers come from the scenario itself, not from tags. At collection, a hook
reads the path and the steps of each scenario and adds:

| Marker | Comes from | Values |
| - | - | - |
| The feature directory | The first directory under `features/` | `areas`, `control`, `derived`, `filters`, `history`, `invocation`, `limits`, `output`, `recursion`, `sets`, `syntax` |
| The binary | The `When` and `Given` steps that run a binary | `osm3s_query`, `interpreter` |
| The database type | The database steps | `base`, `meta`, `attic` |
| The output format | The `Then` steps that check a result | `xml`, `json`, `csv`, `html` |

No step checks popup output, so no scenario has a popup marker. The `html`
marker comes from the step that checks the HTML error page.

A maintainer can then run the tests that a change affects, for example
`-m attic` after a change to attic code, or `-m csv` after a change to CSV
output. These markers cannot disagree with the steps, because they come from the
steps. For the same reason there are no hand-written tags for the binary or the
database type.

All scenarios are collected through one test module, so pytest cannot select
them by directory. The directory marker restores that, as in `-m filters`.

`@slow` is the only hand-written tag for selection. Nothing in the steps shows
that a scenario is slow.

How the markers are built:

- The hook is `pytest_collection_modifyitems` in `conftest.py`. The code that
  derives the markers is in `lib/automatic_markers.py`.
- The hook reads the steps that pytest-bdd parsed for the scenario, background
  steps included, not the feature file. For each step it finds the step
  definition that matches the step type and text. The markers come from that
  definition, not from the words of the step.
- The table `STEP_MARKERS` in `lib/automatic_markers.py` lists every step
  definition with the markers it gives. A step that gives none has an entry
  with no marker. The database steps give the value of the group `kind` of
  their pattern, which is `base`, `meta` or `attic`.
- A scenario gets every value that its steps show, each once. The clone step
  runs `osm3s_query`, so it gives `osm3s_query`. The steps that build a
  database, such as an import, the areas and the dispatcher, run no query
  binary and give no binary marker.
- A scenario whose steps show no value of a kind gets no marker of that kind.
  A scenario that checks only standard error has no format marker.
- A step definition that has no entry in the table fails collection. The
  message names the scenario, the step and the step definition. So a new step
  cannot be missed without notice. The author of the step must decide which
  markers it gives. The same happens if a step matches no step definition or
  more than one.
- A feature file outside the directories of the marker table also fails
  collection.
- The markers are registered with one-line descriptions in `pytest_configure`,
  so `pytest --markers` lists them and `--strict-markers` accepts them. The
  marker `slow` is registered in `pyproject.toml`.

## Test data

Each scenario builds its own database in a temporary directory. Scenarios do not
share databases. This keeps each scenario independent of the others. If imports
turn out to be slow, we can add sharing later, based on a measurement.

A scenario describes its starting data in one of three ways.

The first way is a docstring. A docstring is a block of text inside a step,
between lines of three double quotes. The docstring holds OSM XML, which is the
format that `update_database` reads. Metadata such as version and timestamp is
written as XML attributes.

```gherkin
Given a meta database with
  """
  <osm>
    <node id="1" lat="51.0" lon="7.0" version="1" timestamp="2013-07-01T09:00:00Z"
          changeset="1" uid="42" user="foo">
      <tag k="amenity" v="cafe"/>
    </node>
  </osm>
  """
```

The second way names a generator. A generator is a program that writes OSM XML.
The step gives the generator's command-line arguments as one string, in the
order the generator takes them, as in the old runners' command lines. The suite
splits the string as a POSIX shell does. So `''` is an empty argument, which the
`statements` runner passes to `generate_test_file` as its case name, as in
`"40 '' 10000000000"`.

```gherkin
Given a base database generated by "generate_test_file" with the arguments "40"
```

A change can come from a generator in the same way, as a `Given` or a `When`:

```gherkin
When the change generated by "generate_test_file_meta" with the arguments "40 diff"
```

A generator can be a Python program in `generators/`. It can also be one of the
generator binaries from the old suite, such as `generate_test_file` or
`generate_test_file_meta`. These binaries are built in CI with the rest of the
code, and they depend on almost none of the code under test. We will not write
new generators in C++.

The third way names a file beside the feature file, for data too long for a
docstring:

```gherkin
Given a base database from the file "implicit-areas.osm"
```

The path is relative to the directory of the feature file and must stay inside
`features/`. The file is imported exactly as a docstring would be, including the
check of the element order. Queries and expected results can come from files in
the same way.

Some old cases need an area database that is empty. The old `implicit_areas`
runner creates the empty files `area_tags_local.bin` and `area_blocks.bin`
before the import, and the queries of `is_in` and the `area` filter fail without
them. The step `And an empty area database`, after the database step, creates
them.

The word `base`, `meta` or `attic` in the step selects the database type. It
sets the flags for `update_database`: none, `--meta` or `--keep-attic`. One step
definition covers the three types, because only the flag differs. The database
keeps its type, so later changes use the same flag.

The test data lists nodes first, then ways, then relations, as real data does.
In an OSM change file the order holds across its `create`, `modify` and
`delete` blocks. `update_database` silently drops a node that comes after a way
in a change, so the suite rejects test data in any other order before it runs
`update_database`. The error names the starting data or the number of the
change, and the element that is out of order.

After the starting data, a scenario can apply changes. Each change is a
docstring in OSC format, the OSM change format. Changes apply in order. This is
how a scenario builds the history of an attic database. It also lets a scenario
query a meta database before and after a change.

```gherkin
And the change
  """
  <osmChange> … </osmChange>
  """
```

The change step works as a `Given` or a `When`, so a scenario can run a query,
apply a change and run the query again. A step that needs a database fails with
a clear message when no database step came before it.

A change can also come from a file beside the feature file, as in
`And the change from the file "vlt/diff_1.osc"`. It works as a `Given` or a
`When`, like the docstring form, and applies the file unchanged. A missing file
fails the step with a message that names the file.

A database can be cloned with `osm3s_query --db-dir --clone`, without other
options. The step `When I clone the database with osm3s_query` creates a new
directory `clone/` in the directory of the scenario, runs the command into it
and records the run like a query, so that "the query completes", "standard
output is empty" and "standard error is empty" apply. If the run completes, the
clone is the database of the later steps. The same step works as a `Given`. It
then fails and shows the run record unless the run completes with an empty
standard error once remarks are removed. The program aborts if the directory
does not exist, so the step creates it.

Area queries need an area database. A step builds it from a rules file, with `osm3s_query --rules`, as `src/bin/rules_loop.sh` does on a server.
The suite does not build areas with a C++ test program, as the old `areas`
runner does with `make_area create`. A C++ generator for area fixtures would
be new C++ test code, and this plan writes no new generators in C++.
`rules_loop.sh` runs `osm3s_query --rules` without `--db-dir`, so through the
dispatchers. The step runs `osm3s_query --db-dir --rules` instead, without
dispatchers, because a run on the build v0.7.62.11 showed that this works and
gives the same areas:

- Both ways ran the `make-area` statements of `make_area create` as a rules
  file on the data of `generate_test_file_areas 40 input`. Both completed with
  exit status 0 and wrote `areas="mock-up-init"`.
- The old C++ programs `make_area 1` to `make_area 4` then gave output equal to
  their old expected results, on the areas of either way and on the areas of
  `make_area create`.
- The area files differ byte for byte between the ways, and also between two
  identical runs with `--db-dir`. Their bytes are not deterministic, so only
  query results are compared.

The step names its input with a noun phrase and holds the rules in a
docstring, like the change step:

```gherkin
Given a base database generated by "generate_test_file_areas" with the arguments "40 input"
And the areas built from the rules
  """
  <osm-script>
  <query type="relation"><has-kv k="multpoly"/></query>
  <foreach into="pivot">
    <union>
      <recurse type="relation-way" from="pivot"/>
      <recurse type="way-node"/>
    </union>
    <make-area pivot="pivot"/>
  </foreach>
  </osm-script>
  """
When I run the query with osm3s_query
  """
  <area-query ref="2400000121"/><print/>
  """
```

The rules in this example are shortened. The step works as follows:

- It runs `osm3s_query --db-dir=<database> --rules` with the docstring on
  standard input.
- Like the change step, it works as a `Given` or a `When`. It needs a database
  step before it, and it can run again after a change.
- `--rules` turns the query's own timeout off. The run is bounded by the suite's
  time limit and output limit, as every run is.
- The run must complete, and standard error must hold nothing once remarks are
  removed. Otherwise the step fails and shows the run record. So a broken area
  build is never mistaken for a wrong query result.
- The areas get the database timestamp `mock-up-init`, so an expected result
  writes `areas="mock-up-init"` in its header.

The scenarios of the old `areas` cases use the same rules. They are the
`make-area` part of `make_area create` in
`src/overpass_api/statements/make_area.test.cc`, lines 112 to 153, translated
to XML with one element for each C++ statement and the same attributes. They
build an area for each way tagged `triangle` or `shapes` and for each relation
tagged `multpoly`. The rules are 21 lines long, so a docstring is enough.
Reading rules from a file waits until a case needs it.

## Running queries

The suite runs queries with two binaries:

- `osm3s_query`. The dispatcher is the Overpass process that manages access to
  the database for concurrent readers and writers. The old suite runs
  `osm3s_query` in three ways, and the suite supports each of them:
  - With `--db-dir`. It reads the database files directly. No dispatcher runs.
    Almost all old cases use this way.
  - Without `--db-dir`, through a running dispatcher. The old case
    `osm3s_query_18` does this.
  - Without `--db-dir` and without a dispatcher. The query then fails because
    the dispatcher is turned off. The old case `osm3s_query_1` tests this.
- `interpreter`, the CGI program that serves queries on a web server. It needs a
  running dispatcher.

The `When` step names the binary and holds the query in a docstring.

```gherkin
When I run the query with osm3s_query
  """
  node[amenity]; out;
  """
```

A query can also come from a file beside the feature file, as in
`When I run the query from the file "nesting-limit.ql" with osm3s_query through the dispatcher`.
The file is passed unchanged as standard input. Only the forms that a case needs
exist. The form with `--db-dir` works as the docstring form does, with the same
optional `--verbose`, `--concise` or `--quiet`, as in
`When I run the query from the file "delta_test.ql" with osm3s_query --concise`.

The form with `--db-dir` from a file can also put one line in front of the
file, as in
`When I run the query from the file "attic/query.ql" with osm3s_query --concise, preceded by the line '[date:"2013-07-01T09:01:00Z"];'`.
The query is the line, a newline and the file, as `echo` and `cat` write them.

The interpreter has its own form, with the query in a docstring:

```gherkin
When I run the query with the interpreter
  """
  foo;
  """
```

The step runs `cgi-bin/interpreter` through the same runner as `osm3s_query`,
with the same time and output limits, and with the request that "Interpreter
requests" describes. The query goes into the body of a POST request as
`data=<query>`. The suite form-encodes the query, with `+` for a space and
`%XX` for every other character that is not a letter, a digit or one of `_.-~`.
The old runner sends the raw body, with a trailing newline, and sets no
variable. A run of cases 1 to 10 of the old `interpreter` runner showed that
the interpreter writes the same output for both requests. The step needs a
dispatcher that the scenario started.

The other form, `When I run the query with the interpreter using GET`, is not
built yet. Each form has its own step definition. The steps that check results
read only the run record, so they do not depend on the binary.

No test builds C++ statement objects directly. The cases of the old
`statements` runner become queries in the XML query language that run with
`osm3s_query --db-dir`. The old test programs read the database files directly,
without a dispatcher and without CGI, and this is the way of running a query
that comes closest to them. They test statement classes, and each XML element
builds one statement class with its attributes, so a C++ statement translates
to XML one to one. QL does not: for example, `way(1000);` builds a query with an
ID filter, not the `Id_Query_Statement` that the old program builds.

The old programs often loop over a range of IDs, with bounds that depend on the
data size. At size 40 most of these IDs do not exist, and every query for a
missing ID takes the same path that finds nothing. The translation therefore
keeps the IDs that exist at size 40, plus one ID that the loop probes and that
does not exist, so that the path for a missing ID is still covered once. A
comment above the scenario names the C++ lines it translates and says that the
loop is reduced to size 40. `coverage.md` shows that the loop bounds are the
main part of the old programs that depends on the size.

Some programs, mostly in `query.test.cc`, build the same set a second way into
named sets, for example through `<item set="a"/>`, and compare the two sets in
C++ code. If they differ, the program prints `Sets "_" and "b" differ:` and the
second set, which the expected result never contains, so the old case fails.
XML has no statement that compares two sets. The translation keeps the second
form exactly as the program builds it. Then it computes the symmetric
difference of the two sets with two `<difference>` statements and a `<union>`,
and prints it. When the sets are equal, that print writes nothing, so the
expected result stays the generator's. When they differ, it writes the elements
that differ, and the scenario fails as the old case does. The failure shows the
differing elements instead of the whole second set. This keeps one query and one
scenario per old case and needs no new step.

The old cases `make_area_1` to `make_area_3` of the `areas` runner call
`evaluate_grid` in `make_area.test.cc` for a list of grids. For each grid
point it runs a `Coord_Query_Statement` and counts the areas of the result.
At the first point of a grid whose result holds an area, it also prints the
result. At the end of the grid it writes the counts as rows, with the north row
first. No query writes this format, so the translation is a query with the
same steps, and the expected result has one `count` element for each point:

```xml
<coord-query lat="1.0000000" lon="2.0000000" into="c"/>
<difference into="a">
  <item set="c"/>
  <query type="way"><item set="c"/></query>
</difference>
<print mode="count" from="a"/>
<if>
  <eval-and>
    <eval-not><eval-set-count from="printed" type="deriveds"/></eval-not>
    <eval-set-count from="c" type="deriveds"/>
  </eval-and>
  <print from="c"/>
  <item from="c" into="printed"/>
</if>
```

- The block is repeated for each point, in the order of the C++ loops. Before
  the points of each grid, `<union into="printed"/>` empties the set `printed`.
  It records whether the grid has printed, as `areas_printed` does.
- The result of `coord-query` holds the areas that contain the point and also
  the closed ways that cover it. A run of the query of case 1 on the build gave
  55 points with a covering way and no area, and 612 with both. The old grids
  count areas only, as `evaluate_grid` counts `default_->areas`. So the
  query keeps the result in the set `c` and counts the set `a`, which is the
  result without its ways. The `query` inside the `difference` writes the
  default set, which is why the result is not kept there. The `count`
  element has 0 for `nodes`, `ways` and `relations`, and the same number
  for `areas` and `total`. The whole element follows from the old grid. This
  adds no check that the old case did not have. The `print` still writes the
  whole result, ways and areas, as the C++ `Print_Statement` does.
- The condition is `!areas_printed && !default_->areas.empty()`. The
  `eval-set-count` with the type `deriveds` counts the areas and the derived
  elements of a set. The result of `coord-query` holds no derived element, so
  the count is the number of areas. `eval-not` and `eval-and` treat 0 as false
  and any other number as true.
- `osm3s_query` rejects a query of more than 1 MiB. The points of
  `make_area_1` need 1.5 MiB, so the scenario runs one query for each of the 7
  scales of the old case, one after the other, with one expected file for each
  query. The scenario stays one scenario. The queries of `make_area_2` and
  `make_area_3` are one file each.
- The script `tools/make_area_queries.py` writes the queries. It repeats the
  `double` arithmetic of the loops and the seven decimals of the output, and it
  fails if a query is longer than 1 MiB. The script
  `tools/convert_make_area_expected.py` converts the old expected files. Each
  grid becomes one `count` element for each point, from the south row to the
  north row. The printed elements follow the `count` element of the first
  point with an area. With the option `--check` it converts the new files back
  and fails unless this gives the old files byte for byte.

### The dispatcher

A scenario that runs the interpreter starts a dispatcher on its own database. It
stops the dispatcher at the end. An area query through the interpreter also
needs the area dispatcher, which serves the area database.

An area query with `osm3s_query --db-dir` reads the area database directly
and needs no dispatcher. A scenario that runs `osm3s_query` through a
dispatcher starts and stops it in the same way as for the interpreter.

The suite starts `dispatcher --osm-base --db-dir=<database>` and stops it with
`dispatcher --terminate`, as the old runner does. For a meta database it adds
`--meta`, as the old `interpreter` runner does. A base database gets no further
option, as in the old `osm3s_query` runner. No old case runs a dispatcher on an
attic database, so the step fails for one. It builds no isolation from
other dispatchers, because its main use is CI. Runs of the build v0.7.62.11 and
the source show two limits:

- Only one `osm_base` dispatcher can run on a machine. It creates the shared
  memory object `/osm3s_osm_base`, whose name is the same for every database,
  and fails to start if the object exists. So scenarios with a dispatcher run
  one at a time.
- The dispatcher puts a Unix socket at `<database>/osm3s_osm_base`. A socket
  path is limited to about 107 characters, so a long temporary directory, set
  with `TMPDIR` or `--basetemp`, makes the dispatcher fail to start. The default
  temporary directory under `/tmp` is short enough.

Either failure is reported as an error in setup that names the cause.

### Interpreter requests

A CGI program receives its request through environment variables. The
interpreter reads these:

| Variable | Meaning |
| - | - |
| `REQUEST_METHOD` | GET or POST. With GET, the query comes from `QUERY_STRING`. Otherwise it comes from standard input |
| `QUERY_STRING` | The form data of a GET request |
| `HTTP_ORIGIN` | The `Origin` request header |
| `HTTP_ACCESS_CONTROL_REQUEST_HEADERS` | The `Access-Control-Request-Headers` request header |
| `REMOTE_ADDR` | The address of the client |

A scenario can set request headers before the `When` step. The step maps each
header to its variable, for example `Origin` to `HTTP_ORIGIN`.

```gherkin
And the request headers
  | Origin | https://example.org |
```

The interpreter starts with an empty environment. The suite passes only `PATH`
and the request variables. This keeps variables from the machine that runs the
tests out of the test.

These defaults apply when a scenario sets nothing:

- `REQUEST_METHOD` is `POST`. The query is form-encoded as `data=<query>` on
  standard input.
- `REMOTE_ADDR` is `127.0.0.1`.
- There is no `Origin` and no `Access-Control-Request-Headers`.

The GET form of the `When` step puts the form data in `QUERY_STRING` instead.

### The run record

The suite runs each query through a wrapper around the binary. The wrapper
records each run in a run record. The run record holds:

- The outcome. This is one of: completed, static failure, runtime failure,
  completed with a runtime error, crashed, timed out, output limit reached or
  unclassified.
- The exit status, or the signal that ended the process.
- How long the run took.
- The standard output, both as raw text and in parsed form. For the
  interpreter, the output is split into the CGI response headers and the body.
  The headers are kept both as raw text and as names and values.
- The standard error, as raw text.

A static failure means that the query fails before any statement runs. A
runtime failure means that the query fails while it runs.

The classification of the outcome reads the prefixes of the lines on standard
error, as "Failure indications" describes. The text of standard error is also
checked, as "Standard error" under "Checking results" describes.

A scenario can mix steps. For example, it can run a query, check the result,
apply a change, run the query again and check again.

### Time and output limits

A query can hang before the query's own `[timeout:]` setting takes effect.
Overpass checks that setting only while statements run. A query can also hang
while it is parsed, before or after it runs, or while areas are built, because
`--rules` turns the query timeout off. Issue #807 is an example. A deeply nested
query made `osm3s_query` repeat a parse error forever. In the old suite, only the
`regressions` runner limits how long a run can take. A hang in any other runner
blocks CI.

The suite therefore limits every run of a binary. This covers queries, area
building and generators. The wrapper starts a timer for each run. When the limit
is reached, it sends SIGTERM so that the process can exit cleanly. If the
process is still running 5 seconds later, the wrapper sends SIGKILL. The
wrapper starts each binary in its own process group and stops the whole group,
so child processes stop with it. After a binary ends by itself, the wrapper also
kills what is left of its group, so a stray child cannot hold the output open.
The
outcome in the run record is then "timed out", and the test fails. The run
record keeps the output and standard error captured up to that point.

The default limit is 60 seconds. This is the limit of the old `regressions`
runner. Most scenarios use small data and should finish in well under a second.
The pytest option `--query-timeout=<seconds>` changes the default for a whole
test run, for example on a slow machine.

A scenario can raise the limit with a step. The step must come before any step
that runs a binary. The import of the starting data is a run too, so the step
comes before the database step. A step in the wrong place fails the scenario. It
applies to every later run in the scenario.

```gherkin
Given each run may take up to 300 seconds
```

A scenario that needs such a step can also carry the tag `@slow`. The tag only
marks the scenario for selection, for example to skip slow scenarios with
`-m "not slow"`. It does not change the limit.

The query's own `[timeout:]` setting is part of the query language. The suite
tests it like any other feature. A scenario can set `[timeout:1]` and expect a
runtime failure. The limit of the run must be longer than any `[timeout:]` that
a scenario expects to reach. Otherwise the wrapper would stop the process before
Overpass reports its own timeout.

The suite also limits the size of the output. A runaway query can write output
without end and fill the disk before the time limit is reached. The wrapper
stops reading output past the limit and kills the process. The test then fails.
The limit is 10 MiB each for standard output and standard error. This is the
limit of the old `regressions` runner, which sets `ulimit -f 10240`, in units
of 1024 bytes, for every file a test writes. The other old runners have no
limit. Standard error needs a limit too, because a query can write the same
error to it without end. The largest expected result in the old suite is about
1 MB, so the limit is far above any expected output. The outcome in the run
record is then "output limit reached", and the test fails.

Some old cases would reach the limit. `osm3s_query_58` to `_60`, `_62` to `_64` and
`_68` print inside four nested `foreach` loops with `[timeout:1]`. The old
runner throws their standard output away and compares only standard error.
Runs on the build, with `osm3s_query --db-dir`, gave these sizes:

| Case | Standard output | Time | Outcome |
| - | - | - | - |
| 58, 59, 60 | under 400 bytes | 0.01 s | Completed, empty bbox |
| 62 | 43 MB | 1.2 s | Timeout |
| 63 | 229 MB | 2.0 s | Timeout |
| 64 | 153 MB | 2.0 s | Timeout |
| 68 | 41 MB | 0.5 s | Completed |

So 63 and 64 would reach the limit, and the size of 62 and 68 depends on the
speed of the machine. The sizes vary between runs. In later runs, 62 wrote 43 to
84 MB, 63 wrote 229 to 250 MB and 64 wrote 153 to 185 MB.

A scenario can therefore discard standard output, as the old runner does. Like
the time limit, this is a step before the runs it applies to:

```gherkin
Given the standard output of each run is discarded
```

The step comes after the database step, because a generator run needs its
standard output. A generator run whose output is discarded fails the scenario.

The wrapper then reads standard output and throws it away, keeping only the
count of bytes. The output limit does not apply to it. The time limit still
does, and the limit on standard error too. A step that checks the output fails
the scenario, because there is no output to check. These cases check their
outcome and their standard error, which is what the old cases check.

The dispatchers are not under test in this suite, but they must not stall it.
Starting and stopping a dispatcher have fixed time limits in the suite's code. No
option or step changes them. If a dispatcher does not start or stop in time, the
suite kills it. pytest then reports the scenario as an error, not as a failed
test: an error in setup if the dispatcher does not start, an error in teardown
if it does not stop. This keeps a broken test environment apart from a wrong
result.

## Checking results

A scenario can have several `Then` steps. Each step checks one part of the run
record. pytest stops a scenario at the first failed check, so the outcome check
should come first.

### Outcome

These steps check the outcome. They are the same for every output format.

- `Then the query completes`
- `Then the query fails statically`
- `Then the query fails at runtime`
- `Then the query completes with a runtime error`

A crash, a timeout, a run that reaches the output limit or an unclassified run
always fails the test, whichever `Then` step follows. No scenario expects one of
these. `Then the query completes` fails on a query that completed with a runtime
error.

### Standard error

The old suite compares standard error in every case that has an expected
standard error, which is almost every case. Before it compares, it removes:

- every remark, that is a line that starts with lowercase letters, a space and
  `remark: `, such as `encoding remark: ` or `runtime remark: `. The lines after
  it go too, up to the next line that starts with lowercase letters, a space and
  `remark` or `error`, or with `line N:` or `After`. So `line 3: parse remark: `
  is not removed;
- the elapsed time at the start of a line, as in `After 0h0m2s: in "query", part
  5, on line 8.`, which becomes `After: in "query", part 5, on line 8.`;
- the text from ` Stack: ` to the end of the line, in any line.

These rules come from the awk and sed code of `normalize_stderr` in the old
runners, which the suite copies.

Everything else on standard error must match exactly. This includes the text of
every parse error, static error and runtime error, with its line number.

The suite checks standard error in the same way, with this step:

```gherkin
Then standard error is
  """
  line 3: static error: For the attribute "ref" of the element "id-query" the only allowed values are positive integers.
  """
```

The step removes remarks, elapsed times and stacks from the actual standard
error as the old suite does, and compares the remaining lines in order. The
expected text in the step holds only the remaining lines. An empty docstring, or
the form `Then standard error is empty`, expects no remaining lines.

For a long standard error, `Then standard error is the file "nesting-limit.err"`
reads the expected text from a file beside the feature file. The file holds the
standard error as the old suite has it, remarks included, and the step removes
them from both sides.

Remarks are removed because they are not part of the result. The old suite
does not check them either. The option `--concise` changes only the remarks.
The option `--quiet` also hides parse errors and static errors. The old
expected files of cases 13 and 17 hold an empty standard error for a query that
fails statically.

Every migrated scenario checks standard error where its old case did.

### Output

These steps check the output. Each step names the output format. Each format has
its own step definitions and its own parser. One general step that handles every
format would be harder to read and to change.

- `Then the XML result is`, and the same for `JSON`, `CSV` and `popup`. This is
  the strict check. The output must match the expected result completely.
- `Then the XML result contains` and `Then the XML result does not contain`, and
  the same for the other formats. These check single elements.
- `Then the XML header is` and `Then the JSON header is`. These check the header
  fields only.
- `Then the CGI headers are`. This checks the response headers of the
  interpreter, such as `Status:` and `Content-type:`. The headers are in a
  docstring, one `Name: value` line each. It is a strict check. A missing
  header, an extra header or a different value fails it. Names are compared
  without regard to case, and the order is not compared, as the exceptions in
  "Comparison by meaning" state. The old suite compares the headers in every
  interpreter case, because they are part of the output it compares. So every interpreter scenario has this step.
- The step `Then the HTML error page is generated by`, with a generator and
  its arguments, as for the XML step. This checks the page that the interpreter writes for a static
  error, as "The HTML error page" describes. Only the generated form exists.
  The generator is `generate_test_file_interpreter`.
- The step `Then the JSON result is generated by`, with a generator and its
  arguments, as for the XML step. This is the strict check of a JSON result, as "JSON results"
  describes. Only the generated form exists. The generator is
  `generate_test_file_interpreter`.
- The step `Then the CSV result is the file "<name>"`. This is the strict check
  of a CSV result, as "CSV results" describes. Only the file form exists. The
  old expected files are fixed files, and every scenario keeps its own copy.

The expected result comes from one of three sources:

- A docstring in the step.
- A file beside the feature file, as in
  `Then the XML result is the file "attic/init_query.osm"`.
- A generator, as in
  `Then the XML result is generated by "generate_test_file_meta" with the arguments "40 after uid=13 tags"`.

When a result step compares an interpreter run with generated output or with an
expected file, the expected text starts with the CGI headers. The old generator
`generate_test_file_interpreter` writes them, and so do the old expected files
of the interpreter, which are copied unchanged. The step splits the expected
text in the same way as the output of the interpreter and compares only the
body. `Then the CGI headers are` checks the headers in the same scenario.
Expected text without a block of headers fails the step. This applies to every
result step that compares generated output or an expected file, and only to
runs of the interpreter. A file for another run is compared as it is.

Files and generators are for large results. Some cases in the old suite expect
thousands of elements. These results still get the strict check.

If the output is not in the named format, the step fails. This catches a
scenario whose step names the wrong format. Interpreter output without a block of
response headers also fails.

### Comparison by meaning

The step parses the expected result and the actual output with the same parser.
It then compares the parsed forms. Differences in form do not count. Examples
are whitespace and the order of XML attributes. Differences in content always
count.

Everything is compared by default, including header fields and the order of
elements. Each exception must be stated with its reason.

The order is checked in full for both sort orders. With `asc`, elements are
sorted by ID within each type. With `qt`, the output follows the quadtile index,
which Overpass computes from coordinates. A node's index comes from its
position. A way's or relation's index comes from its bounding box. Within one
quadtile, most code paths sort the elements by ID. So the `qt` order is fixed
for a given build and data, and the expected result lists the elements in that
order. The `qt` scenarios test that every statement leaves each quadtile sorted
by ID. A statement that does not fails its test. That is a finding to report,
not a reason to loosen the check.

To write the expected result of a `qt` scenario, the author needs to know the
quadtile order. A small fixture can place its elements far apart, so that the
order is plain. For a large result, the expected file or the generator supplies
the order.

Coordinates are compared to seven decimal places. This is the precision at
which Overpass writes them, as in `lat="51.0000000"`. The comparison converts
each latitude and longitude to a whole number of units of 0.0000001 degrees and
compares those numbers exactly. So an expected `51.0` matches an output of
`51.0000000`, while `51.0000001` does not. A coordinate with more than seven
decimal places, a coordinate in exponent form such as `1e3`, and a value that is
not a finite number are errors. The comparison does not round them. The rule applies to every coordinate
in the output: node positions, way and relation geometry, bounds and centers.

There are three exceptions so far.

- In the CGI headers, names are compared without regard to case, and the order
  of the headers is not compared. HTTP gives no meaning to either.
- The old `statements` cases compare elements only. Their C++ test programs
  print the elements inside a bare `<osm>` element, and their expected results
  from `generate_test_file` have the same form, with no header fields. The step
  `Then the XML elements are generated by "<name>" with the arguments "<args>"`
  compares the elements, their order and their content as strictly as
  `Then the XML result is`, and ignores the header fields on both sides. The
  wording of the step shows in each scenario that the header is not compared.
  Adding a standard header to the expected results instead would put content
  into them that no old file has. The old `areas` cases are the same. Their
  outputs are bare elements, with no `osm` root and no header fields. The step
  `Then the XML elements are the file "<name>"` compares the elements of an
  expected file in the same way. If the expected text of either form does not
  start with an `osm` element, the step reads it as the content of one. The
  output of a run must still have the root and the header.
- The old case `statements` `print_5` sorts the lines of the output and keeps
  only the lines of the elements, without their children, so it checks neither
  the order nor the content. Its query writes the elements in quadtile order,
  and no generator writes that order. The step
  `Then the XML elements in any order are generated by "<name>" with the arguments "<args>"`
  compares the elements and their content, and not their order.

XML and JSON share one model of elements, because they carry the same content.
Each has its own parser, because they differ in a few ways, such as where
the error indication appears.
CSV has its own model, a list of rows. Each row is its text without the line
end, and the first row is the header when the query asks for one. The parser
cannot tell a header row from a data row without the settings of the query, as
in a query that has no header row and whose first line looks like data. It
cannot always split a row into fields either, because the separator can be
empty. So the model does not split rows. Popup has its own model of categories
and entries.

A failed check reports which elements are missing, which are extra and which
parts changed. It also reports differences in the header fields and where the
order of elements first differs. Elements are matched by type and ID. The report
starts with a line that counts each kind of difference. It is cut at 20 lines,
and each value at 200 characters, with a count of what was left out. This is necessary for large results, where a text diff would be
unreadable.

### Actions

A `[diff:…]` or `[adiff:…]` query writes actions instead of elements. Each
`action` element has a type:

- `create` holds the new element directly.
- `show_initial` and `show_final` hold one element directly, like `create`. In a
  `[diff:…]` query, a `compare` statement runs its sub-statements once in the
  mode `show_from` and once in the mode `show_to`. An output in these modes
  writes `<action type="show_initial">` and `<action type="show_final">`, as
  `prepend_action` and `append_action` in
  `src/overpass_api/output_formats/output_xml.cc`, lines 88 to 140, show.
- `modify` holds `old` and `new`, each with one element of the same type and
  ID.
- `delete` holds `old` with the last version of the element. With `adiff` it
  also holds `new` with a deleted element: `visible="false"` if the element
  was deleted, `visible="true"` if it still exists but left the result, as node
  1401 does when it moves. `print_deleted` in
  `src/overpass_api/output_formats/output_xml.cc`, lines 444 to 460, writes
  both. The element has no coordinates, no tags or members, and metadata only
  under `out meta`.

The output modes `ids`, `skel`, `tags`, `body` and `meta` change only the
elements inside the actions. A query with no change in its time range writes no
actions. Output with both actions and plain elements is an error.

An action is identified by the type and ID of its element. Actions are compared
in order, like elements. The report names missing, extra and changed actions,
and the part of a changed action that differs. Its first line counts the
actions only when either result has actions.

### Geometry

Some output modifiers add geometry to ways and relations. Runs of the build
v0.7.62.11 show the following:

- `out bb` adds a `bounds` element with the bounding box. `out center` adds a
  `center` element with the center of that box. Either one is the first child
  of the way or relation. A node never has one.
- `out geom` adds the bounding box, and `lat` and `lon` on each `nd` of a way.
  On a relation, a node member gets `lat` and `lon`, and a way member gets one
  `nd` child with `lat` and `lon` for each of its nodes, without `ref`. A
  relation member gets no geometry.
- A relation whose members are all relations gets no bounds and no center.
- If a query gives more than one of `bb`, `center` and `geom`, the last one
  applies. `out ids geom` writes the bounding box but no positions.
- `out geom` with a box, as in `out geom(50.9,6.9,51.1,7.1)`, writes the
  position of each node on a way segment that touches the box. A node it does
  not reach keeps a bare `nd`, or an empty `nd` in a way member. The bounding
  box shrinks to the part that was written.
- A global `[bbox:…]` setting writes a `bounds` element after the header, even
  when the result is empty. This element belongs to the result, not to the
  header fields. So `Then the XML result is` compares it, and
  `Then the XML header is` does not.
- Inside `diff` and `adiff` actions, the `old` and `new` elements carry the same
  geometry as plain elements. A deleted element in `new` carries none.

The parser allows each part only where the build writes it. Every coordinate
follows the seven-decimal rule above. The report names the part that differs,
such as the center of a way or the position of the third `nd`. It names at most
three positions for each element and counts the rest.

### Derived elements

A derived element is an element that a query creates instead of reading it from
the database. The `make` statement creates them, and so does `out count`.

Every element is identified by its type and its ID. For a derived element, the
type is the name that the query gives it, such as `count` or the type in a
`make` statement. Derived elements have synthetic IDs:

- `make` takes the next number from a counter. The counter starts at 1 for each
  query. A query can set the ID instead with `::id`. Either way, a scenario can
  write the expected IDs literally.
- `out count` is an output modifier. It adds one derived element of type
  `count`, with ID 0, to the output. Its tags hold the counts: `nodes`, `ways`,
  `relations`, `areas` and `total`.

Two derived elements can share a type and an ID. An example is a query with two
`out count` statements. The comparison keeps such duplicates. Overpass writes
derived elements in the order the query creates them, so their order is checked
like that of any other element. The derived-element scenarios test this
behavior. Q0099 in `features/filters/user-touched.feature` runs two `out count`
statements, so it compares two `count` elements with the ID 0.

A derived element can also have a geometry. A `make` statement gives it one
with a `set-prop` element that has the attribute `keytype="geometry"`, and a
`print` with `geometry="full"` writes it as child elements before the tags. A geometry is exactly one of four forms, and all children of one
parent have the same form:

| Form | Children |
| - | - |
| A collection | one `group` for each component, each holding one geometry |
| A line | `vertex` elements |
| A set of lines | `linestring` elements, each holding `vertex` elements |
| A point | one `point` |

A `group` is read like the derived element itself, so it can hold groups,
vertices, linestrings or a point. A `group` without children is an empty
collection. A `group` and a `linestring` have no attributes and no text. Positions follow the seven-decimal rule above. The parser rejects a
geometry child of a `node`, a `way` or a `relation`, a child in a place the
format does not allow, children of two forms side by side, a geometry after the
first tag, and an attribute other than `lat` and `lon` on a `point` or `vertex`.
The comparison checks the geometry as one part of the element, in order at every
level. The report names the first place where the expected and the actual
geometry differ, with its path, such as `geometry: linestring 1, vertex 3`. If
the shapes differ, it names the first place where they part, such as a missing
vertex or a point in place of a line.

### JSON results

The parser in `lib/json_result.py` reads the JSON that `output_json.cc` writes
and builds the same model as the XML parser, so the comparison and its reports
are the same code. It accepts only what `output_json.cc` writes. The text must
be valid JSON. A duplicate key in an object, a value of the wrong JSON type, a
key that the model does not carry, a missing key, `NaN` and infinite values
fail the parse. So do an empty `tags` object and an empty `nodes` or `members`
array, which Overpass never writes. The model holds nodes, ways and relations.
A derived element in JSON fails the parse until a case needs it.

The order of the keys in an object is form, like the order of XML attributes,
and is not compared. The order of the elements and of `nodes`, `members`,
`geometry` and the tags is content. The tags of an element are read in the
order of their object.

The mapping to the model is:

| JSON | Model |
| - | - |
| `version`, `generator` | The header fields of the same name |
| `osm3s.copyright` | The note |
| `osm3s.timestamp_osm_base` | `osm_base` of the header `meta` |
| `osm3s.timestamp_areas_base`, if present | `osm_areas` of the header `meta` |
| `lat`, `lon` of a node | Attributes |
| `timestamp`, `version`, `changeset`, `user`, `uid` | Attributes, as text |
| `tags` | The tags |
| `nodes` of a way | The node references |
| `geometry` of a way | The position of each node, `null` for none |
| `members` of a relation | The members, with their role |
| `lat`, `lon` of a node member | The position of the member |
| `geometry` of a way member | The positions of its nodes, `null` for none |
| `bounds`, `center` | The bounds or the center |

A coordinate must be a number with a decimal point. The parser keeps its text
and applies the seven-decimal rule, so no precision is lost on the way. Each
`null` in a `geometry` array is kept as a node without a position, so the
number of entries is compared. This holds also for a way member that lies
wholly outside the bounding box of `out geom`, whose `geometry` holds only
`null`. The XML output writes no `nd` child for such a member, but the suite
never compares XML with JSON.

A key `"remark"` is a remark. The strict check does not support it and fails
the parse, as it does for a `remark` element in XML. The interpreter
classification finds it, as "Failure indications" describes.

### CSV results

The parser in `lib/csv_result.py` reads the CSV that
`src/overpass_api/output_formats/output_csv.cc` writes. The model is the list of
rows in output order. A row is the text of one line without its line end. Every
character of a row is content, tabs and spaces included. CSV has no form that
can differ without a difference in content, so nothing is normalized. The
parser removes only the line ends.

The first row is the header when the query asks for one, with `true` in the
settings. The model does not record this, because the parser reads the output
alone. A report counts rows from 1, so the header row is row 1. The model does
not split a row into fields, for the reasons that "Comparison by meaning"
gives. A comparison of whole rows loses nothing, because the text of a row
holds every field and every separator.

`output_csv.cc` ends each line with the single character `\n`. It ends the
last line too, and it writes nothing else. So the parser accepts a text that is
empty, which is no row, or that ends with `\n`. Any other text fails the parse.
There is no header, no footer and no text for remarks or errors, which are
empty functions in the source. A row can be empty. A value that holds a line
break is written in quotes and gives several lines, which the model keeps as
several rows. This does not occur in the old cases. A carriage return is part
of a row, because the build writes a value that holds one as it is.

A failed check reports what differs, as for XML but by row. The rows are
aligned in order, so that one missing row does not change every row after it.
The first line counts the missing, extra and changed rows. A row of the
expected result with no partner in the output is missing, and a row of the
output with no partner is extra. Where a block of expected rows and a block of
output rows stand in the same place, they are paired in order, and a pair with
different text is a changed row. The report names each changed row with its
number and both texts, and each missing or extra row with its number and text.
The texts are written with `repr`, so that a tab and a space differ in the
report. If both results hold the same rows in another order, the report says so
and names the first row that differs. The report is cut at 20 lines, and each
text at 200 characters, with a count of what was left out, as "Comparison by
meaning" says.

The old suite compares the whole output file, CGI headers included, with
`diff -q`. The new step compares the body row by row. The step
`Then the CGI headers are` compares the headers.

### The HTML error page

The interpreter answers a static failure with `Status: 400 Bad Request` and an
HTML page. The same page, with `Status: 504`, reports a dispatcher that is
turned off. The code that writes the page is `write_html_header` in
`src/overpass_api/frontend/basic_formats.cc`, and `display_error` and
`write_footer` in `src/overpass_api/frontend/web_output.cc`. The page is:

- the XML declaration and the XHTML document type, then an `html` element with
  a `head` and a `body`. The head holds a `meta` element for the content type
  and the title `OSM3S Response`.
- the body starts with the paragraph `The data included in this document is from
  www.openstreetmap.org. The data is made available under ODbL.`, the copyright
  note. The paragraph with `Data included until` follows it only when the
  caller passes a database timestamp, and the error page passes none.
- one paragraph for each error, where the message is escaped as XML:

  ```html
  <p><strong style="color:#FF0000">Error</strong>: <message> </p>
  ```

  A remark has the same form with the word `Remark` and the colour
  `#00BB00`.

The parser in `lib/html_error_page.py` accepts only this form. It checks the
frame and reads the copyright note and the text of each error paragraph. A
paragraph of any other form, such as a remark or the timestamp, fails the parse
until a case needs it. The comparison is by meaning, as "Comparison by meaning"
describes. The note and each error paragraph are compared, and so is their
order. The white space between the elements is not. The report counts the
missing, extra and changed paragraphs, and names each with its position and
text.

### Header fields

The output of a query starts with header fields. In XML these are the `version`
and `generator` attributes, the `note` element, and the `meta` element with
`osm_base` and `areas`. In JSON they are `version`, `generator`, and `osm3s` with
`timestamp_osm_base`, `timestamp_areas_base` and `copyright`. The HTML output of
the interpreter, such as the popup format, has a "Data included until" line.

In XML, a `meta` element without an `id` is the header field. It appears at most
once and comes before the body. A `meta` element with an `id` is a derived
element, such as the result of `make meta`, and is parsed like any other derived
element.

The strict check compares every header field. Each field gets its expected value
in one of these ways:

- **Fixed text** is written literally in the expected result. Examples are
  `version="0.6"` and the copyright note.
- **`osm_base`** is the database timestamp. Overpass does not compute it. It
  writes the value that `update_database` received with `--version`. The old
  runners pass `--version=mock-up-init` to every import and change, or no
  `--version` at all, which gives an empty value. The generators that write
  expected results, such as `generate_test_file_interpreter` and
  `generate_test_file_meta`, write `mock-up-init`. The suite passes the version
  as the old runner of the case did. By default it passes
  `--version=mock-up-init` to every import and change, so that the generated
  results apply unchanged. A scenario whose old runner passed no version starts
  with the step `Given the imports have no database timestamp`. Its imports and
  changes then get no `--version`, and its expected results keep the empty
  value. The old `implicit_areas`, `attic` and `vlt` runners pass no version.
  The expected result writes the value literally.

  An earlier version of this plan passed `mock-up-init` everywhere and changed
  the empty values in the copied files. That changed the input of the old
  cases, not only the expected text. The build then writes an `areas`
  attribute that the old cases never saw, as the next point describes.
- **`areas`** is written when areas are built. It is the `osm_base` value at
  that time, so `mock-up-init`. A run of `osm3s_query --db-dir --rules` showed
  this. The expected result writes the value literally. The build also writes
  `areas` for queries at area level when no areas were built, with the value
  of `osm_base`, but only if that value is not empty. The cause is the line
  `area_timestamp = de_escape(timestamp);` in
  `src/overpass_api/dispatch/dispatcher_stub.cc`, line 336, which should read
  `area_timestamp`. The `implicit_areas` scenarios have no timestamp, as their
  old cases, so they do not show it.
- **`generator`** holds the version and source hash of the build, as in
  `Overpass API 0.7.62.11 1a2b3c4d`. A scenario cannot know these in advance. The
  expected result writes the placeholder `{build}` instead. Before parsing the
  expected result, the suite replaces the placeholder with the version and hash
  that `osm3s_query --version` writes to standard output. Its output looks like
  `Overpass API version 0.7.62.11 87bfad18…`. The placeholder takes the version
  and the first eight characters of the hash. The check still fails if the
  build writes a wrong version or none.

The old suite removes the version and hash from its output with `sed` before
comparing. The new suite checks them instead.

`{build}` is the only placeholder for now.

### Failure indications

The two binaries report failures in different ways.

The interpreter reports every failure in its output. Runs of the build
v0.7.62.11, with POST requests on a meta database, show the following. Its exit
status was 0 and its standard error was empty in every run, failed or not.

| Outcome | CGI headers | Body |
| - | - | - |
| Completed | `Content-type` of the format, no `Status` | The result |
| Static failure, such as `foo;` | `Status: 400 Bad Request`, `Content-type: text/html; charset=utf-8` | An HTML page with the copyright note and one paragraph per error, such as `Error: line 1: parse error: Unknown type "foo"`. This holds whatever the output format of the query |
| Dispatcher turned off | `Status: 504 Gateway Timeout`, `Content-type: text/html; charset=utf-8` | The same HTML page with `Error: runtime error: The dispatcher (i.e. the database management system) is turned off.` |
| Runtime failure that stops the query, such as `[maxsize:1]` or `[timeout:1]` | As for a completed query, with no `Status` | The result up to the failure, with a remark. In XML the remark is an element `<remark> runtime error: … </remark>`, at the point where the failure happened, followed by the footer. In JSON it is a key `"remark"` after the `"elements"` array. CSV has no remark. A CSV result shows only the rows written before the failure |
| Runtime error that does not stop the query, such as "Filters too weak" | As for a completed query | The full result with a remark, in the same form as above. In XML this remark came before the elements, because the error happened before `out` |

So the interpreter's outcome cannot come from its exit status. It comes from the
`Status` header and from the remark. The output does not show whether a runtime
error stopped the query or not. Both give a remark, and the elements before it
can be all of the result or part of it. In CSV a runtime error is not visible at
all.

The text of a runtime error differs between the binaries. For `[maxsize:1]` the
interpreter writes `Query ran out of memory in "id-query" at line 1. It would
need at least 0 MB of RAM to continue.`, while `osm3s_query` writes
`Query run out of memory in "id-query" at line 1 using about 0 MB of RAM.`

The old suite compares the interpreter's output in full, so the check covers the
text of each error and each remark, with its line number, and the order of the
errors. The popup format was not run, because no old case uses it.

`osm3s_query` writes no indication into its output. It writes errors to standard
error. Runs of the build v0.7.62.11 show the following:

| Outcome | Exit status | Standard output | Standard error |
| - | - | - | - |
| Completed | 0 | Complete | Remarks only |
| Static failure, such as a parse error or `[timeout:0]` | 0 | Empty | A `parse error:` or `static error:` line |
| Runtime failure that stops the query, such as `[maxsize:1]` | 1 to 4. The old cases `osm3s_query_26` and `osm3s_query_35` and `[maxsize:1]` gave 2 | The header and the footer, with no element and no text about the failure. This holds for XML, JSON and CSV | A `runtime error:` line |
| Runtime error that does not stop the query, such as `node(if:id() > 0)` | 0 | Complete | A `runtime error:` line, here "Filters too weak" |
| Crash | A signal | Any | Any |

A missing database directory also gives exit status 1, with only the header and
the footer. So does `out meta` on a base database, which writes
`runtime error: open64: … user_data.bin` to standard error.

The code suggests that a query that runs out of memory exits with status 0.
This has not been seen on the build.

The suite classifies the outcome of `osm3s_query` from the exit status, the
signal, whether standard output is empty, and the kinds of line on standard
error. Each line of standard error is classified by its prefix only. The text
after the prefix is never read. The prefixes come from
`src/overpass_api/frontend/console_output.cc`:

| Prefix at the start of a line | Kind |
| - | - |
| `encoding error: `, `line N: parse error: `, `line N: static error: ` | Static error |
| `runtime error: ` | Runtime error |
| `encoding remark: `, `line N: parse remark: `, `line N: static remark: `, `runtime remark: ` | Remark, ignored |

Any other line is ignored. The rules, in order:

- A signal that the suite did not send means the run crashed.
- A stop by the suite means the run timed out or reached the output limit.
- Exit status 0, empty output and a static error line mean a static failure.
- A non-zero exit status and a runtime error line mean a runtime failure.
- Exit status 0 and no error line mean the query completed. The output may be
  empty, as for a CSV query without a header row and without results.
- Exit status 0, output and a runtime error line, with no static error line,
  mean the query completed with a runtime error.
- Anything else is unclassified, for example a non-zero exit status without a
  runtime error line. The run record then names the evidence: the exit status,
  whether the output is empty and which kinds of error line appeared.

With the option `--quiet`, `osm3s_query` writes no error lines. A query that
fails statically then exits with status 0 and writes nothing, so these rules
classify it as completed. The scenarios of such runs have no outcome step. They
check that standard output and standard error are empty, which is what the old
cases check.

When a run discards its standard output, as "Time and output limits"
describes, "empty output" in these rules means that the run wrote no byte to
standard output. The wrapper counts the bytes it throws away.

The suite classifies the outcome of the interpreter from its `Status` header
and its remarks, because its exit status is always 0. The rules, in order:

- A signal, a stop by the suite, or output without a block of CGI headers
  count as for `osm3s_query`: crashed, timed out, output limit reached or
  unclassified.
- A non-zero exit status is unclassified. The interpreter exited with 0 in
  every run, so any other status needs a look.
- More than one `Status` header is unclassified.
- `Status: 504` means that the dispatcher was not reachable. This is a broken
  test environment, not a result. pytest reports it as an error in the setup of
  the scenario, like a dispatcher that does not start. The error names the
  cause.
- `Status: 400` means a static failure.
- No `Status` header and a remark in the body mean that the query completed
  with a runtime error. A remark is a `remark` element in XML or a `"remark"`
  key in JSON.
- No `Status` header and no remark mean that the query completed.
- No `Status` header and the `Content-type` `text/csv` mean that the query
  completed, because CSV has no remarks.
- Any other `Status` header is unclassified.

The suite finds remarks in XML and JSON. With no `Status` header and the
`Content-type` `application/osm3s+xml`, a `remark` element is a remark. With
`application/json`, the body must be a JSON object, and the key `remark` is a
remark. A body that is not a JSON object is unclassified. With `text/csv`, the
body is not read, and the query completed. A run with no `Status` header and
another `Content-type` is unclassified.

The interpreter never gives the outcome "runtime failure". Its output does not
show whether a runtime error stopped the query, so a stopped query and one that
went on both count as completed with a runtime error. CSV output has no
remarks, so a CSV query with a runtime error counts as completed. No old case
of the interpreter has a runtime error, so neither limit loses a check of the
old suite.

## Known failures

A known failure is a test case that fails for a reason we accept for now. A case
goes on the known-failure list only when the query, the data and the expected
result are correct, the code fails, and the maintainers agree.

The list names each case by a stable ID, not by its title. Titles may change.
The ID is a Gherkin tag on the scenario.

We do not mark known failures inside the test, for example with pytest's
`xfail` marker. Such a marker would need an edit when the code is fixed. The
list for the old code stays correct after a fix.

## CI

The CI workflow, `.github/workflows/ci.yml`, builds Overpass and installs it
with the prefix `$GITHUB_WORKSPACE`, so the binaries are in
`$GITHUB_WORKSPACE/bin`, `cgi-bin` and `test-bin`. After the build, two steps
run the two suites:

1. The old `run_testsuite.sh` step, unchanged apart from its name. The
   maintainers decide whether and when the new suite replaces it.
2. The new suite, from `tests/query`:

   ```
   uv run --locked pytest --bin-dir="$GITHUB_WORKSPACE"
   ```

   The step `astral-sh/setup-uv` installs uv before it. uv installs Python and
   the locked packages. `--locked` makes the step fail if `uv.lock` does not
   match `pyproject.toml`, instead of updating the lock in CI.

The new suite runs when the build succeeded, even if the old suites failed. A
failure of one suite does not hide the result of the other. Neither runs when
the build failed, because there is nothing to test.

The upload of the outputs of failed tests stays for the old suites only. The
new suite reports each failure in the job log, with the message of the step
that failed, as "Checking results" describes, so it has no upload.

The CI job sets `timeout-minutes: 45` as a last limit on the whole run. Without
it, GitHub stops a hung job only after six hours. Recent runs took 8 to 12
minutes before the new suite was added, and the new suite takes about 2.5
minutes on a development machine.

## Migration from the old suite

These runners from the old suite will move to the new suite:

| Runner | What it covers |
| - | - |
| `osm3s_query` | XML queries and command-line options |
| `interpreter` | Output formats, output modes and parse errors. The CGI cases are not included |
| `output_csv` | CSV output |
| `meta` | User, user ID and `newer` filters, before and after a change |
| `attic` | Date queries, `diff` and `adiff`, across three changes |
| `vlt` | Current and attic queries, global and in a bounding box |
| `areas` | Area creation and area queries |
| `implicit_areas` | Implicit areas |
| `regressions` | The nesting limit and user-touched relations cases |
| `statements` | 13 statement types. See below |

The `statements` runner builds C++ statement objects directly and skips the
query parser. Each of its cases will become an XML query that runs with
`osm3s_query --db-dir`. Its expected results come from `generate_test_file`.

The other runners test other parts of the system, such as storage, the
dispatcher, the updaters and the XAPI translator. They stay in the old suite.
The CGI cases from `interpreter` and `regressions` also stay.

We migrate the simplest cases first, across all runners. A case is simple when
the framework can already run it, or nearly so: for example, an XML query with
`osm3s_query` on a small database. Cases that need a new part of the framework,
such as the interpreter, a generator or areas, come later. That part is built
when the first case that needs it is migrated.

The scenarios use data size 40, as CI runs the old suite. `coverage.md` reports
what the old `statements` runner executes at larger sizes. Size 40 already
executes almost all the statement code. The larger sizes add mostly code that
writes the database during the import.

Each migration starts with a list of the cases, with what each one needs. The
list decides the order.

A migrated case keeps a tag that names its old runner and case, so that a
maintainer can trace it back.

Each query keeps the language of its old case. The old `osm3s_query` cases are
written in the XML query language, which few users write today. So they test the
compact QL syntax less than they could. They are still migrated as they are,
because the migration must be faithful to the old suite. A translation would
change what some cases test: the build's own `osm3s_query --dump-compact-ql`
turns case 15 into `node();`, which gives a parse error instead of the old static
error, and case 11 has no QL form at all. Whether to translate cases to QL is
for later, after the migration.

Large files are copied as they are. The largest are the expected results of the
old `attic` runner: 56 files of 27 MB, up to 14,189 lines each, with 28 distinct
contents. Each case keeps its own copy, uncompressed, in a directory beside its
feature file, even where two copies are identical. Git stores identical files
once and similar files as deltas: the 56 files packed into 125 KB in a trial repository.
Compression would make the copies impossible to diff in a review. Sharing one
file between scenarios would couple cases that only happen to agree. Nobody can
review such a file by reading it, so a script compares each copy with the old
file and the documented changes, `{build}` and `mock-up-init`.

The old suite stays as it is. This work does not change, move or remove any of
its runners, inputs or expected results. The maintainers decide whether the new
suite replaces it. Until then, a migrated case uses its own copy of any file it
needs from the old suite.

## Implementation

Subagents write the code. A subagent is a separate Claude instance that a main
session starts for one task. The main session plans the work and checks the
result. Implementers and reviewers are Sonnet subagents.

### What went wrong

The task was to migrate the old suite. The main session did not do that task.
It set its own direction instead, without checking it with the user. It planned
six passes that built the framework one feature at a time: outcomes, limits,
change steps, standard error, `diff` and `adiff`, and geometry. Each pass added
its own hand-written scenarios and unit tests. After six passes the suite had
about 400 tests, and none of them was a migrated case. A branch that adds
hundreds of tests that the old suite does not have cannot be offered as its
replacement.

The correction:

- The hand-written scenarios and the unit tests are removed. They remain in the
  commit history.
- The migrated cases are the suite's tests. They also prove that the framework
  works, so the framework has no unit tests of its own.
- The framework code stays for now. Code that no migrated case uses is removed
  once the migration is complete.
- From now on, the work is driven by the cases. Each step migrates a group of
  cases, simplest first, and builds only what those cases need.

The plan itself also went wrong. Much of its design came from assumptions
about the old suite, not from reading it. A later session checked it against
the old runners and expected files and found:

- It said that no step checks standard error, that the text of an interpreter
  error is never checked, and that CGI headers are checked only when relevant.
  The old suite compares all three in almost every case.
- It derived `osm_base` from the timestamps in the data, with format checks
  and an override step. The old runners simply pass `mock-up-init`. The
  mechanism solved a problem that the old suite does not have, and
  `tests/CLAUDE.md` excused it with the false claim that the old suite does not
  check `osm_base`.
- It decided, without a reason, that the `statements` cases run through the
  interpreter.
- It said that the suite runs `osm3s_query` only with `--db-dir`. Two old cases
  run it otherwise.
- It planned parts that no old case needs: the popup format, header-only
  checks, GET requests and CGI request headers. They stay until the sweep for
  unused code at the end.
- It never listed the old cases. So it missed cases that the old runners skip,
  a check that is commented out, and cases that check less than they seem to.

These points are corrected in this plan.

All of these failures have one cause. The work started from an idea of what a
good test suite should be, not from the old suite. The design came first, and
the list of old cases was never made. With no migrated case, nothing tested the
design against the old suite. The framework's own tests were written to the
design, so they confirmed it instead of checking it. The plan described the
suite in the present tense, with no mark of what was decided, read, observed or
assumed. So each assumption, once written, became an authority for later
decisions and later sessions.

### Order of work

1. List the cases of the old runners, with what each one needs.
2. Migrate the cases that the framework can already run.
3. For the next group of cases, build the part of the framework they need, then
   migrate them. Repeat until every runner is migrated.

Every runner in "Migration from the old suite" is migrated, and CI runs the
new suite, as "CI" describes.

Three kinds of part are described in this plan but not built, because no old
case needs them:

- The known-failure list, because no scenario fails today. It is built when the
  first known failure is agreed.
- The popup format, header-only checks, the `contains` and `does not contain`
  checks, the GET form of the interpreter step and the request headers step.
  They stay until the sweep for unused code at the end.
- Other forms of the built steps: rules from a file, the docstring and file
  forms of the JSON check, and the docstring and generator forms of the CSV
  check.

### For the next session

The session that wrote the framework failed its task and was replaced. This
section is for the session that takes over. Your work earns a place in this
repository only if the maintainers can accept it as a replacement for the old
suite. They will not accept new tests they did not ask for, and they will not
accept a migration they cannot check.

To earn that place:

- **Do the task you were given.** The task is to migrate the old cases. Do not
  replace it with a plan of your own. Before you start any work, say how it
  serves the task and get the user's confirmation. Bring every change of
  direction to the user before you act on it.
- **Migrate, do not invent.** Each scenario comes from one old case and carries
  a tag that names the old runner and case. Add no scenario that has no old
  case behind it. Write no unit tests for the framework.
- **Build only what a case needs.** Add framework code only when a case you are
  migrating needs it. Do not build ahead.
- **Leave the old suite alone.** Do not change, move or remove anything in
  `src/test-bin/` or `osm-3s_testing/`. Copy the files a case needs.
- **Prove each migration.** Run the old and the new case on the same build and
  show that both pass. Then break the data or the expected result on purpose
  and show that the new case fails where the old one fails. Where the new case
  is stricter, say exactly how. Report what you ran. Label anything you only
  read as unconfirmed.
- **Keep each step small enough to review.** A maintainer should be able to read
  one migrated group of cases and its framework changes in one sitting.
- **Ask only real questions.** Do not invent issues. Do not ask the user to
  decide what the build or the old suite can answer.
- **Keep evidence ahead of design.** Every statement in this plan about the old
  suite or the build names its source: an old case, a source file or a run.
  A statement without a source is marked as an assumption. Write no framework
  code until a case being migrated needs it.

The list of cases is in `migration.md`. Its "Proposed order" names the next
group to migrate. The brief of each step so far is in `briefs/`.

The state of the framework:

- It runs `osm3s_query`, with `--db-dir` and the options `--verbose`,
  `--concise` and `--quiet`, or through a dispatcher that the scenario starts.
  It runs the interpreter with a form-encoded POST request, and it checks the
  CGI headers and the HTML error page. The classification of the interpreter
  handles XML, JSON and CSV results so far. Any other result is unclassified.
- It builds base, meta and attic databases from docstrings, from files beside
  the feature file and from generators in `test-bin/`, and applies changes from
  docstrings and generators. It builds the areas of a database from rules in
  a docstring.
- It checks the outcome, standard error, empty standard output, the XML
  result, including `diff`, `adiff` and geometry, the JSON result of generated
  output and the CSV result of files. Expected results and standard error can
  come from docstrings or files, and expected XML results also from
  generators. Expected XML elements without a header can also come from a
  file.
- Imports pass `--version=mock-up-init`, or no version where the old runner
  passed none.
- It can discard standard output, and it can create an empty area database.
- It checks the tags of each scenario at collection, and a failed step names
  its scenario and the step.
- The output limits are 10 MiB.

### Roles in each pass

1. The main session writes a brief for the step. The brief names the sections of
   this plan that apply, the acceptance criteria, the files in scope and what is
   out of scope.
   A copy of each brief is kept in `briefs/`, numbered in the order of the
   steps.
   The main session writes the brief from reading the old runner and its
   files. It does not run the old cases itself. Running them is
   straightforward work, so it goes to a smaller model. The brief marks what
   it says about the old cases as read, not run.
2. An implementer subagent first runs the old cases on the build, as the old
   runner does, and checks that they behave as the brief says. If they do not,
   it stops and reports. If the main session needs the results of such a run
   before it can write the brief, a Haiku subagent runs the cases first.
   The implementer then migrates the cases, writes any framework code they
   need, and runs them. If it
   meets a design question that this plan does not answer, it stops and reports
   the question. It does not decide design on its own.
3. A reviewer subagent reviews the change. It starts with no context from the
   implementation, so it reads the code as a new maintainer would. It reviews
   against this plan and against `CODING.md`, for style, maintainability and
   readability.
4. The implementer fixes the findings. The reviewer checks the fixes once.
5. The main session runs the checks and the tests and compares the change with
   this plan.

The main session commits and pushes after each step: the implementation, each
round of fixes and the final check. The user squashes the commits later.

Design questions go to the user. The main session reports to the user after each
step. Step wordings that are still open are settled in the step that needs them.
The implementer proposes a wording, and the user decides.

### Overpass binaries

The tests need built Overpass binaries. A development session builds them once
with the same steps as CI: `osm-3s_testing/turn_testing_on.sh`, `autoreconf`,
`configure` and `make install`. The build runs in a copy of the source outside
the working tree, because `turn_testing_on.sh` edits tracked files. The tests
then use the install directory through `--bin-dir`.

## Open questions

None at present.
