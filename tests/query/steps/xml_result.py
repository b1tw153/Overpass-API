"""Steps that check an XML result."""

from pathlib import Path

import pytest
from pytest_bdd import parsers, then
from pytest_bdd.scenario import scenario_wrapper_template_registry

from lib.compare import check_xml_result
from lib.expected_file import ExpectedFileError, read_expected_file
from lib.run_record import RunRecord


@then("the XML result is")
def the_xml_result_is(run_record: RunRecord, build_id: str, docstring: str) -> None:
    check_xml_result(docstring, run_record, build_id)


@then(parsers.parse('the XML result is the file "{name}"'))
def the_xml_result_is_the_file(
    request: pytest.FixtureRequest, run_record: RunRecord, build_id: str, name: str
) -> None:
    template = scenario_wrapper_template_registry.get(request.node.obj)
    if template is None:
        raise ExpectedFileError("The feature file of the scenario is unknown.")
    feature = template.feature
    expected_text = read_expected_file(
        Path(feature.filename), Path(feature.rel_filename), name
    )
    check_xml_result(expected_text, run_record, build_id)
