"""Unit tests for `lib.run_settings`. They do not run Overpass."""

import pytest

from lib.run_settings import RunSettings, RunSettingsError
from lib.runner import RunLimits


def test_a_scenario_starts_with_the_given_limits() -> None:
    settings = RunSettings(RunLimits(time_seconds=7))
    assert settings.start_run().time_seconds == 7


def test_the_time_limit_can_be_raised_before_the_first_run() -> None:
    settings = RunSettings(RunLimits(time_seconds=7))
    settings.set_time_limit(300)
    assert settings.start_run().time_seconds == 300
    assert settings.start_run().time_seconds == 300


def test_raising_the_time_limit_after_a_run_fails() -> None:
    settings = RunSettings(RunLimits())
    settings.start_run()
    with pytest.raises(RunSettingsError, match="must come before every step"):
        settings.set_time_limit(300)


@pytest.mark.parametrize("seconds", [0, -5, float("nan")])
def test_the_time_limit_must_be_positive(seconds: float) -> None:
    with pytest.raises(RunSettingsError, match="positive number"):
        RunSettings(RunLimits()).set_time_limit(seconds)
