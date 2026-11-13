# Build brief: detailed 3D map of Moonlit

Self-contained. Do not open the map photos (IMG_2833.HEIC), memory, or design docs. Read only
the parts of `game/scripts/world_map.gd` you change or reuse (it is ~1230 lines; use grep).

## Goal

A new level, `moonlitmap`: the Moonlit/Hawthorne island as a felt diorama on the same war table,
in the same style as the world map (`worldmap`). There are 33 regions (cities, towns, villages,
deserts, forests, factories, Hawthorne), the inland Sea of Glimmora with boats, and the Inlet of
Angora. Tap a region to read its card. It opens from the world map's Moonlit card ("OPEN MOONLIT
MAP") and from MENU > TRAVEL. A BACK button returns to the world map.

Done means: all regions are drawn, labelled and tappable, the headless test passes, it stays in
budget on the web build, and it is exported, committed and pushed.

## Architecture (reuse, don't copy)

`moonlit_map.gd` **extends `"res://scripts/world_map.gd"`** and reuses its `Acc` mesh builder,
materials, lights, camera, touch/mouse input, gestures, `MapUI` card, helpers (`_extrude`,
`_stitch`, `_inset`, `_chaikin`, `_area`, `_box`, `_cyl`, `_ball`, `_tree`, `_mi`) and the
test helpers (`_touch`, `_drag`). It overrides `build()`, `select()`, `_apply_looks()`, `pick()`,
`run_test()` and the lift part of `_process` (split that loop into `func _update_lift(delta)` first).

First, make small refactors in `world_map.gd` so the subclass can swap the data. The world map
must behave exactly as before:
1. Add `var D = Data` and replace every `Data.` with `D.` (in `MapUI` use `map.D.`).
2. Turn `MIN_D`/`MAX_D` into vars `min_d`/`max_d`. Add `var focus := "moonlit"` and
   `var focus_d := 34.0`, and use them in the intro (`_process`) and in `run_test`.
3. `_build_table` and the sea plane sizes come from `D.SHEET` (+12 margin). Set the sea shader's
   `sheet` uniform from `D.SHEET`.
4. The ALLIANCES button text comes from `D.KEY_LABEL` (world_data: `"ALLIANCES"`).
5. `MapUI` card: if the entry has `"region"`, show a second button `"OPEN <NAME> MAP"` that calls
   `map.open_region(id)`. Implement `open_region("moonlit")` as `main.travel("moonlitmap")`.
   In world_data, set `"region": "moonlitmap"` on moonlit only. Hide "OPEN IN ARCHIVES" when the
   entry has no `"codex"` key. Let entries carry `"codex_cat"` (default `"kingdoms"`); use it in
   `open_archives()`.
6. Optional BACK button (top-left, same pill style), shown when `map.back_level != ""`;
   it calls `main.travel(back_level)`.

`main.gd`: add `moonlitmap` exactly like `worldmap` (grep `worldmap`; there are about 7 places:
the build branch, no camera rig, `hud.mode = "map"`, the banner, start, the test switch and the
warm-up). Banner: `"MOONLIT"`, `"The Kingdom of King Gabriel and Queen Hannah"`.
`hud.gd`: add `["Moonlit map", "travel:moonlitmap"]` to TRAVEL (line ~697).

## Data: `game/scripts/moonlit_data.gd`

Same API shape as `world_data.gd`: `SHEET`, `KINGDOMS` (the regions), `SIDES` (the region types
for the KEY view and the card chip), `ROUTES := []`, `KEY_LABEL := "KEY"`, `to_world`, `to_map`.

Coordinates below are **pixels of the photo**. Convert in code:
`units = (px - Vector2(180, 140)) / 10.0`. `SHEET = Vector2(126, 92)`.
`to_world(p) = Vector3(p.x - 63, y, p.y - 46)`.

### Coastline (one polygon, clockwise, px)
The inland sea is a bay reached through a narrow south channel, so the land needs no holes.
```
200,150 300,150 350,215 375,170 520,165 600,175 660,195 760,205 910,175 1100,165 1330,170
1360,230 1390,330 1410,450 1430,640 1400,700 1370,720 1390,780 1390,850 1400,900 1420,960
1380,1010 1330,1030 1260,1000 1180,960 1110,945 1060,950 990,945 980,1000 900,1050 840,1030
810,990 760,1000 690,995 674,995
674,770 700,742 760,722 830,712 900,672 940,652 962,610 990,550 1010,450 1010,400 985,378
900,368 830,378 760,392 700,418 640,445 605,470 520,466 470,443 560,478 598,482 588,520
580,560 590,640 600,700 625,742 655,752 662,770
662,995 650,1000 630,995 600,1040 560,1050 480,1040 420,1050 360,1040 355,1010 400,970
470,950 510,930 560,925 585,930 580,860 560,860 470,890 380,880 300,860 260,900 215,960
195,950 205,860 190,810 195,710 220,600 205,450 195,350 190,330 185,240
```
The second line is the channel's east bank and the sea shore. The third line runs from the
Quiet Creek arm down the west shore. The fourth line is the channel's west bank, then
Glenwood, the Inlet of Angora (between Glenwood and the Conurbation), Komondor and the
west coast. Water polygon for the Sea of Glimmora (for picking and its label): the sea part
of that outline, i.e. from `674,770` through `662,770`, closed.

