"""Steps that generate areas in a test database with the stock rules."""

from dataclasses import replace
from pathlib import Path

from pytest_bdd import given, parsers

from overpass_tests.steps import Database
from overpass_tests.wrappers.osm3s_query import Verbosity, osm3s_query

# The stock rules files aren't installed, so the steps read them from
# the source tree that holds the tests.
RULES_DIR = Path(__file__).resolve().parents[5] / "src" / "rules"
DELTA_RULES = "areas_delta.osm3s"

AREA_VERSION_FILE = "area_version"
AREA_VERSION_PLACEHOLDER = "{{area_version}}"
NO_AREAS_VERSION = "init"


@given(
    parsers.re(
        r"area generation using (?P<rules_file>areas\.osm3s|areas_delta\.osm3s)"
    ),
    target_fixture="database",
)
def given_area_generation(
    rules_file: str, database: Database, overpass_bin_dir: Path
) -> Database:
    """Run a stock rules file against the database.

    Reads the rules file from src/rules in the source tree. For the
    delta rules, writes init to the database's area version file when
    the file doesn't exist. Replaces each {{area_version}} in the delta
    rules with the file's contents. Runs osm3s_query on the rules with
    the rules and progress flags.

    Returns a reference to the database with areas and with its base
    version as the area version.

    Raises ValueError for a rules file missing from the source tree.
    Raises ExecutableError when osm3s_query fails.
    """
    rules_path = RULES_DIR / rules_file
    if not rules_path.is_file():
        raise ValueError(f"The {rules_path} rules file doesn't exist.")

    if rules_file == DELTA_RULES:
        osm3s_query(
            overpass_bin_dir,
            database.directory,
            input=_delta_rules(rules_path, database),
            rules=True,
            verbosity=Verbosity.PROGRESS,
        )
    else:
        with rules_path.open("rb") as rules:
            osm3s_query(
                overpass_bin_dir,
                database.directory,
                stdin=rules,
                rules=True,
                verbosity=Verbosity.PROGRESS,
            )

    return replace(database, areas=True, area_version=database.base_version)


def _delta_rules(rules_path: Path, database: Database) -> str:
    """Return the delta rules with the database's area version.

    Writes init to the area version file when the file doesn't exist.
    """
    version_path = database.directory / AREA_VERSION_FILE
    if not version_path.exists():
        version_path.write_text(f"{NO_AREAS_VERSION}\n")
    area_version = version_path.read_text().rstrip("\n")
    return rules_path.read_text().replace(AREA_VERSION_PLACEHOLDER, area_version)
