"""Unit tests for `lib.database` and `read_build_id`, with fake binaries."""

from pathlib import Path

import pytest

from lib.database import DatabaseBuildError, build_base_database
from lib.osm3s import BuildIdError, read_build_id
from lib.runner import RunLimits


def _fake_binary(bin_dir: Path, name: str, script: str) -> None:
    """Write an executable shell script as `bin/<name>` in `bin_dir`."""
    path = bin_dir / "bin" / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(f"#!/bin/sh\n{script}\n")
    path.chmod(0o755)


def test_build_base_database_passes_arguments_and_input(tmp_path: Path) -> None:
    _fake_binary(
        tmp_path,
        "update_database",
        'cat > "${1#--db-dir=}input.xml"; echo "$2" > "${1#--db-dir=}version.txt"',
    )
    db_dir = tmp_path / "db"
    build_base_database(tmp_path, db_dir, "  <osm/>\n", "stamp")
    assert (db_dir / "input.xml").read_text() == "<osm/>"
    assert (db_dir / "version.txt").read_text() == "--version=stamp\n"


def test_build_base_database_failure_names_status_and_error(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "update_database", "echo 'bad input' >&2; exit 2")
    with pytest.raises(DatabaseBuildError) as info:
        build_base_database(tmp_path, tmp_path / "db", "<osm/>")
    message = str(info.value)
    assert "exit status 2" in message
    assert "bad input" in message
    assert "<osm/>" in message


def test_build_base_database_needs_a_new_directory(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "update_database", "exit 0")
    (tmp_path / "db").mkdir()
    with pytest.raises(FileExistsError):
        build_base_database(tmp_path, tmp_path / "db", "<osm/>")


def test_read_build_id(tmp_path: Path) -> None:
    version_line = "Overpass API version 0.7.62.11 " + "87bfad18" + "0" * 32
    _fake_binary(tmp_path, "osm3s_query", f"echo '{version_line}'")
    assert read_build_id(tmp_path) == "0.7.62.11 87bfad18"


def test_read_build_id_failure_names_status_and_error(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "osm3s_query", "echo 'no such option' >&2; exit 4")
    with pytest.raises(BuildIdError) as info:
        read_build_id(tmp_path)
    assert "exit status 4" in str(info.value)
    assert "no such option" in str(info.value)


def test_read_build_id_rejects_unexpected_output(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "osm3s_query", "echo hello")
    with pytest.raises(BuildIdError, match="Expected the version output"):
        read_build_id(tmp_path)


def test_a_timeout_of_the_import_fails_with_the_outcome(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "update_database", "sleep 30")
    limits = RunLimits(time_seconds=0.2, kill_grace_seconds=0.2)
    with pytest.raises(DatabaseBuildError) as info:
        build_base_database(tmp_path, tmp_path / "db", "<osm/>", limits=limits)
    assert "timed out" in str(info.value)


def test_a_timeout_of_the_version_call_fails_with_the_outcome(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "osm3s_query", "sleep 30")
    limits = RunLimits(time_seconds=0.2, kill_grace_seconds=0.2)
    with pytest.raises(BuildIdError, match="timed out"):
        read_build_id(tmp_path, limits)
