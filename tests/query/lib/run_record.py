"""The record of one run of a binary, and the checks of how it ended."""

from dataclasses import dataclass
from enum import Enum

DIAGNOSIS_LIMIT = 2000
"""The number of characters of each output that a failure message shows."""


class Outcome(Enum):
    """How a run ended. The value is the name that failure messages use."""

    COMPLETED = "completed"
    STATIC_FAILURE = "static failure"
    RUNTIME_FAILURE = "runtime failure"
    COMPLETED_WITH_RUNTIME_ERROR = "completed with a runtime error"
    UNCLASSIFIED = "unclassified"
    CRASHED = "crashed"
    TIMED_OUT = "timed out"
    OUTPUT_LIMIT_REACHED = "output limit reached"


ABNORMAL_OUTCOMES = frozenset(
    {
        Outcome.CRASHED,
        Outcome.TIMED_OUT,
        Outcome.OUTPUT_LIMIT_REACHED,
        Outcome.UNCLASSIFIED,
    }
)
"""The outcomes that no scenario expects. They always fail the test."""


@dataclass(frozen=True)
class CgiResponse:
    """The output of a CGI program, split into its headers and its body.

    `header_text` is the block of header lines as written, without the blank
    line that ends it. `headers` holds the same lines as names and values, in
    the order written. `body` is everything after the blank line.
    """

    header_text: str
    headers: tuple[tuple[str, str], ...]
    body: str


@dataclass(frozen=True)
class RunRecord:
    """What one run of a binary produced.

    Exactly one of `exit_status` and `signal` is set. Creating a record with
    both or neither raises a `ValueError`. `stop_reason` is a sentence that
    says why the suite stopped the process. It is empty unless the outcome is
    `TIMED_OUT` or `OUTPUT_LIMIT_REACHED`, or reading an output failed or
    ended too late. For the outcome `UNCLASSIFIED` it holds the evidence that
    no rule fitted.

    If `stdout_discarded` is true, the run threw its standard output away. Then
    `stdout` is empty and `discarded_stdout_bytes` is the number of bytes the run
    wrote to it. For any other run, `discarded_stdout_bytes` is 0.

    `cgi` is set for a run of the interpreter that wrote a block of CGI
    headers. Then `stdout` holds the headers and the body as written.
    """

    outcome: Outcome
    exit_status: int | None
    signal: int | None
    elapsed_seconds: float
    stdout: str
    stderr: str
    stop_reason: str = ""
    discarded_stdout_bytes: int = 0
    stdout_discarded: bool = False
    cgi: CgiResponse | None = None

    def __post_init__(self) -> None:
        """Check that exactly one of `exit_status` and `signal` is set.

        A discarded run must also have an empty `stdout`.
        """
        if (self.exit_status is None) == (self.signal is None):
            raise ValueError(
                "Exactly one of exit_status and signal must be set, but got "
                f"exit_status={self.exit_status!r} and signal={self.signal!r}."
            )
        if self.stdout_discarded and self.stdout:
            raise ValueError("A run that discarded its standard output has none.")

    @property
    def output(self) -> str:
        """The result that the output steps parse.

        This is the body for a run with CGI headers, and the standard output
        for any other run.
        """
        return self.cgi.body if self.cgi is not None else self.stdout

    @property
    def wrote_output(self) -> bool:
        """Whether the run wrote standard output.

        A run that discarded its output wrote output if it wrote any byte. For
        any other run, output that is only whitespace does not count.
        """
        if self.stdout_discarded:
            return self.discarded_stdout_bytes > 0
        return bool(self.stdout.strip())

    def describe_ending(self) -> str:
        """Say how the process ended, as in `exit status 0` or `signal 9`."""
        if self.exit_status is not None:
            return f"exit status {self.exit_status}"
        return f"signal {self.signal}"

    def describe_outcome(self) -> str:
        """Say how the run ended in one sentence, with the reason if there is one."""
        text = f"The run ended with the outcome {self.outcome.value}."
        if self.stop_reason:
            text += f" {self.stop_reason}"
        return text

    def diagnosis(self, limit: int = DIAGNOSIS_LIMIT) -> str:
        """Describe the run for a failure message.

        The text holds the outcome, how the process ended, the standard error
        and the start of the standard output. Each output is cut after `limit`
        characters, and the text says how many more there are.
        """
        return (
            f"{self.describe_outcome()}\n"
            f"The process ended with {self.describe_ending()}.\n"
            f"Standard error:\n{_excerpt(self.stderr, limit)}\n"
            f"Standard output:\n{self._describe_stdout(limit)}"
        )

    def _describe_stdout(self, limit: int) -> str:
        if self.stdout_discarded:
            return f"{self.discarded_stdout_bytes} bytes, discarded."
        return _excerpt(self.stdout, limit)


def _excerpt(text: str, limit: int) -> str:
    """Return the first `limit` characters of `text` and the count of the rest."""
    if len(text) <= limit:
        return text
    return f"{text[:limit]}\n... and {len(text) - limit} more characters."


def require_outcome(record: RunRecord, expected: Outcome) -> None:
    """Fail unless the run ended with the `expected` outcome.

    Raises:
        AssertionError: If the outcome differs. The message names the
            expected and the actual outcome and holds the diagnosis of the
            run.
    """
    if record.outcome is expected:
        return
    raise AssertionError(
        f"The query was expected to end as {expected.value}, but the outcome "
        f"was {record.outcome.value}.\n{record.diagnosis()}"
    )


def require_stdout_kept(record: RunRecord) -> None:
    """Fail if the run threw its standard output away.

    Every check of the output calls this, because there is no output to check.

    Raises:
        AssertionError: If the run discarded its standard output. The message
            says so and names the step that did it.
    """
    if record.stdout_discarded:
        raise AssertionError(
            "The step checks the standard output, but the scenario discards it "
            "('Given the standard output of each run is discarded'), so there "
            f"is no output to check.\n{record.diagnosis()}"
        )


def require_no_abnormal_outcome(record: RunRecord) -> None:
    """Fail if the run crashed, timed out, reached the output limit or is unclassified.

    No scenario expects these outcomes, so every check of a result calls this
    first.

    Raises:
        AssertionError: If the run ended abnormally. The message names the
            outcome first and holds the diagnosis of the run.
    """
    if record.outcome in ABNORMAL_OUTCOMES:
        raise AssertionError(
            f"The outcome of the run is {record.outcome.value}. No scenario "
            f"expects this outcome.\n{record.diagnosis()}"
        )
