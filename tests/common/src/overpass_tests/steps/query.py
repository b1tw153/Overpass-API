"""Steps that run queries against a test database."""

from pathlib import Path

from pytest_bdd import when

from overpass_tests.steps import Database, QueryResult
from overpass_tests.wrappers.osm3s_query import Verbosity, osm3s_query


@when("I run the query", target_fixture="query_result")
def when_i_run_the_query(
    docstring: str, database: Database, overpass_bin_dir: Path
) -> QueryResult:
    """Run the query in the docstring against the database.

    Passes the docstring to osm3s_query as its request without a
    dispatcher at the concise verbosity. Passes the docstring through
    unchecked, since malformed queries are test input too. Leaves the
    exit status for the scenario to judge.

    Returns the CompletedProcess object of osm3s_query for any exit
    status.
    """
    result = osm3s_query(
        overpass_bin_dir,
        database.directory,
        input=docstring,
        verbosity=Verbosity.CONCISE,
        check=False,
    )

    return QueryResult(
        "",
        result.stdout,
        result.returncode,
        result.stdout,
        result.stderr,
    )
