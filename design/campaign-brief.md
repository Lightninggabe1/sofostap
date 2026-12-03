# Build brief: the campaign layer on the world map

Self-contained. Don't read the memory files, the map photos or `design/game-systems.html`;
everything needed from them is below. Read scripts only where the line hints point.

## Goal

A new level, `campaign`, that turns the world-map diorama (`world_map.gd`) into a
turn-based war table. Moonlit fights Magical World War II one turn at a time:

- move armies and fleets between kingdoms;
- send SOFOSTAP on operations;
- fight battles, either played or auto-resolved;
- watch the story chapters happen.

Results flow back onto the felt map as moving pieces, threat arrows, occupied kingdoms and
captured powder banks.

The first version plays on the world map only. The Moonlit map stays a view; the home front
there is phase E. The campaign must run as a phone web build in landscape, with one-handed
taps.

## Canon you must respect

**Factions at the start (Chapter 1):**

| Group | Kingdoms |
|---|---|
| Enemy | Tonkinese (one empire; Wilden is still part of it), Hawthorne (underground, hidden), Tinselnee, Warzen |
| Ally | Strattle, Quincer, Cliggard, Opal, Parasol |
| Neutral | Mackard |

- Balaria starts neutral and becomes an ally in Chapter 3.
- Parasol, Opal and Warzen together make up the Tri-Pow Kingdom (A-side and B-side).

**People and armies:**

- Rai (a Raichu) is Commander-General of the Moonlit Army and leads it on the map. He is
  separate from SOFOSTAP.
- Teddy is the advisor and tutorial voice.
- Every soldier on every side is a Pokémon in looks only, with no Pokémon powers.
- There are no tanks. Guns, cannons and planes exist. Melee matters more than shooting.

**Dark powder:**

| Type | Look | Notes | Stored in |
|---|---|---|---|
| Tonkinese | green with gold specks | common, banks everywhere | hourglasses |
| Tinselnee | silver with white specks | rarest, weakest | orbs |
| Hawthorne | black with purple specks | strongest, rare | Haw Flakes |

Enemies use dark magic, which is attack-only, strong, and needs powder. William and Smanbow
use powder from banks Moonlit has captured.

**Story order (fixed; the big events always happen as written):**

1. **Minnashore bank:** a SOFOSTAP raid on the Tonkinese powder bank under Minnashore City.
   Already built as level `mission`.
2. **Tinselnee attacks Quincer** while SOFOSTAP is there on a routine visit between
   kingdoms, and is repelled.
3. **Balaria deal:** Balaria joins Moonlit.
4. **Tinselnee demolishes Moonlit Palace** in Glenwood Village. The palace is rebuilt.
5. **SOFOSTAP infiltrates the Tonkinese palace** and blows up the king.
6. **Tonkinese splits into states.** Wilden State attacks Moonlit. A field battle against
   Wilden already exists as level `battle`.

These six chapters are **Act 1**, as Gabriel and Hannah wrote it. Acts 2 and 3 are drafted in
"Story beyond Act 1" below. They aren't in this build: after Chapter 6 the campaign stays in free play.

**Losing:** regions and even the capital can be lost. It must feel tense but be easy to win
back. There is never a game over.

**Unit ranks** show as dresswear on enemy pieces:

| Dresswear | Rank |
|---|---|
| nothing | grunt |
| sunglasses | sergeant |
| top hat | officer |
| top hat and sunglasses | near-general |

**Names:** the rulers and commanders named in "Story beyond Act 1" are the canon cast.
Any new names must be original (no Pokémon or film names) and kid-appropriate.

## Design in one screen

**Units:** one turn is one **week**, shown as "WEEK 7" on a felt dial on the table edge.

**Board:** the 13 kingdoms are the spaces. Two kingdoms are adjacent when:

- they share a land border (detect a shared point in `world_data.gd` `LANDS`). The pairs
  that do are Tonkinese–Wilden, Tonkinese–Warzen, Warzen–Opal, Opal–Parasol,
  Quincer–Tinselnee and Moonlit–Hawthorne. Or:
- a sea lane in `ROUTES` connects them.

That gives about 12 links, small enough to read on a phone.

**What sits on the board:**

| Piece | Holds | Rules |
|---|---|---|
| Army | up to 6 units: `rifles`, `melee`, `cavalry`, `cannon` (the same keys as `regiment.gd` `TYPES`), plus a general | Moves one link per turn. |
| Fleet | up to 4 ships | Needed to cross a sea lane. An army moving over a lane rides a friendly fleet already on that lane's start kingdom, or waits. |
| Threat | an enemy plan aimed at a kingdom, such as "Tinselnee → Quincer, 2 weeks" | Shown as a red stitched felt arrow with a week counter. When the counter hits 0 the attack lands: a battle if an army defends, otherwise the kingdom falls. |

