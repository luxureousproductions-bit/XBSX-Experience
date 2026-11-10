Xbox Live response fixtures for `tools/harness/fake_xbox.py`.

`titlehub_titlehistory.json`, `achievements_one_gameprogress.json`,
`achievements_360_all.json` and `achievements_360_earned.json` are recorded Xbox Live responses from the
OpenXbox project's test data (https://github.com/OpenXbox/xbox-webapi-python,
tests/data/responses), MIT License, Copyright (c) 2020 OpenXbox. The fake
server adds a made-up profile, a title with secret achievements and rarity,
and rewrites image links to itself.
- catalog_product_lookup_legacy.json: xbox-webapi-python tests/data/responses (MIT), served for the catalog lookup (build 193).
