"""Unit tests for `lib.osm_base`. They do not run Overpass."""

from datetime import UTC, datetime

import pytest

from lib.osm_base import TimestampError, newest_timestamp, parse_timestamp


def _node(timestamp: str) -> str:
    return f'<node id="1" lat="1" lon="1" timestamp="{timestamp}"/>'


def test_returns_the_newest_of_several_timestamps() -> None:
    text = (
        "<osm>"
        + _node("2013-07-01T09:00:00Z")
        + '<way id="2" timestamp="2013-07-03T09:00:00Z"/>'
        + '<relation id="3" timestamp="2013-07-02T09:00:00Z"/>'
        + "</osm>"
    )
    assert newest_timestamp(text) == "2013-07-03T09:00:00Z"


def test_compares_as_times_not_as_text() -> None:
    text = f"<osm>{_node('2013-07-09T09:00:00Z')}{_node('2013-07-10T09:00:00Z')}</osm>"
    assert newest_timestamp(text) == "2013-07-10T09:00:00Z"


@pytest.mark.parametrize("part", ["create", "modify", "delete"])
def test_counts_elements_in_each_part_of_a_change(part: str) -> None:
    text = (
        "<osmChange>"
        f"<create>{_node('2013-07-01T09:00:00Z')}</create>"
        f"<{part}>{_node('2013-07-09T09:00:00Z')}</{part}>"
        "</osmChange>"
    )
    assert newest_timestamp(text) == "2013-07-09T09:00:00Z"


def test_returns_none_without_timestamps() -> None:
    text = '<osm><node id="1" lat="1" lon="1"/></osm>'
    assert newest_timestamp(text) is None


def test_ignores_other_elements_with_a_timestamp() -> None:
    text = '<osm><note timestamp="2020-01-01T00:00:00Z"/></osm>'
    assert newest_timestamp(text) is None


@pytest.mark.parametrize(
    "timestamp",
    [
        "2013-07-01",
        "2013-07-01 09:00:00",
        "2013-07-01T09:00:00",
        "2013-07-01T09:00:00+00:00",
        "2013-13-01T09:00:00Z",
        "2013-07-32T09:00:00Z",
        "",
    ],
)
def test_rejects_an_invalid_timestamp(timestamp: str) -> None:
    with pytest.raises(TimestampError, match="YYYY-MM-DDTHH:MM:SSZ"):
        newest_timestamp(f"<osm>{_node(timestamp)}</osm>")


def test_the_error_names_the_element() -> None:
    with pytest.raises(TimestampError, match='<node id="1">'):
        newest_timestamp(f"<osm>{_node('x')}</osm>")


def test_rejects_text_that_is_not_xml() -> None:
    with pytest.raises(TimestampError, match="not well-formed"):
        newest_timestamp("<osm>")


def test_parse_timestamp_returns_the_time_in_utc() -> None:
    assert parse_timestamp("2013-07-01T09:30:15Z", "The value") == datetime(
        2013, 7, 1, 9, 30, 15, tzinfo=UTC
    )


def test_parse_timestamp_error_starts_with_the_given_subject() -> None:
    with pytest.raises(TimestampError, match=r"^The osm_base value has the timestamp"):
        parse_timestamp("x", "The osm_base value")
