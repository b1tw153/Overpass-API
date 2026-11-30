"""Unit tests for `lib.runner`. They do not run Overpass."""

import subprocess
import sys

import pytest

from lib.runner import (
    BuildIdError,
    RunRecord,
    parse_build_id,
    record_from_completed,
    run_binary,
)


def test_run_binary_records_output_and_exit_status() -> None:
    script = "import sys; print(sys.stdin.read().upper()); sys.exit(3)"
    record = run_binary([sys.executable, "-c", script], "abc")
    assert record.exit_status == 3
    assert record.signal is None
    assert record.stdout == "ABC\n"
    assert record.elapsed_seconds >= 0


def test_run_binary_records_standard_error() -> None:
    script = "import sys; sys.stderr.write('remark')"
    record = run_binary([sys.executable, "-c", script], "")
    assert record.stderr == "remark"
    assert record.exit_status == 0


def test_run_binary_records_the_signal() -> None:
    script = "import os, signal; os.kill(os.getpid(), signal.SIGKILL)"
    record = run_binary([sys.executable, "-c", script], "")
    assert record.exit_status is None
    assert record.signal == 9


def test_record_replaces_invalid_utf8() -> None:
    completed = subprocess.CompletedProcess([], 0, stdout=b"a\xffb", stderr=b"")
    record = record_from_completed(completed, 1.5)
    assert record.stdout == "a\N{REPLACEMENT CHARACTER}b"
    assert record.elapsed_seconds == 1.5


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


def test_record_needs_exactly_one_of_exit_status_and_signal() -> None:
    with pytest.raises(ValueError, match="Exactly one"):
        RunRecord(None, None, 0.0, "", "")
    with pytest.raises(ValueError, match="Exactly one"):
        RunRecord(0, 9, 0.0, "", "")


def test_describe_ending() -> None:
    assert RunRecord(2, None, 0.0, "", "").describe_ending() == "exit status 2"
    assert RunRecord(None, 9, 0.0, "", "").describe_ending() == "signal 9"


def test_diagnosis_holds_ending_error_and_output() -> None:
    text = RunRecord(1, None, 0.0, "out", "err").diagnosis()
    assert "exit status 1" in text
    assert "err" in text
    assert "out" in text


def test_diagnosis_cuts_long_output_and_counts_the_rest() -> None:
    text = RunRecord(0, None, 0.0, "x" * 30, "").diagnosis(limit=10)
    assert "x" * 10 in text
    assert "x" * 11 not in text
    assert "20 more characters" in text
