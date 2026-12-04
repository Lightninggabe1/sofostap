# Chapter 4 plan: The Fall of Moonlit Palace

Status: **approved 2026-12-04, being built.** Story beat (fixed): *Tinselnee demolishes Moonlit Palace in
Glenwood Village. The palace is rebuilt.* Chapter 2 already set it up: Rivett's timetable had a
page about Glenwood.

---

## Part 1 — What went wrong in Chapters 1–3, and the rule for Chapter 4

| # | What happened | Evidence | Rule for Chapter 4 |
|---|---|---|---|
| 1 | **Every chapter was built small, then rebuilt.** Ch1, Ch2 and Ch3 each got a full "one big set piece" rewrite after the first version felt small and boring. | commits 97da106, 562ac60, 4a596b0, then 8cdea51 ("much longer") | Build it as a set piece **from day one**: one connected map, every area in sight of the others, big battles, brawl mode on. No "first small version". |
| 2 | **The same helpers were copy-pasted into every chapter.** `_named`, `reinforce`, `intensity`, `watch_targets`, `_assault_tick`, `_start_assault`, `_finish`, `_escape_tick`... Ch1 (`mission.gd`) doesn't even use `chapter_base.gd`. Each chapter is 1,600–2,400 lines. | 21 duplicate function names between chapter2.gd and chapter3.gd | **Step 0:** move waves, bosses, allies, name tags, reinforcements and the music-intensity logic into `chapter_base.gd` first. Chapter 4 should only hold its own story and scenery. |
| 3 | **The boss melted.** Rivett died in seconds to finishers; his HP had to be multiplied by 6 afterwards. | quincer-chapter2 notes | Bosses are beaten with a **mechanic** (break the machine, stop the clock), with HP checked by a real fight, not guessed. |
| 4 | **Tests only check the story flow.** The chapter tests kill every enemy instantly (`take_hit(999)`) and wait fixed times, so they never notice a fight that's too short, too long or too easy. The old Ch1 test went stale. | `run_test` in chapter3.gd; `SOFO_MISSIONTEST` stale | Two tests: the usual flow test (`SOFO_CHTEST`), plus a **fight test** where bots really fight the big battles and the boss, and print how long each took (target: boss 60–120 s). |
| 5 | **The levels got heavy for phones.** Most of the cost is soldiers being on screen at once. | measured below | Budget for Ch4: **≤ 600 meshes, ≤ 12 lamps**, ≤ ~24 real soldiers near you. The rest of a huge battle is a cheap background crowd (one MultiMesh) that looks like an army but doesn't fight. Soldiers spawn when a wave starts and are removed when they die. |
| 6 | **Looks were fixed after shipping.** Ch1 started facing the wrong way, there was a black screen at the tunnel boards, Balaria's glare was too bright, and a whole "fuller levels" dressing pass came afterwards. | commits 177b143, 8bc1e14, 0b781c0 | Dress each area while building it. Take one screenshot per area (start view, each team's start) before pushing. That needs a Godot window, so warn first. |
| 7 | **Story defaults were never confirmed.** Ch1's open questions went unanswered and Ch2 was built with no outline, then corrected ("routine visit"). | memory notes | Ask the few questions that change the build **before** building (see Part 3). |
| 8 | **The same 13–15 toys every time.** Only 15 kits exist; Bruno, Sheepy, William, Ellen, Rocket, Hedwig and Snorlax were in all three chapters. | `toy.gd` KITS | Chapter 4 is at home in Glenwood, where everyone lives, so it's the natural place to bring in new toys. |
| 9 | **A parse error was committed once.** | 598a100 | Always run a headless load of every level before committing. |

**Scene cost today** (headless `SOFO_PROBE=1`, start view):

| Level | Meshes | Lamps | Triangles (full detail) | Of which soldiers |
|---|---|---|---|---|
| Ch1 `mission` | 421 | 20 | 0.71 M | 0.45 M |
| Ch2 `chapter2` | 878 | 8 | 1.60 M | 1.34 M |
| Ch3 `chapter3` | 590 | 4 | 1.01 M | 0.67 M |

---

## Part 2 — The chapter

