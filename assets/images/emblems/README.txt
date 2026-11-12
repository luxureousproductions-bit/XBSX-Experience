Emblem pictures for the Achievements page's header. While a file is here it
is what every Gaming header shows (All, RetroAchievements, Steam, Xbox); the
theme's own drawn emblem is only the fallback for a missing file. Each is optional:
when a file is missing the theme draws its own emblem instead, and any file
can be replaced by another with the same name (restart Pegasus afterwards).

  xbox/gamerscore_<n>.png   Gamerscore milestone medals, one per milestone:
                            n = 1000, 3000, 5000, 10000, 20000, 35000, 50000,
                            75000, 100000, 200000, 500000, 1000000, 3000000,
                            5000000. The header shows the highest one at or
                            below your Gamerscore (the 1000 one, dimmed, below
                            1,000).
  xbox/mythic.png           Mythic, unlocked: the header's Mythic Achievements
                            emblem and a title's Mythic card once it's 100 %.
  xbox/mythic_locked.png    Mythic, locked: a title's Mythic card until then.
  xbox/trophy.png           Total Achievements: the trophy in its hexagon. This
                            one is blue (it came from a console set to a blue
                            accent); the theme turns it to your accent.

Medals for RetroAchievements and Steam (optional). The theme ships one
medal.png for each (supplied by the theme's author, 163x163). With no file,
those two show the theme's own medal with a P or an S.

  ra/medal_<n>.png          RetroAchievements: the medal for your points.
  steam/medal_<n>.png       Steam: the medal for your achievements. Steam has
                            no score, so the tier is your achievements
                            unlocked x 10 (100 achievements = medal_1000).
  ra/medal.png              One picture used whatever the tier (also the
  steam/medal.png           fallback when a tier's own file is missing).

  <n> is one of the same 14 milestones as xbox/gamerscore_<n>. The highest one
  at or below your number is shown (the 1000 one, dimmed, below 1,000);
  medal.png is never dimmed. Only the file for the tier you're on and
  medal.png are looked for, so you can supply as few as you like.

  Color: make the files the stock Xbox green (hue 120 degrees, #107C10).
  The theme turns them to your accent with the same shader as the Xbox
  medals, and draws them untouched under the stock green accent. Files in
  another color: set raFileHue / steamFileHue (degrees) in
  RetroAchievements/XboxEmblems.qml.

Format: PNG, square, transparent background, the emblem filling the square
(a few pixels of margin). 256x256 or larger is plenty: they're drawn at about
124 px on a 720p screen, 186 px at 1080p, 372 px at 4K.

The files here were cut from pictures supplied by the theme's author
(tools/emblems_cut.py: cropped, background keyed out, nothing redrawn). The
emblem artwork is Microsoft's; it isn't covered by the theme's license.
