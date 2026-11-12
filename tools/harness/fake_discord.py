#!/usr/bin/env python3
"""Fake Discord webhook for the harness: POST /api/webhooks/<id>/<token>.

  /api/webhooks/123/tokenABC   204 (no body), as Discord answers a post
  FAKE_DISCORD_429=1           the first post gets 429 {"retry_after": 1.5},
                               then 204: the theme must wait and send it again
  any other id/token           404 {"message": "Unknown Webhook", "code": 10015}

Every post's JSON body is written to stderr with the time, so a run's log
shows what was posted, how many posts, and how far apart.

    python3 tools/harness/fake_discord.py [port]      # default 8769
sync.sh lets the harness copy of DiscordData.qml accept this address.
Settings json: {"Discord webhook":"http://127.0.0.1:8769/api/webhooks/123/tokenABC"}
"""
import json, os, sys, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8769
STATE = {"n": 0}

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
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
