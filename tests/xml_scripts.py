"""Turn the inline scripts of a GlueXML file into Lua that luacheck can read.

Each <OnClick>, <OnLoad>... body becomes a function placed on the same lines as in
the XML, so a luacheck warning on line N points to line N of the XML file.

Usage: python3 tests/xml_scripts.py Interface/GlueXML/AccountLogin.xml > out.lua
"""

import html
import re
import sys

# The client passes these names to every handler; each one uses only some of them.
HANDLER_ARGS = "self, button, down, key, event, elapsed, offset, delta, motion, text, value, userInput, link, xrange, yrange, ..."

SCRIPT = re.compile(r"<(On[A-Za-z]+)>(.*?)</\1>", re.S)


def convert(xml):
    lines = [""] * (xml.count("\n") + 1)
    for match in SCRIPT.finditer(xml):
        first = xml.count("\n", 0, match.start(2))
        body = html.unescape(match.group(2)).split("\n")
        body[0] = "local _ = function(%s) %s" % (HANDLER_ARGS, body[0])
        body[-1] += " end"
        for offset, line in enumerate(body):
            lines[first + offset] += line
    return "\n".join(line.rstrip() for line in lines)


if __name__ == "__main__":
    with open(sys.argv[1], encoding="utf-8") as source:
        sys.stdout.write(convert(source.read()))
