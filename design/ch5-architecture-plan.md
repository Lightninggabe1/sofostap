# Chapter 5 palace — the architect's plan

Goal: every room in the Tonkinese palace looks *designed*, not filled. Every object is there
for a reason, every NPC is there for a reason, and nobody walks through a table.

## 1. Mood sheet (agreed 2026-12-06)

| | |
|---|---|
| Scene | Chapter 5, the present-day Tonkinese palace on the night of the ball |
| Time & light | Moonlit night. Cool blue moonlight outside, warm windows and lamps inside |
| Style | Toy-scale realism: real materials and real light, seen at soft-toy size |
| Character | Three vocabularies, by area (below) |

### The three zones

| Zone | Rooms | Feeling | Materials | Light |
|---|---|---|---|---|
| **Grand** (public, ceremonial) | Gate, forecourt, ballroom, state rooms, grand stair, gardens | Built to impress. Symmetry, long axes, one focal point per room | Pale marble, gold trim, deep red carpet, dark polished wood, mirrors | Warm chandeliers and sconces (2700 K), candle-gold glints, moonlight through tall windows |
| **Cosy** (staff, present-day) | East wing: modern kitchen, servery, staff canteen, changing room, quarters, offices, laundry | Busy and lived-in, but modern. Arranged around work | Stainless steel, white tiles, laminate, lockers, soft furnishings in the staff rooms | Warm pendant lamps in the staff rooms, bright task light in the kitchen, the induction range's glow |
| **Cold** (security) | Sentry tower, camera room, armoury, guard posts, gatehouse office | Sleek, tense, efficient | Glass, brushed steel, black panels, concrete | Cool white strips, blue screen glow, red standby LEDs |

The contrast between zones is the point: walking from the warm ballroom through a service
door into the cold camera room should feel like crossing a border.

## 2. What is wrong now (from the code)

- **Furniture is rolled, not placed.** `palace_fill.gd` `_area()` fills each themed rectangle
  on a jittered grid: random offsets, random wall items, and **random rotation**
  (`rng.randf() * TAU`) for floor items. That's why tables face every direction and rooms read
  as mess.
- **Walls are plain boxes.** There's no plinth, no panelling, no cornice, no door or window
  surrounds, and the ceilings and floors are flat.
- **Ambient folk ignore furniture.** The crowd in `palace_life.gd` is GPU-animated with no
  collision, so WANDER and STROLL folk drift straight through tables and walls. Only ROUTE
  walkers use the A* grid (`palace_fill.gd` `_nav`/`_route`).
- **Enemies don't pathfind.** `enemy.gd` steers straight at its target and pops up over
  whatever is in the way. That's the "jumping over tables" you saw.
- **Floors aren't checked.** Nothing tests that every NPC's feet are on a real floor, which
  is how some end up sinking through.

## 3. How a master architect would do it (the method)

1. **Room programme first.** List every room: what it's for, who uses it tonight, what they
   are doing, and where its focal point is (a throne, a hearth, a wall of monitors).
2. **Plan before you build.** For each room I draw a top-down floor plan (an image you
   approve) showing the walls, doors, main axis, walkways and furniture groups. Walkways come
   first and furniture fits around them, not the other way round.
3. **Architecture before furniture.** The building itself carries the look:
   - Grand: plinth, wainscot panels, pilasters, a deep cornice, coffered ceilings, inlaid
     marble floors, arched door surrounds, tall windows with deep reveals
   - Cosy: beams, tiled splashbacks, brick arches, flagstone floors, shelves built into walls
   - Cold: flush panels, recessed light strips, glass partitions, raised floor tiles,
     cable trays
4. **Furniture comes in vignettes, not items.** A vignette is a hand-made group that tells a
   small story: a dining table with its chairs pulled in and one pushed back, a guard desk
   with three monitors and a cold mug, a kitchen line with a pot on the boil and a chopping
   board mid-job. Vignettes sit on the room's axes, square to the walls. Only loose things
   (cups, books, a dropped napkin) get small, natural jitter.
5. **Every light has a source.** A lamp, a window, a screen, the stove. No light comes from
   nowhere, and every fixture you can see actually lights the room.
6. **Every NPC has a job and a place.** A guest sits *in* a chair at the table, a cook stands
   *at* the stove, a guard walks a *drawn* patrol line. Nobody wanders aimlessly in a
   furnished room.

## 4. The build steps

1. **Room programme.** I write the list of every Ch5 room (purpose, zone, focal point, who's
   there, what they do) for you to check.
2. **Floor plans.** I make a top-down plan image per room, starting with three showcase rooms,
   one per zone: the **ballroom** (grand), the **kitchen** (cosy) and the **camera room**
   (cold). You approve them before I build.
3. **An architecture kit.** Reusable pieces per zone (panelled wall, pilaster, cornice, door
   surround, window bay, coffered ceiling, floor inlay, light strip, glass partition), built
   from the CC0 packs or in Blender, with proper PBR materials.
4. **A vignette library.** Around 30 hand-authored furniture groups, each with its NPC
   "stations" built in (seat points, counter points, desk points), so NPCs know where to sit
   or stand.
5. **Rooms as data, not dice.** A layout file per room lists each vignette with an exact
   position and rotation. This replaces the random grid in `palace_fill.gd`. The old filler is
   kept only for loose natural things outdoors (shrubs, leaves), and even those follow the
   garden plan's beds and paths.
6. **Practical lighting.** Each vignette's lamp or screen is a real light. Window glow comes
   from the rooms behind it, and there's moonlight outside.
7. **NPCs that respect the room.**
   - Build each floor's walk grid from the real colliders, with body-width clearance
     (extending the existing `_nav` A* grid)
   - Ambient folk only *sit* or *work* at stations, or *walk* along A* routes. No free
     WANDER or STROLL in furnished rooms
   - Snap feet to the floor with a raycast, so nobody floats or sinks
   - Enemies chase along the A* grid and around furniture. No hopping over tables (they can
     still vault where the design says, such as a low wall)
   - Guards patrol along drawn routes
8. **Automatic checks** (run headless, see the test memory):
   - Props overlapping props or walls
   - Props floating above or sunk into floors
   - NPC routes crossing a collider
   - Any NPC whose feet aren't on a floor
   - A walkway narrower than one toy
9. **Review shots.** For each room: a top-down plan view, one eye-level shot and one shot from
   the game camera. You approve each room before we move on.
10. **Roll out** room by room across the rest of the palace, then go back to the
   renderer and lighting upgrades (Forward+, ambient occlusion, volumetric moonlight) from
   the earlier step list.

## 5. What "done" looks like for a room

- You could describe what happens in it from a screenshot alone
- Furniture lines up with walls and axes; every walkway is clear
- Every visible lamp, window or screen gives off light
- All NPCs are sitting, working or walking a route, with nobody inside furniture or under
  the floor
- All automatic checks pass
