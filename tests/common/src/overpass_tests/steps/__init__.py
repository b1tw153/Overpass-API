"""Data types and constants that the step modules share."""

from dataclasses import dataclass

LICENSE_NOTICE = (
    "The data included in this document is from www.openstreetmap.org. "
    "The data is made available under ODbL."
)


@dataclass(frozen=True)
class QueryResult:
    """The result of running a query using osm3s_query or the
    interpreter.

    The header is the CGI header of the response. It is empty for
    osm3s_query, which doesn't write one. The body is the response
    document.
    """

    header: str
    body: str
    returncode: int
    stdout: str
    stderr: str
