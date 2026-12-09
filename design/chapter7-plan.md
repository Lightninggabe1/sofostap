# Chapter 7 plan: Into Orlov Forest

Status: **Phase 0 written, waiting for Gabriel's yes.** It follows `design/chapter-checklist.md`.
- **[OG]** marks Gabriel and Hannah's own story, from `design/campaign-brief.md` ("Chapter 7 in full"), and Gabriel's answers.
- **[proposal]** marks my ideas, which fill the gaps.

Gabriel's new rule on soulslike elements (passed on by the Chapter 6 session) is now in.

## Gabriel's answers (2026-12-09)

- **[OG] Mood:** a spooky fairy tale, with some horror elements.
- **[OG] Enemies:** fairy-tale monsters.
- **[OG] The castle:** built by the beasts, not an old ruin.
- **[OG] Soulslike rules** (his words: "only lanterns or whatever the checkpoints are called should exist. no limited healing and no stamina. but the Thornknights can be kept"):
  - **Checkpoint lanterns: yes.** Knocked-out toys wake at the last lit lantern. The lanterns are: the Plot gate, the shack's hearth, the deep-wood glade and the castle's root hollow.
  - **Late-swing elites like the Thornknights: yes.** The Beasts are Chapter 7's version: slow, heavy, delayed swings you learn to punish.
  - **No stamina, no honey flasks and no lore notes to collect.** Healing works as in Chapters 1–5 (Little Bright, Sophie, and waking at a lantern).

## Canon this must fit [OG]

- **Goal:** find a Tonkinese artifact hidden in Orlov Forest. **It is not found.** The Wilden soldiers guarding the forest show it matters, and it turns up in a later chapter.
- **The forest:** Orlov is always dark because of its thick leaves, and its nights are darker still. The enemies are **Shadow-birds, Ghosts and Beasts**, and the Beasts' castle stands in the forest.
- **New toy: Fizz,** a frog disguised as a Christmas tree. His ornaments turn black when enemies are near.
- **The team** sets off from **Galbraith's Plot** (Mr Galbraith's munitions factory, next to the forest on the Moonlit map) and comes back there through Smanbow's portals.
- **What it sets up:** Wilden is working with the forest beasts, which leads into Chapter 8.

---

## 1. Lessons from Chapter 6, built in from day one

| Chapter 6 problem | What Chapter 7 does instead |
|---|---|
| **834 meshes** against the 600 phone target, found only at the end. Most were soldiers and toys. | The darkness helps: fog hides anything past about 35 m, so only nearby enemies exist. The cap is **24 live enemies**, and the probe runs at every blockout gate, not just at the end. |
| **Placeholders stayed in:** there was no herald model, and the sails were a plain cross. | Every special model is listed in section 7 with how it gets made. Nothing ships as a grey box. |
| **The solid audit and z-fight scan were Chapter 5-only**, so Chapter 6 never got them. | Make both scans work for any chapter first, then run them on Chapter 7 from the blockout onwards. |
| **The guards' vision cones read as grey discs.** | Every marker must read clearly **in the dark**: glowing edges, not flat grey. |
| **Area plans came one at a time**, and each waited for approval. | The four spaces are listed now (section 6), so the Phase 3 SVG plans can all go for approval together. |
| Chapter 6's systems work well (checkpoint lanterns, the Thornknight move set, the boss bar, PalaceLife batching). | Reuse them through `chapter_base`. Don't copy them. |

---

## 2. Mood sheet

