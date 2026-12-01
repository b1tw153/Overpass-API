"""The limits that apply to the runs of one scenario."""

import dataclasses

from lib.runner import RunLimits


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
                f"that runs a binary, but {self._runs_started} run(s) already "
                "happened in this scenario."
            )
        self._limits = dataclasses.replace(self._limits, time_seconds=seconds)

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
