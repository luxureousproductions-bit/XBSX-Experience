#!/usr/bin/env python3
"""Fake OpenXBL and Microsoft/Xbox Live sign-in for the harness (cloud
sessions can't reach xbl.io, login.microsoftonline.com or xboxlive.com).
Shapes follow the real services; the Xbox Live bodies are recorded responses
from OpenXbox's test data (fixtures/xbox, MIT) plus a made-up profile and a
title with secret achievements and rarity.

OpenXBL (/xbl/api/v2/..., header X-Authorization):
  key GOODXBLKEY-0123456789abcdef     works
  key LIMITXBLKEY-0123456789abcdef    /account works, then every call is 429
  any other key                       401
  /account, /achievements/player/<xuid> (wrapped as {"content":…,"code":200},
  as OpenXBL does for title lists), /achievements/player/<xuid>/<titleId>
  Xbox 360 titles, as OpenXBL serves them (and as other clients found):
    /achievements/x360/<xuid>/title/<id>    earned ones only, real dates
    /achievements/player/<xuid>/title/<id>  the whole list, placeholder
                                            unlocked flags (2002 dates), 10 a page
    /achievements/player/<xuid>/<id>        empty for a 360 title
  360 titles: 1297290392 (both routes), 1480659001 (only x360 answers:
  earned only), 1480659000 (nothing answers: the page's diagnostics).

Microsoft sign-in (advanced path), by client ID:
  ...-00000000000a  device code: pending twice, then approved
  ...-00000000000b  declined     ...-00000000000c  expired
  ...-00000000000d  approved, but XSTS says XErr 2148916233 (no Xbox profile)
  any other GUID    400 AADSTS700016
  refresh_token "r-good" works (the refresh scenario); others invalid_grant.

    python3 tools/harness/fake_xbox.py [port]      # default 8767
"""
import io, json, os, random, sys, time, urllib.parse, re
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8767
HERE = os.path.dirname(os.path.abspath(__file__))
FIX = os.path.join(HERE, "fixtures", "xbox")
BASE = f"http://127.0.0.1:{PORT}"
XUID = "2533274900000001"
GOOD, LIMIT = "GOODXBLKEY-0123456789abcdef", "LIMITXBLKEY-0123456789abcdef"

def load(n): return json.load(open(os.path.join(FIX, n), encoding="utf-8"))

def localize(obj):
    """Image links -> this server (deterministic per URL)."""
    s = json.dumps(obj)
    # images-eds (achievement art) -> /img/a…, store-images (box art) -> /img/s…;
    # protocol-relative catalog links too.
    s = re.sub(r'(?:https?:)?//(?:images-eds(?:-ssl)?\.xboxlive\.com|store-images\.(?:s-)?microsoft\.com)/[^"]*',
               lambda m: f"{BASE}/img/{'a' if 'images-eds' in m.group(0) else 's'}{abs(hash(m.group(0))) % 10**8}.png", s)
    return json.loads(s)

NOW = time.time()
def iso(t): return time.strftime("%Y-%m-%dT%H:%M:%S.0000000Z", time.gmtime(t))

PROFILE = {"profileUsers": [{"id": XUID, "hostId": XUID, "settings": [
    {"id": "Gamertag", "value": "PixelPilgrim"}, {"id": "ModernGamertag", "value": "PixelPilgrim"},
    {"id": "ModernGamertagSuffix", "value": ""}, {"id": "UniqueModernGamertag", "value": "PixelPilgrim"},
    {"id": "RealName", "value": ""}, {"id": "Gamerscore", "value": os.environ.get("FAKE_GS", "48215")},
    {"id": "GameDisplayPicRaw", "value": f"{BASE}/img/gamerpic.png"}, {"id": "AccountTier", "value": "Gold"}],
    "isSponsoredUser": False}]}

# Friends (peoplehub people) and the activity feed, for Social.
def person(xuid, tag, gs, online, title=None, tid=None, last="Home", fav=False, lasttid=None, color=None, detail=None, real=""):
    return {"xuid": xuid, "isFavorite": fav, "isFollowingCaller": xuid[-1] != "5", "isFollowedByCaller": True, "isIdentityShared": False,
            "addedDateTimeUtc": iso(NOW - 400 * 86400), "displayName": tag, "realName": real, "displayPicRaw": f"{BASE}/image?url=pic{xuid}&background=0xababab&mode=Padding&format=png",
            "showUserAsAvatar": "1", "gamertag": tag, "gamerScore": str(gs), "modernGamertag": tag, "modernGamertagSuffix": "", "uniqueModernGamertag": tag,
            "xboxOneRep": "GoodPlayer", "presenceState": "Online" if online else "Offline",
            "presenceText": title if (online and title) else ("Online" if online else f"Last seen 2d ago: {last}"),
            "presenceDevices": None, "isBroadcasting": False, "isCloaked": None, "isQuarantined": False, "isXbox360Gamerpic": False,
            "lastSeenDateTimeUtc": None if online else iso(NOW - 2 * 86400), "suggestion": None, "recommendation": None, "search": None,
            "titleHistory": None, "multiplayerSummary": None, "recentPlayer": None, "follower": None,
            # (a friend's profile, build 255) their colour and "detail", for those the list carries them for
            "preferredColor": {"primaryColor": color, "secondaryColor": "102b14", "tertiaryColor": "155715"} if color else None,
            "presenceDetails": ([{"IsBroadcasting": False, "Device": "Scarlett", "DeviceSubType": None, "GameplayType": None, "PresenceText": "Home", "State": "Active", "TitleId": "750323071", "TitleType": None, "IsPrimary": False, "IsGame": False, "RichPresenceText": None},
                                 {"IsBroadcasting": False, "Device": "Scarlett", "DeviceSubType": None, "GameplayType": None, "PresenceText": title, "State": "Active", "TitleId": tid, "TitleType": None, "IsPrimary": True, "IsGame": True, "RichPresenceText": "In a race"}] if (online and title) else
                                [{"IsBroadcasting": False, "Device": "XboxOne", "PresenceText": f"Last seen 2d ago: {last}", "State": "LastSeen", "TitleId": lasttid or "750323071", "IsPrimary": True, "IsGame": bool(lasttid), "RichPresenceText": None}]),
            "titlePresence": None, "titleSummaries": None, "presenceTitleIds": [tid] if (online and title) else None, "detail": detail, "communityManagerTitles": None,
            "socialManager": None, "broadcast": None, "avatar": None, "linkedAccounts": None, "colorTheme": "gamerpicblur", "preferredFlag": "", "preferredPlatforms": []}

