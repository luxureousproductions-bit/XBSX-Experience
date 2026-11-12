#!/usr/bin/env python3
"""Fake Twitch for the harness (cloud sessions can't reach twitch.tv): the
Device Code Grant on /oauth2 and the four Helix calls the theme makes.

  client id  GOODCLIENT = "harnessclient0123456789abcdef"; any other gets 400
             "invalid client" from /oauth2/device.
  sign-in    /oauth2/device gives the code WXYZ-1234; /oauth2/token answers
             400 authorization_pending twice, then a token (FAKE_TWITCH_DENY=1:
             never). A refresh_token grant gives a new token.
  helix      users, streams/followed (three live channels, one of them in
             "Sky Rally 87"), games?name= (known: Sky Rally 87, Night Signal),
             streams?game_id= (four streams). A stale token ("old") gets 401.

    python3 tools/harness/fake_twitch.py [port]      # default 8768
sync.sh points TwitchData.qml here. Thumbnails come from the fake Steam
server's picture maker (port 8766).
"""
import json, os, sys, urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8768
GOODCLIENT = "harnessclient0123456789abcdef"
PIC = "http://127.0.0.1:8766/media/store/twitch_%s_{width}x{height}.jpg"
GAMES = {"sky rally 87": "509001", "night signal": "509002"}
POLLS = {"n": 0}

def stream(login, name, gid, gname, title, viewers):
    return {"id": "4" + gid + str(viewers), "user_id": "9" + str(abs(hash(login)) % 100000), "user_login": login, "user_name": name,
            "game_id": gid, "game_name": gname, "type": "live", "title": title, "viewer_count": viewers,
            "started_at": "2026-11-11T18:00:00Z", "language": "en", "thumbnail_url": PIC % login, "tag_ids": [], "tags": ["English"], "is_mature": False}

FOLLOWED = [stream("rallyqueen", "RallyQueen", "509001", "Sky Rally 87", "Road to every gold medal", 1840),
            stream("cozy_harbor", "cozy_harbor", "509650", "Just Chatting", "Morning coffee and chat", 312),
            stream("speedrun_sam", "Speedrun_Sam", "27471", "Minecraft", "Any% practice", 95)]
BYGAME = {"509001": [stream("bigdrift", "BigDrift", "509001", "Sky Rally 87", "Viewer races!", 5210), FOLLOWED[0],
                     stream("lowgear", "lowgear", "509001", "Sky Rally 87", "First playthrough, no spoilers", 44),
                     stream("apex_ana", "Apex_Ana", "509001", "Sky Rally 87", "Time trials", 12)],
          "509002": []}

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def send(self, code, body):
        b = json.dumps(body).encode()
        self.send_response(code); self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(b)))
        self.end_headers(); self.wfile.write(b)
    def do_POST(self):
        n = int(self.headers.get("Content-Length") or 0)
        f = dict(urllib.parse.parse_qsl(self.rfile.read(n).decode()))
        p = urllib.parse.urlparse(self.path).path
        if f.get("client_id") != GOODCLIENT: return self.send(400, {"status": 400, "message": "invalid client"})
        if p == "/oauth2/device":
            POLLS["n"] = 0
            return self.send(200, {"device_code": "dev-0123456789", "expires_in": 1800, "interval": 1, "user_code": "WXYZ-1234",
                                   "verification_uri": "https://www.twitch.tv/activate?public=true&device-code=WXYZ-1234"})
        if p == "/oauth2/token":
            if f.get("grant_type") == "refresh_token":
                if f.get("refresh_token") != "refresh-1": return self.send(400, {"status": 400, "message": "Invalid refresh token"})
                return self.send(200, {"access_token": "good-2", "refresh_token": "refresh-1", "expires_in": 14400, "scope": ["user:read:follows"], "token_type": "bearer"})
            POLLS["n"] += 1
            if POLLS["n"] < 3 or os.environ.get("FAKE_TWITCH_DENY"): return self.send(400, {"status": 400, "message": "authorization_pending"})
            return self.send(200, {"access_token": "good-1", "refresh_token": "refresh-1", "expires_in": 14400, "scope": ["user:read:follows"], "token_type": "bearer"})
        self.send(404, {"status": 404, "message": "not found"})
    def do_GET(self):
        u = urllib.parse.urlparse(self.path); q = dict(urllib.parse.parse_qsl(u.query)); p = u.path
        if self.headers.get("Client-Id") != GOODCLIENT or self.headers.get("Authorization") not in ("Bearer good-1", "Bearer good-2"):
            return self.send(401, {"error": "Unauthorized", "status": 401, "message": "Invalid OAuth token"})
        if p == "/helix/users":
            return self.send(200, {"data": [{"id": "141981764", "login": "estebanzo", "display_name": "Estebanzo", "type": "", "broadcaster_type": "",
                                             "description": "", "profile_image_url": "", "offline_image_url": "", "created_at": "2016-12-14T20:32:28Z"}]})
        if p == "/helix/streams/followed":
            if q.get("user_id") != "141981764": return self.send(400, {"error": "Bad Request", "status": 400, "message": "user_id must match the token"})
            return self.send(200, {"data": FOLLOWED, "pagination": {}})
        if p == "/helix/games":
            gid = GAMES.get(q.get("name", "").lower())
            return self.send(200, {"data": [{"id": gid, "name": q.get("name"), "box_art_url": "", "igdb_id": ""}] if gid else []})
        if p == "/helix/streams":
            return self.send(200, {"data": BYGAME.get(q.get("game_id", ""), []), "pagination": {}})
        self.send(404, {"error": "Not Found", "status": 404, "message": ""})

ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
