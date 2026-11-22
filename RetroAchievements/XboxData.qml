// XBSX-Experience – XboxData.qml
// Your Xbox profile and achievements, beside RetroAchievements and Steam,
// read with XMLHttpRequest and kept in api.memory, so it works on stock
// Pegasus. Two ways in (Settings › Account › Xbox › Xbox sign-in):
//
// OpenXBL (default): an API key from xbl.io (free: 150 requests an hour),
// sent as X-Authorization. /v2/account (you), /v2/achievements/player/<xuid>
// (title history with achievement progress) and
// /v2/achievements/player/<xuid>/<titleId> (one title). Kept well under
// the limit: the profile is read at most every 10 minutes, the titles every
// 15, a title's achievements only when it's opened and played since it was
// last read. A 429 says when to try again and the cached data stays.
//
// Microsoft (advanced; needs your own Azure app):
// Sign-in (Settings › Account › Xbox), with your own Azure app's client ID
// ("Personal Microsoft accounts only", "Allow public client flows" on):
//   1. /consumers/oauth2/v2.0/devicecode: a code to enter at
//      microsoft.com/link (the theme also draws that link as a QR code).
//   2. /consumers/oauth2/v2.0/token, polled every `interval` seconds
//      (authorization_pending; slow_down adds 5 s) until you approve: an
//      access token and a refresh token.
//   3. user.auth.xboxlive.com: the access token ("d=…") for an Xbox user
//      token and your user hash (uhs).
//   4. xsts.auth.xboxlive.com (relying party http://xboxlive.com): the XSTS
//      token, your XUID and gamertag. XErr codes become plain messages.
// Kept: the refresh token and the XSTS token with its expiry. On launch, or
// when the XSTS token runs out, steps 3-4 run again from a refreshed access
// token, silently. Sign out forgets all of it.
//
// Data (Authorization: XBL3.0 x=<uhs>;<xsts>):
//   profile   profile.xboxlive.com, contract 3: gamertag, gamerpic, gamerscore
//   titles    titlehub.xboxlive.com titlehistory with achievement + image
//             decorations, contract 2; at most every 15 minutes
//   one game  achievements.xboxlive.com: contract 2 for Xbox One and later,
//             contract 1 (titleachievements) for Xbox 360 titles; into the
//             model the RA Progress page reads, with Source "xbox"
// One request at a time. Logged as "[xbox] <method> <call> -> <status>";
// tokens never appear in the log.

import QtQuick 2.15
import "streamplan.js" as StreamPlan
import "xboxImg.js" as XI
import "../buildinfo.js" as BuildInfo