### Region types (= `SIDES`, colours from the hand-drawn key)
| type | name on chip | col |
|---|---|---|
| city | CITY | .80,.27,.22 |
| town | TOWN | .95,.55,.22 |
| village | VILLAGE | .93,.74,.48 |
| desert | DESERT | .95,.87,.52 |
| forest | FOREST · CAVE | .33,.58,.48 |
| factory | FACTORY | .80,.80,.84 |
| hawthorne | HAWTHORNE | .50,.30,.65 |

### Regions (id: name · type · polygon px · label px · landmark · codex)
Blurbs: use the given text; otherwise use `"A <type> of Moonlit."`. Do not invent lore.
Where a codex title is given, set `codex` and `codex_cat: "places"`.
```
rhea: Rhea Town · town · 200,150 300,150 350,215 330,260 270,300 190,330 185,240 · 260,200 · a road (two dark strips) running north-south at x≈240
baudet: Baudet Desert · desert · 190,330 270,300 330,260 350,215 375,170 520,165 600,175 660,195 640,280 590,300 485,325 470,380 335,385 · 470,220 · dunes + a big yellow excavator at 370,300
noinian: Noinian Canyon · desert · 485,325 590,300 600,360 590,410 560,420 490,425 475,380 · 540,365 · a dark groove cut into the top
quietcreek: Quiet Creek · village · 490,425 560,420 590,410 600,470 560,470 500,450 · 550,440
juth: Juth Village · village · 590,300 640,280 670,300 700,350 690,380 640,390 600,400 600,360 · 650,345
portgrover: Port Grover · town · 600,400 640,390 690,380 740,380 720,420 680,440 620,460 600,470 590,410 · 670,420 · a pier into the sea
minnashore: Minnashore City · city · 660,195 760,205 910,175 950,280 1000,340 1010,380 900,368 830,378 760,392 740,380 700,350 670,300 640,280 · 800,270 · the Tonkinese dark powder bank: dark block + green/gold hourglass (reuse the hourglass code from _lm_tonkinese) · codex "Minnashore City" · "A rich city with many shady characters. It was once a hotspot of Hawthorne activity. The Tonkinese hid a dark powder bank here."
hawthorne: Hawthorne Kingdom · hawthorne · 910,175 1100,165 1330,170 1360,230 1390,330 1410,450 1430,640 1400,700 1300,705 1200,705 1100,690 1000,670 960,620 990,550 1010,450 1010,400 1000,340 950,280 · 1180,440 · sunken 0.15, several glowing purple cracks (pattern from _lm_hawthorne, scaled x3), dead trees · codex "Hawthorne", codex_cat "kingdoms" · "Moonlit's old enemy, led by Darkrai. Driven underground after the first Magical World War."
briarlade: Briarlade City · city · 190,330 335,385 300,460 215,450 · 255,400
carmicello: Carmicello City · city · 215,450 300,460 335,385 470,390 490,425 470,445 490,520 510,610 480,650 380,665 330,690 230,705 220,600 · 360,560
norway: Norway Hadburn · city · 470,445 500,450 560,470 600,470 590,500 580,560 560,600 510,610 490,520 · 530,520
hampshire: Hampshire · village · 510,610 560,600 560,640 545,700 520,740 490,720 480,650 · 520,680
amour: Amour d'Amour · village · 560,600 580,560 590,640 600,700 620,740 580,770 550,760 545,700 560,640 · 585,690 · codex "Amour d'Amour" · "A village with a severe crime problem, where many lower-class residents live. Dragon's grand-uncle lives here."
cardinals: Conurbation of Cardinals · city · 330,690 380,665 480,650 490,720 520,740 550,760 560,860 470,890 380,880 300,860 280,800 300,740 · 410,780 · draw an orange (town colour) outer ring with the red city patch inset 2.5 units inside it; 3 church spires · codex "Conurbation of Cardinals" · "A religious conurbation, home to many different Christian sects."
komondor: Komondor Peninsula · forest · 230,705 330,690 300,740 280,800 300,860 260,900 215,960 195,950 205,860 190,810 195,710 · 245,830 · dense trees
highscapes: Highscapes City · city · 580,770 620,742 655,752 662,770 662,950 640,975 600,960 585,930 580,860 · 620,880 · tall buildings in a long strip · codex "Highscapes City" · "A long strip of city along Moonlit's south."
glenwood: Glenwood Village · village · 360,1040 355,1010 400,970 470,950 510,930 560,925 585,930 600,960 640,975 630,995 600,1040 560,1050 480,1040 420,1050 · 520,1010 · MOONLIT PALACE at 530,950 (reuse _lm_moonlit's palace at 2x scale) + a church at 470,980 · codex "Glenwood Village" · "Home of Moonlit Palace. Tinselnee demolished the palace, and it has been rebuilt."
glenwoodforest: Glenwood Forest · forest · 640,975 662,950 662,995 650,1000 630,995 · 640,1015 · 3 trees
hallow: Hallow Harbour · city · 674,770 700,742 760,722 830,712 835,760 780,770 720,780 · 750,750 · docks and 2 cranes
obon: O'bon Town · town · 830,712 860,690 870,730 845,760 835,760 · 850,720
etheara: Etheara · town · 674,780 720,780 780,770 835,760 830,870 800,880 750,880 674,880 · 740,830
erathea: Erathea · town · 674,880 750,880 800,880 810,990 760,1000 690,995 674,995 · 740,940
thearue: Thearue · town · 835,760 850,780 870,850 880,880 850,900 810,920 800,880 830,870 · 845,860
galbraith: Galbraith's Plot · factory · 860,690 900,672 940,652 970,670 990,700 1000,760 960,790 920,800 880,790 860,760 870,730 · 925,730 · big munitions factory: saw-tooth roofs, 3 chimneys · codex "Galbraith's Plot" · "The factory that makes most of Moonlit's munitions, run by the visionary Mr. Galbraith."
beem: Beem Production Plot · factory · 850,780 880,790 920,800 930,840 920,870 880,880 870,850 · 890,835 · small factory
astrid: Astrid Village · village · 920,800 960,790 1000,780 1010,860 990,880 930,880 920,870 930,840 · 965,845
orlov: Orlov Forest · forest · 970,670 1000,670 1100,690 1180,705 1170,760 1130,820 1110,860 1070,880 1010,880 1010,860 1000,780 1000,760 990,700 · 1080,760 · dense trees
streak: The Streak · city · 1180,705 1230,710 1200,800 1170,860 1140,880 1110,880 1130,820 1170,760 · 1185,790 · thin strip of glitzy towers with neon (glow) and 2 searchlight cones · codex "The Streak" · "Moonlit's Hollywood, where everyone famous goes."
achillas: Achillas Village · village · 1230,710 1300,705 1330,760 1340,850 1260,860 1180,860 1200,800 · 1265,790
sehb: Seh'b Shore · desert · 1300,705 1400,700 1370,720 1390,780 1390,850 1340,850 1330,760 · 1355,790 · beach umbrellas + palms · codex "Seh'b Shore" · "The soft toys' holiday home."
auckurd: Auckurd · town · 990,880 1070,880 1110,880 1080,920 1060,950 990,945 980,910 · 1035,915
birch: Birch City · city · 1110,880 1140,880 1170,860 1260,860 1340,850 1390,850 1400,900 1420,960 1380,1010 1330,1030 1260,1000 1180,960 1110,945 1060,950 1080,920 · 1250,930
percula: Percula's Quarry · forest · 810,920 850,900 880,880 920,870 930,880 990,880 980,910 990,945 980,1000 900,1050 840,1030 810,990 · 900,960 · a stepped grey pit + trees around it
```
Also tappable, with no mesh of its own: `glimmora` (Sea of Glimmora, label at 800,560, type chip
"SEA", codex "Sea of Glimmora", blurb "The sea at the heart of the land, busy with boats.").
Decor labels only, not tappable: "Inlet of Angora" at 450,905 (small, italic-ish, cream at 60%).

