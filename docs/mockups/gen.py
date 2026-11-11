# Mockups for docs/HUB_PLAN.md: static pages in the theme's look, rendered at 1920x1080.
# Third-party marks are labelled placeholder chips, not logos.
import asyncio, sys
from playwright.async_api import async_playwright
CSS = '''
*{box-sizing:border-box;margin:0;padding:0}
body{width:1920px;height:1080px;overflow:hidden;background:#1b1b1b;color:#f2f2f2;font-family:"Segoe UI","DejaVu Sans",Arial,sans-serif;font-size:24px}
.band{background:linear-gradient(#0d5a0d,#107c10);height:300px;position:relative}
.band.small{height:120px}
.tabs{position:absolute;top:34px;left:0;right:0;display:flex;justify-content:center;gap:46px;font-size:28px}
.tabs span{padding:6px 16px;border-radius:6px;opacity:.9}
.tabs .sel{border-bottom:4px solid #7fd67f;border-radius:0;padding:6px 2px;font-weight:600;opacity:1}
.tabs .foc{background:#2fa52f;font-weight:600;opacity:1;box-shadow:0 0 0 5px rgba(60,190,60,.3)}
.tabs .new{outline:2px dashed rgba(255,255,255,.45);outline-offset:3px}
.gt{position:absolute;left:100px;top:26px;display:flex;gap:16px;align-items:center;font-size:26px}
.av{width:64px;height:64px;border-radius:50%;background:linear-gradient(135deg,#6cc,#369)}
.av.s{width:52px;height:52px}.av.b{background:linear-gradient(135deg,#e9a,#a36)}.av.c{background:linear-gradient(135deg,#fc6,#c63)}.av.d{background:linear-gradient(135deg,#9c6,#363)}.av.e{background:linear-gradient(135deg,#c9f,#63c)}
.rail{position:absolute;left:0;top:300px;bottom:0;width:480px;padding-top:60px;border-right:1px solid #333}
.rail div{padding:14px 110px;font-size:25px;opacity:.85}.rail .on{background:#2b2b2b;border-right:7px solid #107c10;opacity:1}
.main{position:absolute;left:540px;right:70px;top:330px;bottom:0}
.card{background:#303030;border-radius:6px;padding:18px 22px}
.chip{display:inline-flex;align-items:center;justify-content:center;min-width:54px;height:30px;padding:0 10px;border-radius:15px;font-size:17px;font-weight:700;letter-spacing:.5px;background:#444;color:#eee;margin-right:8px}
.chip.ra{background:#3a4a8a}.chip.steam{background:#1b2838;border:1px solid #567}.chip.xbox{background:#107c10}.chip.tw{background:#5b3a9a}.chip.dc{background:#4a55b8}
.dim{opacity:.62}.sm{font-size:19px}.xs{font-size:17px}.h{font-size:30px;font-weight:600;margin:6px 0 16px}
.grid2{display:grid;grid-template-columns:1fr 1fr;gap:18px}.grid3{display:grid;grid-template-columns:1fr 1fr 1fr;gap:18px}
.row{display:flex;align-items:center;gap:16px}.sp{flex:1}
.dot{width:14px;height:14px;border-radius:50%;background:#3fd13f;display:inline-block;margin-right:8px}.dot.off{background:#666}
.pic{height:170px;border-radius:6px 6px 0 0;margin:-18px -22px 14px;background:linear-gradient(120deg,#345,#a63 60%,#fc9)}
.pic.b{background:linear-gradient(120deg,#263,#6a4 50%,#dd7)}.pic.c{background:linear-gradient(120deg,#424,#a4a 60%,#f9c)}.pic.d{background:linear-gradient(120deg,#123,#369 60%,#9cf)}
.pill{position:absolute;right:46px;bottom:26px;background:rgba(0,0,0,.5);border-radius:9px;padding:12px 22px;font-size:22px;display:flex;gap:26px}
.btn{background:rgba(0,0,0,.32);border-radius:5px;padding:14px 24px;font-size:25px}.btn.hot{outline:3px solid #fff}
.note{position:absolute;left:0;right:0;bottom:0;background:#000;color:#ffd866;font-size:19px;padding:8px 24px}
.lower{position:absolute;left:0;right:0;top:300px;bottom:0;background:linear-gradient(#12331a,#101512)}
.set{display:grid;grid-template-columns:520px 1fr;gap:0;position:absolute;left:0;right:0;top:0;bottom:0;background:#0d0d0d}
.set .left{padding:150px 0 0 110px;font-size:26px}.set .left div{padding:13px 0;opacity:.7}.set .left .on{opacity:1;font-weight:600}
.set .right{padding:120px 120px 0 40px}.srow{background:#1e1e1e;border-radius:5px;padding:20px 26px;margin-bottom:10px;display:flex;align-items:center}
.srow.foc{outline:3px solid #2fa52f}.val{margin-left:auto;opacity:.75}
'''
def page(title, body, note):
    return f'<html><head><meta charset="utf-8"><style>{CSS}</style></head><body>{body}<div class="note">MOCKUP (not built) · {title} · {note}</div></body></html>'
