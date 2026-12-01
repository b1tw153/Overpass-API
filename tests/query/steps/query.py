"""Steps that run queries and check how they ended."""

from pathlib import Path

from pytest_bdd import parsers, then, when

from lib.database import Database
from lib.osm3s import run_osm3s_query
from lib.run_record import Outcome, RunRecord, require_outcome
from lib.run_settings import RunSettings


@when("I run the query with osm3s_query", target_fixture="run_record")
def run_query_with_osm3s_query(
    bin_dir: Path, database: Database, run_settings: RunSettings, docstring: str
) -> RunRecord:
    return run_osm3s_query(bin_dir, database.path, docstring, run_settings.start_run())


@when(
    parsers.re(
        r"I run the query with osm3s_query (?P<option>--verbose|--concise|--quiet)"
    ),
    target_fixture="run_record",
)
def run_query_with_osm3s_query_option(
    bin_dir: Path,
    database: Database,
    run_settings: RunSettings,
    docstring: str,
    option: str,
) -> RunRecord:
    return run_osm3s_query(
        bin_dir, database.path, docstring, run_settings.start_run(), option
    )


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
