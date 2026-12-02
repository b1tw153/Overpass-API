"""Parses and compares the HTML page that the interpreter writes for an error.

The model follows `write_html_header` in
`src/overpass_api/frontend/basic_formats.cc` and `Web_Output::display_error`
and `Web_Output::write_footer` in `src/overpass_api/frontend/web_output.cc`.
"""

import xml.etree.ElementTree as ET
from dataclasses import dataclass

from lib.cgi import body_of_generated_output
from lib.differences import REPORT_LINE_LIMIT, VALUE_LIMIT
from lib.run_record import (
    RunRecord,
    require_no_abnormal_outcome,
    require_stdout_kept,
)

_PROLOG = (
    '<?xml version="1.0" encoding="UTF-8"?>\n'
    '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Strict//EN"\n'
    '    "http://www.w3.org/TR/xhtml1/DTD/xhtml1-strict.dtd">\n'
)
"""The first lines of every page, as `write_html_header` writes them."""

_HTML = "{http://www.w3.org/1999/xhtml}"
_XML_LANG = "{http://www.w3.org/XML/1998/namespace}lang"
_ERROR_STYLE = "color:#FF0000"
_META_ATTRIBUTES = {
    "http-equiv": "content-type",
    "content": "text/html; charset=utf-8",
    "lang": "en",
}


class HtmlPageError(Exception):
    """The text is not an HTML page of the form that the interpreter writes."""


@dataclass(frozen=True)
class HtmlErrorPage:
    """The content of an error page that a comparison looks at.

    `note` is the text of the copyright paragraph. `errors` holds the text of
    each error paragraph, without the word `Error` and the punctuation around
    the text, in the order of the page.
    """

    note: str
    errors: tuple[str, ...]


def parse_html_error_page(text: str) -> HtmlErrorPage:
    """Parse an error page of the interpreter.

    The page must start with the XML declaration and the document type that the
    interpreter writes. Its `html` element must hold the head that the
    interpreter writes and a body of paragraphs: the copyright note, then one
    paragraph for each error. Anything else fails the parse, including a
    paragraph for a remark or for the database timestamp.

    Raises:
        HtmlPageError: If the text is not such a page. The message names the
            part that the parser does not accept.
    """
    if not text.startswith(_PROLOG):
        raise HtmlPageError(
            "The page does not start with the XML declaration and the document "
            f"type that the interpreter writes. It starts with: {text[:80]!r}"
        )
    try:
        root = ET.fromstring(text)
    except ET.ParseError as error:
        raise HtmlPageError(f"The page is not well-formed XML: {error}.") from error
    _check_head(root)
    body = root[1]
    if body.tag != f"{_HTML}body" or body.attrib:
        raise HtmlPageError(
            "The second child of <html> must be a <body> without attributes."
        )
    _require_blank(body.text, "the start of <body>")
    paragraphs = list(body)
    for paragraph in paragraphs:
        _require_blank(paragraph.tail, "the text after a paragraph")
    if not paragraphs:
        raise HtmlPageError(
            "The <body> has no paragraphs, not even the copyright note."
        )
    return HtmlErrorPage(
        _parse_note(paragraphs[0]),
        tuple(_parse_error(paragraph) for paragraph in paragraphs[1:]),
    )


def _check_head(root: ET.Element) -> None:
    """Fail unless `root` is an `html` element with the head that is always written."""
    if root.tag != f"{_HTML}html" or root.attrib != {"lang": "en", _XML_LANG: "en"}:
        raise HtmlPageError(
            'The root must be <html xmlns="http://www.w3.org/1999/xhtml" '
            'xml:lang="en" lang="en">.'
        )
    if len(root) != 2 or root[0].tag != f"{_HTML}head":
        raise HtmlPageError("The <html> element must hold a <head> and a <body>.")
    head = root[0]
    if [child.tag for child in head] != [f"{_HTML}meta", f"{_HTML}title"]:
        raise HtmlPageError("The <head> must hold a <meta> and a <title>.")
    meta, title = head
    if meta.attrib != _META_ATTRIBUTES or len(meta) > 0:
        raise HtmlPageError("The <meta> element is not the one the interpreter writes.")
    if title.text != "OSM3S Response" or len(title) > 0:
        raise HtmlPageError('The <title> must be "OSM3S Response".')


def _parse_note(paragraph: ET.Element) -> str:
    """Return the text of the copyright paragraph, which is a plain paragraph."""
    if paragraph.tag != f"{_HTML}p" or paragraph.attrib or len(paragraph) > 0:
        raise HtmlPageError(
            "The first paragraph must be a plain <p> with the copyright note."
        )
    return paragraph.text or ""


