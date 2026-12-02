"""Steps that check the CGI response headers of the interpreter."""

from pytest_bdd import then

from lib.cgi import check_cgi_headers
from lib.run_record import RunRecord


@then("the CGI headers are")
def the_cgi_headers_are(run_record: RunRecord, docstring: str) -> None:
    check_cgi_headers(docstring, run_record)
