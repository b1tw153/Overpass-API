"""Steps that set the limits of the runs in a scenario."""

from pytest_bdd import given, parsers

from lib.run_settings import RunSettings


@given(parsers.parse("each run may take up to {seconds:g} seconds"))
def each_run_may_take_up_to(run_settings: RunSettings, seconds: float) -> None:
    run_settings.set_time_limit(seconds)


@given("the standard output of each run is discarded")
def the_standard_output_of_each_run_is_discarded(run_settings: RunSettings) -> None:
    run_settings.discard_stdout()
