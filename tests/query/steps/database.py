"""Steps that set up the starting data."""

from pathlib import Path

from pytest_bdd import given

from lib.database import DEFAULT_OSM_BASE, build_base_database
from lib.run_settings import RunSettings


@given("a base database with", target_fixture="db_dir")
def a_base_database(
    bin_dir: Path, tmp_path: Path, run_settings: RunSettings, docstring: str
) -> Path:
    db_dir = tmp_path / "db"
    build_base_database(
        bin_dir,
        db_dir,
        docstring,
        DEFAULT_OSM_BASE,
        run_settings.limits_for_run(),
    )
    return db_dir
