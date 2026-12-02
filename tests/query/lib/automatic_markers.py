"""Derives pytest markers from the path and the steps of a scenario."""

from dataclasses import dataclass
from pathlib import Path

from pytest_bdd.parser import Step
from pytest_bdd.steps import StepFunctionContext, step_function_context_registry

FEATURE_DIRECTORIES = {
    "areas": "the scenario is in features/areas",
    "control": "the scenario is in features/control",
    "derived": "the scenario is in features/derived",
    "filters": "the scenario is in features/filters",
    "history": "the scenario is in features/history",
    "invocation": "the scenario is in features/invocation",
    "limits": "the scenario is in features/limits",
    "output": "the scenario is in features/output",
    "recursion": "the scenario is in features/recursion",
    "sets": "the scenario is in features/sets",
    "syntax": "the scenario is in features/syntax",
}

BINARIES = {
    "osm3s_query": "the scenario runs osm3s_query",
    "interpreter": "the scenario runs the interpreter",
}

DATABASE_TYPES = {
    "base": "the scenario builds a base database",
    "meta": "the scenario builds a meta database",
    "attic": "the scenario builds an attic database",
}

OUTPUT_FORMATS = {
    "xml": "the scenario checks an XML result",
    "json": "the scenario checks a JSON result",
    "csv": "the scenario checks a CSV result",
    "html": "the scenario checks the HTML error page",
}

MARKER_DESCRIPTIONS = {
    **FEATURE_DIRECTORIES,
    **BINARIES,
    **DATABASE_TYPES,
    **OUTPUT_FORMATS,
}


@dataclass(frozen=True)
class StepMarkers:
    """The markers that one step definition gives to its scenario.

    `fixed` lists markers that the step always gives. `argument` names a
    regular-expression group of the step text whose value is the marker, as
    the group `kind` of the database steps is. It is None if there is none.
    """

    fixed: tuple[str, ...] = ()
    argument: str | None = None


_NONE = StepMarkers()
_DATABASE = StepMarkers(argument="kind")
_OSM3S_QUERY = StepMarkers(("osm3s_query",))
_INTERPRETER = StepMarkers(("interpreter",))

# This table lists the markers that each step definition gives to a scenario
# that uses it. The key is the module and function name of the step
# definition, such as "steps.query.run_query_with_osm3s_query". The value is a
# StepMarkers: the markers that the step always gives, and the name of a group
# in the step text whose value is also a marker, if there is one. Every step
# definition needs an entry, and one that gives no marker has the entry _NONE.
# Collection fails on a step whose definition has no entry, so a new step
# definition cannot be added without stating its markers.
STEP_MARKERS: dict[str, StepMarkers] = {
    # Steps that build or change a database. The three steps that build a
    # database give its type as a marker, taken from the group kind. The other
    # steps give no marker.
    "steps.database.a_database": _DATABASE,
    "steps.database.a_database_from_the_file": _DATABASE,
    "steps.database.a_generated_database": _DATABASE,
    "steps.database.the_imports_have_no_database_timestamp": _NONE,
    "steps.database.an_empty_area_database": _NONE,
    "steps.database.the_areas_built_from_the_rules": _NONE,
    "steps.database.the_change_generated_by": _NONE,
    "steps.database.the_change_from_the_file": _NONE,
    "steps.database.a_dispatcher_for_the_database": _NONE,
    # The clone step runs osm3s_query.
    "steps.database.given_i_clone_the_database_with_osm3s_query": _OSM3S_QUERY,
    "steps.database.when_i_clone_the_database_with_osm3s_query": _OSM3S_QUERY,
    # Steps that run a query binary.
    "steps.query.run_query_with_osm3s_query": _OSM3S_QUERY,
    "steps.query.run_query_from_the_file_with_osm3s_query": _OSM3S_QUERY,
    "steps.query.run_query_with_osm3s_query_through_dispatcher": _OSM3S_QUERY,
    "steps.query.run_query_from_the_file_with_osm3s_query_through_the_dispatcher": (
        _OSM3S_QUERY
    ),
    "steps.query.run_query_with_the_interpreter": _INTERPRETER,
    # Steps that set the run limits.
    "steps.limits.the_standard_output_of_each_run_is_discarded": _NONE,
    # Steps that check a result without a format of its own.
    "steps.query.the_query_completes": _NONE,
    "steps.query.the_query_fails_statically": _NONE,
    "steps.query.the_query_fails_at_runtime": _NONE,
    "steps.standard_error.standard_error_is": _NONE,
    "steps.standard_error.standard_error_is_empty": _NONE,
    "steps.standard_error.standard_error_is_the_same_as_the_file": _NONE,
    "steps.standard_output.standard_output_is_empty": _NONE,
    "steps.cgi.the_cgi_headers_are": _NONE,
    # Steps that check the output in one format.
    "steps.xml_result.the_xml_result_is": StepMarkers(("xml",)),
    "steps.xml_result.the_xml_result_is_the_same_as_the_file": StepMarkers(("xml",)),
    "steps.xml_result.the_xml_result_is_the_same_as_generated": StepMarkers(("xml",)),
    "steps.xml_result.the_xml_elements_are_the_same_as_the_file": StepMarkers(("xml",)),
    "steps.xml_result.the_xml_elements_are_the_same_as_generated": StepMarkers(
        ("xml",)
    ),
    (
        "steps.xml_result.the_xml_elements_in_any_order_are_the_same_as_generated"
    ): StepMarkers(("xml",)),
    "steps.json_result.the_json_result_is_the_same_as_generated": StepMarkers(
        ("json",)
    ),
    "steps.csv_result.the_csv_result_is_the_same_as_the_file": StepMarkers(("csv",)),
    "steps.html_error_page.the_html_error_page_is_the_same_as_generated": StepMarkers(
        ("html",)
    ),
}


