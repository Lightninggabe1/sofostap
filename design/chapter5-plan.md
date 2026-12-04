# Chapter 5 plan: The Powder Ball

Status: **draft, waiting for Gabriel's answers (Part 5).** The story beat is fixed: *SOFOSTAP sneaks
into the Tonkinese palace and blows up the king.* The campaign brief names him King Grumbold IV.
Hindsight (Act 2): he had noticed the missing tenth of the powder and was about to shut the banks.
Darkrai needed him gone, and SOFOSTAP did it for him.

Hook from Chapter 1: the documents stolen from the Minnashore bank were **powder delivery routes and
schedules**. That is how SOFOSTAP gets in: they ride hidden in a powder convoy on the night of the
king's **Powder Ball**.

---

## Part 1: What we learned from Chapters 1–4

| # | What happened | Rule for Chapter 5 |
|---|---|---|
| 1 | Chapters 1–3 were built small and then rebuilt as set pieces. Chapter 4 was planned as a set piece from the start and didn't need a rebuild. | Keep doing that: one connected map, every area in sight of the others, brawl mode, big battles from day one. |
| 2 | Hidden loading was added to Chapter 1 after it shipped (a 5 s load became 3 s). | Design it in from the start. The **convoy ride** hides the palace loading, and the cellar lift and roof hatch hide the later stages. |
| 3 | Chapter 4 came out at about 624 meshes against a 600 budget, and half of that is the 13 toys. | Budget: 600 meshes and 12 lamps. Broken-wall chunks are capped (40 alive at once) and pooled. Ball guests are a cheap background crowd. |
| 4 | Rivett's HP had to be multiplied by 6 because finishers melted him. | The boss is beaten with a **posture** mechanic (as in Sekiro), checked by a fight test with a target of 60–120 s. |
| 5 | Tests only checked the story flow. | Three tests: flow, fight (bots really fight) and a new **parkour route test** (a bot runs the roof route, which must take 40–90 s and never get stuck). |
| 6 | New moves go into `toy.gd`, which every chapter uses. | Each new mechanic is **off unless the level turns it on**. Run the Chapter 1–4 tests before pushing. |
| 7 | The joystick stuck bug showed how fragile touch controls are on a phone. | **Only one new button (JUMP).** Everything else is automatic or tap-to-use. |
| 8 | Ch1's open questions were never answered and Ch2 needed correcting afterwards. | Ask the questions that change the build first (Part 5). |
| 9 | Looks were fixed after shipping. | Take one screenshot per area before pushing (warn first: it opens a Godot window). |
| 10 | It Takes Two's rule: teach each mechanic in a safe spot, then use it when it matters. | Every new move gets a short, safe teaching moment before it matters (for example, the first roof forces a wall-run over a courtyard where falling only means climbing back up). |

---

## Part 2: The map (one connected map, all in sight)

The Tonkinese palace stands on a sea crag at the west end of the Tonkinese continent (the future
Royalist State). It is night. A great **glass dome** over the ballroom, the Hourglass Hall, glows
green and gold from the giant powder hourglass inside, and you can see it from every part of the map,
as with Chapter 1's atrium.

- **The Powder Road** (south) winds up the crag to the **Delivery Gate**.
- **The outer gardens**: hedges, a powder-hourglass fountain and lantern paths. This is where the teams split.
- **The Hourglass Hall** (centre): the ballroom under the dome, with balconies, chandeliers and the king's dais.
- **The east wing**: kitchens and the servants' hall (disguise zone: staff).
- **The west wing**: the king's study and the treasury, where the ledger is kept.
- **The powder cellars** (under the dome), held up by four load-bearing pillars, with plaster walls that can be smashed through.
- **The roofs**: domes, spires, gutters and tapestry walls, up to the **bell tower** (north) on the cliff edge.
- **The escape**: the collapse run across the roofs to the bell tower, where Dragon catches everyone over the sea.

## Part 3: The chapter, in order

1. **Convoy (hidden loading).** You ride inside a powder wagon up the Powder Road while the palace grows on the horizon and loads out of sight. Sheepy, dressed as a powder merchant, talks his way past the gate inspector.
2. **Three teams at once.** Each team's work helps the others:
   - **Roof team**: Edith, Hedwig, Ellen and **Flopsy (new)**. Parkour up the walls. Hedwig marks guards, and Edith chains silent pounces. Cut the **bell rope** (so the alarm stays local) and open the **dome skylight** (the way out later).
   - **Ball team**: Sheepy, Snowy, Haneda, Rocket and Paddington. Haneda poses as a chef in the kitchens, Snowy shapeshifts into a footman and moves through the ball, and Rocket cracks the study to steal the **king's ledger** (the thief role). Paddington handles comms. Keep the king in the Hall.
   - **Cellar team**: Rudolph, William, Chockles and Little Bright. Smash through plaster walls, carry charges to the four pillars and avoid patrols. Little Bright's Rekindle keeps them going.
   - How they help each other: a cut bell rope means the cellar patrols don't get reinforcements, Rocket killing the cellar lamps hides the cellar team, and a wall the cellar team smashes becomes the ball team's way out.
