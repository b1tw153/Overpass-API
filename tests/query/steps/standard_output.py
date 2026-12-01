"""Steps that check the standard output of a run without parsing it."""

from pytest_bdd import then

from lib.run_record import RunRecord
from lib.standard_output import check_standard_output_empty


@then("standard output is empty")
def standard_output_is_empty(run_record: RunRecord) -> None:
    check_standard_output_empty(run_record)
