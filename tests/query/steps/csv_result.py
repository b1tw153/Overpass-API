"""Steps that check a CSV result."""

import pytest
from pytest_bdd import parsers, then

from lib.cgi import body_of_expected_output
from lib.compare import check_csv_result
from lib.run_record import RunRecord
from lib.scenario_file import read_scenario_file


@then(parsers.parse('the CSV result is the same as the file "{name}"'))
def the_csv_result_is_the_same_as_the_file(
    request: pytest.FixtureRequest, run_record: RunRecord, name: str
) -> None:
    expected_text = body_of_expected_output(
        read_scenario_file(request.node.obj, name, "expected result"), run_record
    )
    check_csv_result(expected_text, run_record)
