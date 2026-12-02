"""Checks that the standard output of a run is empty."""

from lib.run_record import RunRecord, require_no_abnormal_outcome, require_stdout_kept


def check_standard_output_empty(record: RunRecord) -> None:
    """Fail if the run wrote any byte to standard output, whitespace included.

    Raises:
        AssertionError: If the run crashed, timed out, reached the output
            limit or is unclassified, if it discarded its output, or if it
            wrote standard output. The message holds the diagnosis of the run.
    """
    require_no_abnormal_outcome(record)
    require_stdout_kept(record)
    if record.stdout:
        raise AssertionError(
            f"Standard output was expected to be empty, but the run wrote "
            f"{len(record.stdout.encode())} bytes.\n{record.diagnosis()}"
        )