3. **It goes loud (it always does).** The king finds his ledger gone. The **Powder Ball brawl** in the Hall is the biggest brawl so far, and all 13 toys fight. It opens with a Sheepy **standoff**, and the chandeliers can be dropped on the guards.
4. **Boss: Champion Varn Goldhorn** (an invented name; top hat and sunglasses, the king's sword). He has a **posture bar**: parries and heavy hits fill it, and when it breaks you get a finisher. Meanwhile the king flees into his hourglass vault, right above the charges.
5. **Detonation and the collapse run.** The palace comes down in stages behind you while everyone sprints across the roofs, using the parkour, up to the bell tower. Dragon catches them over the sea.
6. **Epilogue.** The golden dome sinks into smoke, and the Tonkinese states start to argue (this sets up Chapter 6).

## Part 4: Mechanics borrowed from other games

**Signature moves (the new thing Chapter 5 is about):**

| Mechanic | Borrowed from | In SOFOSTAP | How we build it (Godot) |
|---|---|---|---|
| Soft-toy parkour | Warframe (bullet jump), Titanfall 2 (wall-run that teaches itself) | JUMP button; you vault over ledges automatically when you run at them; wall-run on tapestries; bounce off awnings and drums (soft toys bounce); rabbits and Edith double-jump; a dodge while sprinting becomes a slide. | New toy states VAULT, WALLRUN and BOUNCE; ray checks at chest and head height; level-placed groups `runwall`, `bouncer` and `ledge`. AI squadmates use authored **parkour links** (a leap animation between points), so they never get stuck. |
| Breakable palace | Red Faction Guerrilla, Crysis | Cracked plaster walls break when a heavy hitter or a bomb hits them, which opens shortcuts. Chandeliers drop. The four pillars bring the palace down. | New `breakable.gd`: intact mesh plus pre-cut chunks (built in code). On a break, chunks become RigidBody3D with a push, fall asleep, then fade after 3 s; at most 40 alive. Collapse stages work like Chapter 4's `_collapse`. No real structural simulation: Red Faction's artists had to become structural engineers, which is far too costly for phones. |

**Supporting mechanics:**

| Mechanic | Borrowed from | In SOFOSTAP | How we build it |
|---|---|---|---|
| Rekindle | Helldivers 2 (Reinforce) | A knocked-out toy can still be revived in 2 s. If nobody does it within 12 s, they turn into a little star that floats to Little Bright. Her **Rainbow Beacon** calls every star back down in a rainbow. The chapter has a shared pool of 8 Rekindles. If it runs out, the toy wakes up at the next checkpoint: tense but never lost (Gabriel's rule). | KO timer leads to a "spark" state, the pool lives in `chapter_base`, the beacon is a Little Bright ability, and a HUD counter shows the pool. |
| Reflex moment | Metal Gear Solid V | When a guard spots you, time slows for 1.5 s with a red edge on the screen. Knock him out in time and no alarm is raised. | `Engine.time_scale = 0.3` for 1.5 s of real time, from `on_spotted`; a cooldown so it can't be abused. |
| Mark and pounce | Splinter Cell: Conviction, Arkham fear takedowns | A silent takedown earns a mark. Tap up to 3 guards to mark them, then POUNCE knocks them all out in a chain. Hedwig's marks show through walls. | Mark tokens on the toy, a tap-to-mark HUD, and the chain reuses the finisher code. |
| Disguise zones | Hitman | Each room has its own rules: chefs belong in the kitchen, footmen and guests in the ball, and nobody in the cellars. Snowy shapeshifts at wardrobes. | Extends Snowy's existing `disguise_ok` to Area3D zones with allowed outfits. |
| Guiding powder | Ghost of Tsushima (Guiding Wind) | Green and gold powder specks drift towards the current goal, instead of arrows. | One cheap GPUParticles3D whose drift points at the objective. |
| Standoff | Ghost of Tsushima | Opens the ballroom brawl: hold, then release when the guard moves. Win and 3 guards fall in a chain. | A timing prompt, then reuse of the chain finisher. |
| Posture boss | Sekiro | Goldhorn has a posture bar. Parries fill it fast, and it refills if you back off. A break gives a finisher window. HP is locked per phase. | A posture value on `enemy.gd` plus the existing `hp_floor`. |
| Hidden loading | AAA games (already in Ch1) | Convoy ride, cellar lift, roof hatch. | `prewarm.gd`. |

Saved for later: a grappling hook (too much for one chapter), bullet time and a weather system (Thor).

## Part 5: Questions for Gabriel (the default is in brackets)

1. **How the king goes:** [the explosion is seen from the roofs; his crown rolls out of the smoke. Kid-friendly, nothing shown up close.]
2. **A Darkrai hint at the end?** [No, keep saving it, as in Chapter 4.]
3. **New toys:** [Flopsy joins the roof team (huge jumps, built for parkour). Doudou could join too.]
4. **Mechanics:** [all of Part 4. Parkour and the breakable palace are the big ones; the rest are small.]

## Part 6: Build order

0. Shared parts first: JUMP and parkour in `toy.gd` (off by default), new `breakable.gd`, and Rekindle and Reflex in `chapter_base.gd`. The Chapter 1–4 tests still pass.
1. Map, palace, dome and the convoy ride (hidden loading). Screenshots.
2. Three team routes, disguise zones, and mark and pounce. Parkour route test.
3. Ballroom brawl, standoff and Goldhorn. Fight test.
4. Detonation, collapse run, Dragon pickup and epilogue. Codex entry, menu tile, unlock.
5. Probe (600 meshes / 12 lamps), web export, push.
