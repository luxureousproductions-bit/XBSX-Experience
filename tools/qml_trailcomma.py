#!/usr/bin/env python3
"""QML syntax check: a 'property list<Type>' whose [ ... ] ends in a comma, or
is empty, for example

    property list<Item> parts: [ Item {}, Item {}, ]

QML refuses both ("Unexpected token ]") and the file fails to load. Plain
JavaScript arrays allow a last comma, so only list<> properties are checked.
Usage: python3 tools/qml_trailcomma.py FILE...   exit 1 if any are found."""
import re
import sys

from qmlsyntax_common import code_only, line_of

LIST_PROP = re.compile(r"\bproperty\s+list\s*<\s*[\w.]+\s*>\s+\w+\s*:\s*\[")
PAIRS = {"[": "]", "{": "}", "(": ")"}


def closing(code, start):
    """Index of the ']' that closes the '[' just before start, or -1."""
    depth = 1
    for i in range(start, len(code)):
        ch = code[i]
        if ch in PAIRS:
            depth += 1
        elif ch in PAIRS.values():
            depth -= 1
            if depth == 0:
                return i
    return -1


def check(path):
    text = open(path, encoding="utf-8").read()
    code = code_only(text)
    found = []
    for m in LIST_PROP.finditer(code):
        end = closing(code, m.end())
        if end < 0:
            continue
        body = code[m.end():end].strip()
        if body == "":
            found.append("%s:%d: empty [ ] for a list<> property" % (path, line_of(code, end)))
        elif body.endswith(","):
            found.append("%s:%d: comma before ] in a list<> property" % (path, line_of(code, end)))
    return found


def main(paths):
    found = []
    for p in paths:
        found += check(p)
    for f in found:
        print(f)
    print("qml_trailcomma: %d found in %d files" % (len(found), len(paths)))
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
