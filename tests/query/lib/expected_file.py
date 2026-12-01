"""Reads an expected result from a file beside a feature file."""

from pathlib import Path


class ExpectedFileError(Exception):
    """The file of an expected result is outside `features/` or cannot be read."""


def read_expected_file(feature_file: Path, rel_feature_file: Path, name: str) -> str:
    """Return the text of the file `name`, relative to the feature file.

    Args:
        feature_file: The absolute path of the feature file.
        rel_feature_file: The path of the feature file relative to the
            `features/` directory, such as `filters/tags.feature`.
        name: The path of the expected file, relative to the directory of the
            feature file.

    Raises:
        ExpectedFileError: If the path leaves the `features/` directory, or the
            file does not exist or cannot be read as UTF-8 text.
    """
    features_dir = feature_file.parents[len(rel_feature_file.parts) - 1].resolve()
    path = (feature_file.parent / name).resolve()
    if not path.is_relative_to(features_dir):
        raise ExpectedFileError(
            f'The expected file "{name}" is outside the features directory '
            f"{features_dir}. It must lie beside the feature file or below "
            "the features directory."
        )
    try:
        return path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as error:
        raise ExpectedFileError(
            f'The expected file "{name}" cannot be read from {path}. {error}'
        ) from error
