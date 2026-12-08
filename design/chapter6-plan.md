# Chapter 6 plan: The Green Storm

Status: **Phase 0 written, waiting for Gabriel's yes.** It follows `design/chapter-checklist.md`.
Items marked **[OG]** are Gabriel's answers. Items marked **[proposal]** are my decisions,
since he said "you can decide".

## Gabriel's answers (2026-12-08)

- **[OG] Where:** Glenwood.
- **[OG] Mood:** a stormy day, like a medieval knight film: smoke, lots of burning, heavy clouds.
- **[OG] Wilden's era:** all plant matter, made only from natural things, nothing synthetic.
- **Story, boss and new toys:** left to me.

## Canon this must fit

- Tonkinese has split, and the Wilden State attacks Moonlit at once. Moonlit wins, which ends Act 1.
- **Governor Bolko Hask** rules Wilden: loud, vain, loves parades.
- **Colonel Brasso Thump** always charges and always shouts. He must survive, because he is in Chapter 8.
- Chapter 7 shows Wilden working with the beasts of Orlov Forest.
- **Not a repeat of Chapter 4:** that was Tinselnee in stone and metal, shelling from the inlet
  and the ridge, and the palace fell. This time the attack comes **out of Glenwood Forest
  and across the farm fields**, the army is alive and green, and **the rebuilt palace holds**.

---

## 1. Mood sheet [proposal]

| | |
|---|---|
| **Time** | Late morning that turns dark: a storm front rolls in over the chapter. Rain starts only at the very end and puts the fires out. |
| **Sky** | Low charcoal clouds racing in the wind, with a few breaks where shafts of pale sun hit the fields. |
| **Colours** | Ash grey and wet mud brown everywhere; fire orange as the hot colour; Moonlit blue banners; Wilden moss green and bark brown. |
| **Light** | Firelight from burning fields and thatch roofs (warm, flickering) against cold storm light. Lightning flashes now and then. The palace windows are lit. |
| **Air** | Smoke columns rising from 5–6 fires and leaning with the wind, drifting embers, blown leaves, flying grass, low smoke on the ground. |
| **References** | Medieval battle films (smoke over fields, burning villages, banners in the wind), *Ghost of Yōtei* (wind in the grass), *It Takes Two* (toy-scale world). |
| **Sound** | Wind, thunder, crackling fire, Wilden war drums, Moonlit horns. |

**Wilden's look (all natural):**
- **Armour and weapons:** bark plates, woven reed shields, thorn spears, gourd pots of stinging spores, and pine-resin fire pots (natural, which is why things burn).
- **Rank dresswear, made from plants:**
  - leaf sunglasses for sergeants;
  - woven bark top hats for officers;
  - both for near-generals.
- **Soldiers:** new original creatures, plant-inspired and Pokémon-like but not copies, made with the sculpt tool:
  - mossy skin, leaf ears and a seed-pod tail;
  - the same rig as the Tonkinese trooper.
- **Siege:**
  - **vine catapults**, bent saplings that fling burning resin balls;
  - **rootwalkers**, walking trees used as battering rams.

---

## 2. The map [proposal]

One connected map. From the palace walls you can see all of it, and the palace is in view
from everywhere.

```
                N
   [ MOONLIT PALACE ]  rebuilt, on the hill: walls, gate, wall-walk with cannons
          |
   [ GLENWOOD VILLAGE ]  slope: cottages, green, well, smithy, chapel
          |
   ~~~~ stream ~~~~ [STONE BRIDGE] ~~~~
          |
   [ GLENWOOD FIELDS ]  wheat, hedgerows, windmill farm, haystacks; Rai's army lines
          |
   [ FOREST EDGE ]  Wilden's camp in the trees: drum stage, catapults, Hask's parade float
                S
```

