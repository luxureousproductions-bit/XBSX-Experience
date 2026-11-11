Emblem pictures for the Achievements page's Xbox header. Each is optional:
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

Format: PNG, square, transparent background, the emblem filling the square
(a few pixels of margin). 256x256 or larger is plenty: they're drawn at about
124 px on a 720p screen, 186 px at 1080p, 372 px at 4K.

The files here were cut from pictures supplied by the theme's author
(tools/emblems_cut.py: cropped, background keyed out, nothing redrawn). The
emblem artwork is Microsoft's; it isn't covered by the theme's license.
