# Building a chapter without repeating old mistakes

Written 2026-12-08, before Chapter 6. It draws on every chapter so far, and most of all on the
two latest sessions: **Chapter 5 mission map and mechanics** (4–5 Dec) and **Game visual
quality steps** (6–8 Dec). Use it for every chapter from now on.

---

## Part 1: The mistakes so far

### A. Planning and design

| # | What happened | Where | Lesson |
|---|---|---|---|
| 1 | **I built from my own defaults, not Gabriel's plan.** The first Chapter 5 (roof, ball and cellar teams) drifted from what he imagined and felt "hasty and boring". It was rebuilt around his original plan. Chapter 2 was built with no outline and had to be corrected ("routine visit"). Chapter 1's open questions were never answered. | Ch5 rework, Ch2, Ch1 | Get Gabriel's own plan first: who goes where, and what each toy does. Mark each plan item **[OG]** (his) or **[proposal]** (mine). Build only after he says yes. |
| 2 | **Built small, then rebuilt big.** Chapters 1–3 each needed a set-piece rewrite. | 97da106, 562ac60, 4a596b0 | The first build is the set piece: one connected map, big battles, brawl mode. |
| 3 | **Built huge, then couldn't fill it.** "5 minutes from one side to the other" left empty space. Big rooms like the kitchen had to be split later. | Ch5 | Size the map by walking time and by what can be dressed well. No room wider than about 20 m unless it is an arena. |
| 4 | **Scatter instead of design.** The fill was "mess for the sake of looking filled". The NPCs walked through floors and jumped over tables. The hand-placed rooms that replaced it then looked "a little empty". | Ch5 fill (6.7k props), then rooms5 | Hand-place every room by its purpose, like an architect: furniture groups, then a detail layer of things people would really have to hand. Never scatter. |
| 5 | **No mood sheet, and the look was added last.** Lighting, post-processing and materials came as three separate passes after the chapter was "done". | 8c1ca1c, d884700 | Write a mood sheet (time, colours, light sources, references) and get it approved before building. Light and dress each area as it is built. |
| 6 | **Wrong era.** I gave the present-day Tonkinese palace medieval facades, portcullis and torches. | 8e6f87f → rework | Check the faction's era (Quincer medieval, Tonkinese present-day, Mackard futuristic) before picking any asset pack. |
| 7 | **A fixed-camera idea was rejected.** All play is in the shoulder camera, and that camera itself looked bad. | 8 Dec | All play uses the shoulder cam. Check every space through it. Fixed views are only for cutscenes. |

### B. How it plays

