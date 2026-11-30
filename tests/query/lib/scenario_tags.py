"""Reads the tags of a scenario as data and checks them at collection."""

import re
from collections.abc import Callable, Iterable
from dataclasses import dataclass, field

import pytest

_ID = re.compile(r"id:(?P<value>Q\d{4})")
_OLD = re.compile(r"old:(?P<value>\w+-\w+)")
_TAGS_ATTRIBUTE = "scenario_tags"


@dataclass
class ScenarioTags:
    """The tags of one scenario.

    `id` is the stable ID from `@id:Q0001`, or None if the scenario has none.
    `old` lists the old cases from the tags `@old:osm3s_query-3`. `unknown` lists
    the tags that the suite does not allow.
    """

    id: str | None = None
    old: list[str] = field(default_factory=list)
    unknown: list[str] = field(default_factory=list)
    repeated_id: bool = False


def apply_tag(tag: str, function: Callable[..., object]) -> None:
    """Record a tag of a scenario in the properties of its test function.

    The tag `slow` becomes the pytest marker of that name. The tags `id:<ID>`
    and `old:<runner>-<case>` are data and become no marker. Any other tag is
    recorded as unknown, and `check_scenario_tags` rejects it.
    """
    if tag == "slow":
        pytest.mark.slow(function)
        return
    tags = tags_of(function)
    if (match := _ID.fullmatch(tag)) is not None:
        tags.repeated_id = tags.repeated_id or tags.id is not None
        tags.id = match["value"]
    elif (match := _OLD.fullmatch(tag)) is not None:
        tags.old.append(match["value"])
    else:
        tags.unknown.append(tag)


def tags_of(function: Callable[..., object]) -> ScenarioTags:
    """Return the recorded tags of a test function, an empty record if none."""
    existing = getattr(function, _TAGS_ATTRIBUTE, None)
    if isinstance(existing, ScenarioTags):
        return existing
    created = ScenarioTags()
    setattr(function, _TAGS_ATTRIBUTE, created)
    return created


def check_scenario_tags(scenarios: Iterable[tuple[str, ScenarioTags]]) -> list[str]:
    """Find the tag errors in the scenarios.

    Args:
        scenarios: The name of each scenario with its tags.

    Returns:
        One message for each scenario without an ID, with more than one ID or
        with an unknown tag, and for each ID that two scenarios share. The list
        is empty if all tags are valid.
    """
    problems: list[str] = []
    owners: dict[str, list[str]] = {}
    for name, tags in scenarios:
        if tags.id is None:
            problems.append(f"The scenario {name!r} has no tag like @id:Q0001.")
        else:
            owners.setdefault(tags.id, []).append(name)
        if tags.repeated_id:
            problems.append(f"The scenario {name!r} has more than one @id tag.")
        problems += [
            f"The scenario {name!r} has the unknown tag @{tag}. The allowed tags "
            "are @id:Q<four digits>, @old:<runner>-<case> and @slow."
            for tag in tags.unknown
        ]
    problems += [
        f"The ID {tag_id} is used by more than one scenario: "
        + ", ".join(repr(name) for name in names)
        for tag_id, names in owners.items()
        if len(names) > 1
    ]
    return problems
