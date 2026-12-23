"""Steps that run queries against a test database."""

from pathlib import Path

from pytest_bdd import when

from overpass_tests.database import Database
from overpass_tests.steps import QueryResult
from overpass_tests.wrappers.osm3s_query import Verbosity, osm3s_query


@when("osm3s_query runs the query", target_fixture="query_result")
def when_osm3s_query_runs_the_query(
    docstring: str, database: Database, overpass_bin_dir: Path
) -> QueryResult:
    """Run the query in the docstring against the database.

    Passes the docstring to osm3s_query as its request without a
    dispatcher at the concise verbosity. Passes the docstring through
    unchecked, since malformed queries are test input too. Leaves the
    exit status for the scenario to judge.

    Returns a QueryResult object with results from osm3s_query.
    """
    # TODO: Set a timeout so a query that never ends fails its scenario
    # instead of blocking the test run.
    result = osm3s_query(
        overpass_bin_dir,
        database.directory,
        input=docstring,
        verbosity=Verbosity.CONCISE,
        check=False,
    )

    return QueryResult(
        header="",
        body=result.stdout,
        returncode=result.returncode,
        stdout=result.stdout,
        stderr=result.stderr,
    )