def _lazy_social():
    global PEOPLE, ACTIVITY
    # Marrowind comes whole (colour, real name, detail): nothing more is asked
    # for their profile. The others come without detail: account/<xuid> below.
    PEOPLE = [person("2533274800000111", "Marrowind", 18450, True, "Sky Rally 87", "1730000002", fav=True, color="1073d6", real="Mara Windham",
                     detail={"accountTier": "Gold", "bio": "Rally first, everything else second. Photo mode enthusiast.", "isVerified": False, "location": "Lisbon, Portugal",
                             "tenure": "9", "watermarks": [], "blocked": False, "mute": False, "followerCount": 128, "followingCount": 64, "hasGamePass": True}),
              person("2533274800000112", "Tall Ghost 77", 92310, True, "Forza Horizon 9", "1999999999"),
              person("2533274800000113", "DanaK", 4120, True),
              person("2533274800000114", "OldBean", 51200, False, last="Night Signal X", lasttid="1730000001"),
              person("2533274800000115", "Lindqvist", 760, False)]
    # FAKE_XBOX_BOARD=1: more friends, for the Gamerscore leaderboard (build 250;
    # you have 3,345: player/summary below): one level with you, two level with each other, two
    # with no score to show (0), enough to scroll.
    if os.environ.get("FAKE_XBOX_BOARD"):
        PEOPLE += [person("2533274800000121", "Even Steven", 3345, False), person("2533274800000122", "Twin A", 30000, True),
                   person("2533274800000123", "Twin B", 30000, False), person("2533274800000124", "Hidden Hal", 0, False),
                   person("2533274800000125", "Zero Zed", 0, True), person("2533274800000126", "Big Score", 310450, False),
                   person("2533274800000127", "Kestrel", 64000, False), person("2533274800000128", "Juniper", 22500, False),
                   person("2533274800000129", "Halberd", 12800, False), person("2533274800000130", "Quillon", 9100, False),
                   person("2533274800000131", "Pavise", 2300, False)]
    # FAKE_FRIENDS=<n>: n friends in all (a device's list had 19).
    for k in range(len(PEOPLE), int(os.environ.get("FAKE_FRIENDS", "0"))):
        PEOPLE.append(person(str(2533274800000200 + k), f"Friend{k:02d}", 1000 * k, False))
    # Activity items as a device showed them (build 212's log): no name at
    # the top level, only authorInfo (an object) and userXuid; pictures as
    # /image?url=... addresses.
    def item(kind, tag, xuid, hours, title, tid, author=True, **kw):
        base = {"contentTitle": title, "platform": "XboxOne", "titleId": tid, "uploadTitleId": tid, "description": "", "date": iso(NOW - hours * 3600),
                "hasUgc": False, "activityItemType": kind, "contentType": "Game", "shortDescription": "", "ugcCaption": "", "itemText": "",
                "itemImage": f"{BASE}/image?url=item{kind}{hours}", "shareRoot": "", "feedItemId": f"{kind}-{xuid}-{hours}", "itemRoot": "",
                "numLikes": 0, "numViews": 0, "hasLiked": False, "timeline": {"timelineType": "User", "timelineOwner": xuid}, "userXuid": xuid}
        if author: base["authorInfo"] = {"name": tag, "secondName": "", "imageUrl": f"{BASE}/image?url=pic{xuid}&background=0xababab&mode=Padding&format=png",
                                         "authorType": "User", "id": xuid, "modernGamertag": tag, "modernGamertagSuffix": "", "color": {"primaryColor": "107c10"}}
        base.update(kw); return base
    global make_item
    make_item = item
    ACTIVITY = [
        item("Screenshot", "Marrowind", "2533274800000111", 2, "Sky Rally 87", "1730000002", screenshotId="a668b310-0000-4000-8000-000000000001", screenshotScid="s1", screenshotName="",
             screenshotThumbnail=f"{BASE}/image?url=thumbA", screenshotUri=f"{BASE}/image?url=fullA", ugcCaption="Photo finish at the harbor", numLikes=3, viewCount=12),
        item("Achievement", "Tall Ghost 77", "2533274800000112", 5, "Sky Rally 87", "1730000002", achievementName="Signal 2", achievementDescription="Tune in to signal 2.", achievementId="2", achievementScid="00000000-0000-0000-0000-000067000001",
             achievementIcon=f"{BASE}/image?url=achB", gamerscore=30, rarityCategory="Rare", rarityPercentage=4.2, shortDescription="unlocked an achievement"),
        # No authorInfo: the name and picture come from the friends list, by userXuid.
        item("GameDVR", "DanaK", "2533274800000113", 9, "Night Signal X", "1730000001", author=False, clipId="c1", clipName="Storm landing", clipThumbnail=f"{BASE}/image?url=clipC", contentImageUri=f"{BASE}/image?url=clipC"),
        item("TextPost", "OldBean", "2533274800000114", 20, "", "", itemText="Anyone up for co-op tonight?", shortDescription="shared a post", numLikes=1),
        # A title that isn't in your history (a friend's unlock in a game you never played).
        item("Achievement", "Tall Ghost 77", "2533274800000112", 26, "Forza Horizon 9", "1999999999", achievementName="Your Style", achievementDescription="Paint a car.",
             achievementId="6", achievementIcon=f"{BASE}/image?url=achF", gamerscore=10),
        item("Played", "Lindqvist", "2533274800000115", 30, "Forza Horizon 9", "1999999999", shortDescription="played Forza Horizon 9"),
        item("Achievement", "Marrowind", "2533274800000111", 50, "Night Signal X", "1730000001", achievementName="Signal 3", achievementDescription="Tune in to signal 3.", achievementId="3",
             achievementIcon=f"{BASE}/image?url=achD", gamerscore=15)]
