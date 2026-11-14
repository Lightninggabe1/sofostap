# Build brief: a far more detailed world map

Architect's handoff to Opus 5.5. Self-contained: don't read the memory files, the map
photos or the other briefs. Read scripts only where the line hints point. Line numbers are
for `game/scripts/world_map.gd` at commit `dc96da2` unless another file is named.

## Why

The world map (`worldmap` level) works, but it reads as flat slabs with one small landmark
each. Tonkinese is a huge empty green shape. Zooming in shows nothing new, nothing moves,
the sea is blank, and the table around it is bare. Moonlit on this map looks nothing like
its own detailed map.

**Goal:** a map that rewards zooming. From far away it still reads as a clean felt war
table. Closer in, each kingdom has terrain, settlements, its own character and small moving
details. Everything stays felt, stitched and toy-like.

**Not in scope:** campaign pieces and rules (see `design/campaign-brief.md`), new kingdoms,
changes to controls.

## Rules that don't bend

- **Look:** felt, thread, buttons, beads, cord. Chunky shapes with bevels. No realism, no
  textures from files. Everything is built in code with the existing `Acc` helpers (line
  71) and felt materials (line 175).
- **Canon:** don't invent named places, rulers or lore. Unnamed decoration (a village, a
  fort, a ship) is fine. Named labels and card text use only what is in this brief.
- **Phones:** this runs as a web build with the Compatibility renderer. Budgets are in
  "Performance" below and are hard limits.
- **Nothing breaks:** selecting, the lift, dimming, ALLIANCES mode, sea lanes, picking,
  the Moonlit map subclass (`moonlit_map.gd`) and `SOFO_MAPTEST` must all still work.
- **Tests are headless.** Screenshots go through `SOFO_SHOT`. Don't open a Godot window
  without warning the user first.
- **After each phase passes:** export the web build, commit and push to main.

## What exists now (so you don't have to read it all)

| Thing | Where | Notes |
|---|---|---|
| Geography data | `world_data.gd` | `LANDS` polygons on a 180 x 135 sheet, `KINGDOMS`, `ROUTES`. |
| Shapes | `_build_shapes`, line 256 | Chaikin twice, shared border points fixed, small jitter. Fills `shapes[id]` and `centres[id]`. |
| One kingdom | `_build_kingdom`, line 499 | Three merged meshes per kingdom: `land`, `props`, `glow`, all children of one node that lifts on selection. |
| Landmarks | `_lm_*`, lines 657–840 | One function per kingdom. Positions are hard-coded map units. |
| Prop helpers | `_box` 624, `_cyl` 629, `_ball` 641, `_tree` 650 | Take map x, y and a height. |
| Looks | `_apply_looks`, line 886 | Swaps `material_override` for dimming; ALLIANCES adds a `material_overlay` on `land`. |
| Sea | `_build_sea`, line 417 | A shader with a coast-mask texture and slow felt drift. |
| Labels | `_build_labels`, line 842 | One fixed-size Label3D per kingdom. |
| Scatter helper | `moonlit_map.gd` `_spots`, line 176 | Jittered grid inside a polygon with avoid circles. |
| Moonlit props | `moonlit_map.gd` lines 327–450 | `_house`, `_palm`, `_church`, `_palace`, `_hourglass`, `_factory`, `_crane`, `_build_boats`. |

Land top is `GROUND = 0.6`. Strattle floats at `STRATTLE_Y = 3.0`. Hawthorne is sunk by
0.15. The camera goes from `min_d 18` to `max_d 170`.

## The design: seven layers of detail

### 1. Coasts

The traced outlines have long straight edges.

- **Fractal coast:** in `_build_shapes`, before Chaikin, split every edge that is longer
  than 2.5 units and has no shared endpoint pair. Displace the midpoint along the edge
  normal by `rng × 0.16 × length`, capped at 0.7. Do it twice. Seed the RNG from the
  kingdom id so the coast never changes between runs. Shared border points never move.
- **Beach rim:** under each land, extrude a second, wider slab (outset 0.45, top at
  `GROUND − 0.32`) in sand felt `#E6D3A3`. Kingdom-specific rim colours are in the kit
  table. Skip Strattle and Balaria.
- **Rocks and islets:** 3–8 small grey felt pebbles in the shallows around each land,
  placed 0.8–1.6 units outside the coast. They can't be tapped.
- **Cliffs:** where the kit says "cliffs", make the land side walls taller (land top
  +0.25) and darker for that kingdom.