Special kingdoms:

- **Strattle** (sky): reachable by air only (see open question 6).
- **Balaria** (underwater): never enterable. It acts through its fleet after the Chapter 3
  deal.

**Kingdom state:**

- `owner`: whose flag flies;
- `status`: `free`, `threatened`, `occupied` or `liberated`;
- `garrison`: 0–3;
- `bank`: a powder type, or none;
- `bank_owner`.

**Resources** (four; Supplies comes later):

| Resource | Start | Gained from | Spent on |
|---|---|---|---|
| Gold | 300 | +60 a week for Moonlit, +10 per friendly ally | recruiting (rifles 60, melee 50, cavalry 90, cannon 110, ship 120) and garrisons (40) |
| Munitions | 40 | +15 a week from Galbraith's Plot | cannons and planes cost 10 each; an attack battle costs 5 |
| Powder | — | +1 a week of each type from each captured bank | unlocks William and Smanbow in battles and operations; 1 powder makes them heroes for that fight |
| Intel | 0 | operations, Hedwig, Paddington | lifting fog on a kingdom for 3 turns (2), revealing a hidden threat (3) |

Powder is three counters, one per type.

**Fog:** kingdoms you don't own and haven't scouted sit under a grey felt "fog cloth" (a soft
draped mesh). Hawthorne is always fogged until its story beat.

### Turn phases

1. **Orders (player).** Tap a kingdom or piece, then use the card's action buttons:
   `MOVE ARMY HERE`, `RECRUIT`, `GARRISON`, `LAUNCH OPERATION`, `ASK ALLY FOR HELP`,
   `OPEN IN ARCHIVES`. `END WEEK` sits bottom-right.
2. **Clashes.** Every contested kingdom becomes a clash card: `FIGHT IT` (loads level
   `battle`) or `AUTO-RESOLVE`. Then operations resolve: `PLAY` if a level exists, otherwise
   auto-resolve.
3. **World.** The enemy AI moves pieces, places and advances threats, and allies act. Story
   triggers are checked.
4. **Dispatch.** Teddy's card summarises the week in 2–4 lines ("Tinselnee is massing on the
   Quincer coast. Two weeks, maybe less."), with Rai's line when an army is involved.

### Operations (SOFOSTAP)

Each operation card has:

- a kingdom;
- the roles it needs, picked from `hacker`, `thief`, `infiltrator`, `demolition`, `scout`,
  `muscle`;
- an effect;
- an optional playable level.

The player assigns toys to slots. Toys are on the roster in `toy.gd`/`toy_model.gd`; use
their ids and keep a role-tag table in `campaign_data.gd`.

Success chance for an auto-resolved operation:

- 55% base;
- plus 12% for each slot filled by a toy with that role;
- minus 10% for each tired toy;
- clamped between 25% and 95%.

**Tired toys:** a toy used in an operation or a battle, or knocked out in one, is tired the
following week.

**Failure is gentle:** no toys are lost and the operation stays available, with a +10%
bonus next time.

**Operation effects:**

| Effect | What it does |
|---|---|
| `capture_bank` | The bank flips to Moonlit and its powder flows to you; the enemy kingdom loses its dark-magic bonus. |
| `steal_docs` | +3 Intel and reveals every threat for 3 weeks. |
| `sabotage` | The target army loses one unit, or a threat gets +1 week. |
| `scout` | Lifts fog on the kingdom for 3 weeks. |
| `story` | Advances the chapter. |

### Auto-resolve

Unit power: rifles 1.0, melee 1.1, cavalry 1.4, cannon 1.6. A side's power is the sum of
its unit powers times these modifiers:

| Modifier | Effect |
|---|---|
| Defender | ×1.15 |
| Rai leading | ×1.10 |
| Each hero toy attached | ×1.08 |
| Enemy holding a powder bank in that kingdom | ×1.10 |
| **Moonlit always** | ×1.12 (the hidden "lean") |

`p_win = ours^2 / (ours^2 + theirs^2)`.

- The loser loses 40–60% of its units.
- The winner loses 10–25%.
- A loser that is the attacker retreats one link.

### Tension without frustration (implement all four)

- **Occupation is temporary.** When a Moonlit-side kingdom falls, a `liberate` operation
  and a +30% gold "war fund" appear at once. The occupying enemy army is left with 50% of
  its units (it over-extends).
