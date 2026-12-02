"""Reads a file that a scenario names, relative to its feature file."""

from collections.abc import Callable

from lib.scenario_tags import describe_scenario, source_of


class ScenarioFileError(Exception):
    """A file that a scenario names is outside `features/` or cannot be read."""


def read_scenario_file(scenario: Callable[..., object], name: str, purpose: str) -> str:
    """Return the text of the file `name`, relative to the feature file of `scenario`.

    Args:
        scenario: The test function of the scenario.
        name: The path of the file, relative to the directory of the feature
            file of the scenario.
        purpose: What the file holds, as in `expected result`. It starts the
            error messages, as in `The expected result file "a.osm"`.

    Raises:
        ScenarioFileError: If the feature file of the scenario is unknown, if
            the path leaves the features directory, or if the file does not
            exist or cannot be read as UTF-8 text.
    """
    source = source_of(scenario)
    if source is None:
        raise ScenarioFileError(
            f"The feature file of the scenario {describe_scenario(scenario)} "
            "is unknown."
        )
    path = (source.feature_file.parent / name).resolve()
    subject = f'The {purpose} file "{name}"'
    if not path.is_relative_to(source.features_dir.resolve()):
        raise ScenarioFileError(
            f"{subject} is outside the features directory {source.features_dir}. "
            "It must lie beside the feature file or below the features directory."
        )
    if not path.is_file():
        raise ScenarioFileError(f"{subject} does not exist: {path}")
    try:
        return path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as error:
        raise ScenarioFileError(
            f"{subject} cannot be read from {path}. {error}"
        ) from error
