# Free roam

Built 2026-12-22 (roadmap Phases 1–4, on Glenwood). **[proposal]** marks Claude's choices, free to change.

## What it is
Glenwood on a quiet day: the same land as Chapter 6, without its war. Walk about with any three toys.
Get there from the title screen, MENU → TRAVEL → Free roam, or Glenwood Village on the Moonlit map.

> pick plants → brew with Snowy → take a job from the notice board → gold and experience → furnish your room → start the next job stronger

## Where things are
| Thing | File |
|---|---|
| The level, plants, buttons, friends, lanterns | `roam.gd` (extends `chapter6.gd` with `peace = true`) |
| **All the content, as rows** | `roam_data.gd` |
| Jobs: waves, sabotage, infiltrate, stars, pay | `missions.gd` |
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
- **A new toy:** nothing here, except running the photo booth for its face.

## Rules [proposal]
- Losing a job costs nothing. Three difficulties, each opened by winning the one before. Three stars: done, nobody knocked out, quick (or never spotted).
- One job a day pays half as much again.
- Toy levels (up to 10, +5% health and power each) and potions count **only in free roam**, so story chapters keep their balance.
- A cosy room starts each job with up to 50% of the ultimate charged.
- Moonpetals give two at night.

## Tests
`SOFO_LEVEL=glenwood SOFO_CHTEST=<folder>` runs everything. `SOFO_PART=a|b|c` runs a third of it (world, jobs, room), side by side if you like.
`SOFO_ALLJOBS=1` plays every job, `SOFO_JOB=<id> SOFO_FIGHT=1` really fights one, `SOFO_TIER=0..2` sets the difficulty.
`SOFO_LEVEL=glenwood SOFO_SOLIDAUDIT=1` checks nothing you walk to is inside a wall. `SOFO_LEVEL=title SOFO_TITLETEST=<folder>` checks the title screen.
