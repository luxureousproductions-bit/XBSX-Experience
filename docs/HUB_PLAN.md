# Hub plan: Social, Feed, Watch, Stats, Twitch, Discord

Research and options for the next big parts of the achievements pages. Nothing here is built. Everything must run on stock Pegasus FE: plain QML, `XMLHttpRequest`, `api.memory`. No server of ours, no secrets shipped in the theme.

How to read it: **Verified** means checked this round against the service's own documentation or a recorded response (linked under Sources). **Unverified** means from memory or from community clients, and has to be tested against a real account before anything is built on it. Mockups are in `docs/mockups/`.

## Summary

| # | Topic | Verdict | First step |
|---|---|---|---|
| 1 | Merged Social overview | Buildable. RA is there today; Steam costs 1 + 1 requests per 100 friends; Xbox depends on OpenXBL routes we haven't tested | Steam friends, then test OpenXBL's friends and presence routes on Esteban's key |
| 2 | "Friends who play" in a game | Buildable for RA (rankings) and Steam (1 request per friend, cached); Xbox costs 1 request per friend against 150 an hour | RA's game rankings as "Top players", then Steam |
| 3 | Feed tab | Steam news is the cheap, certain one (no key). RA: comments and recent awards. Xbox: no club feed; Xbox Wire stories and the Store's pictures | Steam news |
| 4 | Multiplayer (LFG) | Can't. Leave the tab out | none |
| 5 | Watch tab | The library's own video and screenshots: certain. Xbox captures and Twitch: possible, to test | Library media |
| 6 | Stats tab | Steam's per-game stats: certain. Xbox time played and friends rank: untested | Steam stats; move Stats to its own tab |
| 7 | Twitch | Buildable with the Device Code Grant. The user registers their own app once (a client ID to paste) | Settings rows and the sign-in |
| 8 | Discord | No sign-in is possible. A webhook the user pastes (post-only) and the read-only server widget are | Webhook |
| 9 | "Xbox test environment" | Not possible. Use the reference photos and recorded responses | `docs/reference/console/` (started) |

## 1. Social overview across RetroAchievements, Steam and Xbox

Mockup: `docs/mockups/mock_a_social_overview.jpg`.

### What each source has

| | Friends list | Presence ("playing now") | Recent unlocks |
|---|---|---|---|
| **RetroAchievements** | `API_GetUsersIFollow`, `API_GetUsersFollowingMe` (up to 500 per call). **Verified**, in use since build ~120 | `API_GetUserSummary`'s rich presence text, 1 request per person. In use | `API_GetUserRecentAchievements`, 1 request per person. In use (Social's feed: you plus up to 40 people) |
| **Steam** | `ISteamUser/GetFriendList` (key, the user's SteamID): `steamid`, `relationship`, `friend_since`. **Verified.** Needs the friends list public: a private one gives 401 | `ISteamUser/GetPlayerSummaries`, up to 100 SteamIDs per call: `personastate` (0 offline … 1 online, 3 away), and `gameid` / `gameextrainfo` while in a game. **Verified.** A private profile always reads offline | No friends feed in the Web API. Per friend and per game: `GetPlayerAchievements` (1 request per friend per game; fails for private profiles). So "recent unlocks" is only affordable for the games friends are in right now, or one game at a time (topic 2) |
| **Xbox (OpenXBL)** | A friends route exists in community clients (`friends`). **Unverified** path and shape | A presence route for friends exists in community clients. **Unverified** | An "activity feed" is mentioned by one OpenXBL-based tool. **Unverified**; Microsoft has been retiring the activity feed, so it may return little |

### Request budget

| Source | Cost to fill the page | Limit | Caching |
|---|---|---|---|
| RA | 1 (following) + 1 per person for unlocks, as today | RA's own rate limit; fine at 40 people | as today |
| Steam | 1 (friends) + 1 per 100 friends (summaries) | 100,000 a day per key | friends 1 h; presence 2 min while the page is open |
| Xbox | 1 (friends, probably with presence in it) + 1 (activity), if those routes work | **150 an hour**, shared with titles and achievements | friends 30 min; presence only on entering Social and on Refresh; never automatic |

Proposed OpenXBL budget per hour, so opening games never starves: profile 6, titles 4, friends and presence 4, activity 2, leaving 130 or so for achievements. The header already shows how many requests are left.

### One merged list: design

- **A source chip on every friend** (our placeholder chips, or the files in `assets/images/sources`).
- **The same person on several services** is two people to the APIs. Merge only when the user links them by hand ("This is the same person as…", saved in `api.memory`); never guess from names. A linked person shows both chips and the most recent presence.
- **Order:** playing now first (most recently started), then by last seen.
- **Rail:** Activity feed · Playing now (N) · Friends (N) · Leaderboard, with per-source toggles.
- **Leaderboard:** RA points among the people you follow (today); Gamerscore among Xbox friends if the friends route returns Gamerscore (**unverified**), which would also give the console's "Gamerscore leaderboard" rail entry.

### Options

| Option | What you get | Cost | Risk |
|---|---|---|---|
| A. Steam friends beside RA (no Xbox) | Two sources merged, playing now, Steam friends' current games | 2 requests | none: all verified |
| B. A + Xbox friends and presence | All three | + 1-2 OpenXBL requests per refresh | routes unverified; test first |
| C. B + cross-service linking | One card per person | no requests | UI work only |

Recommendation: A, then test B's routes with one diagnostic screen (like Xbox's Test connection: status, bytes, first 160 characters), then C.