PEOPLE, ACTIVITY = None, None
make_item = None
LATE = {}
SIGNIN = {}

def titles():
    t = localize(load("titlehub_titlehistory.json"))
    t["xuid"] = XUID
    # Played recently, so they sort to the top.
    for i, x in enumerate(t["titles"]):
        x["titleHistory"]["lastTimePlayed"] = iso(NOW - (i + 3) * 86400)
        for im in x.get("images") or []:
            if im["type"] in ("TitledHeroArt", "SuperHeroArt", "Screenshot", "BrandedKeyArt"): im["url"] = f"{BASE}/img/hero_{x['titleId']}_{im['type']}.png"
    t["titles"].insert(0, {"titleId": "1730000001", "name": "Night Signal X", "type": "Game", "devices": ["XboxSeries"],
        "displayImage": f"{BASE}/img/nightsignal.png", "modernTitleId": "1730000001", "isBundle": False,
        # FAKE_MYTHIC=1: all its Gamerscore (the header's Mythic count above 0).
        "achievement": {"currentAchievements": 10, "totalAchievements": 10, "currentGamerscore": 1000, "totalGamerscore": 1000,
                        "progressPercentage": 100.0, "sourceVersion": 2} if os.environ.get("FAKE_MYTHIC") == "1" else
                       {"currentAchievements": 4, "totalAchievements": 10, "currentGamerscore": 150, "totalGamerscore": 1000,
                        "progressPercentage": 15.0, "sourceVersion": 2},
        "images": [{"url": f"{BASE}/img/nightsignal_hero.png", "type": "TitledHeroArt"}, {"url": f"{BASE}/img/nightsignal_box.png", "type": "BoxArt"}],
        "titleHistory": {"lastTimePlayed": iso(NOW - 3600), "visible": True, "canHide": True}})
    # Build 196: a title that's also in the harness's Pegasus library (by
    # name), for the game Welcome tab's Add to Home / Launch game.
    t["titles"].insert(0, {"titleId": "1730000002", "name": "Sky Rally 87", "type": "Game", "devices": ["XboxOne", "XboxSeries"],
        "displayImage": f"{BASE}/img/skyrally.png", "modernTitleId": "1730000002", "isBundle": False,
        "achievement": {"currentAchievements": 4, "totalAchievements": 10, "currentGamerscore": 150, "totalGamerscore": 1000,
                        "progressPercentage": 15.0, "sourceVersion": 2},
        "images": [{"url": f"{BASE}/img/skyrally_hero.png", "type": "TitledHeroArt"}],
        "titleHistory": {"lastTimePlayed": iso(NOW - 1800), "visible": True, "canHide": True}})
    for tid, name in (("1480659001", "Rally Classic (360)"), ("1480659000", "Arcade Ghost (360)")):
        t["titles"].append({"titleId": tid, "name": name, "type": "Game", "devices": ["Xbox360"], "mediaItemType": "Xbox360Game",
            "displayImage": f"{BASE}/img/{tid}.png", "modernTitleId": tid, "isBundle": False,
            "achievement": {"currentAchievements": 3, "totalAchievements": 0, "currentGamerscore": 40, "totalGamerscore": 200,
                            "progressPercentage": 20.0, "sourceVersion": 1},
            "images": [], "titleHistory": {"lastTimePlayed": iso(NOW - 50 * 86400), "visible": True, "canHide": True}})
    t["titles"].append({"titleId": "1297290392", "name": "Puzzle Bloom (360)", "type": "Game", "devices": ["Xbox360"], "mediaItemType": "Xbox360Game",
        "displayImage": f"{BASE}/img/puzzlebloom.png", "modernTitleId": "1297290392", "isBundle": False,
        "achievement": {"currentAchievements": 0, "totalAchievements": 0, "currentGamerscore": 30, "totalGamerscore": 200,
                        "progressPercentage": 15.0, "sourceVersion": 1},
        "images": [], "titleHistory": {"lastTimePlayed": iso(NOW - 40 * 86400), "visible": True, "canHide": True}})
    # Build 192: like a device's 360 titles that were also played on One /
    # Series: no mediaItemType, no sourceVersion, pfn null, three devices.
    t["titles"].insert(1, {"titleId": "1297287815", "pfn": None, "bingId": "66acd000-77fe-1000-9115-d8024d530a87", "name": "Lantern Hollow (360, BC)", "type": "Game",
        "devices": ["Xbox360", "XboxOne", "XboxSeries"], "displayImage": f"{BASE}/img/puzzlebloom.png", "modernTitleId": "1297287815", "isBundle": False,
        "achievement": {"currentAchievements": 0, "totalAchievements": 15, "currentGamerscore": 0, "totalGamerscore": 200, "progressPercentage": 0.0},
        "images": [], "titleHistory": {"lastTimePlayed": iso(NOW - 7200), "visible": True, "canHide": True}})
    t["titles"].insert(2, {"titleId": "1112737749", "pfn": None, "name": "Wasteland Relay (360)", "type": "Game",
        "devices": ["Xbox360"], "displayImage": f"{BASE}/img/1480659001.png", "modernTitleId": "1112737749", "isBundle": False,
        "achievement": {"currentAchievements": 3, "totalAchievements": 0, "currentGamerscore": 40, "totalGamerscore": 200, "progressPercentage": 20.0},
        "images": [], "titleHistory": {"lastTimePlayed": iso(NOW - 10800), "visible": True, "canHide": True}})
    # Build 194: the title history knows more than the per-title routes give
    # (21/66, 545/1,350 G; the earned route sends 1, the whole list 15), and
    # (Lantern Hollow above) less: its history says 0/15, 0 G, its list 1.
    t["titles"].insert(1, {"titleId": "1297287339", "pfn": None, "name": "Albion Two (360)", "type": "Game",
        "devices": ["Xbox360"], "displayImage": f"{BASE}/img/1480659000.png", "modernTitleId": "1297287339", "isBundle": False,
        "achievement": {"currentAchievements": 21, "totalAchievements": 66, "currentGamerscore": 545, "totalGamerscore": 1350, "progressPercentage": 40.0},
        "images": [], "titleHistory": {"lastTimePlayed": iso(NOW - 5400), "visible": True, "canHide": True}})
    return t

