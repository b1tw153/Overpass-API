"""Steps that run queries."""

from pathlib import Path

from pytest_bdd import when

from lib.runner import RunRecord, run_osm3s_query


@when("I run the query with osm3s_query", target_fixture="run_record")
def run_query_with_osm3s_query(
    bin_dir: Path, db_dir: Path, docstring: str
) -> RunRecord:
    return run_osm3s_query(bin_dir, db_dir, docstring)
