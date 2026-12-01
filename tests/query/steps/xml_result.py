"""Steps that check an XML result."""

import pytest
from pytest_bdd import parsers, then

from lib.compare import check_xml_result
from lib.expected_file import ExpectedFileError, read_expected_file
from lib.run_record import RunRecord
from lib.scenario_tags import describe_scenario, source_of


@then("the XML result is")
def the_xml_result_is(run_record: RunRecord, build_id: str, docstring: str) -> None:
    check_xml_result(docstring, run_record, build_id)


@then(parsers.parse('the XML result is the file "{name}"'))
def the_xml_result_is_the_file(
    request: pytest.FixtureRequest, run_record: RunRecord, build_id: str, name: str
) -> None:
    source = source_of(request.node.obj)
    if source is None:
        raise ExpectedFileError(
            f"The feature file of the scenario {describe_scenario(request.node.obj)} "
            "is unknown."
        )
    expected_text = read_expected_file(source.feature_file, source.features_dir, name)
    check_xml_result(expected_text, run_record, build_id)