def _parse_error(paragraph: ET.Element) -> str:
    """Return the message of an error paragraph.

    The interpreter writes `<p><strong style="color:#FF0000">Error</strong>:
    <message> </p>`.
    """
    strong = paragraph[0] if len(paragraph) == 1 else None
    if (
        paragraph.tag != f"{_HTML}p"
        or paragraph.attrib
        or strong is None
        or strong.tag != f"{_HTML}strong"
        or strong.attrib != {"style": _ERROR_STYLE}
        or strong.text != "Error"
        or len(strong) > 0
    ):
        raise HtmlPageError(
            "The parser models only the copyright note and paragraphs of the form "
            '<p><strong style="color:#FF0000">Error</strong>: text </p>. '
            f"It found: {ET.tostring(paragraph, encoding='unicode')[:VALUE_LIMIT]}"
        )
    _require_blank(paragraph.text, "the text before <strong>")
    tail = strong.tail or ""
    if not (tail.startswith(": ") and tail.endswith(" ")):
        raise HtmlPageError(
            "The text after <strong>Error</strong> must be ': <message> ', "
            f"but is {tail!r}."
        )
    return tail[2:-1]


def _require_blank(text: str | None, where: str) -> None:
    """Fail if `text` holds a character that is not whitespace."""
    if text is not None and text.strip():
        raise HtmlPageError(f"Unexpected text at {where}: {text.strip()[:80]!r}.")


def describe_page_differences(
    expected: HtmlErrorPage,
    actual: HtmlErrorPage,
    line_limit: int = REPORT_LINE_LIMIT,
) -> str | None:
    """Report what differs between an expected and an actual error page.

    The error paragraphs are compared by position. The report starts with a
    line that counts them and shows at most `line_limit` difference lines.

    Returns:
        The report, or None if the pages are equal.
    """
    lines = []
    if expected.note != actual.note:
        lines.append(
            f"Copyright note: expected {_short(expected.note)}, "
            f"got {_short(actual.note)}."
        )
    changed = missing = extra = 0
    for number in range(1, max(len(expected.errors), len(actual.errors)) + 1):
        wanted = expected.errors[number - 1 :][:1]
        found = actual.errors[number - 1 :][:1]
        if wanted and found and wanted != found:
            changed += 1
            lines.append(
                f"Error paragraph {number}: expected {_short(wanted[0])}, "
                f"got {_short(found[0])}."
            )
        elif wanted and not found:
            missing += 1
            lines.append(
                f"Error paragraph {number} is missing: expected {_short(wanted[0])}."
            )
        elif found and not wanted:
            extra += 1
            lines.append(f"Error paragraph {number} is extra: got {_short(found[0])}.")
    if not lines:
        return None
    summary = (
        f"Error paragraphs missing: {missing}, extra: {extra}, changed: {changed}. "
        f"Copyright note differs: {'yes' if expected.note != actual.note else 'no'}."
    )
    shown = lines[:line_limit]
    if len(lines) > line_limit:
        shown.append(f"... and {len(lines) - line_limit} more differences.")
    return "\n".join([summary, *shown])


def _short(value: str) -> str:
    """Write a value with `repr`, cut after `VALUE_LIMIT` characters."""
    text = repr(value)
    if len(text) <= VALUE_LIMIT:
        return text
    return f"{text[:VALUE_LIMIT]}... ({len(text) - VALUE_LIMIT} more characters)"


def check_html_error_page(generated_text: str, record: RunRecord) -> None:
    """Compare the error page of an interpreter run with a generated one.

    Args:
        generated_text: The generated expected output, CGI headers first.
        record: The run of the interpreter.

    Raises:
        AssertionError: If the run ended abnormally, discarded its output, has no
            CGI headers, if its body is not an error page, or if it differs
            from the expected page. The message holds the report and the
            diagnosis of the run.
        CgiError: If the generated text has no block of CGI headers.
        HtmlPageError: If the generated page is not an error page.
    """
    require_no_abnormal_outcome(record)
    require_stdout_kept(record)
    if record.cgi is None:
        raise AssertionError(
            "The step checks the HTML error page, but the run has no CGI "
            f"headers. Only the interpreter writes it.\n{record.diagnosis()}"
        )
    expected_body = body_of_generated_output(generated_text, record)
    try:
        expected = parse_html_error_page(expected_body)
    except HtmlPageError as error:
        raise HtmlPageError(f"The expected page is invalid. {error}") from error
    try:
        actual = parse_html_error_page(record.output)
    except HtmlPageError as error:
        raise AssertionError(
            f"The output is not an HTML error page. {error}\n{record.diagnosis()}"
        ) from error
    report = describe_page_differences(expected, actual)
    if report is not None:
        raise AssertionError(
            f"The HTML error page differs.\n{report}\n{record.diagnosis()}"
        )