Item {
id: xbox

    // ── Where things live (the harness points these at its fake server) ──
    readonly property string loginBase:    "https://login.microsoftonline.com/consumers/oauth2/v2.0/"
    readonly property string userAuthUrl:  "https://user.auth.xboxlive.com/user/authenticate"
    readonly property string xstsUrl:      "https://xsts.auth.xboxlive.com/xsts/authorize"
    readonly property string profileBase:  "https://profile.xboxlive.com/"
    readonly property string titlehubBase: "https://titlehub.xboxlive.com/"
    readonly property string achBase:      "https://achievements.xboxlive.com/"
    // Microsoft's product catalog (no sign-in, not counted by OpenXBL): hero
    // art for titles whose history entry has none.
    readonly property string catalogBase:  "https://displaycatalog.mp.microsoft.com/"
    readonly property string scope: "XboxLive.signin offline_access"
    // OpenXBL: the API's address. xbl.io/api/v2 is the long-standing one,
    // api.xbl.io/v2 the one its current guide shows; whichever answers is kept.
    readonly property var openxblBases: ["https://xbl.io/api/v2/", "https://api.xbl.io/v2/"]
    property string openxblBase: openxblBases[0]

    // ── Which way in ─────────────────────────────────────────────────────
    property string method: "OpenXBL"            // "OpenXBL" | "Microsoft"
    readonly property bool useOpenxbl: method !== "Microsoft"
    property string openxblKey: ""
    property real limitUntil: 0                  // OpenXBL 429: no requests until then
    property string limitNote: ""
    // The sign-in method follows Settings at once.
    readonly property string _methodSetting: { var e = settingsEpoch; return String(settingsStore.get("Xbox sign-in", "OpenXBL")); }
    on_MethodSettingChanged: reload()

    // ── Settings and the stored sign-in ──────────────────────────────────
    property string clientId: ""
    readonly property bool clientIdOk: /^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/.test(clientId)
    // { refresh, xsts, xstsExp (ms), uhs, xuid, gtg, client }
    property var auth: ({})
    readonly property bool signedIn: useOpenxbl ? (openxblKey !== "" && !!auth.xuid) : (!!auth.refresh && !!auth.xuid)
    // Set up enough to try: a key (OpenXBL), or a sign-in (Microsoft).
    readonly property bool configured: useOpenxbl ? openxblKey !== "" : signedIn

    // ── You ──────────────────────────────────────────────────────────────
    property string gamertag: ""
    property string gamerpic: ""
    property int gamerscore: -1
    property string realName: ""

    // ── Sign-in in progress ──────────────────────────────────────────────
    // signState: "" idle, "starting", "code" (waiting for you), "finishing"
    // (Xbox Live steps), "ok", "fail". signText says what.
    property string signState: ""
    property string signText: ""
    property string userCode: ""
    property string verifyUri: ""
    property real expiresAt: 0
    property int secondsLeft: 0
    property int pollSec: 5
    property string _deviceCode: ""

    // ── Test connection (as Steam's) ─────────────────────────────────────
    property string testState: ""
    property string testText: ""
    property string testDetail: ""

    // ── Social: friends, what they're doing, the activity feed, stats ─────
    // OpenXBL only. Build 210's probe on a device showed these routes answer
    // on the free plan, each reply inside { content, code }:
    //   friends                       Xbox's peoplehub: people[] with
    //                                 gamertag, displayPicRaw, gamerScore,
    //                                 presenceState, presenceText,
    //                                 presenceDetails[] (so who's in what
    //                                 comes with the list: no request each)
    //   activity/feed                 activityItems[]: achievements,
    //                                 screenshots, clips, posts
    //   achievements/stats/<titleId>  groups[] "Hero" > statlistscollection[]
    //                                 > stats[] (name, value)
    // Budget (150 requests an hour, shared with everything else): friends
    // and the feed at most every five minutes each, only while Social or a
    // game's page asks; a title's stats once a day. Field names are read
    // tolerantly (several spellings); the first person's and the first three
    // items' keys are logged once so the reading can be corrected.
    //   friends:  [{ id, name, avatar, gs, online, playing, game, titleId, text, fav }]
    //   activity: [{ source: "xbox", user, avatar, ms, kind, title, text, game, titleId, pic }]
    // The friends list (a device: 32 KB) and the activity feed (196 KB) are
    // read into these two lists and never saved: nothing of them goes to
    // api.memory.
    readonly property bool socialOn: useOpenxbl && configured
    property var friends: []
    property int friendsState: 0          // 0 not asked, 1 loading, 2 loaded, 3 failed
    property string friendsNote: ""
    property real friendsAt: 0
    property var activity: []
    property int activityState: 0
    property real activityAt: 0
    property bool _loggedPeople: false
    property bool _loggedActivity: false
    readonly property int socialMs: 5 * 60 * 1000
    function inner(j) { var c = j ? (j.content !== undefined ? j.content : j.Content) : null; return c && typeof c === "object" ? c : (j || {}); }
    // The first of these fields that holds text or a number (never an object:
    // a device's activity items have authorInfo, an object, where a name was expected).
    function pick(o) {
        if (!o) return "";
        for (var i = 1; i < arguments.length; i++) { var v = o[arguments[i]]; if ((typeof v === "string" && v !== "") || typeof v === "number") return v; }
        return "";
    }
    property bool _loggedAuthor: false
    property bool _loggedHistory: false
    // Counts for Welcome (peoplehub's isFollowedByCaller: you follow them;
    // isFollowingCaller: they follow you).
    readonly property int friendsMutual: { var n = 0; for (var i = 0; i < friends.length; i++) if (friends[i].mutual) n++; return n; }
    readonly property int friendsFollowing: { var n = 0; for (var i = 0; i < friends.length; i++) if (friends[i].iFollow) n++; return n; }
    readonly property int friendsFollowers: { var n = 0; for (var i = 0; i < friends.length; i++) if (friends[i].followsMe) n++; return n; }
    function friendById(xuid) { for (var i = 0; i < friends.length; i++) if (friends[i].id === String(xuid)) return friends[i]; return null; }
    // Activity items whose author wasn't in the item: by userXuid from the
    // friends list (or you), once that's here.
    function fillAuthors() {
        var a = activity, changed = false;
        for (var i = 0; i < a.length; i++) {
            if (a[i].user !== "" && a[i].avatar !== "") continue;
            var f = a[i].xuid === String(auth.xuid) ? { name: gamertag, avatar: gamerpic } : friendById(a[i].xuid);
            if (!f) continue;
            if (a[i].user === "" && f.name) { a[i].user = f.name; changed = true; }
            if (a[i].avatar === "" && f.avatar) { a[i].avatar = f.avatar; changed = true; }
        }
        if (changed) activity = a.slice(0);
    }
    function loadFriends(force) {
        reload();
        if (!socialOn || friendsState === 1) return;
        if (friendsState === 2 && Date.now() - friendsAt < (force ? 30 * 1000 : socialMs)) return;
        if (!auth.xuid) { loadProfile(function(ok) { if (ok) xbox.loadFriends(force); }); return; }
        friendsState = 1;
        oget("friends", "friends", function(s, j, t) {
            var c = inner(j), l = c.people || c.People;
            if (s !== 200 || !l || l.length === undefined) { friendsState = 3; friendsNote = s === 429 ? t : xblText(s, j, 6); return; }
            var out = [];
            for (var i = 0; i < l.length; i++) {
                var p = lowerKeys(l[i]);
                if (!_loggedPeople) { _loggedPeople = true; console.log("[xbox] people[0] keys: " + Object.keys(l[i]).join(",")); }
                // seen: every game in their presence, in it now or last seen in it
                // (a device's list: 14 of 19 friends have these; it costs nothing).
                var det = p.presenceDetails || [], game = "", tid = "", tids = [], seen = [];
                for (var k = 0; k < det.length; k++) {
                    var d = lowerKeys(det[k]);
                    if (d.isGame && d.titleId) seen.push({ titleId: String(d.titleId), text: String(d.presenceText || ""), now: String(d.state) === "Active" });
                    if (String(d.state) !== "Active") continue;
                    if (d.titleId) tids.push(String(d.titleId));
                    if (d.isGame && (game === "" || d.isPrimary)) { game = String(d.presenceText || ""); tid = String(d.titleId || ""); }
                }
                var online = String(p.presenceState || "").toLowerCase() === "online";
                // presenceTitleIds: every title they're in now (a list of ids, or of { titleId }).
                var pt = p.presenceTitleIds || [];
                if (online) for (var q = 0; q < pt.length; q++) { var one = typeof pt[q] === "object" && pt[q] ? String(pt[q].titleId || pt[q].TitleId || "") : String(pt[q]); if (one !== "" && tids.indexOf(one) < 0) tids.push(one); }
                var both = p.isFollowedByCaller === undefined && p.isFollowingCaller === undefined;
                // For a friend's profile (build 255), when the list carries them:
                // their colour, real name, reputation and, in "detail", bio,
                // location and how many follow / are followed. hasDetail says
                // whether "detail" came filled (then nothing more is asked).
                var dt = p.detail && typeof p.detail === "object" ? lowerKeys(p.detail) : null;
                var pc = p.preferredColor && typeof p.preferredColor === "object" ? lowerKeys(p.preferredColor) : null;
                if (!_loggedProfile) { _loggedProfile = true; console.log("[xbox] people[0] for profiles: detail " + (dt ? Object.keys(p.detail).join(",") : "empty") + "; preferredColor " + (pc ? JSON.stringify(p.preferredColor) : "empty") + "; realName " + (p.realName ? "filled" : "empty") + "; xboxOneRep " + (p.xboxOneRep || "empty")); }
                var extra = { real: String(p.realName || ""), rep: String(p.xboxOneRep || ""), color: hexColor(pc ? pc.primaryColor : ""),
                              hasDetail: dt !== null, bio: dt ? String(dt.bio || "") : "", location: dt ? String(dt.location || "") : "",
                              followers: dt && dt.followerCount !== undefined && dt.followerCount !== null ? parseInt(dt.followerCount) || 0 : -1,
                              following: dt && dt.followingCount !== undefined && dt.followingCount !== null ? parseInt(dt.followingCount) || 0 : -1 };
                out.push({ id: String(p.xuid || ""), more: extra, name: String(pick(p, "modernGamertag", "gamertag", "displayName")), avatar: String(p.displayPicRaw || ""),
                           gs: parseInt(p.gamerScore) || 0, online: online, playing: online && game !== "", game: game, titleId: tid, titleIds: online ? tids : [],
                           text: String(p.presenceText || ""), fav: p.isFavorite === true, seen: seen,
                           iFollow: both || p.isFollowedByCaller === true, followsMe: p.isFollowingCaller === true,
                           mutual: both || (p.isFollowedByCaller === true && p.isFollowingCaller === true) });
            }
            out.sort(function(a, b) {
                var ra = a.playing ? 0 : a.online ? 1 : 2, rb = b.playing ? 0 : b.online ? 1 : 2;
                return ra !== rb ? ra - rb : a.name.toLowerCase().localeCompare(b.name.toLowerCase());
            });
            friends = out; friendsState = 2; friendsNote = ""; friendsAt = Date.now();
            console.log("[xbox] friends: " + out.length + ", " + out.filter(function(f) { return f.playing; }).length + " in a game");
            // Do friends come with what they've played? (That would give a game's "Friends who play" for nothing.)
            if (!_loggedHistory && l.length > 0) {
                _loggedHistory = true;
                var filled = function(k) { var n = 0, sample = ""; for (var z = 0; z < l.length; z++) { var v = l[z][k]; if (v !== null && v !== undefined && !(v.length === 0)) { n++; if (sample === "") sample = typeof v === "object" ? (v.length !== undefined ? "[" + v.length + "] " + (v.length > 0 && typeof v[0] === "object" && v[0] ? Object.keys(v[0]).join(",") : "") : Object.keys(v).join(",")) : String(v).slice(0, 40); } } return k + " " + n + "/" + l.length + (sample !== "" ? " (" + sample + ")" : ""); };
                console.log("[xbox] people filled: " + ["titleHistory", "titleSummaries", "titlePresence", "presenceTitleIds", "recentPlayer", "presenceDetails"].map(filled).join("; "));
            }
            fillAuthors();
        });
    }
    function loadActivity(force) {
        reload();
        if (!socialOn || activityState === 1) return;
        if (activityState === 2 && Date.now() - activityAt < (force ? 30 * 1000 : socialMs)) return;
        activityState = 1;
        oget("activity/feed", "activity/feed", function(s, j, t) {
            var c = inner(j), l = c.activityItems || c.ActivityItems;
            if (s !== 200 || !l || l.length === undefined) { activityState = 3; return; }
            var out = [];
            for (var i = 0; i < l.length; i++) {
                var a = lowerKeys(l[i]);
                var type = String(pick(a, "activityItemType", "contentType", "type"));
                if (i < 3 && !_loggedActivity) console.log("[xbox] activity[" + i + "] type=" + type + " keys: " + Object.keys(l[i]).join(","));
                var lt = type.toLowerCase();
                var kind = a.achievementName || lt.indexOf("achievement") >= 0 ? "achievement"
                         : a.screenshotId || a.screenshotThumbnail || lt.indexOf("screenshot") >= 0 ? "screenshot"
                         : a.clipId || a.clipThumbnail || lt.indexOf("dvr") >= 0 || lt.indexOf("clip") >= 0 ? "clip"
                         : lt.indexOf("post") >= 0 || lt.indexOf("text") >= 0 ? "post" : "";
                if (kind === "") continue;                    // (played, followed, broadcasts: not shown)
                var title = kind === "achievement" ? String(pick(a, "achievementName", "itemText"))
                          : kind === "screenshot" ? "Screenshot"
                          : kind === "clip" ? String(pick(a, "clipName", "clipCaption") || "Game clip")
                          : String(pick(a, "itemText", "ugcCaption", "description"));
                if (title === "") continue;
                // Who: the item's authorInfo (an object), else top-level names; else by userXuid (fillAuthors).
                var ai = a.authorInfo && typeof a.authorInfo === "object" ? lowerKeys(a.authorInfo) : {};
                if (!_loggedAuthor && a.authorInfo) { _loggedAuthor = true; console.log("[xbox] authorInfo keys: " + Object.keys(a.authorInfo).join(",")); }
                var caption = String(pick(a, "ugcCaption", "itemText"));
                out.push({ source: "xbox", kind: kind, xuid: String(pick(a, "userXuid") || pick(ai, "xuid", "id")),
                           user: String(pick(ai, "modernGamertag", "gamertag", "name", "displayName", "secondName") || pick(a, "modernGamertag", "gamertag", "displayName")),
                           avatar: String(pick(ai, "imageUrl", "imageUri", "displayPicRaw", "image") || pick(a, "userImageUriMd", "userImageUri", "displayPicRaw")),
                           caption: caption !== title ? caption : "", likes: parseInt(a.numLikes) || 0,
                           full: String(pick(a, "screenshotUri", "clipUri", "downloadUri")),
                           ms: Date.parse(pick(a, "date", "startTime", "timestamp")) || 0, title: title,
                           text: kind === "achievement" ? String(pick(a, "achievementDescription", "shortDescription")) : String(pick(a, "shortDescription", "description")),
                           gs: parseInt(a.gamerscore) || 0,
                           achId: kind === "achievement" ? String(pick(a, "achievementId")) : "",      // (which achievement, so A on the card can open it)
                           game: String(pick(a, "contentTitle", "titleName", "vuiDisplayName")), titleId: String(pick(a, "titleId", "contentTitleId")),
                           pic: String(kind === "achievement" ? pick(a, "achievementIcon", "itemImage", "contentImageUri") : pick(a, "contentImageUri", "itemImage", "screenshotThumbnail", "clipThumbnail")) });
            }
            _loggedActivity = true;
            out.sort(function(x, y) { return y.ms - x.ms; });
            activity = out; activityState = 2; activityAt = Date.now();
            fillAuthors();
            console.log("[xbox] activity: " + out.length + " of " + l.length + " items shown");
        });
    }
    // ── Find friends who play (a game's Social tab, on request) ──────────
    // The friends list doesn't say what each friend has played (a device's
    // log: titleHistory 0/19). Asking does: each friend's title history, the
    // same call as your own, one request a friend. Only when you choose it,
    // at most 20 friends a go (those not asked in the last week first), a
    // second apart, kept a week. A reply can be half a megabyte (a
    // device's log: 135 bytes to 579 KB); what's kept from it is small: only
    // the titles you have too, three numbers each, never the reply:
    // { xuid: { at, titles: { titleId: [gs, total, last played (day number)] } } }
    // ("Xbox: friend titles 2"; build 216 kept every title of every friend
    // under "Xbox: friend titles": that key is dropped).
    // ── A friend's account (their profile page) ──────────────────────────
    // What the friends list doesn't carry for a profile: one OpenXBL read,
    // "account/<xuid>" (the same read as your own, for them), once when
    // their profile opens and kept a day ("Xbox: accounts", the 40 latest),
    // so opening it again asks nothing. Not asked when the friends list
    // already came with "detail" (bio, location) for them, with no OpenXBL
    // key, or signed out. It counts against the hour's requests as every
    // OpenXBL call does. A failed read, or a field that is private or
    // empty: that field is simply not shown.
    //   accounts[xuid] = { at, ok, real, bio, location, rep, color }
    property var accounts: ({})
    property int accountsRev: 0
    property bool _accountsRead: false
    property bool _loggedProfile: false
    property bool _loggedAccount: false
    readonly property int accountMs: 24 * 3600 * 1000
    // "107c10" / "#107C10" -> "#107c10"; anything else (the profile setting
    // can be the address of a colour file, which is not fetched) -> "".
    function hexColor(v) { var m = /^#?([0-9a-fA-F]{6})$/.exec(String(v || "").trim()); return m ? "#" + m[1].toLowerCase() : ""; }
    function readAccounts() { if (_accountsRead) return; _accountsRead = true; accounts = memGet("Xbox: accounts", {}) || {}; accountsRev++; }      // (what was kept; no request)
    function accountOf(xuid) { var r = accountsRev; return accounts[String(xuid)] || null; }
    function loadAccount(xuid) {
        xuid = String(xuid || "");
        if (!socialOn || xuid === "" || xuid === "0") return;
        readAccounts();
        var c = accountOf(xuid);
        if (c && (c.loading || Date.now() - c.at < accountMs)) return;
        var a = accounts; a[xuid] = { at: c ? c.at : 0, ok: c ? c.ok : false, loading: true, real: c ? c.real : "", bio: c ? c.bio : "", location: c ? c.location : "", rep: c ? c.rep : "", color: c ? c.color : "" };
        accounts = a; accountsRev++;
        oget("account/" + xuid, "account/<friend>", function(s, j, t) {
            var u = j && (j.profileUsers || inner(j).profileUsers), v = {}, b = accounts;
            u = u && u[0];
            if (s === 429) { delete b[xuid]; accounts = b; accountsRev++; return; }      // (out of requests: asked again another time)
            for (var i = 0; u && i < (u.settings || []).length; i++) v[u.settings[i].id] = u.settings[i].value;
            if (u && !_loggedAccount) { _loggedAccount = true; console.log("[xbox] a friend's account: settings " + Object.keys(v).join(",") + "; PreferredColor " + String(v.PreferredColor || "empty").slice(0, 90)); }
            b[xuid] = { at: Date.now(), ok: s === 200 && !!u, real: String(v.RealName || ""), bio: String(v.Bio || ""), location: String(v.Location || ""),
                        rep: String(v.XboxOneRep || ""), color: hexColor(v.PreferredColor) };
            // Kept a day; the 40 latest.
            var keys = Object.keys(b).sort(function(x, y) { return b[y].at - b[x].at; }), keep = {};
            for (var k = 0; k < keys.length && k < 40; k++) if (!b[keys[k]].loading) keep[keys[k]] = b[keys[k]];
            accounts = b; accountsRev++;
            memSet("Xbox: accounts", keep);
        });
    }

    property var friendTitles: ({})
    property int friendTitlesRev: 0
    property bool findBusy: false
    property int findDone: 0
    property int findTotal: 0
    readonly property int findCap: 20
    readonly property string friendTitlesKey: "Xbox: friend titles 2"
    function loadFriendTitlesCache() {
        if (friendTitlesRev !== 0) return;
        if (api.memory.has("Xbox: friend titles")) api.memory.unset("Xbox: friend titles");
        friendTitles = memGet(friendTitlesKey, {}) || {}; friendTitlesRev++;
    }
    function saveFriendTitles(ft) {
        var text = JSON.stringify(ft), n = 0;
        for (var k in ft) n += Object.keys(ft[k].titles || {}).length;
        api.memory.set(friendTitlesKey, text);
        console.log("[xbox] friends' titles kept: " + Object.keys(ft).length + " friends, " + n + " titles you have too, " + text.length + " bytes");
    }
    // Who'd be asked now: friends with no answer in the last week, up to the cap.
    function findList() {
        var r = friendTitlesRev, out = [], week = 7 * 24 * 3600 * 1000;
        for (var i = 0; i < friends.length && out.length < findCap; i++) {
            var c = friendTitles[friends[i].id];
            if (!c || Date.now() - c.at > week) out.push(friends[i]);
        }
        return out;
    }
    Timer { id: findGap; interval: 1000; property var next: null; onTriggered: if (next) next() }
    function findFriendsWhoPlay() {
        loadFriendTitlesCache();
        if (!socialOn || findBusy) return;
        var list = findList(), i = 0, ft = friendTitles, mine = {};
        for (var g = 0; g < games.length; g++) mine[String(games[g].titleId)] = true;
        if (list.length === 0) return;
        findBusy = true; findDone = 0; findTotal = list.length;
        function step() {
            if (i >= list.length) {
                findBusy = false; friendTitles = ft; friendTitlesRev++;
                saveFriendTitles(ft);
                console.log("[xbox] friends' titles: asked " + list.length);
                return;
            }
            var f = list[i++];
            oget("achievements/player/" + f.id, "achievements/player/<friend>", function(s, j, t) {
                if (s === 429) { findBusy = false; friendTitles = ft; friendTitlesRev++; saveFriendTitles(ft); return; }
                var l = j && (j.titles || (inner(j).titles)), m = {}, all = 0;
                if (s === 200 && l && l.length !== undefined) for (var k = 0; k < l.length; k++) {
                    var x = l[k], a = x.achievement || {}, h = x.titleHistory || {};
                    if (!x.titleId) continue;
                    all++;
                    if (!mine[String(x.titleId)]) continue;        // (only what you have too is kept)
                    m[String(x.titleId)] = [parseInt(a.currentGamerscore) || 0, parseInt(a.totalGamerscore) || 0, Math.floor((Date.parse(h.lastTimePlayed) || 0) / 86400000)];
                }
                if (i === 1) console.log("[xbox] a friend's title history -> " + s + ", " + all + " titles, " + Object.keys(m).length + " of them yours too");
                ft[f.id] = { at: Date.now(), titles: m };
                findDone = i; friendTitlesRev++;
                findGap.next = step; findGap.restart();
            });
        }
        step();
    }
    // Friends known to have this title: [{ name, avatar, gs, total, last }].
    function friendsWithTitle(titleId) {
        var r = friendTitlesRev, out = [], id = String(titleId);
        for (var i = 0; i < friends.length; i++) {
            var c = friendTitles[friends[i].id], t = c && c.titles ? c.titles[id] : null;
            if (t) out.push({ id: friends[i].id, name: friends[i].name, avatar: friends[i].avatar, gs: t[0], total: t[1], last: t[2] * 86400000 });
        }
        out.sort(function(a, b) { return b.last - a.last; });
        return out;
    }

    // A title's stats ("Hero" group): [{ name, label, value }], once a day.
    property var gameStats: []
    property string gameStatsFor: ""
    function loadStats(titleId) {
        var id = String(titleId || "");
        if (!socialOn || id === "" || id === "0") return;
        var m = memGet("Xbox: stats", {}) || {}, c = m[id];
        gameStatsFor = id; gameStats = c ? c.stats : [];
        if (c && Date.now() - c.at < 24 * 3600 * 1000) return;
        oget("achievements/stats/" + id, "achievements/stats/" + id, function(s, j) {
            var g = inner(j).groups || [], out = [];
            for (var i = 0; i < g.length; i++) {
                var sl = g[i].statlistscollection || [];
                for (var k = 0; k < sl.length; k++) {
                    var st = sl[k].stats || [];
                    for (var n = 0; n < st.length; n++) {
                        var x = st[n], gp = x.groupproperties || {}, pr = x.properties || {};
                        if (x.value === undefined || x.value === null || x.value === "") continue;
                        out.push({ name: String(x.name || ""), label: String(gp.DisplayName || pr.DisplayName || x.name || ""), value: String(x.value) });
                    }
                }
            }
            if (s !== 200) return;
            console.log("[xbox] stats for " + id + ": " + (out.map(function(x) { return x.name + "=" + x.value; }).join(", ") || "none"));
            var mm = memGet("Xbox: stats", {}) || {};
            mm[id] = { at: Date.now(), stats: out };
            var keys = Object.keys(mm).sort(function(a, b) { return mm[b].at - mm[a].at; });
            for (var q = 40; q < keys.length; q++) delete mm[keys[q]];
            memSet("Xbox: stats", mm);
            if (gameStatsFor === id) gameStats = out;
        });
    }

    // ── Test social features (Settings › Account › Xbox) ─────────────────
    // Nothing in the theme uses OpenXBL's friends, presence, activity,
    // captures or stats routes yet: which exist, and what they answer, isn't
    // known. This asks each candidate once (eight requests at most, one
    // after another, stopping at the hourly limit) and shows, and logs as
    // "[xbox] probe …", the route, the status, the size, the reply's top
    // keys and its first 160 characters. Nothing is kept or shown elsewhere.
    // The paths are guesses from OpenXBL's public route list: a 404 is an
    // answer too.
    property string probeState: ""        // "" not run, "testing", "done"
    property string probeText: ""
    property string probeDetail: ""
    // The last test's full lines (as logged), kept in api.memory with the
    // result so it's still there after a restart: Settings' Copy results.
    property string probeLog: ""
    function restoreProbe() {
        var p = memGet("Xbox: probe", null);
        if (!p || !p.detail) return;
        probeState = "done"; probeText = String(p.text || ""); probeDetail = String(p.detail); probeLog = String(p.log || "");
    }
    function probeKeys(j) {
        if (!j || typeof j !== "object") return "";
        function keys(o) { return o && typeof o === "object" ? (o.length !== undefined ? "[" + o.length + "]" : Object.keys(o).slice(0, 8).join(",")) : ""; }
        var k = keys(j), c = j.content !== undefined ? j.content : j.Content;
        if (c && typeof c === "object") k += "  content: " + keys(c);
        return k;
    }
    function probeSocial() {
        reload();
        if (!useOpenxbl || !configured) { probeState = "done"; probeText = "OpenXBL only: paste the key first."; probeDetail = probeText; return; }
        if (probeState === "testing") return;
        probeState = "testing"; probeText = "Asking…"; probeDetail = "";
        var lines = [], full = [], ok = 0, asked = 0;
        function run() {
            var x = auth.xuid, g = games.length > 0 ? String(games[0].titleId) : "";
            var routes = [
                ["Friends", "friends"],
                ["Friends' presence", "presence"],
                ["Your presence", x + "/presence"],
                ["Activity feed", "activity/feed"],
                ["Game clips", "dvr/gameclips"],
                ["Screenshots", "dvr/screenshots"],
                ["Player summary", "player/summary"]
            ];
            if (g !== "") routes.push(["Stats for a title", "achievements/stats/" + g]);
            else { lines.push("achievements/stats/<titleId>  →  not asked: no title known yet (open Achievements › Xbox once, then test again)"); console.log("[xbox] probe achievements/stats/<titleId> not asked: no title known yet"); }
            function finish(note) {
                probeState = "done";
                probeText = ok + " of " + asked + " routes answered 200" + (note ? "  ·  " + note : "");
                // (the panel has room for about twenty lines: no gaps, and the sizes and keys only in the log)
                probeDetail = probeText + (rateLeft >= 0 ? " (" + rateLeft + " requests left this hour)" : "") + ". Fuller lines in lastrun.log: [xbox] probe.\n" + lines.join("\n");
                var when = Qt.formatDateTime(new Date(), "yyyy-MM-dd hh:mm");
                probeText += "  ·  " + when;
                probeDetail = probeDetail.replace(". Fuller lines", ", " + when + ". LB / RB scroll; Copy results copies the full lines. Also");
                probeLog = "XBSX-Experience, OpenXBL social test, " + when + "\n" + full.join("\n") + "\n" + ok + " of " + asked + " routes answered 200";
                memSet("Xbox: probe", { text: probeText, detail: probeDetail, log: probeLog });
                console.log("[xbox] probe done: " + probeText);
            }
            function next(i) {
                if (i >= routes.length) { finish(""); return; }
                var r = routes[i];
                oget(r[1], "probe " + r[1], function(s, j, t) {
                    if (s === 429) { lines.push(r[1].split(x).join("<xuid>") + "  →  not asked: the hourly limit"); finish("stopped at the hourly limit"); return; }
                    asked++; if (s === 200) ok++;
                    var shown = r[1].split(x).join("<xuid>");
                    var line = shown + "  →  HTTP " + s + " (" + String(t || "").length + " bytes)" + (probeKeys(j) !== "" ? "  keys: " + probeKeys(j) : "") + "  →  " + (snippetN(t, 160) || "(empty)");
                    console.log("[xbox] probe " + line);
                    full.push(line);
                    lines.push(shown + "  →  " + s + "  →  " + (snippetN(t, 160) || "(empty)"));
                    probeText = "Asking… " + (i + 1) + " of " + routes.length;
                    next(i + 1);
                });
            }
            next(0);
        }
        if (auth.xuid) run();
        else loadProfile(function(okp, why) { if (okp && auth.xuid) run(); else { probeState = "done"; probeText = "Account: " + (why || "no XUID"); probeDetail = probeText; } });
    }

    // ── Titles ───────────────────────────────────────────────────────────
    // games: [{ titleId, name, image, devices, unlocked, total, gs, gsTotal,
    //           pct, lastPlayed (ms), v (1: Xbox 360) }] — games with gamerscore.
    property var games: []
    property int gamesRev: 0
    property int overviewState: 0         // 0 not asked, 1 loading, 2 loaded, 3 failed
    property string overviewNote: ""
    property real overviewAt: 0
    readonly property int refreshMs: 15 * 60 * 1000
    readonly property int totalUnlocked: { var r = gamesRev, n = 0; for (var i = 0; i < games.length; i++) n += games[i].unlocked; return n; }
    readonly property int totalGs: { var r = gamesRev, n = 0; for (var i = 0; i < games.length; i++) n += games[i].gs; return n; }
    readonly property int totalGsPossible: { var r = gamesRev, n = 0; for (var i = 0; i < games.length; i++) n += games[i].gsTotal; return n; }
    // Achievements in total, where a title's total is known (the title
    // history often leaves it at 0 until its Progress page has been read).
    readonly property int totalPossible: { var r = gamesRev, n = 0; for (var i = 0; i < games.length; i++) n += Math.max(games[i].total, games[i].total > 0 ? games[i].unlocked : 0); return n; }
    readonly property int unlockedWithTotal: { var r = gamesRev, n = 0; for (var i = 0; i < games.length; i++) if (games[i].total > 0) n += games[i].unlocked; return n; }
    readonly property int gamesWithTotal: { var r = gamesRev, n = 0; for (var i = 0; i < games.length; i++) if (games[i].total > 0) n++; return n; }
    // Mythic, for an Xbox title: every point of its Gamerscore earned (the
    // title history has both numbers for every title, opened or not). It's
    // what makes a game's card Mythic in the list.
    readonly property int completedGames: { var r = gamesRev, n = 0; for (var i = 0; i < games.length; i++) if (games[i].gsTotal > 0 && games[i].gs >= games[i].gsTotal) n++; return n; }
    property int gameTitleId: 0
    property int gameState: 0

    // ── Memory ───────────────────────────────────────────────────────────
    function memGet(k, fallback) {
        if (!api.memory.has(k)) return fallback;
        var v = api.memory.get(k);
        if (typeof v === "string") { try { return JSON.parse(v); } catch (e) { return fallback; } }
        return v === undefined || v === null ? fallback : v;
    }
    function memSet(k, v) { api.memory.set(k, JSON.stringify(v)); }

    // On launch: OpenXBL reads your profile only if the saved one is over 10
    // minutes old; Microsoft refreshes its token silently first.
    Component.onCompleted: {
        restoreProbe();
        reload();
        profileAt = Number(memGet("Xbox: profile at", 0)) || 0;
        if (useOpenxbl) { if (configured) Qt.callLater(function() { xbox.loadProfile(); }); }
        else if (signedIn) Qt.callLater(function() { xbox.ensureToken(function(ok) { if (ok) xbox.loadProfile(); }); });
    }
    // What reload() reads, as saved: the sign-in method and the raw text of
    // each saved thing (no parsing). Two of these being equal means a
    // reload would bring back exactly what the last one did.
    property string _reloadSig: ""
    function savedSig() {
        var parts = [String(settingsStore.get("Xbox sign-in", "OpenXBL"))];
        ["Xbox client ID", "OpenXBL API key", "Xbox: auth", "Xbox: profile", "Xbox: titles", "Xbox: titles at"].forEach(function(k) {
            if (!api.memory.has(k)) { parts.push("-"); return; }
            var v = api.memory.get(k);
            parts.push(typeof v === "string" ? v : JSON.stringify(v));
        });
        return parts.join("\u0001");
    }
    // The friend pop-ups ask every 30 seconds (RAFriendPopups checkDue), to
    // pick up a key or a sign-in typed in Settings. reload() parses the
    // whole saved title history and hands it out again as new, and the
    // Gaming page, the Gamerscore leaderboard and the profile all rebuild
    // from it, changed or not. So: only when what is saved has changed
    // (as SteamData.reload does with its key and profile).
    function reloadIfChanged() {
        if (_reloadSig !== "" && savedSig() === _reloadSig) return false;
        reload();
        return true;
    }
    function reload() {
        method = String(settingsStore.get("Xbox sign-in", "OpenXBL")) === "Microsoft" ? "Microsoft" : "OpenXBL";
        // IDs and keys are letters, digits and dashes: anything else a paste brings along goes.
        clientId = String(api.memory.has("Xbox client ID") ? api.memory.get("Xbox client ID") : "").replace(/[^0-9A-Za-z-]/g, "");
        var k = String(api.memory.has("OpenXBL API key") ? api.memory.get("OpenXBL API key") : "").replace(/[^0-9A-Za-z_-]/g, "");
        var a = memGet("Xbox: auth", {}) || {};
        // Another OpenXBL key (or none): its XUID and cache may be someone else's.
        if (useOpenxbl && a.key !== undefined && a.key !== k.slice(-6)) { a = {}; memSet("Xbox: auth", a); clearCache(); }
        openxblKey = k;
        if (a.base) openxblBase = a.base;
        auth = a;
        var p = memGet("Xbox: profile", null);
        if (p) { gamertag = p.gamertag || ""; gamerpic = p.pic || ""; gamerscore = p.score !== undefined ? p.score : -1; realName = p.real || ""; }
        var t = memGet("Xbox: titles", null);
        if (t && t.length !== undefined && signedIn) {
            // Saved before build 194 (no title-history numbers kept apart,
            // and a Progress page could have overwritten them): shown until
            // the history is read again, which is now.
            var old = t.length > 0 && t[0].hu === undefined;
            games = t; gamesRev++; overviewState = 2; overviewAt = old ? 0 : (Number(memGet("Xbox: titles at", 0)) || 0);
        }
        _reloadSig = savedSig();        // (after the lines above: they can rewrite "Xbox: auth")
    }
    function saveAuth() { memSet("Xbox: auth", auth); }
    function clearCache() {
        ["Xbox: profile", "Xbox: profile at", "Xbox: titles", "Xbox: titles at", "Xbox: seen", "Xbox: art", "Xbox: accounts"].concat(achKeys).forEach(function(k) { if (api.memory.has(k)) api.memory.unset(k); });
        games = []; gamesRev++; overviewState = 0; overviewAt = 0; profileAt = 0; _ach = {};
        gamertag = ""; gamerpic = ""; gamerscore = -1; realName = "";
        accounts = ({}); _accountsRead = true; accountsRev++;
    }
    // Sign out / clear: the stored sign-in, the OpenXBL key and every cached Xbox thing.
    function signOut() {
        if (api.memory.has("OpenXBL API key")) api.memory.unset("OpenXBL API key");
        openxblKey = "";
        cancelSignIn();
        auth = {}; gamertag = ""; gamerpic = ""; gamerscore = -1; realName = "";
        games = []; gamesRev++; overviewState = 0; overviewAt = 0;
        testState = ""; testText = ""; testDetail = ""; signState = ""; signText = "";
        probeState = ""; probeText = ""; probeDetail = ""; probeLog = "";
        friends = []; friendsState = 0; activity = []; activityState = 0; gameStats = [];
        friendTitles = ({}); friendTitlesRev++;
        ["Xbox: friend titles", friendTitlesKey].forEach(function(k) { if (api.memory.has(k)) api.memory.unset(k); });
        if (api.memory.has("Xbox: stats")) api.memory.unset("Xbox: stats");
        if (api.memory.has("Xbox: probe")) api.memory.unset("Xbox: probe");
        ["Xbox: auth", "Xbox: profile", "Xbox: profile at", "Xbox: titles", "Xbox: titles at"].concat(achKeys).forEach(function(k) { if (api.memory.has(k)) api.memory.unset(k); });
        profileAt = 0; _ach = {};
        console.log("[xbox] signed out: tokens and cached data cleared");
    }

    // ── Requests ─────────────────────────────────────────────────────────
    // One at a time. Logged with the call (no query secrets: the device
    // code and tokens only travel in bodies and headers), the status and
    // size, and the start of the reply when it isn't a JSON 2xx, with every
    // token-like value redacted.
    property var _queue: []
    property bool _busy: false
    property int rateLeft: -1
    function req(method, url, headers, body, done, label, openxbl) {
        _queue.push({ method: method, url: url, headers: headers || {}, body: body, done: done, label: label || url, openxbl: !!openxbl });
        if (!_busy) _next();
    }
    Timer { id: gap; interval: 80; onTriggered: xbox._next() }
    function redact(t) {
        return String(t || "")
            .replace(/"(access_token|refresh_token|id_token|device_code|Token|token)"\s*:\s*"[^"]*"/g, '"$1":"<redacted>"')
            .replace(/XBL3\.0 x=[^"\s]*/g, "XBL3.0 <redacted>");
    }
    function snippet(text) {
        var t = redact(text).replace(/\s+/g, " ").trim();
        return t.length > 120 ? t.slice(0, 120) + "…" : t;
    }
    function _next() {
        if (_queue.length === 0) { _busy = false; return; }
        _busy = true;
        var job = _queue.shift();
        var xhr = new XMLHttpRequest();
        xhr.open(job.method, job.url, true);
        for (var h in job.headers) xhr.setRequestHeader(h, job.headers[h]);
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            var text = xhr.responseText || "", json = null;
            try { json = text !== "" ? JSON.parse(text) : null; } catch (e) { json = null; }
            var ok2 = xhr.status >= 200 && xhr.status < 300;
            console.log("[xbox] " + job.method + " " + job.label + " -> " + xhr.status + (xhr.status === 0 ? " no connection" : "")
                        + " (" + text.length + " bytes)" + (text.indexOf("authorization_pending") >= 0 ? "  authorization_pending"
                        : !ok2 || (json === null && text !== "") ? "  body: " + snippet(text) : ""));
            var left = xhr.getResponseHeader("X-RateLimit-Remaining");
            if (left) { rateLeft = parseInt(left); console.log("[xbox] OpenXBL requests left this hour: " + left); }
            if (xhr.status === 429 && job.openxbl) noteLimit(xhr.getResponseHeader("X-RateLimit-Reset"));
            // OpenXBL may wrap a reply: { "content": {…}, "code": 200 }.
            if (json && json.content !== undefined && json.code !== undefined && typeof json.content === "object") json = json.content;
            try { job.done(xhr.status, json, text); }
            catch (e) { console.log("[xbox] handler error: " + e); }
            gap.restart();
        };
        xhr.send(job.body === undefined ? null : job.body);
    }
    function form(o) {
        var out = [];
        for (var k in o) out.push(encodeURIComponent(k) + "=" + encodeURIComponent(o[k]));
        return out.join("&");
    }
    readonly property var formHeaders: ({ "Content-Type": "application/x-www-form-urlencoded", "Accept": "application/json" })
    function detail(status, text) { return "HTTP " + status + "  ·  " + (snippet(text) || "(empty)"); }

    // ── Microsoft's answers, in words ────────────────────────────────────
    function msText(status, json) {
        if (status === 0) return "Couldn't reach Microsoft: no network connection (or this Pegasus can't make HTTPS requests).";
        var d = json && json.error_description ? String(json.error_description) : "";
        var code = (d.match(/AADSTS(\d+)/) || [])[1] || "";
        if (code === "700016") return "Microsoft doesn't know this client ID for personal accounts. Check the ID, and that the app's Supported account types is “Personal Microsoft accounts only”.";
        if (code === "7000218" || code === "70002") return "The app isn't a public client. In Azure: Authentication › Allow public client flows: Yes.";
        if (code === "9002331" || code === "50020" || code === "500200") return "The app's account types don't match. It needs “Personal Microsoft accounts only” (consumers).";
        if (code === "65001") return "The app hasn't been allowed to sign you in to Xbox Live (consent).";
        if (json && json.error === "invalid_grant") return "The saved sign-in no longer works (expired or revoked). Sign in again.";
        if (json && json.error === "invalid_scope") return "Microsoft refused the Xbox Live scope for this app.";
        if (json && json.error) return "Microsoft: " + json.error + (code ? " (AADSTS" + code + ")" : "");
        if (status === 429) return "Microsoft is limiting requests (429). Wait a minute and try again.";
        return "Microsoft answered " + status + ".";
    }
    function xerrText(xerr) {
        switch (String(xerr)) {
        case "2148916233": return "This Microsoft account has no Xbox profile yet. Sign in once at xbox.com to create one.";
        case "2148916235": return "Xbox Live isn't available in this account's country or region.";
        case "2148916236":
        case "2148916237": return "This account needs adult verification (South Korea) on xbox.com before Xbox Live works.";
        case "2148916238": return "This is a child account: an adult must add it to a Microsoft family first.";
        case "2148916227": return "This account is banned from Xbox Live.";
        case "2148916234": return "This account hasn't accepted the Xbox terms of use yet. Sign in at xbox.com once.";
        }
        return "Xbox Live refused (XErr " + xerr + ").";
    }
    function xblText(status, json, step) {
        if (status === 0) return useOpenxbl ? "Couldn't reach OpenXBL (xbl.io): no network connection." : "Couldn't reach Xbox Live: no network connection.";
        if (useOpenxbl && (status === 401 || status === 403)) return "OpenXBL turned the API key down. Copy it again from your xbl.io dashboard.";
        if (useOpenxbl && status === 429) return limitText();
        if (useOpenxbl && status === 404) return "OpenXBL doesn't know this call (404); its API may have moved.";
        if (useOpenxbl && status >= 500) return "OpenXBL had a problem (" + status + "); xbl.io may be down. Try again later.";
        if (json && json.XErr) return xerrText(json.XErr);
        if (step === 3 && status === 400) return "Xbox Live refused the Microsoft sign-in. This is usually the app registration: Personal Microsoft accounts only, public client flows on.";
        if (status === 401) return "Xbox Live refused the sign-in (401). Sign in again.";
        if (status === 403) return "Xbox Live won't share this (403): check the account's Xbox privacy settings.";
        if (status === 429) return "Xbox Live is limiting requests (429). Try again in a few minutes.";
        return "Xbox Live answered " + status + ".";
    }

    // ── Sign in: device code ─────────────────────────────────────────────
    Timer {
    id: pollTimer
        repeat: false
        onTriggered: xbox._poll()
    }
    Timer {
    id: countdown
        interval: 1000; repeat: true
        running: xbox.signState === "code"
        onTriggered: {
            xbox.secondsLeft = Math.max(0, Math.round((xbox.expiresAt - Date.now()) / 1000));
            if (xbox.secondsLeft <= 0) xbox._signFail("The code expired before it was used. Start again for a new one.");
        }
    }
    function startSignIn() {
        reload();
        cancelSignIn();
        if (!clientIdOk) { signState = "fail"; signText = "Enter your app's Application (client) ID first: 8-4-4-4-12 letters and digits, from the Azure app's Overview page."; return; }
        signState = "starting"; signText = "Asking Microsoft for a code…";
        req("POST", loginBase + "devicecode", formHeaders, form({ client_id: clientId, scope: scope }), function(status, json, text) {
            if (signState !== "starting") return;
            if (status !== 200 || !json || !json.device_code) { _signFail(msText(status, json), detail(status, text)); return; }
            _deviceCode = json.device_code;
            userCode = json.user_code || "";
            verifyUri = json.verification_uri || "https://www.microsoft.com/link";
            pollSec = Math.max(1, parseInt(json.interval) || 5);
            expiresAt = Date.now() + (parseInt(json.expires_in) || 900) * 1000;
            secondsLeft = Math.round((expiresAt - Date.now()) / 1000);
            signState = "code"; signText = "Waiting for you to sign in…";
            pollTimer.interval = pollSec * 1000; pollTimer.restart();
        }, "devicecode");
    }
    function cancelSignIn() {
        pollTimer.stop();
        if (signState === "starting" || signState === "code" || signState === "finishing") console.log("[xbox] sign-in cancelled");
        _deviceCode = "";
        if (signState !== "ok" && signState !== "fail") { signState = ""; signText = ""; }
    }
    function _signFail(why, det) {
        pollTimer.stop(); _deviceCode = "";
        signState = "fail"; signText = why + (det ? "\n\n" + det : "");
        console.log("[xbox] sign-in failed: " + why);
    }
    function _poll() {
        if (signState !== "code" || _deviceCode === "") return;
        req("POST", loginBase + "token", formHeaders,
            form({ grant_type: "urn:ietf:params:oauth:grant-type:device_code", client_id: clientId, device_code: _deviceCode }),
            function(status, json, text) {
                if (signState !== "code") return;
                if (status === 200 && json && json.access_token) {
                    signState = "finishing"; signText = "Signing in to Xbox Live…";
                    auth = { refresh: json.refresh_token || "", client: clientId };
                    xblChain(json.access_token, function(ok, why, det) {
                        if (!ok) { auth = {}; _signFail(why, det); return; }
                        loadProfile(function() {
                            signState = "ok";
                            signText = "Signed in as " + (gamertag || auth.gtg || "your gamertag") + ".";
                            overviewAt = 0;
                        });
                    });
                    return;
                }
                var e = json && json.error ? json.error : "";
                if (e === "authorization_pending") { pollTimer.interval = pollSec * 1000; pollTimer.restart(); return; }
                if (e === "slow_down") { pollSec += 5; pollTimer.interval = pollSec * 1000; pollTimer.restart(); return; }
                if (e === "authorization_declined") { _signFail("The sign-in was declined on the other device. Start again if that wasn't meant."); return; }
                if (e === "expired_token") { _signFail("The code expired before it was used. Start again for a new one."); return; }
                if (e === "bad_verification_code") { _signFail("Microsoft didn't recognise the code. Start again for a new one."); return; }
                _signFail(msText(status, json), detail(status, text));
            }, "token (device_code)");
    }

    // ── Xbox Live: user token, then XSTS ─────────────────────────────────
    // cb(ok, why, detail, step); on success auth holds the XSTS token, its
    // expiry, uhs, XUID and gamertag, and is saved.
    function xblChain(accessToken, cb, log) {
        var jh = { "Content-Type": "application/json", "Accept": "application/json", "x-xbl-contract-version": "1" };
        req("POST", userAuthUrl, jh, JSON.stringify({
                RelyingParty: "http://auth.xboxlive.com", TokenType: "JWT",
                Properties: { AuthMethod: "RPS", SiteName: "user.auth.xboxlive.com", RpsTicket: "d=" + accessToken } }),
            function(s1, j1, t1) {
                if (s1 !== 200 || !j1 || !j1.Token) { cb(false, xblText(s1, j1, 3), detail(s1, t1), 3); return; }
                if (log) log(3, true, "user hash received");
                req("POST", xstsUrl, jh, JSON.stringify({
                        RelyingParty: "http://xboxlive.com", TokenType: "JWT",
                        Properties: { SandboxId: "RETAIL", UserTokens: [j1.Token] } }),
                    function(s2, j2, t2) {
                        if (s2 !== 200 || !j2 || !j2.Token) { cb(false, xblText(s2, j2, 4), detail(s2, t2), 4); return; }
                        var x = (j2.DisplayClaims && j2.DisplayClaims.xui && j2.DisplayClaims.xui[0]) || {};
                        var a = auth;
                        a.xsts = j2.Token; a.uhs = x.uhs || ""; a.xuid = x.xid || a.xuid || ""; a.gtg = x.gtg || a.gtg || "";
                        var exp = Date.parse(j2.NotAfter); a.xstsExp = isNaN(exp) ? Date.now() + 3600 * 1000 : exp;
                        a.client = clientId;
                        auth = a; saveAuth();
                        console.log("[xbox] xsts ok: xuid " + a.xuid + ", gamertag " + (a.gtg || "?") + ", valid until " + new Date(a.xstsExp).toISOString());
                        if (!a.xuid) { cb(false, "Xbox Live sent no XUID: this account may have no Xbox profile.", detail(s2, t2), 4); return; }
                        cb(true);
                    }, "xsts/authorize");
            }, "user/authenticate");
    }
    // A fresh access token from the refresh token, then steps 3-4. cb(ok, why, detail, step)
    property bool _refreshing: false
    property var _waiting: []
    function refreshChain(cb, log) {
        if (!auth.refresh) { cb(false, "Not signed in to Xbox.", "", 2); return; }
        _waiting.push(cb);
        if (_refreshing) return;
        _refreshing = true;
        function finish(ok, why, det, step) {
            _refreshing = false;
            var w = _waiting; _waiting = [];
            for (var i = 0; i < w.length; i++) w[i](ok, why, det, step);
        }
        req("POST", loginBase + "token", formHeaders,
            form({ grant_type: "refresh_token", client_id: auth.client || clientId, refresh_token: auth.refresh, scope: scope }),
            function(status, json, text) {
                if (status !== 200 || !json || !json.access_token) {
                    var why = msText(status, json);
                    if (json && json.error === "invalid_grant") { console.log("[xbox] refresh token refused: signing out"); var keep = auth; signOut(); }
                    finish(false, why, detail(status, text), 2);
                    return;
                }
                if (log) log(2, true, "new access token");
                var a = auth; if (json.refresh_token) a.refresh = json.refresh_token; auth = a; saveAuth();
                console.log("[xbox] token refreshed" + (json.refresh_token ? " (new refresh token saved)" : ""));
                xblChain(json.access_token, finish, log);
            }, "token (refresh_token)");
    }
    // Run cb(ok) once the XSTS token is good for 5 more minutes.
    function ensureToken(cb) {
        if (!signedIn) { cb(false, "Not signed in to Xbox."); return; }
        if (auth.xsts && auth.xstsExp - Date.now() > 5 * 60 * 1000) { cb(true); return; }
        console.log("[xbox] XSTS token " + (auth.xsts ? "expired" : "missing") + ": refreshing");
        refreshChain(function(ok, why) { cb(ok, why); });
    }
    function authHeaders(contract) {
        return { "Authorization": "XBL3.0 x=" + auth.uhs + ";" + auth.xsts, "x-xbl-contract-version": String(contract),
                 "Accept": "application/json", "Accept-Language": "en-US" };
    }
    // A data GET; a 401 refreshes once and tries again. done(status, json, text)
    // OpenXBL: a GET with the key. Within a 429 window nothing is sent.
    function oget(path, label, done) {
        if (Date.now() < limitUntil) { console.log("[xbox] skipped " + label + ": " + limitText()); done(429, null, limitText()); return; }
        req("GET", openxblBase + path, { "X-Authorization": openxblKey, "Accept": "application/json", "Accept-Language": "en-US" }, undefined, function(s, j, t) {
            if (s === 429) { done(429, j, limitText()); return; }
            done(s, j, t);
        }, "openxbl " + label, true);
    }
    function noteLimit(reset) {
        var n = parseInt(reset), until;
        if (n > 1e9) until = n * 1000;                       // a time
        else if (n > 0) until = Date.now() + n * 1000;       // seconds
        else { var d = new Date(); d.setMinutes(60, 0, 0); until = d.getTime(); }   // the top of the hour
        limitUntil = until;
        limitNote = limitText();
        console.log("[xbox] " + limitNote);
    }
    function limitText() {
        var m = Math.max(1, Math.ceil((limitUntil - Date.now()) / 60000));
        return "OpenXBL limit reached, try again in " + m + " min (the free plan allows 150 requests an hour). Showing what was saved.";
    }
    function xget(url, contract, label, done, retried) {
        ensureToken(function(ok, why) {
            if (!ok) { done(-1, null, why || ""); return; }
            req("GET", url, authHeaders(contract), undefined, function(s, j, t) {
                if (s === 401 && !retried) {
                    var a = auth; a.xstsExp = 0; auth = a;
                    refreshChain(function(ok2) { if (ok2) xget(url, contract, label, done, true); else done(s, j, t); });
                    return;
                }
                done(s, j, t);
            }, label);
        });
    }

    // ── Profile ──────────────────────────────────────────────────────────
    property real profileAt: 0
    readonly property int profileMs: 10 * 60 * 1000
    function loadProfile(cb, force) {
        if (useOpenxbl) {
            if (openxblKey === "") { if (cb) cb(false, "No OpenXBL key."); return; }
            if (!force && gamerscore >= 0 && auth.xuid && Date.now() - profileAt < profileMs) { if (cb) cb(true); return; }
            oget("account", "account", function(s, j, t) { _profileReply(s, j, t, cb); });
            return;
        }
        if (!auth.xuid) { if (cb) cb(false); return; }
        xget(profileBase + "users/xuid(" + auth.xuid + ")/profile/settings?settings=Gamertag,GameDisplayPicRaw,Gamerscore,ModernGamertag,ModernGamertagSuffix,RealName",
             3, "profile/settings", function(s, j, t) { _profileReply(s, j, t, cb); });
    }
    function _profileReply(s, j, t, cb) {
            {
            var u = j && j.profileUsers && j.profileUsers[0];
            if (s !== 200 || !u) { if (cb) cb(false, s === -1 || s === 429 ? t : xblText(s, j, 5), s === 429 ? "HTTP 429" : detail(s, t)); return; }
            if (useOpenxbl && u.id) { var a = auth; a.xuid = String(u.id); a.key = openxblKey.slice(-6); a.base = openxblBase; auth = a; saveAuth(); }
            var v = {};
            for (var i = 0; i < (u.settings || []).length; i++) v[u.settings[i].id] = u.settings[i].value;
            var modern = v.ModernGamertag ? v.ModernGamertag + (v.ModernGamertagSuffix ? "#" + v.ModernGamertagSuffix : "") : "";
            gamertag = modern || v.Gamertag || auth.gtg || "";
            gamerpic = v.GameDisplayPicRaw ? String(v.GameDisplayPicRaw) : "";
            gamerscore = parseInt(v.Gamerscore) || 0;
            realName = v.RealName || v.RealNameOverride || "";
            memSet("Xbox: profile", { gamertag: gamertag, pic: gamerpic, score: gamerscore, real: realName });
            profileAt = Date.now(); memSet("Xbox: profile at", profileAt);
            if (cb) cb(true);
            }
    }

    // ── Test connection ──────────────────────────────────────────────────
    property var _lines: []
    function _step(n, name, ok, info) {
        var l = n + ". " + name + ": " + (ok ? "OK" : "FAILED") + (info ? "  —  " + info : "");
        _lines.push(l); testDetail = _lines.join("\n");
        console.log("[xbox] test " + l);
    }
    function _testFail(n, name, why, det) {
        _step(n, name, false, det || "");
        testState = "fail"; testText = name + ": " + why;
        testDetail = testText + "\n\n" + _lines.join("\n");
    }
    readonly property var _stepNames: ["", "Client ID", "Microsoft token", "Xbox user token", "XSTS token", "Profile", "Title history"]
    function testConnection() {
        reload();
        _lines = []; testDetail = "";
        if (useOpenxbl) { testOpenxbl(); return; }
        if (!clientIdOk) { testState = "fail"; testText = "Client ID: enter your app's Application (client) ID (8-4-4-4-12)."; testDetail = testText; return; }
        if (!signedIn) { testState = "fail"; testText = "Not signed in yet: use Sign in first."; testDetail = testText; return; }
        testState = "testing"; testText = "Testing…";
        _step(1, "Client ID", true, clientId.slice(0, 8) + "…");
        refreshChain(function(ok, why, det, step) {
            if (!ok) { _testFail(step || 2, _stepNames[step || 2], why, det); return; }
            _step(4, "XSTS token", true, "XUID " + auth.xuid + (auth.gtg ? ", " + auth.gtg : ""));
            loadProfile(function(ok2, why2, det2) {
                if (!ok2) { _testFail(5, "Profile", why2 || "no profile", det2); return; }
                _step(5, "Profile", true, gamertag + ", " + gamerscore + " G");
                xget(titlehubBase + "users/xuid(" + auth.xuid + ")/titles/titlehistory/decoration/achievement,image?maxItems=5", 2, "titlehistory (test)", function(s, j, t) {
                    if (s !== 200 || !j || !j.titles) { _testFail(6, "Title history", xblText(s, j, 6), detail(s, t)); return; }
                    _step(6, "Title history", true, j.titles.length + " recent titles");
                    testState = "ok";
                    testText = gamertag + "  ·  " + gamerscore + " G";
                    testDetail = "Connected as " + testText + ".\n\n" + _lines.join("\n");
                });
            });
        }, function(n, ok, info) { _step(n, _stepNames[n], ok, info); });
    }

    // OpenXBL: 1 the key, 2 your account (trying both API addresses), 3 your
    // titles. Three requests of the hour's 150.
    function testOpenxbl() {
        if (openxblKey === "") { testState = "fail"; testText = "Key: paste your OpenXBL API key first (xbl.io \u203A your dashboard)."; testDetail = testText; return; }
        if (openxblKey.length < 20) { testState = "fail"; testText = "Key: that's only " + openxblKey.length + " characters; an OpenXBL key is longer. Copy it again."; testDetail = testText; return; }
        testState = "testing"; testText = "Testing\u2026";
        _step(1, "Key", true, openxblKey.length + " characters, \u2026" + openxblKey.slice(-4));
        var tries = [openxblBase].concat(openxblBases.filter(function(b) { return b !== openxblBase; }));
        function account(i) {
            openxblBase = tries[i];
            oget("account", "account", function(s, j, t) {
                if ((s === 404 || s === 0) && i + 1 < tries.length) { _step(2, "Account", false, openxblBase + ": " + detail(s, t) + "; trying " + tries[i + 1]); account(i + 1); return; }
                _profileReply(s, j, t, function(ok, why, det) {
                    if (!ok) { _testFail(2, "Account", why || "no profile in the reply", det); return; }
                    _step(2, "Account", true, gamertag + ", " + gamerscore + " G, XUID " + auth.xuid);
                    oget("achievements/player/" + auth.xuid, "achievements/player/<xuid> (test)", function(s3, j3, t3) {
                        if (s3 !== 200 || !j3 || !j3.titles) { _testFail(3, "Title history", s3 === 429 ? t3 : xblText(s3, j3, 6), s3 === 429 ? "HTTP 429" : detail(s3, t3)); return; }
                        _step(3, "Title history", true, j3.titles.length + " titles");
                        storeTitles(j3);          // the test's read counts: no second request for the list
                        testState = "ok";
                        testText = gamertag + "  \u00B7  " + gamerscore + " G";
                        testDetail = "Connected as " + testText + (rateLeft >= 0 ? "  (" + rateLeft + " OpenXBL requests left this hour)" : "") + ".\n\n" + _lines.join("\n");
                        overviewAt = 0;
                    });
                });
            });
        }
        account(0);
    }

    // ── Pictures ─────────────────────────────────────────────────────────
    // Microsoft's image links, as loaded: https (title history sends http),
    // and store-images.s-microsoft.com asked for the width it's drawn at
    // (w>0; without one it sends the original, up to 3840x2160).
    function webImg(u, w) {
        // (http -> https only where that works: xboxImg.js)
        u = XI.secure(u);
        if (w > 0 && /^https:\/\/store-images\.(s-)?microsoft\.com\//.test(u) && !/[?&]w=/.test(u))
            u += (u.indexOf("?") < 0 ? "?" : "&") + "q=90&w=" + w;
        return u;
    }
    // Hero art for a title from Microsoft's catalog: by its Xbox title ID,
    // then (a 360 title) by its legacy marketplace ID (the history's bingId,
    // 66acd000-77fe-1000-9115-d802<title ID in hex>). Saved per title, found
    // or not (a miss is asked again after a week); the last 60 titles.
    // The header wants banner art, so less of it is cut away: the wide
    // purposes first, in this order; a square promotional picture (cropped)
    // and a screenshot only after them. Tall pictures never.
    readonly property var heroOrder: ["SuperHeroArt", "TitledHeroArt", "BrandedKeyArt", "Hero", "FeaturePromotionalSquareArt", "Screenshot"]
    // The best of a list of pictures, the catalog's ({ImagePurpose, Uri,
    // Width, Height}) or the title history's ({type, url}):
    // { url, purpose, rank, w, h } or null.
    function bestHero(imgs) {
        var best = null;
        for (var i = 0; i < (imgs || []).length; i++) {
            var im = imgs[i], p = String(im.ImagePurpose || im.type || ""), u = im.Uri || im.url || "", r = heroOrder.indexOf(p);
            var w = im.Width || 0, h = im.Height || 0;
            if (r < 0 || !u) continue;
            if (w > 0 && h > 0 && w < h) continue;
            if (!best || r < best.rank) best = { url: webImg(u, 1920), purpose: p, rank: r, w: w, h: h };
        }
        return best;
    }
    function pickHero(j) {
        var p = (j && j.Products || [])[0];
        return p ? bestHero(((p.LocalizedProperties || [])[0] || {}).Images || []) : null;
    }
    // The same product entry says what the game is: its description,
    // developer, publisher, release date, category and Store product ID
    // (for its xbox.com page). Kept with the hero (`about`).
    function pickAbout(j) {
        var p = (j && j.Products || [])[0];
        if (!p) return null;
        var lp = (p.LocalizedProperties || [])[0] || {}, mp = (p.MarketProperties || [])[0] || {}, pr = p.Properties || {};
        return { pid: String(p.ProductId || ""), title: String(lp.ProductTitle || ""),
                 desc: String(lp.ShortDescription || lp.ProductDescription || "").slice(0, 900),
                 dev: String(lp.DeveloperName || ""), pub: String(lp.PublisherName || ""),
                 rel: String(mp.OriginalReleaseDate || ""), genre: String(pr.Category || ""), shots: pickShots(lp.Images || []) };
    }
    // The Store's screenshots of the game (up to six, widest first).
    function pickShots(images) {
        var out = [], seen = {};
        for (var i = 0; i < images.length && out.length < 6; i++) {
            var im = images[i], u = webImg(im.Uri, 1280);
            if (im.ImagePurpose !== "Screenshot" || !u || seen[u] || (im.Width || 0) < (im.Height || 0)) continue;
            seen[u] = true; out.push(u);
        }
        return out;
    }
    // What's known about the open title (pickAbout), or null.
    property var gameAbout: null
    // Its page on xbox.com: by Store product ID when the catalog has the
    // game, else a search for its name.
    function storeUrl(name) {
        var a = gameAbout;
        if (a && a.pid) return "https://www.xbox.com/games/store/" + (String(a.title || name || "game").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "") || "game") + "/" + a.pid;
        return "https://www.xbox.com/search?q=" + encodeURIComponent(name || "");
    }
    // ── Xbox Cloud Gaming: is this title in it? ("Play with streaming") ──
    // Asked only when the streaming pop-up opens on an Xbox game, for the
    // row that opens the game itself in Better xCloud. Two public reads,
    // neither OpenXBL's: the title's product id (the catalog lookup above:
    // the open game's when it is loaded, else kept with its art, a week),
    // and Game Pass' list of every cloud game (kept a day, "Xbox: cloud
    // list"). done(productId, inCloud): "" / false when either couldn't be
    // read or the title isn't listed.
    readonly property string cloudListUrl: "https://catalog.gamepass.com/sigls/v2?id=29a81209-df6f-41fd-a528-2ae6b91f719c&language=en-us&market=US"
    readonly property int cloudListMs: 24 * 3600 * 1000
    function cloudList(done) {
        var c = memGet("Xbox: cloud list", null);
        if (c && c.ids && c.ids.length > 0 && Date.now() - c.at < cloudListMs) { done(c.ids); return; }
        var xhr = new XMLHttpRequest();
        xhr.open("GET", cloudListUrl, true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            var ids = xhr.status === 200 ? StreamPlan.parseCloudList(xhr.responseText || "") : [];
            console.log("[stream] Xbox Cloud Gaming's list -> " + xhr.status + " (" + ids.length + " games)");
            if (ids.length > 0) memSet("Xbox: cloud list", { at: Date.now(), ids: ids });
            // (a failed read: yesterday's list, if there is one, is better than none)
            done(ids.length > 0 ? ids : c && c.ids ? c.ids : []);
        };
        xhr.send();
    }
    function cloudCheck(titleId, done) {
        function withPid(pid) {
            if (!StreamPlan.validProductId(pid)) { console.log("[stream] no product id for title " + titleId + ": Better xCloud opens as the app"); done("", false); return; }
            cloudList(function(ids) {
                var yes = StreamPlan.inCloudList(ids, pid);
                console.log("[stream] title " + titleId + " is product " + pid + ": " + (yes ? "in" : ids.length > 0 ? "not in" : "no list to look in:") + " Xbox Cloud Gaming" + (yes ? "" : " (Better xCloud opens as the app)"));
                done(pid, yes);
            });
        }
        if (gameAbout && gameAbout.pid && showing(titleId)) { withPid(String(gameAbout.pid)); return; }
        catalogArt(titleId, "", function(e) { withPid(e && e.about && e.about.pid ? String(e.about.pid) : ""); });
    }

    // done(entry): { hero, about }
    function catalogArt(titleId, bing, done) {
        var m = memGet("Xbox: art", {}) || {}, c = m[titleId];
        // Saved before build 196 (no `about`): asked once more.
        // (or before 199: no record of which kind of picture the hero is)
        // (or before 209: no Store screenshots)
        if (c && c.about !== undefined && c.heroP !== undefined && (c.about === null || c.about.shots !== undefined) && (c.about || c.hero !== "" || Date.now() - c.at < 7 * 86400000)) { done(c); return; }
        var tries = [["XboxTitleId", String(titleId)]];
        if (bing) tries.push(["LegacyXboxProductId", String(bing)]);
        function save(h, about) {
            var mm = memGet("Xbox: art", {}) || {};
            mm[titleId] = { at: Date.now(), hero: h ? h.url : "", heroP: h ? h.purpose : "", heroR: h ? h.rank : 99, heroW: h ? h.w : 0, heroH: h ? h.h : 0, about: about || null };
            var keys = Object.keys(mm).sort(function(a, b) { return mm[b].at - mm[a].at; });
            for (var i = 60; i < keys.length; i++) delete mm[keys[i]];
            memSet("Xbox: art", mm);
            done(mm[titleId]);
        }
        function next(i) {
            if (i >= tries.length) { save(null, null); return; }
            var url = catalogBase + "v7.0/products/lookup?alternateId=" + tries[i][0] + "&value=" + encodeURIComponent(tries[i][1])
                    + "&market=US&languages=en-US&fieldsTemplate=details&top=1&MS-CV=DGU1mcuYo0WMMp+F.1";
            var xhr = new XMLHttpRequest();
            xhr.open("GET", url, true);
            xhr.onreadystatechange = function() {
                if (xhr.readyState !== XMLHttpRequest.DONE) return;
                var text = xhr.responseText || "", hero = null, about = null;
                try { var j = JSON.parse(text); hero = pickHero(j); about = pickAbout(j); } catch (e) { hero = null; about = null; }
                console.log("[xbox] catalog for " + titleId + " by " + tries[i][0] + " -> " + xhr.status + " (" + text.length + " bytes)"
                            + (about ? ": " + (about.title || about.pid) + (hero ? ", " + hero.purpose + (hero.w ? " " + hero.w + "x" + hero.h : "") : ", no banner art") : ": no product"));
                if (about) save(hero, about); else next(i + 1);
            };
            xhr.send();
        }
        next(0);
    }

    // ── Titles ───────────────────────────────────────────────────────────
    // Title history -> games (kept with when it was read).
    // An Xbox 360 (or 360 Arcade) title: by media type, the achievement
    // contract (sourceVersion 1) or a device list of only "Xbox360".
    function is360(x) { return kind360(x).is; }
    // Which kind a title is, and the field that said so (shown in the
    // diagnostics). A title played on 360 and later on One/Series keeps its
    // 360 achievements; its devices list then says "Xbox360","XboxOne",...
    // and it has no Store package (pfn null). 360 title IDs also start with
    // two publisher letters in hex (4D53.... "MS", 4253.... "BS").
    function kind360(x) {
        var mt = String(x.mediaItemType || ""), devs = x.devices || [], a = x.achievement || {}, sv = a.sourceVersion;
        var hex = ("00000000" + (Number(x.titleId) >>> 0).toString(16).toUpperCase()).slice(-8);
        var c1 = parseInt(hex.slice(0, 2), 16), c2 = parseInt(hex.slice(2, 4), 16);
        var letters = c1 >= 65 && c1 <= 90 && c2 >= 65 && c2 <= 90;
        var has360 = devs.indexOf("Xbox360") >= 0;
        if (mt === "Xbox360Game" || mt === "XboxArcadeGame") return { is: true, why: "mediaItemType " + mt };
        if (sv === 1) return { is: true, why: "achievement.sourceVersion 1" };
        if (sv === 2) return { is: false, why: "achievement.sourceVersion 2" };
        if (has360 && devs.every(function(d) { return d === "Xbox360"; })) return { is: true, why: "devices Xbox360 only" };
        if (has360 && x.pfn === null) return { is: true, why: "Xbox360 in devices, pfn null" + (letters ? ", 360-style ID " + hex : "") };
        return { is: false, why: has360 ? "pfn " + x.pfn : "devices " + (devs.join("/") || "none") };
    }
    function snippetN(t, n) { t = redact(t).replace(/\s+/g, " ").trim(); return t.length > n ? t.slice(0, n) + "…" : t; }
    function storeTitles(j) {
        var out = [], logged360 = false, loggedModern = false, logged360n = 0;
        var seen = memGet(seenKey, {}) || {};
        for (var i = 0; i < j.titles.length; i++) {
            var x = j.titles[i], a = x.achievement || {};
            if (!(a.totalGamerscore > 0) && !(a.currentAchievements > 0)) continue;   // apps, games without achievements
            var img = x.displayImage || "";
            var imgs = x.images || [];
            for (var k = 0; k < imgs.length; k++) if (imgs[k].type === "BoxArt" || imgs[k].type === "Poster") { img = imgs[k].url; break; }
            var bh = bestHero(imgs), hero = bh ? bh.url : "";
            var k3 = kind360(x);
            var devs = x.devices || [];
            var last = x.titleHistory ? Date.parse(x.titleHistory.lastTimePlayed) : 0;
            // hu/ht/hg/hgt/hpct: the title history's own numbers, never
            // changed. unlocked/total/gs/gsTotal/pct: what's shown (applySeen).
            out.push(applySeen({ titleId: parseInt(x.titleId) || 0, name: x.name || "", image: img, hero: hero, devices: devs.join(", "),
                       hu: a.currentAchievements || 0, ht: a.totalAchievements || 0,
                       hg: a.currentGamerscore || 0, hgt: a.totalGamerscore || 0,
                       hpct: Math.round(a.progressPercentage || (a.totalGamerscore > 0 ? a.currentGamerscore * 100 / a.totalGamerscore : 0)),
                       lastPlayed: isNaN(last) ? 0 : last, bing: x.bingId || "", heroP: bh ? bh.purpose : "", heroR: bh ? bh.rank : 99,
                       v: k3.is ? 1 : 2, why: k3.why }, seen));
            // One raw entry of each kind, so the real shape can be read in lastrun.log.
            if (k3.is && !logged360) { logged360 = true; console.log("[xbox] title entry (360): " + snippetN(JSON.stringify(x), 300)); }
            if (!k3.is && !loggedModern) { loggedModern = true; console.log("[xbox] title entry (modern): " + snippetN(JSON.stringify(x), 300)); }
            // Every title that was on a 360: its kind, why, and the fields that decide it (first 12).
            if ((x.devices || []).indexOf("Xbox360") >= 0 && logged360n < 12) {
                logged360n++;
                console.log("[xbox] title " + x.titleId + " " + (x.name || "") + ": " + (k3.is ? "360" : "modern") + " (" + k3.why + ")  pfn " + x.pfn
                            + "  mediaItemType " + x.mediaItemType + "  devices " + JSON.stringify(x.devices) + "  achievement " + JSON.stringify(x.achievement || null));
            }
        }
        out.sort(function(p, q) { return q.lastPlayed - p.lastPlayed; });
        games = out; gamesRev++;
        memSet("Xbox: titles", out);
        overviewAt = Date.now(); memSet("Xbox: titles at", overviewAt);
        overviewState = 2;
        console.log("[xbox] titles: " + out.length + " with achievements, " + totalGs + " G");
    }
    // What a title's list entry shows: the title history's numbers, raised
    // (never lowered) by what its own achievement list showed when its
    // Progress page was last read ("Xbox: seen": unlocked, total, Gamerscore
    // earned and possible). Totals the history leaves at 0 (it often does for
    // 360 titles) come from that list too.
    readonly property string seenKey: "Xbox: seen"
    function applySeen(g, seen) {
        var s = (seen || {})[g.titleId] || {};
        g.unlocked = Math.max(g.hu || 0, s.n || 0);
        g.total    = Math.max(g.ht || 0, s.total || 0);        // 0: not known (the list then shows the unlocked count alone)
        g.gs       = Math.max(g.hg || 0, s.gs || 0);
        g.gsTotal  = Math.max(g.hgt || 0, s.gsTotal || 0, g.gs);
        g.pct      = g.gs > (g.hg || 0) || g.gsTotal > (g.hgt || 0) ? (g.gsTotal > 0 ? Math.round(g.gs * 100 / g.gsTotal) : 0) : (g.hpct || 0);
        return g;
    }
    function loadOverview(force) {
        reload();
        if (!configured || overviewState === 1) return;
        if (!force && overviewState === 2 && Date.now() - overviewAt < refreshMs) return;
        if (useOpenxbl && !auth.xuid) { loadProfile(function(ok, why) { if (ok) xbox.loadOverview(force); else { xbox.overviewState = 3; xbox.overviewNote = "Account: " + (why || "no XUID"); } }); return; }
        var hadGames = games.length > 0;
        overviewState = 1; overviewNote = "";
        function titlesReply(s, j, t) {
            if (s !== 200 || !j || !j.titles) {
                var why = "Title history: " + (s === -1 || s === 429 ? t : xblText(s, j, 6)) + (s > 0 && s !== 429 ? "  (" + detail(s, t) + ")" : "");
                // A 429 (or any failure) keeps what was saved on screen.
                overviewState = hadGames ? 2 : 3; overviewNote = why;
                return;
            }
            storeTitles(j);
        }
        if (useOpenxbl) oget("achievements/player/" + auth.xuid, "achievements/player/<xuid> (titles)", titlesReply);
        else xget(titlehubBase + "users/xuid(" + auth.xuid + ")/titles/titlehistory/decoration/achievement,image?maxItems=1000", 2, "titlehistory", titlesReply);
        if (gamerscore < 0 || Date.now() - profileAt > profileMs) loadProfile();
    }
    function gameOf(id) {
        for (var i = 0; i < games.length; i++) if (games[i].titleId === id) return games[i];
        return null;
    }
    function appIdForTitle(t) {
        if (!signedIn || !t) return 0;
        var k = cheevosData.titleKey(t);
        for (var i = 0; i < games.length; i++) if (cheevosData.titleKey(games[i].name) === k) return games[i].titleId;
        return 0;
    }

    // ── One title, for the Progress page ─────────────────────────────────
    // Is the page still this title's? (Another title, or a Steam or RA game,
    // may have been opened while a reply was on its way.)
    function showing(titleId) { return gameTitleId === titleId && cheevosData.pageKey === "xbox:" + titleId; }
    // name: the game's name when it isn't in your title history (opened
    // from a friend's unlock).
    function loadGame(titleId, force, name) {
        gameTitleId = titleId; gameState = 1;
        cheevosData.pageKey = "xbox:" + titleId;
        var cd = cheevosData, g = gameOf(titleId);
        cd.currentGameID = 0;
        cd.filterMode = "all"; cd.typeFilter = "all"; cd.setFilter = "all"; cd.sortMode = "default"; cd.sortReverse = false;
        cd.subsetNames = []; cd.unofficialState = 0; cd.unofficialCount = 0;
        cd.statusText = "Loading…";
        cd.raGameCheevos.clear(); cd.filteredCheevos = [];
        var det = { "Source": "xbox", "TitleID": titleId, "ID": "xbox:" + titleId,
                    "Title": g ? g.name : (name || ""), "ImageIcon": "", "ConsoleName": g ? (g.v === 1 ? "Xbox 360" : "Xbox") : "Xbox",
                    "Header": g ? webImg(g.image, 600) : "", "Hero": g ? (g.hero ? webImg(g.hero, 1920) : webImg(g.image, 600)) : "",
                    "HeroIsBox": !!g && !g.hero, "HeroPurpose": g && g.hero ? (g.heroP || "title history") : "BoxArt (blurred)", "HeroW": 0, "HeroH": 0,
                    "Playtime": 0, "LastPlayed": g ? g.lastPlayed : 0,
                    "NumAchievements": g ? g.total : 0, "NumAwardedToUser": g ? g.unlocked : 0, "NumAwardedToUserHardcore": 0,
                    "PossibleScore": g ? g.gsTotal : 0, "ScoreAchieved": g ? g.gs : 0, "Award": "", "AwardDate": "",
                    "FirstUnlock": 0, "LatestUnlock": 0, "RarestPct": 0, "RarestTitle": "", "Loaded": false };
        cd.currentGameDetails = det;
        // No hero art in the title history: Microsoft's catalog, once per
        // title (saved); until then the box art, blurred, stands in.
        // The same lookup says what the game is (its Welcome tab's About).
        gameAbout = null;
        if (g) catalogArt(titleId, g.bing, function(e) {
            if (!showing(titleId)) return;
            gameAbout = e.about || null;
            // The catalog's picture when it's a better kind of banner than
            // the title history's (or the history has none).
            var h = e.hero || "";
            var mine = g.hero ? (g.heroR !== undefined ? g.heroR : 1) : 99;
            if (h === "" || !(e.heroR < mine)) return;
            var set = { Hero: h, HeroIsBox: false, HeroPurpose: e.heroP + " (catalog)", HeroW: e.heroW || 0, HeroH: e.heroH || 0 };
            var c = JSON.parse(JSON.stringify(cd.currentGameDetails));
            for (var k in set) { det[k] = set[k]; c[k] = set[k]; }
            cd.currentGameDetails = c;
        });
        var v360 = g && g.v === 1;
        dropOldKeys();
        var cached = force ? null : (_ach[titleId] || (memGet(achKey, {}) || {})[titleId]);
        // An empty saved list is never a result (build 190 saved some).
        if (cached && !(cached.list && cached.list.length > 0)) cached = null;
        var note = "";
        function fill(s, j, t) {
            if (!showing(titleId)) { console.log("[xbox] dropped a late reply for title " + titleId + " (the page shows " + cd.pageKey + ")"); return; }
            if ((s !== 200 || !j || !j.achievements) && cached) { note = s === 429 ? t : ""; j = { achievements: cached.list }; s = 200; }
            if (s !== 200 || !j || !j.achievements) {
                gameState = 3; cd.statusText = s === -1 || s === 429 ? t : xblText(s, j, 7) + "  (" + detail(s, t) + ")";
                if (gameDiag === "") gameDiag = diagText(titleId, g, ["reply → " + s + " · " + String(t || "").length + " bytes · no list · " + snippetN(t, 160)]);
                cd.statusText += "\n\n" + gameDiag;
                return;
            }
            // For telling a base game's achievements from its add-ons' (the
            // console's Mythic counts the base game only; docs/CONSOLE_AUDIT.md):
            // what fields an achievement has here, and how the list splits by
            // productId. Logged once per title opened.
            if (j.achievements.length > 0 && j.achievements[0].progressState !== undefined) {
                var pids = {}, a0 = j.achievements[0];
                for (var pi = 0; pi < j.achievements.length; pi++) { var pk = String(j.achievements[pi].productId || "none"); pids[pk] = (pids[pk] || 0) + 1; }
                console.log("[xbox] achievement fields for " + titleId + ": " + Object.keys(a0).sort().join(",")
                            + "  ·  by productId: " + JSON.stringify(pids)
                            + "  ·  platforms " + JSON.stringify(a0.platforms || null) + "  achievementType " + a0.achievementType);
            }
            var list = [], first = 0, latest = 0, rarest = 101, rarestTitle = "", n = 0, gs = 0, gsAll = 0;
            for (var i = 0; i < j.achievements.length; i++) {
                var a = j.achievements[i], earned = 0, pts = 0, icon = "", r = 0, tile = false;
                // Xbox 360 rows (contract 1) have unlocked/gamerscore; later ones progressState/rewards.
                if (a.progressState === undefined && (a.unlocked !== undefined || a.gamerscore !== undefined)) {
                    earned = a.unlocked || a.unlockedOnline ? plausibleTime(a.timeUnlocked) : 0;
                    pts = parseInt(a.gamerscore) || 0;
                    // Xbox 360 tiles: built from the title and image ids, in hex
                    // (the classic Xbox Live tile URL); else the game's own image.
                    var ma3 = a.mediaAssets || [];
                    for (var k3 = 0; k3 < ma3.length; k3++) if (ma3[k3].type === "Icon") { icon = ma3[k3].url; break; }
                    if (icon === "" && a.imageId !== undefined)
                        icon = "https://image-ssl.xboxlive.com/global/t." + Number(a.titleId || titleId).toString(16) + "/ach/0/" + Number(a.imageId).toString(16);
                    if (icon === "") icon = det.Header || "";
                    icon = webImg(icon, 0); tile = true;   // marked in BadgeName (the list model's roles are fixed)
                    if (a.rarity && a.rarity.currentPercentage !== undefined) r = Math.round(parseFloat(a.rarity.currentPercentage) * 100) / 100;      // two decimals, as the console shows
                } else {
                    earned = a.progressState === "Achieved" ? (Date.parse(a.progression && a.progression.timeUnlocked) || 1) : 0;
                    var rw = a.rewards || [];
                    for (var k = 0; k < rw.length; k++) if (rw[k].type === "Gamerscore") pts += parseInt(rw[k].value) || 0;
                    var ma = a.mediaAssets || [];
                    for (k = 0; k < ma.length; k++) if (ma[k].type === "Icon") { icon = webImg(ma[k].url, 0); break; }
                    if (a.rarity && a.rarity.currentPercentage !== undefined) r = Math.round(parseFloat(a.rarity.currentPercentage) * 100) / 100;      // two decimals, as the console shows
                }
                var secret = a.isSecret && !earned;
                list.push({ "Title": secret ? "Secret achievement" : (a.name || ""),
                            "Description": secret ? "Keep playing to unlock this secret achievement."
                                         : (earned ? (a.description || a.lockedDescription || "") : (a.lockedDescription || a.description || "")),
                            "Points": pts, "TrueRatio": 0, "BadgeName": tile ? "x360tile" : "", "Key": String(a.id !== undefined ? a.id : ""),
                            "Icon": icon, "IconLocked": icon, "DisplayOrder": i, "DateEarned": earned, "Hardcore": false,
                            "Rarity": r > 0 ? r : 0, "Type": "", "Set": "", "Hidden": !!a.isSecret, "Secret": secret, "Source": "xbox" });
                gsAll += pts;
                if (earned) {
                    n++; gs += pts;
                    if (earned > 1) { if (first === 0 || earned < first) first = earned; if (earned > latest) latest = earned; }
                    if (r > 0 && r < rarest) { rarest = r; rarestTitle = a.name; }
                }
            }
            list.sort(function(p, q) {
                if (p.DateEarned > 0 && q.DateEarned === 0) return -1;
                if (p.DateEarned === 0 && q.DateEarned > 0) return 1;
                if (p.DateEarned > 0 && q.DateEarned > 0) return q.DateEarned - p.DateEarned;
                return p.DisplayOrder - q.DisplayOrder;
            });
            var d = det;
            // The header never shows less than the title history does. If the
            // list read here has fewer unlocked (or less Gamerscore) than the
            // history says, the history's figures stand and a note says so.
            var hu = g ? (g.hu || 0) : 0, hg = g ? (g.hg || 0) : 0, ht = g ? (g.ht || 0) : 0, hgt = g ? (g.hgt || 0) : 0;
            var differ = "";
            if (g) {
                console.log("[xbox] " + (g.name || titleId) + ": history " + hu + "/" + ht + " " + hg + "G, " + (note !== "" ? "earned list " : "merged ") + n + "/" + list.length + " " + gs + "G"
                            + (hu > n || hg > gs ? "  (history is higher: shown in the header)" : n > hu || gs > hg ? "  (the list is higher: shown in the games list)" : ""));
                if (hu > n || hg > gs) differ = "Xbox history: " + Math.max(hu, n) + " unlocked, " + Math.max(hg, gs) + " G (this list: " + n + ", " + gs + " G)";
            }
            d.NumAchievements = Math.max(list.length, ht); d.NumAwardedToUser = Math.max(n, hu); d.ScoreAchieved = Math.max(gs, hg); d.PossibleScore = Math.max(gsAll, hgt) || d.PossibleScore;
            // Earned ones only (an Xbox 360 game whose whole list Xbox didn't
            // send): not "every achievement unlocked"; progress by Gamerscore.
            d.Partial = note !== "";
            if (d.Partial) d.PossibleScore = Math.max(gsAll, hgt, g ? g.gsTotal : 0);
            // History figures in the header: its percent too (as the games list shows).
            d.PctShown = differ !== "" && g ? g.pct : -1;
            d.FirstUnlock = first; d.LatestUnlock = latest; d.RarestPct = rarest <= 100 ? rarest : 0; d.RarestTitle = rarestTitle;
            if (d.Title === "" && j.achievements[0] && j.achievements[0].titleAssociations) d.Title = j.achievements[0].titleAssociations[0].name;
            d.Loaded = true;
            cd.currentGameDetails = JSON.parse(JSON.stringify(d));
            cd.raGameCheevos.append(list);
            if (list.length === 0 && gameDiag === "") gameDiag = diagText(titleId, g, ["An empty list was shown without a reply logged (status " + s + ", " + String(t || "").length + " bytes)"]);
            if (list.length > 0) gameDiag = "";
            cd.statusText = list.length === 0 ? "No achievements for this game\n\n" + gameDiag : "";
            cd.rebuildFilteredCheevos();
            gameState = 2;
            // What was just read is kept beside the title history's numbers
            // (never over them): the list entry shows the higher of the two.
            var gg = gameOf(titleId);
            if (gg && list.length > 0) {
                var seen = memGet(seenKey, {}) || {};
                seen[titleId] = { n: n, total: note === "" ? list.length : 0, gs: gs, gsTotal: note === "" ? gsAll : 0, at: Date.now() };
                var sk = Object.keys(seen).sort(function(a, b) { return seen[b].at - seen[a].at; });
                for (var si = 200; si < sk.length; si++) delete seen[sk[si]];
                memSet(seenKey, seen);
                var before = gg.unlocked + "/" + gg.total + "/" + gg.gs + "/" + gg.gsTotal;
                applySeen(gg, seen);
                if (before !== gg.unlocked + "/" + gg.total + "/" + gg.gs + "/" + gg.gsTotal) { gamesRev++; memSet("Xbox: titles", games); }
            }
            gameNote = note !== "" && differ !== "" ? note + "  ·  " + differ : note !== "" ? note : differ;
        }
        gameNote = ""; gameDiag = "";
        if (useOpenxbl) { loadRoutes(titleId, g, fill, function(n) { note = n; }, !!force, cached); return; }
        var url = v360 ? achBase + "users/xuid(" + auth.xuid + ")/titleachievements?titleId=" + titleId + "&maxItems=1000"
                       : achBase + "users/xuid(" + auth.xuid + ")/achievements?titleId=" + titleId + "&maxItems=1000";
        var mlabel = v360 ? "titleachievements (360)" : "achievements";
        xget(url, v360 ? 1 : 2, mlabel, function(s, j, t) {
            var l = s === 200 ? extractAch(j, t) : null;
            if (l && l.length > 0) saveAch(titleId, l);
            else gameDiag = diagText(titleId, g, [attemptLine(mlabel, s, t, l, false)]);
            fill(s, l ? { achievements: l } : j, t);
        });
    }
    // Every page of an achievements list (Xbox pages them, 32 by default:
    // pagingInfo.continuationToken), at most 4 pages; a page is only asked
    // for when the one before it brought achievements.
    // done(status, list or null, text of the first reply)
    function ogetAll(path, label, done) {
        var all = [], pages = 0, firstText = null;
        function page(tok) {
            oget(path + (tok ? (path.indexOf("?") < 0 ? "?" : "&") + "continuationToken=" + encodeURIComponent(tok) : ""), label + (tok ? " (page " + (pages + 1) + ")" : ""), function(s, j, t) {
                if (firstText === null) firstText = String(t || "");
                var l = s === 200 ? extractAch(j, t) : null;
                if (!l) { done(all.length ? 200 : s, all.length ? all : null, firstText); return; }
                all = all.concat(l); pages++;
                var pi = (j && (j.pagingInfo || (j.content && j.content.pagingInfo))) || {};
                var next = pi.continuationToken;
                if (next && pages < 4 && l.length > 0) page(next); else done(200, all, firstText);
            });
        }
        page("");
    }
    // An unlock time Xbox 360 data can be trusted with: placeholders (2002,
    // 1752) and future dates count as "unlocked, date unknown" (1).
    function plausibleTime(t) {
        var ms = Date.parse(t);
        if (isNaN(ms) || ms < Date.UTC(2005, 10, 1) || ms > Date.now() + 86400000) return 1;
        return ms;
    }

    // ── Reading a reply, whatever its wrapping ───────────────────────────
    // The achievements array from: a bare array; achievements, Achievements,
    // items, Items; titles[0].achievements; any of those under content /
    // Content, nested, or as a JSON string inside the JSON; and, failing all
    // that, the raw text. Keys come back with a lower-case first letter
    // (Name → name), so contract 1 and 2 fields read the same way.
    function extractAch(j, t) {
        function dig(o, d) {
            if (d > 6 || o === null || o === undefined) return null;
            if (typeof o === "string") {
                var str = o.trim(), c = str.charAt(0);
                if (c !== "{" && c !== "[") return null;
                try { return dig(JSON.parse(str), d + 1); } catch (e) { return null; }
            }
            if (Array.isArray(o)) return o;
            if (typeof o !== "object") return null;
            var ks = ["achievements", "Achievements", "items", "Items"];
            for (var i = 0; i < ks.length; i++) if (o[ks[i]] !== undefined) { var r = dig(o[ks[i]], d + 1); if (r) return r; }
            var ts = o.titles || o.Titles;
            if (ts && ts[0]) { var r2 = dig(ts[0].achievements || ts[0].Achievements, d + 1); if (r2) return r2; }
            if (o.content !== undefined) return dig(o.content, d + 1);
            if (o.Content !== undefined) return dig(o.Content, d + 1);
            return null;
        }
        var l = dig(j, 0);
        if (!l && t) l = dig(String(t), 0);
        if (!l) return null;
        return l.filter(function(a) { return a !== null && typeof a === "object" && !Array.isArray(a); }).map(lowerKeys);
    }
    function lowerKeys(a) {
        var o = {};
        for (var k in a) { var lk = k.charAt(0).toLowerCase() + k.slice(1); if (o[lk] === undefined || lk === k) o[lk] = a[k]; }
        return o;
    }

    // ── Diagnostics ──────────────────────────────────────────────────────
    // Shown on the Progress page whenever a title's list is empty, whatever
    // the reason, and logged: the build, the title and why it counts as 360
    // or modern, then one line per request (route, status, size, achievements
    // read, the start of the reply) or why nothing was asked.
    property string gameDiag: ""
    function diagText(titleId, g, lines) {
        var head = "Diagnostics · build " + BuildInfo.build + " · title " + titleId
                 + (g ? " · " + (g.v === 1 ? "Xbox 360" : "modern") + " (" + (g.why || "title list read before build 192: refresh it") + ")"
                      + " · title list: " + (g.hu !== undefined ? g.hu : g.unlocked) + "/" + (g.hu !== undefined ? g.ht : g.total) + ", " + (g.hu !== undefined ? g.hg : g.gs) + "/" + (g.hu !== undefined ? g.hgt : g.gsTotal) + " G"
                      : " · not in the title list");
        return [head].concat(lines).join("\n");
    }
    function attemptLine(route, s, t, list, expect) {
        var n = list ? list.length : 0;
        var body = String(t || "");
        return route + " → " + (s === -1 ? "not sent" : s) + " · " + body.length + " bytes · "
             + (list ? n + " read" : "no list") + (s === 200 && list && n === 0 && expect ? " (empty, but the title list says it has achievements: counted as a failure)" : "")
             + " · " + (snippetN(body, 160) || "(empty body)");
    }
    function logDiag(text) { text.split("\n").forEach(function(l) { console.log("[xbox] " + l); }); }
    function hhmm(ms) { return Qt.formatTime(new Date(ms), "hh:mm"); }

    // ── Saved state (keys bumped in build 192: 190/191 saved empty lists) ──
    readonly property string achKey: "Xbox: ach2"
    readonly property string failKey: "Xbox: fail2"
    readonly property string routeKey: "Xbox: route2"
    readonly property var achKeys: ["Xbox: ach", "Xbox: 360 fail", "Xbox: 360 route", "Xbox: ach2", "Xbox: fail2", "Xbox: route2"]
    function dropOldKeys() {
        ["Xbox: ach", "Xbox: 360 fail", "Xbox: 360 route"].forEach(function(k) { if (api.memory.has(k)) { api.memory.unset(k); console.log("[xbox] dropped old saved data: " + k); } });
    }

    // ── A title's achievements through OpenXBL ───────────────────────────
    // Routes (all under /v2/):
    //   modern        achievements/player/<xuid>/<id>: Xbox One/Series/PC lists.
    //                 For a 360 title it answers 200 with an empty list.
    //   x360          achievements/x360/<xuid>/title/<id>: a 360 title's EARNED
    //                 achievements (real unlocked state and dates);
    //   x360-max      the same with ?maxItems=1000, asked only when x360 said
    //                 200 with nothing in it;
    //   player-title  achievements/player/<xuid>/title/<id>: a 360 title's
    //                 whole list (placeholder unlocked flags).
    // 360 titles: x360 → (x360-max) → player-title → modern; modern titles:
    // modern → x360 → player-title (so a title taken for modern that's really
    // 360 still gets there). A 200 with nothing in it, when the title list
    // says the game has achievements, is a failure, not a result. At most 3
    // requests per load or Retry; what worked is remembered per OpenXBL
    // address and kind; a title where everything failed isn't asked again for
    // an hour unless you Retry. Nothing empty is ever saved.
    function loadRoutes(titleId, g, fill, setNote, force, cached) {
        var cd = cheevosData, v360 = !!g && g.v === 1;
        var expect = !g || g.total > 0 || g.unlocked > 0 || g.gsTotal > 0;
        function stop(lines, msg) {
            if (!showing(titleId)) { console.log("[xbox] dropped a late result for title " + titleId + " (the page shows " + cd.pageKey + ")"); return; }
            gameDiag = diagText(titleId, g, lines);
            logDiag(gameDiag);
            if (cached) { console.log("[xbox] showing the saved list for " + titleId); fill(200, { achievements: cached.list }, ""); return; }
            gameState = 3;
            cd.statusText = msg + "\n\n" + gameDiag;
        }
        if (!auth.xuid) { stop(["Nothing was asked: the account (XUID) hasn't been read yet"], "No achievements: not signed in to OpenXBL yet."); return; }
        if (cached && g && g.lastPlayed <= cached.at) {
            console.log("[xbox] achievements for " + titleId + " from the cache (" + cached.list.length + ", saved " + hhmm(cached.at) + ", not played since)");
            if (cached.note) setNote(cached.note);
            fill(200, { achievements: cached.list }, "");
            return;
        }
        if (Date.now() < limitUntil) { stop(["Nothing was asked: rate limited (" + limitText() + ")"], "No achievements came back for this game."); return; }
        var fails = memGet(failKey, {}) || {}, f = fails[titleId];
        if (!force && f && Date.now() - f.at < 3600 * 1000) {
            stop(["Nothing was asked: every route failed at " + hhmm(f.at) + ", less than an hour ago (Retry asks again now). Then:"].concat(f.lines),
                 "No achievements came back for this game.");
            return;
        }
        var kind = v360 ? "360" : "modern";
        var won = ((memGet(routeKey, {}) || {})[openxblBase] || {})[kind] || "";
        var base = v360 ? ["x360", "player-title", "modern"] : ["modern", "x360", "player-title"];
        var queue = base.slice();
        if (won !== "") queue = [won].concat(base.filter(function(r) { return r !== won && !(won === "x360-max" && r === "x360"); }));
        var x = "achievements/x360/" + auth.xuid + "/title/" + titleId, xl = "achievements/x360/<xuid>/title/" + titleId;
        var paths = {
            "x360":         [x, xl],
            "x360-max":     [x + "?maxItems=1000", xl + "?maxItems=1000"],
            "player-title": ["achievements/player/" + auth.xuid + "/title/" + titleId, "achievements/player/<xuid>/title/" + titleId],
            "modern":       ["achievements/player/" + auth.xuid + "/" + titleId,       "achievements/player/<xuid>/" + titleId]
        };
        var got = {}, tried = {}, lines = [], used = 0, limited = false;
        lines.push("Asked (" + kind + " order" + (won ? ", " + won + " worked before" : "") + ", at most 3):");
        function remember(r) {
            var m = memGet(routeKey, {}) || {}, e = m[openxblBase] || {};
            if (e[kind] !== r) { e[kind] = r; m[openxblBase] = e; memSet(routeKey, m); console.log("[xbox] " + kind + " route for " + openxblBase + ": " + r); }
        }
        function earnedList() { return (got["x360"] && got["x360"].length) ? got["x360"] : (got["x360-max"] || []); }
        function finish() {
            var defs = got["player-title"] || [], earned = earnedList(), modern = got["modern"] || [];
            var list = null, n = "";
            if (modern.length > 0) { list = modern; remember("modern"); }
            else if (defs.length > 0) {
                var byId = {};
                for (var i = 0; i < earned.length; i++) byId[String(earned[i].id)] = earned[i];
                list = defs.map(function(d) {
                    var e = byId[String(d.id)], o = {};
                    for (var k in d) o[k] = d[k];
                    // The whole-list route's own unlocked flags are placeholders.
                    o.unlocked = !!e && !!(e.unlocked || e.unlockedOnline || e.unlocked === undefined);
                    o.unlockedOnline = false;
                    o.timeUnlocked = e ? e.timeUnlocked : "";
                    if (e && e.rarity && !o.rarity) o.rarity = e.rarity;
                    return o;
                });
                remember(earned.length ? (got["x360"] && got["x360"].length ? "x360" : "x360-max") : "player-title");
            } else if (earned.length > 0) {
                list = earned.map(function(e) { var o = {}; for (var k in e) o[k] = e[k]; if (o.unlocked === undefined) o.unlocked = true; return o; });
                n = "Locked achievements aren't available for this game";
                remember(got["x360"] && got["x360"].length ? "x360" : "x360-max");
            }
            if (list) {
                logDiag(diagText(titleId, g, lines));
                var ff = memGet(failKey, {}) || {};
                if (ff[titleId]) { delete ff[titleId]; memSet(failKey, ff); }
                setNote(n);
                saveAch(titleId, list, n);
                gameDiag = "";
                fill(200, { achievements: list }, "");
                return;
            }
            // A game the title list doesn't vouch for may really have none.
            if (!expect && Object.keys(tried).some(function(r) { return tried[r] === 200; })) {
                gameDiag = diagText(titleId, g, lines); logDiag(gameDiag);
                fill(200, { achievements: [] }, "");
                return;
            }
            if (!limited) {
                var m = memGet(failKey, {}) || {};
                m[titleId] = { at: Date.now(), lines: lines.slice(1) };
                memSet(failKey, m);
            }
            stop(lines, "No achievements came back for this game.");
        }
        function attempt() {
            // A full answer in hand: done. (The modern route's list, or the
            // whole 360 list once the earned route has been asked.)
            if ((got["modern"] || []).length) { finish(); return; }
            if ((got["player-title"] || []).length && (tried["x360"] !== undefined || tried["x360-max"] !== undefined)) { finish(); return; }
            // The earned 360 list in hand: only the whole list can add to it.
            if (earnedList().length) queue = queue.filter(function(r) { return r === "player-title" && tried[r] === undefined; });
            if (queue.length === 0) { finish(); return; }
            if (used >= 3) { lines.push("(stopped: 3 requests)"); finish(); return; }
            var r = queue.shift();
            used++;
            ogetAll(paths[r][0], paths[r][1], function(s, list, t) {
                tried[r] = s;
                var empty = s === 200 && list && list.length === 0;
                lines.push(attemptLine(r + "  " + paths[r][1], s, t, list, expect));
                if (s === 200 && list && list.length > 0) got[r] = list;
                // x360 came back 200 but empty: ask it again with maxItems (after the whole-list route).
                if (r === "x360" && (empty || (s === 200 && !list))) { var at = queue.indexOf("player-title"); queue.splice(at >= 0 ? at + 1 : 0, 0, "x360-max"); }
                if (s === 429) { limited = true; lines.push("(stopped: rate limited)"); finish(); return; }
                attempt();
            });
        }
        attempt();
    }
    // Retry (the empty page's button, or X): forget this title's saved list
    // and failure, then ask again now.
    function retryGame() {
        var id = gameTitleId;
        if (!id) return;
        [achKey, failKey].forEach(function(k) { var m = memGet(k, {}) || {}; if (m[id] !== undefined) { delete m[id]; memSet(k, m); } });
        var c = _ach; delete c[id]; _ach = c;
        console.log("[xbox] retry " + id + ": cleared what was saved for it");
        loadGame(id, true);
    }

    // A title's achievements, as read, with when: the last 20 titles opened.
    property var _ach: ({})
    property string gameNote: ""
    function saveAch(titleId, list, note) {
        if (!list || list.length === 0) { console.log("[xbox] not saving an empty list for " + titleId); return; }
        var m = memGet(achKey, {}) || {};
        m[titleId] = { at: Date.now(), list: list, note: note || "" };
        var keys = Object.keys(m).sort(function(a, b) { return m[b].at - m[a].at; });
        for (var i = 20; i < keys.length; i++) delete m[keys[i]];
        memSet(achKey, m);
        var c = _ach; c[titleId] = m[titleId]; _ach = c;
    }
}