## Building the shapes

- **Base slab:** the coastline polygon, extruded to 0.45 in a neutral felt (`.86,.80,.68`), with
  the usual Chaikin smoothing + noise on the coast. Seams between regions show this colour, so
  small tracing errors read as stitched seams instead of holes.
- **Region patches:** each region's polygon is converted, then `Geometry2D.intersect_polygons`
  with the *unsmoothed* coastline (so nothing spills into the sea). Then
  `Geometry2D.clip_polygons` removes every earlier region in list order (no overlaps).
  Shrink each result by 0.3 (`_inset`), and extrude it to 0.6 with a 0.15 bevel and a
  cream `_stitch`. One region can come back as several pieces; keep them all.
- **Merge for draw calls** (34 regions is too many for one mesh each): ALL region patches go in
  ONE land mesh, all props in ONE mesh, all glow in ONE mesh. Selection does not dim the others.
  Instead, rebuild one small `selected` mesh: that region's pieces extruded 0.3 higher with
  `m_sel` as an overlay, plus a gold stitch. Rebuild it on every `select()`.
- **KEY view** (the reused ALLIANCES toggle): rebuild the land mesh once with each patch tinted
  by its type colour (the patches already use type colours, so instead make KEY mode brighten
  them: lerp each colour 35% toward white and switch on the legend). Keep it simple; the
  legend in `MapUI` already lists `SIDES`.
