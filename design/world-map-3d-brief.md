# Build brief: 3D map of the Magical World

Self-contained. Do not open the map photos (IMG_2832/2833.HEIC), memory files, or
`design/game-systems.html`; everything needed from them is below. Do not read whole
scripts; use the line hints.

## Goal

A new level, `worldmap`, in the Godot 4.7 game (`game/`, everything built in code, Mobile
renderer, played as a web build on phones in landscape). It shows the whole Magical World
as a toy diorama on the war table in Moonlit Palace: felt sea, chunky stitched islands, one
small landmark per kingdom. The player pans, zooms and rotates, taps a kingdom, and reads
an info card. It must also be the data base for the later Total War campaign layer, so
all geography lives in one data file.

Done means: opens from MENU > TRAVEL, all 13 kingdoms are visible, labelled and tappable,
it holds a steady frame rate in the web build, the headless test passes, and it is exported,
committed and pushed.

## Files

| File | Action |
|---|---|
| `game/scripts/world_data.gd` | NEW. `extends RefCounted`. Pure data: `LANDS`, `KINGDOMS`, `ROUTES` (below). No nodes. |
| `game/scripts/world_map.gd` | NEW. `extends Node3D`. Builds the diorama, owns its `Camera3D`, input, picking and info card. `var main`. Public: `build()`, `select(id: String)`, `selected: String`. |
| `game/scripts/main.gd` | EDIT. `_ready` (lines 48-124): treat `worldmap` like `mission` (no arena, no toys, no `switch_to`, no wave banner); create `world_map`, `build()` it before `_warm_up()`. Add `SOFO_MAPTEST` next to the other test switches (line ~117). Guard anything that assumes `player` exists. |
| `game/scripts/hud.gd` | EDIT. Line 697: add `["World map", "travel:worldmap"]` to TRAVEL. Add `mode = "map"`: draw only the MENU button, no fight controls (grep `mode ==`, 5 places). Touches outside the MENU button must reach `world_map.gd`. |
| `game/scripts/codex_data.gd` | EDIT. `"kingdoms"` has Moonlit, Hawthorne, Tonkinese, The Wilden State, Tinselnee, Warzen, The Tri-Pow Kingdom. Add entries for Mackard, Cliggard, Quincer, Strattle, Balaria, Opal, Parasol using the blurbs below (same dict shape: title, tag, body). |

## Coordinates

Map units: x east, y south, on a 180 x 135 sheet. World position: `Vector3(x - 90, 0, y - 67.5)`
(north = -Z). Polygons are clockwise outlines traced from the hand-drawn map. Smooth each
with one pass of Chaikin corner cutting, then add small seeded noise so coasts look torn
from felt, not CAD. Keep shared borders exact (split first, smooth only the outer coast).

```
LANDS (outline polygons)
tonkinese: 89,39 93,33 98,27 104,22 105,18 111,15 114,15 116,19 122,20 124,23 132,22
  137,25 142,26 142,31 146,33 150,29 155,27 158,29 157,34 159,40 160,46 157,48 154,44
  150,45 145,46 140,48 133,51 126,54.5 125,58 121,60 117,58 116,54 112,54 108,57 103,55
  98,54 95,55 94,62 92,63 89,58 91,54 94,51 88,49 80,49 74,49 71,46 73,43 79,41 84,40
wilden (enclave cut out of tonkinese's south coast): 115,49 118,47.5 125,48.5 126,54.5
  125,58 121,60 117,58 116,54 114.5,52
parasol: 37,38 40,32 44,31 47,34 49,37 53,39 53,45 55,47 57,52 52,54 47,54 46,58 44,60
  43,57 42,50 41,44 38,42
opal: 53,39 55,35 60,33 65,32 67,37 67,42 69,45 66,49 62,54 58,54 57,52 55,47 53,45
warzen: 65,32 70,30 78,29 88,32 89,36 89,39 84,40 79,41 73,43 71,46 69,45 67,42 67,37
mackard: 11,71 15,71 19,66 21,63 22,67 21,73 20,78 19,84 17,80 15,75 12,74
cliggard: 59,110 61,104 64,99 65.5,99 64.5,105 62,110 60,112
  + islets (centre, radius): 67,103 r1 | 68,106 r1 | 66,108 r0.8 | 68,110 r0.8
quincer_tinselnee island: 92,101 96,99 100,98.5 102,100 101,104 103,108 104,111 101,112
  97,111 93,111 92,106   -> split at x=97: west = quincer, east = tinselnee
strattle: circle centre 110.5,84 r2.7 (floats, see landmarks)
balaria: 149,80 152,74 158,72 163,75 164,82 163,87 158,89 154,88 153,90 150,86
moonlit island: 128,94 133,93.5 138,95 139,98 137,101 132,101.5 128,100
  -> split at x=133.5: west = moonlit, east = hawthorne
unnamed islet (decor only, not tappable): 30,32.5 size 3x1.5
```

