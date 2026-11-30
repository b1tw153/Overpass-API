"""Runs `osm3s_query` and reads its version."""

import dataclasses
import re
from pathlib import Path

from lib.run_record import Outcome, RunRecord
from lib.runner import RunLimits, run_binary


def classify_osm3s_query(record: RunRecord) -> RunRecord:
    """Tell a static failure from a completed run of `osm3s_query`.

    `osm3s_query` exits with status 0 after a static failure and writes
    nothing to standard output. So a run that completed with empty standard
    output is a static failure. The standard error is not read.

    This rule holds for XML output. Other output formats can be empty after a
    completed run, so the rule will be revisited when they are added.

    Returns:
        The record with the outcome `STATIC_FAILURE` in that case, otherwise
        the record unchanged.
    """
    if record.outcome is Outcome.COMPLETED and not record.stdout.strip():
        return dataclasses.replace(record, outcome=Outcome.STATIC_FAILURE)
    return record


def run_osm3s_query(
    bin_dir: Path, db_dir: Path, query: str, limits: RunLimits | None = None
) -> RunRecord:
    """Run `osm3s_query` on the database in `db_dir` with `query` on stdin.

    Args:
        bin_dir: The directory that holds `bin/osm3s_query`.
        db_dir: The database directory.
        query: The query text.
        limits: The time and output limits. The defaults apply if None.

    Returns:
        The run record, classified by `classify_osm3s_query`.
    """
    record = run_binary(
        [str(bin_dir / "bin" / "osm3s_query"), f"--db-dir={db_dir}/"], query, limits
    )
    return classify_osm3s_query(record)


class BuildIdError(Exception):
    """The build id could not be read from `osm3s_query --version`."""


def read_build_id(bin_dir: Path, limits: RunLimits | None = None) -> str:
    """Return the build id that `osm3s_query --version` reports.

    The build id is the version and the first 8 characters of the source hash,
    as in `0.7.62.11 87bfad18`.

    Raises:
        BuildIdError: If the program fails or its output has an unexpected
            form. The message holds the diagnosis of the run.
    """
    record = run_binary([str(bin_dir / "bin" / "osm3s_query"), "--version"], "", limits)
    if record.outcome is not Outcome.COMPLETED:
        raise BuildIdError(f"osm3s_query --version failed.\n{record.diagnosis()}")
    return parse_build_id(record.stdout)


_VERSION_OUTPUT = re.compile(
    r"Overpass API version (?P<version>\S+) (?P<hash>[0-9a-f]{8,})"
)


def parse_build_id(version_output: str) -> str:
    """Extract the build id from the output of `osm3s_query --version`.

    Raises:
        BuildIdError: If the output has an unexpected form.
    """
    match = _VERSION_OUTPUT.fullmatch(version_output.strip())
    if match is None:
        raise BuildIdError(
            "Expected the version output 'Overpass API version <version> "
            f"<hash>', but got: {version_output!r}"
        )
    return f"{match['version']} {match['hash'][:8]}"