TABS = lambda sel, extra='', hub=False: '<div class="tabs">' + ''.join(f'<span class="{("sel" if t==sel else "")} {("new" if t in extra.split(",") else "")}">{t}</span>' for t in (["Welcome","Feed","Progress","Stats","Social","Watch"] if hub else ["Welcome","Social","Gaming"])) + '</div>'
def friend(av, name, real, chips, line, on=True):
    return f'<div class="card row"><div class="av s {av}"></div><div><div>{name} <span class="dim sm">{real}</span></div><div class="sm dim"><span class="dot {"" if on else "off"}"></span>{line}</div></div><div class="sp"></div><div>{chips}</div></div>'
RA,ST,XB = '<span class="chip ra">RA</span>','<span class="chip steam">STEAM</span>','<span class="chip xbox">XBOX</span>'
P = {}
# (a) merged Social overview
P['a_social_overview'] = page('(a) merged Social overview', f'''
<div class="band"><div class="gt"><div class="av"></div><div>Osorio88<div class="sm dim">3 playing now · 41 friends on 3 services</div></div></div>{TABS("Social")}
<div style="position:absolute;left:0;right:0;top:120px;text-align:center"><div style="font-size:54px;font-weight:600">SiameseCat0828</div><div class="sm" style="margin-top:6px">unlocked <b>Acquire Hardware</b> in Minecraft · 12m ago {XB}</div></div></div>
<div class="rail"><div class="on">Activity feed</div><div>Playing now (3)</div><div>Friends (41)</div><div>Leaderboard</div><div class="dim sm" style="padding-top:40px">Show</div><div class="sm">☑ RetroAchievements</div><div class="sm">☑ Steam</div><div class="sm">☑ Xbox</div></div>
<div class="main"><div class="h">Playing now</div><div class="grid3">
{friend("b","SiameseCat0828","Hailey D.",XB,"Minecraft · 36 min")}{friend("c","Turkey","Javon M.",ST+XB,"Hollow Depths (Steam)")}{friend("d","Krazyhammer","",RA,"Super Mega 590 · Stage 4")}</div>
<div class="h" style="margin-top:26px">Recent unlocks</div><div class="grid3">
<div class="card"><div class="pic"></div><div class="row"><div class="av s b"></div><div>SiameseCat0828</div><div class="sp"></div><div class="sm dim">12m</div></div><div style="margin-top:8px">Acquire Hardware <span class="dim sm">· 15 G</span></div><div class="sm dim">Minecraft {XB}</div></div>
<div class="card"><div class="pic b"></div><div class="row"><div class="av s d"></div><div>Krazyhammer</div><div class="sp"></div><div class="sm dim">18h</div></div><div style="margin-top:8px">Coin Heaven <span class="dim sm">· 1 pt</span></div><div class="sm dim">Super Mega 590 {RA}</div></div>
<div class="card"><div class="pic c"></div><div class="row"><div class="av s c"></div><div>Turkey</div><div class="sp"></div><div class="sm dim">1d</div></div><div style="margin-top:8px">Deep Diver</div><div class="sm dim">Hollow Depths {ST}</div></div>
</div></div><div class="pill"><span>◎ Guide</span><span>Ⓧ Refresh</span></div>''',
 'one list; a person on two services shows both chips (matched only when you link them); Xbox rows cost OpenXBL requests, so they refresh at most every 15 min')