def _contexts_matching(step: Step) -> list[StepFunctionContext]:
    """Return the step definitions that match the type and the text of a step."""
    if not step_function_context_registry:
        raise ValueError(
            "pytest-bdd's step_function_context_registry holds no step "
            "definition, so pytest-bdd has changed. See lib/automatic_markers.py."
        )
    contexts = [
        context
        for context in step_function_context_registry.values()
        if context.type in (None, step.type) and context.parser.is_matching(step.name)
    ]
    return list({id(context.step_func): context for context in contexts}.values())


def markers_of_step(step: Step) -> set[str]:
    """Return the markers that a step gives to its scenario.

    This reads the step definition that pytest-bdd matches to the step, through
    `pytest_bdd.steps.step_function_context_registry`, which is not public API.
    It was checked against pytest-bdd 9.0.1. This module is the only place in
    the suite that reads it.

    Raises:
        ValueError: If no step definition or more than one matches the step,
            or if the matching step definition has no entry in `STEP_MARKERS`.
    """
    contexts = _contexts_matching(step)
    where = f'the step "{step.keyword} {step.name}" (line {step.line_number})'
    if len(contexts) != 1:
        raise ValueError(f"{where} matches {len(contexts)} step definitions, not one.")
    context = contexts[0]
    key = f"{context.step_func.__module__}.{context.step_func.__name__}"
    entry = STEP_MARKERS.get(key)
    if entry is None:
        raise ValueError(
            f"{where} is defined by {key}, which has no entry in STEP_MARKERS "
            "in lib/automatic_markers.py. Add an entry that says which "
            "markers the step gives."
        )
    markers = set(entry.fixed)
    if entry.argument is not None:
        arguments = context.parser.parse_arguments(step.name) or {}
        value = arguments.get(entry.argument)
        if value is not None:
            markers.add(str(value))
    unknown = markers - MARKER_DESCRIPTIONS.keys()
    if unknown:
        raise ValueError(f"{where} gives the unregistered markers {sorted(unknown)}.")
    return markers


def feature_directory_marker(feature_file: Path, features_dir: Path) -> str:
    """Return the first directory of a feature file under `features_dir`.

    Raises:
        ValueError: If the file is not in a directory of `features_dir`, or the
            directory is not one of `FEATURE_DIRECTORIES`.
    """
    parts = feature_file.relative_to(features_dir).parts
    if len(parts) < 2 or parts[0] not in FEATURE_DIRECTORIES:
        raise ValueError(
            f"The feature file {feature_file.relative_to(features_dir).as_posix()} "
            "is not in one of the directories "
            f"{', '.join(FEATURE_DIRECTORIES)} of the feature files."
        )
    return parts[0]


def markers_of_scenario(
    steps: list[Step], feature_file: Path, features_dir: Path
) -> set[str]:
    """Return all automatic markers of a scenario.

    Args:
        steps: The steps of the scenario, background steps included.
        feature_file: The absolute path of the feature file.
        features_dir: The directory that holds all feature files.

    Raises:
        ValueError: As `markers_of_step` and `feature_directory_marker` do.
    """
    markers = {feature_directory_marker(feature_file, features_dir)}
    for step in steps:
        markers |= markers_of_step(step)
    return markers
