"""Reads the tags of a scenario as data and checks them at collection."""

import re
from collections.abc import Callable, Iterable
from dataclasses import dataclass, field
from pathlib import Path

import pytest
from pytest_bdd.gherkin_parser import Child, get_gherkin_document
from pytest_bdd.parser import Step
from pytest_bdd.scenario import scenario_wrapper_template_registry

_ID = re.compile(r"id:(?P<value>Q\d{4})")
_OLD = re.compile(r"old:(?P<value>\w+-\w+)")
_ISSUE = re.compile(r"issue:(?P<value>[1-9]\d*)")
_TAGS_ATTRIBUTE = "scenario_tags"


@dataclass
class ScenarioTags:
    """The tags of one scenario.

    `id` is the stable ID from `@id:Q0001`, or None if the scenario has none.
    `old` lists the old cases from the tags `@old:osm3s_query-3`. `issues` lists
    the issue numbers from the tags `@issue:807`. `unknown` lists
    the tags that the suite does not allow. `repeated_id` is true if the
    scenario has more than one `@id` tag with different values.
    """

    id: str | None = None
    old: list[str] = field(default_factory=list)
    issues: list[int] = field(default_factory=list)
    unknown: list[str] = field(default_factory=list)
    repeated_id: bool = False


def apply_tag(tag: str, function: Callable[..., object]) -> None:
    """Record a tag of a scenario in the properties of its test function.

    The tag `slow` becomes the pytest marker of that name. The tags `id:<ID>`,
    `old:<runner>-<case>` and `issue:<number>` are data and become no marker.
    Any other tag is recorded as unknown, and `check_scenario_tags` rejects it.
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
    elif (match := _ISSUE.fullmatch(tag)) is not None:
        tags.issues.append(int(match["value"]))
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


@dataclass(frozen=True)
class ScenarioSource:
    """Where a scenario is defined.

    `feature_file` is the absolute path of its feature file. `features_dir` is
    the directory that holds all feature files. `title` is the scenario title.
    """

    feature_file: Path
    features_dir: Path
    title: str


def source_of(function: Callable[..., object]) -> ScenarioSource | None:
    """Return where the scenario of a test function is defined, or None if unknown.

    This reads the registry `scenario_wrapper_template_registry` of pytest-bdd,
    which is not public API. It was checked against pytest-bdd 9.0.1. This
    module is the only place in the suite that reads it.
    """
    template = scenario_wrapper_template_registry.get(function)
    if template is None:
        return None
    feature = template.feature
    absolute = feature.filename
    if not absolute.endswith(feature.rel_filename):
        return None
    features_dir = Path(absolute.removesuffix(feature.rel_filename))
    return ScenarioSource(Path(absolute), features_dir, template.name)


def steps_of(function: Callable[..., object]) -> list[Step] | None:
    """Return the parsed steps of the scenario of a test function, or None.

    The steps include those of the background. Like `source_of`, this reads
    the registry `scenario_wrapper_template_registry` of pytest-bdd.
    """
    template = scenario_wrapper_template_registry.get(function)
    if template is None:
        return None
    return list(template.steps)


def describe_scenario(function: Callable[..., object]) -> str:
    """Name a scenario by its ID, its feature file and its title.

    The result looks like `Q0001 (invocation/osm3s-query.feature: Title)`. The
    ID is `no ID` for a scenario without one. The file is relative to the
    directory of the feature files.
    """
    source = source_of(function)
    tag_id = tags_of(function).id or "no ID"
    if source is None:
        return f"{tag_id} ({function.__name__})"
    relative = source.feature_file.relative_to(source.features_dir).as_posix()
    return f"{tag_id} ({relative}: {source.title})"


def check_scenario_tags(scenarios: Iterable[tuple[str, ScenarioTags]]) -> list[str]:
    """Find the tag errors in the scenarios.

    Args:
        scenarios: The description of each scenario, as `describe_scenario`
            gives it, with its tags.

    Returns:
        One message for each scenario without an ID, with more than one ID or
        with an unknown tag, and for each ID that two scenarios share. The list
        is empty if all tags are valid.
    """
    problems: list[str] = []
    owners: dict[str, list[str]] = {}
    for name, tags in scenarios:
        if tags.id is None:
            problems.append(f"Scenario {name} has no tag like @id:Q0001.")
        else:
            owners.setdefault(tags.id, []).append(name)
        if tags.repeated_id:
            problems.append(f"Scenario {name} has more than one @id tag.")
        problems += [
            f"Scenario {name} has the unknown tag @{tag}. The allowed tags "
            "are @id:Q<four digits>, @old:<runner>-<case>, @issue:<number> and @slow."
            for tag in tags.unknown
        ]
    problems += [
        f"The ID {tag_id} is used by more than one scenario: " + ", ".join(names)
        for tag_id, names in owners.items()
        if len(names) > 1
    ]
    return problems


def _scenario_titles(children: Iterable[Child]) -> Iterable[str]:
    """Yield the title of each scenario in `children`, including those in rules."""
    for child in children:
        if child.scenario is not None:
            yield child.scenario.name
        if child.rule is not None:
            yield from _scenario_titles(child.rule.children)


def find_repeated_titles(features_dir: Path) -> list[str]:
    """Find scenario titles that occur twice in one feature file.

    pytest-bdd collects scenarios with the same title in one file as one test, and
    the later one replaces the earlier one. So `check_scenario_tags` never sees
    the replaced scenario, and its check for repeated IDs cannot find this
    mistake. This function reads the titles from the feature files themselves,
    with the Gherkin parser of pytest-bdd 9.0.1 (`pytest_bdd.gherkin_parser`,
    not public API), so it sees every scenario. The same title in two different
    feature files is allowed.

    Args:
        features_dir: The directory that holds the feature files.

    Returns:
        One message for each title that a feature file repeats, naming the file
        relative to `features_dir`. The list is empty if there is none.
    """
    problems: list[str] = []
    for feature_file in sorted(features_dir.rglob("*.feature")):
        document = get_gherkin_document(str(feature_file))
        seen: set[str] = set()
        reported: set[str] = set()
        for title in _scenario_titles(document.feature.children):
            if title in seen and title not in reported:
                reported.add(title)
                relative = feature_file.relative_to(features_dir).as_posix()
                problems.append(
                    f"The feature file {relative} has more than one scenario "
                    f'with the title "{title}". pytest-bdd would collect only '
                    "the last of them."
                )
            seen.add(title)
    return problems