The sea shader's coast mask must be built from the new shapes, so it follows
automatically. Check it.

### 2. Terrain patches

Flat single-colour land is the biggest problem. Add felt appliqué patches on top of each
land: thin raised layers (0.04–0.08 high) with their own colour and a stitched edge.

**How to build them cheaply:** a patch is a seeded blob, not a hand-drawn polygon.

```
blob(centre, radius, seed) -> 14-point circle, each radius scaled 0.7–1.25 by seeded noise,
                              then one Chaikin pass
patch = Geometry2D.intersect_polygons(blob, _inset(kingdom_shape, 0.5))
```

Clipping to the inset kingdom shape means a patch can never cross a border or coast, so
the coordinates below only need to be roughly right.

**Hills and mountains** are stacked felt contours: 2–5 blobs of shrinking radius stacked
0.22 apart, like a topographic model cut from felt. Mountains get a white top layer. These
replace the plain cones in `_lm_tonkinese` and `_lm_warzen`.

**Patch types** (add `TERRAIN_COLS` to `world_data.gd`):

| Type | Colour | Extra |
|---|---|---|
| `forest` | `#2F6E4A` | covered in small trees (`_tree`, scale 0.45–0.7) |
| `jungle` | `#1F7A52` | denser trees, a few taller palms |
| `farm` | `#C9B45A` and `#9DB55C` stripes | parallel stitched furrows |
| `steppe` | `#A9A86A` | nothing |
| `snow` | `#EEF1F5` | a few white beads |
| `desert` | `#E3C97A` | 1–2 dune ridges (low stretched balls) |
| `scorched` | `#5A4A3E` | dark, for Warzen's dug-up land |
| `metal` | `#9AA0AC` | riveted plate: a grid of tiny bead "rivets" |
| `quilt` | from the kit | Parasol's patchwork squares |
| `crystal` | `#BFE9EF` | Opal's pale ground, with glow shards |
| `plaza` | `#7C8494` | Mackard's paved grid, thin cream grid lines |
| `hill` | land colour darkened 12% per layer | stacked contours |
| `mountain` | `#6B6F66` rising to white | stacked contours, 4–5 layers |

**Rivers and roads:**

- A river is a blue thread: a flat ribbon 0.22 wide, colour `#6FB6E0`, following a
  polyline smoothed with two Chaikin passes, ending at the coast.
- A road is a cream running stitch: dashes 0.5 long, gaps 0.3, width 0.1.
- A lake is a small blob in the river colour with a darker stitched rim.

The patch tables are in "Kingdom kits" below.

### 3. Kingdom kits