| # | What happened | Lesson |
|---|---|---|
| 8 | Toys moved far too fast, with "no time to appreciate anything". | Keep the slower speeds (8145596). Test the pace indoors with a timer. |
| 9 | Attacks felt sluggish, because you couldn't turn mid-combo. | Steerable combat is in toy.gd now. Don't add moves that lock facing. |
| 10 | Bosses were either too weak (Rivett melted in seconds) or impossible (Goldhorn with 12 allies blocking you). | Beat bosses with a mechanic. Allies keep the 6 m ring. A real bot fight times every boss (target 60–120 s). |
| 11 | The roof run was "janky and slow" on a phone, and the wall-run didn't start. | Design for the phone's thumbs first. Every parkour move is triggered by plain jumping and running. |
| 12 | Gaps in the team jobs: Rocket couldn't get back to the cams, tags only showed on one toy's screen, and the cams couldn't see the barracks squads. | For each role, write how you start it, leave it, come back to it, and what the other teams see. Test each one. |
| 13 | The minimap was a straight line to the target. | Use the walking route (fbc0922) from day one. |
| 14 | Squadmates got stuck behind walls. | Use the 14 m regroup from the start (Rocket's screen is the exception). |
| 15 | Buttons were overloaded: Q both jumped and switched toys, and pounce, takedown and interact were mixed up. | Write the button map for the chapter before building. Give each action its own button. |
| 16 | Missions were too short: the bot finished in about 5 minutes. | Gabriel wants more than 10 minutes. Plan the time of each part and measure it. |

### C. Solidity and tech

| # | What happened | Lesson |
|---|---|---|
| 17 | You could walk through objects, invisible walls blocked doorways, and the stairs and railings were janky. | Run the solid audit (SOFO_SOLIDAUDIT) and a doorway check on every area, from the first blockout. |
| 18 | Textures flickered through walls and floors. | Run the z-fight scan (SOFO_ZFIGHT). Lift decals 2–3 cm. |
| 19 | NPCs sped, floated, stood in two places at once and broke their routes, **on the web phone build only**. | Test the web build in the browser pane at phone size, not just headless desktop. |
| 20 | Chairs and computers in the cams room faced the wrong way. Rudolph spawned inside a shelf. A pounce went through the roof. | Check facing in pictures. Check every spawn and teleport spot is clear. Check line of sight on every jump-to move. |
| 21 | Too many draw calls, and a download budget to keep. | Probe (SOFO_PROBE) each area. Stagger the loading behind cutscenes. Stay under ~100 MB on the web. |
| 22 | Tests only checked the story flow, with instant kills, so they missed fights that were too short or too long. | Two tests: a flow test and a real fight test. |
| 23 | A parse error was committed once. An uncommitted hud.gd broke Chapter 1. Another session's `git stash` took my edits. | Headless-load every level before committing. Run the tests for Chapters 1–5 too. Commit only my own files, and commit often. |
| 24 | chapter5.gd grew to 4,000 lines of copied helpers. | New chapters live in small modules and reuse chapter_base and the Chapter 5 systems (cams, tags, gadgets, minimap, regroup). |

---

## Part 2: The steps for a fully formed chapter

Each gate needs Gabriel's yes before the next phase starts.

### Phase 0: Plan (no code)
1. **Gabriel's plan:** the story beat, the teams, each toy's job, the boss, and the ending.
2. **Mood sheet:** the time of day, weather, main colours, light sources, 2–3 reference games, and the faction's era.
3. **Map sketch:** one connected map, with sizes in metres and walking times. Every area can be seen from the next one.
4. **Role cards:** for each team, how you start the job, leave it and come back, what the UI shows, what the other teams see, and how it fails.
5. **Button map** and **time budget** (more than 10 minutes in total).
6. Write it all into `design/chapterN-plan.md`, with each item marked [OG] or [proposal]. **Gate: approval.**

### Phase 1: Blockout (grey boxes, but fully playable)
7. Build the map in grey boxes with real collision, doors, stairs and the walking route.
8. Run the solid audit, the doorway check and the spawn check, and walk it with the shoulder cam.
9. Wire the whole story with placeholder dressing: the flow test runs from start to end.
10. Measure the time of each part with the bot. **Gate: pictures of the blockout.**

### Phase 2: Mechanics
11. Build each team's role in its own module, reusing the shared systems.
12. Build the boss around a mechanic, then tune it with the fight test until it takes 60–120 s.
13. Test every role card: start, leave, come back, what others see, failure.

### Phase 3: Spaces (one area at a time, each finished before the next)
14. Room plans (SVG) by purpose. **Gate: approval of the plans.**
15. Hand-place furniture groups, then the detail layer. Check facing in pictures.
16. NPCs with jobs on routes that avoid furniture, at the speed of the toys.
17. Materials, lighting, post-processing and effects for that area, matching the mood sheet.
18. Pictures through the shoulder cam.

### Phase 4: Verify (once, at the end, as Gabriel prefers)
19. Headless load of every level, with no errors.
20. Flow test, fight test, solid audit, z-fight scan, spawn check and route probe.
21. The full chapter takes more than 10 minutes, and the boss takes 60–120 s.
22. Probe meshes, lamps and triangles, and check the web download size.
23. **Export the web build and play it in the browser pane at phone size:** NPCs, the HUD and touch controls.
24. Run the tests for Chapters 1–5 to catch breakage elsewhere.
25. Picture tour of every area, then commit my own files and push.
