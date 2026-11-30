"""Unit tests for `lib.database` and `read_build_id`, with fake binaries."""

from pathlib import Path

import pytest

from lib.database import (
    DEFAULT_OSM_BASE,
    Database,
    DatabaseBuildError,
    DatabaseType,
    OsmBaseSetting,
    apply_change,
    build_database,
)
from lib.osm3s import BuildIdError, read_build_id
from lib.runner import RunLimits


def _fake_binary(bin_dir: Path, name: str, script: str) -> None:
    """Write an executable shell script as `bin/<name>` in `bin_dir`."""
    path = bin_dir / "bin" / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(f"#!/bin/sh\n{script}\n")
    path.chmod(0o755)


def test_build_database_passes_arguments_and_input(tmp_path: Path) -> None:
    _fake_binary(
        tmp_path,
        "update_database",
        'cat > "${1#--db-dir=}input.xml"; echo "$2" > "${1#--db-dir=}version.txt"',
    )
    db_dir = tmp_path / "db"
    build_database(tmp_path, db_dir, DatabaseType.BASE, "  <osm/>\n", "stamp")
    assert (db_dir / "input.xml").read_text() == "<osm/>"
    assert (db_dir / "version.txt").read_text() == "--version=stamp\n"


def test_build_database_failure_names_status_and_error(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "update_database", "echo 'bad input' >&2; exit 2")
    with pytest.raises(DatabaseBuildError) as info:
        build_database(tmp_path, tmp_path / "db", DatabaseType.BASE, "<osm/>")
    message = str(info.value)
    assert "exit status 2" in message
    assert "bad input" in message
    assert "<osm/>" in message


def test_build_database_needs_a_new_directory(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "update_database", "exit 0")
    (tmp_path / "db").mkdir()
    with pytest.raises(FileExistsError):
        build_database(tmp_path, tmp_path / "db", DatabaseType.BASE, "<osm/>")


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
        build_database(
            tmp_path, tmp_path / "db", DatabaseType.BASE, "<osm/>", limits=limits
        )
    assert "timed out" in str(info.value)


def test_a_timeout_of_the_version_call_fails_with_the_outcome(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "osm3s_query", "sleep 30")
    limits = RunLimits(time_seconds=0.2, kill_grace_seconds=0.2)
    with pytest.raises(BuildIdError, match="timed out"):
        read_build_id(tmp_path, limits)


def _recording_update_database(bin_dir: Path) -> None:
    """Install a fake `update_database` that appends its call to `calls.log`."""
    _fake_binary(
        bin_dir,
        "update_database",
        'log="$(dirname "$0")/calls.log"; '
        'echo "$*" >> "$log"; cat >> "$log"; echo >> "$log"',
    )


def _calls(bin_dir: Path) -> list[str]:
    return (bin_dir / "bin" / "calls.log").read_text().splitlines()


def _arguments(bin_dir: Path) -> list[str]:
    """Return the argument lines of the recorded calls."""
    return [line for line in _calls(bin_dir) if line.startswith("--db-dir")]


@pytest.mark.parametrize(
    ("db_type", "flags"),
    [
        (DatabaseType.BASE, ""),
        (DatabaseType.META, " --meta"),
        (DatabaseType.ATTIC, " --keep-attic"),
    ],
)
def test_import_and_change_use_the_flag_of_the_database_type(
    tmp_path: Path, db_type: DatabaseType, flags: str
) -> None:
    _recording_update_database(tmp_path)
    db_dir = tmp_path / "db"
    database = build_database(tmp_path, db_dir, db_type, "<osm/>", "t1")
    apply_change(tmp_path, database, "<osmChange/>", "t2")
    assert [line.rsplit(" --version=", 1)[0] for line in _arguments(tmp_path)] == [
        f"--db-dir={db_dir}/{flags}"
    ] * 2


def _versions(bin_dir: Path) -> list[str]:
    return [line.rsplit(" ", 1)[1] for line in _arguments(bin_dir)]


def _node(timestamp: str | None) -> str:
    attribute = f' timestamp="{timestamp}"' if timestamp else ""
    return f'<node id="1" lat="1" lon="1"{attribute}/>'


def test_an_override_replaces_the_derived_value_of_import_and_change(
    tmp_path: Path,
) -> None:
    _recording_update_database(tmp_path)
    xml = f"<osm>{_node('2013-07-01T09:00:00Z')}</osm>"
    database = build_database(tmp_path, tmp_path / "db", DatabaseType.META, xml, "t1")
    apply_change(
        tmp_path, database, f"<osmChange><create>{xml}</create></osmChange>", "t2"
    )
    assert _versions(tmp_path) == ["--version=t1", "--version=t2"]
    assert database.osm_base == "t2"


