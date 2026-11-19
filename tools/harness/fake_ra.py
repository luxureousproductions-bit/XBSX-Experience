#!/usr/bin/env python3
"""Fake retroachievements.org web API for the harness (cloud sessions can't
reach the real one). Serves the endpoints the theme calls with made-up but
well-formed data: 620 played games (two pages of GetUserCompletionProgress),
awards with every kind (mastered, completed, beaten hardcore/softcore), each
game's achievements, console game lists with subsets
("[Subset - Bonus]"), unofficial achievements (GetGameExtended f=5), and made-up
badges/screenshots under /media/ (sync.sh
points media.retroachievements.org there).

    python3 tools/harness/fake_ra.py [port]      # default 8765

sync.sh points the theme's apiBase at http://127.0.0.1:8765/API/API_.
Sign in with any username and key (drawerrun.sh json:
{"RA Username":"Tester","RA API Key":"x"}).
"""
import json, random, sys, time, urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
R = random.Random(7)
CONSOLES = [(3, "SNES"), (1, "Genesis/Mega Drive"), (12, "PlayStation"), (5, "Game Boy Advance"),
            (7, "NES/Famicom"), (2, "Nintendo 64"), (25, "Atari 2600"), (4, "Game Boy")]
WORDS = ["Super", "Mega", "Castle", "Star", "Dragon", "Metal", "Turbo", "Crystal", "Shadow", "Neon",
         "Quest", "Racer", "Fighter", "Kingdom", "Legend", "Blade", "Galaxy", "Island", "Hunter", "Storm"]