| Area | Size | Walk at toy pace |
|---|---|---|
| Palace walls and gate | 80 × 60 m | — |
| Village slope | 120 × 90 m, 14 cottages (4 you can enter) | about 40 s |
| Stream and bridge | 12 m bridge, 2 fords | — |
| Fields | 220 × 160 m, split by hedgerows into 6 fields of about 50 m | about 70 s |
| Forest-edge camp | 120 × 60 m of clearings under the trees | about 40 s |

- **Total:** palace gate to forest camp is about 2.5 minutes on foot, far smaller than Chapter 5's palace.
- **Each space is dressed** like a real farm and village, not scattered (see section 6).

---

## 3. The story [proposal]

1. **Cutscene: "The forest is moving."**
   - A grey morning in rebuilt Glenwood, with home guard drills and villagers working.
   - From the wall, Hedwig sees the treeline creep forward: it is the Wilden army, rootwalkers among the trees.
   - Hask's herald reads a long, vain proclamation. A war drum answers, and the first resin balls set the wheat on fire.
2. **Four teams at once** (section 4). You switch teams freely, and each team's results help the others.
3. **Mid-boss: Colonel Thump's charge at the bridge.**
   - Thump charges on a huge beetle (a natural mount) to take the bridge.
   - You can't stop him head-on. Dodge so he slams into the mill wall or the haystacks, then hit him while he is stunned.
   - After three crashes his beetle bolts with him, still shouting, and he lives for Chapter 8.
4. **Finale: the Grand Bloom.**
   - Hask comes out of the forest on his parade float: a colossal walking tree decorated like a carnival float, with a beetle drum band on a platform and Hask on a throne in the canopy.
   - The drums drive the whole Wilden army: while they play, Wilden soldiers don't break.
   - The big battle: Rai's regiments against the Wilden army across the burning fields. Each toy takes its own opponent (brawl mode), with a background crowd army as far as you can see.
   - **Boss phases (mechanics, not just HP):**
     1. **Roots:** when it stops to "plant" its roots, it's anchored. Cut the three root anchors.
     2. **Drums:** burn or cut the drum platform. Wilden morale breaks and regiments start to run.
     3. **Canopy:** climb the vines (parkour) to the canopy deck and duel Hask (posture bar, 60–120 s).
5. **Ending.**
   - Hask escapes on a giant seed glider, shouting that his parade is "postponed".
   - The storm finally breaks into rain, which puts the fires out.
   - Rai and General Thistle on the wall.
   - A captured Wilden officer mutters that "the beasts in Orlov will finish what we started", leading into Chapter 7.

---

## 4. Teams and role cards [proposal]

**New toys:**
- **Lasagna** (penguin in a sweater who slides): mud and rain make this his chapter.
- **Melon** (protective hedgehog who rolls): perfect for bowling through ranks.

Both get stand-in models until Blender.

| Team | Toys | Where |
|---|---|---|
| **Line** | Ellen, William, Sheepy, Snorlax, Chockles | the fields and the bridge, beside Rai's army |
| **Fire** | Rudolph, Thor, Vanilia, Rocket | the fields: the firebreak and the catapults |
| **Village** | Little Bright, Sophie, Melon, Bruno | the village slope |
| **Forest** | Edith, Hedwig, Lasagna, Haneda | the Wilden camp in the forest edge |
| **Sky** | Dragon (fire strafes) and Paddington (radio on the palace signal tower) | above everyone |

### Line team: hold the hedgerows
- **Start:** by default you start on the Line team, at Rai's banner.
- **Job:** hold three hedgerow lines in turn, against waves of about 20–30 real fighters near you plus crowd regiments behind them. Then hold the bridge for the Thump fight.
- **Leave and return:** your team tab. A team you leave keeps fighting on its own and doesn't lose ground while you're away.
- **What others see:** the hedgerow line held, shown on the minimap, and Rai's radio lines.
- **If it goes badly:** no failure. The line falls back one hedgerow, and the tension rises.

