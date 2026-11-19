#!/usr/bin/env python3
"""Fake Steam Web API for the harness (cloud sessions can't reach
api.steampowered.com). Responses follow the shapes Steam's calls return
(ISteamUser, IPlayerService, ISteamUserStats), with made-up data:

  key      GOODKEY = 0123456789ABCDEF0123456789ABCDEF (any case) works; any
           other key gets Steam's 403 HTML page
           ("Access is denied ... verify your key= parameter").
  profiles 76561198000000001 / custom URL "esteban": public, nine games:
             six with achievements (one 100 %, one with hidden ones),
             one with stats but no achievements, two never played.
           76561198000000002 / "privateguy": a private profile.
           76561198000000003 / "hiddengames": public profile, game details
             private or playtime private (GetOwnedGames answers {"response": {}}).
           Any other custom URL: ResolveVanityURL success 42, "No match".
  images   /media/... (avatars, game icons, store art, achievement icons),
           drawn on the fly. sync.sh points the theme there.

FAKE_STEAM_GAMES=<n> adds n more played games with achievements (a big
library, for the request queue).

    python3 tools/harness/fake_steam.py [port]      # default 8766
Settings json: {"Steam Web API key":"0123456789ABCDEF0123456789ABCDEF","Steam profile":"esteban"}
"""
import io, json, os, random, sys, time, urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8766
BASE = f"http://127.0.0.1:{PORT}/media"
R = random.Random(11)
NOW = int(time.time())
LATE = {}
SIGNIN = {}
DAY = 86400

GOODKEY = "0123456789ABCDEF0123456789ABCDEF"
PUBLIC, PRIVATE, HIDDEN = "76561198000000001", "76561198000000002", "76561198000000003"
VANITY = {"esteban": PUBLIC, "privateguy": PRIVATE, "hiddengames": HIDDEN}

# Friends of PUBLIC: name, personastate, game id, game name, private, last seen (s ago).
FRIENDS = {
    "76561198000000111": ("Marrowind",     1, 2050650, "Night Signal", False, 600),
    "76561198000000112": ("PixelPilgrim77", 1, 730111, "Counter Siege", False, 900),
    "76561198000000113": ("Dana K",        1, 0, "", False, 1200),
    "76561198000000114": ("teacup",        3, 0, "", False, 4000),
    "76561198000000115": ("Old Bean",      0, 0, "", False, 3 * 86400),
    "76561198000000116": ("xX_Ghost_Xx",   0, 0, "", True, 0),
    "76561198000000117": ("Lindqvist",     0, 0, "", False, 30 * 86400),
}

def ach_set(appid, n, got, hidden=(), pct_as_str=True, days_ago=1):
    out = []
    for i in range(n):
        name = f"ACH_{appid}_{i:02d}"
        out.append({
            "name": name, "defaultvalue": 0,
            "displayName": f"Achievement {i + 1}" if i not in hidden else f"Secret Ending {i + 1}",
            "hidden": 1 if i in hidden else 0,
            # Steam often leaves a hidden one's description out of the schema.
            **({} if i in hidden else {"description": f"Do thing number {i + 1} in game {appid}."}),
            "icon": f"{BASE}/ach/{appid}/{name}.jpg", "icongray": f"{BASE}/ach/{appid}/{name}_gray.jpg",
            "_got": i < got, "_t": NOW - days_ago * DAY - (n - i) * 3600,
            "_pct": round(R.uniform(0.6, 92.0), 1), "_str": pct_as_str})
    return out

GAMES = [
    # appid, name, playtime (min), last played (days ago), achievements
    (620,    "Portal Two-ish",          1520, 1,  ach_set(620, 12, 11 if os.environ.get("FAKE_MYTHIC") == "0" else 12)),   # FAKE_MYTHIC=0: no perfect game                         # 100 %
    (2050650,"Night Signal",             610, 3,  ach_set(2050650, 20, 7, hidden=(15, 16, 17, 18, 19), days_ago=3)),
    (1145360,"Underworld Run",          3120, 6,  ach_set(1145360, 40, 23, pct_as_str=False, days_ago=6)),
    (413150, "Valley Farm",              980, 20, ach_set(413150, 30, 4, days_ago=20)),
    (367520, "Hollow Depths",            455, 45, ach_set(367520, 63, 31, days_ago=45)),
    (105600, "Hyper Final 41",            75, 90, ach_set(105600, 88, 2, days_ago=90)),   # also in the fake library: Game details' Steam button
    (4000,   "Sandbox Mod",              300, 12, None),                                      # stats, no achievements
    (730,    "Tactical Shooter",           0, 0,  ach_set(730, 1, 0)),                          # never played
    (570,    "Arena Battle",               0, 0,  None),
]
for k in range(int(os.environ.get("FAKE_STEAM_GAMES", "0"))):
    a = 900000 + k
    GAMES.append((a, f"Extra Game {k + 1}", R.randint(10, 4000), R.randint(1, 400), ach_set(a, R.choice([10, 24, 50]), R.randint(0, 10), days_ago=R.randint(1, 400))))