def test_the_import_derives_osm_base_from_the_newest_timestamp(
    tmp_path: Path,
) -> None:
    _recording_update_database(tmp_path)
    xml = f"<osm>{_node('2013-07-01T09:00:00Z')}{_node('2013-07-03T09:00:00Z')}</osm>"
    database = build_database(tmp_path, tmp_path / "db", DatabaseType.ATTIC, xml)
    assert _versions(tmp_path) == ["--version=2013-07-03T09:00:00Z"]
    assert database.osm_base == "2013-07-03T09:00:00Z"


def test_an_import_without_timestamps_uses_the_default(tmp_path: Path) -> None:
    _recording_update_database(tmp_path)
    database = build_database(
        tmp_path, tmp_path / "db", DatabaseType.BASE, f"<osm>{_node(None)}</osm>"
    )
    assert _versions(tmp_path) == [f"--version={DEFAULT_OSM_BASE}"]
    assert database.osm_base == DEFAULT_OSM_BASE


def test_a_change_derives_osm_base_including_deleted_elements(tmp_path: Path) -> None:
    _recording_update_database(tmp_path)
    database = build_database(
        tmp_path,
        tmp_path / "db",
        DatabaseType.META,
        f"<osm>{_node('2013-07-01T09:00:00Z')}</osm>",
    )
    osc = (
        "<osmChange>"
        f"<modify>{_node('2013-07-02T09:00:00Z')}</modify>"
        f"<delete>{_node('2013-07-04T09:00:00Z')}</delete>"
        "</osmChange>"
    )
    apply_change(tmp_path, database, osc)
    assert _versions(tmp_path)[1] == "--version=2013-07-04T09:00:00Z"
    assert database.osm_base == "2013-07-04T09:00:00Z"


def test_a_change_without_timestamps_keeps_the_previous_osm_base(
    tmp_path: Path,
) -> None:
    _recording_update_database(tmp_path)
    database = build_database(
        tmp_path,
        tmp_path / "db",
        DatabaseType.META,
        f"<osm>{_node('2013-07-01T09:00:00Z')}</osm>",
    )
    apply_change(
        tmp_path, database, f"<osmChange><create>{_node(None)}</create></osmChange>"
    )
    assert _versions(tmp_path) == ["--version=2013-07-01T09:00:00Z"] * 2
    assert database.osm_base == "2013-07-01T09:00:00Z"


def test_a_change_older_than_the_osm_base_fails_before_update_database_runs(
    tmp_path: Path,
) -> None:
    _recording_update_database(tmp_path)
    database = build_database(
        tmp_path,
        tmp_path / "db",
        DatabaseType.META,
        f"<osm>{_node('2013-07-05T09:00:00Z')}</osm>",
    )
    osc = f"<osmChange><create>{_node('2013-07-02T09:00:00Z')}</create></osmChange>"
    with pytest.raises(DatabaseBuildError) as info:
        apply_change(tmp_path, database, osc)
    message = str(info.value)
    assert "Change 1 has newest timestamp 2013-07-02T09:00:00Z" in message
    assert "older than the current osm_base 2013-07-05T09:00:00Z" in message
    assert "must not go back in time" in message
    assert database.changes_applied == 0
    assert database.osm_base == "2013-07-05T09:00:00Z"
    assert len(_arguments(tmp_path)) == 1


def test_a_change_with_the_same_timestamp_as_the_osm_base_is_allowed(
    tmp_path: Path,
) -> None:
    _recording_update_database(tmp_path)
    xml = f"<osm>{_node('2013-07-05T09:00:00Z')}</osm>"
    database = build_database(tmp_path, tmp_path / "db", DatabaseType.META, xml)
    apply_change(tmp_path, database, f"<osmChange><create>{xml}</create></osmChange>")
    assert database.osm_base == "2013-07-05T09:00:00Z"
    assert database.changes_applied == 1


def test_an_override_is_exempt_from_the_older_timestamp_check(tmp_path: Path) -> None:
    _recording_update_database(tmp_path)
    database = build_database(
        tmp_path,
        tmp_path / "db",
        DatabaseType.META,
        f"<osm>{_node('2013-07-05T09:00:00Z')}</osm>",
    )
    osc = f"<osmChange><create>{_node('2013-07-02T09:00:00Z')}</create></osmChange>"
    apply_change(tmp_path, database, osc, "2013-07-01T00:00:00Z")
    assert database.osm_base == "2013-07-01T00:00:00Z"


