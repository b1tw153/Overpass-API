"""Support for the character escapes of the OPL format.

An escape writes a character as its hexadecimal code point between
percent signs. For example, %20% is a space. A percent sign always needs
an escape, either %25% or %%.
"""

import re

OPL_ESCAPE = re.compile(r"%(?P<code_point>[0-9a-fA-F]{0,7})%")


def _parse_opl_escape(escape: re.Match[str]) -> str:
    """Return the character that the escape stands for.

    Raises ValueError for an invalid code point.
    """
    # Osmium reads an escape without a code point or with a zero as a
    # percent sign.
    code_point = int(escape["code_point"] or "0", base=16)
    return chr(code_point) if code_point else "%"


def decode_opl_escapes(text: str) -> str:
    """Return the text with its escapes replaced.

    Raises ValueError for a percent sign that isn't part of an escape
    and for an escape with an invalid code point.
    """
    if "%" in OPL_ESCAPE.sub("", text):
        raise ValueError(
            f"The text {text!r} has a percent sign that isn't part of an "
            "escape. Write a percent sign as %25%."
        )
    return OPL_ESCAPE.sub(_parse_opl_escape, text)