- **Comebacks.** If Moonlit's total army power falls below 60% of the strongest enemy,
  "Reinforcements from Balaria!" arrives (or from Quincer before Chapter 3): one free army
  in Moonlit, once per chapter. This mirrors `battle.gd` `_check_state`, lines 144–165.
- **The capital always comes back.** Losing Moonlit's capital (the kingdom `moonlit`)
  triggers the story-style operation "Retake Glenwood" with a 90% success chance. The map
  dims and the music drops while it's lost.
- **The AI over-extends.** After winning, an enemy army pushes forward one more link next
  turn, even if that leaves it weak.

### Enemy AI (simple and readable)

Each enemy kingdom has an `aggression` value from 0 to 1 and a `targets` list. Each week:

1. Each enemy kingdom places at most one new threat on a target, with chance
   `aggression × 0.5`, lasting 2–3 weeks.
2. Then it moves one army toward the threat with the lowest counter.

| Kingdom | Aggression | Targets |
|---|---|---|
| Tonkinese | 0.6 | Moonlit, Strattle, Balaria |
| Tinselnee | 0.5 | Quincer, Moonlit |
| Warzen | 0.2 | Parasol, Opal (a supplier: it mostly sends munitions, giving +1 army to Tonkinese every 4 weeks) |
| Hawthorne | 0 | none until it's revealed; stays under fog |

**Story beats override the AI.** For example, Chapter 2 forces the Tinselnee → Quincer
threat.

### Story spine (`campaign_data.gd` `CHAPTERS`)

Each chapter has:

- `intro`: a dispatch by Teddy or Dragon;
- `setup`: forced pieces, threats or ownership changes;
- `goal`: one condition;
- `reward`;
- `soft_weeks`: when Teddy starts nudging. There is never a hard deadline.

