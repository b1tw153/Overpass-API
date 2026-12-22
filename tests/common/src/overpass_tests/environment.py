"""Pytest plugin that locates the installed Overpass API executables."""

from pathlib import Path

import pytest

from overpass_tests.wrappers.osm3s_query import osm3s_query_version

PREFIX_OPTION = "--overpass-prefix"
PREFIX_INI = "overpass_prefix"


def pytest_addoption(parser: pytest.Parser) -> None:
    """Add the option and ini setting for the install prefix."""
    parser.addoption(
        PREFIX_OPTION,
        type=Path,
        metavar="DIR",
        help="Install prefix of the Overpass API build, as given to "
        f"configure --prefix. Overrides the {PREFIX_INI} ini setting.",
    )
    parser.addini(
        PREFIX_INI,
        type="paths",
        default=[],
        help="Install prefix of the Overpass API build, as given to "
        "configure --prefix.",
    )


@pytest.fixture(scope="session")
def overpass_prefix(pytestconfig: pytest.Config) -> Path:
    """Return the absolute path of the install prefix.

    The command-line option takes precedence over the ini setting. A
    relative path on the command line is taken from the directory where
    pytest was started. A relative path in the ini setting is taken from
    the directory of the config file.

    Stops the test run if neither names exactly one directory, or if
    the directory doesn't exist.
    """
    option: Path | None = pytestconfig.getoption(PREFIX_OPTION)
    ini_paths: list[Path] = pytestconfig.getini(PREFIX_INI)
    if option is not None:
        prefix = pytestconfig.invocation_params.dir / option
        source = f"the {PREFIX_OPTION} option"
    elif len(ini_paths) == 1:
        prefix = ini_paths[0]
        source = f"the {PREFIX_INI} ini setting"
    else:
        pytest.exit(
            f"The {PREFIX_OPTION} option or the {PREFIX_INI} ini setting must "
            "name one install prefix directory.",
            returncode=pytest.ExitCode.USAGE_ERROR,
        )
    prefix = prefix.resolve()
    if not prefix.is_dir():
        pytest.exit(
            f"The {prefix} directory from {source} doesn't exist.",
            returncode=pytest.ExitCode.USAGE_ERROR,
        )
    return prefix


@pytest.fixture(scope="session")
def overpass_bin_dir(overpass_prefix: Path) -> Path:
    """Return the absolute path of the bin directory under the prefix.

    Stops the test run if the directory doesn't exist.
    """
    bin_dir = overpass_prefix / "bin"
    if not bin_dir.is_dir():
        pytest.exit(
            f"The {bin_dir} directory doesn't exist.",
            returncode=pytest.ExitCode.USAGE_ERROR,
        )
    return bin_dir


@pytest.fixture(scope="session")
def generator(overpass_bin_dir: Path) -> str:
    """Return the generator that the build names in its responses."""
    version, source_hash = osm3s_query_version(overpass_bin_dir)
    return f"Overpass API {version} {source_hash[:8]}"
