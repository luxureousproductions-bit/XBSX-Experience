#!/usr/bin/env python3
"""Seeds Pegasus' play history for the harness (config/stats.db, as Pegasus keeps it in portable mode):
a few dozen plays over the last month across systems, newest first, so
Home's Jump back in, Play history and the hero have something to show.
Usage: playtime.py <pgrun dir> [count]
"""
import os, random, sqlite3, sys, time, glob
pg = sys.argv[1]; n = int(sys.argv[2]) if len(sys.argv) > 2 else 40
lib = os.path.join(os.path.dirname(pg.rstrip("/")), "testenv", "lib")
paths = []
for sysdir in sorted(glob.glob(os.path.join(lib, "*"))):
    roms = sorted(glob.glob(os.path.join(sysdir, "g0*.rom")))[:6]
    paths += roms
random.seed(7); random.shuffle(paths); paths = paths[:n]
db = os.path.join(pg, "config", "stats.db")
if os.path.exists(db): os.remove(db)
c = sqlite3.connect(db)
c.executescript("""
CREATE TABLE paths(id INTEGER PRIMARY KEY, path TEXT UNIQUE NOT NULL);
CREATE TABLE plays(id INTEGER PRIMARY KEY, path_id INTEGER NOT NULL, start_time INTEGER NOT NULL, duration INTEGER NOT NULL,
  FOREIGN KEY(path_id) REFERENCES paths(id));
""")
now = int(time.time())
for i, p in enumerate(paths):
    c.execute("INSERT INTO paths(path) VALUES (?)", (p,))
    pid = c.execute("SELECT id FROM paths WHERE path=?", (p,)).fetchone()[0]
    # spread: a couple today, some this week, the rest over the month
    ago = [600, 7200][i] if i < 2 else (86400 * (1 + i // 3) if i < 20 else 86400 * (8 + i))
    for k in range(1 + i % 3):
        c.execute("INSERT INTO plays(path_id, start_time, duration) VALUES (?,?,?)", (pid, now - ago - k * 3600, 900 + 60 * k))
c.commit(); c.close()
print("seeded", len(paths), "games in", db)