Parasol, Opal, Warzen and Tonkinese are one landmass; Parasol + Opal + Warzen together are
the Tri-Pow Kingdom (A-side = Parasol, Opal; B-side = Warzen).

## Kingdoms

`side`: ally (blue/gold), enemy (red), neutral (grey), home (Moonlit gold).
Land colour is the kingdom's own `col`; `side` only drives the border stitch and the
"Alliances" toggle tint.

| id | Name | Tag | side | col (r,g,b) | Landmark (built from primitives) | Blurb (canon only, use as written) |
|---|---|---|---|---|---|---|
| moonlit | Moonlit | Home of SOFOSTAP | home | .45,.80,.50 | Palace with flag, at the south (Glenwood Village) | Ruled by King Gabriel and Queen Hannah. Home of SOFOSTAP. Shares its island with Hawthorne. |
| hawthorne | Hawthorne | The kingdom underground | enemy | .45,.25,.60 | Dark crack in the ground with purple glow | Moonlit's old enemy from the first Magical World War, led by Darkrai. Now driven underground. |
| tonkinese | Tonkinese | A broken empire | enemy | .35,.55,.30 | Ruined palace (broken walls, smoke), green/gold hourglass | The huge northern continent. After its king fell it split into states. Source of the most common dark powder. |
| wilden | The Wilden State | Tonkinese state on the attack | enemy | .60,.35,.25 | Fort with red banner | One of the states Tonkinese split into. Attacking Moonlit now. |
| warzen | Warzen | Tri-Pow B-side | enemy | .50,.42,.35 | Oil derricks and mine heaps | Huge supplier of non-renewable resources. Allied with Tonkinese. |
| tinselnee | Tinselnee | The Metals Kingdom | enemy | .70,.72,.78 | Foundry with chimneys, silver orb | Shares an island with Quincer. Its silver dark powder is the rarest. |
| quincer | Quincer | The Ancient Kingdom | ally | .75,.62,.40 | Medieval castle keep | A medieval kingdom and Moonlit ally. Tinselnee attacked it and was repelled. |
| parasol | Parasol | The Fabrics Kingdom · Tri-Pow A-side | ally | .95,.60,.70 | Cluster of bright parasols | Tri-Pow A-side. Ally of Moonlit. |
| opal | Opal | The Gem Kingdom · Tri-Pow A-side | ally | .55,.85,.90 | Crystal spikes (emissive) | Tri-Pow A-side. Ally of Moonlit. |
| cliggard | Cliggard | The Potion and Greenery Kingdom | ally | .30,.65,.40 | Jungle trees and a bubbling cauldron | Islanders and natives. Ally of Moonlit. |
| balaria | Balaria | The Underwater Kingdom | ally | .25,.55,.75 | See special cases | A kingdom under the sea. Ally of Moonlit. |
| strattle | Strattle | The Kingdom in the Sky | ally | .85,.88,.98 | See special cases | Floats in the sky. Ally of Moonlit. |
| mackard | Mackard | The Modern Kingdom | neutral | .40,.45,.55 | Thin neon towers (emissive cyan/magenta) | A futuristic island. Neutral in the war. |

Do not invent rulers, soldier types, cities or history beyond these lines.

`ROUTES` (for later campaign use; draw as faint dashed sea lanes only when a kingdom is
selected): moonlit-balaria, moonlit-quincer, moonlit-strattle, moonlit-wilden,
quincer-cliggard, cliggard-mackard, mackard-parasol, strattle-tonkinese, balaria-tonkinese.
Land neighbours come from shared borders.

## Look

- Table: dark wood slab ~200 x 155 under everything, raised rim, warm key light from the
  top-left, soft fill, dark vignette background (palace war room, no skybox work).
- Sea: one flat quad, deep blue felt. One shader: slow two-tone noise plus a lighter band
  near coasts (bake a coast distance into vertex colour or a small generated texture). No
  reflections, no transparency except Balaria's lagoon.
- Land: each polygon triangulated (`Geometry2D.triangulate_polygon`) and extruded 0.6 high
  with a bevelled lip (inset top ring by 0.25). Top tinted `col`, sides darker. Height
  bumps via a few merged cones for mountains on Tonkinese only.
- Borders: cream "stitching" (dashed thin boxes or a dashed-line shader) along kingdom
  borders and coasts. This is the signature detail; spend effort here.
- Labels: `Label3D`, billboard, `fixed_size`, outlined, name only. Fade out the small ones
  when zoomed far out, never let two overlap at default zoom (Moonlit/Hawthorne and
  Quincer/Tinselnee are tight: offset labels over the sea with a thin leader line).
