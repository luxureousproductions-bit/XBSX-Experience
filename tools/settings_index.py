#!/usr/bin/env python3
# settings_index.py (build 417): the theme's Settings pages and rows as a
# plain list, for Search (Global/XboxSearchPage.qml), which can't read them
# while the Settings screen isn't built.
#
# Reads Settings/SettingsScreen.qml (its `categories` and the ListModels they
# point at) and writes Settings/settingsindex.js:
#   pages  every page: { t: title, p: pageName (openPageNamed), w: where }
#          plus when: "desktop" for a panel with desktopOnly: true (build 467;
#          SettingsScreen's catsFor drops it on Android; its rows get it too)
#   rows   every row:  { t: label, n: settingName, w: where, when: flag }
# Either may carry a: old names, comma-separated (build 470, OLD_NAMES below),
# which Search also matches; results still show t and w.
# `where` is as Settings' own search shows it ("General › Personalization").
# Headers and panel rows are left out, as searchFor() leaves them out.
# `when` marks a row SettingsScreen only adds on some setups (its models'
# Component.onCompleted): "pgxOn" (platform.onPegasusX), "pgx", "pgxBt",
# "desktop", "!desktop"; "" for every setup.
#
#   python3 tools/settings_index.py          write it
#   python3 tools/settings_index.py --check  fail if it's out of date (CI)
#
# A change the script doesn't understand (a new kind of conditional row) is
# an error, not a guess.

import json, re, sys, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "Settings" / "SettingsScreen.qml"
OUT = ROOT / "Settings" / "settingsindex.js"
SEP = " › "

def die(msg):
    sys.exit("settings_index.py: " + msg)

def block_from(text, start):
    """The text from `start` (an opening brace or bracket) to its match."""
    open_c = text[start]; close_c = {"{": "}", "[": "]"}[open_c]
    depth, i, n, q = 0, start, len(text), None
    while i < n:
        c = text[i]
        if q:
            if c == "\\": i += 2; continue
            if c == q: q = None
        elif c in "\"'": q = c
        elif c == "/" and text[i:i+2] == "//":
            i = text.find("\n", i); i = n if i < 0 else i; continue
        elif c == open_c: depth += 1
        elif c == close_c:
            depth -= 1
            if depth == 0: return text[start:i+1]
        i += 1
    die("unbalanced block at %d" % start)

def strfield(body, name):
    m = re.search(r'\b' + name + r'\s*:\s*"((?:[^"\\]|\\.)*)"', body)
    return json.loads('"' + m.group(1) + '"') if m else None

def boolfield(body, name):
    return re.search(r'\b' + name + r'\s*:\s*true\b', body) is not None

COND = {"platform.onPegasusX": "pgxOn", "pgx": "pgx", "pgxBt": "pgxBt"}

def parse_models(text):
    models = {}
    for m in re.finditer(r'ListModel\s*\{\s*\n\s*id:\s*(\w+)', text):
        mid = m.group(1)
        blk = block_from(text, text.index("{", m.start()))
        rows = []
        for e in re.finditer(r'ListElement\s*\{', blk):
            b = block_from(blk, e.end() - 1)
            name = strfield(b, "settingName")
            if name is None: die("%s: a ListElement without settingName" % mid)
            if boolfield(b, "header") or boolfield(b, "panel"): continue
            label = strfield(b, "label")
            rows.append({"n": name, "t": label if label else name, "when": ""})
        # The rows added as it opens (Component.onCompleted).
        oc = re.search(r'Component\.onCompleted\s*:\s*\{', blk)
        if oc:
            body = block_from(blk, oc.end() - 1)
            desktop = "if (!onDesktop) return;" in body
            block_cond = None
            for line in body.splitlines():
                s = line.strip()
                bm = re.match(r'if \(([\w.]+)\) \{$', s)
                if bm: block_cond = bm.group(1); continue
                if s == "}": block_cond = None; continue
                am = re.search(r'append\(\{(.*)', s)
                im = re.search(r'insert\(\w+,\s*\{(.*)', s)
                if am or im:
                    frag = (am or im).group(1)
                    name = strfield(frag, "settingName"); label = strfield(frag, "label")
                    if name is None: die("%s: an added row without settingName" % mid)
                    if desktop: when = "desktop"
                    else:
                        cm = re.match(r'if \(([\w.]+)\) append', s)
                        cond = cm.group(1) if cm else block_cond
                        if cond not in COND: die("%s: row %r added on a condition I don't know (%r)" % (mid, name, cond))
                        when = COND[cond]
                    rows.append({"n": name, "t": label if label else name, "when": when})
                elif "remove(" in s:
                    if not desktop: die("%s: a row removed outside the desktop rule" % mid)
            if desktop:
                for rm in re.finditer(r'get\(i\)\.settingName === "([^"]+)"', body):
                    for r in rows:
                        if r["n"] == rm.group(1) and r["when"] == "": r["when"] = "!desktop"
        models[mid] = rows
    return models

def parse_categories(text):
    # One panel a line; a hub's pages follow it until a line starting "]".
    m = re.search(r'readonly property var categories:\s*(?:catsFor\()?\[', text)
    blk = block_from(text, m.end() - 1)
    cats, cat, panel, in_hub = [], None, None, False
    for line in blk.splitlines():
        s = line.strip()
        if s.startswith("//"): continue
        if in_hub and s.startswith("]"): in_hub = False; continue
        cm = re.match(r'\{ name: "([^"]+)", panels: \[', s)
        if cm: cat = {"name": cm.group(1), "panels": []}; cats.append(cat); continue
        pm = re.match(r'\{ title: "([^"]+)",.*?page: \{ pageName: "([^"]+)"', s)
        if not pm: continue
        lm = re.search(r'listmodel: (\w+)', s); gm = re.search(r'grid: "(\w+)"', s)
        entry = {"title": pm.group(1), "page": pm.group(2), "model": lm.group(1) if lm else None,
                 "grid": gm.group(1) if gm else None, "hub": [],
                 "desktop": re.search(r'\bdesktopOnly: true\b', s) is not None}
        if in_hub: panel["hub"].append(entry); continue
        panel = entry; cat["panels"].append(panel)
        if "hub: [" in s: in_hub = True
    return cats

