"""Reads an expected result from a file beside a feature file."""

from pathlib import Path


class ExpectedFileError(Exception):
    """The file of an expected result is outside `features/` or cannot be read."""


def read_expected_file(feature_file: Path, features_dir: Path, name: str) -> str:
    """Return the text of the file `name`, relative to the feature file.

    Args:
        feature_file: The absolute path of the feature file.
        features_dir: The directory that holds all feature files.
        name: The path of the expected file, relative to the directory of the
            feature file.

    Raises:
        ExpectedFileError: If the path leaves the features directory, or the
            file does not exist or cannot be read as UTF-8 text.
    """
    path = (feature_file.parent / name).resolve()
    if not path.is_relative_to(features_dir.resolve()):
        raise ExpectedFileError(
            f'The expected file "{name}" is outside the features directory '
            f"{features_dir}. It must lie beside the feature file or below "
            "the features directory."
        )
    if not path.is_file():
        raise ExpectedFileError(f'The expected file "{name}" does not exist: {path}')
    try:
        return path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as error:
        raise ExpectedFileError(
            f'The expected file "{name}" cannot be read from {path}. {error}'
        ) from error
