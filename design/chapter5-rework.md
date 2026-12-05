# Chapter 5 rework: The Powder Ball, done as a heist

Gabriel's feedback after playing on a phone was that it's "hasty and boring". Some objects can still be walked through, textures glitch through walls and floors, Goldhorn is impossible with 12 allies in the way, and attacks are sluggish. This plan rebuilds the chapter around **the original plan**. We keep the palace, the crowds and the furniture, and change what you *do* there.

Each item below is marked **[OG]** (Gabriel's original plan) or **[proposal]** (Claude's idea for the parts left open).

---

## Part 1: Fixes that come first (whatever the design)

1. **Attacks you can steer** (every chapter, `toy.gd`):
   - You can turn freely during each swing's wind-up, and between hits of a combo.
   - The combo's next hit snaps to the enemy you're pushing the stick towards (soft lock-on, within 60°).
   - Dodge or jump cancels a combo after its hit lands.
   - Movement during a swing goes from almost nothing to a small step forward.
   - Bot fight tests check that the time from button press to the hit is lower than today.
2. **Goldhorn is a fight you can actually reach:**
   - Allies stop body-blocking. During a boss fight they keep a ring 6 m out and only step in to revive or to finish a posture break.
   - Allies no longer push the player: they're on a layer the player passes through.
   - Who fights him is decided in Part 3.
3. **Nothing to walk through, no glitching textures:**
   - **Walking through:** a test bot walks a grid over every floor in the palace, and logs every spot where it ends up inside a mesh, then I fix each one.
   - **Flicker:** the flicker in the screenshots is two surfaces fighting over the same plane (floor decals on floors, the glass roofs on roof slabs, rubble bases on the ground). I find every pair whose faces sit at the same height and lift one by 2–3 cm. A picture tour checks the result.

---

## Part 2: The heist, in order

### 1. The climb (short cutscene) [OG]
- Night, at the foot of the sea cliffs under the palace. The squad climbs in silhouette against the moon, cutting between toys (Flopsy leaping and Snorlax being hauled up give it some comedy).
- About 25 seconds long, and you can skip it. It hides the palace loading (as the convoy does now).
- They come over the cliff edge by the **sentry tower**.

### 2. Take the sentry tower [OG]
- The tower team, **Rocket, Rudolph, Snorlax and Bruno**, quietly takes the sentry tower (a short stealth takedown of the 3 watchmen).
- **Vanilia** puts on the gate guard's uniform and takes over the **gate post** [OG]. From then on the gate is ours: the servants walk in past her, and she waves away anyone suspicious.

### 3. The split: four teams at once
You switch between teams with the ROOF/BALL/CELLAR chips, which get new names.

**A. The sentry tower: the CAMS team** [OG: who and the cameras; proposal: how it plays]
- A **camera screen** fills the phone:
  - one big live feed, with a strip of 8 camera thumbnails underneath;
  - the thumbnails refresh slowly, which keeps it cheap on phones;
  - tap a thumbnail to switch the big feed to it.
