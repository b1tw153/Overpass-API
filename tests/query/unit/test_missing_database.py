"""Test that a step without a database step before it fails with a clear message."""

from pathlib import Path

import pytest

_CONFTEST = """
import importlib.util
from pathlib import Path

import pytest

from lib.run_settings import RunSettings
from lib.runner import RunLimits

pytest_plugins = ["steps.database"]

_spec = importlib.util.spec_from_file_location("project_conftest", {path!r})
_project = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_project)

database = _project.database
osm_base = _project.osm_base


@pytest.fixture
def bin_dir() -> Path:
    return Path(".")


@pytest.fixture
def run_settings() -> RunSettings:
    return RunSettings(RunLimits())
"""

_FEATURE = '''
Feature: Missing database

  Scenario: The change comes first
    When the change
      """
      <osmChange/>
      """
'''

_TEST = """
from pytest_bdd import scenarios

scenarios("missing.feature")
"""


def test_a_change_before_any_database_step_fails_with_a_clear_message(
    pytester: pytest.Pytester,
) -> None:
    project_conftest = Path(__file__).parent.parent / "conftest.py"
    pytester.makeconftest(_CONFTEST.format(path=str(project_conftest)))
    pytester.makefile(".feature", missing=_FEATURE)
    pytester.makepyfile(test_missing=_TEST)
    result = pytester.runpytest()
    result.assert_outcomes(failed=1)
    result.stdout.fnmatch_lines(["*The scenario has no database yet.*"])
    result.stdout.fnmatch_lines(["*Add a step such as 'Given a base database with'*"])
