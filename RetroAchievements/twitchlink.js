.pragma library
// XBSX-Experience – twitchlink.js
// How a Twitch stream is opened (theme.qml openTwitchStream), kept apart from
// QML so it can be tested (tools/harness/test_twitchlink.js).
//
// On Android the Twitch app's own link is tried first ("twitch://stream/
// <login>": dev.twitch.tv/docs/mobile-deeplinks). Qt hands it to Android as a
// view intent and says whether an app took it. That is the result of the
// hand-over, not a check that the app is installed: taken means some app
// answered the link (in practice the Twitch app), not taken normally means
// the Twitch app isn't there. Not taken: the stream's web page, which the
// browser opens. Off Android: the web page, as before.
//
// login: the channel's login name (Helix user_login), never the display name
// (a name in another alphabet is not a login).

function cleanLogin(login) { return String(login === undefined || login === null ? "" : login).trim().toLowerCase(); }
function deepLink(login) {
    var l = cleanLogin(login);
    return l === "" ? "" : "twitch://stream/" + encodeURIComponent(l);
}
function webLink(login, webUrl) {
    var w = String(webUrl || "");
    if (w !== "") return w;
    var l = cleanLogin(login);
    return l === "" ? "" : "https://www.twitch.tv/" + encodeURIComponent(l);
}
// The links to open, in order. appOpened: whether the app's link was taken
// (it only matters on Android with a login; ask with true first, to learn the
// first link).
function twitchOpenPlan(login, webUrl, isAndroid, appOpened) {
    var deep = isAndroid ? deepLink(login) : "", web = webLink(login, webUrl), out = [];
    if (deep !== "") { out.push(deep); if (appOpened) return out; }
    if (web !== "") out.push(web);
    return out;
}
