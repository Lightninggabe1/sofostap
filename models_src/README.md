# How SOFOSTAP's own models are made

Each `.sculta` file here is a short text recipe for a set of parts, made with the Sculta modelling tool.
`python3 models_src/build.py plush_parts` turns one into `game/models/parts/plush_parts.glb`; then let Godot
import it (`Godot --headless --path game --import`).

| File | What's in it | Used by |
|---|---|---|
| `plush_parts` | toy bodies, heads, snouts, eyes, ears, arms, feet, tails, belly patches, Hedwig's feathers | `plush.gd` |
| `plush_extras` | antlers, horns, hats, helmet, scarf, cape, jumper, shell, wings, spikes, fir tree | `plush.gd` |
| `weapons` | every held weapon (Ellen, Haneda, Thor, Vanilia) | `gadgets.gd` `LOOKS` |
| `world_props` | the Papillon racer, race flowers and arches, notice board, lantern, signpost, Beast gear | `race.gd`, `roam.gd`, `foes7.gd` |
| `armies` | background crowds, battlefield regiments, horse, cannon | `chapter_base.gd`, `regiment.gd` |
| `folk` | the villagers, servants, soldiers and animals drawn by the hundred | `palace_life.gd` |
| `dragon` | Dragon, shaped from his four photos: head, jaw, body, wings, tail, arms, feet and one claw | `drake.gd` |
| `sheepy_arms.py` (its own builder) | Sheepy's Silverwake, Eventide, Duskhammer and Nightpiercer | `arsenal.gd` (metal, light, moving parts), `forms.gd` (how he fights with them) |
| `build_foes.py` (with `foes.py`, `creatures.py`, `kingdoms.py`, `foekit.py`) | every enemy soldier in pieces: heads, bodies, arms, legs, tails, headgear, kit, weapons, shields. `foes_tonkinese` is the Royalists, `foes_tinselnee` Tinselnee, `foes_sary` the Sary State; `foes` is what Wilden and the beasts still share | `trooper.gd` |
| `retro_arms.py` (same tools), wear from `wear_map.py` | Paddington's revolvers, rifle and scanner; Waddle's flipper blades, harpoon and pack | `arsenal.gd` (WORN shader), `forms.gd`, shots in `rounds.gd` |

`Plush.part(parent, "name", material, position, scale)` puts a part on something. Materials named `fur`, `seam`
or `ink` are shades of the toy's own colour; `pale`, `wood`, `dark` and so on keep their colour; `steel` and `gold`
shine; `bolt` and `lamp` glow.

**Dragon has a second step.** Run `python3 models_src/dragon_finish.py` (about 15 seconds), never `build.py dragon`: it builds the
plain shapes, adds stuffing, seams and quilting, paints a fleece skin from `photos/dragon`, and slims him to about 28,000
triangles for phones. Where his parts join is set once, in `drake.gd` (`HEAD`, `WING`, `TAIL`...). To lay him beside the photos:
`Godot --path game --resolution 900x1200 res://tools/dragon_look.tscn -- /tmp/look`. Afterwards retake his menu face:
`ONLY=dragon Godot --path game -s tools/photo_booth.gd`. The fuzz standing off his skin is for computers only.

**Sheepy** is built whole by `python3 models_src/sheepy_finish.py` (no recipe file); `lambkin.gd` moves him. Beside his photos:
`res://tools/sheepy_look.tscn`; his weapons close up: `res://tools/sheepy_arms_look.tscn`; every move frame by frame: `res://tools/forms_look.tscn`.

**Enemies** are put together in `trooper.gd` from pieces sculpted in `foes.py`, `creatures.py` and `kingdoms.py`. Keep `generate_lods` on in every `foes*.glb.import`: soldiers far away use the simpler shapes. Elbows and knees are bent by the shader (`bend`); `enemy.gd` `_animate` decides how far, and how each side moves.
`python3 models_src/build_foes.py tonkinese` builds the Royalists, `build_foes.py ""` the file the other armies still share (up to 90 seconds each; `tinselnee` and `sary` work the same way; `ONLY=tiger,royal` for a few).
An army gets its own file when its new creatures are ready: list its pieces in `ARMIES`, then add it to `FILES` in `trooper.gd`. Plan: `design/enemy-plan/`.
`ROSTER` there holds every soldier by army and rank, composed by hand and dealt like cards, and `NAMED` the ones with a name. All of them share
one picture (per army) and one material, about 12,000 triangles and 6 draw calls each. Look at them: `res://tools/foe_look.tscn -- out.png tonkinese0`
(army + rank, `kinds`, or `named` for King Grumbold and his officers), every fighting pose: `res://tools/foe_pose.tscn -- out.png wilden 0 shield`, and a squad in a real level:
`SOFO_LEVEL=chapter2 SOFO_ARMY=tinselnee SOFO_LOOKSHOTS=<folder>`. Everything is made by our own scripts, nothing downloaded.

**A new toy's skin** needs these import settings, or the web build grows by 11 MB a picture: `compress/mode=4` (Basis Universal),
`rdo_quality_loss=2`, `detect_3d/compress_to=0`, and `size_limit=1024` for the bump picture.

Rules: Z is up and +Y is the front (Godot's -Z). `sin`/`cos` take radians, `rot` takes degrees. Keep `folk` pieces under
about 100 triangles and toy pieces under about 1,000. Waddle stays as a photo scan. Toys based on
other people's characters only get the plain shared parts.

Look at the result: `Godot --path game res://tools/toy_lineup.tscn -- /tmp/toys.png` (put `props` or `folk` in the
picture's name for those).

**Fine furniture (Horrd).** Six pieces in Glenwood castle come from Horrd's own CC0 library (horrd.com), not from us: tiered chandelier
(`universal-home-836`), crystal chandelier (`-838`), tufted chaise (`-578`), secretary desk (`-534`), hourglass (`-873`) and wingback (`-505`).
The originals (71 MB, 620,000 triangles) aren't kept here. Download them again from their pages, name them as in `PIECES`, and run
`Godot --headless --path game -s res://tools/make_fine.gd -- <folder>` to remake `game/models/parts/fine/`. `fine.gd` holds their one shared material;
`tools/fine_look.tscn` photographs each of them.