# (b) game Social: Friends who play
P['b_game_social'] = page('(b) game Social: Friends who play', f'''
<div class="band"><div class="gt"><div class="av" style="border-radius:8px;background:linear-gradient(135deg,#7c5,#a63)"></div><div>Minecraft<div class="sm dim">Xbox</div></div></div>{TABS("Social", hub=True)}
<div style="position:absolute;left:0;right:0;top:150px;text-align:center;font-size:44px">1 friend playing now</div></div><div class="lower"></div>
<div style="position:absolute;left:100px;right:100px;top:340px"><div class="h">Playing now</div><div class="grid3">{friend("b","SiameseCat0828","Hailey D.",XB,"In a world · 36 min")}</div>
<div class="h" style="margin-top:30px">Friends who play (3)</div><div class="grid3">
{friend("c","Turkey","Javon M.",XB,"Last played: over a year ago",False)}{friend("e","NeverLanderSo","N J",XB,"Last played: over a year ago",False)}{friend("d","Krazyhammer","",RA,"RA rank #212 · 41/64 · last unlock 3d",False)}</div>
<div class="h" style="margin-top:30px">No friends here? Top players <span class="dim sm">(RetroAchievements games: the game's high scores)</span></div><div class="grid3">
{friend("","Romhacker","",RA,"#1 · 729 pts · mastered",False)}{friend("b","Lemonhead","",RA,"#2 · 729 pts · mastered",False)}{friend("c","Moonglow","",RA,"#3 · 701 pts",False)}</div></div>
<div class="pill"><span>◎ Guide</span><span>Ⓧ Refresh</span></div>''',
 'Xbox: needs friends list + each friend’s title history (1 request per friend, cached a day). Steam: 1 request per friend (GetOwnedGames / recently played). RA: game rankings, 1 request')
# (c) hub tab row x3 sources
def hubrow(name, src, chip, feed, stats, watch):
    return f'''<div style="margin-bottom:22px"><div class="row" style="margin-bottom:10px"><div class="av s" style="border-radius:6px"></div><div style="font-size:28px">{name}</div>{chip}</div>
<div class="grid3"><div class="card"><div class="sm dim">Feed</div>{feed}</div><div class="card"><div class="sm dim">Stats</div>{stats}</div><div class="card"><div class="sm dim">Watch</div>{watch}</div></div></div>'''
P['c_hub_tabs'] = page('(c) hub tabs: Feed / Stats / Watch per source', f'''
<div class="band small"><div class="gt"><div class="av s" style="border-radius:6px"></div><div>Minecraft</div></div>{TABS("Feed","Feed,Stats,Watch",True)}</div>
<div style="position:absolute;left:70px;right:70px;top:150px">
{hubrow("An Xbox game", "xbox", XB, "<div>Xbox Wire stories that name the game</div><div class='sm dim'>+ the Store's screenshots and description (catalog, no sign-in). The console's own club feed isn't reachable.</div>", "<div>Gamerscore, achievements, rarest, first / latest unlock</div><div class='sm dim'>Time played and friends rank: only if OpenXBL's stats routes answer (to test)</div>", "<div>Your captures of this game</div><div class='sm dim'>OpenXBL DVR routes (to test); your library's video snap and screenshots when you have the game</div>")}
{hubrow("A Steam game", "steam", ST, "<div>The game's news</div><div class='sm dim'>ISteamNews/GetNewsForApp: no key, 1 request, cached an hour</div>", "<div>Time played, achievements, the game's own stats</div><div class='sm dim'>GetUserStatsForGame (1 request); friends rank needs 1 request per friend</div>", "<div>Your library's video snap and screenshots</div><div class='sm dim'>+ live streams of the game, if Twitch is connected</div>")}
{hubrow("A RetroAchievements game", "ra", RA, "<div>Recent unlocks and masteries in this game, the set's comments</div><div class='sm dim'>GetComments + recent game awards: 1-2 requests</div>", "<div>Points, hardcore / softcore, your rank in the game, leaderboards</div><div class='sm dim'>GetUserGameRankAndScore, already loaded for Stats today</div>", "<div>Your library's video snap, screenshots, title screen</div><div class='sm dim'>RA's own in-game / title / box pictures as a fallback</div>")}
<div class="card sm" style="margin-top:6px"><b>Multiplayer</b> isn't a tab: Looking for Group can't be read or posted from here on any source. <b>Stats</b> moves from Progress's rail to its own tab.</div></div>''',
 'tabs with a dashed outline are new; every panel says what it would really show and what it costs')
