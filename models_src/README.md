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

`Plush.part(parent, "name", material, position, scale)` puts a part on something. Materials named `fur`, `seam`
or `ink` are shades of the toy's own colour; `pale`, `wood`, `dark` and so on keep their colour; `steel` and `gold`
shine; `bolt` and `lamp` glow.

**Dragon has a second step.** Run `python3 models_src/dragon_finish.py` (about 15 seconds), never `build.py dragon`: it builds the
plain shapes, adds stuffing, seams and quilting, paints a fleece skin from `photos/dragon`, and slims him to about 28,000
triangles for phones. Where his parts join is set once, in `drake.gd` (`HEAD`, `WING`, `TAIL`...). To lay him beside the photos:
`Godot --path game --resolution 900x1200 res://tools/dragon_look.tscn -- /tmp/look`. Afterwards retake his menu face:
`ONLY=dragon Godot --path game -s tools/photo_booth.gd`. The fuzz standing off his skin is for computers only.

Rules: Z is up and +Y is the front (Godot's -Z). `sin`/`cos` take radians, `rot` takes degrees. Keep `folk` pieces under
about 100 triangles and toy pieces under about 1,000. Sheepy and Waddle stay as photo scans. Toys based on
other people's characters only get the plain shared parts.

Look at the result: `Godot --path game res://tools/toy_lineup.tscn -- /tmp/toys.png` (put `props` or `folk` in the
picture's name for those).