BYAPP = {g[0]: g for g in GAMES}

def owned(include_appinfo):
    out = []
    for appid, name, pt, ago, ach in GAMES:
        g = {"appid": appid, "playtime_forever": pt, "playtime_windows_forever": pt, "playtime_mac_forever": 0,
             "playtime_linux_forever": 0, "playtime_deck_forever": 0,
             "rtime_last_played": (NOW - ago * DAY) if pt else 0, "playtime_disconnected": 0}
        if include_appinfo:
            g.update({"name": name, "img_icon_url": f"{appid:x}icon", "has_community_visible_stats": appid not in (570,)})
        out.append(g)
    return {"response": {"game_count": len(out), "games": out}}

LEVEL = [37]


class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def send(self, code, body, ctype="application/json; charset=UTF-8"):
        b = body if isinstance(body, bytes) else (json.dumps(body) if not isinstance(body, str) else body).encode()
        self.send_response(code); self.send_header("Content-Type", ctype); self.send_header("Content-Length", str(len(b)))
        self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        u = urllib.parse.urlparse(self.path); q = dict(urllib.parse.parse_qsl(u.query)); p = u.path
        if p.startswith("/media/"): return self.media(p)
        # The Store's appdetails (no key): a description for most games, none
        # for Valley Farm (413150), as for a delisted game.
        if p == "/storeapi/appdetails":
            a = int(q.get("appids", "0") or 0)
            if a not in BYAPP or a == 413150: return self.send(200, {str(a): {"success": False}})
            name = BYAPP[a][1]
            return self.send(200, {str(a): {"success": True, "data": {
                "type": "game", "name": name, "steam_appid": a,
                "short_description": f"{name} is a made-up game for the test harness: explore, solve its puzzles and chase every achievement. &quot;A fine way to lose an evening.&quot;",
                "developers": ["Harness Works"], "publishers": ["Fixture House"],
                "genres": [{"id": "1", "description": "Action"}, {"id": "25", "description": "Adventure"}],
                "release_date": {"coming_soon": False, "date": "Apr 19, 2011"}}}})
        # A game's news (no key needed): five items for most games, none for Valley Farm.
        if p == "/ISteamNews/GetNewsForApp/v2/":
            a = int(q.get("appid", "0") or 0)
            if a not in BYAPP or a == 413150: return self.send(200, {"appnews": {"appid": a, "newsitems": [], "count": 0}})
            name = BYAPP[a][1]
            heads = ["Patch 1.4 is out", "Weekend event: double drops", "Developer diary: the road ahead", "Soundtrack now available", "Hotfix for the save bug"]
            return self.send(200, {"appnews": {"appid": a, "count": len(heads), "newsitems": [
                {"gid": str(a * 10 + i), "title": f"{name}: {h}", "url": f"https://store.steampowered.com/news/app/{a}/view/{i}", "is_external_url": False,
                 "author": "Harness Works", "feedlabel": "Community Announcements", "feedname": "steam_community_announcements", "feed_type": 1, "appid": a,
                 "contents": "[h1]What's new[/h1] {STEAM_CLAN_IMAGE}/1/abc.png A made-up announcement for the test harness with <b>some markup</b> in it, a link https://example.com/x and enough words to need cutting off somewhere along the way...",
                 "date": NOW - (i * 3 + 1) * DAY} for i, h in enumerate(heads)]}})
        if q.get("key", "").upper() != GOODKEY:
            return self.send(403, "<html><head><title>Forbidden</title></head><body><h1>Forbidden</h1>Access is denied. Retrying will not help. Please verify your <pre>key=</pre> parameter.</body></html>", "text/html")
        sid = q.get("steamid") or q.get("steamids", "")
        if p == "/ISteamWebAPIUtil/GetSupportedAPIList/v1/":
            return self.send(200, {"apilist": {"interfaces": [{"name": "ISteamUser", "methods": [{"name": "GetPlayerSummaries", "version": 2, "httpmethod": "GET", "parameters": []}]}]}})
        if p == "/ISteamUser/ResolveVanityURL/v1/":
            v = q.get("vanityurl", "").lower()
            return self.send(200, {"response": {"steamid": VANITY[v], "success": 1}} if v in VANITY else {"response": {"success": 42, "message": "No match"}})
        # Friends: PUBLIC has seven (two in a game, one of them in a game
        # PUBLIC owns; one private); PRIVATE's list is private (401).
        if p == "/ISteamUser/GetFriendList/v1/":
            if sid != PUBLIC: return self.send(401, {})
            return self.send(200, {"friendslist": {"friends": [
                {"steamid": f, "relationship": "friend", "friend_since": NOW - (i + 3) * 40 * DAY} for i, f in enumerate(FRIENDS)]}})
        if p == "/ISteamUser/GetPlayerSummaries/v2/":
            players = []
            for s in sid.split(","):
                if s in FRIENDS:
                    name, state, gid, gname, priv, ago = FRIENDS[s]
                    # FAKE_STEAM_SIGNIN=<seconds>: that long after presence is
                    # first asked for, Old Bean (offline) is online and in a
                    # game, Lindqvist (offline) is online, and teacup (Away)
                    # is Online (which is not a sign-in).
                    si = os.environ.get("FAKE_STEAM_SIGNIN")
                    if si:
                        SIGNIN.setdefault("t0", time.time())
                        if time.time() - SIGNIN["t0"] >= float(si):
                            if name == "Old Bean": state, gid, gname = 1, 1145360, "Underworld Run"
                            elif name in ("Lindqvist", "teacup"): state = 1
                    pl = {"steamid": s, "communityvisibilitystate": 1 if priv else 3, "profilestate": 1, "personaname": name,
                          "profileurl": f"https://steamcommunity.com/profiles/{s}/",
                          "avatar": f"{BASE}/avatars/{s}.jpg", "avatarmedium": f"{BASE}/avatars/{s}_medium.jpg",
                          "avatarfull": f"{BASE}/avatars/{s}_full.jpg", "personastate": state, "lastlogoff": NOW - ago}
                    if gid: pl.update({"gameid": str(gid), "gameextrainfo": gname})
                    players.append(pl); continue
                if s not in (PUBLIC, PRIVATE, HIDDEN): continue
                pl = {"steamid": s, "communityvisibilitystate": 1 if s == PRIVATE else 3, "profilestate": 1,
                      "personaname": {PUBLIC: "Estebanzo", PRIVATE: "Shy Guy", HIDDEN: "Quiet Collector"}[s],
                      "profileurl": f"https://steamcommunity.com/profiles/{s}/",
                      "avatar": f"{BASE}/avatars/{s}.jpg", "avatarmedium": f"{BASE}/avatars/{s}_medium.jpg",
                      "avatarfull": f"{BASE}/avatars/{s}_full.jpg", "avatarhash": "0" * 40,
                      "personastate": 1, "lastlogoff": NOW - 3600}
                if s != PRIVATE: pl.update({"realname": "", "primaryclanid": "103582791429521408", "timecreated": NOW - 3000 * DAY})
                players.append(pl)
            return self.send(200, {"response": {"players": players}})
        if p == "/IPlayerService/GetSteamLevel/v1/":
            # FAKE_STEAM_LEVEL_DELAY=<s>: the reply comes late. FAKE_STEAM_LEVEL_STEP=1: one level higher each time asked.
            time.sleep(float(os.environ.get("FAKE_STEAM_LEVEL_DELAY", "0")))
            if os.environ.get("FAKE_STEAM_LEVEL_STEP"):
                LEVEL[0] += 1
            return self.send(200, {"response": {"player_level": LEVEL[0]}} if sid == PUBLIC else {"response": {}})
        if p == "/IPlayerService/GetOwnedGames/v1/":
            # Friends' libraries (public ones): a few of PUBLIC's games each.
            if sid in FRIENDS:
                if FRIENDS[sid][4]: return self.send(200, {"response": {}})
                k = int(sid[-2:])
                mine = [g for i, g in enumerate(GAMES) if (i + k) % 3 != 0]
                return self.send(200, {"response": {"game_count": len(mine), "games": [
                    {"appid": g[0], "playtime_forever": 0 if (g[0] + k) % 5 == 0 else 60 * (k + 1) + g[0] % 500,
                     "rtime_last_played": NOW - (k + 1) * 2 * DAY} for g in mine]}})
            if sid != PUBLIC: return self.send(200, {"response": {}})
            return self.send(200, owned(q.get("include_appinfo") == "1"))
        if p == "/ISteamUserStats/GetPlayerAchievements/v1/":
            # A friend in a game: three unlocks in the last day.
            if sid in FRIENDS and not FRIENDS[sid][4]:
                a = int(q.get("appid", "0") or 0)
                # FAKE_STEAM_LATE=<seconds>: that long after friends' unlocks
                # are first asked for, each friend in a game has a fourth
                # one, half a minute old (friend pop-ups).
                late = os.environ.get("FAKE_STEAM_LATE"); got = 3
                if late:
                    LATE.setdefault("t0", time.time())
                    if time.time() - LATE["t0"] >= float(late): got = 4
                return self.send(200, {"playerstats": {"steamID": sid, "gameName": FRIENDS[sid][3] or "Game", "success": True, "achievements": [
                    {"apiname": f"ACH_{a}_{i:02d}", "achieved": 1 if i < got else 0,
                     "unlocktime": (int(LATE.setdefault("t1", time.time())) - 30 if i == 3 else NOW - (i + 1) * 2700) if i < got else 0,
                     "name": f"Achievement {i + 1}", "description": f"Do thing number {i + 1}."} for i in range(6)]}})
            if sid != PUBLIC: return self.send(403, {"playerstats": {"error": "Profile is not public", "success": False}})
            g = BYAPP.get(int(q.get("appid", "0") or 0))
            if not g or not g[4]: return self.send(400, {"playerstats": {"error": "Requested app has no stats", "success": False}})
            lang = "l" in q
            achs = []
            for a in g[4]:
                e = {"apiname": a["name"], "achieved": 1 if a["_got"] else 0, "unlocktime": a["_t"] if a["_got"] else 0}
                if lang: e.update({"name": a["displayName"], "description": a.get("description", "")})
                achs.append(e)
            return self.send(200, {"playerstats": {"steamID": sid, "gameName": g[1], "achievements": achs, "success": True}})
        # The game's own stats: named ones for Night Signal and Underworld Run.
        if p == "/ISteamUserStats/GetUserStatsForGame/v2/":
            a = int(q.get("appid", "0") or 0)
            if a not in (2050650, 1145360): return self.send(400, {"playerstats": {"error": "Requested app has no stats", "success": False}})
            return self.send(200, {"playerstats": {"steamID": sid, "gameName": BYAPP[a][1], "stats": [
                {"name": "stat_signals", "value": 714}, {"name": "stat_distance", "value": 446739}, {"name": "stat_nights", "value": 36},
                {"name": "internal_flag_7", "value": 1}]}})
        if p == "/ISteamUserStats/GetSchemaForGame/v2/":
            g = BYAPP.get(int(q.get("appid", "0") or 0))
            # A game that isn't yours has a schema all the same (Steam's is
            # per app, not per owner): Counter Siege, a friend's game.
            if not g and q.get("appid") == "730111": g = (730111, "Counter Siege", 0, 0, ach_set(730111, 6, 0))
            if not g: return self.send(200, {"game": {}})
            st = {}
            if g[4]: st["achievements"] = [{k: v for k, v in a.items() if not k.startswith("_")} for a in g[4]]
            if g[0] in (2050650, 1145360):
                st["stats"] = [{"name": "stat_signals", "defaultvalue": 0, "displayName": "Signals found"},
                               {"name": "stat_distance", "defaultvalue": 0, "displayName": "Distance travelled"},
                               {"name": "stat_nights", "defaultvalue": 0, "displayName": "Nights survived"},
                               {"name": "internal_flag_7", "defaultvalue": 0, "displayName": ""}]
            return self.send(200, {"game": {"gameName": g[1], "gameVersion": "12", "availableGameStats": st}})
        if p == "/ISteamUserStats/GetGlobalAchievementPercentagesForApp/v2/":
            g = BYAPP.get(int(q.get("gameid", "0") or 0))
            if not g or not g[4]: return self.send(403, {})
            rows = sorted(g[4], key=lambda a: -a["_pct"])
            return self.send(200, {"achievementpercentages": {"achievements": [
                {"name": a["name"], "percent": (f"{a['_pct']:.1f}" if a["_str"] else a["_pct"])} for a in rows]}})
        return self.send(404, "<html><body>Not Found</body></html>", "text/html")

    _img = {}
    def media(self, p):
        if p not in H._img:
            from PIL import Image, ImageDraw
            rr = random.Random(p)
            w, h = (460, 215) if p.endswith("header.jpg") else (1920, 620) if p.endswith("hero.jpg") else (184, 184) if "avatar" in p else (64, 64)
            gray = p.endswith("_gray.jpg")
            c = (rr.randint(30, 220), rr.randint(30, 220), rr.randint(30, 220))
            im = Image.new("RGB", (w, h), (70, 70, 70) if gray else c); d = ImageDraw.Draw(im)
            for _ in range(6):
                x, y, s = rr.randint(0, w), rr.randint(0, h), rr.randint(min(w, h) // 6, min(w, h) // 2)
                d.ellipse((x - s, y - s, x + s, y + s), fill=(110, 110, 110) if gray else (rr.randint(0, 255), rr.randint(0, 255), rr.randint(0, 255)))
            b = io.BytesIO(); im.save(b, "JPEG", quality=85); H._img[p] = b.getvalue()
        self.send(200, H._img[p], "image/jpeg")

print(f"fake Steam on {PORT}", flush=True)
ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