# (d) Welcome with connected accounts
P['d_welcome_badges'] = page('(d) Welcome with connected-account badges', f'''
<div style="position:absolute;inset:0;background:radial-gradient(circle at 30% 30%,#1d8a1d,#0b3d0b 60%,#0a0a0a)"></div>{TABS("Welcome")}
<div style="position:absolute;left:150px;top:230px"><div style="font-size:96px;font-weight:700">Osorio88</div><div class="sm" style="opacity:.85">Esteban</div>
<div class="row" style="margin-top:14px;font-size:30px"><span class="chip ra" style="height:36px">P</span>24,615 <span style="width:24px"></span><span class="chip xbox" style="height:36px">G</span>20,302</div>
<div class="row" style="gap:60px;margin-top:34px"><div><div style="font-size:40px">41</div><div class="sm dim">Friends</div></div><div><div style="font-size:40px">12</div><div class="sm dim">Following</div></div><div><div style="font-size:40px">8</div><div class="sm dim">Followers</div></div></div>
<div class="sm dim" style="margin-top:36px">Connected accounts</div>
<div class="row" style="margin-top:10px;gap:10px"><span class="chip ra" style="height:44px;font-size:20px">RA ✓</span><span class="chip steam" style="height:44px;font-size:20px">STEAM ✓</span><span class="chip xbox" style="height:44px;font-size:20px">XBOX ✓</span><span class="chip tw" style="height:44px;font-size:20px">TWITCH ✓</span><span class="chip dc" style="height:44px;font-size:20px;opacity:.45">DISCORD ·</span></div>
<div class="xs dim" style="margin-top:8px">Bright: connected and answering · dim: not set up (A opens its settings)</div></div>
<div style="position:absolute;left:820px;top:300px;width:330px;height:330px;border-radius:50%;background:linear-gradient(135deg,#6cc,#369);box-shadow:0 0 0 8px rgba(255,255,255,.12)"></div>
<div style="position:absolute;right:150px;top:330px;width:400px;display:grid;gap:12px"><div class="btn hot">Recently played</div><div class="btn">Awards <span style="float:right" class="dim">127</span></div><div class="btn">Search games</div><div class="btn">Refresh</div><div class="btn">Accounts</div></div>
<div class="pill"><span>◎ Guide</span><span>Ⓧ Refresh</span></div>''',
 'the chips are placeholders in our own style (or files in assets/images/sources: twitch.png, discord.png); no third-party logo is drawn')
# (e) settings rows
def srow(t, v, foc=False, sub=''): return f'<div class="srow {"foc" if foc else ""}"><div>{t}<div class="xs dim">{sub}</div></div><div class="val">{v}</div></div>'
P['e_settings_rows'] = page('(e) Twitch and Discord settings rows', f'''
<div class="set"><div class="left"><div>General</div><div class="on">Account</div><div>Personalization</div><div>Retro Achievements</div><div>System</div></div>
<div class="right"><div class="h" style="font-size:40px">Account › Twitch <span class="chip tw">TWITCH</span></div>
{srow("Twitch client ID","…k3f9", False, "From your own app at dev.twitch.tv (type: Public). Paste it once.")}
{srow("Connect","Go to twitch.tv/activate · code  WDJB-MJHT", True, "Opens a code to enter on your phone or PC; nothing is typed here. Checks every 5 s, the code lasts 30 min.")}
{srow("Status","Connected as osorio88 · token renews by itself", False, "Scope: user:read:follows (your followed channels that are live). Nothing else is asked for.")}
{srow("Show live streams on a game's Watch tab","On")}
{srow("Disconnect","")}
<div class="h" style="font-size:40px;margin-top:34px">Account › Discord <span class="chip dc">DISCORD</span></div>
{srow("Webhook URL","…/webhooks/…Qx7a", False, "From your own server: Channel › Integrations › Webhooks › Copy URL. The theme can only post to it.")}
{srow("Post when I unlock an achievement","On", False, "“Osorio88 unlocked Acquire Hardware in Minecraft (15 G)”")}
{srow("Post what I start playing","Off")}
{srow("Send a test message","")}
{srow("Server widget ID (optional)","1234…", False, "Shows who's online in your server on Social. The server's widget must be on.")}
</div></div>''',
 'Twitch: Device Code Grant, verified. Discord: no sign-in at all (no device flow, Rich Presence needs the desktop client): a webhook you paste, and the read-only server widget')
async def main(out):
    async with async_playwright() as pw:
        b = await pw.chromium.launch(); pg = await b.new_page(viewport={'width':1920,'height':1080})
        for k, html in P.items():
            open(f'{k}.html','w').write(html); await pg.set_content(html); await pg.screenshot(path=f'{out}/mock_{k}.png')
        await b.close()
asyncio.run(main(sys.argv[1]))