### Fire team: turn the fire against them
- **Jobs:**
  - Rocket rigs **four firebreak points** across the wheat (hold Use at each).
  - Thor climbs the windmill and **turns the wind** (a short hold, then lightning), so the fire blows south into Wilden.
  - Rudolph and Vanilia then **wreck three vine catapults**: bombs, and carrots for the crews.
- **Depends on:** the Forest team marks the catapults first; until then they show only as "?" on the map.
- **Helps:** a lit firebreak with the wind turned stops wave 3 from reaching the Line team.
- **Leave and return:** each point stays done. Thor's windmill climb has a return prompt at its foot.

### Village team: save Glenwood
- **Jobs:**
  - Get **8 villagers** out of burning or threatened cottages, 4 of them indoors, and lead them up to the palace gate.
  - Run a **bucket chain** at the well to save the chapel roof.
  - Little Bright heals wounded home guard, using her existing Rekindle beacon.
  - Melon rolls through the spore-pot throwers.
  - Bruno guards the green.
- **Helps:** when the village is clear, Bruno and Melon go to the bridge for the Thump fight.
- **Return:** villagers wait where you left them (shown with icons).

### Forest team: in the enemy camp (stealth)
- **Jobs:**
  - Hedwig scouts from a tall pine and **marks the catapults** (tags last 30 s and show on every toy's screen and on the minimap).
  - Edith sneaks into Hask's tent (guards can't see her from behind) and steals his **Victory Parade plan**, a vain document listing the parade route through Glenwood. It shows where the Grand Bloom will stop to plant its roots.
  - Haneda cuts the drum band's **drumskins**: the drums are weaker in the finale.
  - Lasagna slides down the muddy bank to bring the plan back.
- **Helps:**
  - marking unlocks the Fire team's catapults;
  - the parade plan puts root markers on the finale map;
  - the drumskins mean phase 2 needs fewer hits.
- **If spotted:** Chapter 5's reflex slow-mo, then a fight. Nothing fails for good.

### Sky
- Dragon's fire strafes come in on the big waves (the existing system).
- Paddington is the radio voice, alongside Rai.

---

## 4b. Learned from Dark Souls and soulslike games [OG: "Dark Souls / soulslike games"]

Mechanics only: nothing copied from those games (no names, places or look). Combat already has
wind-ups, yellow and red (unblockable) warnings, parry, stagger and finishers. Chapter 6 adds:

