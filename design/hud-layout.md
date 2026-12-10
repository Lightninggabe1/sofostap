# Touch HUD layout: iPhone 12 Pro Max, icon set B

Design canvas (layout + the four icon sets that were offered): https://claude.ai/artifact/3e4NMJrEJRV9u9K6xHi77C
Chosen: **B · Embroidered Patch**.

## Screen

The iPhone 12 Pro Max is 926 × 428 pt held sideways. iOS keeps 47 pt on each side (the notch can be on either side) and 21 pt at the bottom (the home bar). Nothing is placed closer than 8 pt to that, so everything sits at least 55 pt in from each side and 29 pt up from the bottom.

`hud.gd` places the layout in points. `pk = viewport height / 428` turns points into pixels, so the same layout works on any screen.

## Where everything goes (points, on a 926 × 428 screen)

| Element | Where | Size |
|---|---|---|
| Squad cards (tap to switch) | top-left, from x 59, y 14 | |
| Objective, hint, radio card | top centre, stacked | |
| Gear wheel button | x 783, y 12 | 40 pt square |
| MENU | x 831, y 12 | 40 pt square |
| Minimap | centre (835, 96) | radius 36 |
| Hit counter | right-aligned at x 782, y ~106 | |
| Move stick | centre (152, 318) | reach 58 |
| LIGHT | centre (806, 343), i.e. 120 pt in from the right and 85 pt up | radius 38 |
| HEAVY | LIGHT + (−100, 0) | 25 |
| MOVE (U, ability 1) | LIGHT + (−83, −56) | 25 |
| POWER (I, ability 2) | LIGHT + (−37, −93) | 25 |
| DODGE | LIGHT + (21, −98) | 25 |
| ULTIMATE (O) | LIGHT + (−160, −58) | 30 |
| BLOCK | LIGHT + (−72, −154) | 25 |
| JUMP (parkour levels only) | LIGHT + (30, −167) | 23 |
| TAKEDOWN / hold-to-use | LIGHT + (−156, 17) | 24 |
| POUNCE (when ready) | LIGHT + (−160, −140) | 24 |

On parkour levels JUMP and DODGE swap places, and JUMP grows to 27. The S / M / L button-size option scales the whole cluster around LIGHT.

A touch goes to the nearest button it reaches (within 1.22× that button's radius), so the close ring never steals a press.

## Look (set B)

- Every button is a rounded-square patch (corner radius 0.62 × the half-size): dark felt, a 3 pt border in the move's colour, running stitches inside, and an outline glyph from `game/ui/icons/`. The drawing code is in `scripts/ui_patch.gd`.
- Colours: LIGHT pink, HEAVY red, MOVE orange, POWER purple, DODGE teal, BLOCK blue, ULTIMATE gold, JUMP green. MOVE, POWER and ULTIMATE use the same colours as the gear wheel's U / I / O slots.
- Buttons show icons only, with no text. Ability names stay in the gear wheel.
- **Meters follow the patch's shape.** Cooldowns and the ultimate shade the part that isn't ready yet, starting at the top centre and going clockwise. The ultimate also draws its charge in gold along the border, with a small % tag under it. Until it is full the whole patch is dimmed.

## Test

`SOFO_TOUCHTEST=1 Godot --headless --path game` sets the window to 926 × 428 pt proportions and checks two things, both with and without parkour: that every button is inside the safe area, and that no two buttons are closer than 6 pt. Add `SOFO_TOUCHSHOT=<file.png>` (with a window) to save a picture of the HUD.