def test_an_invalid_timestamp_in_the_import_names_the_data(tmp_path: Path) -> None:
    _recording_update_database(tmp_path)
    xml = f"<osm>{_node('2013-07-01')}</osm>"
    with pytest.raises(DatabaseBuildError, match="The starting data") as info:
        build_database(tmp_path, tmp_path / "db", DatabaseType.BASE, xml)
    assert "2013-07-01" in str(info.value)
    assert xml in str(info.value)
    assert not (tmp_path / "bin" / "calls.log").exists()


def test_an_invalid_timestamp_in_a_change_leaves_the_database_unchanged(
    tmp_path: Path,
) -> None:
    _recording_update_database(tmp_path)
    database = build_database(
        tmp_path,
        tmp_path / "db",
        DatabaseType.META,
        f"<osm>{_node('2013-07-01T09:00:00Z')}</osm>",
    )
    osc = f"<osmChange><create>{_node('July')}</create></osmChange>"
    with pytest.raises(DatabaseBuildError, match="Change 1") as info:
        apply_change(tmp_path, database, osc)
    assert osc in str(info.value)
    assert database.changes_applied == 0
    assert database.osm_base == "2013-07-01T09:00:00Z"
    assert len(_arguments(tmp_path)) == 1


def test_text_that_is_not_xml_names_the_data(tmp_path: Path) -> None:
    _recording_update_database(tmp_path)
    with pytest.raises(DatabaseBuildError, match="not well-formed"):
        build_database(tmp_path, tmp_path / "db", DatabaseType.BASE, "<osm>")


def test_a_change_that_is_not_xml_names_the_change(tmp_path: Path) -> None:
    _recording_update_database(tmp_path)
    database = build_database(tmp_path, tmp_path / "db", DatabaseType.BASE, "<osm/>")
    with pytest.raises(DatabaseBuildError, match="Change 1: .*not well-formed"):
        apply_change(tmp_path, database, "<osmChange>")
    assert database.changes_applied == 0


def test_an_empty_override_is_used_and_not_ignored(tmp_path: Path) -> None:
    _recording_update_database(tmp_path)
    xml = f"<osm>{_node('2013-07-01T09:00:00Z')}</osm>"
    database = build_database(tmp_path, tmp_path / "db", DatabaseType.BASE, xml, "")
    assert _versions(tmp_path) == ["--version="]
    assert database.osm_base == ""


def test_osm_base_setting_has_no_override_at_first() -> None:
    assert OsmBaseSetting().override is None


def test_build_database_returns_the_new_database(tmp_path: Path) -> None:
    _recording_update_database(tmp_path)
    db_dir = tmp_path / "db"
    database = build_database(tmp_path, db_dir, DatabaseType.ATTIC, "<osm/>")
    assert database == Database(db_dir, DatabaseType.ATTIC)


def test_apply_change_counts_the_changes(tmp_path: Path) -> None:
    _recording_update_database(tmp_path)
    database = build_database(tmp_path, tmp_path / "db", DatabaseType.META, "<osm/>")
    apply_change(tmp_path, database, "<osmChange/>")
    apply_change(tmp_path, database, "<osmChange/>")
    assert database.changes_applied == 2


def test_changes_run_in_order_with_their_own_input(tmp_path: Path) -> None:
    _recording_update_database(tmp_path)
    database = build_database(tmp_path, tmp_path / "db", DatabaseType.META, "<osm/>")
    apply_change(tmp_path, database, "<osmChange>first</osmChange>")
    apply_change(tmp_path, database, "<osmChange>second</osmChange>")
    inputs = [line for line in _calls(tmp_path) if not line.startswith("--db-dir")]
    assert inputs == [
        "<osm/>",
        "<osmChange>first</osmChange>",
        "<osmChange>second</osmChange>",
    ]


def test_a_failed_change_fails_like_a_failed_import(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "update_database", "echo 'bad change' >&2; exit 255")
    database = Database(tmp_path / "db", DatabaseType.ATTIC)
    with pytest.raises(DatabaseBuildError) as info:
        apply_change(tmp_path, database, "<osmChange/>")
    message = str(info.value)
    assert "failed to apply change 1 of the scenario" in message
    assert "exit status 255" in message
    assert "bad change" in message
    assert "<osmChange/>" in message


