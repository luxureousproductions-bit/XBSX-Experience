#!/bin/bash
# Copy the repo's theme (every git-tracked file but tools/ and extras/) into the
# harness theme folder, then apply the harness-only instrumentation:
#   - Frame counter always on, logging "[perf] hh:mm:ss fps N worst MS tiles ..."
#     every second (a still screen too: Pegasus redraws continuously under Xvfb)
#   - grid tiles counted (created / destroyed) through probe.js
# Run after every edit, before any harness run. Never commit the patched copy.
. "$(dirname "$0")/env.sh"
mkdir -p "$H"
cd "$REPO" && git ls-files | grep -vE '^(tools|extras)/' | while read -r f; do
    mkdir -p "$H/$(dirname "$f")"; cp "$f" "$H/$f"
done
printf '.pragma library\nvar created = 0, destroyed = 0, loads = 0;\n' > "$H/Global/probe.js"
python3 - "$H" <<'PY'
import sys
H=sys.argv[1]
def patch(rel, pairs, optional=False):
    p=f"{H}/{rel}"; s=open(p).read()
    for old,new in pairs:
        if old not in s:
            if optional: return     # older builds (compare.sh) predate this line
            sys.exit(f"harness patch no longer applies: {rel}: {old[:60]!r}")
        s=s.replace(old,new,1)
    open(p,'w').write(s)
patch("theme.qml", [('        return (settingsStore.get("Frame counter", "No")) === "Yes";',
                     '        return true; // TEST HARNESS')])
patch("Global/FrameCounter.qml", [
    ('import QtQuick.Window 2.15', 'import QtQuick.Window 2.15\nimport "probe.js" as Probe'),
    ('if (dt < 250 && dt > counter.worstMs)', 'if (dt > counter.worstMs)'),
    ('''            if (!counter.idle)
                console.log("[perf]", Qt.formatTime(new Date(), "hh:mm:ss"), "fps", counter.frames, "worst", Math.round(counter.worstMs), "hz", Math.round(1000 / counter.frameMs));''',
     '''            console.log('[perf]', Qt.formatTime(new Date(), 'hh:mm:ss'), 'fps', counter.frames, 'worst', Math.round(counter.worstMs), 'tiles', Probe.created, Probe.destroyed, 'alive', Probe.created-Probe.destroyed, 'arms', Probe.loads);''')])
# RetroAchievements: the fake API (fake_ra.py) instead of retroachievements.org.
patch("RetroAchievements/CheevosData.qml", [
    ('readonly property string apiBase: "https://retroachievements.org/API/API_"',
     'readonly property string apiBase: "http://127.0.0.1:8765/API/API_" // TEST HARNESS')], optional=True)
import glob, os
# Steam: the fake Web API (fake_steam.py, port 8766) and its images.
patch("RetroAchievements/SteamData.qml", [
    ('readonly property string apiBase: "https://api.steampowered.com/"',
     'readonly property string apiBase: "http://127.0.0.1:8766/" // TEST HARNESS'),
    ('readonly property string storeApi: "https://store.steampowered.com/api/"',
     'readonly property string storeApi: "http://127.0.0.1:8766/storeapi/" // TEST HARNESS'),
    ('readonly property string mediaBase: "https://media.steampowered.com/steamcommunity/public/images/apps/"',
     'readonly property string mediaBase: "http://127.0.0.1:8766/media/apps/" // TEST HARNESS')], optional=True)
# Discord: the harness copy also accepts the fake webhook's address (fake_discord.py, port 8769).
patch("RetroAchievements/DiscordData.qml", [
    ('readonly property bool configured: /^https:',
     'readonly property bool configured: /^http:\\/\\/127\\.0\\.0\\.1:8769\\/api\\/webhooks\\//.test(url) || /^https:'),
    # ... and reads server widgets from it.
    ('readonly property string widgetBase: "https://discord.com/api/guilds/"',
     'readonly property string widgetBase: "http://127.0.0.1:8769/api/guilds/" // TEST HARNESS')], optional=True)
