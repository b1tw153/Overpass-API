"""pytest configuration: the `--bin-dir` option and shared fixtures."""

from pathlib import Path

import pytest

from lib.runner import read_build_id

pytest_plugins = ["steps.database", "steps.query", "steps.xml_result"]

REQUIRED_BINARIES = ("update_database", "osm3s_query")

BIN_DIR_KEY = pytest.StashKey[Path]()


def pytest_addoption(parser: pytest.Parser) -> None:
    """Add the required option `--bin-dir`."""
    parser.addoption(
        "--bin-dir",
        action="store",
        default=None,
        help="Directory with the built Overpass binaries. It holds bin/.",
    )


def pytest_configure(config: pytest.Config) -> None:
    """Check `--bin-dir` and store it, unless the user only asks for help."""
    if config.option.help:
        return
    value = config.getoption("--bin-dir")
    if value is None:
        raise pytest.UsageError("The option --bin-dir=<directory> is required.")
    bin_dir = Path(value)
    missing = [
        name for name in REQUIRED_BINARIES if not (bin_dir / "bin" / name).is_file()
    ]
    if missing:
        raise pytest.UsageError(
            f"The directory {bin_dir} lacks the binaries "
            f"{', '.join('bin/' + name for name in missing)}."
        )
    config.stash[BIN_DIR_KEY] = bin_dir


@pytest.fixture(scope="session")
def bin_dir(pytestconfig: pytest.Config) -> Path:
    """The directory with the built Overpass binaries."""
    return pytestconfig.stash[BIN_DIR_KEY]


@pytest.fixture(scope="session")
def build_id(bin_dir: Path) -> str:
    """The version and source hash prefix of the build, read once."""
    return read_build_id(bin_dir)
