"""Unit tests for `lib.osm3s`. They run fake binaries, not Overpass."""

import pytest

from lib.osm3s import BuildIdError, classify_osm3s_query, parse_build_id
from lib.run_record import Outcome, RunRecord


def _completed(stdout: str, exit_status: int = 0) -> RunRecord:
    outcome = Outcome.COMPLETED if exit_status == 0 else Outcome.RUNTIME_FAILURE
    return RunRecord(outcome, exit_status, None, 0.0, stdout, "")


def test_empty_output_with_exit_status_zero_is_a_static_failure() -> None:
    assert classify_osm3s_query(_completed("")).outcome is Outcome.STATIC_FAILURE
    assert classify_osm3s_query(_completed("\n")).outcome is Outcome.STATIC_FAILURE


def test_output_with_exit_status_zero_stays_completed() -> None:
    record = _completed("<osm/>")
    assert classify_osm3s_query(record) is record


def test_a_failing_exit_status_stays_a_runtime_failure_whatever_the_output() -> None:
    for stdout in ("", "<osm></osm>"):
        record = _completed(stdout, 2)
        assert classify_osm3s_query(record) is record


@pytest.mark.parametrize("outcome", [Outcome.TIMED_OUT, Outcome.CRASHED])
def test_abnormal_outcomes_are_not_reclassified(outcome: Outcome) -> None:
    record = RunRecord(outcome, None, 9, 0.0, "", "")
    assert classify_osm3s_query(record) is record


def test_parse_build_id_shortens_the_hash() -> None:
    output = "Overpass API version 0.7.62.11 87bfad187673d891327f8bb68de7002a9e0e401d\n"
    assert parse_build_id(output) == "0.7.62.11 87bfad18"


def test_parse_build_id_rejects_other_output() -> None:
    with pytest.raises(BuildIdError, match="Expected the version output"):
        parse_build_id("usage: osm3s_query\n")


def test_parse_build_id_rejects_a_short_or_non_hex_hash() -> None:
    for output in (
        "Overpass API version 1.0 abc123",
        "Overpass API version 1.0 zzzzzzzzzz",
    ):
        with pytest.raises(BuildIdError):
            parse_build_id(output)
