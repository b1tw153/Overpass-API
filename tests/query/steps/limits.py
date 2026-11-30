"""Steps that set the limits of the runs in a scenario."""

from pytest_bdd import given, parsers

from lib.run_settings import RunSettings


@given(parsers.parse("each run may take up to {seconds:g} seconds"))
def each_run_may_take_up_to(run_settings: RunSettings, seconds: float) -> None:
    run_settings.raise_time_limit(seconds)
