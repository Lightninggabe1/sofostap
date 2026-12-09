# Model audit: Chapters 1–5

Screenshots: `screenshots/model-audit-ch1-5.jpg`. Each row is one chapter: three shoulder views, a close-up
of your toy, and a close-up of the nearest enemy. To retake them in any chapter, run
`SOFO_LEVEL=<chapter> SOFO_LOOKSHOTS=<folder>` in a window.

## What's real and what's code

| What | How it's made now | How it looks |
|---|---|---|
| **Toys** (31) | **29 are built in code** from spheres and capsules: 25 "simple", 3 rabbits, 1 teddy. Only **Sheepy and Waddle** are real scanned models. | The biggest gap. Sheepy next to the others shows it: real fleece and stitching next to smooth coloured blobs with flat painted faces. You see these all game, close up. |
| **Enemies** (Tonkinese troopers) | Parts made with the sculpt tool, plus code-built uniforms and kit | Readable, but plain: smooth shapes and flat colours, no cloth or detail. |
| **Ch1 Minnashore city** | Code boxes with glowing window squares; Quaternius trees and props | The plainest chapter: buildings are blank blocks. |
| **Ch2 Quincer** | Code walls and towers (flat sandy boxes), cone mountains; Kenney castle bits | Big flat walls with no stone, and cone mountains on the horizon. |
| **Ch3 the ship / the bay** | Code ship, Kenney castle kit on the shore, cone mountains | The deck is fine. The far shore and mountains look like a toy set. |
| **Ch4 Glenwood** | Code walls and palace facade, Quaternius props | Flat pink-sand walls with slits; the facade is better. |
| **Ch5 Tonkinese palace** | Mostly code boxes, now with real CC0 materials, plus Quaternius and Kenney props | The best of the five after the materials pass. Rooms still read as boxes with furniture. |

In code (lines that build a shape vs. lines that place a model): Ch1 152 vs 48, Ch2 101 vs 23, Ch3 75 vs 46,
Ch4 55 vs 42, Ch5 about 1,300 vs 300. Chapters 1–4 also never got the real materials Chapter 5 has.

## The ways to fix it, best value first

1. **Toys, by 3D-scanning the real ones.** The toys are real plush toys, so the most realistic models come from
   scanning them with an iPhone. Apple's free **Reality Composer** app has **Object Capture**: you walk round the
   toy, about 60–100 photos, and get a textured model. I convert it, slim it for phones, rig it the way Sheepy
   is rigged, and give it the fabric and fur pass.
   - This is better than TRELLIS, which melted Hedwig and made Sheepy lumpy, because it uses real photos from
     every side.
   - About 1–2 MB per toy on the web build.
2. **Toys and enemies in Blender** (design/blender-strategy.md), for anything that can't be scanned: enemies,
   toys you don't own, cars, statues. Needs **Blender installed** (free, blender.org); it still isn't on this Mac.
3. **Chapters 1–4 get Chapter 5's real materials.** No new downloads: the texture library is already in the game.
   Stone that looks like stone on the Quincer and Glenwood walls, brick and concrete on the city, wet cobbles.
   The cheapest big win for the scenery.
4. **Real horizons.** Swap the cone mountains (Ch2–4) for proper terrain: a heightmap with rock and grass
   materials, plus a hazy far range drawn as one textured strip. Cheap on phones.
5. **The city's buildings (Ch1).** Real facades: Kenney's CC0 city kits or Quaternius's modular buildings, with
   window textures instead of glowing squares.
6. **Detail props where you stand.** Replace the code boxes you see most (crates, stalls, barrels, counters) with
   pack models we already have.

**Budget:** the web build is 86 MB of about 100. Scanned toys at about 1.5 MB each for all 29 would add about
45 MB. So scanned toys need their textures at 1K on desktop and 512 px on web, the same split the materials use.
That brings them to about 15 MB.
