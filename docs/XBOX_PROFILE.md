# Xbox profile and achievements: research and plan

Status: **built in build 190** (RetroAchievements/XboxData.qml).

- **OpenXBL is the default** (Settings › Account › Xbox › Xbox sign-in). Esteban's personal Microsoft account can't create an Azure app registration: the portal says the account "does not exist in tenant 'Microsoft Services'". So option B below can't be his path for now.
  - Calls: `/v2/account`, `/v2/achievements/player/<xuid>` (title history with achievement progress) and `/v2/achievements/player/<xuid>/<titleId>`, with `X-Authorization`.
  - Base URL: `xbl.io/api/v2` first, then `api.xbl.io/v2` (the address OpenXBL's guide shows). Whichever answers is kept.
  - OpenXBL's `{"content": …, "code": 200}` envelope is unwrapped.
  - Under the 150-an-hour free limit: the profile is read at most every 10 minutes, the titles every 15, and a title's achievements only when opened and played since. A 429 stops requests until the reset, says so and keeps the cache.
- **The Microsoft device-code sign-in** below is built too, as "Microsoft (advanced)", for anyone who can register an app. It covers the code, a locally drawn QR, the polling, user.auth, XSTS with XErr messages, and silent refresh.

What only a real account can confirm is listed at the end.

## What the Xbox source needs

| Need | Xbox Live service (direct) | OpenXBL |
|---|---|---|
| Gamertag, gamerpic, Gamerscore | `profile.xboxlive.com/users/xuid({xuid})/profile/settings?settings=Gamertag,GameDisplayPicRaw,Gamerscore` | `GET /v2/account` |
| Games played, with achievement counts | `titlehub.xboxlive.com/users/xuid({xuid})/titles/titlehistory/decoration/achievement,image` | `GET /v2/achievements` *(verify path)* |
| One game's achievements (name, description, icons, rarity, secret flag) | `achievements.xboxlive.com/users/xuid({xuid})/achievements?titleId={id}` (header `x-xbl-contract-version: 2`) | `GET /v2/achievements/player/{xuid}/{titleId}` *(verify path)* |

Xbox achievements carry what the RA/Steam Progress page already shows. Each
has `progressState`, a time unlocked, `rarity.currentPercentage`,
`isSecret`, a name and descriptions, and media assets. They also carry
**Gamerscore**, so unlike Steam the header can show points (Xbox's own
Gamerscore glyph). A SteamData-style `XboxData.qml` would fill
`cheevosData.raGameCheevos` with `Source: "xbox"`, as SteamData does with
`"steam"`.

## Option A: OpenXBL (xbl.io)

- **Status:** still operating. The pricing page is live and the
  getting-started guide is current. (The "Unmaintained OpenXBL" listing on
  XenForo is the old XenForo add-on, not the service.)
- **Free plan:** 150 requests per hour, all endpoints, no card. Every
  request counts, errors and cached responses too; over the limit is HTTP
  429, and the limit resets hourly. Paid plans: $5/month for 500, $15 for
  2,500, $35 for 5,000. Microsoft's own per-user throttling applies on top
  (burst over 15 s, sustained over 5 min).
- **How a user gets a key:** sign up at xbl.io with their Microsoft account,
  verify a phone number, and copy the API key from the dashboard. The theme
  sends it as the `X-Authorization` header. Base URL `https://xbl.io/api`
  (the guide also shows `https://api.xbl.io`) *(verify which one)*.
- **For the theme:** the simplest route: a key field and a Test connection
  row, exactly like Steam. **Against it:**
  - A third party holds a token to the user's Xbox account.
  - 150 requests an hour is tight. An overview plus a few games is fine;
    a 15-minute refresh of a big library is not, so counts must be cached
    hard, as SteamData does.
  - The phone verification is friction.

## Option B: Microsoft sign-in, direct (device code)

A handheld has no browser redirect back into Pegasus, so the **device code
flow** is the only interactive sign-in that fits. The screen shows a code and
`microsoft.com/link`, and the user signs in on a phone. Then:

1. **Device code:** `POST https://login.live.com/oauth20_connect.srf` with
   `client_id`, `scope=service::user.auth.xboxlive.com::MBI_SSL` and
   `response_type=device_code`. It returns `user_code`, `device_code`,
   `verification_uri`, `interval` (5) and `expires_in` (900).
2. **Poll:** `POST https://login.live.com/oauth20_token.srf` with
   `grant_type=urn:ietf:params:oauth:grant-type:device_code`, `client_id` and
   `device_code`. It answers `authorization_pending` until the user signs in,
   then the access and refresh tokens. The refresh token goes in api.memory;
   later sign-ins use `grant_type=refresh_token` on the same endpoint.
3. **Xbox user token:** `POST https://user.auth.xboxlive.com/user/authenticate`,
   `{"Properties": {"AuthMethod": "RPS", "SiteName": "user.auth.xboxlive.com",
   "RpsTicket": "t=<access token>"}, "RelyingParty": "http://auth.xboxlive.com",
   "TokenType": "JWT"}`. Use `d=` instead of `t=` for a token from an Azure
   (v2) app.
4. **XSTS:** `POST https://xsts.auth.xboxlive.com/xsts/authorize`,
   `{"Properties": {"SandboxId": "RETAIL", "UserTokens": [<user token>]},
   "RelyingParty": "http://xboxlive.com", "TokenType": "JWT"}`. The response
   gives `Token`, `DisplayClaims.xui[0].uhs` (user hash) and `xid` (XUID).
   - `XErr 2148916233`: no Xbox profile.
   - `XErr 2148916238`: a child account that needs a family.
5. **Calls:** `Authorization: XBL3.0 x=<uhs>;<XSTS token>`, plus
   `x-xbl-contract-version`.

This flow needs no request signing. The newer "SISU" flow does: the Xbox
app's own sign-in, which Geocld/XStreaming uses with client id
`000000004c20a908`. SISU signs every request with an EC P-256 key and
redirects to a custom URL scheme. Neither suits a QML theme: there's no
crypto API, and Pegasus can't receive the redirect.

**Which client id:**
- **Borrowed Live Connect ids.** Open-source clients use Live Connect
  client ids that accept the `MBI_SSL` scope with no app registration:
  - `00000000402b5328` (the Minecraft launcher's; the device code request
    above is confirmed working with it);
  - `000000004C12AE6F` (the Xbox app's, used by XboxReplay/xboxlive-auth).

  They work, but they are other products' ids. Using them is unsupported,
  can break when Microsoft changes them, and arguably breaks Microsoft's
  terms. Not something to ship in a public theme.
- **Our own Azure app registration.** Free: a public client with
  "Allow public client flows" on, so the device flow works. It signs in on
  `https://login.microsoftonline.com/consumers/oauth2/v2.0/devicecode` with
  scope `XboxLive.signin offline_access`, then step 3 with `RpsTicket: "d=…"`.
  This is the supported route, and the client id can ship in the theme (a
  public client has no secret). Microsoft can still refuse Xbox Live access
  to an unknown app *(verify with a test registration that
  `XboxLive.signin` is granted for personal accounts without review)*.

## Recommendation

1. **Build Option B with our own Azure registration**, if a test
   registration gets `XboxLive.signin` for a personal account:
   - The user experience matches the console's own "sign in on another
     device" screen, and there's no third party or monthly limit.
   - Settings › Account › Xbox: "Sign in" (shows the code and
     microsoft.com/link, polls every 5 s, up to 15 min), "Sign out", and a
     Test connection like Steam's.
   - The refresh token stays in api.memory, as the RA and Steam keys do.
2. **Fall back to Option A (OpenXBL key)** if the registration route is
   closed: the same settings shape as Steam (key, Test connection), with
   caching tuned to 150 requests an hour.
3. Either way: **XboxData.qml beside SteamData.qml**.
   - One request at a time, cached with timestamps, the overview at most
     every 15 minutes, a game's counts read again only when it was played
     since (titlehub's `lastTimePlayed`).
   - Logged as `[xbox] GET …` with tokens redacted.
   - A fourth source pill, "Xbox", and a Gamerscore column in the header.
4. Don't use borrowed client ids in a released build.

## Xbox 360 titles (build 191)

Confirmed on the device: modern titles work. Xbox 360 titles came back empty from `/v2/achievements/player/<xuid>/<titleId>`. Other OpenXBL clients found, on live accounts, that OpenXBL serves 360 titles split in two:

- `/v2/achievements/x360/<xuid>/title/<titleId>`: your earned ones only, with real unlocked flags and dates.
- `/v2/achievements/player/<xuid>/title/<titleId>`: the title's whole list (names, Gamerscore, `imageId`, rarity), but with placeholder unlocked flags (always false, a 2002 date).

The theme asks the first, then the second (at most 3 requests per title), merges them by achievement id, and remembers which route worked per OpenXBL address. Dates before late 2005 count as "date unknown". Icons are `https://image-ssl.xboxlive.com/global/t.<titleId hex>/ach/0/<imageId hex>`, falling back to the game's image. If only the earned list comes back, the page says "Locked achievements aren't available for Xbox 360 games". If nothing does, it lists each reply ("Xbox replied: …"), and the title isn't asked again for an hour. A 360 title is one whose `mediaItemType` is Xbox360Game or XboxArcadeGame, whose achievement `sourceVersion` is 1, or whose devices are only Xbox360. One raw entry of each kind is logged.

Sources: TheRealestNwah/trophyverse (server/src/xbox/client.ts and PR #5) and bmoneill/overachiever (src/api/xbox.py).

## Build 192: the empty 360 pages

Esteban's lastrun.log on 191: on 190, every 360 title had fetched the modern route and got **200 with 99 bytes** (an empty list), and 190 saved those. On 191 each 360 title was served from that cache ("from the cache (not played since)"), so the x360 routes were never asked and nothing failed, so no diagnostics.

- **Keys bumped:** `Xbox: ach2`, `Xbox: fail2`, `Xbox: route2`; the old `Xbox: ach`, `Xbox: 360 fail` and `Xbox: 360 route` are dropped. An empty list is never saved, and a saved empty list is never used.
- **An empty 200 is a failure** when the title list says the game has achievements (current/total achievements or total Gamerscore above 0). The next route is tried.
- **One loader for every title.** 360 titles go x360 → player-title → x360 `?maxItems=1000` (only if x360 said 200-empty) → modern. Modern titles go modern → x360 → player-title, so a 360 title taken for modern still gets there. That's at most 3 requests per open or Retry. The route that worked is remembered per address and kind.
- **Detection:** `mediaItemType`, `achievement.sourceVersion` (1 or 2), devices only Xbox360, or Xbox360 among the devices with `pfn` null. This is what the device's Fable Anniversary entry looks like: `["Xbox360","XboxOne","XboxSeries"]`, pfn null. The kind and the field that decided it are stored with each title and shown in the diagnostics. Up to 12 titles with Xbox360 in their devices are logged with `pfn`, `mediaItemType`, devices and the raw `achievement` object.
- **Tolerant reader:** a bare array, `achievements` / `Achievements` / `items` / `Items`, `titles[0].achievements`, under `content` / `Content` (nested, or a JSON string inside the JSON), else the raw text. Keys are lower-cased on the first letter, so contract-1 and contract-2 fields read alike.
- **Diagnostics always** when a list is empty: the build, the title, its kind and why, and the title list's numbers. Then either one line per request (route, status, bytes, achievements read, the first 160 characters of the body) or why nothing was asked (rate limited, failed less than an hour ago, no XUID). The same lines go to the log as `[xbox]`.
- **Retry** (X, or the button) clears the title's saved list and failure and asks again. **Copy diagnostics** (A, or the button) copies the block to the clipboard through a hidden TextInput.

## Build 193: pictures

- **The low-res look came from decode sizes,** not the links: 64×64 for achievement art, 640 px for the hero, 300×214 for list art. These are now sized to what they're drawn at.
- **store-images.s-microsoft.com** sends the original without parameters (catalog entries list SuperHeroArt at 3840×2160). The theme asks for `?q=90&w=<width>` (600 box art, 1920 hero) and loads it over https.
- **Hero art** comes from the title history's `images` when present. Otherwise it comes from `https://displaycatalog.mp.microsoft.com/v7.0/products/lookup?alternateId=XboxTitleId&value=<titleId>`, then `alternateId=LegacyXboxProductId&value=<bingId>` (as xbox-webapi-python's catalog provider does, without auth). Results are cached in `Xbox: art`. With no art, the box art is shown blurred.
- **Xbox 360 tiles** (`image-ssl.xboxlive.com/global/t.<hex>/ach/0/<hex>`) are 64×64, and no larger variant is known. They're drawn near native size on a plate.

## Still to confirm with a real account

- **OpenXBL response shapes.** The fake server follows the Xbox Live shapes OpenXBL proxies (profile settings, titlehub, achievements contract 2), from OpenXbox's recorded responses. Things to check:
  - whether `/v2/account` really answers with `profileUsers[0].settings`;
  - whether the title list comes wrapped in `content`;
  - which base URL (`xbl.io/api/v2` or `api.xbl.io/v2`) answers;
  - whether `X-RateLimit-Remaining` / `X-RateLimit-Reset` are sent, and in what units.
- **Xbox 360 titles through OpenXBL.** The per-title call may answer in the 360 shape or not at all. The parser takes either shape, and the 360 achievement art URL pattern is unverified.
- **Rarity:** whether `rarity.currentPercentage` is present.
- **Microsoft path:** that a personal-account app registration gets `XboxLive.signin` (the step this account can't reach).

## Sources

- OpenXBL pricing: https://xbl.io/pricing
- OpenXBL getting started: https://xbl.io/getting-started
- XStreaming's sign-in (SISU, client id 000000004c20a908): https://github.com/Geocld/XStreaming/blob/main/docs/1.Auth.md
- Live Connect device code with 00000000402b5328 (and why the AAD endpoint fails for it): https://github.com/Air-Devs/Air2/pull/6
- Xbox app client id 000000004C12AE6F: https://github.com/XboxReplay/xboxlive-auth/issues/16
- user.auth / XSTS request bodies and XErr codes: https://mojang-api-docs.gapple.pw/authentication/msa
- Xbox Live REST reference (titlehub, achievements v2): https://devdocs.xbox.com/reference/live/rest/uri/titlehistory/atoc-reference-titlehistoryv2