| | |
|---|---|
| **Feel** [OG] | A spooky fairy tale with some horror: a dark storybook at toy scale. |
| **Time** | Late afternoon under the leaves, which already looks like dusk. Then a deep night from 10pm to 4am. Grey-blue dawn at the very end, back at the Plot. |
| **Light sources** | Shafts of moonlight through holes in the canopy, glowing mushrooms and moss, the shack's hearth and lanterns, Fizz's ornaments, Smanbow's magic and the portals, and the castle's green bonfires. |
| **Colours** | Deep blue-black and moss green; warm lantern gold as the "safe" colour; the castle's sickly green fire; the portals' purple and white. |
| **Air** | Low ground fog, drifting spores, falling leaves, and breath-fog by the shack. |
| **Horror touches** [proposal] | Pairs of eyes blinking in the dark past the light, a ghost that crosses the path and is gone, branches creaking with no wind, a lantern guttering out by itself. Short and rare, never gore. |
| **References** | Storybook forests (*It Takes Two*'s toy-scale worlds); the dark-forest stretch of fairy-tale films; *Ghost of Yōtei*'s moonlit grass. |
| **Era** | Orlov Forest is wild and old. The shack is an old woodcutter's hut. The castle is made by beasts (trunks, bones and dark stone). Galbraith's Plot is a present-day factory gate. Wilden soldiers keep their all-natural plant look from Chapter 6. |
| **Sound** | Owls, creaks, wind high in the leaves, a far-off howl, the hearth crackling, and Fizz's ornaments tinkling as they change colour. |

### The enemies (fairy-tale monsters) [OG types and look; designs are a proposal]

| Enemy | Look | How it fights | The mechanic |
|---|---|---|---|
| **Beasts** | Big hunched storybook wolf-bears in bark and bone armour, with glowing yellow eyes and long arms. | Slow, heavy swings; **grab**: they pick a toy up and run for the trees. | Hit a carrying Beast to make it drop the toy. A grab is how Dragon is taken. |
| **Ghosts** | Classic sheet ghosts, pale and see-through, with hollow eyes and a faint wail. | Float through walls and chill you (slow, damage over time). | **Only solid in light.** In the dark your hits pass through them. Lantern light, the hearth, Smanbow's light orb or a bomb flash makes them hittable. |
| **Shadow-birds** | Black storybook crows with glowing eyes; they come in flocks. | Dive in from the canopy, peck, then fly away. | They **snuff out lights:** torches and lanterns go dark, so ghosts get stronger. Relight them with Use. |
| **Wilden soldiers** | The Chapter 6 plant soldiers. | As in Chapter 6. | They arrive with the Beasts at 2am. This shows the alliance [OG]. |

**Rank by dresswear** (canon for every faction): the Beast chief wears a bark top hat; Wilden officers wear their leaf sunglasses.

---

## 3. The map [proposal]

One connected map, about 2.5 minutes' walk from end to end. The castle's green glow can be
seen from the shack through a gap in the trees, so you always know where it is.

```
                         N
          [ THE BEASTS' CASTLE ]  grown out of the biggest tree: gate, yard, hall, the cage
                    |
           (root hollow)  ← the sneak route under the wall
                    |
        ~~ DEEP WOOD ~~  moonlit glades, a stream, the Wilden post (the artifact clue)
                    |
          [ THE SHACK CLEARING ]  woodcutter's shack, woodpile, well, 4 lookout spots
                    |
        ~~ FOREST PATH ~~  the trail in: fallen logs, mushroom rings
                    |
          [ GALBRAITH'S PLOT GATE ]  the factory fence, a loading yard, the magical gate
                         S
```

| Area | Size | Walk at toy pace |
|---|---|---|
| Galbraith's Plot gate | 40 × 30 m | — |
| Forest path | 140 m, winding | about 45 s |
| Shack clearing | 50 × 50 m; the shack is 10 × 8 m with 2 rooms and a loft | — |
| Deep wood | 160 × 80 m | about 50 s |
| The Beasts' castle | 90 × 70 m: yard, great hall, cage chamber | about 40 s inside |

No room is wider than 20 m except the castle yard (an arena).

---

## 4. The story, beat by beat

| # | Beat | Playable? | What you do |
|---|---|---|---|
| 1 | **[OG] Setting off.** The whole team leaves Galbraith's Plot. | **Yes** [proposal] | A short walk-in. Fizz is introduced (Smanbow: "Why is the tree walking?"). You search two spots for the artifact on the way and find nothing but claw marks. You reach the shack as the light fails. |
| 2 | **[OG] The shack.** Dragon, Ellen, Little Bright and William stand guard. | Cutscene | Everyone settles in for the night. Dragon grumbles that the leaves are too thick to fly. |
| 3 | **[OG] First attack.** Shadow-birds, Ghosts and Beasts hit the shack. | **Yes** [proposal] | You play the four guards. The birds snuff the lanterns one by one and the ghosts turn solid less and less. This fight **can't be won**: after about 2 minutes the last light goes out. In a short dark cutscene, Ellen and Little Bright are knocked out [OG] and the Beasts carry Dragon away [OG]. |
| 4 | **[OG] Castle rescue.** Smanbow, Fizz, William, Rudolph and Snorlax break in and free Dragon. | **Yes** | See section 5: a two-group stealth-and-fight level, ending with the Beast chief. Dragon is hurt and can't go on [OG]; Snorlax carries him back. |
| 5 | **[OG] The night watch.** Three shifts, 10pm–12, 12–2am and 2–4am. | **Yes** | Calm, creepy patrols (section 5). Shifts 1 and 2: "nothing" happens [OG], except scares. In shift 2 Smanbow notices Fizz's ornaments [OG]. |
| 6 | **[OG] The 2–4am attack.** Fizz's ornaments go black. The Beasts attack with Wilden soldiers. | **Yes** | The long wave defence of the shack (section 5). |
| 7 | **[OG] Escape.** Smanbow opens a ring of portals; Sheepy leads the enemies away by bleating, then jetpacks into the portal and **THUMP**s into the magical gate. | **Yes** | Sheepy's decoy run (section 5), then the comic ending at the Plot at dawn. |

**The artifact clue** [proposal]: during the decoy run Sheepy passes the **Wilden post**, a
ring of Wilden soldiers around a sealed stone block with Tonkinese green-and-gold marks. There
is no time to stop. Sheepy, at the Plot: "Whatever they're guarding... we're coming back for
it." It is never found here [OG].

---

## 5. Role cards

### Beat 3: The first attack (Dragon, Ellen, Little Bright, William) [proposal]
- **Start:** you start as William at the door; switch between the four with the team tabs.
- **Job:** keep the 4 lanterns lit (Use) and fight in their light. Little Bright heals.
- **Dragon can't fly here.** He fights on foot with fire breath, which also lights things.
- **How it ends:** scripted, after about 2 minutes or when 3 lanterns are out, whichever comes first. It is not a failure: the banner says **"THE LIGHTS GO OUT"**.

### Beat 4: The castle rescue (two groups that need each other)

| Group | Toys | Route | Job |
|---|---|---|---|
| **Sneak** | Fizz and Smanbow | the root hollow under the wall | Fizz's ornaments are the radar: they darken as enemies get near, so you can time your moves. Smanbow carries the **light orb** (gadget wheel), which makes ghosts solid so you can deal with them quietly. Together they reach the **gate winch** and open the gate from inside. |
| **Gate** | William, Rudolph and Snorlax | the front | They wait in the trees until the gate opens (a "waiting" status on the team tab), then storm the yard. Rudolph bombs the **bone barricades**; William and Snorlax hold the yard. |

- **Who goes first:** like Chapter 5's cams, the Gate group can't start until the Sneak group opens the winch. Before that, its tab reads "Waiting for the gate".
- **If spotted (Sneak):** Chapter 5's reflex slow-mo, then a fight. Nothing fails for good.
- **Leave and return:** each group waits where you left it. The minimap shows the walking route (fbc0922).
- **Boss: Grizzlemaw, the Beast chief** [proposal] (bark top hat). He guards Dragon's cage in the great hall, which is lit only by green bonfires.
  - **Mechanic:** he puts the bonfires out by stamping. In the dark he is hard to see and hits hard.
  - **To win:** Rudolph re-lights a bonfire with a bomb, or Smanbow drops the light orb. While Grizzlemaw stands in light he is **dazzled** and open to hits.
  - **Phases:** at half health he tears the cage door off and uses it as a club.
  - **Time:** 60–120 s in the fight test.
  - When he is beaten he limps off into the dark, saying he'll be back (he returns at 2am).
- **Freeing Dragon:** Snorlax holds Use to carry him back to the shack. The walk out is quiet but tense, with Fizz's ornaments flickering.

### Beat 5: The night watch (a calm, creepy patrol)

| Shift | Guards [OG] | What you do |
|---|---|---|
| **10pm–12** | Sheepy, Pretzy, Melon, Boubou | Walk the 4 lookouts and stop at each for a few seconds (Use). Scares only: eyes in the dark, a ghost crossing the path. **Nothing attacks** [OG]. |
| **12–2am** | Melon, Vanilia, Flopsy, Doudou | The same, with different scares. At the end there is a small cutscene: Smanbow sees Fizz's ornaments darken as a shadow-bird passes over [OG]. Smanbow and Fizz go to sleep outside as the alarm [OG]. |
| **2–4am** | Bruno, Fizz, Timmy, Rudolph, William, Snorlax | You start the round. Halfway through, Fizz's ornaments go black, every one of them [OG], and the defence begins. |

- A shift ends when its 4 lookouts are checked. A clock on the HUD shows the time.
- Each shift takes about 1 minute.

### Beat 6: The 2–4am defence (a long wave fight) [OG]
- **Team:** Bruno, Fizz, Timmy, Rudolph, William and Snorlax [OG].
- **6 waves** from 3 sides of the clearing, about 6 minutes in all:
  - waves 1–2: Beasts and Ghosts;
  - wave 3 onwards: **Wilden soldiers** [OG];
  - wave 5: Shadow-bird flocks;
  - wave 6: **Grizzlemaw returns** with a Wilden officer.
- **Jobs between fights:**
  - relight the torches the birds snuff out (Use);
  - nail planks back over the shack windows (hold Use);
  - stop Beasts from **grabbing the sleeping toys** (a grab shows on the minimap: chase the Beast and hit it to make it drop the toy).
- **Each toy's strength:**
  - Bruno's heavy landings;
  - Timmy's spin through a crowd;
  - Rudolph's bombs as flashes (which make ghosts solid);
  - William's fists and dark magic;
  - Snorlax blocking the door;
  - Fizz, whose ornaments warn of the next side to be attacked.
- **Grizzlemaw, round 2:** he tries to rip the roof off. While he is pulling the planks his back is open.
- **If it goes badly:** no failure. Toys wake at the hearth.

### Beat 7: Sheepy's decoy run [OG]
- **Start:** you play Sheepy. Smanbow opens the portal ring by the shack and everyone else goes through.
- **Bleat:** press Use to bleat, and enemies within 25 m chase you. In the dark, Wilden soldiers cheer the "evil black sheep" [OG].
- **The run:** lead them on a loop through the deep wood, past the Wilden post (the artifact clue), and back to the clearing. Then hold Jump to jetpack into the last portal.
- **The end:** the dawn cutscene at Galbraith's Plot. Sheepy flies out of the portal straight into the magical gate. **THUMP** [OG]. Mission over. Fizz joins SOFOSTAP.

---

## 6. Spaces (Phase 3 plans, all at once)

| Space | By purpose |
|---|---|
| **Galbraith's Plot gate** | The factory fence and gatehouse, a crate loading yard, Mr Galbraith's notice board, and the **magical gate** (a tall arch of brass and runes, which is the portal's end point). |
| **The shack** | Front room (hearth, table, benches, hooks for coats); back room (bunks and bedrolls for sleepers); loft (a lookout window); outside (woodpile, chopping block, well, a lantern post at each lookout). |
| **Deep wood** | Moonlit glades, a stream with stepping stones, mushroom rings, a fallen giant tree you can walk along, and the Wilden post. |
| **The Beasts' castle** | Grown from the biggest tree: walls of trunks and bones, a bone gate and winch, the yard (fire pits and gnawed logs), the great hall (green bonfires and a throne of antlers and roots), and the cage chamber. |

The plans follow `intentional-design`: furniture in groups by use, then a detail layer. No scatter.

---

## 7. Models: every special one, and how it gets made

| Model | How |
|---|---|
| **Fizz** | Built in code (`plush.gd`), like Lasagna and Melon: a green frog body inside a cone tree with ornament spheres. The ornaments' colour is driven by how near enemies are, so the warning works in the model itself. |
| **Beasts, Grizzlemaw** | Sculpt tool on the trooper rig, bigger and hunched; Grizzlemaw adds the bark top hat. |
| **Ghosts** | A sheet mesh with see-through glow, and a solid version when lit. |
| **Shadow-birds** | Low-poly crow, flock-animated (a single batched mesh per flock, for the phone budget). |
| **Shack, castle, magical gate** | Medieval Village pack pieces and Nature pack trunks, plus code-built bone pieces. |
| **Wilden soldiers** | Reused from Chapter 6. |

---

## 8. Buttons and time

**Buttons:** no new buttons.

| Button | Chapter 7 |
|---|---|
| Attack | attacks, plus takedowns from behind (Sneak group) |
| Use (hold) | light or relight lanterns and torches, nail planks, open the winch, carry Dragon, check lookouts, **Sheepy's bleat** |
| Dodge | dodge |
| Jump | jump; hold it for Sheepy's jetpack at the last portal |
| Gadget wheel | Smanbow's light orb, Rudolph's bombs |
| Team tabs | switch toys or groups |

**Time budget** (a real player; the bot times each part):

| Part | Minutes |
|---|---|
| Setting off and the walk to the shack | 2 |
| Cutscenes (skippable) | 2 |
| First attack | 2 |
| Castle rescue and Grizzlemaw | 6 |
| Night watch, 3 shifts | 3 |
| 2–4am defence | 6 |
| Sheepy's decoy run and ending | 2 |
| **Total** | **about 23** |

**Phone budget:**
- at most 600 meshes, 24 live enemies and 12 real lamps;
- mushrooms and ornaments use glowing materials, not lamps;
- fog past 35 m;
- the web download stays under 100 MB.

---

## 9. Build order (after your yes)

1. **Shared fixes first:** make the solid audit and z-fight scan work in any chapter.
2. **Blockout:**
   - the whole map in grey boxes with real collision, the walking route and all 7 beats wired;
   - the flow test running from start to end;
   - solid audit, spawn check, probe and shoulder-cam pictures.
3. **Mechanics:**
   - modules: `forest7` (darkness, light and fog), `foes7` (Beasts, Ghosts, Shadow-birds), `castle7` (rescue and Grizzlemaw), `watch7` (shifts and the defence), `escape7` (Sheepy's run);
   - Fizz's ornaments;
   - fight tests for Grizzlemaw twice.
4. **Spaces:** SVG plans for the four spaces, then hand-placed dressing, light and effects for each area.
5. **Check once at the end**: every test, Chapters 1–6 still working, the web build at phone size, and a picture tour. Then push.

## Questions (each has a default)

1. **Beast chief's name:** "Grizzlemaw" is my invention. Default: keep it.
2. **The first attack can't be won:** is that OK? Default: yes; it is short and ends in the "lights go out" moment.
3. **Mr Galbraith** sees the team off at the start. Default: yes, as a short cameo.
