"""Steps that run queries against a test database.

Each step limits how long the query can run, so a query that never ends
fails its scenario instead of blocking the test run. The limit applies
to the executable. It doesn't change the timeout setting of the query.
"""

import subprocess
from pathlib import Path

import pytest
from pytest_bdd import parsers, when

from overpass_tests.database import Database
from overpass_tests.steps import QueryResult
from overpass_tests.wrappers.osm3s_query import Verbosity, osm3s_query

# The same as the default timeout setting of a query.
DEFAULT_LIMIT_SECONDS = 180


def _run_osm3s_query(
    query: str, database: Database, bin_dir: Path, limit_seconds: int
) -> QueryResult:
    """Run the query against the database with osm3s_query.

    Fails the scenario when osm3s_query doesn't finish within the limit.

    Returns a QueryResult object with results from osm3s_query.

    Raises ValueError for a limit that isn't positive.
    """
    if limit_seconds <= 0:
        raise ValueError(f"The limit must be positive, not {limit_seconds} seconds.")

    try:
        result = osm3s_query(
            bin_dir,
            database.directory,
            input=query,
            verbosity=Verbosity.CONCISE,
            timeout=limit_seconds,
            check=False,
        )
    except subprocess.TimeoutExpired:
        pytest.fail(f"osm3s_query didn't finish within {limit_seconds} seconds.")

    return QueryResult(
        header="",
        body=result.stdout,
        returncode=result.returncode,
        stdout=result.stdout,
        stderr=result.stderr,
    )


@when("osm3s_query runs the query", target_fixture="query_result")
def when_osm3s_query_runs_the_query(
    docstring: str, database: Database, overpass_bin_dir: Path
) -> QueryResult:
    """Run the query in the docstring for at most 180 seconds.

    Passes the docstring to osm3s_query as its request without a
    dispatcher at the concise verbosity. Passes the docstring through
    unchecked, since malformed queries are test input too. Leaves the
    exit status for the scenario to judge. Fails the scenario when
    osm3s_query doesn't finish in time.

    Returns a QueryResult object with results from osm3s_query.
    """
    return _run_osm3s_query(
        docstring, database, overpass_bin_dir, DEFAULT_LIMIT_SECONDS
    )


@when(
    parsers.parse("osm3s_query runs the query for at most {seconds:d} seconds"),
    target_fixture="query_result",
)
def when_osm3s_query_runs_the_query_for_at_most(
    seconds: int, docstring: str, database: Database, overpass_bin_dir: Path
) -> QueryResult:
    """Run the query in the docstring for at most the given time.

    Apart from the limit, does the same as the step without one.

    Returns a QueryResult object with results from osm3s_query.

    Raises ValueError for a limit that isn't positive.
    """
    return _run_osm3s_query(docstring, database, overpass_bin_dir, seconds)
