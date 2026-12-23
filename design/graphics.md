# Graphics without Blender

Built 2026-12-23. Everything here is code and textures we drew ourselves; toys, enemies and buildings keep their models until Blender. **[proposal]** marks Claude's choices.

| What you see | How | Where |
|---|---|---|
| Real grass that bends in the wind and under toys | One batch of blades follows the camera. A map read from the finished level says where grass grows, so none comes up through a path or a floor | `nature.gd`, the lawn |
| Wheat you wade through, clipped hedges, streams with foam | `wheat_mat`, `hedge`, `stream` | `nature.gd` |
| Sun shadows on phones | The shadows are drawn from above into one picture, now and then; the ground and the grass read it. A normal shadow map would draw everything again every frame | `nature.gd`, the shade |
| Soft shadows under toys and enemies, moving shadows for townsfolk | One batch of soft spots; the crowd pressed flat along the sun | `nature.gd` blobs, `palace_life.gd` `folk_shade_code` |
| Dark feet where walls meet the ground | The same map | `perf.gd` `SURFACE_CODE` |
| Hills round Glenwood **[proposal]** | `_horizon()` | `roam.gd` |
| Rounder light on toys outdoors in free roam | A weak sky light from the side away from the sun | `daylight.gd` |

A level turns it on with `nature_start(sun)` before it merges its areas and `nature_grow(area, roots)` after.
On in: Glenwood, Quincer, Balaria, Chapters 2, 4, 6 and 7. Computers keep their real shadow maps.

## Two rules for phones
- **Colours in shaders.** The phone renderer works in screen colours, the computer one in light. Don't write
  `pow(COLOR.rgb, vec3(2.2))` alone: wrap it in `#if CURRENT_RENDERER == RENDERER_COMPATIBILITY`. Until 2026-12-23 it wasn't,
  so townsfolk and props were far too dark on every phone.
- **Look at the phone renderer**, not the computer one: `--rendering-driver opengl3 --rendering-method gl_compatibility` with `SOFO_LITE=1`.
  Any texture on a big surface needs mipmaps on (its `.import` file), or it shimmers.

The leaf and wheat textures come from `game/tools/make_nature_tex.py`.
