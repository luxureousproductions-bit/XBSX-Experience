#!/usr/bin/env python3
"""Fake Discord webhook for the harness: POST /api/webhooks/<id>/<token>.

  /api/webhooks/123/tokenABC   204 (no body), as Discord answers a post
  FAKE_DISCORD_429=1           the first post gets 429 {"retry_after": 1.5},
                               then 204: the theme must wait and send it again
  any other id/token           404 {"message": "Unknown Webhook", "code": 10015}

Every post's JSON body is written to stderr with the time, so a run's log
shows what was posted, how many posts, and how far apart.

Server widgets (build 254), GET /api/guilds/<id>/widget.json, as Discord's
public widget answers (Cache-Control: public, max-age=300):

  111   "Retro Corner": 6 online, two voice channels (one member carries a
        channel_id for the first), an invite link, games on some, idle / dnd
  222   "The Big Server": presence_count 13755 with 100 members listed (ids
        "0".."99", no channel_id, as a live answer), instant_invite null
  333   403 {"message": "Widget Disabled", "code": 50004}
  444   "Quiet Place": nobody online, no channels
  555   500
  666   429 {"retry_after": 1.5} the first time, then "After The Wait"
  other 404 {"message": "Unknown Guild", "code": 10004}
  FAKE_DISCORD_WIDGETFAIL=<n>   from the nth widget request on, every one is 500
                                (and no answer says it may be kept)
Each widget request is written to stderr with the time.

    python3 tools/harness/fake_discord.py [port]      # default 8769
sync.sh lets the harness copy of DiscordData.qml accept this address.
Settings json: {"Discord webhook":"http://127.0.0.1:8769/api/webhooks/123/tokenABC"}
"""
import json, os, sys, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8769
STATE = {"n": 0}

PIC = "http://127.0.0.1:8767/image?url=pic"          # (fake_xbox.py's pictures; one address below answers nothing)
def member(i, name, status="online", game=None, channel=None, pic=True):
    m = {"id": str(i), "username": name, "discriminator": "0000", "avatar": None, "status": status,
         "avatar_url": f"{PIC}d{i}&w=64&h=64" if pic else "http://127.0.0.1:1/none.png"}
    if game: m["game"] = {"name": game}
    if channel: m["channel_id"] = channel
    return m
WIDGETS = {
    "111": {"id": "111", "name": "Retro Corner", "instant_invite": "https://discord.com/invite/retrocorner",
            "channels": [{"id": "9002", "name": "Lounge", "position": 1}, {"id": "9001", "name": "Game night", "position": 0}],
            "members": [member(0, "Marrowind", game="Sky Rally 87", channel="9001"), member(1, "TallGhost", "idle"),
                        member(2, "DanaK", "dnd", game="Night Signal X"), member(3, "OldBean", pic=False),
                        member(4, "Lindqvist", channel="9001"), member(5, "\u30c6\u30b9\u30c8", "idle")],
            "presence_count": 6},
    "222": {"id": "222", "name": "The Big Server", "instant_invite": None, "channels": [{"id": "9101", "name": "General voice", "position": 0}],
            "members": [member(i, f"member_{i:03d}", ["online", "idle", "dnd"][i % 3], game="Forza Horizon 9" if i % 7 == 0 else None) for i in range(100)],
            "presence_count": 13755},
    "444": {"id": "444", "name": "Quiet Place", "instant_invite": None, "channels": [], "members": [], "presence_count": 0},
    "666": {"id": "666", "name": "After The Wait", "instant_invite": None, "channels": [], "members": [member(0, "Patient")], "presence_count": 1},
}
WSTATE = {"n": 0, "666": 0}

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def out(self, code, obj, headers=None):
        b = json.dumps(obj).encode()
        self.send_response(code); self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(b)))
        for k, v in (headers or {}).items(): self.send_header(k, v)
        self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        parts = self.path.split("?")[0].strip("/").split("/")
        if len(parts) == 4 and parts[:2] == ["api", "guilds"] and parts[3] == "widget.json":
            gid = parts[2]; WSTATE["n"] += 1
            if len(gid) == 4 and gid[:3] in WIDGETS: gid = gid[:3]       # (1110, 1111, ...: 111 again under an id nothing has kept an answer for)
            fail = int(os.environ.get("FAKE_DISCORD_WIDGETFAIL", "0") or 0)
            if fail and WSTATE["n"] >= fail: code, obj = 500, {"message": "500: Internal Server Error", "code": 0}
            elif gid == "333": code, obj = 403, {"message": "Widget Disabled", "code": 50004}
            elif gid == "555": code, obj = 500, {"message": "500: Internal Server Error", "code": 0}
            elif gid == "666" and WSTATE["666"] == 0: WSTATE["666"] = 1; code, obj = 429, {"message": "You are being rate limited.", "retry_after": 1.5, "global": False}
            elif gid in WIDGETS: code, obj = 200, WIDGETS[gid]
            else: code, obj = 404, {"message": "Unknown Guild", "code": 10004}
            sys.stderr.write(f"{time.time():.1f} GET widget {gid} -> {code}\n"); sys.stderr.flush()
            # (with FAKE_DISCORD_WIDGETFAIL the answer isn't cacheable, so the next read reaches here and fails)
            return self.out(code, obj, {"Cache-Control": "public, max-age=300"} if code == 200 and not fail else None)
        self.out(404, {"message": "404: Not Found", "code": 0})
    def do_POST(self):
        n = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(n).decode("utf-8", "replace")
        ok = self.path.split("?")[0] == "/api/webhooks/123/tokenABC"
        STATE["n"] += 1
        limited = ok and os.environ.get("FAKE_DISCORD_429") and STATE["n"] == 1
        code = 429 if limited else 204 if ok else 404
        sys.stderr.write(f"{time.time():.1f} POST -> {code} {body}\n"); sys.stderr.flush()
        out = json.dumps({"message": "You are being rate limited.", "retry_after": 1.5, "global": False}).encode() if limited else \
              b"" if ok else json.dumps({"message": "Unknown Webhook", "code": 10015}).encode()
        self.send_response(code); self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(out)))
        self.end_headers(); self.wfile.write(out)

ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
