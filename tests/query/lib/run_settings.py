"""The limits that apply to the runs of one scenario."""

import dataclasses
from dataclasses import dataclass

from lib.runner import RunLimits


class RunSettingsError(Exception):
    """A scenario sets a limit in a way that is not allowed."""


@dataclass
class RunSettings:
    """The run limits of one scenario and whether a binary has run yet.

    A scenario starts with the default limits. Each call of `limits_for_run`
    marks that a binary is about to run, and from then on the limits are fixed.
    """

    limits: RunLimits
    runs_started: int = 0

    def raise_time_limit(self, seconds: float) -> None:
        """Set the time limit of every later run in the scenario.

        Raises:
            RunSettingsError: If `seconds` is not positive, or if a binary has
                already run in the scenario.
        """
        if not seconds > 0:
            raise RunSettingsError(
                f"The time limit must be a positive number of seconds, not {seconds}."
            )
        if self.runs_started > 0:
            raise RunSettingsError(
                "The step that sets the time limit must come before every step "
                f"that runs a binary, but {self.runs_started} run(s) already "
                "happened in this scenario."
            )
        self.limits = dataclasses.replace(self.limits, time_seconds=seconds)

    def limits_for_run(self) -> RunLimits:
        """Return the limits for the next run and count that run."""
        self.runs_started += 1
        return self.limits
