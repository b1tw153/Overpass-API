"""Runs a generator binary of the old suite and returns the OSM XML it writes."""

import shlex
from pathlib import Path

from lib.run_record import Outcome
from lib.runner import RunLimits, run_binary


class GeneratorError(Exception):
    """A generator step is not valid, or the generator did not complete."""


def run_generator(
    bin_dir: Path,
    name: str,
    arguments: str,
    limits: RunLimits | None = None,
) -> str:
    """Run the generator `test-bin/<name>` and return its standard output.

    Args:
        bin_dir: The directory that holds `test-bin/`.
        name: The file name of the generator in `test-bin/`.
        arguments: The command line arguments of the generator as one string.
            It is split as a POSIX shell does, so `''` is an empty argument.
            The parts are passed after the name in order. It must hold at
            least one part.
        limits: The time and output limits of the run. The defaults apply if
            None.

    Returns:
        The standard output of the generator, which is OSM XML.

    Raises:
        GeneratorError: If the name or the arguments are not valid, or if the
            generator does not complete, including when it reaches a limit, or
            if the limits discard its standard output. The message holds the
            diagnosis of the run.
    """
    try:
        parts = shlex.split(arguments)
    except ValueError as error:
        raise GeneratorError(
            f"The arguments {arguments!r} of the generator {name!r} are not "
            f"valid: {error}."
        ) from error
    if not parts:
        raise GeneratorError(
            f"The generator {name!r} needs arguments, for example the size, "
            "but the argument string is empty."
        )
    command_text = shlex.join([name, *parts])
    program = bin_dir / "test-bin" / name
    if Path(name).name != name or not program.is_file():
        raise GeneratorError(
            f"The generator {name!r} does not exist in {bin_dir / 'test-bin'}."
        )
    record = run_binary([str(program), *parts], "", limits)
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