- Selected kingdom: lifts 0.3, soft outline glow, others dim slightly.
- Art direction: toy-scale and handmade (think It Takes Two board levels). Avoid generic
  fantasy-map parchment and avoid flat-shaded "low poly asset pack" look.

Special cases:
- Strattle: island floats 3 units up, bobs slowly, a few cloud puffs, blob shadow on the
  sea under it.
- Balaria: the outline is a shallow lagoon ring (thin reef rim), translucent water inside,
  glowing domes below the surface.
- Hawthorne: land is muted purple and slightly sunken (-0.15) to read as "underground".
- Wilden: same land mass as Tonkinese, own colour, stitched border.
- Moonlit island is tiny (11 x 8 units). Camera must zoom in far enough that it fills a
  third of the screen. Leave a hook `open_region("moonlit")` (no-op for now) for a later
  detailed Moonlit map.

## Camera and input

Own `Camera3D`, perspective, fov 35, pitched ~55 degrees, looking at a ground target.
- One finger / left mouse drag: pan. Pinch / wheel: zoom (distance 18 to 150). Two-finger
  twist / right drag: rotate. Clamp target to the sheet.
- Start framed on the whole world, then ease to Moonlit over 1.5 s.
- Tap (press and release within 12 px and 0.3 s): pick. Do picking in 2D: project the tap
  to the y=0 plane and test `Geometry2D.is_point_in_polygon` against `LANDS` (no physics
  bodies). Strattle: test against its sea position too.
- Phones: track fingers by position, not by `event.index`, and compute deltas yourself;
  browser touch indices and relative deltas are unreliable (see `touch_last`, hud.gd:19-20).
  This caused real camera-jump bugs before.
- Smooth all camera motion (lerp towards targets), no inertia needed.

## UI

Drawn in `world_map.gd` with a `Control` on the HUD layer, same visual style as `codex.gd`
(reuse its colours/panel helpers by copying the 3 small helpers, not by refactoring).
- Info card (bottom-left, max 38% width): name, tag, side chip, blurb, "Open in Archives"
  button (calls `hud.open_codex()`; jumping to the exact entry is optional).
- Top-right: "Alliances" toggle (tints land by side) and "Recentre".
- Tapping the sea closes the card. Scale by the same `u` unit hud.gd uses.

## Performance budget (web, no threads, mid-range phone)

- Merge static geometry: one `ArrayMesh` per kingdom plus one for all landmarks per
  kingdom. Target under 60 draw calls, under 40k triangles total.
- One shared `StandardMaterial3D` per look (vertex colour for tint). Two shaders at most.
- One directional light with shadows off or a single low-res shadow; fake the rest with
  blob shadows. No SSAO, no glow post-process (use unshaded emissive materials).
- No per-frame allocations; only Strattle's bob, the sea shader and the camera move.
- Must be drawn once behind the loading cover: `_warm_up()` (main.gd:179) hides the first
  frames; make sure the map camera is current before it runs, or shaders compile on first
  view and stutter (this was a past bug with other areas).

## Test and ship

- Add `SOFO_MAPTEST=1`: builds the map, asserts 13 kingdoms have meshes and labels, runs
  `select()` on each id, simulates one pan/zoom/tap via synthetic input events, prints
  `MAPTEST OK` or the failure, then quits.
- Run headless only, never open a window without telling the user first:
  `/Applications/Godot.app/Contents/MacOS/Godot --headless --path game` with
  `SOFO_LEVEL=worldmap SOFO_MAPTEST=1`. Also run one existing test
  (`SOFO_LEVEL=shore SOFO_AUTOTEST=1`) to confirm nothing else broke.
- If one screenshot is needed to judge the look, warn the user, then run windowed with
  `SOFO_SHOT=<png>` into `screenshots/world-map.png`. One round of visual fixes is expected.
- Export: `Godot --headless --path game --export-release "Web" ../web/index.html`.
  On web the same switches work as URL params (`?SOFO_LEVEL=worldmap`).
- Commit and push to `main` without asking once tests pass. Plain-English commit message.

## Build order

1. `world_data.gd` (paste and convert the tables above).
2. `world_map.gd`: sea, table, extruded lands, colours. Wire into main.gd and the menu.
3. Camera and touch input, 2D picking, selection highlight.
4. Labels, stitching, landmarks, Strattle and Balaria special cases.
5. Info card, toggles, codex entries.
6. Map test, perf check against the budget, export, commit, push.

## Out of scope

Detailed Moonlit map (cities, towns, Sea of Glimmora), campaign gameplay (armies, turns,
region ownership changes), story pins, fog of war, other Tonkinese states (not defined yet),
the faint "undersea" islet south-west of Cliggard (unconfirmed, leave it off).
