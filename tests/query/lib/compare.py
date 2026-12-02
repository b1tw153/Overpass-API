"""Compares an expected and an actual Overpass result."""

import re

from lib.csv_differences import describe_csv_differences
from lib.csv_result import CsvResultError, parse_csv_result
from lib.differences import describe_differences
from lib.json_result import JsonResultError, parse_json_result
from lib.run_record import (
    RunRecord,
    require_no_abnormal_outcome,
    require_stdout_kept,
)
from lib.xml_checks import XmlResultError
from lib.xml_result import parse_xml_result

BUILD_PLACEHOLDER = "{build}"
"""Stands for the version and source hash of the build in an expected result."""


def expand_placeholders(expected_text: str, build_id: str) -> str:
    """Replace the placeholder `{build}` with `build_id`."""
    return expected_text.replace(BUILD_PLACEHOLDER, build_id)


_OSM_ROOT = re.compile(r"(<\?xml[^>]*\?>\s*)?<osm[\s>/]")


def _with_osm_root(text: str) -> str:
    """Wrap `text` in an `osm` element unless it starts with one.

    The old outputs of the `statements` and `areas` runners are bare elements.
    """
    if _OSM_ROOT.match(text.lstrip()):
        return text
    return f"<osm>{text}</osm>"


def check_xml_result(
    expected_text: str,
    record: RunRecord,
    build_id: str,
    elements_only: bool = False,
    ignore_order: bool = False,
) -> None:
    """Compare the expected XML with the output of a run and raise on a difference.

    Args:
        expected_text: The expected result. It may hold `{build}`.
        record: The run that produced the output.
        build_id: The value for the placeholder `{build}`.
        elements_only: If true, the header fields of both results are ignored,
            and the expected result may have a root element `osm` without
            attributes. The elements, their order and their content are
            compared as strictly as otherwise. The output must still be
            Overpass XML with a header. An expected text that does not start
            with an `osm` element is read as the content of one.
        ignore_order: If true, the order of the elements is not compared. Which
            elements there are and their content still are.

    Raises:
        AssertionError: If the run crashed, timed out or reached the output
            limit, if it discarded its output, if the output is not Overpass
            XML, or if it differs from the expected result. The message holds
            the outcome or the report of the differences, and the diagnosis of
            the run.
        XmlResultError: If the expected text is not Overpass XML.
    """
    require_no_abnormal_outcome(record)
    require_stdout_kept(record)
    try:
        expected_xml = expand_placeholders(expected_text, build_id)
        expected = parse_xml_result(
            _with_osm_root(expected_xml) if elements_only else expected_xml,
            header_required=not elements_only,
        )
    except XmlResultError as error:
        raise XmlResultError(f"The expected result is invalid. {error}") from error
    try:
        actual = parse_xml_result(record.output)
    except XmlResultError as error:
        raise AssertionError(
            f"The output is not Overpass XML. {error}\n{record.diagnosis()}"
        ) from error
    report = describe_differences(
        expected,
        actual,
        compare_header=not elements_only,
        compare_order=not ignore_order,
    )
    if report is not None:
        raise AssertionError(f"The XML result differs.\n{report}\n{record.diagnosis()}")


def check_json_result(expected_text: str, record: RunRecord) -> None:
    """Compare the expected JSON with the output of a run and raise on a difference.

    Header fields, elements, their order and their content are all compared, as
    for `check_xml_result` without its options.

    Raises:
        AssertionError: If the run crashed, timed out or reached the output
            limit, if it discarded its output, if the output is not Overpass
            JSON, or if it differs from the expected result. The message holds
            the outcome or the report of the differences, and the diagnosis of
            the run.
        JsonResultError: If the expected text is not Overpass JSON.
    """
    require_no_abnormal_outcome(record)
    require_stdout_kept(record)
    try:
        expected = parse_json_result(expected_text)
    except JsonResultError as error:
        raise JsonResultError(f"The expected result is invalid. {error}") from error
    try:
        actual = parse_json_result(record.output)
    except JsonResultError as error:
        raise AssertionError(
            f"The output is not Overpass JSON. {error}\n{record.diagnosis()}"
        ) from error
    report = describe_differences(expected, actual)
    if report is not None:
        raise AssertionError(
            f"The JSON result differs.\n{report}\n{record.diagnosis()}"
        )


def check_csv_result(expected_text: str, record: RunRecord) -> None:
    """Compare the expected CSV with the output of a run and raise on a difference.

    The rows, their order and every character of each row are compared. A tab
    and a space differ.

    Raises:
        AssertionError: If the run crashed, timed out or reached the output
            limit, if it discarded its output, if the output is not Overpass
            CSV, or if it differs from the expected result. The message holds
            the outcome or the report of the differences, and the diagnosis of
            the run.
        CsvResultError: If the expected text is not Overpass CSV.
    """
    require_no_abnormal_outcome(record)
    require_stdout_kept(record)
    try:
        expected = parse_csv_result(expected_text)
    except CsvResultError as error:
        raise CsvResultError(f"The expected result is invalid. {error}") from error
    try:
        actual = parse_csv_result(record.output)
    except CsvResultError as error:
        raise AssertionError(
            f"The output is not Overpass CSV. {error}\n{record.diagnosis()}"
        ) from error
    report = describe_csv_differences(expected, actual)
    if report is not None:
        raise AssertionError(f"The CSV result differs.\n{report}\n{record.diagnosis()}")
