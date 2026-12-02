"""Runs the CGI program `interpreter` and classifies its outcome."""

import dataclasses
import json
import os
import re
import urllib.parse
from pathlib import Path

from lib.cgi import CgiError, split_cgi_output
from lib.dispatcher import DispatcherError
from lib.run_record import ABNORMAL_OUTCOMES, CgiResponse, Outcome, RunRecord
from lib.runner import RunLimits, run_binary

XML_CONTENT_TYPE = "application/osm3s+xml"
"""The `Content-type` of a result in XML."""

JSON_CONTENT_TYPE = "application/json"
"""The `Content-type` of a result in JSON."""

CSV_CONTENT_TYPE = "text/csv"
"""The `Content-type` of a result in CSV."""

_XML_REMARK = re.compile(r"<remark>")
"""The start of a remark element. Text and attribute values never hold a `<`."""


def run_interpreter(
    bin_dir: Path, query: str, limits: RunLimits | None = None
) -> RunRecord:
    """Run `cgi-bin/interpreter` on a POST request that carries `query`.

    The program gets an empty environment except `PATH`, `REQUEST_METHOD=POST`
    and `REMOTE_ADDR=127.0.0.1`. The request body on standard input is
    `data=<query>`, form-encoded. A dispatcher must run for the database.

    Args:
        bin_dir: The directory that holds `cgi-bin/interpreter`.
        query: The query text.
        limits: The time and output limits. The defaults apply if None.

    Returns:
        The run record, classified by `classify_interpreter`.

    Raises:
        DispatcherError: If the interpreter answers with `Status: 504`.
    """
    environment = {
        "PATH": os.environ.get("PATH", ""),
        "REQUEST_METHOD": "POST",
        "REMOTE_ADDR": "127.0.0.1",
    }
    body = "data=" + urllib.parse.quote_plus(query)
    record = run_binary(
        [str(bin_dir / "cgi-bin" / "interpreter")], body, limits, environment
    )
    return classify_interpreter(record)


def classify_interpreter(record: RunRecord) -> RunRecord:
    """Set the outcome of a run of the interpreter and split its output.

    The exit status of the interpreter is 0 for every result, so the outcome
    comes from the `Status` header and from remarks. A run that the suite
    stopped, or that a signal ended, keeps its outcome. For the other runs the
    rules are:

    - Output without a block of CGI headers, or a non-zero exit status:
      `UNCLASSIFIED`.
    - `Status: 504`: the dispatcher was not reachable. This raises
      `DispatcherError`, because it is a broken test environment.
    - `Status: 400`: `STATIC_FAILURE`.
    - Any other `Status` header, or more than one: `UNCLASSIFIED`.
    - No `Status` header and a `remark` element in an XML body:
      `COMPLETED_WITH_RUNTIME_ERROR`.
    - No `Status` header and no remark in an XML body: `COMPLETED`.
    - No `Status` header and `Content-type: application/json`: the body is
      read as JSON. A JSON object with the key `remark` is
      `COMPLETED_WITH_RUNTIME_ERROR`. A JSON object without the key `remark`
      is `COMPLETED`. A body that is not a JSON object is `UNCLASSIFIED`.
    - No `Status` header and `Content-type: text/csv`: `COMPLETED`, because CSV
      has no remarks. The body is not read.
    - No `Status` header and another content type: `UNCLASSIFIED`, because the
      suite has no rule for the remarks of that format.

    The stop reason of an unclassified record lists the evidence.

    Returns:
        The record with the outcome set and `cgi` holding the split output.

    Raises:
        DispatcherError: If the interpreter answers with `Status: 504`. The
            message holds the diagnosis of the run.
    """
    if record.outcome in ABNORMAL_OUTCOMES:
        return record
    if record.exit_status != 0:
        return _unclassified(record, f"The exit status is {record.exit_status}, not 0.")
    try:
        response = split_cgi_output(record.stdout)
    except CgiError as error:
        return _unclassified(record, f"The output has no CGI headers. {error}")
    record = dataclasses.replace(record, cgi=response)
    statuses = [value for name, value in response.headers if name.lower() == "status"]
    if len(statuses) > 1:
        return _unclassified(record, f"The headers have {len(statuses)} Status lines.")
    if statuses:
        return _classify_by_status(record, statuses[0])
    return _classify_by_remarks(record, response)


def _classify_by_status(record: RunRecord, status: str) -> RunRecord:
    """Classify a run whose headers hold the `Status` line `status`."""
    code = status.split(" ", 1)[0]
    if code == "504":
        raise DispatcherError(
            f"The interpreter answered 'Status: {status}', so the dispatcher "
            "was not reachable. The scenario needs a step that starts a "
            f"dispatcher for its database.\n{record.diagnosis()}"
        )
    if code == "400":
        return dataclasses.replace(record, outcome=Outcome.STATIC_FAILURE)
    return _unclassified(record, f"The header 'Status: {status}' fits no rule.")


def _classify_by_remarks(record: RunRecord, response: CgiResponse) -> RunRecord:
    """Classify a run with no `Status` header by the remarks in its body."""
    content_types = [
        value for name, value in response.headers if name.lower() == "content-type"
    ]
    if content_types == [XML_CONTENT_TYPE]:
        has_remark = _XML_REMARK.search(response.body) is not None
    elif content_types == [JSON_CONTENT_TYPE]:
        try:
            document = json.loads(response.body)
        except json.JSONDecodeError as error:
            return _unclassified(record, f"The JSON body is not valid JSON: {error}")
        if not isinstance(document, dict):
            return _unclassified(record, "The JSON body is not an object.")
        has_remark = "remark" in document
    elif content_types == [CSV_CONTENT_TYPE]:
        has_remark = False
    else:
        return _unclassified(
            record,
            f"The Content-type is {content_types}. The suite knows the remarks "
            f"of the types {XML_CONTENT_TYPE}, {JSON_CONTENT_TYPE} and "
            f"{CSV_CONTENT_TYPE}.",
        )
    outcome = Outcome.COMPLETED_WITH_RUNTIME_ERROR if has_remark else Outcome.COMPLETED
    return dataclasses.replace(record, outcome=outcome)


def _unclassified(record: RunRecord, evidence: str) -> RunRecord:
    """Return `record` with the outcome `UNCLASSIFIED` and `evidence` as reason."""
    return dataclasses.replace(
        record,
        outcome=Outcome.UNCLASSIFIED,
        stop_reason=f"No rule of the classification fits this run. {evidence}",
    )