**Premise.** SOFOSTAP is home in Glenwood after the Balaria deal. Tinselnee comes back for
revenge, following that page of Rivett's timetable. They aren't trying to capture the palace:
they've brought siege engines to knock it down. The palace falls whatever you do (the story
says so). The chapter is about **what you save** and **making them pay for it**, and it ends with
the rebuild. It should feel tense, but nothing can fail for good.

**One connected map: the Glenwood peninsula.**

- **Moonlit Palace** sits on the hill in the middle. It's built from castle-kit towers and walls, so it can collapse in stages that everyone can see.
- **Glenwood Village** lies on the slope below: cottages, a market and the green.
- **The Inlet of Angora** on the west side, where Tinselnee's landing barges come ashore.
- **Tinselnee's siege ridge** on the east side: trebuchets and catapults shelling the palace.
- **Glenwood Forest** edge to the south. That's the evacuation route.

**The clock everyone can see.** The trebuchets hit the palace on a timer. Every hit knocks down
a piece (a tower top, a wall, the great hall roof), and you can watch it from anywhere on the map.
Destroying trebuchets slows the clock and buys more time to save people and things.

**Teams** (new toys **in bold**; each new one needs a kit):

| Team | Toys | Job |
|---|---|---|
| Palace | Ellen, **Little Bright**, **Sophie**, Bruno | Get the babies, toddlers and babysitters (Goldie, Eevee) out through the cellars. Save the Archives and the crown treasures. Heal the wounded home guard. |
| Ridge | Sheepy, Rudolph, **Thor**, Hedwig | Hedwig spots the trebuchets, then Thor's lightning and Rudolph's bombs wreck them. Each one goes from the kit's normal model to its demolished model. |
| Inlet | William, Snorlax, **Chockles**, Vanilia | Hold the landing beach against the barge waves. Paddington calls in Balaria's fleet, the payoff from Chapter 3. |
| Overhead | Dragon | Fire strafes on the big waves. |

**Set pieces in order:**

1. A calm morning in Glenwood, then the first shell hits the palace.
2. Three teams at once. Each team's success helps the others: wrecked trebuchets mean a slower clock, a held beach means fewer soldiers reach the palace, and evacuated babies free up the palace team.
3. **The Demolisher.** A new Tinselnee commander (an original name, still to pick) on a giant clockwork wrecking engine that climbs the hill to finish the job. You break it apart (legs, then the swing arm, then the boiler) while it smashes the palace walls around you.
4. **The last stand in the courtyard.** Everyone together, the biggest brawl so far, while the palace comes down around you.
5. **The palace falls.** Tinselnee pulls out the moment it's down, which is strange: they could have taken the village and didn't. This quietly sets up Chapter 9 ("we were paid to break it").
6. **Rebuild.** A short scene with scaffolding and the new palace rising. (No Hawthorne hint here: the user wants that saved for later.)

---

## Part 3 — Answers (2026-12-04)

1. Gabriel and Hannah are **not** in the palace and not playable.
2. **Yes:** Thor, Little Bright, Sophie and Chockles debut here (stand-in models for now).
3. **Yes:** the palace always falls; save people and make Tinselnee pay.
4. **Wait:** no Hawthorne digging hint in Chapter 4.
5. **Yes:** use Kenney's Fantasy Town Kit for the village.

## Part 4 — Assets

Nothing new needs downloading. The **Kenney Castle Kit you already downloaded** has what the
chapter needs but hasn't been copied in yet:

- siege trebuchet, catapult, ram, tower and ballista, **each with a demolished version**;
- a drawbridge, more tower tops and roofs, broken half-walls and stone stairs.

The Furniture Bits pack has beds, tables and rugs for the palace rooms.

**Approved:** for a richer village (market stalls, a fountain, varied roofs), a CC0 village kit
such as Kenney's *Fantasy Town Kit* would help. The hand-built cottages from Chapter 2 also work.

## Part 5 — Build order

0. Refactor the shared chapter code into `chapter_base.gd`, and add a background crowd and a fight test. Chapters 2 and 3 must still pass their tests.
1. Build the map and the palace's collapse stages. Take screenshots.
2. Build the three team routes and the trebuchet clock.
3. Build the Demolisher boss and the courtyard brawl. Run the fight test.
4. Build the fall and the rebuild. Add a codex entry and a menu tile, and unlock Chapter 4.
5. Probe the scene cost, export for the web, and push.
