# Chapter 5: tighter rooms, filled spaces, real materials

Your answers:
- **Tighter:** split the big rooms; the outer walls stay where they are.
- **Scope:** Chapter 5 first, then roll the same approach out to Chapters 1–4.
- **Blender:** use the packs now and add Blender-made pieces once Blender is installed.
- **Download:** up to about 100 MB (it is 66 MB now).

The rules from the earlier room plans still hold:
- every space is designed for its purpose;
- props stand in purposeful groups against walls and furniture;
- doors, routes and the ◆ gameplay spots stay clear;
- NPCs never walk through furniture.

---

## Part 1: Tighter rooms

**Rule:** no room is wider than about 20 m, except the ballroom, the gallery's carpet axis and the courtyard.
Big rooms are split by real walls with doors, mouldings and door signs, using the same wall/clad helpers as now.
Every new wall keeps a door on the guard lines (z 40, z 70, x -170, x -130) and on the courtyard and hall doors,
so the patrols walk through doorways, not walls.

### Study wing (9 rooms → 20)

| Room now (size) | Splits into |
|---|---|
| King's Study (50 × 26) | **Study** (35 × 26: the desk ◆, the fire, the flags) · **Secretary's office** (15 × 26, door on z 40) |
| Library (50 × 40) | **Reading room** (tables, green lamps) · **Map room** (plan chests, globe) · **Stacks** (shelving aisles, ladder) |
| Council Chamber (50 × 34) | **Council chamber** (the long table) · **Ministers' anteroom** (waiting chairs, coat stand) |
| Queen's Salon (45 × 42) | **Salon** (fireplace, sofas) · **Music room** (the piano, music stands, harp) · **Card room** (two card tables) |
| Billiard Room (45 × 42) | **Billiard room** (2 tables) · **Smoking room** (club chairs, humidor, bar) · **Gun room** (glass cases, trophies) |
| Garden Room (35 × 42) | **Orangery** (the orange trees) · **Flower room** (sink, vases, buckets of cut flowers) |
| Archive (30 × 42) | **Archive stacks** · **Clerk's office** (desk, filing, ledgers) |
| Treasury (25 × 42) | **Treasury cage** · **Counting house** (scales, coin trays, ledger desk) |
| Portrait Corridor | Stays one corridor, but gains **alcoves** every 15 m (a bust, a bench, a console with a vase) |

### East wing (staff)
It already has 12 rooms. The kitchen (about 40 m) and the canteen (about 30 m) are still too big:
- the kitchen gets a **scullery** (sinks and dish racks);
- the canteen gets a **staff sitting room** (sofas, TV, kettle corner).

### North gallery
Each of the 4 bays keeps its centrepiece on the carpet axis, but its north and south sides become
**cabinet rooms** of about 14 × 14 m, with doors onto the bay:
- Sculpture Hall: plaster casts room, sculptor's workroom;
- Gallery of Kings: print room, robing room;
- Hall of Maps: surveyor's room, globe room;
- Hall of Gifts: porcelain cabinet, armoury of presentation swords.

From the roof this reads as a real gallery plan: a spine with rooms off it.

### Hourglass Hall
The duel needs the open floor, so the middle stays open. The edges tighten:
- side **aisles** behind the columns;
- four **corner salons**: seating, a sideboard, palms;
- a **musicians' gallery** behind the orchestra;
- the throne dais gets a **retiring room** behind it.

### Outside
- **Courtyard:** the parterres already make garden rooms. The four corners become a gardener's potting yard,
  a rose arbour, a tea lawn and a service corner by the powder lift.
- **Bailey:** low walls and fences divide it into yards: a carters' yard, a smithy yard, a stable yard and a
  market square. The training ground keeps its open drill square.
- **Sentry tower:** the lobby and the server room each get a small back room (a locker room, a UPS/battery room).

## Part 2: Fill every space (5–10 props per room or corner)

There will be about 90 rooms and corners, so about 600 props. To keep them purposeful and the code short, they
come in **kits**: a furniture group placed as one, for example:
- a **reading nook**: armchair, side table, lamp, book stack, rug, footstool;
- a **writing desk**: desk, chair, lamp, inkwell, papers, waste bin;
- a **sideboard**: sideboard, vases, candlesticks, a painting above;
- a **wash corner**: sink, mirror, towel rail, bucket;
- a **storage wall**: shelves, crates, sacks, barrels;
- a **sitting group**: sofa, two chairs, coffee table, rug, plant.

Each room calls 1–3 kits at hand-chosen spots, plus 1–3 one-off props that tell its story
(the gun room's trophy, the flower room's buckets). Kits rotate their contents, so no two look the same.

