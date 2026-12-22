"""Configuration for the query feature tests."""

pytest_plugins = [
    "overpass_tests.environment",
    "overpass_tests.steps.opl",
    "overpass_tests.steps.areas",
    "overpass_tests.steps.query",
    "overpass_tests.steps.xml",
    "overpass_tests.steps.json",
]
