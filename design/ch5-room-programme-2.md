# Chapter 5 palace: room programme, part 2 (the next rooms)

This follows [ch5-room-programme.md](ch5-room-programme.md) and uses the same rules:
- moonlit night, warm windows, toy-scale realism;
- rooms laid out by purpose, with hand-placed furniture groups and routes kept clear;
- every gameplay spot stays where it is (marked ◆ on the plans).

Plans: [plans/ch5-west-wing.svg](plans/ch5-west-wing.svg), [plans/ch5-gallery.svg](plans/ch5-gallery.svg),
[plans/ch5-courtyard.svg](plans/ch5-courtyard.svg).

## 1. The study wing (west wing), 140 × 100 m

**The problem now:** it is one room. Bookcases stand in rows in the open, and there are three identical "nooks"
(rug, two armchairs, a couch). Four statues are surrounded by random clusters of guests. The treasury is 10 gold chests scattered
at random, with 40 loose coins on the floor.

**The idea:** this is the King's private side, the mirror of the staff wing. It is warm and grand, with dark wood,
green-shaded lamps and fires lit. A wide **Portrait Corridor** runs in from the hall door. The rooms open off it, and the
two rows of rooms are also joined by an **enfilade**: doors lined up so that you can see through the whole row, as in a real
baroque palace. The patrolling guards already walk exactly those lines, so they now walk through doorways instead of
through furniture.

| Room | Size | What it's for tonight | Focal point | Who's there |
|---|---|---|---|---|
| Portrait Corridor | 90 × 16 m | The way in from the hall | The study door at the far end, with its guard ◆ | The study guard; guests looking at portraits |
| **The King's Study** | 50 × 26 m | His private office | **The steward's desk with the ledger ◆**, and the King's desk under the flags | A secretary; the steward |
| Royal Library | 50 × 40 m | Books and reading | Wall-to-wall bookcases 6 m high, with a rolling ladder | A scholar; two guests reading; the library guard ◆ |
| Council Chamber | 50 × 34 m | The privy council's room | The long table for 16 under a chandelier | Two ministers poring over papers |
| Queen's Salon | 45 × 42 m | Where the ladies retire from the ball | The fireplace and a grand piano | A pianist, guests at cards, listeners |
| Billiard Room | 45 × 42 m | Where the gentlemen retire | Two billiard tables under low lamps | Players and onlookers; a footman at the bar |
| Garden Room (orangery) | 35 × 42 m | The way out to the garden ◆ | Potted orange trees round a little fountain | Guests in wicker chairs |
| Royal Archive | 30 × 42 m | Records of the realm | Rows of tall shelving | An archivist |
| Treasury | 25 × 42 m | The gold, behind bars | Chests behind a steel cage, a counting table | A treasury clerk; the treasury guard |

**Gameplay spots that stay put:**
- the steward's DESK (-186, 40) and the ledger on the desk at (-186, 37);
- the study guard at the study door (-150, 40), who walks out along z 40 to the hall, so the whole z 40 line stays clear;
- the patrol guard on (-160, 70) → (-80, 70), which becomes the south enfilade;
- the guard on (-170, 20) → (-170, 65), which runs through the library, the study and the council chamber via doors at x -170;
- the garden door (x -130, on the south side);
- the hall door (z 40, on the east side).

**Moves:** the alarm-guard spot (-150, 50) is inside the new study wall, so it moves to (-140, 44) in the corridor.
The chests, the coin stack and the bookcase row now placed by `chapter5.gd` are removed, because the new rooms place their own.

## 2. The north gallery, 280 × 66 m

**The problem now:** two rows of identical plinths every 24 m, with random guest clusters and a scatter of plants and benches.
Players only ever see this room **from above, through the glass roof**, or on a camera feed. So it has to read well
as a **floor plan seen from the sky**.

**The idea:** four bays along one carpet axis, split by **arched screens** (pairs of columns), and each bay with one
centrepiece you can read from the roof:

| Bay | x | Centrepiece (seen from the roof) | Along the walls |
|---|---|---|---|
| Sculpture Hall | -200 → -130 | A ring of eight statues round a round marble inlay | Busts in wall niches |
| Gallery of Kings | -130 → -60 | A star mosaic in the floor | Full-length portraits of the kings, with benches facing them |
| Hall of Maps | -60 → 10 | **A great table model of the palace under glass** | Map tapestries; globes in the corners |
| Hall of Gifts | 10 → 80 | Gifts from foreign courts on velvet plinths, in a square | Display cabinets |

There are fewer guests than now, in pairs along the carpet and stopping at the centrepieces.
The camera feed at (-70, 3.2, -62) gets a real subject: the mosaic and the portraits.

## 3. The courtyard garden, 200 × 154 m

**The problem now:** the parterres and the fountain are fine. But the guests are random walkers and clusters, the 50
birds are scattered at random, and nothing gives the garden an edge or a reason to stop.

**The idea:** a formal French garden seen from the hall's steps:
- **The avenue** stays as it is (the killers' route runs along x 0), lined with clipped topiary cones and the lamp posts.
- **A rond-point at the fountain** (0, 180), with benches round it facing the water.
- **The cross axis** at z 180 runs to two pavilions: a **bandstand** (west, -60, 180), where the musicians move to
  from their random corners, and a **refreshment pavilion** (east, 60, 180) with waiters.
- **The parterres** keep their hedges and gain gravel paths round them, with benches set into the hedge gaps facing the beds.
- **A gravel walk** runs inside each colonnade. Lanterns hang between the columns (they already do).
- **The powder lift** (90, 130) stays in its service corner, screened by a hedge with a gap, and kept 6 m clear.
- **The guard by the route intel** ◆ (34, 150) gets a sentry box.
- The birds sit only on the lawns and the hedge tops, and the flocks fly over.