| Soulslike idea | In Chapter 6 | Where in code |
|---|---|---|
| **Checkpoints** (bonfires) | **Moonlit lanterns** at the palace gate, the village green, the bridge, the windmill and the forest camp's edge. Hold Use to light one. Lit lanterns are where knocked-out toys wake up, and they refill flasks. | `souls6.gd` |
| **No game over, but it still matters** | Knocked out → "KNOCKED OUT" card → you wake at the last lantern after a few seconds, with your team. Nothing is lost for good (canon: toys are never lost). Enemies that were nearly dead stay hurt. | `souls6.gd` |
| **Stamina** | A thin stamina bar under the health bar: attacks, dodges and blocking cost it; it refills fast when you stop. Empty means slow swings and a broken guard. **Only on in Chapter 6** (a `stamina` flag in toy.gd, off by default). | `toy.gd` |
| **Limited healing** (flasks) | **3 honey flasks** per toy, in the gear wheel. Drinking one takes a second you can be hit in. Refilled at lanterns. | `gear_wheel.gd`, `souls6.gd` |
| **Shortcuts** that loop back | The mill's back gate, the palace wall ladder and the chapel's side door open only from the far side, then link straight back to a lantern. | `chapter6.gd` |
| **Readable elites** | **Thornknights**: big Wilden elites in bark plate with slow, heavy, delayed swings (a pause before the hit), so you learn their timing and punish the recovery. 6 on the map, each guarding something worth having. | `enemy.gd` move set |
| **Boss arenas** | A wall of burning thorns closes behind you; the boss's name and a long bar appear at the bottom of the screen; each phase has 3–4 telegraphed moves with clear punish windows; a phase change at half health (the Grand Bloom catches fire). | `bloom6.gd`, `hud.gd` |
| **Story in the world** | 8 **notes** to find (a Wilden soldier's letter home, Hask's parade seating chart, a villager's diary…). Each goes into the codex. | `codex_data.gd` |
| **Earned rest** | Lighting a lantern brings a quiet moment: the music drops, the rain hisses, the toys sit down for a second. | `souls6.gd` |

The time budget below already includes learning the Thornknights and the boss.

---

## 5. Buttons and time

**Buttons:** no new buttons. Each action already has its own:

| Button | What it does in Chapter 6 |
|---|---|
| Attack | attacks, plus takedowns from behind |
| Use (hold) | firebreaks, the wind, the bucket chain, leading villagers |
| Dodge | dodge, or a belly-slide while running (Lasagna) or a roll (Melon) |
| Jump | jump and parkour (vines on the Grand Bloom) |
| Pounce | Hedwig and Edith's pounce |
| Gadget wheel | gadgets, potions and spells |
| Team tabs | switch teams |

**Time budget** (a real player; the bot times each part):

| Part | Minutes |
|---|---|
| Opening cutscene (skippable) | 1.5 |
| Four teams (about 3 each) | 12 |
| Thump at the bridge | 1.5 |
| Grand Bloom battle and boss | 5 |
| Ending | 1 |
| **Total** | **about 20** |

---

## 6. Spaces (hand-placed, by purpose)

Room plans (SVG) come for approval in Phase 3, before dressing. The spaces:

- **Palace wall-walk and gate:** cannons, powder kegs, a signal tower, the home guard posts.
- **Village:** the green (well, notice board, market stalls) and the smithy (forge, anvil, tools on the wall).
- **Enterable cottages:**
  - a family cottage (table set for breakfast, cradle, hearth);
  - a baker's (oven, flour sacks);
  - a weaver's (loom, wool baskets);
  - the chapel (pews, the bell rope).
- **Fields:** wheat in rows, hedgerows with gates, haystacks, carts and a scarecrow.
- **Windmill farm:** the mill (stairs inside up to the cap), the farmhouse yard, a pigsty and a water trough.
- **Wilden camp:**
  - Hask's grand tent (made of leaves, with a mirror pool he admires himself in, and parade banners);
  - the drum stage;
  - the resin cookery;
  - moss bedrolls and the catapult yard.
- **The Grand Bloom:** canopy deck, throne, drum platform and vine climbs.

Assets: the packs we already have (Medieval Village, Quaternius props, Nature, Furniture),
real CC0 materials (wet mud, wet stone, thatch, bark, moss), and the sculpt tool for Wilden
creatures. Nothing new needs downloading. Chapter 4's Glenwood palace and village code is
reused intact and dressed up.

**Phone budget:**
- at most 600 meshes and 12 real lamps (fires use glowing cards and a few real lights);
- rain only close to the camera;
- the background army is one crowd mesh;
- the web download stays under 100 MB.

---

## 7. Build order (Phase 1 onwards)

1. **Blockout:**
   - the map in grey boxes with real collision, stairs, doors and walking routes;
   - the story wired from start to end;
   - solid audit, spawn checks and shoulder-cam pictures.
2. **Mechanics:**
   - modules for each team (`line6`, `fire6`, `village6`, `forest6`), plus `bloom6` (the boss) and `storm6` (weather, fire and smoke);
   - Thump and the Grand Bloom tuned with the real fight test.
3. **Spaces, one area at a time:**
   - room plans for your approval;
   - hand-placed dressing and detail;
   - NPCs with jobs;
   - materials, lighting and effects to match the mood sheet.
4. **Check once at the end:**
   - every test, and the timing;
   - Chapters 1–5 still working;
   - the web build played at phone size;
   - a picture tour.
   Then push.