# Twitch: the fake sign-in and Helix (fake_twitch.py, port 8768).
patch("RetroAchievements/TwitchData.qml", [
    ('readonly property string idBase: "https://id.twitch.tv/oauth2/"',
     'readonly property string idBase: "http://127.0.0.1:8768/oauth2/" // TEST HARNESS'),
    ('readonly property string apiBase: "https://api.twitch.tv/helix/"',
     'readonly property string apiBase: "http://127.0.0.1:8768/helix/" // TEST HARNESS')], optional=True)
for f in glob.glob(f"{H}/RetroAchievements/*.qml"):
    t = open(f).read()
    if "https://cdn.cloudflare.steamstatic.com/steam/apps/" in t:
        open(f, "w").write(t.replace("https://cdn.cloudflare.steamstatic.com/steam/apps/", "http://127.0.0.1:8766/media/store/"))
# Xbox: OpenXBL and the Microsoft/Xbox Live hosts -> fake_xbox.py (port 8767).
f = f"{H}/RetroAchievements/XboxData.qml"
if os.path.exists(f):
    t = open(f).read()
    t = t.replace('["https://xbl.io/api/v2/", "https://api.xbl.io/v2/"]', '["http://127.0.0.1:8767/xbl/api/v2/", "http://127.0.0.1:8767/apixbl/v2/"] // TEST HARNESS')
    t = t.replace("https://image-ssl.xboxlive.com/", "http://127.0.0.1:8767/img/image-ssl/")
    for host in ["login.microsoftonline.com", "user.auth.xboxlive.com", "xsts.auth.xboxlive.com", "profile.xboxlive.com", "titlehub.xboxlive.com", "achievements.xboxlive.com", "displaycatalog.mp.microsoft.com", "catalog.gamepass.com"]:
        t = t.replace("https://" + host + "/", "http://127.0.0.1:8767/" + host + "/")
    open(f, "w").write(t)
# RA images: the fake server's /media/ instead of media.retroachievements.org.
import glob, os
for f in glob.glob(f"{H}/RetroAchievements/*.qml") + [f"{H}/theme.qml", f"{H}/GameDetails/GameView.qml"]:   # (the card's recent unlocks, build 293)
    t = open(f).read()
    if "https://media.retroachievements.org" in t:
        open(f, "w").write(t.replace("https://media.retroachievements.org", "http://127.0.0.1:8765/media"))
patch("Global/DynamicGridItem.qml", [
    ('import QtQuick 2.15', 'import QtQuick 2.15\nimport "probe.js" as Probe'),
    ('    Component.onCompleted: takeGame()', '    Component.onCompleted: { takeGame(); Probe.created++; }\n    Component.onDestruction: Probe.destroyed++')])
# Start (Qt.Key_Menu, 1048587) can't be sent by xkeys: the M key stands in.
import re
import glob
for f in glob.glob(f"{H}/**/*.qml", recursive=True):
    t = open(f).read()
    if "1048587" not in t: continue
    t = t.replace("event.key === 1048587", "(event.key === 1048587 || event.key === Qt.Key_M /* TEST HARNESS */)")
    t = t.replace("event.key === quickMenuKey", "(event.key === quickMenuKey || event.key === Qt.Key_M /* TEST HARNESS */)")
    open(f, "w").write(t)
# Focus frame: logs its screen rect (the art it rings) whenever it's laid
# out, for glowcheck.py. "[glow] <ms> x y w h".
patch("Global/FocusFrame.qml", [
    ('    readonly property bool failed: status === ShaderEffect.Error && log.length > 0',
     '''    function glowLog() { var p = mapToItem(null, m, m); console.log("[glow]", Date.now(), Math.round(p.x), Math.round(p.y), Math.round(width - 2 * m), Math.round(height - 2 * m)); } // TEST HARNESS
    Timer { interval: 120; running: true; repeat: true; onTriggered: glowLog() } // TEST HARNESS: logs the settled scene rect
    Component.onDestruction: console.log("[glow] gone")
    readonly property bool failed: status === ShaderEffect.Error && log.length > 0''')])
PY
[ $? -eq 0 ] || exit 1
echo "synced to $H"
