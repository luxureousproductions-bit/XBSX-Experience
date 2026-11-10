# Steam sign-in by QR code: research

Status: **research only, not built.** Today the theme reads Steam with a Web
API key (Settings › Account › Steam). This note looks at signing in by QR
code instead: the Steam mobile app approves the sign-in, and the theme gets
tokens. The question is whether that can work in a Pegasus theme
(XMLHttpRequest, `api.memory`, plain QML, stock Pegasus FE).

Researched November 2026. *(verify)* marks what still needs a check against a
real account.

## Short answer

**Possible in principle, but not recommended now.** The QR handshake can
probably be done over plain HTTPS with JSON. Whether the token then reads the
achievement data is only partly established. The token you'd end up keeping is
a full login to the user's Steam account, and two of the five points below
can't be settled without a real account. Keep the API key as the way in; see
the recommendation at the end.

## (a) Plain HTTPS from QML, or protobuf only?

**Probably yes, with JSON. Must be verified.**

- The methods are `IAuthenticationService/BeginAuthSessionViaQR/v1` and
  `IAuthenticationService/PollAuthSessionStatus/v1`. Both are POST on
  `api.steampowered.com`, and **neither needs a Web API key**.
- **BeginAuthSessionViaQR** takes `device_friendly_name`, `platform_type`,
  `device_details` (a nested message) and an optional `website_id`.
- **PollAuthSessionStatus** takes `client_id`, `request_id` (bytes) and
  `token_to_revoke`.
- **What the clients do:**
  - DoctorMcKay's `steam-session` (Node) protobuf-encodes the request and
    decodes a protobuf response, through its `WebApiTransport`.
  - The Go client `gofurry/steam-go` returns the **raw JSON** body of both
    calls and decodes `client_id`, `challenge_url`, `request_id` and
    `interval`, then `refresh_token`, `access_token` and `account_name`. So
    JSON responses are available.
- Steam's service methods generally accept their fields as form fields, or
  as `input_json`, and answer JSON by default. `request_id` is bytes, so in
  JSON it travels as base64. *(verify: a form-encoded
  BeginAuthSessionViaQR with `device_friendly_name`, `platform_type=2` and
  no `device_details`, then polling with the base64 `request_id`.)*
- If JSON were refused, a protobuf encoder for these few fields (varints,
  length-delimited strings and bytes) is about 60 lines of JS. That is
  feasible in QML, but more to maintain.

## (b) Does the token work with GetOwnedGames, GetPlayerAchievements and GetSchemaForGame?

**Partly established.**

- **Some published methods:** `steam-session`'s author says access tokens
  "can't be used for much". They work as an `access_token=` query parameter
  on some undocumented methods, and as of April 2023 on some regular
  published ones.
- **The theme's calls:**
  - Steam's own pages call IPlayerService methods with a page token as
    `access_token`. `IAccountPrivateAppsService/GetPrivateAppList` is
    documented by a user as working with it, where a key didn't.
  - Whether the theme's exact calls (GetOwnedGames, GetPlayerAchievements,
    GetSchemaForGame, GetGlobalAchievementPercentagesForApp) accept
    `access_token=` in place of `key=` isn't documented anywhere I could
    read. *(verify, call by call.)*
  - GetSchemaForGame and the global percentages are public data. They work
    with any Web API key, but without one an access token alone would have
    to suffice. *(verify)*
- **Private profiles:** a token is the owner signed in, so it should read the
  owner's own data. *(verify for GetPlayerAchievements, which is the call
  that says "Profile is not public".)*
- **Worth knowing for today's key route:** Valve's GetOwnedGames notes say
  only public profiles are supported "unless the API key is linked to the
  requested SteamID". **Your own key reading your own games works even with
  private game details.** GetPlayerAchievements may still refuse; that's
  exactly what build 189's step-by-step Test connection will show.

## (c) Token lifetimes and refresh

- **Lifetimes:**
  - The access token is a JWT that lasts about a day. One user measured ~24
    hours for a page token.
  - The refresh token is long-lived, reported at around 200 days or more;
    read the JWT's `exp`.
  - Valve can invalidate either one server-side at any time (IP changes are
    one known trigger).