| Ch | Setup | Goal | Reward / after |
|---|---|---|---|
| 1 | Operation "The Minnashore bank" in Moonlit (playable: level `mission`; roles hacker, thief, infiltrator) | finish the operation | Moonlit gains a Tonkinese bank; +3 Intel; unlocks `chapter1` (already done by `mission.gd` `_finish`, line 592) |
| 2 | SOFOSTAP is on a routine visit to Quincer (no warning beforehand). Surprise attack: Tinselnee lands in Quincer the next week | win the clash in Quincer (SOFOSTAP fights alongside Quincer's defenders) | unlocks `chapter2`; Strattle link to be decided (see open question 6) |
| 3 | Operation "The Balaria deal" (diplomacy: roles scout and muscle) in Balaria's sea lane | finish it | Balaria becomes an ally with a fleet; the comeback reinforcements now come from Balaria |
| 4 | Forced threat Tinselnee → Moonlit (2 weeks), aimed at Glenwood | survive the attack | the palace is demolished whatever happens (a 3D swap on the Moonlit landmark), then "rebuild": 200 gold over 2 weeks; unlocks `chapter4` |
| 5 | Operation "The Tonkinese palace" in Tonkinese (roles infiltrator, demolition, thief) | finish it | Chapter 6 starts at once |
| 6 | **The split:** Tonkinese is divided; Wilden becomes its own enemy kingdom with its own colour and gets a felt "torn seam" animation; forced threat Wilden → Moonlit (2 weeks) | win the clash in Moonlit (playable: level `battle`, the existing Glenwood Fields fight) | free play: keep liberating, capturing banks and pushing back Wilden |

Chapters 2, 3 and 5 have no playable level yet. Show them as **auto-resolve story
operations** with a short narrated result card, so the campaign is complete end to end now.
Later levels plug in through the operation's `level` field.

## Story beyond Act 1 (draft for Gabriel and Hannah)

Drafted with Fable 5.2 as advisor. This is story planning only; none of it is in this build.

### The hidden thread: "The Missing Tenth"

The war is secretly a fuel drive, and Moonlit has been helping it without knowing.

- **Darkrai was born in the machine.** When the Original 5 smashed William and Ellen's
  machine, the stolen powers didn't vanish. They curdled into a living shadow: Darkrai. That
  is why nobody knows when he "took over", and why Hawthorne grew so strong afterwards.
- **Haw Flakes are bits of Darkrai's own shadow.** That makes them the strongest powder,
  rare, and "all gathered". Every flake used is a bit of him gone, so he is slowly fading.
- **His plan is the Eclipse Engine:** the old machine rebuilt at giant size, to drain the
  normal magic from every kingdom so he never fades. It needs:
  - silver powder as the primer, which is why Tinselnee handed over every orb;
  - green powder as bulk fuel, which is why Tonkinese production keeps rising;
  - the old machine's core, sealed in a vault under Moonlit Palace.
- **Act 1 in hindsight:**
  - Ch1: the stolen delivery routes are real, but a tenth of every delivery goes to a stop on
    no map, "Platform Zero", which leads down. The tunnel was an old Hawthorne tunnel, and the
    haul included a suspiciously handy Tonkinese palace floor plan.
  - Ch4: Tinselnee was paid to break the palace, not capture it. While it lay in rubble,
    Hawthorne took the core from below. Moonlit rebuilt on top of an empty vault.
  - Ch5: the king had noticed the missing tenth and was about to shut the banks. Darkrai
    needed him gone, and SOFOSTAP did it for him.
  - Ch6: squabbling states each buy more powder than one empire did.
- **Who profits:** Warzen. Green powder is cooked from gloomstone, which Warzen mines. It is
  running out, so Warzen is secretly drilling under its own union partners.
- **William's sting:** the captured powder he uses is, in the end, his friends' stolen powers.

### Cast

| Kingdom | Ruler | Flavour |
|---|---|---|
| Tonkinese (the dead king) | King Grumbold IV | Greedy, but not stupid |
| Crownlands (Royalists, west) | Princess Odalie Grumbold | Fierce and fair; believes Moonlit wronged her father |
| Wilden State | Governor Bolko Hask | Loud, vain, loves parades |
| Goldspeck League (banker state) | Treasurer Quill Pennywhistle | Counts everything, fights nothing |
| Frostmere (north, normal magic) | Warden Sennet | Tired of war; first state to make peace |
| Tinselnee | Queen Stannia | Proud, and cheated |
| Quincer | King Aldwyn the Stout | Jolly, always mid-feast |
| Strattle | Sky-Empress Cirra | Serene; hates looking down |
| Balaria | Tide-Queen Maressa | Dry humour |
| Cliggard | Grand Brewer Tansy (islanders) and Old Mossback (natives) | They bicker |
| Parasol | Lady Taffeta | Elegant, sharper than she looks |
| Opal | Prince Jasper Glint | Cheerful show-off |
| Warzen | Baron Kohl Slagg | Everything is "just business" |
| Mackard | Chief Inventor Zinnia Bolt | "Neutral means we sell to everyone" |

**Enemy commanders** (rank by dresswear):

| Name | Side | Rank | Personality |
|---|---|---|---|
| Madame Stitchwick | Hawthorne | top hat and sunglasses | William and Ellen's old apprentice and builder of the Engine. Polite, calm, frightening. |
| Captain Gloam | Hawthorne | top hat | Tunnel commander who never speaks above a whisper. |
| General Rivett | Tinselnee | top hat and sunglasses | Obsessed with timetables; falls apart when things run late. |
| Colonel Brasso Thump | Wilden | top hat | Always charges, always shouting. |
| Foreman Grubb | Warzen | top hat | Drill master who talks to his drill. |
| Marshal Kettlebrook | Crownlands | top hat and sunglasses | Honourable old soldier; the foe who changes sides. |
| Sergeant Nibs | Tonkinese | sunglasses | The Minnashore guard, moved to a new bank every time SOFOSTAP robs one. A running gag who eventually defects. |

**Rai's generals:** General Mabel Thistle (grandmotherly Glenwood home guard), Colonel
Bodkin (over-eager fast marcher), Admiral Barnaby Kelp (Balaria's fleet).

### Act 2: "The Missing Tenth"

| Ch | Title | Kind | What happens | Shines | Goal / reward |
|---|---|---|---|---|---|
| 7 | Into Orlov Forest | operation (playable level) | Gabriel and Hannah's mission, in full below. SOFOSTAP hunts for a Tonkinese artifact in the dark forest, loses Dragon to the beasts' castle, rescues him, survives the night in the shack, and escapes through Smanbow's portals. | Fizz, Sheepy, Smanbow, Bruno, Timmy | Finish the operation. Fizz joins; Wilden is now known to be working with the forest beasts. |
| 8 | Wilden's Loud Mistake | battle, then bank | Moonlit counter-lands on Wilden; Thump charges into every trap. In the Wilden bank, hourglasses are labelled "Platform Zero". Nibs is on duty. | Lasagna, Flopsy, Doudou, Hedwig, Chockles | Capture the Wilden bank. A foothold on the continent and the first clue. |
| 9 | Across the Line | battle | Quincer and Moonlit cross the line into Tinselnee and wreck Rivett's timetable. The orb vaults are empty. Captured Queen Stannia: "We were paid to break your palace, not take it." | Sheepy, Timmy, Melon, Boubou | Win in Tinselnee. Tinselnee leaves the war; its metal gives an armour upgrade. |
| 10 | A Tale of Two Sides | operation: sabotage | Warzen's Great Drill is tunnelling under Parasol and Opal, and the Tri-Pow union tears apart. Grey and Pip are smuggled through Parasol's fabric market in a laundry basket; Rudolph brings down the drill; Vanilia and Haneda hold the gantry against Grubb. | Grey, Pip, Rudolph, Vanilia, Haneda | Slots: scout, infiltrator, demolition, muscle. Warzen is cut off, so enemy powder income drops. |
| 11 | The Neutral Island | operation: steal_docs | At Mackard's Grand Invention Fair, Rocket and Edith find sales of clockwork parts to "M. Stitchwick". Hawthorne agents steal the last part; rooftop chase. Zinnia Bolt: "Not my problem." | Rocket, Edith, Paddington, Pretzy | A piece of the Engine blueprints. Mackard stays neutral. |
| 12 | The Crown in the West | defence | Princess Odalie declares the Crownlands and sails on Hallow Harbour for revenge. Thor brews a storm, Snorlax plugs the harbour gate, and Waddle (fish and onions) clears the beach. Captured Kettlebrook: "The king was closing the banks that week. Who gave you his floor plan?" | Thor, Snorlax, Waddle | Survive. Kettlebrook captured; Balaria's fleet upgraded. |
| 13 | The Empty Vault | operation (midpoint twist) | Bruno hears digging under the new palace. SOFOSTAP follows the Minnashore tunnel into under-Hawthorne; Snowy freezes himself into a key. William and Ellen find their old workshop, kept like a museum. The vault is empty. Stitchwick: "Professor William. Professor Ellen. I finished it." Darkrai appears; a scripted escape. **Hawthorne erupts from underground** across east Moonlit. | Bruno, Edith, Grey, Snowy, William, Ellen | Hawthorne armies appear in several Moonlit regions; Hawthorne is no longer fogged. |

### Act 3: "Eclipse"

| Ch | Title | Kind | What happens | Shines | Goal / reward |
|---|---|---|---|---|---|
| 14 | Lights Out | defence (low point) | The Engine's first pulse switches off normal magic across Moonlit. Shields pop, Little Bright can't heal, Smanbow can't repair Snowy. Darkrai turns William's powder against him; Ellen, who never used dark magic, stops him without hurting him, and he hands her his powder pouch for good. Glenwood falls. Dragon: "We JUST rebuilt that." Sophie's plain bandages are the only healing left. | Ellen, William, Sophie | Evacuate (not hold). Sophie promoted; HQ moves to Seh'b Shore. |
| 15 | Deckchair Headquarters | operation: story | The war room runs from beach huts. The pulses spread, and Strattle starts sinking out of the sky. Only Mackard gadgets still work. Zinnia Bolt arrives with engines: "Neutral doesn't mean helping bullies." | Thor, Hedwig, Rocket, Flopsy, Doudou (bolting thrusters onto falling sky-islands) | **Mackard joins Moonlit.** Eclipse-proof gear; airships return. |
| 16 | The Princess and the Proof | operation: steal_docs | Heist on Goldspeck's Grand Hourglass for the master ledger; the Royalists storm in, making a three-way scramble. Pip is mistaken for the bank mascot and walks the ledger out; Isabel and Fortuna go full panda to hold the door. Odalie reads the Missing Tenth column in her father's own handwriting and calls a truce. Nibs defects. | Pip, Isabel, Fortuna, Haneda, Timmy | Royalists become allies, the Tonkinese states cease fire, Frostmere sends healers. |
| 17 | Take Back Glenwood | battle | Everyone arrives at once: Thistle's home guard, Quincer knights, Balaria's fleet up the Sea of Glimmora, and Kettlebrook on Moonlit's side. Gloam is captured. | Rai, Chockles, Melon, Vanilia, Lasagna | Win Glenwood. The capital is back, with the main tunnel mouth. |
| 18 | Under the Island | operation: sabotage | Three squads cut the Engine's three feeds at once, each opening the next squad's door: silver (Edith, Grey, Boubou), green (Rudolph, Rocket, Paddington), black (Ellen, Elly, Eslie). Stitchwick: "I only did what you taught me." William burns the blueprints. Ellen: "We were wrong. We said sorry by staying." | the three squads | Stitchwick captured. Each feed cut removes one boss phase. |
| 19 | Eclipse | boss fight | Darkrai at the core, in up to three phases. Dragon charges alone and is flattened, then wins only by waiting for the team. Darkrai offers the Original 5 their powers back if they stand aside. They refuse and release the powers as moonlight over the island, so the powers are gone for good, as canon says. Darkrai shrinks to a small, sulky shadow. | Dragon, the Original 5 | The war ends. Gabriel and Hannah decide Darkrai's fate. |

### Chapter 7 in full: Into Orlov Forest (written by Gabriel and Hannah)

**New toy: Fizz**, a frog disguised as a Christmas tree. His ornaments turn black when
enemies are near.

**Goal:** find a Tonkinese artifact hidden somewhere in Orlov Forest. Orlov is always dark
because of its thick leaves, and night there is even darker. The enemies are Shadow-birds,
Ghosts and Beasts, whose castle stands in the forest.

1. **The shack.** The team sets off from Galbraith's Plot and rests in a forest shack.
   Dragon, Ellen, Little Bright and William stand guard.
2. **First attack.** Shadow-birds, Ghosts and Beasts attack the shack. Ellen and Little
   Bright are out for the rest of the mission. The Beasts carry Dragon off to their castle.
3. **Castle rescue** (playable). Smanbow, Fizz, William, Rudolph and Snorlax break into the
   castle and free Dragon. He is hurt and can't go on.
4. **The night watch.** It is too dark to move on, so the team waits out the night in the
   shack and guards in shifts:

   | Shift | Guards | What happens |
   |---|---|---|
   | 10pm–12 | Sheepy, Pretzy, Melon, Boubou | nothing |
   | 12–2am | Melon, Vanilia, Flopsy, Doudou | nothing; Smanbow notices Fizz's ornaments turn black when enemies are near, so Smanbow and Fizz both sleep outside for the next two shifts, with Fizz as the alarm |
   | 2–4am | Bruno, Fizz, Timmy, Rudolph, William, Snorlax | **Fizz's ornaments go black. The Beasts attack, together with Wilden soldiers.** |

5. **Final defence** (playable). The 2–4am team holds the shack for a long wave fight.
6. **Escape.** Smanbow opens a ring of portals back to Galbraith's Plot. Sheepy leads the
   enemies away by bleating: evil black sheep are popular in Wilden, and in the dark nobody
   can tell what colour he really is. Last of all, Sheepy jetpacks into the portal and
   straight into the magical gate with a THUMP. Mission ends.

**How it could play:** the playable parts are the shack ambush (3), the castle (a
stealth-and-fight level), the night watch (a calm, creepy walk around the shack where the
player watches Fizz's ornaments), the 2–4am defence, and Sheepy's decoy run to the portal.

**The artifact is not found.** Wilden's soldiers guarding the forest show it matters; it
turns up in a later chapter.

### Epilogue and sequel hook

- A treaty is signed at Seh'b Shore. Quincer and Tinselnee repaint their line as a road.
  Baron Slagg must fill in his own holes. Odalie is crowned in the west. The palace is
  rebuilt a third time, with a proper lock. Small Darkrai lives in a moon-lantern that
  Sir Bruno guards.
- **Hook:** cleaning the core, Rocket finds a maker's plate older than William and Ellen,
  with a crest from no kingdom on the map. William: "We didn't invent it. We found it."
  This also sets up the Magical World War I prequel.

### Questions for Gabriel and Hannah (each has a default)

1. **Darkrai's origin:** born from the machine, or an outsider? Default: born from the
   machine.
2. **King Grumbold:** secretly good, or bad but useful? Default: bad but useful, so Moonlit
   was tricked rather than wrong.
3. **William's dark magic:** does he give it up from Ch14? Default: yes; fists only.
4. **Darkrai's fate:** lantern, exile or a job? Default: the lantern.
5. **Stitchwick:** redeemed now or in the sequel? Default: captured now, redeemed later.
6. **Glenwood falling a second time** in Ch14: OK? Default: yes, as a scripted evacuation.
7. **Your roles in the story:** default: you make the three royal decisions (the truce with
   Odalie, Mackard's terms, Darkrai's fate).

## Files

### `game/scripts/campaign_data.gd` (new, pure data, `extends RefCounted`)

- `const START` (the full starting state dictionary, shape below);
- `UNIT_POWER`, `COSTS`;
- `AI` (aggression and targets per kingdom);
- `ROLES` (toy id to roles);
- `OPERATIONS` (id to name, kingdom, roles, effect, `level` or "", `story` flag, blurb);
- `CHAPTERS`;
- `TEDDY` (line templates).

**No logic in this file.**

### `game/scripts/campaign.gd` (new, the rules)

All rules live here, with no nodes and no rendering, so the rules can be tested headless
and synced for co-op later. It holds `var s: Dictionary` (the state) and these functions:

- `new_game()`, `load()`, `save()`: JSON at `user://campaign.json`;
- `neighbours(k)`, `can_move(army, to)`, `move(army, to)`;
- `recruit(k, kind)`, `garrison(k)`;
- `assign(op, toy, slot)`, `op_chance(op)`;
- `end_week()`: runs clashes then the world phase, and returns an Array of `events`;
- `clashes()`;
- `auto_resolve(clash)`: returns a result;
- `apply_battle_result(clash_id, res)`;
- `apply_op_result(op_id, ok)`;
- `ai_turn()`, `check_story()`, `power(army)`, `dispatch()`: returns Teddy's lines.

**State shape:**

```
{week, chapter, gold, munitions, intel, powder:{tonkinese,tinselnee,hawthorne},
 kingdoms:{id:{owner, status, garrison, bank, bank_owner, fog_until}},
 armies:{id:{owner, at, units:[kind...], general, moved}},
 fleets:{id:{owner, at, ships}},
 threats:[{id, from, to, weeks, army}],
 ops:{id:{state:"open|assigned|done", slots:{role:toy}, bonus}},
 tired:{toy:week}, used_comeback:{chapter:true}, pending:{kind, id, return_to}}
```

**Rules for the logic:**

- Use a seeded RNG (`s.seed`) so tests can repeat.
- `end_week` must never block on input. It returns clashes that need a choice, and the UI
  asks.

### `game/scripts/campaign_map.gd` (new)

It begins `extends "res://scripts/world_map.gd"`, the same pattern as `moonlit_map.gd`.

**`build()`:** calls super, then builds the pieces.

**Pieces:** separate small MeshInstance3D nodes made with the existing `Acc`/`prim` helpers
and felt material, at most about 40 nodes in total.

| Piece | Look |
|---|---|
| Army | a felt pawn on a round base, with a cloth flag in the owner's colour; Rai's army has a gold star |
| Fleet | reuse the boat builder from `moonlit_map.gd` `_build_boats`, scaled up |
| Threat | a red felt arrow along the link with a Label3D week counter |
| Bank | an hourglass, orb or Haw Flake on its kingdom |
| Occupation | the enemy's cloth flag stuck in the kingdom; the land is tinted 30% toward the enemy colour |
| Fog cloth | a grey felt mesh, puffy and noise-displaced, over fogged kingdoms; fades out when scouted |

Each piece sits at a fixed per-kingdom slot: `campaign_data.gd` `SLOTS[k] = [army_slot,
fleet_slot, bank_slot]` in map units.

**Animation:** tweened hops along links of about 0.6 s each. Use one tween at a time and
queue them, so the dispatch card waits.

**Overrides:**

- `pick()`: hits pieces first, then kingdoms.
- `card_actions(id)`: returns campaign actions.
- `_apply_looks()`: occupation tint plus the alliances overlay.

**Selection:** tapping your army selects it and its reachable kingdoms glow. Tapping a
glowing kingdom moves it. Taps only, no dragging, because drags already pan the camera.

### `world_map.gd` (small hooks only)

1. Add `func card_actions(id: String) -> Array`. By default it returns today's archives and
   region actions. MapUI (about line 1368) calls it instead of building `acts` inline, and
   the action dispatch at about line 1308 calls `on_action(key)` for unknown keys.
2. Add `func extra_ui(ui)`, a no-op by default. The campaign uses it to draw:
   - the top bar: week dial, Gold, Munitions, Intel, three powder icons;
   - the `END WEEK` button;
   - the clash and operation choice cards;
   - the Teddy dispatch card;
   - the operation team-picker (a grid of toy portraits with role chips, tired toys
     greyed).

### `main.gd`

- Add `"campaign"` to `MAP_LEVELS`, and pick `CampaignMapScript` when `level ==
  "campaign"`.
- TRAVEL menu: add "Campaign" (`hud.gd`).

**Round trip to missions and battles:**

1. Before travelling, `campaign.save()` with `pending = {kind:"battle"|"op", id,
   return_to:"campaign"}`.
2. `battle.gd` and `mission.gd` read `FX.campaign_ctx`, a dictionary set from `pending` on
   load.
3. On victory or defeat they call `main.end_campaign_fight(won: bool, losses: Dictionary)`.
   That writes `FX.campaign_result` and travels back to `"campaign"`.
4. On load, `campaign_map` sees `pending` with a result and applies it.

`mission.gd` `_finish` (line 592) and `battle.gd` `_check_state` (line 144) each get one
call. When `FX.campaign_ctx` is empty they behave exactly as now.

**Set up the battle from the campaign:** a `battle.gd` `configure(ctx)` builds regiments
from the army unit lists (Moonlit = `ctx.ours`, enemy = `ctx.theirs`) instead of today's
fixed setup. The enemy team key comes from the kingdom (for now everything enemy uses the
`wilden` colour; add per-kingdom colours to `regiment.gd` `TEAM_COLOR`).

## UI rules (phone)

- Everything must be reachable with a thumb.
- **Top bar:**
  - resources on the left;
  - week dial in the centre;
  - MENU in its current spot, with ALLIANCES and RECENTRE moved under it.
- **Bottom-right:** `END WEEK`, large (at least 88 px tall at 1x).
- **Bottom-left:** the kingdom card (it already exists) with up to 3 action buttons.
  `MORE` opens the rest.
- **Choice cards** (clash or operation) pause input on the map and show one at a time:
  - title;
  - both sides' unit icons;
  - win chance as a word: "Likely", "Even" or "Risky", never a percentage;
  - two buttons.
- **The Teddy dispatch** slides up at the start of each Orders phase. Tap to close.
- **Text sizes:** 15 px or larger at 1x, keeping today's `k` scale.

## Build phases

Test each phase headless before moving on.

### A. Rules and state

`campaign_data.gd` and `campaign.gd`. Add `SOFO_CAMPAIGNSIM=<weeks>`, which runs the rules
with no map. Each week, a scripted player:

- garrisons the threatened kingdom;
- moves Rai's army toward the nearest threat;
- auto-resolves every clash;
- passes every operation.

It prints one line per week, and finally `CSIM chapter=N owned=… lost_ever=… OK`.

**Pass when:**

- 60 weeks reach Chapter 6 with no error;
- every lost kingdom is back within 6 weeks;
- the capital is never held by the enemy for more than 3 weeks;
- the save, load and compare round-trip is identical.

### B. Map pieces and orders

`campaign_map.gd` plus the `world_map.gd` hooks. Add `SOFO_CAMPAIGNTEST=<folder>`, which:

1. takes a new game;
2. taps Moonlit and screenshots `camp-start.png`;
3. selects Rai's army and moves it to Quincer;
4. ends the week, auto-resolves, and screenshots `camp-week2.png`;
5. forces Chapter 2's threat and screenshots `camp-threat.png`;
6. forces an occupation and screenshots `camp-occupied.png`;
7. prints `CAMPTEST OK`.

Check it stays under about 70 draw calls (the world map uses 38 meshes today).

### C. Fights round trip

Add the `battle.gd` `configure` and the `end_campaign_fight` hooks. Test:

```
SOFO_LEVEL=battle SOFO_CAMPCTX=test
```

That fakes a context, auto-wins after 5 s, and must land back on `campaign` with the clash
cleared. Do the same for `mission` (`SOFO_MISSIONTEST` already drives it to `_finish`).

### D. Story and operations

Fill in `CHAPTERS` and `OPERATIONS`, build the team-picker, tired toys, banks and powder,
fog, the Chapter 6 split, and the palace swap on the Moonlit landmark. Re-run the A sim and
the B shots, then screenshot `camp-ch6-split.png`.

### E. Later (not now)

- **Moonlit home front:** campaign events open the Moonlit map with region-level raids.
- **Buildings and public order.**
- **Diplomacy with Mackard.**
- **Naval clashes.**
- **Co-op:** the state is one JSON dict, so two phones can share it.
- **Supplies.**

## Constraints

- No new autoloads. Store `FX.campaign_ctx` and `FX.campaign_result` as plain vars on the
  existing FX autoload.
- No external assets. Everything is built in code from felt materials.
- Headless tests only. Screenshots use the existing `SOFO_SHOT` path.
- Every level must work exactly as before when it isn't launched from the campaign.
- After each phase passes: export the web build, commit and push to main. Follow the
  project's auto-push rule.

## Open questions for Gabriel

None of these block building; each has a default.

1. **Turn length:** a week (default), a month or a season?
2. **Tonkinese states after the split:** only Wilden is named. Default: the rest of the
   continent stays "Tonkinese States", one enemy faction with weaker aggression (0.3).
3. **Conquest:** can Moonlit capture enemy kingdoms, or only banks, liberate allies and
   defend? Default: banks and liberation only, and capturing a kingdom waits until after
   Chapter 6.
4. **When does Hawthorne come out from underground?** Default: never in this version. It
   stays fogged with a faint purple glow.
5. **Who leads the other armies?** Default: Rai leads the main army. Others are "Moonlit
   2nd Army" and so on, with no named generals.
6. **Strattle:** the airship reward in Chapter 2 was invented for the map, not part of the
   written story. Default: Strattle is reachable from the start, since it's already an ally.
