"""Runs `osm3s_query` and reads its version."""

import dataclasses
import re
from pathlib import Path

from lib.run_record import ABNORMAL_OUTCOMES, Outcome, RunRecord
from lib.runner import RunLimits, run_binary

_STATIC_ERROR = re.compile(r"(encoding error: |line \d+: (parse|static) error: )")
_RUNTIME_ERROR = re.compile(r"runtime error: ")


def classify_osm3s_query(record: RunRecord) -> RunRecord:
    """Set the outcome of a run of `osm3s_query` from its exit status and output.

    The classification reads the prefix of each line of standard error, and
    never the message after it. A line is a static error if it starts with
    `encoding error: `, `line N: parse error: ` or `line N: static error: `.
    It is a runtime error if it starts with `runtime error: `. Remarks and all
    other lines are ignored. The program must be run without `--quiet`, so that
    it writes these lines. A static failure that ran with `--quiet` writes no
    line to standard error and counts as `COMPLETED`.

    A run that the suite stopped, or that a signal ended, keeps its outcome.
    For the other runs the rules are:

    - Exit status 0, empty standard output and a static error line:
      `STATIC_FAILURE`. Empty means no non-blank character, or, for a run that
      discarded its output, no byte.
    - A non-zero exit status and a runtime error line: `RUNTIME_FAILURE`.
    - Exit status 0 and no error line: `COMPLETED`. The output can be empty.
    - Exit status 0, output and a runtime error line, but no static error
      line: `COMPLETED_WITH_RUNTIME_ERROR`.
    - Anything else: `UNCLASSIFIED`. The stop reason of the record then lists
      the evidence.

    Returns:
        The record with the outcome set by these rules.
    """
    if record.outcome in ABNORMAL_OUTCOMES:
        return record
    if record.exit_status is None:
        # A record has either an exit status or a signal. A signal that the
        # suite did not send already gives the outcome `CRASHED`.
        raise ValueError("A run that ended normally must have an exit status.")
    lines = record.stderr.split("\n")
    evidence = _Evidence(
        exit_status=record.exit_status,
        has_output=record.wrote_output,
        has_static=any(_STATIC_ERROR.match(line) for line in lines),
        has_runtime=any(_RUNTIME_ERROR.match(line) for line in lines),
    )
    outcome = evidence.outcome()
    stop_reason = evidence.describe() if outcome is Outcome.UNCLASSIFIED else ""
    return dataclasses.replace(record, outcome=outcome, stop_reason=stop_reason)


@dataclasses.dataclass(frozen=True)
class _Evidence:
    """What the suite saw in a run of `osm3s_query`."""

    exit_status: int
    has_output: bool
    has_static: bool
    has_runtime: bool

    def outcome(self) -> Outcome:
        """Apply the rules of `classify_osm3s_query` to the evidence."""
        if self.exit_status != 0:
            return Outcome.RUNTIME_FAILURE if self.has_runtime else Outcome.UNCLASSIFIED
        if self.has_static:
            return Outcome.UNCLASSIFIED if self.has_output else Outcome.STATIC_FAILURE
        if not self.has_runtime:
            return Outcome.COMPLETED
        if self.has_output:
            return Outcome.COMPLETED_WITH_RUNTIME_ERROR
        return Outcome.UNCLASSIFIED

    def describe(self) -> str:
        """List the evidence in a sentence for a run that no rule fits."""
        kinds = [
            kind
            for kind, seen in (
                ("static", self.has_static),
                ("runtime", self.has_runtime),
            )
            if seen
        ]
        error_lines = (
            " and ".join(kinds) + " error lines" if kinds else "no error lines"
        )
        output = "not empty" if self.has_output else "empty"
        return (
            "No rule of the classification fits this run. "
            f"The exit status is {self.exit_status}. "
            f"The standard output is {output}. "
            f"The standard error holds {error_lines}."
        )


VERBOSITY_OPTIONS = ("--verbose", "--concise", "--quiet")
"""The options of `osm3s_query` that the suite passes to it."""


def run_osm3s_query(
    bin_dir: Path,
    db_dir: Path,
    query: str,
    limits: RunLimits | None = None,
    option: str | None = None,
) -> RunRecord:
    """Run `osm3s_query` on the database in `db_dir` with `query` on stdin.

    Args:
        bin_dir: The directory that holds `bin/osm3s_query`.
        db_dir: The database directory.
        query: The query text.
        limits: The time and output limits. The defaults apply if None.
        option: One of `VERBOSITY_OPTIONS`, passed after `--db-dir`, or None
            for no option.

    Returns:
        The run record, classified by `classify_osm3s_query`.

    Raises:
        ValueError: If `option` is not None and not in `VERBOSITY_OPTIONS`.
    """
    if option is not None and option not in VERBOSITY_OPTIONS:
        raise ValueError(f"The option {option!r} is not one of {VERBOSITY_OPTIONS}.")
    command = [str(bin_dir / "bin" / "osm3s_query"), f"--db-dir={db_dir}/"]
    if option is not None:
        command.append(option)
    record = run_binary(command, query, limits)
    return classify_osm3s_query(record)


def run_osm3s_query_rules(
    bin_dir: Path,
    db_dir: Path,
    rules: str,
    limits: RunLimits | None = None,
) -> RunRecord:
    """Run `osm3s_query --rules` on the database in `db_dir` with `rules` on stdin.

    The program is run with `--db-dir` and `--rules` and no other option, so
    that it builds the areas in the database directory without a dispatcher.

    Args:
        bin_dir: The directory that holds `bin/osm3s_query`.
        db_dir: The database directory.
        rules: The rules, as an XML query with `make-area` statements.
        limits: The time and output limits. The defaults apply if None.

    Returns:
        The run record, classified by `classify_osm3s_query`.
    """
    command = [
        str(bin_dir / "bin" / "osm3s_query"),
        f"--db-dir={db_dir}/",
        "--rules",
    ]
    return classify_osm3s_query(run_binary(command, rules, limits))


def run_osm3s_query_clone(
    bin_dir: Path,
    db_dir: Path,
    clone_dir: Path,
    limits: RunLimits | None = None,
) -> RunRecord:
    """Run `osm3s_query --clone` to copy the database in `db_dir` to `clone_dir`.

    The program is run with `--db-dir` and `--clone` and no other option, with
    empty standard input. It aborts if `clone_dir` does not exist.

    Args:
        bin_dir: The directory that holds `bin/osm3s_query`.
        db_dir: The database directory.
        clone_dir: The existing directory that receives the copy.
        limits: The time and output limits. The defaults apply if None.

    Returns:
        The run record, classified by `classify_osm3s_query`.
    """
    command = [
        str(bin_dir / "bin" / "osm3s_query"),
        f"--db-dir={db_dir}/",
        f"--clone={clone_dir}/",
    ]
    return classify_osm3s_query(run_binary(command, "", limits))


def run_osm3s_query_through_dispatcher(
    bin_dir: Path, query: str, limits: RunLimits | None = None
) -> RunRecord:
    """Run `osm3s_query` without `--db-dir`, with `query` on stdin.

    The program finds the database through the shared memory object of a
    running `osm_base` dispatcher. If none runs, it fails with the runtime error
    that the dispatcher is turned off. The run uses no `OVERPASS_DB_DIR` and no
    other isolation from the rest of the machine.

    Args:
        bin_dir: The directory that holds `bin/osm3s_query`.
        query: The query text.
        limits: The time and output limits. The defaults apply if None.

    Returns:
        The run record, classified by `classify_osm3s_query`.
    """
    record = run_binary([str(bin_dir / "bin" / "osm3s_query")], query, limits)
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
