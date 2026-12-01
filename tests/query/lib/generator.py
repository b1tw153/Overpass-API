"""Runs a generator binary of the old suite and returns the OSM XML it writes."""

from pathlib import Path

from lib.run_record import Outcome
from lib.runner import RunLimits, run_binary

SIZE_PARAMETER = "size"
"""The required parameter of a generator. It is the first argument."""

ARGUMENTS_PARAMETER = "arguments"
"""The optional parameter of a generator. Its value is split at spaces and passed
after the size."""


class GeneratorError(Exception):
    """A generator step is not valid, or the generator did not complete."""


def run_generator(
    bin_dir: Path,
    name: str,
    parameters: list[list[str]],
    limits: RunLimits | None = None,
) -> str:
    """Run the generator `test-bin/<name>` and return its standard output.

    Args:
        bin_dir: The directory that holds `test-bin/`.
        name: The file name of the generator in `test-bin/`.
        parameters: The rows of the table of the step, each with a name and a
            value. The names allowed are `size` and `arguments`. The table
            must have exactly one `size` row, which is the first argument of
            the generator, and may have one `arguments` row. Its value is split
            at spaces and passed after the size.
        limits: The time and output limits of the run. The defaults apply if
            None.

    Returns:
        The standard output of the generator, which is OSM XML.

    Raises:
        GeneratorError: If the name or the table is not valid, or if the
            generator does not complete, including when it reaches a limit, or
            if the limits discard its standard output. The message holds the
            diagnosis of the run.
    """
    arguments = _read_arguments(parameters)
    command_text = " ".join([name, *arguments])
    program = bin_dir / "test-bin" / name
    if Path(name).name != name or not program.is_file():
        raise GeneratorError(
            f"The generator {name!r} does not exist in {bin_dir / 'test-bin'}."
        )
    record = run_binary([str(program), *arguments], "", limits)
    if record.outcome is not Outcome.COMPLETED:
        raise GeneratorError(
            f"The generator {command_text} did not complete.\n{record.diagnosis()}"
        )
    if record.stdout_discarded:
        raise GeneratorError(
            f"The generator {command_text} ran with its standard output "
            "discarded. The step 'Given the standard output of each run is "
            "discarded' must come after the database step."
        )
    return record.stdout


def _read_arguments(parameters: list[list[str]]) -> list[str]:
    """Return the arguments of the generator, or raise if the table is not valid."""
    values: dict[str, str] = {}
    for row in parameters:
        if len(row) != 2:
            raise GeneratorError(
                f"Each row of the generator table needs a name and a value, "
                f"but got {row!r}."
            )
        key, value = row
        if key not in (SIZE_PARAMETER, ARGUMENTS_PARAMETER):
            raise GeneratorError(
                f"The generator table has the parameter {key!r}. "
                f"Only {SIZE_PARAMETER!r} and {ARGUMENTS_PARAMETER!r} are supported."
            )
        if key in values:
            raise GeneratorError(f"The generator table has {key!r} twice.")
        values[key] = value
    if SIZE_PARAMETER not in values:
        raise GeneratorError(f"The generator table needs a row for {SIZE_PARAMETER!r}.")
    return [values[SIZE_PARAMETER], *values.get(ARGUMENTS_PARAMETER, "").split()]
