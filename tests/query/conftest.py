"""pytest configuration: the `--bin-dir` option and shared fixtures."""

import math
from collections.abc import Callable, Generator
from pathlib import Path

import pytest
from pytest_bdd.parser import Step

from lib.automatic_markers import MARKER_DESCRIPTIONS, markers_of_scenario
from lib.database import Database
from lib.dispatcher import Dispatcher, DispatcherError, stop_dispatcher
from lib.osm3s_query import read_build_id
from lib.run_settings import RunSettings
from lib.runner import DEFAULT_TIME_LIMIT_SECONDS, RunLimits
from lib.scenario_tags import (
    apply_tag,
    check_scenario_tags,
    describe_scenario,
    find_repeated_titles,
    source_of,
    steps_of,
    tags_of,
)

pytest_plugins = [
    "steps.cgi",
    "steps.csv_result",
    "steps.database",
    "steps.html_error_page",
    "steps.json_result",
    "steps.limits",
    "steps.query",
    "steps.standard_error",
    "steps.standard_output",
    "steps.xml_result",
]

REQUIRED_BINARIES = ("update_database", "osm3s_query")

BIN_DIR_KEY = pytest.StashKey[Path]()
TIME_LIMIT_KEY = pytest.StashKey[float]()


def pytest_addoption(parser: pytest.Parser) -> None:
    """Add the required option `--bin-dir`."""
    parser.addoption(
        "--bin-dir",
        action="store",
        default=None,
        help="Directory with the built Overpass binaries. It holds bin/.",
    )

    parser.addoption(
        "--query-timeout",
        action="store",
        default=str(DEFAULT_TIME_LIMIT_SECONDS),
        metavar="SECONDS",
        help="The time limit of each run of a binary, in seconds. "
        f"The default is {DEFAULT_TIME_LIMIT_SECONDS:g}.",
    )


def _parse_time_limit(text: str) -> float:
    """Return the value of `--query-timeout`, or raise a usage error."""
    try:
        seconds = float(text)
    except ValueError:
        seconds = math.nan
    if not (0 < seconds < math.inf):
        raise pytest.UsageError(
            f"The --query-timeout option needs a positive number of seconds, "
            f"but got {text!r}."
        )
    return seconds


def pytest_configure(config: pytest.Config) -> None:
    """Register the automatic markers, then check `--bin-dir` and `--query-timeout`.

    Nothing else is done if the user only asks for help.
    """
    for name, description in MARKER_DESCRIPTIONS.items():
        config.addinivalue_line("markers", f"{name}: {description}")
    if config.option.help:
        return
    text = config.getoption("--query-timeout")
    if not isinstance(text, str):
        raise pytest.UsageError("The --query-timeout option needs a value.")
    config.stash[TIME_LIMIT_KEY] = _parse_time_limit(text)
    value = config.getoption("--bin-dir")
    if value is None:
        raise pytest.UsageError("The --bin-dir=<directory> option is required.")
    bin_dir = Path(value)
    missing = [
        name for name in REQUIRED_BINARIES if not (bin_dir / "bin" / name).is_file()
    ]
    if missing:
        raise pytest.UsageError(
            f"The directory {bin_dir} lacks the binaries "
            f"{', '.join('bin/' + name for name in missing)}."
        )
    config.stash[BIN_DIR_KEY] = bin_dir


@pytest.fixture(scope="session")
def bin_dir(pytestconfig: pytest.Config) -> Path:
    """The directory with the built Overpass binaries."""
    return pytestconfig.stash[BIN_DIR_KEY]


@pytest.fixture(scope="session")
def default_limits(pytestconfig: pytest.Config) -> RunLimits:
    """The run limits of a scenario that sets none of its own."""
    return RunLimits(time_seconds=pytestconfig.stash[TIME_LIMIT_KEY])


@pytest.fixture
def run_settings(default_limits: RunLimits) -> RunSettings:
    """The run limits of the current scenario."""
    return RunSettings(default_limits)


