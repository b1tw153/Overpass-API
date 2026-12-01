"""Steps that check an XML result."""

import pytest
from pytest_bdd import parsers, then

from lib.compare import check_xml_result
from lib.run_record import RunRecord
from lib.scenario_file import read_scenario_file


@then("the XML result is")
def the_xml_result_is(run_record: RunRecord, build_id: str, docstring: str) -> None:
    check_xml_result(docstring, run_record, build_id)


@then(parsers.parse('the XML result is the file "{name}"'))
def the_xml_result_is_the_file(
    request: pytest.FixtureRequest, run_record: RunRecord, build_id: str, name: str
) -> None:
    expected_text = read_scenario_file(request.node.obj, name, "expected result")
    check_xml_result(expected_text, run_record, build_id)