- What you can do from the cams (Rocket's hacks):
  - **Tag** a guard: everyone sees him through walls (this replaces Hedwig's marks).
  - **Loop** a camera so nobody watching notices a takedown.
  - **Lock or open a door**: trap a patrol, or open the vent hatch for Hedwig.
  - **Kill the lights** in one room for 20 s, which makes Edith even harder to spot.
  - **Spot reinforcements** leaving the barracks: this calls the Killers (D).
- The guards don't stay fooled: every few minutes someone comes up to check on the tower. You switch to Rudolph, Snorlax or Bruno and deal with them quietly (Bruno: stealth and heavy landings; Snorlax: grabs and sits on people; Rudolph: little smoke bombs). If the tower falls, the cams go dark.

**B. The SERVANTS team: gather the information** [OG: posing as servants; proposal: what they do]
- Who: **Sheepy** (head butler, does the talking), **Snowy** (shapeshifts into whoever's needed), **Haneda** (chef), **Paddington** (waiter) and **Little Bright** (maid, heals quietly).
- How the disguise works:
  - Each servant has a **suspicion** meter: running, fighting, standing somewhere a servant has no business being, or a guard looking too long all fill it.
  - Carrying a **tray** or **linen** lets you into restricted rooms.
- What there is to find, and what each piece unlocks:
  - **Eavesdrop** on palace folk. Stand near a group that's chatting for a few seconds (a ring fills) to hear their gossip, e.g. "the bell is struck at the stroke of nine", "the vent behind the bread ovens", "Goldhorn never leaves the king's side".
  - **Steal the bell schedule** from the steward's desk. This sets the clock for the finale.
  - **Swap the vent hatch key** in the kitchen, which opens Hedwig's route.
  - **Spike the guards' tea** (Haneda): the barracks reinforcement waves come slower.
  - **Learn the reinforcement route** from a guard's orders. The Killers know where to ambush.
- The information shows up on a **board** in the HUD. Every piece makes another team's job easier, so nothing is busywork.

**C. HEDWIG: the bell bomb** [OG]
- Disguised as the **captain of the servants**, so she can walk most of the palace.
- Her route runs from the **kitchen**, past the cooks (a short disguise section), into the **vents**. The vents are new low crawlspaces inside the walls, with fans to time and grates you can watch guards through.
- She comes out above the **ceremonial bell** on the king's dais in the ballroom and **plants the bomb inside it**. This is a short hold-to-plant while the cams (A) loop the ballroom camera.
- **Rudolph** (bomb expert) builds the bomb in the tower and talks her through it on the radio.

**D. The KILLERS: no reinforcements get through** [proposal]
- Who: **Ellen, William, Chockles and Flopsy**, the squad's hardest hitters.
- Where: outside the palace. They cover the barracks road, the cliff paths and the Powder Road gate.
- How it plays:
  - When the cams call out a squad, you ambush it on its way. Take it down out of sight: drag the bodies behind carts, into bushes, or over the cliff into the sea, said kindly. William's dark magic pulls a guard into the shadows.
  - A squad that reaches the palace raises the **alarm level**, and more guards appear inside.
  - This is the "huge battles" part, but in short, sharp ambushes rather than one long brawl.

**E. EDITH: the shadow** [OG: needs a specialty; proposal: what it is]
- **Unseen from behind:** a guard can't detect Edith unless she's in front of him.
- **Shadow step:** in dark spots (lamps off, or rooms the cams have blacked out) she blinks to the next dark spot within 8 m.
- **Silent chain:** her takedowns never make a sound, so chain them freely.
- Her job: clear the guards along Hedwig's route ahead of her, and steal Goldhorn's sword before the finale, which weakens him.

**Dragon: the eye in the sky and the radio** [OG]
- He circles high above. Every radio line is him: he warns, supervises and teases.
- His view is the **map**: tapping the radio opens an overhead view with every team's position and goals.
- He's also the pickup at the end.

### 4. The stroke of nine (finale)
1. The king climbs the dais, the hall goes quiet, and he raises the hammer…
2. **Goldhorn** spots the wire at the last second [proposal]. He grabs the hammer and the room turns on the "servants".
3. **The Goldhorn duel** [proposal]: you pick **two** toys to face him (or default to Ellen and Edith). Everyone else holds the doors against the guards. It's a real duel with a posture bar, and nobody gets in your way. If Edith stole his sword, he fights with a candlestick: weaker, and funny.
4. Goldhorn falls against the bell and knocks it: **BOOM**.
5. Then a short escape to the bell tower and Dragon's pickup. The collapse run stays, but at the new, slower pace.

---

## Part 3: Questions for Gabriel (the default is in brackets)

1. **Teams:** [Cams: Rocket, Rudolph, Snorlax, Bruno · Gate: Vanilia · Servants: Sheepy, Snowy, Haneda, Paddington, Little Bright · Bell: Hedwig · Shadow: Edith · Killers: Ellen, William, Chockles, Flopsy · Radio: Dragon]. Is anyone in the wrong team?
2. **Goldhorn:** [Goldhorn spots the bomb at the last second, then a 2-toy duel, and his fall sets off the bell]. Or should the bell just go off with no fight?
3. **The cellars and pillar charges:** [cut. The bell bomb replaces them, and the cellars become part of the vents]. Or keep both bombs?
4. **The convoy ride:** [replaced by the cliff climb]. Or keep the convoy for the servants' arrival, after Vanilia takes the gate?
5. **Length:** [about 20–30 minutes for a real player, with each team's part around 5 minutes].

---

## Part 4: Build order (each step tested, pictured and pushed)

1. **The fixes in Part 1:** combat steering, boss allies keeping back, the walk-through sweep and the flicker sweep. They help every chapter straight away.
2. **The cliff climb** cutscene, then **taking the tower**, and Vanilia at the gate.
3. **The cams screen** (the big new interface), plus tower defence.
4. **Servants:** suspicion, trays, eavesdropping and the intel board.
5. **Hedwig's vents** and the bell bomb, with Rudolph on the radio.
6. **The Killers' ambushes**, the alarm level, and Edith's shadow kit.
7. **The finale:** Goldhorn duel, the bell, the escape. Then a full-chapter bot test, a phone performance check, export and push.
