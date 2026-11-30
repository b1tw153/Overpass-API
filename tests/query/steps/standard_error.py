"""Steps that check the standard error of a run."""

from pytest_bdd import then

from lib.run_record import RunRecord
from lib.standard_error import check_standard_error


@then("standard error is")
def standard_error_is(run_record: RunRecord, docstring: str) -> None:
    check_standard_error(docstring, run_record)


@then("standard error is empty")
def standard_error_is_empty(run_record: RunRecord) -> None:
    check_standard_error("", run_record)