# The shapes build 192 has to read (titles above):
#   1297287815  modern: 200 empty (as on the device). x360: {"content": "<JSON
#               string>"} with capitalized keys under "Achievements". player-
#               title: {"content": {"titles": [{"achievements": [...]}]}}.
#   1112737749  x360: 200 empty, but with ?maxItems=1000 the earned list under
#               "items"; player-title 500. (So: x360, player-title, x360-max.)
EMPTY = {"achievements": [], "pagingInfo": {"continuationToken": None, "totalRecords": 0}}
def cap(o): return {k[:1].upper() + k[1:]: v for k, v in o.items()}
def bc_x360(tid):
    a = x360_earned("1297290392")["achievements"]
    for x in a: x["titleId"] = int(tid)
    return {"content": json.dumps({"Achievements": [cap(x) for x in a]}), "code": 200}
def bc_all(tid):
    a = localize(load("achievements_360_all.json"))["achievements"]
    for x in a: x["titleId"] = int(tid)
    return {"content": {"titles": [{"titleId": int(tid), "achievements": a}]}, "code": 200}
REQS = {}

def night_signal():
    out = []
    for i in range(10):
        got = i < 4 or bool(os.environ.get("FAKE_ALLDONE"))     # FAKE_ALLDONE=1: every one unlocked (a Mythic title)
        out.append({"id": str(i + 1), "serviceConfigId": "00000000-0000-0000-0000-000067000001",
            "name": f"Signal {i + 1}" if i < 7 else f"Hidden Frequency {i - 6}",
            "titleAssociations": [{"name": "Night Signal X", "id": 1730000001}],
            "progressState": "Achieved" if got else "NotStarted",
            "progression": {"requirements": [], "timeUnlocked": iso(NOW - 3600 - i * 600) if got else "0001-01-01T00:00:00.0000000Z"},
            "mediaAssets": [{"name": f"a{i}.png", "type": "Icon", "url": f"{BASE}/img/ns_ach_{i}.png"}],
            "platforms": ["Scarlett"], "isSecret": i >= 7,
            "description": f"Tune in to signal {i + 1}.", "lockedDescription": f"Find signal {i + 1}.",
            "productId": "", "achievementType": "Persistent", "participationType": "Individual", "timeWindow": None,
            "rewards": [{"name": None, "description": None, "value": str([50, 25, 50, 25, 100, 150, 100, 200, 150, 150][i]), "type": "Gamerscore", "mediaAsset": None, "valueType": "Int"}],
            "estimatedTime": "00:00:00", "deeplink": None, "isRevoked": False,
            "rarity": {"currentCategory": "Rare" if i in (3, 8) else "Common", "currentPercentage": [61.2, 48.0, 33.5, 4.1, 22.0, 15.8, 9.9, 2.3, 1.1, 0.6][i]}})
    return {"achievements": out, "pagingInfo": {"continuationToken": None, "totalRecords": 10}}

X360 = {"1297290392", "1480659001", "1480659000", "1297287815", "1112737749", "1297287339"}
def x360_earned(tid):
    if tid == "1297290392": return localize(load("achievements_360_earned.json"))
    a = localize(load("achievements_360_all.json"))["achievements"][:3]
    for i, x in enumerate(a):
        x.update({"titleId": int(tid), "unlocked": True, "unlockedOnline": True, "timeUnlocked": iso(NOW - (60 + i) * 86400)})
    return {"achievements": a, "pagingInfo": {"continuationToken": None, "totalRecords": 3}}
def x360_all_page(tid, token):
    a = localize(load("achievements_360_all.json"))["achievements"]
    start = int(token or 0); page = a[start:start + 10]; nxt = start + 10
    return {"achievements": page, "pagingInfo": {"continuationToken": str(nxt) if nxt < len(a) else None, "totalRecords": len(a)}}

def ach_for(title_id):
    if title_id in ("1730000001", "1730000002"): return night_signal()
    if title_id == "1297290392": return localize(load("achievements_360_all.json"))
    return localize(load("achievements_one_gameprogress.json"))