- **Sea:** reuse `_build_sea` (it reads `shapes` for the coast mask; give it the coastline as one
  shape). The inland sea gets the same felt water. Boats (props, simple hull box + cabin/sail):
  ferry 700,465 · black boat 810,450 · sailboat 905,515 · kayak 690,605 · speedboat 645,655 ·
  ship 800,650 · small boat 760,720 · big cargo ship in the Inlet of Angora at 340,960. Bob the
  sail/boat group gently in one node (one draw call).
- **Generic landmarks by type,** seeded per region (`_rng.seed = hash(id)`), scaled to area:
  - city: 6–30 box buildings, heights 0.8–3.0, roof-coloured tops, on a jittered grid inside the patch (`is_point_in_polygon`).
  - town: 4–12 smaller houses with pitched roofs (4-segment cones).
  - village: 3–6 houses + 2–4 trees.
  - desert: 3–6 flattened sand-coloured balls (dunes).
  - forest: trees at roughly 1 per 4 sq units, max 40.
  - factory: 1–2 sheds + chimneys.
  - hawthorne: dark rocks + cracks.
  Special landmarks (listed per region) replace or add to the generic ones.
- **Labels:** `Label3D` like the world map. Cities, Hawthorne, the sea and named landmarks are
  always shown. Towns, villages, deserts and forests fade in only when `dist < 55`. Set
  `.visible` on change only, never every frame. Font a bit smaller than the world map
  (pixel_size 0.0003).
- **Camera:** `min_d 10`, `max_d 120`. Intro: start on the whole island, ease to Glenwood Village
  (`focus = "glenwood"`, `focus_d = 28`). `back_level = "worldmap"`.

## Budget (web, mid-range phone)

Under 60 draw calls with all labels visible (base, land, props, glow, boats, selected, sea,
table, decor, plus labels; that means no more than ~45 labels). Under 50k triangles. No shadows.

## Test and ship

- `SOFO_MAPTEST=1` with `SOFO_LEVEL=moonlitmap` runs the subclass `run_test()`, which checks:
  - every region has at least one patch and a label;
  - draw calls and triangles are within budget;
  - the centre of every region picks that region (`centres` = the mean of the region's largest
    clipped piece; if that point falls outside it, use the label point);
  - a tap on the sea picks `glimmora`;
  - a one-finger pan moves the camera and a pinch zooms it.
  It prints `MAPTEST OK` or the failures.
- Also re-run `SOFO_LEVEL=worldmap SOFO_MAPTEST=1` (the refactor must not break it), and
  `SOFO_LEVEL=shore SOFO_AUTOTEST=1`.
- Headless only (`/Applications/Godot.app/Contents/MacOS/Godot --headless --path game`). Before
  one windowed screenshot run (`SOFO_SHOT=<abs path>/screenshots/moonlit-map.png`), tell the user
  a window will pop up. While doing that, also re-take `screenshots/world-map.png` (the old one
  shows the loading-effect blobs, which are fixed now).
- Export `Godot --headless --path game --export-release "Web" ../web/index.html`, commit, and push
  to main without asking once tests pass.

## Build order

1. Refactor `world_map.gd` (steps 1–6), then re-run the world map test.
2. `moonlit_data.gd`.
3. `moonlit_map.gd`: shapes, base slab, merged patches, sea. Wire into main, hud and the world map card.
4. Picking, selection mesh, card, labels with zoom fading.
5. Generic + special landmarks, boats.
6. Tests, screenshots, export, push.

## Out of scope

Walking around inside regions, campaign ownership/armies, story pins, the faint pencil notes on
the photo (top-right, irrelevant), Quincer/Balaria labels off the photo's west coast.