**Sources:**
- **Quaternius Fantasy Props** (already downloaded), about 25 more models:
  - chandelier, triple candlestick, wall lantern, book stand;
  - book groups, scrolls, potions and bottles;
  - shelf arch, nightstand, twin beds, peg rack, workbench with drawers;
  - chalice, cutlery, metal crate, metal bucket, rope, chain, keys, cage, pouch.
- **Kenney Furniture Kit** (already downloaded), about 30 more:
  - bathroom pieces, double/single/bunk beds;
  - upper kitchen cabinets, toaster, blender;
  - washer and dryer, ceiling fan;
  - table/floor/wall lamps, rugs, pillows;
  - design sofas, a vintage TV, coat racks.
- **Medieval Village kit** (already downloaded): pillars, stairs, wall trims and the like, for the bailey's yards.
- **Blender** (later): pieces the packs don't have, such as a grand piano, a harp, billiard tables, a palace
  chandelier, statues and busts. Until then, the current hand-built versions stay.

All of them go through the existing `tools/merge_props.py` pipeline, so they batch cheaply.

## Part 3: Real materials

All the textures are free CC0 sets from **ambientCG** and **Poly Haven**:
- each set has colour, normal and roughness;
- I pick each set by its preview, so it fits the stylised look (no grungy photo-scan);
- each set is cut down to **1K for desktop** and **512 px for phones and web**;
- the web build leaves out the 1K folder.

Estimated growth: about **+25 MB** on web, so about 90 MB in all.

| Surface | Texture set (one each) | Where |
|---|---|---|
| Polished marble tiles | white/grey marble | Hall, gallery, portrait corridor |
| Herringbone parquet | oak parquet | Study wing |
| Worn oak planks | wood floor | Staff rooms, quarters, canteen |
| Ceramic floor tiles | tiles | Kitchen, scullery, laundry |
| Polished concrete / vinyl | concrete | Sentry tower, cellars |
| Painted plaster | plaster | Interior walls (tinted per room) |
| Oak panelling | wood panels | Study wing dado, the general's office |
| Limestone ashlar | stone blocks | Palace exterior |
| Rough stone | rubble wall | Bailey walls, cellars, towers |
| **Wet cobblestones** | cobbles + puddle mask | Bailey roads and the gate road: puddles shine in the moonlight and lamplight |
| Gravel | gravel | Garden paths |
| Lawn | grass | Lawns and parterres |
| Roof tiles / slate | roofing | Roofs |
| Red velvet carpet | carpet/fabric | Runners and rugs |
| Brushed steel | metal | Kitchen, server racks |
| **Plush / fleece** | fabric pile | Sheepy, Snowy and the fluffy toys |
| **Minky / felt** | fabric weave | The short-pile toys, felt details |
| **Knit** | knit | Knitted toys and accessories |

**How it's shaded:**
- **One surface shader** for the palace: colour × the room's existing tint (so the palette you've approved
  stays), a normal map, roughness, and texture coordinates taken from the world, so big walls and floors don't
  stretch.
- **Wet roads:** outdoor ground gets a puddle mask, so patches go dark, smooth and reflective and catch the
  moon, the lamps and the warm windows.
- **Props:** the Quaternius models keep their colours but get a fine grain by type: wood grain on wood, brushed
  lines on metal, weave on cloth.
- **Toys:** each toy keeps its own texture and gains:
  - the fabric's normal detail;
  - a soft **sheen** at the edges, which is what makes plush look like plush;
  - a matte finish.
  Sheepy's fleece also gets a light **shell fur** on desktop (a few layers of fuzz); phones skip it.
- **Phones** keep colour + roughness and skip the normal maps, as they do now, so the frame rate holds.

## Order of work (test once at the end)

1. Download and prepare the texture sets (a script that resizes, packs and writes the 1K/512 folders).
2. Build the material library and the surface shader; swap the floors, walls, roofs and ground in Chapter 5;
   wet roads.
3. Add the toy fabric shader (sheen, fabric normal, shell fur on desktop).
4. Import the extra Quaternius and Kenney models; write the furniture kits.
5. Split the rooms: study wing, then the east wing extras, the gallery cabinets, the hall edges, and the bailey
   yards.
6. Fill every room and corner with kits and story props.
7. Full test, solid audit, screenshot tour (before/after), a phone-cost check, web export, push.

**Not in this pass:**
- the Blender pieces (they wait for Blender);
- Chapters 1–4 (the next pass, using the same library and kits).
