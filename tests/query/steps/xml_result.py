"""Steps that check an XML result."""

from pytest_bdd import then

from lib.compare import check_xml_result
from lib.run_record import RunRecord


@then("the XML result is")
def the_xml_result_is(run_record: RunRecord, build_id: str, docstring: str) -> None:
    check_xml_result(docstring, run_record, build_id)
