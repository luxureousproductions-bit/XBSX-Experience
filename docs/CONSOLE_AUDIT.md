# Console audit: the achievements pages against the Xbox console

Compared: Esteban's ten photos of the console (November 2026 dashboard; removed from the repo in build 371, still in git history up to build 370 under `docs/reference/console/`) against the theme's matching screens at 1920×1080 in the harness (build 204). The photos are of a TV, so colors and exact pixel positions aren't measurable; layout, labels, order and behavior are.

Status: **done** (in the build named), **fix next** (cheap and certain), **plan** (needs data or a design decision; see `docs/HUB_PLAN.md`), **can't** (not possible on stock Pegasus or without Microsoft's services), **ours** (a deliberate difference).

## Gaming overview (`gaming_overview.jpg`)

| # | Console | Theme | Status |
|---|---|---|---|
| 1 | Header labels "Total gamerscore", "Total achievements", "Mythic Achievements" | Same since 204 (were "Gamerscore", "Total Achievements") | done 204 |
| 2 | A small G before "1,655 until next milestone" | Same since 204 (was "1,655 until 5,000") | done 204 |
| 3 | The next milestone's small medal at the right end of the bar | Same since 204 | done 204 |
| 4 | Mythic emblem is a bare star while the count is 0 | Same since 204 (the theme's own star; the ringed picture from 1 up) | done 204 |
| 5 | The header band is the bright accent, lightening toward the top right | A dark mix of the accent's dark and mid shades | ours (white text reads on it with every accent; a bright band fails with yellow or white accents). Could be a setting |
| 6 | Total achievements shows the count alone (134) | Count plus an "of N" line | ours (extra information) |
| 7 | Rail: "Achievements" / "Gamerscore leaderboard" | "Achievements" / "Leaderboards" (RA's per-game leaderboards) | plan: a Gamerscore leaderboard needs Xbox friends (HUB_PLAN 1). Renaming the rail now would label RA's leaderboards as something they aren't |
| 8 | Quick buttons above the list: "Compare games", "Next achievements", "Recent achievements" | Source pills: All · RA · Steam · Xbox (the quick buttons were removed in 195 at Esteban's request) | ours. "Next achievements" (closest to unlocking) and "Recent achievements" (a flat list of unlocks across games) are worth building as views: plan |
| 9 | Sort dropdown, then the direction button, then (right) Filter and Search | Same order | same |
| 10 | No "N games" count beside the sort | "638 games" beside the direction button | ours |
| 11 | Card: title; then trophy count and G score in fixed columns; percent at the right; a thin bar under the row | Same since 204 for Xbox titles (columns). Percent is at the right, the bar under | done 204 |
| 12 | Card art is square, flush left | A little wider than square | ours (fits box art and fanart) |
| 13 | The trophy count shows the earned number alone ("0", "22") | "22/66" when the total is known | ours |
| 14 | Card has no platform line | "Xbox" / "Xbox 360" under the title | ours (three sources share the list) |
| 15 | Focus: a bright accent frame with a glow | The theme's focus frame | same idea |

## Game hub: tabs and header (all hub photos)

| # | Console | Theme | Status |
|---|---|---|---|
| 16 | Tabs: Welcome · Feed · Multiplayer · Progress · Social · Watch | Welcome · Social · Progress | plan (HUB_PLAN 3-6): Feed, Stats and Watch can be built honestly; Multiplayer can't |
| 17 | The focused tab is a pill filled with the bright accent; the selected, unfocused one is underlined | Same since 204 (the pill was pale) | done 204 |
| 18 | Small game icon and title at the top left on every hub tab | On Progress only; the game's Welcome shows them big instead | done in 206: the small icon and title are in the header on every tab of a game |
| 19 | When the content scrolls, the header folds to a compact bar (icon, title, tabs) and content scrolls under it | Progress folds the same way (since 196); Gaming folds too | same |
| 20 | Social and Watch inside a game are about that game | Social inside a game is still your overall Social | plan (HUB_PLAN 2) |

## Welcome (`hub_welcome.jpg`)

| # | Console | Theme | Status |
|---|---|---|---|
| 21 | Bright accent band: square icon, big title with a "verified" mark, "Looking for Group posts 0" | Icon or box art, title, system and source line, your progress in the game | ours (LFG doesn't exist here; progress is what we know) |
| 22 | Buttons: Add to Home · Hide from my feed · Launch game · See in Microsoft Store | Add to Home · Launch game (both when it's in your library) · See on xbox.com / in Steam Store / on RetroAchievements · Refresh | same idea; no feed to hide from |
| 23 | Lower area is a slate blue-gray | A dark tint of your accent | ours |
| 24 | "Recent activity": one big post card (picture, club name, age, likes) | Your last four unlocks in the game | ours (the club feed isn't reachable); a picture-post card needs the Feed tab's data |
| 25 | "About this club" + one line | "About this game": description and developer, publisher, release, genre | same idea, more detail |

## Feed (`hub_feed_top.jpg`, `hub_feed_scrolled.jpg`)

| # | Console | Theme | Status |
|---|---|---|---|
| 26 | A carousel of three wide posts across the top, the middle one in focus with "View screenshot" | No Feed tab | plan (HUB_PLAN 3) |
| 27 | A refresh icon button and "Hide from my feed" under it | none | plan |
| 28 | Two columns of post cards: picture posts (picture fills the card, club icon and name top left, age top right, text and a like count at the bottom) and polls (options with percent bars, "Final results") | Social's activity cards use the picture as the whole header since 204 | done 204 for Social; the rest is plan |
| 29 | The prompt pill changes with focus: "Refresh" + "X Like" on a post | Our pill follows each page's model already | same mechanism; no likes (can't: there's nothing to like on our sources) |

## Multiplayer (`hub_multiplayer.jpg`)

| # | Console | Theme | Status |
|---|---|---|---|
| 30 | Looking for Group: search by tags, three filters, "Create post", "Refresh all posts", an outlined empty-state box | none | can't (posting and reading LFG need Microsoft's services with the user's full sign-in). Recommendation: leave the tab out. See HUB_PLAN 4 |

## Progress (`hub_progress.jpg`, `hub_progress_scrolled.jpg`)

| # | Console | Theme | Status |
|---|---|---|---|
| 31 | The area under the tabs is a plain dark band (no hero art) | The game's hero art at half strength | done in 206: Settings › "A game's page header": Game art / Plain |
| 32 | **Mythic card "0/52" while Achievements is "0/133"**: Mythic counts the base game only | The Mythic card counts every achievement; a title is Mythic when all its Gamerscore is earned | plan: see "Mythic and the base game" below |
| 33 | Three figures: Gamerscore 0/2980, Achievements 0/133, Overall progress 0% | Same three | same |
| 34 | Toolbar: "Compare with friends", then the sort dropdown; Filter and Search at the right. No direction button, no count | Sort dropdown, direction, "N achievements", Filter, Search | plan for Compare (needs friends); the direction button and count are ours |
| 35 | Row text: "23.04% of gamers unlocked this" | Same since 204 on Xbox titles (two decimals, "gamers"); RA and Steam keep "players" and one decimal, which is all those sources give | done 204 |
| 36 | No rarity word ("Rare"); a diamond before the G on rare ones | Same since 204 on Xbox titles: no label, diamond under 10% | done 204 |
| 37 | A small lock icon under the percent when locked (no "Locked" word); nothing on the art | The word "Locked" and a lock on the art's corner | done 205 (Xbox rows: a lock icon under the percent, no word; the lock on the art stays) |
| 38 | The G value at the top right, the diamond before it | Same | same |
| 39 | Art fills the left of the row; 360-era pixel art sits on the row's own color | Same since 199 | same |
| 40 | A thin bar along the row's bottom, bright when unlocked | Same | same |
| 41 | Focus frame: bright accent with a glow | Same idea | same |
| 42 | Rail: Achievements / Stats; the focused rail row is filled with the bright accent | Same rows; the focused row is filled with the accent itself (darker than the console's) | done 205 (every rail) |

## Stats (`hub_progress_stats.jpg`)

| # | Console | Theme | Status |
|---|---|---|---|
| 43 | "Compare with friends" above the tiles | none | plan |
| 44 | Two columns of tiles: the game's own stats (Time played 36h 13m, Blocks Broken 714…) | Two columns: Gamerscore, achievements, last played, rarest, first and latest unlock (what the achievements data gives) | plan (HUB_PLAN 6): the game's own stats need OpenXBL's stats routes (untested) or Steam's GetUserStatsForGame |
| 45 | Each tile ends "Rank 12 of 14 friends" | No rank line | plan (needs friends) |

## Social in a game (`hub_social.jpg`)

| # | Console | Theme | Status |
|---|---|---|---|
| 46 | Band: "No friends playing now" | Your overall Social page | plan (HUB_PLAN 2; mockup b) |
| 47 | "Friends who play (3)": cards with avatar, gamertag, real name, "Last played: 4 months ago" | none | plan |

## Watch (`hub_watch.jpg`)

| # | Console | Theme | Status |
|---|---|---|---|
| 48 | An "Everything" dropdown, then captures; empty state in an outlined box: "There are no captures from this game yet. Be the first one to share one!" | No Watch tab | plan (HUB_PLAN 5): the library's own video and screenshots first |

## Prompts

| # | Console | Theme | Status |
|---|---|---|---|
| 49 | A pill at the bottom right, only where there's something to say (Feed: "Refresh", "X Like"); none on Welcome, Progress, Social, Watch in the photos | The pill on every screen with Guide and Refresh | ours (Guide is how the App drawer is found); could hide Refresh where X does nothing |

## Mythic and the base game

The console's Mythic card counted 52 of the game's 133 achievements. Reporting in September 2026 says the Xbox app keeps a "BaseGame" group for Mythic progress, labels the rest "Add-on", and has a "Required for Mythic achievement" filter; Microsoft hadn't confirmed the rule then, and one source described Mythic as a 100% Gamerscore reward instead ([Techloy, 24 Sep 2026](https://www.techloy.com/xbox-mythic-achievements-how-they-work-dlc/)). The photo settles which for this game: achievements are counted, and only the base game's.

What each source gives us to tell base game from add-ons:

| Source | What's in the data | Usable? |
|---|---|---|
| Xbox, modern titles | Each achievement has `productId`, `titleAssociations`, `platforms`, `rewards`. In the recorded fixture (Halo 5, first 32) every `productId` is the same. Whether add-ons carry another `productId`, or a newer field names the group, isn't known from the fixtures | **Unverified.** Build 205 logs one achievement's field names and the count per `productId` for each title opened (`[xbox] achievement fields …`), so a device log from a game with DLC answers it |
| Xbox 360 titles | `id`, `sequence`, `flags`, `gamerscore`, `type` | A 360 game's base set is its first 1,000 G (200 G for Arcade) in `sequence` order; add-ons were appended later. A heuristic, but the platform's own rule at the time |
| Xbox, fallback | Gamerscore totals | "The first 1,000 G in list order" is right for most disc-era titles and wrong for games with later free updates (Minecraft: 2,980 G, base 52 of 133) |
| Steam | Nothing: achievements have no DLC grouping in the Web API | Mythic stays "every achievement" |
| RetroAchievements | Subsets are separate sets with their own IDs; a game's core set is exactly the base game | Already right: Mastered / Completed is the core set |

Options for Xbox:

1. **Keep "all Gamerscore"** until a device log shows a usable field. No wrong claims; differs from the console for games with add-ons.
2. **Use `productId`** if the log shows the base game's achievements share one and add-ons don't. Exact if so.
3. **First-1,000-G heuristic** for titles whose total is over 1,000 G. Simple; wrong for some.

Recommendation: 1 now, 2 if the log supports it. Don't ship 3: a Mythic emblem shown for a game the console doesn't count is worse than a stricter rule.

## Fix next (cheap and certain)

- 18: done in 206.
- 31: done in 206 (Settings › "A game's page header": Game art / Plain).
- 49: done in 207 and 209. Every tab was gone through: X does nothing only on a game's Watch and on an Xbox game's Feed with the Microsoft sign-in (with OpenXBL it reads the activity feed again), and Refresh is left out of the pill on those two.