Each kingdom keeps its current landmark and gains a kit that shows its character. Every
kingdom also gets 2–6 unnamed settlements (a cluster of 3–7 `_house`-style buildings in
the kingdom's own style) scattered with `_spots`, avoiding landmarks, mountains and the
keep-clear pads (see "Pads").

Move `_spots`, `_house`, `_palm`, `_church`, `_hourglass`, `_factory` and `_crane` from
`moonlit_map.gd` into `world_map.gd` so both maps share them. Make `_spots` take a polygon
list instead of reading `pieces[id]`.

Coordinates are map units. Blobs are `[x, y, radius, type]`. Treat them as a first pass:
look at the screenshot and nudge.

**Tonkinese** — a broken empire, the huge northern continent; powder banks everywhere and
heavily guarded. Rim: grey shingle `#B9B4A6`, cliffs on the north coast.

- Mountains: a northern range along `[100,28] [104,25] [108,23] [112,21]` (radii 4, 3.5,
  3, 2.5) and an eastern range along `[138,29] [142,32] [146,36] [149,40]` (radii 3.5, 4,
  3, 2.5). Singles at `[112,41,2.4]`, `[133,35,2.6]`, `[96,41,2.2]`.
- Snow: `[112,18,4]`, `[120,22,3.5]`, `[128,24,3]`.
- Forest: `[84,45,5]`, `[95,47,4]`, `[128,29,4.5]`, `[153,33,4]`, `[135,44,5]`.
- Steppe: `[118,31,6]`, `[146,44,4]`. Farm: `[108,49,4]`, `[78,45,3.5]`.
- Lake: `[129,41,1.5]`.
- Rivers: `[133,36] [135,40] [137,44] [140,47.5]` and
  `[101,33] [99,40] [97,47] [96.5,54]`.
- Roads: from the ruined palace `[125,37]` to `[108,49]`, to `[146,44]` and to `[84,45]`.
- Kit:
  - 4 small powder banks, each a walled yard with a mini green-and-gold hourglass (reuse
    `_hourglass` at scale 0.45) and two guard towers, at about `[88,44]`, `[146,42]`,
    `[110,30]`, `[152,30]`;
  - 3 forts along the Wilden border;
  - 5–6 grey-roofed towns;
  - watchtowers on the south coast facing Moonlit.
- Keep the ruined palace and the big hourglass.

**Wilden State** — a Tonkinese state on the attack. Rim: as Tonkinese.

- Farm `[121,52,2]`, hill `[123.5,56.5,1.6]`.
- Kit: around the existing fort, add an army camp (8–10 small ridge tents in rows), rows of
  red banners, cannon lines pointing south, and a jetty with two landing boats on the south
  coast at about `[121,59.5]`.

**Warzen** — a huge supplier of non-renewable resources; Tonkinese's ally. Rim: dark
shingle `#8C8378`.

- Scorched: `[76,36,4]`, `[84,35,3.5]`. Hills: `[72,39,1.6]`, `[70.5,34,1.3]`,
  `[84.5,31.5,1.5]`.
- Kit:
  - keep the three derricks and add 4 more, smaller;
  - 2 open-pit mines (a stepped pit: 3 contours going **down**, the reverse of a hill);
  - round storage tanks in a row;
  - a pipeline (a dark cord with bead joints) running east into Tonkinese along
    `[80,38] [86,39.5] [92,42] [100,44]`;
  - a harbour with a tanker on the north coast;
  - 3 slow smoke puffs (see "Life").

**Parasol** — the Fabrics Kingdom. Rim: pale pink `#F3D6D8`.

- Quilt patches cover most of the land: a grid of 2.2-unit squares clipped to the shape, in
  5 soft fabric colours (`#F2A7B8`, `#F6D27A`, `#A9D8C2`, `#C9B3E6`, `#F4C29A`), each with a
  cross-stitch at its centre.
- Kit: keep the parasols and add 10 more in small groups; 3 fabric bolts (lying cylinders
  with a spiral stripe); washing lines of tiny coloured flags between poles; a windmill
  with cloth sails; 3 cottage clusters with pastel roofs.

**Opal** — the Gem Kingdom. Rim: pale teal `#CFEDEA`.

- Crystal ground `[60,43,5]`; hills `[57,37,2]`, `[64,36,1.8]`.
- Kit: keep the glowing shards and add 5 clusters of faceted crystals (4-sided cones in
  `#8FE3F0`, `#D7B8FF`, `#FFFFFF`, in the glow mesh); 3 mine entrances (a dark arch in a
  hillside with a tiny cart track); a gem-cutters' town with white walls and teal roofs; a
  lighthouse with a crystal lamp on the south point.

**Tri-Pow union:** Parasol, Opal and Warzen form the Tri-Pow Kingdom. See "Labels".

**Mackard** — the Modern Kingdom, a futuristic island; neutral. Rim: concrete `#B8BCC6`.

- Plaza over most of the island.
- Kit: keep the towers and add 6–8 more of mixed heights with glowing window strips; a
  monorail (a thin raised loop on pylons around the island with one small train bead); 2
  round landing pads with a glowing ring; a dome; a sea wall with harbour cranes
  (`_crane`); a wind-turbine row on the north tip.

**Cliggard** — the Potion and Greenery Kingdom; islanders and natives. Rim: bright sand
`#F0DFA8`.

- Jungle covers about 70% of the main island.
- Kit: 5 stilt huts with thatched roofs; 3 bubbling cauldrons (a dark pot with a glowing
  green, purple or pink top and 2 rising bubble beads); a herb garden (rows of tiny
  coloured beads); rope bridges between the four islets (a thin cord with plank dashes);
  3 canoes in the shallows; one giant tree (the biggest on the map) on the main island.

**Quincer** — the Ancient Kingdom, medieval. Rim: sand. Cliffs on the west coast.

- Farm `[94,104,2.2]`, forest `[94.5,109,1.6]`, hill `[93.5,101.5,1.2]`.
- Kit: keep the castle and add a curtain wall along the Tinselnee border with 3 gate
  towers; 2 windmills; a jousting field (a striped fence and two tiny tents); thatched
  villages; a stone bridge; banners.

**Tinselnee** — the Metals Kingdom; its silver powder is the rarest. Rim: slate `#8E939C`.

- Metal plate `[100,105,3]`; scorched `[100.5,101,1.5]`.
- Kit: keep the foundry and the silver orb and add 2 more chimneys with smoke; slag heaps
  (grey cones); a rail line with ore carts running to a dock; stacked silver ingots (tiny
  bright boxes in the glow mesh); a gun battery facing Quincer.

**Strattle** — the Kingdom in the Sky. No rim.

- Kit:
  - make the floating rock's underside a proper inverted cone of 3 contours;
  - 2 thin waterfalls (pale blue ribbons that fade toward the bottom) falling off the edge;
  - 5–6 felt clouds orbiting slowly at different heights;
  - 2 tethered balloons and 1 airship;
  - white towers with gold caps;
  - a rainbow-ribbon bridge to a smaller satellite rock.
- Keep the shadow on the sea.

**Moonlit** — home. Rim: sand. This island must match the detailed Moonlit map.

- Build Moonlit and Hawthorne's surface from `moonlit_data.gd`: for each region there, map
  its polygon from the Moonlit sheet onto the bounding box of Moonlit and Hawthorne's
  combined world shape (an affine fit), clip it to the world shape with
  `Geometry2D.intersect_polygons`, and lay it as a thin patch in that region's key colour
  (`MD.SIDES`). The Sea of Glimmora becomes a small blue patch in the middle.
- Kit: keep the palace (it should sit where Glenwood Village lands after the fit; move it
  if needed); add a tiny dark bank with a green hourglass at Minnashore's spot, a tiny
  factory at Galbraith's Plot, 2 boats on the mini sea and a few neon specks at The Streak.
- If the affine fit looks wrong after one try, fall back to 8–10 hand-placed colour
  patches and say so in the report.

**Hawthorne** — the kingdom underground, shares Moonlit's island; led by Darkrai.

- Its surface comes from the same fit: one purple region. Keep it sunk, with the cracks.
- Kit: more cracks branching from the main one, with purple glow inside; 3 cave mouths
  (dark arches with a faint purple light); dead trees; a ruined wall along the Moonlit
  border; drifting purple motes (see "Life"). Nothing else: Gabriel hasn't described more.

**Balaria** — the Underwater Kingdom. No rim.

- Kit: under the lagoon's glassy surface, add 5–7 glowing domes of mixed sizes joined by
  tubes; coral (branching cylinders in pink and orange); kelp ribbons; a ring of pearl
  beads on the reef; 2 rising bubble streams; a small surface buoy with a flag so the
  kingdom is easy to find and tap.

### 4. The sea and the sheet

- **Wave stitches:** about 120 small cream "~" stitches scattered over open water, at
  least 3 units from any coast and denser near coasts. One merged mesh, with the alpha
  set to 0.35.
- **Ships:** 8–10 felt boats (reuse `_build_boats`' boat shapes) sitting on the sea lanes
  from `ROUTES`. Friendly lanes get sailboats and a ferry; put two dark warships off
  Tonkinese's south coast.
- **Reefs:** 3 clusters of pale shallow patches in open water (drawn into the coast mask
  so the sea shader lightens there).
- **Compass rose:** an embroidered 8-point star with N, E, S, W, bottom-left corner of the
  sheet at about `[16,118]`, radius 7.
- **Cartouche:** a sewn cloth banner reading "THE MAGICAL WORLD" in the top-left corner of
  the sheet at about `[30,12]`. It sits on the sea, not in the UI.
- **Border:** a double stitched line 2 units inside the sheet edge, with small tick marks
  every 10 units.
- **Depth:** add a third, darker band to the sea far from all land (extend the coast-mask
  falloff; no new texture).

### 5. The table and the room

The sheet lies on the war table in Moonlit Palace (`_build_table`, line 401). Add a few
props on the wooden border, outside the sheet, all low-poly and merged into one mesh plus
one glow mesh:

- a brass divider and a magnifying glass;
- a pincushion with coloured pins;
- a candle with a glowing flame and a small warm OmniLight (flicker it gently);
- a stack of papers with a wax seal;
- a spool of thread with a needle, its thread trailing onto the sheet;
- 3 spare felt pawns, hinting at the campaign.

Keep them off the bottom-left and top-right corners, where the UI sits.

### 6. Labels and points of interest

**Label tiers** (follow `moonlit_map.gd` `_update_labels`, line 528):

| Tier | Shown when | Text |
|---|---|---|
| 1 | always | kingdom names (as now) |
| 2 | `dist < 95` | the kingdom's epithet under its name, smaller (0.6x): the `tag` text up to the first "·" |
| 2 | `dist < 110` | union labels: "TRI-POW KINGDOM" across Parasol, Opal and Warzen, with small "A-SIDE" over Parasol and Opal and "B-SIDE" over Warzen |
| 3 | `dist < 50` | points of interest |

**Union outlines:** a gold cord (a raised tube 0.12 thick) around the outer edge of the
Tri-Pow three, and a paler one around Moonlit and Hawthorne's shared island.

**Points of interest:** add `POIS` to `world_data.gd`. Each has `kingdom`, `name`, `at`,
`blurb`, and optionally `codex` and `codex_cat`. A POI shows a small felt pin and a tier 3
label. Tapping within 1.5 units of it opens the normal card with the POI's text. `pick`
(line 923) checks POIs first, only when `dist < 50`.

Canon POIs only:

| POI | Kingdom | At | Blurb |
|---|---|---|---|
| Moonlit Palace | moonlit | the palace | "Home of King Gabriel, Queen Hannah and SOFOSTAP. Demolished by Tinselnee, then rebuilt." |
| The fallen palace | tonkinese | `[125,37]` | "Where SOFOSTAP blew up the Tonkinese king. The empire split into states afterwards." |
| Tonkinese powder bank | tonkinese | `[118.5,37.5]` | "Green powder with gold specks, kept in hourglasses. The most common dark powder, and the most heavily guarded." |
| Tinselnee powder store | tinselnee | `[100.5,108]` | "Silver powder with white specks, kept in orbs. The rarest dark powder." |
| Hawthorne, below | hawthorne | the main crack | "Hawthorne lives underground now. Its black and purple powder is the strongest, kept in Haw Flakes." |
| Wilden camp | wilden | the fort | "The Wilden State is attacking Moonlit now." |

### 7. Life

Small, slow movement. One function, `_animate(delta)`, called from `_process` (line 989).
At most 16 animated nodes, no particle systems, nothing that rebuilds a mesh.

| What | How |
|---|---|
| Ships | drift 1.5 units back and forth along their lane over 40 s, with a small bob |
| Strattle | bobs ±0.12 over 6 s; its clouds orbit; its shadow follows |
| Smoke | Warzen and Tinselnee: 3 puffs each (one small merged node per chimney group) rise 1.2 units, grow and fade, on a loop |
| Flags | the palace and Wilden flags wave by scaling x with a sine |
| Bubbles | Balaria: two bead streams rise and loop |
| Motes | Hawthorne: 6 purple specks drift up from the cracks |
| Candle | light energy flickers ±8% |
| Cloud shadows | one large transparent quad 0.05 above the highest land with a scrolling soft-blob shader (reuse the felt noise), darkening 10% at most; hidden in ALLIANCES mode |
| Monorail | Mackard's train bead circles its loop every 20 s |

Pause all of it when the map isn't the active level or the tree is paused.

## Structure

### Level of detail

Each kingdom node gets two more merged meshes next to `land`, `props` and `glow`:

- `terrain`: all patches, rivers, roads and the beach rim. Always visible.
- `detail`: the kit's small items (settlement houses, tents, cauldrons, carts, rivets,
  furrows, extra trees). Visible only when `dist < 80`. Fade it by scaling the node's
  y from 0 to 1 over 0.25 s when it appears, so things "pop up" like a pop-up book.
- `detail_glow`: glow items in the kit, same visibility rule.

Landmarks and mountains stay in `props` so the far view keeps its silhouette.

Lower `min_d` from 18 to 11 so players can get close enough to enjoy it.

### Looks

`_apply_looks` (line 886) must handle the new meshes:

- **Dimmed:** `terrain`, `detail` and `detail_glow` use the dim materials like `props`.
- **ALLIANCES mode:** hide `terrain` except the beach rim, hide cloud shadows, and keep
  `props`. The flat side colours must stay readable.
- **Selected:** everything lifts with the node, as it already does.

### Pads

The campaign will stand pieces on each kingdom. Reserve space now. Add to `world_data.gd`:

```
const PADS := {id: [army_xy, fleet_xy, bank_xy]}
```

- `army_xy`: a clear circle of radius 1.6 on land, near the centre but off the landmark.
- `fleet_xy`: in the shallows, 2 units off the coast, on the side facing its sea lanes.
- `bank_xy`: a clear circle of radius 1.0 on land.

Small kingdoms (Moonlit, Hawthorne, Quincer, Tinselnee, Wilden) can use radius 1.0 and
0.7. Nothing from any layer may be placed inside a pad. Pass the pads to `_spots` as avoid
circles. For Strattle the army pad is on the rock; for Balaria all three sit on the reef.

### Data

Everything authored goes in `world_data.gd` as plain constants: `TERRAIN_COLS`, `TERRAIN`
(`id -> [[x, y, r, type], ...]`), `RANGES`, `RIVERS`, `ROADS`, `RIMS`, `POIS`, `PADS`,
`SEA_DECOR`. The kit builders stay in `world_map.gd` as `_kit_<id>` functions, called from
`_build_kingdom` after the `_lm_*` call.

`world_map.gd` is about 1300 lines and will roughly double. If it passes 2400 lines, move
the kits into `world_kits.gd` as static functions that take the map and the `Acc`s.

## Performance (hard limits)

| Measure | Now | Limit |
|---|---|---|
| Mesh instances | 38 | 95 |
| Triangles, whole map | 12,351 | 110,000 |
| Triangles visible with `detail` hidden (far view) | — | 45,000 |
| Animated nodes | 0 | 16 |
| Lights | 2 | 3 (the candle) |
| Labels | 13 | 40 |
| Build time on load (desktop headless) | — | under 2.5 s |

Ways to stay inside them:

- trees are 2 primitives each with 5–6 segments;
- houses are a box and a 4-sided cone;
- small items never use more than 6 segments;
- no shadows from the lights; darken prop bottoms with the existing `ao` flag (see
  `moonlit_map.gd` `build`, line 23) and put a dark flat blob under each large landmark
  as a fake contact shadow.

Extend `run_test` (line 1161) to print mesh, triangle and label counts for both the far
and near views, and fail if a limit is passed.

## Phases

Each phase ends with headless tests, screenshots, a look at the screenshots, and a push.

| Phase | Work | Screenshots |
|---|---|---|
| 1. Groundwork | shared helpers moved to the base map; `blob`, patch clipping, contour stacks, ribbons; `terrain`/`detail` meshes and LOD; `_apply_looks`; pads; test counters | `world-map.png` (must look unchanged apart from zoom) |
| 2. Coasts and sea | fractal coast, rims, rocks, wave stitches, reefs, depth band, compass, cartouche, border | `world-map.png`, `world-map-sea.png` |
| 3. Terrain | all patch tables, mountains, rivers, roads | one close-up per kingdom: `world-map-<id>.png` |
| 4. Kits, north | Tonkinese, Wilden, Warzen, Parasol, Opal | the five close-ups |
| 5. Kits, islands | Mackard, Cliggard, Quincer, Tinselnee, Strattle, Balaria | the six close-ups |
| 6. Home island | Moonlit and Hawthorne from `moonlit_data.gd` | `world-map-moonlit.png` |
| 7. Labels and POIs | tiers, union cords and labels, POI pins, taps | `world-map-tripow.png`, a POI card shot |
| 8. Life and table | `_animate`, ships, table props, candle | `world-map-table.png` |
| 9. Polish | limits check, both maps and the shore autotest pass, retake all screenshots | all |

Add a `SOFO_MAPFOCUS=<id>` switch that makes the test camera frame one kingdom at
`dist 30`, so close-ups are one command each.

**Reviews:** ask Fable 5.2 for a graphical review twice only: after phase 5 (all kits, on
4–5 chosen screenshots) and after phase 9. Apply what fits the rules above; say what you
declined and why.

## Checklist for every screenshot

- Does the far view still read cleanly, with every kingdom's name and landmark clear?
- Can you tell which kingdom it is from the close-up alone, without the label?
- Is anything floating, sunk into the land, crossing a border or hanging over the coast?
- Are the pads empty?
- Is any colour washed out? (The Moonlit map had this: keep felt colours saturated.)
- Are stitches visible on patch edges?
- Does anything named appear that isn't in this brief?

## Afterwards (not now)

- Carry the same layers to the Moonlit map: rivers, roads between its towns, contour
  hills, wave stitches, ships that move, the LOD pop-up.
- Seasons or a day and night lamp on the table.
- Tonkinese state borders, once Gabriel names the states.

## Questions for Gabriel

None block the build; each has a default.

1. **Do the seas have names?** Default: no sea labels on the world map.
2. **There's a faint label near Cliggard on your drawing that looks like "Underccea".**
   What is it? Default: left off.
3. **Are unnamed towns and forts on other kingdoms all right as decoration?** Default: yes.
4. **Should the Tonkinese states show as borders yet?** Default: only Wilden, as now.
5. **Is there anything on Hawthorne's surface besides cracks, caves and dead trees?**
   Default: no.
