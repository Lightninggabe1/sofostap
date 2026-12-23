# Free roam

Built 2026-12-22 (roadmap Phases 1–4): Glenwood, then Quincer, then Balaria. **[proposal]** marks Claude's choices, free to change.

## What it is
Glenwood on a quiet day: the same land as Chapter 6, without its war. Walk about with any three toys.

**Quincer** is the second kingdom: Chapter 2's castle, town and battlefield after the siege. King Aldwyn's feast
never stopped. Some of Rivett's soldiers are still in the two camps, because their timetable says "hold until relieved"
and nobody relieved them. **[proposal]** It has its own plants, potions, jobs, friends, buttons, fish and races.
Your gold, bag, toy levels and room are shared between kingdoms. The Map tab goes between them.

**Balaria** is the third: Chapter 3's bay after the tolls ended. **[proposal]** Boardwalks join the market quay to the ship,
the Kelp Rocks and the fort beach. Queen Maressa listens from her bubble by the quay, and the toll men in the fort say they
never got the letter. Fall in the sea and you splash back out where you last stood.

Get to any of them from the title screen, MENU → TRAVEL, or the kingdom's place on the map.

> pick plants → brew with Snowy → take a job from the notice board → gold and experience → furnish your room → start the next job stronger

## Where things are
| Thing | File |
|---|---|
| The level, plants, buttons, friends, lanterns | `roam.gd` (extends `chapter6.gd` with `peace = true`) |
| **All the content, as rows** | `roam_data.gd` |
| Quincer: its land, people, boss | `roam_quincer.gd` (runs `chapter2.gd`'s building code without its war) |
| Quincer's tables, same names as Glenwood's | `roam_quincer_data.gd` |
| Balaria: its land, sea and boss | `roam_balaria.gd` (runs `chapter3.gd`'s building code), tables in `roam_balaria_data.gd` |
| Fishing, hide and seek, lantern runs, favours | `roam_games.gd` |
| Settings, end-of-chapter cards | `settings.gd`, `chapter_end.gd` |
| Jobs: waves, sabotage, infiltrate, defend, stars, pay | `missions.gd`; the thing you defend is `ward.gd` |
| Weather: cloud, rain, rainbows | `weather.gd` |
| Umbrellas friends put up in the rain | `umbrella.gd`, `brollies()` in `roam.gd` |
| Hats (12, bought with gold on the Squad tab) | `hats.gd`, pictures from the photo booth (`ONLY=hats`) |
| Small things that just happen (a friend in trouble, a fallen star, the rainbow's end) | `happenings.gd` |
| Badges (24 little goals, one row each) | `badges.gd` |
| The panel (jobs, squad, map, bag, brewing, decorating) | `roam_panel.gd` |
| Your room | `room_decor.gd` |
| Day and night | `daylight.gd` (a day lasts 12 minutes) |
| Save file (`user://stash.cfg`, with a backup copy) | `stash.gd` |
| Title screen | `title.gd` |
| Pictures of toys and furniture | `tools/photo_booth.gd` → `ui/faces`, `ui/pieces` |

## To add something
- **A job:** a row in `MISSIONS` (type, place, foes per wave, gold, xp). A new place is a row in `PLACES`.
- **A plant or potion:** rows in `PLANTS`, `PATCHES` and `POTIONS`.
- **Furniture:** a row in `FURNITURE`, then run the photo booth.
- **A hat:** a row in `hats.gd` LIST and its shapes in `make()`, then the photo booth.
- **A new toy:** nothing here, except running the photo booth for its face.

- **Another kingdom:** a script that extends `roam.gd` (its land, people, boss) and a data file with every table named in
  `roam_data.gd`'s `LOCAL`; then a row in `KINGDOMS`, `CHAPTERS` (main.gd), the title screen and the TRAVEL menu. The bot in
  `roam_test.gd` plays any kingdom without changes.

## Rules [proposal]
- Losing a job costs nothing. Three difficulties, each opened by winning the one before. Three stars: done, nobody knocked out, quick (or never spotted).
- One job a day pays half as much again.
- Toy levels (up to 10, +5% health and power each) and potions count **only in free roam**, so story chapters keep their balance.
- A cosy room starts each job with up to 50% of the ultimate charged.
- Moonpetals give two at night.
- Rain: plants grow back faster and fish bite sooner. It always clouds over first. A daytime shower ends in a rainbow.
- Defend jobs: soldiers walk past you to get at the prize unless a toy is within arm's reach. The next wave comes after
  20 seconds, ready or not. The third star needs 60% of the prize left.
- Every two to three minutes something small happens nearby, never during a job, and trouble never before the first job.
  Walk away from any of it and nothing is lost.
- Friends under a roof get no umbrella: list them in `UNDER_ROOF` (roam.gd). The sky test fails if the list is wrong.
- Photo mode can pretend any weather; the real weather comes back when it closes.
- Hats are looks only and show only in free roam. One purchase fits every toy.
- Badges pay gold once and nothing else.
- Stand still by a squadmate for two seconds, then hold USE to hug: 15 health and 8% ultimate each, every 25 seconds.

- A soldier who can't reach or see anyone for ten seconds steps back in near the fight, so no job ends in a hunt for the last one.
- Difficulty, measured with a bot that only mashes buttons: it wins tier I untouched, tier II with toys knocked out, and
  loses most of tier III. Dodging, potions and toy levels are what tier III is for.

## Tests
`tools/test_all.sh` runs everything side by side (about 3 minutes); `tools/test_all.sh roam quincer` runs just these.
By hand, for any kingdom (`SOFO_LEVEL=glenwood`, `quincer` or `balaria`):
`SOFO_LEVEL=glenwood SOFO_CHTEST=<folder>` runs everything. `SOFO_PART=a|b|c|d|e` runs a part of it (world, jobs, room, games and weather, happenings and hugs), side by side if you like.
`SOFO_ALLJOBS=1` plays every job, `SOFO_JOB=<id> SOFO_FIGHT=1` really fights one, `SOFO_TIER=0..2` sets the difficulty.
`SOFO_LEVEL=glenwood SOFO_SOLIDAUDIT=1` checks nothing you walk to is inside a wall. `SOFO_WEATHER=rain|grey|bow` fixes the weather. `SOFO_LEVEL=title SOFO_TITLETEST=<folder>` checks the title screen.

## Orlov Forest: the hard one
Gabriel's rules (2026-12-23): the most Soulslike place in the game **in difficulty only**; rare potion ingredients to gather, without the farming being annoying; always foggy.

- **Hard means the enemies.** No stamina, nothing dropped when you're beaten, no notes to read. `harden()` in `roam_orlov.gd` doubles health and triples damage (never past 60 a hit, so nothing one-shots a healthy toy) on top of the job's own difficulty; `fierce` in `enemy.gd` makes swings come early or late and in twos and threes, and light hits don't interrupt; `tough` means a takedown from behind hurts a Beast badly but doesn't end it.
- **Packs** (`PACKS` in `roam_orlov_data.gd`) walk their rounds with no job on. Being seen calls that pack only. Run 40 m and they give up. A beaten pack drops its plant and is back after 5 minutes.
- **Rare plants**: wolfmoss, ghostcap, dragonthorn. They grow back in 4 minutes (2.5 elsewhere), always in the same places, and a pack's drop is certain, never a dice roll. The three potions made from them are the strongest in the game and work in every kingdom.
- **Fog** is `gloom` in `daylight.gd`: every hour, every weather, no moon or stars. The world test checks all 24 hours.
- **Measuring difficulty**: `SOFO_PART=k` (one pack: `SOFO_PACK=yard`) and `SOFO_PART=b SOFO_FIGHT=1 SOFO_JOB=<id>` make the test bot really fight and print the damage. The bot never dodges. It should scrape through the outer packs and lose in the castle yard and to Old Gnaw; if it beats those two, they're too easy.

- Ghosts can be hit by lamplight or while they swing. (Before 2026-12-23 one could spawn away from every lamp and a job could never end.)

## Papillon racing: the rough test (2026-12-23)
Roadmap Phase 6's first step, in `race.gd`. A signpost in Glenwood's front fields starts it.
- One track (Glenwood Fields, 323 m), three laps, about a minute, against the other two toys in your squad.
- The car goes by itself. You steer, brake (stick down), BOOST and FLUTTER (a hop). Flowers fill nectar;
  a boost drinks one of your three petals. Golden flowers are up high: flutter to reach them.
- Rivals keep to the track, boost now and then, and ease off or push a little so it stays close.
- Pays 60, 35 or 15 gold. Your best time is saved.
- **Waiting for Gabriel:** the toys' ages. Until then every toy may drive. The look, the names BOOST, FLUTTER
  and nectar, and the track are proposals.
- A new track is a row in `TRACKS`: points, flowers, start.

## Fighting lessons (2026-12-23)
`lesson.gd`. Bruno by the palace gate teaches hitting, rolling, blocking, red swings and finishers. Dragon in
Orlov Forest teaches late swings, last-moment rolls and double swings. The practice enemy does no damage and
you can't fail. 40 and 60 gold the first time. Their lines are proposals.