- **Refresh depends on the platform type chosen at the QR step:**
  - **WebBrowser (2):** `steam-session` can't refresh the access token or
    renew the refresh token with it. You'd scan again every day, or turn the
    refresh token into web cookies, which isn't something a theme should do.
  - **MobileApp (3):** refresh and renewal work, but only by presenting as
    Steam's mobile app (mobile client version fields). That's impersonation,
    and fragile.
  - **SteamClient:** needs a CM socket connection. Not possible from QML.
- **Renewal:** a renewal may issue a new refresh token, and then the old one
  stops working at once. The theme would have to save the new one reliably.

## (d) Terms and security

- **The refresh token is effectively a login** to the user's whole Steam
  account (the web audience: store, community, inventory, trading), not a
  read-only key. Anyone with it can act as the user until it expires or is
  revoked.
- **Pegasus stores it in plain text.** `api.memory` lives in the theme's
  settings file, often on shared SD storage on Android, readable by other
  apps with storage access.
- **Valve's Web API terms:**
  - Users may be authenticated, but "you will not intercept or store the
    end user's Steam password".
  - Data must be retrieved only "as requested by the end user".
  - A privacy policy is needed for nonpublic data.
  - Keys are personal: "not to share it with any third party".
  - IAuthenticationService is undocumented for third parties. Signing in as
    a fake mobile app (the only route with refresh) goes past what the terms
    contemplate.
- **Approval screen:** the user would approve a login on their phone naming
  our `device_friendly_name`. That's honest, but it trains people to approve
  QR logins, which is also how Steam account phishing works.
- **The API key, by contrast,** is read-only for public (and the owner's
  own) data and can be revoked at steamcommunity.com/dev/apikey.

## (e) Drawing the QR in QML

**Yes, entirely locally.**

- **Encoder:** a small JS QR encoder (byte mode; a port of Nayuki's MIT
  `qrcodegen`, about 300 lines) builds the module matrix.
- **The challenge URL** looks like `https://s.team/q/<n>/<id>` and is about
  40–60 characters: version 3 or 4 at error correction M (29×29 to 33×33
  modules).
- **Drawing:** a `Grid` with a `Repeater` of about 1,000 `Rectangle`s, built
  once per challenge (`new_challenge_url` refreshes it during polling), with
  no Canvas. Alternatively, one `Image` from a `data:image/svg+xml` URL built
  from the matrix, as raEmblems.js already does.
- **No online QR image service.** It would leak the challenge URL, and with
  it the ability to complete the sign-in.

## Recommendation

1. **Don't build QR sign-in now.** Keep the Web API key. It's read-only,
   revocable, within Valve's terms, and (when it's the user's own key)
   reads the user's own games even with private game details.
2. **Use build 189's diagnostics first.** Test connection now reports each
   step (key, name, summary, owned games, achievements) with Steam's status
   and reply, and logs it as `[steam]`. Esteban's failure should show up
   there.
3. **Revisit QR only as an opt-in experiment**, and only if a check with a
   real account shows all three of these:
   - JSON or form requests work for the two auth calls;
   - `access_token=` works for GetOwnedGames and GetPlayerAchievements;
   - WebBrowser-platform tokens are good for long enough that a periodic
     re-scan is acceptable.

   Never use the MobileApp impersonation. Store the token with a clear
   warning, and add a "Sign out" that calls PollAuthSessionStatus with
   `token_to_revoke` or tells the user to revoke the device in Steam.

## Sources

- steam-session (DoctorMcKay): https://github.com/DoctorMcKay/node-steam-session
- steam-session AuthenticationClient: https://github.com/DoctorMcKay/node-steam-session/blob/master/src/AuthenticationClient.ts
- IAuthenticationService method list (xPaw): https://steamapi.xpaw.me/IAuthenticationService
- gofurry/steam-go authenticationservice: https://pkg.go.dev/github.com/gofurry/steam-go/api/authenticationservice
- QR login flow in practice: https://github.com/ccarpo/steam-community-notifications/pull/7
- Token lifetimes thread: https://dev.doctormckay.com/topic/4607-access-tokens-and-refreshtoken-lifetime
- access_token on a private-apps endpoint: https://log.manuelgrabowski.de/post/listing-your-private-steam-games/
- Steam Web API Terms of Use: https://steamcommunity.com/dev/apiterms
- GetOwnedGames privacy note: https://developer.valvesoftware.com/wiki/Steam_Web_API

Couldn't read: https://github.com/axelprz/lumen/pull/25 (rate limited) and
https://docs.junimoserver.com/developers/architecture/steam-auth.html (fetch
not permitted).
