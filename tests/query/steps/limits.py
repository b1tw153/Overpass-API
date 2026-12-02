"""Steps that set the limits of the runs in a scenario."""

from pytest_bdd import given

from lib.run_settings import RunSettings


@given("the standard output of each run is discarded")
def the_standard_output_of_each_run_is_discarded(run_settings: RunSettings) -> None:
    run_settings.discard_stdout()
