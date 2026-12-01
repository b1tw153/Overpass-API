"""The limits that apply to the runs of one scenario."""

import dataclasses

from lib.database import DATABASE_TIMESTAMP
from lib.runner import RunLimits


def _describe_runs(count: int) -> str:
    """Say `1 run` or `3 runs`."""
    return f"{count} run" if count == 1 else f"{count} runs"


class RunSettingsError(Exception):
    """A scenario sets a limit in a way that is not allowed."""


class RunSettings:
    """The run limits of one scenario and the count of its runs.

    A scenario starts with the default limits. Each call of `start_run` counts a
    run, and from then on the time limit can no longer change. The only way to
    get the limits for a run is `start_run`, so no run escapes the count.
    """

    def __init__(self, limits: RunLimits) -> None:
        """Start a scenario with `limits` and no runs."""
        self._limits = limits
        self._runs_started = 0
        self._database_timestamp: str | None = DATABASE_TIMESTAMP

    def set_time_limit(self, seconds: float) -> None:
        """Set the time limit of every later run in the scenario.

        Raises:
            RunSettingsError: If `seconds` is not positive, or if a binary has
                already run in the scenario.
        """
        if not seconds > 0:
            raise RunSettingsError(
                f"The time limit must be a positive number of seconds, not {seconds}."
            )
        if self._runs_started > 0:
            raise RunSettingsError(
                "The step that sets the time limit must come before every step "
                "that runs a binary, but "
                f"{_describe_runs(self._runs_started)} already happened in this "
                "scenario."
            )
        self._limits = dataclasses.replace(self._limits, time_seconds=seconds)

    @property
    def database_timestamp(self) -> str | None:
        """The `--version` value of the imports and changes, None for no option."""
        return self._database_timestamp

    def drop_database_timestamp(self) -> None:
        """Make every import and change of the scenario run without `--version`.

        Raises:
            RunSettingsError: If a binary has already run in the scenario.
        """
        if self._runs_started > 0:
            raise RunSettingsError(
                "The step that drops the database timestamp must come before "
                "every step that imports data or runs a binary, but "
                f"{_describe_runs(self._runs_started)} already happened in this "
                "scenario."
            )
        self._database_timestamp = None

    def discard_stdout(self) -> None:
        """Throw away the standard output of every later run in the scenario.

        The step belongs after the database step, because a generator run
        needs its standard output.
        """
        self._limits = dataclasses.replace(self._limits, discard_stdout=True)

    def start_run(self) -> RunLimits:
        """Count a run that is about to start and return its limits."""
        self._runs_started += 1
        return self._limits