## 2. Social inside a game: "Friends who play"

Mockup: `docs/mockups/mock_b_game_social.jpg`.

| Source | How | Requests | Notes |
|---|---|---|---|
| **RA** | No "which of my friends played this" call. `API_GetGameRankAndScore` gives the game's top players and latest masters (**verified** name in the docs' sidebar: "High Scores"); `API_GetUserGameRankAndScore` gives one user's rank | 1 for the top list; 1 per friend to place friends | "Top players" is honest and cheap; friends' ranks for the first 10-20 people you follow, cached a day |
| **Steam** | `IPlayerService/GetOwnedGames` for each friend (their games with `playtime_forever`, `rtime_last_played`). Works only for public profiles (**verified** privacy note) | 1 per friend, once a day, then every game page is free | With 100 friends: 100 requests on the first open, well inside the daily limit; do them in the background, 1 per second |
| **Xbox** | Each friend's title history (the same `achievements/player/<xuid>` call we use for you) has `lastTimePlayed` per title | 1 per friend | 20 friends = 20 of the hour's 150. Only on request ("Find friends who play"), cached a week |

Fallback where a source has no friends data: "Top players" (RA) or nothing (Steam, Xbox), never invented names.

Recommendation: build the page with "Playing now" (from topic 1's presence, free) and RA's top players first. Add Steam's owned-games pass. Xbox last, behind a button, because of the limit.

## 3. Feed tab

Mockup: `docs/mockups/mock_c_hub_tabs.jpg`.

| Source | What can fill it | Requests | Status |
|---|---|---|---|
| **Steam** | `ISteamNews/GetNewsForApp`: title, excerpt, link, date per item. The news interface needs no key | 1 per game, cached an hour | **Verified** fields (Valve's wiki); "no key" is from long use, not restated on the page we read |
| **RA** | The game's comment wall (`API_GetComments`), recent masteries and beaten awards (`API_GetRecentGameAwards`, site-wide: filter by game), your and your friends' unlocks in this game (already loaded) | 1-2 | Endpoint names **verified** in the docs' sidebar; parameters to read before building |
| **Xbox** | The console's feed is the game's official club. No route to it through OpenXBL is known (**unverified** either way). What we can show: Xbox Wire stories that name the game (already fetched for Home), and the Store's screenshots and description (catalog, already used for About) | 0 new | Honest label: "News", not "Feed" |

Cards follow the console's: the picture fills the card, source and age on top, text at the bottom. No likes, no polls (nothing to like or vote on).

Recommendation: ship Feed for Steam and RA games; for Xbox games show "News" only when a Wire story matches, else leave the tab out for that game rather than show an empty one.

## 4. Multiplayer tab (Looking for Group)

- Posting or reading LFG needs Microsoft's multiplayer and clubs services with the user's own sign-in; OpenXBL's key can't post, and nothing equivalent exists on Steam or RA.
- Repurposing options: netplay information (the theme knows nothing about a core's netplay), RA leaderboards for the game (already under Gaming › Leaderboards and a game's Progress).

Recommendation: no Multiplayer tab. A tab that can't do what its name says is worse than a missing one. RA leaderboards stay where they are.

## 5. Watch tab

| What | How | Status |
|---|---|---|
| **The game's own media from your library** | Pegasus assets: `video`, `screenshot`, `titlescreen`, `background`. A local video plays in QML `Video` (the theme already plays video snaps on Home and Game details) | Certain; only for games in your library |
| **RA's pictures** | `ImageIngame`, `ImageTitle`, `ImageBoxArt` (already loaded) | Certain |
| **Your Xbox captures** | OpenXBL has DVR routes for screenshots and game clips in community clients | **Unverified** paths; captures also expire on Microsoft's side. Clips are MP4 links: should play in `Video`, to test on Android |
| **Twitch streams of the game** | Topic 7. Shows thumbnails, titles, viewer counts | Needs Twitch connected |

What can play inside Pegasus:

- **Local files and plain MP4 links:** yes (in use).
- **HLS (a Twitch stream is HLS):** not something to rely on. Qt 5's QML video uses the platform's player; on Android that player can read HLS, on Windows and Linux it depends on installed codecs. One Qt forum thread asking exactly this has no answer. **Unverified.** And a Twitch stream's playlist URL isn't given out by the public API at all: getting one means using Twitch's private web API, which we shouldn't.
- So for Twitch: thumbnails that open the stream in the Twitch app or the browser (`Qt.openUrlExternally`).

Recommendation: Watch = your library's media first (video, then screenshots in a strip), RA's pictures as fallback, an "Everything / Videos / Screenshots / Live" dropdown as on the console, and the outlined empty box when there's nothing. Xbox captures after testing the routes.

## 6. Stats tab

| Source | Real stats | Requests | Friends rank |
|---|---|---|---|
| **Steam** | `ISteamUserStats/GetUserStatsForGame`: the game's own named stats (kills, distance…) where the game publishes them; time played from `GetOwnedGames` (have it) | 1 | Needs the same call per friend: 1 request each, public profiles only |
| **Xbox** | Achievement-derived figures (have them). Minutes played and the game's own stats ("Blocks Broken") come from Microsoft's user-stats service; whether OpenXBL exposes it is **unverified** | 0 now | The console's "Rank 12 of 14 friends" needs friends' stats: 1 request per friend if the route exists |
| **RA** | Points (hardcore / softcore), true ratio, your rank in the game, first and latest unlock, leaderboards entered | 0-1 (loaded today) | Rank among the people you follow: 1 request per friend |

Recommendation: make Stats its own tab (the console has it under Progress's rail; a tab is easier to reach with LB / RB). Add Steam's named stats. Leave "Rank N of M friends" for after topic 1.

## 7. Twitch

**Sign-in: the Device Code Grant. Verified** against Twitch's documentation:

- `POST https://id.twitch.tv/oauth2/device` with `client_id` and `scopes` → `device_code`, `user_code`, `verification_uri` (twitch.tv/activate…), `expires_in` (1800 in the example), `interval` (5).
- Poll `POST https://id.twitch.tv/oauth2/token` with `client_id`, `scopes`, `device_code`, `grant_type=urn:ietf:params:oauth:grant-type:device_code`. Until approved: HTTP 400, `authorization_pending`.
- A **public** client needs no secret. Access tokens last 4 hours; the refresh token is single-use and expires after 30 days unused; the app must call `/validate` to keep a session.
- This is the same shape as the Microsoft device-code sign-in built in 190, so the code path exists.

**The client ID.** A client ID is required, and it identifies an app registered at dev.twitch.tv. Two ways:

| Option | For the user | Risk |
|---|---|---|
| The user registers their own app (type Public) and pastes its client ID | 5 minutes, once; needs two-factor on their Twitch account | none for us |
| The theme ships one client ID | nothing to do | The ID is public by nature, but it's one app for every user: its rate limit is shared, and Twitch can revoke it. Someone has to own that registration |

Recommendation: the user's own client ID (as with Steam's key and OpenXBL's), with the theme's instructions on the settings page.

**Endpoints** (Helix; all need `Client-Id` and `Authorization: Bearer`). **Unverified this round** (from memory; read the API reference before building):

- Followed channels that are live: `GET https://api.twitch.tv/helix/streams/followed?user_id=<id>`, scope `user:read:follows`.
- Your user ID: `GET /helix/users`.
- A game's ID by name: `GET /helix/games?name=<exact name>`; streams of it: `GET /helix/streams?game_id=<id>&first=20`.
- Matching a library title to Twitch's game name is by exact name: expect misses for regional titles.

**Connected-accounts row on Welcome.** Mockup: `mock_d_welcome_badges.jpg`. A chip per service: bright when connected and answering, dim when not set up; A opens its settings. The chips are our own placeholders, or files the user supplies (`assets/images/sources/twitch.png`, `discord.png`), as with the three sources today.

Settings rows: `mock_e_settings_rows.jpg`.

## 8. Discord

| Idea | Possible? | Why |
|---|---|---|
| **Rich Presence** ("Playing X" on your profile) | No | It goes through the Discord client running on the same machine: IPC (named pipes on Windows, socket files on Linux and macOS); the localhost WebSocket transport is deprecated and private-beta only; RPC access needs approval. **Verified** in Discord's RPC documentation. The page doesn't mention mobile; Discord's newer Social SDK has mobile support, but it's a native SDK, not something QML can call |
| **Sign in with Discord** | No | Discord's OAuth2 page lists the authorization code, implicit and client credentials grants. No device flow is listed (**verified** as "not on the page"; absence isn't proof). Without one, sign-in needs a browser redirect back to an app, which a Pegasus theme can't receive |
| **Webhook** | **Yes** | The user creates a webhook in their own server (Channel › Integrations › Webhooks) and pastes its URL. The theme `POST`s JSON (`content`, `embeds`) to it: "Osorio88 unlocked Acquire Hardware in Minecraft (15 G)", "now playing…". Plain HTTPS, no sign-in. Post-only: the theme can't read the server |
| **Server widget** | **Yes**, read-only | `GET https://discord.com/api/guilds/<id>/widget.json`: server name, an invite, `presence_count`, up to 100 members with name, status and avatar (names anonymized). **Verified** fields; the docs don't state the no-auth rule for the JSON (they do for the PNG) or what a disabled widget returns: **unverified**, to test |

Privacy: a webhook URL is a secret (anyone holding it can post). Store it masked, like the API keys; never log it.

Recommendation: the webhook (opt-in per event, a "Send a test message" row), then the widget as a small "Your server: 12 online" line on Social. Say plainly in Settings that Rich Presence isn't possible from Pegasus.

## 9. An "Xbox test environment"

Running the real dashboard isn't possible: it exists only on Xbox consoles, there's no emulator of the current system software, and its services need a console sign-in. What we use instead:

- **Reference photos**, named by screen: `docs/reference/console/` (Esteban's ten from November 2026 are in). Add to it whenever a screen is photographed: straight on, the whole screen, one with focus on the tab row and one inside the content.
- **Public screenshots and videos** of the dashboard for screens he can't reach.
- **Recorded responses** as harness fixtures (`tools/harness/fixtures/`): OpenXbox's recorded Xbox Live responses (MIT), and whatever a device log shows us. Every new route gets a fixture and a failing case before it's built.
- **`docs/CONSOLE_AUDIT.md`**: every difference, with a status. Re-run it per round.

Checklist per screen: tab row (focused and unfocused) · header at rest and folded · every toolbar control in order · one row of each kind (locked, unlocked, rare, secret) · empty state · the prompt pill with focus on each kind of item.

## Mockups

| File | Shows |
|---|---|
| `docs/mockups/mock_a_social_overview.jpg` | (a) The merged Social overview |
| `docs/mockups/mock_b_game_social.jpg` | (b) A game's Social: playing now, friends who play, top players |
| `docs/mockups/mock_c_hub_tabs.jpg` | (c) The hub's tab row with Feed, Stats and Watch, and what each shows for an Xbox, a Steam and an RA game |
| `docs/mockups/mock_d_welcome_badges.jpg` | (d) Welcome with the connected-accounts row |
| `docs/mockups/mock_e_settings_rows.jpg` | (e) The Twitch and Discord settings rows |

They are static pages in the theme's look (`docs/mockups/gen.py`, rendered at 1920×1080), not theme screens: the data behind them doesn't exist yet. Names and numbers are made up. Third-party marks are labelled chips, not logos.

## What's unverified

- Every OpenXBL route beyond account, titles and achievements: friends, presence, activity feed, DVR, stats. Paths, shapes and whether they answer on the free plan. Build 210's Settings › Account › Xbox › Test social features asks eight candidate routes once each and logs the answers (`[xbox] probe …`): a device log (build 210) showed all eight answer 200 on the free plan, and build 212 builds Xbox social on `friends`, `activity/feed` and `achievements/stats`. Still unverified: the field names inside a person and an activity item beyond the first 160 characters the probe showed (read tolerantly; build 212 logs the keys).
- Whether the Xbox achievements payload marks base-game achievements (`docs/CONSOLE_AUDIT.md`, "Mythic and the base game"). Build 205 logs the fields to find out.
- Twitch (built in 213): `streams/followed` and its fields were checked against a copy of Twitch's reference; `users`, `games?name=` and `streams?game_id=` are from memory. Nothing was tried against Twitch itself (the harness has a fake).
- Discord: no device flow (not listed, not explicitly ruled out); the widget JSON's behavior without auth and when disabled (the widget isn't built). The webhook (built in 215) was only tried against the harness's fake: the 204 answer, the 429 `retry_after` body and `allowed_mentions` are from Discord's documentation as remembered.
- HLS playback in QML `Video` on Android and on PC.
- Steam's "news needs no key" (long-standing behavior; the page read doesn't restate it).

## Sources

- RetroAchievements API docs: [Users Following Me](https://api-docs.retroachievements.org/v1/get-users-following-me.html) (and its sidebar for the endpoint list), [User Recent Achievements](https://api-docs.retroachievements.org/v1/get-user-recent-achievements.html)
- Steam: [Valve Developer Wiki, Steam Web API](https://developer.valvesoftware.com/wiki/Steam_Web_API); [Steamworks, ISteamUser](https://partner.steamgames.com/doc/webapi/ISteamUser)
- Twitch: [Getting OAuth Access Tokens](https://dev.twitch.tv/docs/authentication/getting-tokens-oauth/)
- Discord: [OAuth2](https://docs.discord.com/developers/topics/oauth2), [RPC](https://docs.discord.com/developers/topics/rpc), [Guild resource (widget)](https://docs.discord.com/developers/resources/guild)
- OpenXBL: [TBHGodPro/xbl.io client README](https://github.com/TBHGodPro/xbl.io) (friends, presence; no paths), [an OpenXBL-based MCP server's page](https://images.glama.ai/mcp/servers/312-dev/xbox-mcp) (150 requests an hour; mentions the activity feed)
- Mythic: [Techloy, 24 Sep 2026](https://www.techloy.com/xbox-mythic-achievements-how-they-work-dlc/)
- Qt and HLS: [Qt Forum thread (unanswered)](https://forum.qt.io/topic/88509/how-to-stream-m3u8-using-qml-video-player)
