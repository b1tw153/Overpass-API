"""Steps that set up the starting data, apply changes and set `osm_base`."""

from pathlib import Path

from pytest_bdd import given, parsers, when

from lib.database import (
    Database,
    DatabaseType,
    OsmBaseSetting,
    apply_change,
    build_database,
)
from lib.osm_base import parse_timestamp
from lib.run_settings import RunSettings

_OSM_BASE_STEP = 'the osm_base value of later imports and changes is "{value}"'


@given(
    parsers.re(r"an? (?P<kind>base|meta|attic) database with"),
    target_fixture="database",
)
def a_database(
    kind: str,
    bin_dir: Path,
    tmp_path: Path,
    run_settings: RunSettings,
    osm_base: OsmBaseSetting,
    docstring: str,
) -> Database:
    return build_database(
        bin_dir,
        tmp_path / "db",
        DatabaseType[kind.upper()],
        docstring,
        osm_base.override,
        run_settings.start_run(),
    )


@given("the change")
@when("the change")
def the_change(
    bin_dir: Path,
    database: Database,
    run_settings: RunSettings,
    osm_base: OsmBaseSetting,
    docstring: str,
) -> None:
    apply_change(
        bin_dir, database, docstring, osm_base.override, run_settings.start_run()
    )


@given(parsers.parse(_OSM_BASE_STEP))
@when(parsers.parse(_OSM_BASE_STEP))
def the_osm_base_value_is(osm_base: OsmBaseSetting, value: str) -> None:
    parse_timestamp(value, "The osm_base value")
    osm_base.override = value