# (Build 470) Old names Search still finds: ("page", pageName) or ("row",
# settingName) -> names it had before (CHANGELOG). Only renames: settings
# removed outright aren't listed. Every entry must match something (an
# error otherwise), so a stale one can't hide.
OLD_NAMES = {
    ("page", "Game details"):                 "Game details",
    ("page", "Text size"):                    "UI scale, Small, Medium",
    ("row",  "UI Scale"):                     "UI scale, Small, Medium",
    ("row",  "Grid Thumbnail"):               "Tile shape, Tile style",          # (build 488, 489)
    ("row",  "Grid Tile size"):               "Tiles per row, Tile ratio",       # (build 488)
    ("row",  "App drawer blur"):              "App drawer blur",
    ("row",  "Resolution"):                   "High quality mode",
    ("row",  "Menu Volume"):                  "Menu sounds, Mute, Mute navigation sounds",
    ("row",  "Xbox: sign out"):               "Sign out, Sign out / clear",
    ("row",  "Twitch: sign out"):             "Sign out",
    ("row",  "Show apps in Jump back in"):    "Apps in Jump back in, Hide apps from Home, Hide emulators from Home",
    ("row",  "Start up chime"):               "Achievement/Welcome Toast",
    ("row",  "Promo tile 1"):                 "First tile, First tile (Browse your library)",
    ("row",  "Promo tile 2"):                 "Second tile, Second tile shows",
    ("row",  "Promo tile 3"):                 "Third tile, Third tile shows",
    ("row",  "Promo tile 4"):                 "Fourth tile, Fourth tile shows",
}

GRID_MODEL = {"previews": "previewsSettingsModel", "library": "librarySettingsModel",
              "home": "homeModel",                      # (build 422) Personalization › Home
              "background": "backgroundModel"}          # (build 426) Personalization › My background

def build():
    text = SRC.read_text(encoding="utf-8")
    models = parse_models(text)
    cats = parse_categories(text)
    if not cats: die("no categories read")
    pages, rows = [], []
    def add_rows(model, where, desktop=False):
        if model not in models: die("page model %r not found" % model)
        seen = set()
        for r in models[model]:
            if r["n"] in seen: continue
            seen.add(r["n"])
            when = r["when"]
            if desktop:
                if when == "!desktop": continue        # never shown: the page isn't there
                if when == "": when = "desktop"
                elif when != "desktop": die("%s: row %r needs %r on a desktop-only page" % (model, r["n"], when))
            rows.append({"t": r["t"], "n": r["n"], "w": where, "when": when})
    for c in cats:
        for p in c["panels"]:
            pg = {"t": p["title"], "p": p["page"], "w": c["name"]}
            if p["desktop"]:
                if p["hub"]: die("%r: a desktop-only hub isn't supported" % p["title"])
                pg["when"] = "desktop"
            pages.append(pg)
            if p["hub"]:
                for h in p["hub"]:
                    w = c["name"] + SEP + p["title"]
                    pages.append({"t": h["title"], "p": h["page"], "w": w})
                    if h["model"]: add_rows(h["model"], w + SEP + h["title"])
                    elif h["grid"]: add_rows(GRID_MODEL[h["grid"]], w + SEP + h["title"])
                continue
            w = c["name"] + SEP + p["title"]
            if p["model"]: add_rows(p["model"], w, p["desktop"])
            elif p["grid"]: add_rows(GRID_MODEL[p["grid"]], w, p["desktop"])
    used = set()
    for kind, lst, key in (("page", pages, "p"), ("row", rows, "n")):
        for e in lst:
            a = OLD_NAMES.get((kind, e[key]))
            if a:
                e["a"] = a; used.add((kind, e[key]))
    for k in OLD_NAMES:
        if k not in used: die("OLD_NAMES %r matches no %s" % (k[1], k[0]))
    out = ["// Generated by tools/settings_index.py from Settings/SettingsScreen.qml",
           "// (build 417). Don't edit: run the script after changing Settings' pages",
           "// or rows (CI checks it's current). Search reads it (XboxSearchPage.qml).",
           ".pragma library", "",
           "var pages = ["]
    out += ["    " + json.dumps(p, ensure_ascii=False) + "," for p in pages]
    out += ["];", "", "var rows = ["]
    out += ["    " + json.dumps(r, ensure_ascii=False) + "," for r in rows]
    out += ["];", ""]
    return "\n".join(out), len(pages), len(rows)

if __name__ == "__main__":
    js, np, nr = build()
    if "--check" in sys.argv:
        cur = OUT.read_text(encoding="utf-8") if OUT.exists() else ""
        if cur != js:
            print("::error::Settings/settingsindex.js is out of date: run python3 tools/settings_index.py")
            sys.exit(1)
        print("settingsindex.js current: %d pages, %d rows" % (np, nr))
    else:
        OUT.write_text(js, encoding="utf-8")
        print("wrote %s: %d pages, %d rows" % (OUT.relative_to(ROOT), np, nr))