GAMES = []
for i in range(620):
    cid, cname = CONSOLES[i % len(CONSOLES)]
    mx = R.choice([12, 24, 30, 45, 48, 64, 72, 88])
    roll = R.random()
    if roll < 0.06:   kind, n, hc = "mastered", mx, mx
    elif roll < 0.09: kind, n, hc = "completed", mx, 0
    elif roll < 0.17: kind, n = "beaten-hardcore", R.randint(mx // 2, mx - 1); hc = n
    elif roll < 0.21: kind, n = "beaten-softcore", R.randint(mx // 2, mx - 1); hc = 0
    else:             kind, n = None, R.randint(1, mx - 1); hc = R.choice([0, n])
    day = 28 - (i % 28)
    GAMES.append({
        "GameID": 1000 + i, "Title": f"{R.choice(WORDS)} {R.choice(WORDS)} {i}",
        "ImageIcon": f"/Images/{100000 + i:06d}.png", "ConsoleID": cid, "ConsoleName": cname,
        "MaxPossible": mx, "NumAwarded": n, "NumAwardedHardcore": hc,
        "MostRecentAwardedDate": f"2026-10-{day:02d}T12:00:00+00:00",
        "HighestAwardKind": kind, "HighestAwardDate": (f"2026-09-{day:02d}T12:00:00+00:00" if kind else None)})

# FAKE_RA_LIB=<harness testenv/lib>: the newest games take titles from the
# fake library (one mastered, the rest in progress), so "in your library"
# paths (Launch game, box art, fanart, Pegasus stats) can be checked.
import os
LATE = {}
_lib = os.environ.get("FAKE_RA_LIB")
if _lib:
    _t = []
    for root, _, files in sorted(os.walk(_lib)):
        if "metadata.pegasus.txt" in files:
            for line in open(os.path.join(root, "metadata.pegasus.txt"), encoding="utf-8"):
                if line.startswith("game: "): _t.append(line[6:].strip())
                if len(_t) >= 9: break
        if len(_t) >= 9: break
    # The mastered one is spelled the RA way, "~Hack~ SkyRally 87" for "Sky
    # Rally 87", so the title matching (tag, spaces) gets checked too.
    # More library games at the top of the list (in progress), so art from
    # your library (box art, fanart, logos) shows on several cards.
    for g, t in zip(GAMES[1:8], _t[2:9]):
        g["Title"] = t
    for g, t, done in zip((GAMES[0], GAMES[28]), _t, (True, False)):
        g["Title"] = ("~Hack~ " + t.replace(" ", "", 1)) if done else t
        if done: g.update(NumAwarded=g["MaxPossible"], NumAwardedHardcore=g["MaxPossible"], HighestAwardKind="mastered",
                          HighestAwardDate="2026-10-27T12:00:00+00:00")
        else: g.update(NumAwarded=g["MaxPossible"] // 2, NumAwardedHardcore=0, HighestAwardKind=None, HighestAwardDate=None)

# FAKE_RA_REVISED=1: the newest game is one you mastered whose set has grown
# since (still "mastered", now 6 short of its list), and the next row is a
# mastered SUBSET. The first stays Mythic; the subset never counts.
if os.environ.get("FAKE_RA_REVISED"):
    GAMES[0].update(Title="Grown Set Quest", NumAwarded=GAMES[0]["MaxPossible"], NumAwardedHardcore=GAMES[0]["MaxPossible"],
                    HighestAwardKind="mastered", HighestAwardDate="2026-10-27T12:00:00+00:00",
                    MostRecentAwardedDate="2026-10-31T12:00:00+00:00")      # newest: top of the list
    GAMES[0]["MaxPossible"] += 6
    GAMES.insert(1, dict(GAMES[0], GameID=9990, Title="Grown Set Quest [Subset - Bonus]", MaxPossible=6, NumAwarded=6,
                         NumAwardedHardcore=6, HighestAwardKind="mastered"))

# FAKE_RA_POINTS=<n>: your Hardcore points (0, on a milestone, past 100,000).
POINTS = int(os.environ.get("FAKE_RA_POINTS", "24615"))

# Subsets: games of their own titled "<base> [Subset - Bonus]" (RA's multiset
# links them to the base game); three base games get one.
SUBSETS = {}
for base, kind in ((GAMES[0], "Bonus"), (GAMES[28], "Bonus"), (GAMES[5], "Challenge")):
    sid = 9000 + base["GameID"] - 1000
    SUBSETS[sid] = dict(base, GameID=sid, Title=f"{base['Title']} [Subset - {kind}]", MaxPossible=6,
                        NumAwarded=2, NumAwardedHardcore=0, HighestAwardKind=None, HighestAwardDate=None)

def game(gid):
    gid = int(gid or 0)
    return SUBSETS.get(gid) or next((x for x in GAMES if x["GameID"] == gid), GAMES[0])

def achievements(g, unofficial=False):
    rr = random.Random(g["GameID"] * (7 if unofficial else 1)); ach = {}
    n = 3 if unofficial else g["MaxPossible"]
    for i in range(n):
        aid = g["GameID"] * 100 + i + (50 if unofficial else 0)
        earned = not unofficial and i < g["NumAwarded"]
        hc = earned and i < g["NumAwardedHardcore"]
        when = f"2026-{rr.randint(7,10):02d}-{rr.randint(1,28):02d} 12:00:00"
        ach[str(aid)] = {"ID": aid, "Title": f"{rr.choice(WORDS)} {rr.choice(WORDS)}", "Description": "Do the thing in the level without getting hit.",
                         "Points": rr.choice([1, 2, 3, 5, 10, 25, 50]), "TrueRatio": rr.randint(2, 200), "BadgeName": str(100000 + aid % 900000),
                         "DisplayOrder": i, "NumAwarded": rr.randint(20, 5000), "NumAwardedHardcore": rr.randint(5, 2000),
                         "Type": "" if unofficial else rr.choice(["", "", "progression", "win_condition", "missable"]),
                         **({"DateEarned": when} if earned else {}), **({"DateEarnedHardcore": when} if hc else {})}
    # FAKE_RA_LONG=1: every achievement has a long name and description.
    for first in (ach.values() if os.environ.get("FAKE_RA_LONG") else []):
        first["Title"] = "The Extraordinarily Long-Winded Achievement Of The Seven Hidden Castles And Their Keepers"
        first["Description"] = ("Finish every stage of the seventh world without taking damage, without using a continue, "
                                "while carrying the lantern from the first room to the last, and then defeat the keeper "
                                "before the bell rings for the third time. Losing the lantern at any point resets the whole "
                                "attempt, as does saving and reloading, entering the shop, or pausing for more than a minute.")
    return ach

def awards():
    vis = []
    for g in GAMES:
        k = g["HighestAwardKind"]
        if not k: continue
        typ = "Mastery/Completion" if k in ("mastered", "completed") else "Game Beaten"
        vis.append({"AwardedAt": g["HighestAwardDate"], "AwardType": typ, "AwardData": g["GameID"],
                    "AwardDataExtra": 1 if k in ("mastered", "beaten-hardcore") else 0, "DisplayOrder": 0,
                    "Title": g["Title"], "ConsoleID": g["ConsoleID"], "ConsoleName": g["ConsoleName"],
                    "Flags": None, "ImageIcon": g["ImageIcon"]})
    # Two site awards (RA's badges): one with an image, one without.
    vis.insert(0, {"AwardedAt": "2025-06-01T12:00:00+00:00", "AwardType": "Achievement Points Yield", "AwardData": 20000,
                   "AwardDataExtra": 0, "DisplayOrder": 0, "Title": None, "ConsoleID": None, "ConsoleName": None, "Flags": None, "ImageIcon": None})
    vis.insert(0, {"AwardedAt": "2024-01-15T12:00:00+00:00", "AwardType": "Patreon Supporter", "AwardData": 0,
                   "AwardDataExtra": 0, "DisplayOrder": 0, "Title": None, "ConsoleID": None, "ConsoleName": None, "Flags": None,
                   "ImageIcon": "/Images/patreon.png"})
    # FAKE_MYTHIC=0: no mastered or completed game (the header's Mythic count at 0).
    c = lambda k: 0 if os.environ.get("FAKE_MYTHIC") == "0" and k in ("mastered", "completed") else sum(1 for g in GAMES if g["HighestAwardKind"] == k)
    return {"TotalAwardsCount": len(vis) + 3, "HiddenAwardsCount": 0, "MasteryAwardsCount": c("mastered"),
            "CompletionAwardsCount": c("completed"), "BeatenHardcoreAwardsCount": c("beaten-hardcore"),
            "BeatenSoftcoreAwardsCount": c("beaten-softcore"), "EventAwardsCount": 2, "SiteAwardsCount": 1,
            "VisibleUserAwards": vis}

def media_png(path):
    # Stand-in for media.retroachievements.org: a made-up picture per path.
    # /Badge/*  64x64 badge (grey when it ends in _lock); anything else a
    # 320x240 "screenshot" (230x320 "box art" for *_box).
    import io, zlib
    from PIL import Image, ImageDraw
    r = random.Random(zlib.crc32(path.replace("_lock", "").encode()))
    badge = "/Badge/" in path
    w, h = (64, 64) if badge else (230, 320) if "_box" in path else (320, 240)
    a = (r.randint(40, 230), r.randint(40, 230), r.randint(40, 230))
    im = Image.new("RGB", (w, h), tuple(v // 3 for v in a)); d = ImageDraw.Draw(im)
    for _ in range(4 if badge else 9):
        cx, cy, rr = r.randint(0, w), r.randint(0, h), r.randint(w // 6, w // 2)
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=tuple(min(255, v + r.randint(0, 60)) for v in a))
    if badge: d.rectangle([0, 0, w - 1, h - 1], outline=(255, 255, 255), width=2)
    if "_lock" in path: im = im.convert("L").convert("RGB")
    b = io.BytesIO(); im.save(b, "PNG"); return b.getvalue()

REFUSED = set()

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        u = urllib.parse.urlparse(self.path); q = dict(urllib.parse.parse_qsl(u.query))
        if u.path.startswith("/media/"):
            data = media_png(u.path)
            self.send_response(200); self.send_header("Content-Type", "image/png")
            self.send_header("Content-Length", str(len(data))); self.end_headers(); self.wfile.write(data); return
        name = u.path.rsplit("/API_", 1)[-1].replace(".php", "")
        # FAKE_RA_REFUSE=1: turn every API request away once with 429, as
        # RA does to bursts, so the theme's retry gets exercised.
        if os.environ.get("FAKE_RA_REFUSE") and self.path not in REFUSED:
            REFUSED.add(self.path)
            self.send_response(429); self.send_header("Content-Length", "0"); self.end_headers(); return
        user = q.get("u") or q.get("z") or "Tester"
        if name == "GetUserProfile":
            body = {"User": user, "UserPic": "/UserPic/Tester.png", "TotalPoints": POINTS, "TotalTruePoints": 61203,
                    "MemberSince": "2019-03-02 10:00:00", "Motto": "Mastering every Game Boy RPG, one at a time.",
                    "RichPresenceMsg": "Playing Sky Rally 87 · Stage 4, 3 lives"}
        elif name in ("GetUsersIFollow", "GetUsersFollowingMe"):
            rr = random.Random(3 if name == "GetUsersIFollow" else 4)
            names = ["Krazyhammer", "Kaiseryoshi", "Lemonhead", "WarioWare", "Moonglow", "SpeedyGonz", "Pixelpal", "Retrorick", "Cartridge", "Bitbard", "Saveslot", "Romhacker"]
            pick = names[:12] if name == "GetUsersIFollow" else names[3:11]
            res = [{"User": n, "Points": rr.randint(2000, 40000), "PointsSoftcore": rr.choice([0, 0, rr.randint(10, 900)]),
                    ("IsFollowingMe" if name == "GetUsersIFollow" else "AmIFollowing"): rr.random() < .5} for n in pick]
            body = {"Count": len(res), "Total": len(res), "Results": res}
        elif name == "GetTopTenUsers":
            body = [{"1": f"Legend{i}", "2": 400000 - i * 21000, "3": 1600000 - i * 90000, "4": "x"} for i in range(1, 11)]
        elif name == "GetUserRecentAchievements":
            # A few unlocks in the last week, different per person.
            import datetime
            who = q.get("u", ""); rr = random.Random("feed" + who); body = []
            now = datetime.datetime.utcnow()
            for k in range(rr.randint(1, 4)):
                g = rr.choice(GAMES)
                t = now - datetime.timedelta(hours=rr.randint(1, 160))
                # One of that game's own achievements (so A on the card can open it).
                # FAKE_RA_NOACHID=1: without its AchievementID (found by name).
                a = rr.choice(list(achievements(g).values()))
                e = {"Date": t.strftime("%Y-%m-%d %H:%M:%S"), "HardcoreMode": rr.choice([1, 0]),
                     "AchievementID": a["ID"], "Title": a["Title"],
                     "Description": a["Description"], "BadgeName": a["BadgeName"], "Points": a["Points"],
                     "GameTitle": g["Title"], "GameIcon": g["ImageIcon"], "GameID": g["GameID"], "ConsoleName": g["ConsoleName"]}
                if os.environ.get("FAKE_RA_NOACHID"): del e["AchievementID"]
                body.append(e)
            # FAKE_RA_LATE=<seconds>: that long after the feed is first asked
            # for, Pixelpal (someone you follow) and tester (you) each have
            # one more unlock, a minute old (friend pop-ups).
            late = os.environ.get("FAKE_RA_LATE")
            if late:
                LATE.setdefault("t0", time.time())
                if time.time() - LATE["t0"] >= float(late) and who in ("Pixelpal", "tester"):
                    g = GAMES[0]; a = list(achievements(g).values())[3 if who == "Pixelpal" else 4]
                    t = datetime.datetime.utcfromtimestamp(LATE.setdefault("t1", time.time()) - 60)
                    body.append({"Date": t.strftime("%Y-%m-%d %H:%M:%S"), "HardcoreMode": 1, "AchievementID": a["ID"], "Title": a["Title"],
                                 "Description": a["Description"], "BadgeName": a["BadgeName"], "Points": a["Points"],
                                 "GameTitle": g["Title"], "GameIcon": g["ImageIcon"], "GameID": g["GameID"], "ConsoleName": g["ConsoleName"]})
        elif name == "GetUserSummary":
            body = {"User": user, "TotalPoints": POINTS, "TotalSoftcorePoints": 1320, "TotalTruePoints": 61203,
                    "Rank": 4812, "MemberSince": "2019-03-02 10:00:00", "UserPic": "/UserPic/Tester.png"}
            # Someone else (Social's player card): numbers of their own.
            who = q.get("u", "")
            if who and who.lower() != q.get("z", "").lower():
                rr = random.Random(who); picks = rr.sample(GAMES, 3)
                body = {"User": who, "TotalPoints": rr.randint(2000, 60000), "TotalSoftcorePoints": rr.randint(0, 3000),
                        "TotalTruePoints": rr.randint(5000, 150000), "Rank": rr.randint(50, 30000), "TotalRanked": 90000,
                        "MemberSince": f"20{rr.randint(12, 24)}-0{rr.randint(1, 9)}-1{rr.randint(0, 9)} 10:00:00",
                        "UserPic": f"/UserPic/{who}.png", "Motto": rr.choice(["Hardcore or nothing.", "", "One more run.", "Collecting every badge."]),
                        "RichPresenceMsg": rr.choice(["Exploring the Lost Woods", "In the menus", ""]), "Status": rr.choice(["Online", "Offline"]),
                        "RecentlyPlayed": [{"GameID": g["GameID"], "Title": g["Title"], "ConsoleName": g["ConsoleName"],
                                            "ImageIcon": g["ImageIcon"], "LastPlayed": "2026-10-29 20:00:00",
                                            "AchievementsTotal": g["MaxPossible"]} for g in picks],
                        "Awarded": {str(g["GameID"]): {"NumPossibleAchievements": g["MaxPossible"],
                                                       "NumAchievedHardcore": rr.randint(0, g["MaxPossible"])} for g in picks}}
                # The profile (build 248). FAKE_RA_PLAYERFAIL=<user>: HTTP 500 for that
                # player. With a > 0, their recent unlocks, keyed by game then
                # achievement, as the API has them (FAKE_RA_NOACH=<user>: none),
                # and the game they were last in.
                import datetime
                if who == os.environ.get("FAKE_RA_PLAYERFAIL"):
                    self.send_response(500); self.send_header("Content-Length", "0"); self.end_headers(); return
                body["LastGameID"] = picks[0]["GameID"]
                body["LastGame"] = {"ID": picks[0]["GameID"], "Title": picks[0]["Title"], "ConsoleName": picks[0]["ConsoleName"], "ImageIcon": picks[0]["ImageIcon"]}
                recent = {}
                if int(q.get("a", 0) or 0) > 0 and who != os.environ.get("FAKE_RA_NOACH"):
                    n = 0
                    for g in picks:
                        for a_ in list(achievements(g).values())[:4]:
                            if n >= int(q.get("a")): break
                            t = datetime.datetime.utcnow() - datetime.timedelta(hours=2 + 7 * n); n += 1
                            recent.setdefault(str(g["GameID"]), {})[str(a_["ID"])] = {
                                "ID": a_["ID"], "GameID": g["GameID"], "GameTitle": g["Title"], "Title": a_["Title"], "Description": a_["Description"],
                                "Points": a_["Points"], "Type": a_["Type"] or None, "BadgeName": a_["BadgeName"], "IsAwarded": "1",
                                "DateAwarded": t.strftime("%Y-%m-%d %H:%M:%S"), "HardcoreAchieved": 1}
                body["RecentAchievements"] = recent
        elif name == "GetUserRankAndScore":
            body = {"Score": 24615, "SoftcoreScore": 1320, "Rank": 4812, "TotalRanked": 90000}
        elif name == "GetUserRecentlyPlayedGames":
            c = min(int(q.get("c", 10)), 50); o = int(q.get("o", 0))
            body = [{"GameID": g["GameID"], "ConsoleName": g["ConsoleName"], "Title": g["Title"],
                     "ImageIcon": g["ImageIcon"], "LastPlayed": "2026-10-28 18:00:00",
                     "NumPossibleAchievements": g["MaxPossible"], "PossibleScore": g["MaxPossible"] * 10,
                     "NumAchieved": g["NumAwarded"], "ScoreAchieved": g["NumAwarded"] * 10,
                     "NumAchievedHardcore": g["NumAwardedHardcore"], "ScoreAchievedHardcore": g["NumAwardedHardcore"] * (7 + g["GameID"] % 9)}
                    for g in GAMES[o:o + c]]
        elif name == "GetUserCompletionProgress":
            c = min(int(q.get("c", 100)), 500); o = int(q.get("o", 0))
            body = {"Count": len(GAMES[o:o + c]), "Total": len(GAMES), "Results": GAMES[o:o + c]}
        elif name == "GetUserAwards":
            body = awards()
        elif name == "GetComments" and q.get("t") == "2":
            # An achievement's comments (Tips from players). FAKE_RA_TIPS=<n>: how many it has
            # (default 5; 0 = none; "fail" = HTTP 500). Newest first, c at a time from o.
            # One has markup in it: it must come out as plain text.
            tips = os.environ.get("FAKE_RA_TIPS", "5")
            if tips == "fail":
                self.send_response(500); self.send_header("Content-Length", "0"); self.end_headers(); return
            n = int(tips); c = int(q.get("c", 20)); o = int(q.get("o", 0)); who = ["Krazyhammer", "Moonglow", "Lemonhead", "Retrorick", "SpeedyGonz"]
            text = ["Stand on the left ledge before the boss spawns and it never reaches you.",
                    "Needs to be done in one sitting: a save and reload resets the counter.",
                    "<b>Not bold</b> &amp; not a link: <a href='http://x'>click</a>. The warp in 4-2 is allowed in hardcore.",
                    "Easier on the Japanese version, the timer is more generous.",
                    "Took me about forty tries. Learn the second phase pattern first, the rest follows from it."]
            res = [{"User": who[k % 5], "Submitted": time.strftime("%Y-%m-%dT%H:%M:%S.000000Z", time.gmtime(time.time() - (k * 3 + 1) * 86400)),
                    "CommentText": "#%d  %s" % (k + 1, text[k % 5])} for k in range(o, min(n, o + c))]
            if os.environ.get("FAKE_RA_SERVER"):      # every second one is RA's own log entry (user Server)
                for j, k in enumerate(range(o, min(n, o + c))):
                    if k % 2 == 1: res[j]["User"] = "Server"; res[j]["CommentText"] = "Scott edited this achievement's logic."
            body = {"Count": len(res), "Total": n, "Results": res}
        elif name == "GetComments":
            rr = random.Random(int(q.get("i", 0) or 0)); who = ["Krazyhammer", "Moonglow", "Lemonhead", "Retrorick"]
            res = [] if int(q.get("i", 0) or 0) % 5 == 0 else [
                {"User": who[k % 4], "Submitted": time.strftime("%Y-%m-%dT%H:%M:%S.000000Z", time.gmtime(time.time() - (k * 5 + 1) * 86400)),
                 "CommentText": ["The last boss achievement needs the true ending, not just any ending.", "Great set, the speedrun one took me a week.",
                                 "Is the level 4 warp allowed in hardcore?", "Mastered! Loved every minute."][k]} for k in range(4)]
            body = {"Count": len(res), "Total": len(res), "Results": res}
        elif name == "GetGameRankAndScore":
            body = [{"User": u, "NumAchievements": 64, "TotalScore": 729, "LastAward": time.strftime("%Y-%m-%d %H:%M:%S", time.gmtime(time.time() - (k * 9 + 2) * 86400))}
                    for k, u in enumerate(["Kaiseryoshi", "SpeedyGonz"])] if q.get("t") == "1" else \
                   [{"User": u, "NumAchievements": 64 - k * 3, "TotalScore": 729 - k * 31, "LastAward": "2026-10-22 12:00:00"}
                    for k, u in enumerate(["Legend1", "Krazyhammer", "Moonglow", "Tester", "Lemonhead", "WarioWare", "Pixelpal", "Bitbard"])]
        elif name == "GetUserGameRankAndScore":
            body = [{"User": user, "TotalScore": 315, "LastAward": "2026-10-22 12:00:00", "UserRank": 412}]
        elif name == "GetGameInfoAndUserProgress":
            g = game(q.get("g"))
            body = {"Title": g["Title"], "ImageIcon": g["ImageIcon"], "ImageIngame": "/Images/000002.png", "ImageTitle": "/Images/000003.png",
                    "ImageBoxArt": f"/Images/{g['GameID']}_box.png", "ConsoleID": g["ConsoleID"], "ConsoleName": g["ConsoleName"],
                    "NumAchievements": g["MaxPossible"], "NumAwardedToUser": g["NumAwarded"],
                    "NumAwardedToUserHardcore": g["NumAwardedHardcore"], "NumDistinctPlayersCasual": 5000, "NumDistinctPlayersHardcore": 1800,
                    "HighestAwardKind": g["HighestAwardKind"], "HighestAwardDate": g["HighestAwardDate"], "Achievements": achievements(g),
                    "Developer": "Pixel Foundry", "Publisher": "Cartridge House", "Genre": "Platformer", "Released": "1994-03-19"}
        elif name == "GetGameExtended":
            # f=5: unofficial achievements; every other game has three.
            g = game(q.get("i"))
            ach = achievements(g, unofficial=True) if q.get("f") == "5" and g["GameID"] % 2 == 0 else {}
            body = {"Title": g["Title"], "ConsoleID": g["ConsoleID"], "NumDistinctPlayers": 5000, "Achievements": ach}
        elif name in ("GetGameLeaderboards", "GetUserGameLeaderboards"):
            # Three leaderboards per game (none on odd IDs); you're on two.
            g = game(q.get("i")); rr = random.Random(g["GameID"] + 5); res = []
            if g["GameID"] % 2 == 0:
                for k, (t, d) in enumerate([("Fastest Castle Run", "Clear the castle as fast as possible"),
                                            ("Highest Score", "Best score in one sitting"), ("Fewest Continues", "Beat the game using the fewest continues")]):
                    lid = g["GameID"] * 10 + k
                    if name == "GetGameLeaderboards":
                        res.append({"ID": lid, "RankAsc": k != 1, "Title": " " + t, "Description": d, "Format": "VALUE",
                                    "TopEntry": {"User": rr.choice(["Krazyhammer", "SpeedyGonz", "Moonglow"]), "Score": "1000", "FormattedScore": f"{rr.randint(1,9)}:{rr.randint(10,59)}.{rr.randint(10,99)}"}})
                    elif k < 2:
                        res.append({"ID": lid, "Title": t, "UserEntry": {"User": user, "Score": 1, "FormattedScore": f"{rr.randint(1,9)}:{rr.randint(10,59)}.{rr.randint(10,99)}", "Rank": [17, 140][k], "DateUpdated": "2026-10-25T12:00:00+00:00"}})
            body = {"Count": len(res), "Total": len(res), "Results": res}
        elif name == "GetLeaderboardEntries":
            lid = int(q.get("i", 0)); rr = random.Random(lid); names = ["Krazyhammer", "SpeedyGonz", "Moonglow", "Lemonhead", "WarioWare", "Kaiseryoshi"]
            res = [{"Rank": r, "User": ("Tester" if r == 17 else f"{rr.choice(names)}{r}"), "Score": r * 10, "FormattedScore": f"{1 + r // 30}:{(r * 7) % 60:02d}.{r % 100:02d}",
                    "DateSubmitted": "2026-10-01T12:00:00+00:00"} for r in range(1, 101)]
            body = {"Count": 100, "Total": 312, "Results": res}
        elif name == "GetGameList":
            cid = int(q.get("i", 0))
            body = [{"ID": x["GameID"], "Title": x["Title"], "ConsoleID": x["ConsoleID"], "ConsoleName": x["ConsoleName"],
                     "NumAchievements": x["MaxPossible"], "ImageIcon": x["ImageIcon"]}
                    for x in GAMES + list(SUBSETS.values()) if x["ConsoleID"] == cid]
        else:
            body = {}
        data = json.dumps(body).encode()
        self.send_response(200); self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data))); self.end_headers(); self.wfile.write(data)

ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
