"""Steps that check the standard error of a run."""

import pytest
from pytest_bdd import parsers, then

from lib.run_record import RunRecord
from lib.scenario_file import read_scenario_file
from lib.standard_error import check_standard_error, check_standard_error_text


@then("standard error is")
def standard_error_is(run_record: RunRecord, docstring: str) -> None:
    check_standard_error(docstring, run_record)


@then("standard error is empty")
def standard_error_is_empty(run_record: RunRecord) -> None:
    check_standard_error("", run_record)


@then(parsers.parse('standard error is the same as the file "{name}"'))
def standard_error_is_the_same_as_the_file(
    request: pytest.FixtureRequest, run_record: RunRecord, name: str
) -> None:
    text = read_scenario_file(request.node.obj, name, "expected standard error")
    check_standard_error_text(text, run_record)
