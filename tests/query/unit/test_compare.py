"""Unit tests for `lib.compare`. They do not run Overpass."""

import pytest

from lib.compare import check_xml_result, expand_placeholders
from lib.run_record import Outcome, RunRecord
from lib.xml_checks import XmlResultError

BUILD = "1.0 abcd1234"

ACTUAL = """<?xml version="1.0" encoding="UTF-8"?>
<osm version="0.6" generator="Overpass API 1.0 abcd1234">
<note>Note.</note>
<meta osm_base="2012-09-12T06:55:00Z"/>

  <node id="1" lat="51.0000000" lon="7.0000000">
    <tag k="a" v="1"/>
    <tag k="b" v="2"/>
  </node>
  <node id="2" lat="51.0000000" lon="7.1000000"/>

</osm>
"""


def _record(stdout: str, stderr: str = "") -> RunRecord:
    return RunRecord(Outcome.COMPLETED, 0, None, 0.1, stdout, stderr)


def test_expands_the_build_placeholder() -> None:
    text = expand_placeholders('generator="{build}"', BUILD)
    assert text == 'generator="1.0 abcd1234"'


def test_check_expands_the_placeholder() -> None:
    expected = ACTUAL.replace("1.0 abcd1234", "{build}")
    check_xml_result(expected, _record(ACTUAL), BUILD)


def test_check_fails_with_the_difference_and_the_diagnosis() -> None:
    expected = ACTUAL.replace("1.0 abcd1234", "{build}")
    with pytest.raises(AssertionError) as info:
        check_xml_result(expected, _record(ACTUAL, "a remark"), "2.0 ffffffff")
    message = str(info.value)
    assert "The XML result differs." in message
    assert "Header field generator" in message
    assert "exit status 0" in message
    assert "a remark" in message


def test_check_rejects_output_that_is_not_xml_with_the_diagnosis() -> None:
    with pytest.raises(AssertionError) as info:
        check_xml_result(ACTUAL, _record("not xml", "boom"), BUILD)
    message = str(info.value)
    assert "not Overpass XML" in message
    assert "boom" in message
    assert "not xml" in message


def test_check_rejects_expected_text_that_is_not_xml() -> None:
    with pytest.raises(XmlResultError, match="expected result is invalid"):
        check_xml_result("node 1", _record(ACTUAL), BUILD)


def test_check_reports_missing_extra_and_changed_elements() -> None:
    expected = ACTUAL.replace('v="2"', 'v="3"').replace(
        '<node id="2" lat="51.0000000" lon="7.1000000"/>', '<way id="9"/>'
    )
    with pytest.raises(AssertionError) as info:
        check_xml_result(expected, _record(ACTUAL), BUILD)
    message = str(info.value)
    assert "Missing: way 9." in message
    assert "Extra: node 2." in message
    assert "Changed: node 1: tags" in message


@pytest.mark.parametrize(
    "outcome", [Outcome.CRASHED, Outcome.TIMED_OUT, Outcome.OUTPUT_LIMIT_REACHED]
)
def test_check_fails_first_on_an_abnormal_outcome(outcome: Outcome) -> None:
    record = RunRecord(outcome, None, 9, 1.0, ACTUAL, "last words")
    with pytest.raises(AssertionError) as info:
        check_xml_result(ACTUAL, record, BUILD)
    message = str(info.value)
    assert message.startswith(f"The outcome of the run is {outcome.value}.")
    assert "last words" in message


DIFF_OUTPUT = """<osm version="0.6" generator="Overpass API 1.0 abcd1234">
<action type="create">
  <node id="3" lat="51.1000000" lon="7.1000000"/>
</action>
</osm>
"""


def test_check_compares_actions() -> None:
    check_xml_result(DIFF_OUTPUT, _record(DIFF_OUTPUT), BUILD)


def test_check_reports_a_wrong_action_type() -> None:
    expected = """<osm version="0.6" generator="Overpass API 1.0 abcd1234">
<action type="modify">
  <old><node id="3" lat="51.1000000" lon="7.1000000"/></old>
  <new><node id="3" lat="51.1000000" lon="7.1000000"/></new>
</action>
</osm>
"""
    with pytest.raises(AssertionError) as info:
        check_xml_result(expected, _record(DIFF_OUTPUT), BUILD)
    assert "Changed action: node 3: type: expected 'modify', got 'create'." in str(
        info.value
    )