def test_a_failed_change_message_names_the_number_of_the_change(
    tmp_path: Path,
) -> None:
    _fake_binary(
        tmp_path,
        "update_database",
        'count="$(dirname "$0")/count"; echo x >> "$count"; '
        '[ "$(wc -l < "$count")" -lt 3 ] || exit 1',
    )
    database = build_database(tmp_path, tmp_path / "db", DatabaseType.BASE, "<osm/>")
    apply_change(tmp_path, database, "<osmChange/>")
    with pytest.raises(DatabaseBuildError, match="failed to apply change 2 of"):
        apply_change(tmp_path, database, "<osmChange/>")
    assert database.changes_applied == 1


def test_a_failed_import_message_says_it_was_the_starting_data(
    tmp_path: Path,
) -> None:
    _fake_binary(tmp_path, "update_database", "exit 1")
    with pytest.raises(DatabaseBuildError, match="failed to import the starting data"):
        build_database(tmp_path, tmp_path / "db", DatabaseType.BASE, "<osm/>")


def test_a_timeout_of_a_change_fails_with_the_outcome(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "update_database", "sleep 30")
    limits = RunLimits(time_seconds=0.2, kill_grace_seconds=0.2)
    database = Database(tmp_path / "db", DatabaseType.META)
    with pytest.raises(DatabaseBuildError, match="timed out"):
        apply_change(tmp_path, database, "<osmChange/>", limits=limits)


STARTING_NODE_AFTER_WAY = '<osm><way id="5"/><node id="1"/></osm>'
CHANGE_NODE_AFTER_WAY = (
    '<osmChange><modify><way id="5"/></modify>'
    '<delete><node id="1"/></delete></osmChange>'
)


def test_starting_data_with_a_node_after_a_way_is_rejected(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "update_database", "exit 0")
    with pytest.raises(DatabaseBuildError) as info:
        build_database(
            tmp_path, tmp_path / "db", DatabaseType.BASE, STARTING_NODE_AFTER_WAY
        )
    message = str(info.value)
    assert "The starting data" in message
    assert "node 1 comes after way 5" in message
    assert not (tmp_path / "db").exists()


def test_starting_data_with_a_way_after_a_relation_is_rejected(
    tmp_path: Path,
) -> None:
    _fake_binary(tmp_path, "update_database", "exit 0")
    text = '<osm><node id="1"/><relation id="8"/><way id="5"/></osm>'
    with pytest.raises(DatabaseBuildError, match="way 5 comes after relation 8"):
        build_database(tmp_path, tmp_path / "db", DatabaseType.BASE, text)


def test_the_check_names_the_latest_element_of_a_later_type(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "update_database", "exit 0")
    text = '<osm><way id="5"/><relation id="8"/><node id="1"/></osm>'
    with pytest.raises(DatabaseBuildError, match="node 1 comes after relation 8"):
        build_database(tmp_path, tmp_path / "db", DatabaseType.BASE, text)


def test_the_order_counts_across_the_blocks_of_a_change(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "update_database", "exit 0")
    database = build_database(tmp_path, tmp_path / "db", DatabaseType.BASE, "<osm/>")
    with pytest.raises(DatabaseBuildError) as info:
        apply_change(tmp_path, database, CHANGE_NODE_AFTER_WAY)
    message = str(info.value)
    assert "Change 1" in message
    assert "node 1 comes after way 5" in message
    assert database.changes_applied == 0


def test_the_second_change_is_named_by_its_number(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "update_database", "exit 0")
    database = build_database(tmp_path, tmp_path / "db", DatabaseType.BASE, "<osm/>")
    apply_change(
        tmp_path, database, '<osmChange><create><node id="1"/></create></osmChange>'
    )
    with pytest.raises(DatabaseBuildError, match="Change 2"):
        apply_change(tmp_path, database, CHANGE_NODE_AFTER_WAY)


def test_the_order_is_checked_even_with_an_osm_base_override(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "update_database", "exit 0")
    with pytest.raises(DatabaseBuildError, match="comes after"):
        build_database(
            tmp_path,
            tmp_path / "db",
            DatabaseType.BASE,
            STARTING_NODE_AFTER_WAY,
            "2013-01-01T00:00:00Z",
        )


def test_data_in_the_right_order_is_accepted(tmp_path: Path) -> None:
    _fake_binary(tmp_path, "update_database", "exit 0")
    database = build_database(
        tmp_path,
        tmp_path / "db",
        DatabaseType.BASE,
        '<osm><node id="2"/><node id="1"/><way id="5"/><way id="4"/>'
        '<relation id="9"/></osm>',
    )
    apply_change(
        tmp_path,
        database,
        '<osmChange><modify><node id="1"/></modify><delete><node id="2"/></delete>'
        '<create><way id="6"/></create><modify><relation id="9"/></modify>'
        "</osmChange>",
    )
    assert database.changes_applied == 1
