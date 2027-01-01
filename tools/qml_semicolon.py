#!/usr/bin/env python3
"""QML syntax check: a ';' straight after the '}' that closes a QML object or
grouped property, for example

    anchors { fill: parent };      Behavior on x { NumberAnimation {} };

QML refuses that ';' ("Unexpected token ;") and the whole file fails to load,
which only shows when the theme opens the screen. Script blocks and object
literals ('= {', 'if (...) {', 'return {', ...) may end in ';' and are skipped.
Usage: python3 tools/qml_semicolon.py FILE...   exit 1 if any are found."""
import re
import sys

from qmlsyntax_common import code_only, line_of

# Words that open script blocks, not QML objects.
SCRIPT_WORDS = {"else", "try", "finally", "do", "return", "case", "default"}
# What may come right before the opening word when it IS a QML object or group:
# the start of the file or a line, another object's braces, ';', or a
# binding's ':' (delegate: Item { ... }).
OBJECT_LEAD = set("\n{};:")
OPENER = re.compile(r"([A-Za-z_][\w.]*)(?:\s+on\s+[A-Za-z_][\w.]*)?\s*$")


def check(path):
    text = open(path, encoding="utf-8").read()
    code = code_only(text)
    found = []
    opens = []
    for pos, ch in enumerate(code):
        if ch == "{":
            opens.append(pos)
        elif ch == "}" and opens:
            start = opens.pop()
            if not re.match(r"[ \t]*;", code[pos + 1:]):
                continue
            before = code[:start]
            m = OPENER.search(before)
            if not m or m.group(1) in SCRIPT_WORDS:
                continue
            lead = before[:m.start()].rstrip(" \t")
            if lead and lead[-1] not in OBJECT_LEAD:
                continue
            found.append("%s:%d: '%s { ... }' is followed by ';'" % (path, line_of(code, pos), m.group(1)))
    return found


def main(paths):
    found = []
    for p in paths:
        found += check(p)
    for f in found:
        print(f)
    print("qml_semicolon: %d found in %d files" % (len(found), len(paths)))
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
