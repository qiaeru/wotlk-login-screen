"""Turn the inline scripts of a GlueXML file into Lua that luacheck can read.

Each <OnClick>, <OnLoad>... body becomes a function placed on the same lines as in
the XML, so a luacheck warning on line N points to line N of the XML file.

Usage: python3 tests/xml_scripts.py Interface/GlueXML/AccountLogin.xml > out.lua
"""

import html
import re
import sys
from pathlib import Path

# The arguments the client passes to handlers, all handler types together, so luacheck
# knows every name a script uses. Each handler gets only some of them.
HANDLER_ARGS = (
    "self, button, down, key, event, elapsed, offset, delta, motion, text, value, "
    "userInput, link, xrange, yrange, ..."
)

SCRIPT = re.compile(r"<(On[A-Za-z]+)>(.*?)</\1>", re.DOTALL)


def convert(xml: str) -> str:
    """Return the Lua of every script handler in xml, each on its XML lines."""
    lines = [""] * (xml.count("\n") + 1)
    for match in SCRIPT.finditer(xml):
        first = xml.count("\n", 0, match.start(2))
        body = html.unescape(match.group(2)).split("\n")
        body[0] = f"local _ = function({HANDLER_ARGS}) {body[0]}"
        body[-1] += " end"
        for offset, line in enumerate(body):
            lines[first + offset] += line
    return "\n".join(line.rstrip() for line in lines)


if __name__ == "__main__":
    sys.stdout.write(convert(Path(sys.argv[1]).read_text(encoding="utf-8")))
