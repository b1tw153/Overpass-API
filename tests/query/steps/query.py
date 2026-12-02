"""Steps that run queries and check how they ended."""

import re
from pathlib import Path

import pytest
from pytest_bdd import parsers, then, when

from lib.database import Database
from lib.interpreter import run_interpreter
from lib.osm3s import (
    VERBOSITY_OPTIONS,
    run_osm3s_query,
    run_osm3s_query_through_dispatcher,
)
from lib.run_record import Outcome, RunRecord, require_outcome
from lib.run_settings import RunSettings
from lib.scenario_file import read_scenario_file

_OPTION_PATTERN = "|".join(re.escape(option) for option in VERBOSITY_OPTIONS)


@when(
    parsers.re(rf"I run the query with osm3s_query(?: (?P<option>{_OPTION_PATTERN}))?"),
    target_fixture="run_record",
)
def run_query_with_osm3s_query(
    bin_dir: Path,
    database: Database,
    run_settings: RunSettings,
    docstring: str,
    option: str | None = None,
) -> RunRecord:
    return run_osm3s_query(
        bin_dir, database.path, docstring, run_settings.start_run(), option
    )


@when(
    parsers.re(
        r'I run the query from the file "(?P<name>[^"]+)" with osm3s_query'
        rf"(?: (?P<option>{_OPTION_PATTERN}))?"
        r"(?:, preceded by the line '(?P<line>[^']*)')?"
    ),
    target_fixture="run_record",
)
def run_query_from_the_file_with_osm3s_query(
    request: pytest.FixtureRequest,
    bin_dir: Path,
    database: Database,
    run_settings: RunSettings,
    name: str,
    option: str | None = None,
    line: str | None = None,
) -> RunRecord:
    query = read_scenario_file(request.node.obj, name, "query")
    if line is not None:
        query = f"{line}\n{query}"
    return run_osm3s_query(
        bin_dir, database.path, query, run_settings.start_run(), option
    )


@when(
    "I run the query with osm3s_query through the dispatcher",
    target_fixture="run_record",
)
def run_query_with_osm3s_query_through_dispatcher(
    bin_dir: Path, run_settings: RunSettings, docstring: str
) -> RunRecord:
    return run_osm3s_query_through_dispatcher(
        bin_dir, docstring, run_settings.start_run()
    )


@when(
    parsers.parse(
        'I run the query from the file "{name}" with osm3s_query through the dispatcher'
    ),
    target_fixture="run_record",
)
def run_query_from_the_file_with_osm3s_query_through_the_dispatcher(
    request: pytest.FixtureRequest,
    bin_dir: Path,
    run_settings: RunSettings,
    name: str,
) -> RunRecord:
    query = read_scenario_file(request.node.obj, name, "query")
    return run_osm3s_query_through_dispatcher(bin_dir, query, run_settings.start_run())


@when("I run the query with the interpreter", target_fixture="run_record")
def run_query_with_the_interpreter(
    bin_dir: Path, run_settings: RunSettings, docstring: str
) -> RunRecord:
    return run_interpreter(bin_dir, docstring, run_settings.start_run())


@then("the query completes")
def the_query_completes(run_record: RunRecord) -> None:
    require_outcome(run_record, Outcome.COMPLETED)


@then("the query fails statically")
def the_query_fails_statically(run_record: RunRecord) -> None:
    require_outcome(run_record, Outcome.STATIC_FAILURE)


@then("the query fails at runtime")
def the_query_fails_at_runtime(run_record: RunRecord) -> None:
    require_outcome(run_record, Outcome.RUNTIME_FAILURE)


@then("the query completes with a runtime error")
def the_query_completes_with_a_runtime_error(run_record: RunRecord) -> None:
    require_outcome(run_record, Outcome.COMPLETED_WITH_RUNTIME_ERROR)