# Microsoft device-code state
POLLS = {}
SCEN = {"a": "ok", "b": "declined", "c": "expired", "d": "noprofile"}

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def send(self, code, body, ctype="application/json; charset=utf-8", headers=None):
        b = body if isinstance(body, bytes) else json.dumps(body).encode()
        self.send_response(code); self.send_header("Content-Type", ctype); self.send_header("Content-Length", str(len(b)))
        for k, v in (headers or {}).items(): self.send_header(k, v)
        self.end_headers(); self.wfile.write(b)
    def body(self):
        n = int(self.headers.get("Content-Length") or 0)
        return self.rfile.read(n).decode() if n else ""

    def do_GET(self):
        if PEOPLE is None: _lazy_social()
        u = urllib.parse.urlparse(self.path); p = u.path; q = dict(urllib.parse.parse_qsl(u.query))
        if p.startswith("/img/"): return self.img(p)
        # Xbox's picture service, as strict as the real one: mode=Padding
        # without a size is refused (a device's log: "Bad Request").
        if p == "/image":
            if q.get("mode") == "Padding" and not (q.get("w") and q.get("h")):
                sys.stderr.write(f"IMAGE 400 {q.get('url')}\n"); sys.stderr.flush()
                return self.send(400, b"Bad Request", "text/plain")
            return self.img("/img/" + ("s_" if q.get("url", "").startswith("pic") else "hero_") + q.get("url", "x") + ".png")
        if p.startswith("/xbl/api/v2/"):
            key = self.headers.get("X-Authorization", "")
            rest = p[len("/xbl/api/v2/"):].strip("/")
            if key not in (GOOD, LIMIT): return self.send(401, {"error": "Unauthorized", "message": "Invalid API key"})
            hdr = {"X-RateLimit-Limit": "150", "X-RateLimit-Remaining": "137"}
            if key == LIMIT and rest != "account":
                return self.send(429, {"error": "Too Many Requests", "message": "Rate limit exceeded"}, headers={"X-RateLimit-Remaining": "0", "X-RateLimit-Reset": "1260"})
            if rest == "account": return self.send(200, PROFILE, headers=hdr)
            # account/<xuid>: one player's profile settings (a friend's profile page, build 255).
            #   ...112 Tall Ghost 77  everything; PreferredColor as the address of a colour file
            #   ...113 DanaK          PreferredColor as a hex colour; no real name
            #   ...114 OldBean        500 (a failed read)
            #   ...115 Lindqvist      private: every value empty
            #   FAKE_XBOX_ACCOUNTFAIL=1: every one is 500
            m = re.match(r"account/(\d+)$", rest)
            if m:
                x = m.group(1)
                if os.environ.get("FAKE_XBOX_ACCOUNTFAIL") or x.endswith("114"): return self.send(500, {"error": "account down"}, headers=hdr)
                vals = {"112": {"RealName": "Tara Ghostley", "Bio": "Night owl. Forza, Halo, and far too many indies.", "Location": "Leeds, UK", "XboxOneRep": "GoodPlayer",
                                "PreferredColor": "https://dlassets-ssl.xboxlive.com/public/content/ppl/colors/00011.json", "AccountTier": "Gold"},
                        "113": {"RealName": "", "Bio": "Clips or it didn't happen.", "Location": "", "XboxOneRep": "GoodPlayer", "PreferredColor": "e31123", "AccountTier": "Silver"}}.get(x[-3:], {})
                tag = next((p["gamertag"] for p in PEOPLE if p["xuid"] == x), "Someone")
                st = [{"id": "Gamertag", "value": tag}, {"id": "Gamerscore", "value": "1000"}] + [{"id": k, "value": vals.get(k, "")} for k in ("RealName", "Bio", "Location", "XboxOneRep", "PreferredColor", "AccountTier")]
                return self.send(200, {"profileUsers": [{"id": x, "hostId": x, "settings": st, "isSponsoredUser": False}]}, headers=hdr)
            # The social routes, in the shapes a device's probe showed (build
            # 210: each inside {"content": ..., "code": 200}) and Xbox's
            # peoplehub / activity feed / userstats field names. Made-up people.
            if rest == "friends":
                # FAKE_XBOX_SIGNIN=<seconds>[:many]: that long after the
                # friends list is first asked for, OldBean (offline) is
                # online and in a game (a friend signing in). With ":many",
                # every offline friend is online (use FAKE_FRIENDS=12: the
                # summary).
                # FAKE_XBOX_FRIENDSFAIL=1: the read fails; FAKE_XBOX_NOFRIENDS=1: nobody.
                if os.environ.get("FAKE_XBOX_FRIENDSFAIL"): return self.send(500, {"error": "friends down"}, headers=hdr)
                people = [] if os.environ.get("FAKE_XBOX_NOFRIENDS") else PEOPLE
                si = os.environ.get("FAKE_XBOX_SIGNIN")
                if si:
                    SIGNIN.setdefault("t0", time.time())
                    secs, _, mode = si.partition(":")
                    el = time.time() - SIGNIN["t0"]
                    # ":flap": online, then offline for <seconds>, then online again (the two-hour rule).
                    if el >= float(secs) and not (mode == "flap" and float(secs) * 2 <= el < float(secs) * 3):
                        people = []
                        for p in PEOPLE:
                            if p["presenceState"] == "Offline" and (mode == "many" or p["gamertag"] == "OldBean"):
                                # FAKE_XBOX_SIGNIN_AS=<gamertag>[|<game>]: OldBean signs in under that name, in that game or none (the toast's width).
                                sa = os.environ.get("FAKE_XBOX_SIGNIN_AS")
                                if sa and p["gamertag"] == "OldBean":
                                    tag, _, game = sa.partition("|")
                                    p = person(p["xuid"], tag, int(p["gamerScore"]), True, game or None, "1730000001")
                                else:
                                    p = person(p["xuid"], p["gamertag"], int(p["gamerScore"]), True, "Night Signal X" if p["gamertag"] == "OldBean" else None, "1730000001")
                            people.append(p)
                return self.send(200, {"content": {"people": people, "recommendationSummary": None, "friendFinderState": None, "accountLinkDetails": None}, "code": 200}, headers=hdr)
            if rest == "player/summary": return self.send(200, {"content": {"people": [person("2533274900000001", "PixelPilgrim", 3345, False)], "recommendationSummary": None, "friendFinderState": None}, "code": 200}, headers=hdr)
            if rest == "presence" or rest.endswith("/presence"):
                return self.send(200, {"content": {"xuid": XUID, "state": "Offline", "lastSeen": {"deviceType": "XboxOne", "titleId": "1730000002", "titleName": "Sky Rally 87", "timestamp": iso(NOW - 86400)}, "cloaked": False}, "code": 200}, headers=hdr)
            if rest == "activity/feed":
                if os.environ.get("FAKE_XBOX_FEEDFAIL"): return self.send(500, {"error": "feed down"}, headers=hdr)   # (a profile's "Couldn't load" line)
                # FAKE_XBOX_LATE=<seconds>[:many|:ach|:shot|:clip]: that long after the feed
                # is first asked for, it has new items a minute old (friend
                # pop-ups): a friend's unlock, screenshot and clip, plus a
                # post and an unlock of your own (which must not pop). With
                # ":many", five friends' unlocks instead (the summary).
                late = os.environ.get("FAKE_XBOX_LATE"); extra = []
                if late:
                    LATE.setdefault("t0", time.time())
                    secs, _, mode = late.partition(":")
                    if time.time() - LATE["t0"] >= float(secs):
                        def new(kind, tag, xuid, n, title, tid, **kw):
                            it = make_item(kind, tag, xuid, 0, title, tid, **kw)
                            it["date"] = iso(LATE.setdefault("t1", time.time()) - 60 - n); it["feedItemId"] = f"late-{kind}-{n}"
                            return it
                        if mode == "many":
                            who = [("Marrowind", "2533274800000111"), ("Tall Ghost 77", "2533274800000112"), ("DanaK", "2533274800000113"),
                                   ("OldBean", "2533274800000114"), ("Marrowind", "2533274800000111")]
                            extra = [new("Achievement", w[0], w[1], k, "Sky Rally 87", "1730000002", achievementName=f"Signal {k + 3}",
                                         achievementDescription=f"Tune in to signal {k + 3}.", achievementId=str(k + 3), achievementIcon=f"{BASE}/image?url=late{k}", gamerscore=25)
                                     for k, w in enumerate(who)]
                        else:
                            extra = [
                                new("Achievement", "Marrowind", "2533274800000111", 3, "Sky Rally 87", "1730000002", achievementName="Signal 4",
                                    achievementDescription="Tune in to signal 4.", achievementId="4", achievementIcon=f"{BASE}/image?url=lateA", gamerscore=25),
                                new("Screenshot", "Tall Ghost 77", "2533274800000112", 2, "Night Signal X", "1730000001", screenshotId="late-s", screenshotScid="s1", screenshotName="",
                                    screenshotThumbnail=f"{BASE}/image?url=lateS", screenshotUri=f"{BASE}/image?url=lateSfull", ugcCaption="Made it"),
                                new("GameDVR", "DanaK", "2533274800000113", 1, "Night Signal X", "1730000001", clipId="late-c", clipName="Last second save",
                                    clipThumbnail=f"{BASE}/image?url=lateC", contentImageUri=f"{BASE}/image?url=lateC"),
                                new("TextPost", "OldBean", "2533274800000114", 0, "", "", itemText="Late post", shortDescription="shared a post"),
                                new("Achievement", "PixelPilgrim", XUID, 0, "Sky Rally 87", "1730000002", achievementName="Signal 1",
                                    achievementDescription="Tune in to signal 1.", achievementId="1", achievementIcon=f"{BASE}/image?url=lateMe", gamerscore=50)]
                    # ":ach", ":shot", ":clip": only that friend's item.
                    if extra and mode in ("ach", "shot", "clip"): extra = [extra[{"ach": 0, "shot": 1, "clip": 2}[mode]]]
                acts = extra + ACTIVITY
                return self.send(200, {"content": {"numItems": len(acts), "activityItems": acts, "pollingToken": "0", "pollingIntervalSeconds": 0, "contToken": "0"}, "code": 200}, headers=hdr)
            if rest == "dvr/gameclips": return self.send(200, {"content": {"gameClips": [], "pagingInfo": {"continuationToken": None}}, "code": 200}, headers=hdr)
            if rest == "dvr/screenshots": return self.send(200, {"content": {"screenshots": [], "pagingInfo": {"continuationToken": None}}, "code": 200}, headers=hdr)
            if rest.startswith("achievements/stats/"):
                tid = rest.rsplit("/", 1)[1]
                return self.send(200, {"content": {"groups": [{"name": "Hero", "titleid": tid, "statlistscollection": [{"arrangebyfield": "xuid", "arrangebyfieldid": XUID, "stats": [
                    {"groupproperties": {"Ordinal": "1", "SortOrder": "Descending", "DisplayName": "Minutes Played", "DisplayFormat": "Integer", "DisplaySemantic": "Best"},
                     "xuid": XUID, "scid": "00000000-0000-0000-0000-00006b1e3a18", "name": "MinutesPlayed", "type": "Integer", "value": "1894", "properties": {}},
                    {"groupproperties": {"Ordinal": "2", "SortOrder": "Descending", "DisplayName": "Races Won", "DisplayFormat": "Integer", "DisplaySemantic": "Cumulative"},
                     "xuid": XUID, "scid": "00000000-0000-0000-0000-00006b1e3a18", "name": "RacesWon", "type": "Integer", "value": "57", "properties": {}},
                    {"groupproperties": {"Ordinal": "3"}, "xuid": XUID, "scid": "00000000-0000-0000-0000-00006b1e3a18", "name": "BestLap", "type": "Integer", "properties": {}}]}]}],
                    "statlistscollection": []}, "code": 200}, headers=hdr)
            m = re.fullmatch(r"achievements/player/(\d+)", rest)
            if m and m.group(1) != XUID and os.environ.get("FAKE_FRIENDS"):
                # A friend's history: yours plus 400 titles you don't have
                # (a device's biggest reply was 579 KB): only yours are kept.
                t = titles()
                t["titles"] = t["titles"] + [{"titleId": str(900000000 + n), "name": f"Other Game {n}", "type": "Game", "devices": ["XboxOne"],
                    "displayImage": f"{BASE}/img/o{n}.png", "achievement": {"currentAchievements": 3, "totalAchievements": 40, "currentGamerscore": 45, "totalGamerscore": 1000, "progressPercentage": 4.0, "sourceVersion": 2},
                    "titleHistory": {"lastTimePlayed": iso(NOW - n * 86400), "visible": True, "canHide": True}, "images": []} for n in range(400)]
                return self.send(200, {"content": t, "code": 200}, headers=hdr)
            if m: return self.send(200, {"content": titles(), "code": 200}, headers=hdr)
            tidm = re.search(r"/(\d{9,10})$", rest)
            # SLOW_TITLE=<titleId>:<seconds>: that title's replies come late
            # (open it, go back, open another: the late reply must not land
            # on the other title's page).
            if tidm and os.environ.get("SLOW_TITLE", "").startswith(tidm.group(1) + ":"):
                time.sleep(float(os.environ["SLOW_TITLE"].split(":")[1]))
            if tidm:
                REQS[tidm.group(1)] = REQS.get(tidm.group(1), 0) + 1
                sys.stderr.write(f"REQ {tidm.group(1)} #{REQS[tidm.group(1)]} {rest}{'?' + u.query if u.query else ''}\n"); sys.stderr.flush()
            m = re.fullmatch(r"achievements/x360/(\d+)/title/(\d+)", rest)
            if m:
                tid = m.group(2)
                if tid == "1297287815": return self.send(200, bc_x360(tid), headers=hdr)
                if tid == "1297287339":
                    a = x360_earned("1297290392"); [x.update({"titleId": int(tid)}) for x in a["achievements"]]
                    return self.send(200, a, headers=hdr)
                if tid == "1112737749":
                    if q.get("maxItems"): return self.send(200, {"items": x360_earned(tid)["achievements"]}, headers=hdr)
                    return self.send(200, EMPTY, headers=hdr)
                if tid == "1480659000": return self.send(404, {"error": "Not Found", "message": "No achievements for this title"}, headers=hdr)
                return self.send(200, x360_earned(tid), headers=hdr)
            m = re.fullmatch(r"achievements/player/(\d+)/title/(\d+)", rest)
            if m:
                tid = m.group(2)
                if tid == "1297287815": return self.send(200, bc_all(tid), headers=hdr)
                if tid == "1297287339": return self.send(200, bc_all(tid)["content"]["titles"][0], headers=hdr)
                if tid in ("1480659000", "1480659001", "1112737749"): return self.send(500, {"error": "Internal Server Error", "message": "Upstream title achievements failed"}, headers=hdr)
                return self.send(200, x360_all_page(tid, q.get("continuationToken")), headers=hdr)
            m = re.fullmatch(r"achievements/player/(\d+)/(\d+)", rest)
            if m:
                if m.group(2) in X360: return self.send(200, EMPTY, headers=hdr)
                return self.send(200, ach_for(m.group(2)), headers=hdr)
            return self.send(404, {"error": "Not Found"})
        # Microsoft's catalog: hero art by Xbox title ID / legacy product ID.
        # Only Lantern Hollow's legacy ID has a product (OpenXbox's recorded
        # legacy lookup, its pictures served here).
        if p.startswith("/displaycatalog.mp.microsoft.com/v7.0/products/lookup"):
            sys.stderr.write(f"CATALOG {q.get('alternateId')} {q.get('value')}\n"); sys.stderr.flush()
            if (q.get("alternateId") == "LegacyXboxProductId" and q.get("value") == "66acd000-77fe-1000-9115-d8024d530a87") \
               or (q.get("alternateId") == "XboxTitleId" and q.get("value") in ("1730000001", "1730000002")):
                d = load("catalog_product_lookup_legacy.json")
                lp = d["Products"][0]["LocalizedProperties"][0]
                lp.update({"ProductTitle": "Night Signal X" if q.get("value") == "1730000001" else lp.get("ProductTitle"),
                           "ShortDescription": "Tune a lighthouse radio through a long night at sea: find every signal, decode what the fleet is saying and bring the boats home. A made-up game for the test harness.",
                           "DeveloperName": "Harbor Light Games", "PublisherName": "Fixture House"})
                # The Store's screenshots (the recorded product has none).
                lp["Images"] = [im for im in lp["Images"] if im.get("ImagePurpose") != "Screenshot"] + [
                    {"ImagePurpose": "Screenshot", "Width": 1920, "Height": 1080, "Uri": f"{BASE}/img/hero_shot{n}_{q.get('value')}.png"} for n in range(3)]
                for im in lp["Images"]:
                    if im["ImagePurpose"] == "Screenshot": continue
                    im["Uri"] = f"{BASE}/img/hero_cat_{im['ImagePurpose']}.png" if im.get("Width", 0) >= im.get("Height", 1) else f"{BASE}/img/s_cat_{im['ImagePurpose']}.png"
                # Each title its own product id ("Play with streaming", build 256).
                d["Products"][0]["ProductId"] = {"1730000001": "9NIGHTSIGNLX", "1730000002": "9SKYRALLY087"}.get(q.get("value"), d["Products"][0].get("ProductId"))
                return self.send(200, d)
            return self.send(200, {"BigIds": [], "HasMorePages": False, "Products": [], "TotalResultCount": 0})
        # Game Pass' list of every Xbox Cloud Gaming game (build 256): Night
        # Signal X is in it, Sky Rally 87 is not. FAKE_XBOX_NOCLOUD=1: neither;
        # FAKE_XBOX_CLOUDFAIL=1: 500.
        if p.startswith("/catalog.gamepass.com/sigls/v2"):
            sys.stderr.write(f"CLOUDLIST {q.get('id')}\n"); sys.stderr.flush()
            if os.environ.get("FAKE_XBOX_CLOUDFAIL"): return self.send(500, {"error": "list down"})
            ids = ["9NNX1VVR3KNQ", "9NBLGGH4X7H5"] + ([] if os.environ.get("FAKE_XBOX_NOCLOUD") else ["9NIGHTSIGNLX"])
            return self.send(200, [{"siglId": q.get("id"), "title": "Cloud", "description": "", "requiresShuffling": "False", "imageUrl": ""}] + [{"id": i} for i in ids])
        # Xbox Live direct (Microsoft path)
        auth = self.headers.get("Authorization", "")
        if not auth.startswith("XBL3.0 x=uhs-123;xsts-"): return self.send(401, b"", "text/plain")
        if p.startswith("/profile.xboxlive.com/"): return self.send(200, PROFILE)
        if p.startswith("/titlehub.xboxlive.com/"): return self.send(200, titles())
        if p.startswith("/achievements.xboxlive.com/"): return self.send(200, ach_for(q.get("titleId", "")))
        self.send(404, {"error": "not found"})

    def do_POST(self):
        p = urllib.parse.urlparse(self.path).path
        b = self.body()
        if p.endswith("/oauth2/v2.0/devicecode"):
            f = dict(urllib.parse.parse_qsl(b)); cid = f.get("client_id", "")
            scen = SCEN.get(cid[-1:]) if cid.startswith("00000000-0000-0000-0000-00000000000") else None
            if not scen:
                return self.send(400, {"error": "unauthorized_client", "error_description": "AADSTS700016: Application with identifier '" + cid + "' was not found in the directory 'Microsoft Accounts'. Trace ID: 0000\r\nTimestamp: 2026-11-10", "error_codes": [700016]})
            dc = f"dc-{scen}-{random.randint(1000, 9999)}"; POLLS[dc] = 0
            return self.send(200, {"user_code": "FXQ7KZPB", "device_code": dc, "verification_uri": "https://www.microsoft.com/link",
                                   "expires_in": 6 if scen == "expired" else 900, "interval": 1,
                                   "message": "To sign in, use a web browser to open the page https://www.microsoft.com/link and enter the code FXQ7KZPB to authenticate."})
        if p.endswith("/oauth2/v2.0/token"):
            f = dict(urllib.parse.parse_qsl(b))
            if f.get("grant_type") == "refresh_token":
                if f.get("refresh_token") == "r-good":
                    return self.send(200, {"token_type": "Bearer", "scope": "XboxLive.signin XboxLive.offline_access", "expires_in": 3600,
                                           "ext_expires_in": 3600, "access_token": "at-refreshed", "refresh_token": "r-good"})
                return self.send(400, {"error": "invalid_grant", "error_description": "AADSTS70000: The provided value for the 'refresh_token' is not valid."})
            dc = f.get("device_code", ""); scen = dc.split("-")[1] if dc.count("-") >= 2 else ""
            POLLS[dc] = POLLS.get(dc, 0) + 1
            if scen == "declined" and POLLS[dc] >= 2: return self.send(400, {"error": "authorization_declined", "error_description": "AADSTS70000: The user denied the request."})
            if scen == "expired" and POLLS[dc] >= 3: return self.send(400, {"error": "expired_token", "error_description": "AADSTS70019: Verification code expired."})
            if scen in ("ok", "noprofile") and POLLS[dc] >= 3:
                return self.send(200, {"token_type": "Bearer", "scope": "XboxLive.signin XboxLive.offline_access", "expires_in": 3600,
                                       "ext_expires_in": 3600, "access_token": "at-" + scen, "refresh_token": "r-good"})
            return self.send(400, {"error": "authorization_pending", "error_description": "AADSTS70016: OAuth 2.0 device flow error. Authorization is pending."})
        if p.endswith("/user/authenticate"):
            j = json.loads(b or "{}"); t = j.get("Properties", {}).get("RpsTicket", "")
            if not t.startswith("d=at-"): return self.send(400, b"", "text/plain")
            return self.send(200, {"IssueInstant": iso(NOW), "NotAfter": iso(time.time() + 14 * 86400), "Token": "ut-" + t[5:],
                                   "DisplayClaims": {"xui": [{"uhs": "uhs-123"}]}})
        if p.endswith("/xsts/authorize"):
            j = json.loads(b or "{}"); ut = (j.get("Properties", {}).get("UserTokens") or [""])[0]
            if ut == "ut-noprofile":
                return self.send(401, {"Identity": "0", "XErr": 2148916233, "Message": "", "Redirect": "https://start.ui.xboxlive.com/CreateAccount"})
            return self.send(200, {"IssueInstant": iso(NOW), "NotAfter": iso(time.time() + 16 * 3600), "Token": "xsts-" + ut,
                                   "DisplayClaims": {"xui": [{"gtg": "PixelPilgrim", "xid": XUID, "uhs": "uhs-123", "agg": "Adult", "usr": "", "utr": "", "prv": ""}]}})
        self.send(404, {"error": "not found"})

    _img = {}
    def img(self, p):
        if p not in H._img:
            from PIL import Image, ImageDraw
            rr = random.Random(p)
            # Sizes as the real ones: hero art 1920x1080, achievement art
            # (images-eds) 1280x720, 360 tiles 64x64, box art 1080x1080.
            # Fine lines and text, so a picture decoded too small shows it.
            w, h = ((1920, 1080) if "hero" in p else (64, 64) if "image-ssl" in p
                    else (1280, 720) if p.startswith("/img/a") or "ns_ach" in p else (1080, 1080))
            im = Image.new("RGB", (w, h), (rr.randint(20, 200), rr.randint(20, 200), rr.randint(20, 200))); d = ImageDraw.Draw(im)
            for _ in range(6):
                x, y, s = rr.randint(0, w), rr.randint(0, h), rr.randint(min(w, h) // 6, min(w, h) // 2)
                d.ellipse((x - s, y - s, x + s, y + s), fill=(rr.randint(0, 255), rr.randint(0, 255), rr.randint(0, 255)))
            step = max(4, w // 160)
            for gx in range(0, w, step): d.line((gx, 0, gx, h), fill=(255, 255, 255), width=1) if (gx // step) % 4 == 0 else None
            try:
                from PIL import ImageFont
                f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", max(10, h // 9))
            except Exception:
                f = None
            d.text((w // 20, h // 20), f"{w}x{h}", fill=(255, 255, 255), font=f, stroke_width=max(1, h // 200), stroke_fill=(0, 0, 0))
            b = io.BytesIO(); im.save(b, "PNG"); H._img[p] = b.getvalue()
        self.send(200, H._img[p], "image/png")

print(f"fake Xbox on {PORT}", flush=True)
ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