@pytest.fixture
def database() -> Database:
    """The database of the current scenario, set by a database step.

    This definition is used only if no database step ran before the step that
    needs the database. It fails the scenario with a message that says so.
    """
    pytest.fail(
        "The scenario has no database yet. "
        "Add a step such as 'Given a base database with' before this step.",
        pytrace=False,
    )


@pytest.fixture
def running_dispatchers() -> Generator[list[Dispatcher]]:
    """The dispatchers that the steps of the current scenario started.

    The scenario stops them at its end, also when it failed, and then reports
    a dispatcher that does not stop as an error.
    """
    dispatchers: list[Dispatcher] = []
    yield dispatchers
    for dispatcher in reversed(dispatchers):
        stop_dispatcher(dispatcher)


@pytest.fixture(scope="session")
def build_id(bin_dir: Path, default_limits: RunLimits) -> str:
    """The version and source hash prefix of the build, read once."""
    return read_build_id(bin_dir, default_limits)


def pytest_bdd_apply_tag(tag: str, function: Callable[..., object]) -> bool:
    """Read the tags of a scenario as data instead of as pytest markers."""
    apply_tag(tag, function)
    return True


@pytest.hookimpl(tryfirst=True)
def pytest_collection_modifyitems(items: list[pytest.Item]) -> None:
    """Add the automatic markers and check the tags of the scenarios.

    Collection fails if a scenario has no ID, a repeated ID or an unknown tag,
    if a feature file has two scenarios with the same title, or if a step has
    no entry in the table of step markers.
    """
    scenario_items = [item for item in items if isinstance(item, pytest.Function)]
    problems = check_scenario_tags(
        (describe_scenario(item.obj), tags_of(item.obj)) for item in scenario_items
    )
    problems += _add_automatic_markers(scenario_items)
    sources = (source_of(item.obj) for item in scenario_items)
    features_dirs = {source.features_dir for source in sources if source is not None}
    for features_dir in sorted(features_dirs):
        problems += find_repeated_titles(features_dir)
    if problems:
        raise pytest.UsageError("Invalid scenarios:\n" + "\n".join(problems))


def _add_automatic_markers(scenario_items: list[pytest.Function]) -> list[str]:
    """Mark each scenario with the markers of its path and steps.

    Returns:
        One message for each scenario whose markers cannot be derived.
    """
    problems: list[str] = []
    for item in scenario_items:
        steps = steps_of(item.obj)
        source = source_of(item.obj)
        if steps is None or source is None:
            problems.append(
                f"Test {item.name}: pytest-bdd gives no scenario for it, so its "
                "markers cannot be derived. pytest-bdd may have changed."
            )
            continue
        try:
            markers = markers_of_scenario(
                steps, source.feature_file, source.features_dir
            )
        except ValueError as error:
            problems.append(f"Scenario {describe_scenario(item.obj)}: {error}")
            continue
        for marker in sorted(markers):
            item.add_marker(marker)
    return problems


def pytest_bdd_step_error(
    request: pytest.FixtureRequest,
    step: Step,
    exception: BaseException,
) -> None:
    """Add the scenario and the step to the failure report of a failed step."""
    exception.add_note(
        f'{describe_scenario(request.node.obj)}, step "{step.keyword} {step.name}"'
    )


@pytest.hookimpl(wrapper=True)
def pytest_runtest_makereport(
    item: pytest.Item, call: pytest.CallInfo[None]
) -> Generator[None, pytest.TestReport, pytest.TestReport]:
    """Report a dispatcher that did not start as an error in the scenario setup.

    The dispatcher is started by a step, so the error occurs in the call phase.
    A report in the setup phase keeps a broken environment apart from a failed
    check. Only the call phase is relabeled. A dispatcher that does not stop
    in time fails in the teardown phase and stays an error at teardown.
    """
    report = yield
    if (
        call.when == "call"
        and call.excinfo is not None
        and call.excinfo.errisinstance(DispatcherError)
    ):
        report.when = "setup"
    return report
