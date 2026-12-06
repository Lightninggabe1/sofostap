"""Chapter 5 floor plans, part 2: the study wing, the north gallery, the courtyard garden.

Run:  python3 design/plans/make_plans2.py   (uses the Plan class from make_plans.py)
World metres: x east (right), z south (down the page).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_plans import Plan, ZONE, INK, NPC  # noqa: E402

WOOD = ("#c9a77c", "#6b4524")
DARK = ("#6b4a2e", "#3a2414")
GREEN = ("#7fae7a", "#2f5e2c")
WALK = "#2f9e5b"


def vtext(p, x, z, t, size=9, fill="#3b2a18"):
    p.add(f'<text x="{p.X(x):.1f}" y="{p.Z(z):.1f}" font-size="{size}" fill="{fill}" text-anchor="middle" dominant-baseline="middle" '
          f'transform="rotate(-90 {p.X(x):.1f} {p.Z(z):.1f})">{t}</text>')


# =====================================================================================
def west_wing():
    p = Plan("The study wing (west wing)", "Grand zone, the King's private side · floor 0 · 140 × 100 m split into 9 rooms off the Portrait Corridor",
             -204, -56, -14, 94, 6.2)
    rooms = [
        (-200, -150, -10, 30, "grand", "ROYAL LIBRARY"),
        (-200, -150, 30, 56, "grand", "THE KING'S STUDY"),
        (-200, -150, 56, 90, "grand", "COUNCIL CHAMBER"),
        (-150, -105, -10, 32, "cosy", "QUEEN'S SALON"),
        (-105, -60, -10, 32, "cosy", "BILLIARD ROOM"),
        (-150, -60, 32, 48, "corr", ""),
        (-150, -115, 48, 90, "out", "GARDEN ROOM"),
        (-115, -85, 48, 90, "cosy", "ROYAL ARCHIVE"),
        (-85, -60, 48, 90, "cold", "TREASURY"),
    ]
    for x0, x1, z0, z1, zn, _ in rooms:
        p.rect(x0, z0, x1, z1, ZONE[zn], "none")
    p.text(-112, 40, "THE PORTRAIT CORRIDOR", 12, "#6a645c", "bold")
    # carpet runner down the corridor
    p.rect(-148, 38, -60, 42, "#8c2a33", "none", op=0.35)

    # ---- the King's study
    p.furn(-197.5, 40.5, -194.5, 45.5, *DARK, "")
    vtext(p, -196, 43, "KING'S DESK", 8, "#f3e6c8")
    p.rect(-199.8, 39, -199.2, 47, "#c0392b", "#7a1e14", 0.6)
    p.text(-197.6, 49, "flags", 8, "#7a1e14", italic=True)
    p.furn(-188, 35.9, -184, 38.1, *WOOD, "steward", 7.5)
    for x in (-198, -192, -186, -180):
        p.furn(x, 30.4, x + 5, 31.6, *DARK)
    for x in (-164, -158):
        p.furn(x, 30.4, x + 5, 31.6, *DARK)
    p.text(-186, 33.2, "bookcases", 8, "#6a4a1a", italic=True)
    p.furn(-190, 55, -182, 55.8, "#b0a090", "#5a4a3a", "")
    p.text(-186, 53.6, "fireplace", 8, "#5a3a1a", italic=True)
    p.furn(-189, 48, -183, 49.4, "#6e3b4e", "#3a1e28")  # sofa facing the fire
    p.rect(-192.2, 49.6, -190.6, 51.6, "#6e3b4e", "#3a1e28", 0.6)
    p.rect(-181.4, 49.6, -179.8, 51.6, "#6e3b4e", "#3a1e28", 0.6)
    p.circle(-158, 50, 1.2, "#7fb3d5", "#2a5a7a", 1)
    p.text(-158, 52.6, "globe", 8, "#2a5a7a", italic=True)
    p.npc(-186, 34.8, "O"); p.npc(-194, 43, "O")
    p.light(-186, 37); p.light(-193, 43); p.light(-186, 52, big=True)
    # ---- the library
    for z in (-3.0, 3.0, 9.0, 15.0):
        p.furn(-198, z - 0.6, -178, z + 0.6, *DARK)
    for z in (-9.6,):
        p.furn(-198, z, -152, z + 1.0, *DARK)
    p.furn(-199.6, -9, -198.6, 28, *DARK)
    p.text(-188, 21.5, "stacks: 6 m high, rolling ladder", 8, "#6a4a1a", italic=True)
    for z in (2.0, 12.0):
        p.furn(-164, z - 1.3, -154, z + 1.3, *WOOD)
        for x in (-162, -159, -156):
            p.light(x, z, True)
    p.npc(-160, 0.2, "G"); p.npc(-157, 13.8, "G"); p.npc(-190, 6, "O")
    p.furn(-156, 22, -152, 27, "#6e3b4e", "#3a1e28", "nook", 7)
    # ---- the council chamber
    p.furn(-190, 71, -162, 75, *DARK, "THE COUNCIL TABLE · 16", 8.5)
    for x in range(-188, -162, 4):
        p.rect(x - 0.4, 69.4, x + 0.4, 70.2, "#b9824f", "#6b4524", 0.5)
        p.rect(x - 0.4, 75.8, x + 0.4, 76.6, "#b9824f", "#6b4524", 0.5)
    p.rect(-192.6, 72.4, -191.4, 73.6, "#c49000", "#7a5200", 0.6)
    p.npc(-176, 69.8, "O"); p.npc(-172, 76.2, "O")
    p.light(-176, 73, big=True)
    p.rect(-199.8, 62, -199.2, 84, "#d6c79e", "#6b4524", 0.6)
    vtext(p, -198, 73, "map wall", 8)
    p.furn(-160, 86, -152, 89.2, *WOOD, "sideboard", 7)
    # ---- queen's salon
    p.furn(-132, -9.6, -124, -8.8, "#b0a090", "#5a4a3a")
    p.text(-128, -7.6, "fireplace", 8, "#5a3a1a", italic=True)
    p.rect(-133, -3, -123, 5, "#8c2a33", "none", op=0.3)
    p.furn(-131, 3.6, -125, 5, "#6e3b4e", "#3a1e28")
    p.furn(-133, -2, -131.6, 3, "#6e3b4e", "#3a1e28"); p.furn(-124.4, -2, -123, 3, "#6e3b4e", "#3a1e28")
    p.npc(-128, 4.3, "G"); p.npc(-132.3, 0, "G"); p.npc(-123.7, 1, "G")
    p.add(f'<path d="M{p.X(-116):.1f},{p.Z(-6):.1f} l{6*p.s:.1f},0 l0,{3*p.s:.1f} q{-1*p.s:.1f},{3*p.s:.1f} {-6*p.s:.1f},{2*p.s:.1f} Z" fill="#2b2a28" stroke="#000"/>')
    p.text(-113, -0.4, "grand piano", 8, "#3b2a18", italic=True)
    p.npc(-117, -6.2, "M")
    for c in ((-142, 10), (-142, 22)):
        p.chairs_round(c[0], c[1], 1.4, 4, "G")
    p.light(-128, 0, big=True)
    # ---- billiard room
    for x in (-95, -78):
        p.furn(x - 2.6, 4, x + 2.6, 11, "#2e7d32", "#1b4d1e")
        p.light(x, 7.5)
    p.npc(-95, 2.6, "G"); p.npc(-78, 12.4, "G"); p.npc(-92, 13.5, "G")
    p.furn(-80, -9.6, -64, -8.4, *DARK, "bar", 7.5)
    p.npc(-72, -7.2, "W")
    p.rect(-104.8, 0, -104.2, 14, "#a38a6a", "#5a4a3a", 0.6)
    vtext(p, -103.2, 7, "cue rack", 8)
    p.rect(-74, 18, -64, 28, "#8c2a33", "none", op=0.3)
    for (x, z) in ((-72, 20), (-66, 20), (-72, 26), (-66, 26)):
        p.rect(x - 1, z - 1, x + 1, z + 1, "#6e3b4e", "#3a1e28", 0.6)
    p.circle(-69, 23, 1.0, "#c9a77c", "#6b4524")
    p.npc(-72, 20, "G"); p.npc(-66, 26, "G")
    # ---- garden room
    # two crossing paths (the garden route and the enfilade) cut it into four beds of orange trees
    for (x, z) in ((-140, 59), (-121, 59), (-140, 81), (-121, 81)):
        p.rect(x - 5, z - 6, x + 5, z + 6, "#cfe0c4", "#8fb07f", 0.8)
        for dx, dz in ((-2.5, -3), (2.5, -3), (-2.5, 3), (2.5, 3)):
            p.circle(x + dx, z + dz, 1.1, "#e9a23b", "#2f5e2c", 1.2)
    for c in ((-145, 70), (-119, 70)):
        pass
    for c in ((-141, 66.2), (-121, 73.8)):
        p.chairs_round(c[0], c[1] + (0 if c[1] < 70 else 0), 0.9, 3, "G")
    p.text(-132, 88.2, "orange trees in tubs, wicker chairs", 8, "#2f5e2c", italic=True)
    # ---- archive
    for x in (-110, -105, -95, -90):
        p.furn(x - 0.6, 54, x + 0.6, 66, "#a38a6a", "#5a4a3a")
        p.furn(x - 0.6, 74, x + 0.6, 88, "#a38a6a", "#5a4a3a")
    p.furn(-102, 80, -98, 84, *WOOD, "")
    p.npc(-100, 85, "O")
    # ---- treasury
    p.rect(-78, 54, -61, 88, "none", "#3d454c", 1.4, "2 2")
    p.text(-70, 86.4, "steel cage", 8, "#3d454c", italic=True)
    for z in (58, 64, 76, 82):
        for x in (-74, -67):
            p.furn(x - 1.4, z - 0.9, x + 1.4, z + 0.9, "#c49000", "#7a5200")
    p.furn(-84, 60, -80, 64, *WOOD, "count", 7)
    p.npc(-82, 59, "O")
    p.npc(-67, 50.6, "S")

    # ---- walls
    T = 0.5
    p.wall(-200, 30, -150, 30, T, gaps=[(-173, -167)])
    p.wall(-200, 56, -150, 56, T, gaps=[(-173, -167)])
    p.wall(-150, -10, -150, 32, T, gaps=[(8, 12)])
    p.wall(-150, 30, -150, 56, T, gaps=[(37, 43)])
    p.wall(-150, 48, -150, 90, T, gaps=[(68, 72)])
    p.wall(-150, 32, -60, 32, T, gaps=[(-130, -126), (-85, -81)])
    p.wall(-150, 48, -60, 48, T, gaps=[(-132, -128), (-102, -98), (-74, -70)])
    p.wall(-105, -10, -105, 32, T, gaps=[(8, 12)])
    p.wall(-115, 48, -115, 90, T, gaps=[(68, 72)])
    p.wall(-85, 48, -85, 90, T, gaps=[(68, 72)])
    # outer shell with the hall door (E) and the garden door (S); windows on the outer walls
    p.wall(-200, -10, -60, -10, 1.6, windows=[(x, x + 5) for x in range(-195, -64, 14)])
    p.wall(-200, 90, -60, 90, 1.6, gaps=[(-133, -127)], windows=[(x, x + 5) for x in range(-195, -64, 14) if not (-138 < x < -122)])
    p.wall(-200, -10, -200, 90, 1.6)
    p.wall(-60, -10, -60, 90, 1.6, gaps=[(35, 45)])
    # labels
    p.label(-165, 24, "ROYAL LIBRARY", "")
    p.label(-170, 46.8, "THE KING'S STUDY", "")
    p.label(-176, 64.4, "COUNCIL CHAMBER", "")
    p.label(-128, 14, "QUEEN'S SALON", "fireplace, piano, cards")
    p.label(-84, 17, "BILLIARD ROOM", "")
    p.label(-132, 52.6, "GARDEN ROOM", "the orangery")
    p.text(-100, 69.4, "ROYAL", 12, INK, "bold"); p.text(-100, 71.6, "ARCHIVE", 12, INK, "bold")
    p.text(-72.5, 69.4, "TREASURY", 12, INK, "bold")
    # routes
    p.path([(-56, 40), (-150, 40), (-186, 40)], WALK, 3.5, "8 5")
    p.path([(-160, 70), (-80, 70)], "#37474f", 3, "3 6", 0.7)
    p.path([(-170, 20), (-170, 65)], "#37474f", 3, "3 6", 0.7)
    p.path([(-130, 48), (-130, 94)], WALK, 3.5, "8 5")
    # gameplay spots
    p.anchor(-186, 40, "DESK + ledger")
    p.anchor(-150, 40, "study guard")
    p.anchor(-60, 40, "hall door", True)
    p.anchor(-130, 90, "garden door")
    p.anchor(-140, 44, "alarm guard (moved)")
    p.npc(-150, 40, "S"); p.npc(-170, 20, "S"); p.npc(-110, 70, "S")
    p.scale_bar(20)
    legend = [("zone:grand", "The King's rooms (dark wood, leather)"), ("zone:cosy", "Retiring rooms (warm, lamp-lit)"),
              ("zone:out", "Garden room (plants, glass)"), ("zone:cold", "Treasury (steel, cool light)"), ("zone:corr", "Portrait Corridor"),
              ("walk", "Kept clear: the z 40 axis and the garden route"), ("door", "Doorway (enfilades lined up at z 10 and z 70)"),
              ("window", "Window (moonlight)"), ("anchor", "Gameplay spot (stays put)"), ("warm", "Warm light"),
              ("npc:S", NPC["S"][0] + "; grey dashes = patrol"), ("npc:O", "Secretary, minister, clerk"), ("npc:G", NPC["G"][0]),
              ("npc:M", "Pianist"), ("npc:W", "Footman")]
    notes = [
        "ONE BIG BOX BECOMES 9 ROOMS: the Portrait Corridor runs from the hall door straight to the study door, where the study guard stands. When Snowy sends him away, he walks the corridor's clear axis to the hall.",
        "ENFILADES: the doors in each row line up (z 10 in the north row, z 70 in the south row). The patrol guard's route (-160, 70) to (-80, 70) becomes a walk through four doorways, and the guard at x -170 walks library, study, council through doors.",
        "THE STUDY is the room of the heist: the King's desk under the flags at the far end, the steward's desk with the ledger at his right hand, a fire with a sofa, and bookcases on the north wall.",
        "RETIRING ROOMS: the ladies' salon (fire, piano, cards) and the gentlemen's billiard room open off the corridor, so the ball spills into the wing for real.",
        "THE TREASURY is behind a steel cage: chests in rows, a counting table and a guard at the door. No more loose gold on the floor.",
        "Interior walls are 7 m with a ceiling, as in the staff wing.",
    ]
    p.write("ch5-west-wing.svg", legend, notes)


# =====================================================================================
def gallery():
    p = Plan("The north gallery", "Grand zone · floor 0 of the roofs block · 280 × 66 m, 20 m high, under a walkable glass roof · seen mostly from above",
             -204, 84, -92, -18, 3.6, legend_w=360)
    p.rect(-200, -88, 80, -22, ZONE["grand"], "none")
    p.rect(-198, -58, 78, -52, "#8c2a33", "none", op=0.45)  # the carpet axis
    # arched screens: column pairs either side of the carpet
    for x in (-130, -60, 10):
        for z in (-84, -76, -68, -42, -34, -26):
            p.circle(x, z, 1.4, "#e8dcc4", "#6b5a3a", 1)
        p.line(x, -84, x, -68, "#6b5a3a", 1, "2 3")
        p.line(x, -42, x, -26, "#6b5a3a", 1, "2 3")
    # bay 1: sculpture ring
    p.circle(-165, -55, 14, "#efe4cc", "#a88d5a", 1.4)
    for i in range(8):
        a = i * math.tau / 8
        p.rect(-165 + math.cos(a) * 11 - 1.2, -55 + math.sin(a) * 11 - 1.2, -165 + math.cos(a) * 11 + 1.2, -55 + math.sin(a) * 11 + 1.2, "#d8d2c4", "#6b6458", 0.8)
    p.text(-165, -55, "ring of 8 statues", 8.5, "#6b5a3a", italic=True)
    for x in range(-196, -134, 10):
        p.rect(x, -87.6, x + 2, -86.4, "#d8d2c4", "#6b6458", 0.6)
        p.rect(x, -23.6, x + 2, -22.4, "#d8d2c4", "#6b6458", 0.6)
    p.text(-165, -84, "busts in wall niches", 8, "#6b5a3a", italic=True)
    # bay 2: gallery of kings
    pts = []
    for i in range(16):
        a = -math.pi / 2 + i * math.pi / 8
        r = 12 if i % 2 == 0 else 5
        pts.append(f"{p.X(-95 + math.cos(a) * r):.1f},{p.Z(-55 + math.sin(a) * r):.1f}")
    p.add(f'<polygon points="{" ".join(pts)}" fill="#e3c98a" fill-opacity="0.7" stroke="#a88d5a"/>')
    p.text(-95, -40, "star mosaic", 8.5, "#6b5a3a", italic=True)
    for x in range(-126, -62, 9):
        p.rect(x, -87.6, x + 5, -87, "#7a4a6a", "#3a1e28", 0.6)
        p.rect(x, -23, x + 5, -22.4, "#7a4a6a", "#3a1e28", 0.6)
        p.furn(x + 1, -82.5, x + 4, -81.5, *WOOD)
        p.furn(x + 1, -28.5, x + 4, -27.5, *WOOD)
    p.text(-95, -79.5, "portraits, benches facing them", 8, "#6b5a3a", italic=True)
    # bay 3: hall of maps, the palace model
    p.rect(-37, -63, -13, -47, "#d6ecf5", "#4a86a8", 1.4)
    p.rect(-33, -60, -17, -50, "#e8dcc4", "#6b5a3a", 0.8)
    p.text(-25, -55, "THE PALACE MODEL", 8.5, INK, "bold")
    p.text(-25, -44.5, "under glass, lit from above", 8, "#4a86a8", italic=True)
    for x in (-56, 6):
        for z in (-84, -26):
            p.circle(x, z, 1.4, "#7fb3d5", "#2a5a7a", 1)
    for x in range(-56, 6, 12):
        p.rect(x, -87.6, x + 9, -87, "#d6c79e", "#6b4524", 0.6)
        p.rect(x, -23, x + 9, -22.4, "#d6c79e", "#6b4524", 0.6)
    p.text(-25, -84, "map tapestries; globes in the corners", 8, "#6b5a3a", italic=True)
    # bay 4: hall of gifts
    for (x, z) in ((32, -66), (58, -66), (32, -44), (58, -44)):
        p.rect(x - 2, z - 2, x + 2, z + 2, "#8c2a33", "#5a141c", 0.8)
    p.circle(45, -55, 2.2, "#c49000", "#7a5200", 1)
    p.text(45, -39, "gifts of foreign courts on velvet plinths", 8, "#6b5a3a", italic=True)
    for x in range(14, 78, 10):
        p.furn(x, -87.6, x + 6, -86, "#d6ecf5", "#4a86a8")
        p.furn(x, -24, x + 6, -22.4, "#d6ecf5", "#4a86a8")
    # labels and guests
    for x, name in ((-165, "SCULPTURE HALL"), (-95, "GALLERY OF KINGS"), (-25, "HALL OF MAPS"), (45, "HALL OF GIFTS")):
        p.label(x, -75, name)
    for x in (-178, -150, -108, -82, -40, -8, 24, 66):
        p.npc(x, -53, "G"); p.npc(x + 1.6, -53, "G")
    p.path([(-198, -55), (78, -55)], WALK, 3, "8 5", 0.6)
    p.wall(-200, -88, 80, -88, 1.6)
    p.wall(-200, -22, 80, -22, 1.6)
    p.wall(-200, -88, -200, -22, 1.6)
    p.wall(80, -88, 80, -22, 1.6)
    for x in range(-180, 80, 30):
        p.light(x, -55, big=True)
    p.anchor(-70, -62, "camera feed", True)
    p.rect(-10, -92, 10, -88, "#b0a8a0", INK, 0.8)
    p.text(0, -90, "bell tower", 8, INK)
    p.scale_bar(40)
    legend = [("zone:grand", "Gallery floor (marble)"), ("walk", "The carpet axis"), ("anchor", "Camera feed (stays)"),
              ("warm", "Chandelier"), ("npc:G", "Guests, in pairs, stopping at the centrepieces")]
    notes = [
        "SEEN FROM ABOVE: the roof team crosses the glass roof, so the floor is the picture. Each bay has one strong shape: a ring, a star, a rectangle, a square.",
        "FOUR BAYS: arched screens of column pairs split 280 m into four 70 m rooms, so the eye has somewhere to rest. The carpet axis runs straight through all four.",
        "THE PALACE MODEL in the Hall of Maps is a little copy of the palace under glass: a wink to the players, who are looking down on the real one.",
        "FEWER GUESTS: pairs strolling the axis and stopping at each centrepiece, instead of 30 random clusters.",
    ]
    p.write("ch5-gallery.svg", legend, notes)


# =====================================================================================
def courtyard():
    p = Plan("The courtyard garden", "Grand zone, outdoors · 200 × 150 m between the hall steps and the inner gate · moonlit, lanterns",
             -104, 104, 96, 258, 4.4, legend_w=360)
    p.rect(-100, 100, 100, 256, ZONE["out"], "none")
    # colonnades and their gravel walks
    for s in (-1, 1):
        p.rect(s * 95 - 3, 104, s * 95 + 3, 250, "#ece8e0", "#9a9184", 0.8)
        for z in range(110, 250, 12):
            p.circle(s * 95, z, 0.9, "#e8dcc4", "#6b5a3a", 0.8)
        p.rect(s * 86 - 2, 106, s * 86 + 2, 246, "#e9e0cc", "none")
    # the avenue
    p.rect(-8, 100, 8, 250, "#e9e0cc", "none")
    for z in range(112, 250, 12):
        for x in (-9, 9):
            p.light(x, z)
        for x in (-11.5, 11.5):
            p.circle(x, z + 6, 1.0, "#2f6e3a", "#1b3d1e", 0.8)
    # the cross axis and pavilions
    p.rect(-84, 177, 84, 183, "#e9e0cc", "none")
    p.circle(0, 180, 13, "#e9e0cc", "none")
    p.circle(0, 180, 7, "#a8d4e6", "#4a86a8", 1.4)
    p.text(0, 180, "fountain", 8.5, "#2a5a7a", italic=True)
    for i in range(8):
        a = i * math.tau / 8 + math.pi / 8
        p.furn(math.cos(a) * 10.5 - 1, 180 + math.sin(a) * 10.5 - 0.4, math.cos(a) * 10.5 + 1, 180 + math.sin(a) * 10.5 + 0.4, *WOOD)
    for x, name in ((-60, "BANDSTAND"), (60, "REFRESHMENTS")):
        p.circle(x, 180, 7, "#f3e6c8", "#6b5a3a", 1.4)
        p.text(x, 180, name, 8.5, INK, "bold")
    for i in range(5):
        p.npc(-62.5 + i * 1.3, 177.5, "M")
    p.npc(60, 183, "W"); p.npc(62, 177, "W")
    # parterres (existing hedges) with gravel paths round them and benches in the gaps
    for x in (-65, -25, 25, 65):
        for z in (130, 220):
            p.rect(x - 11, z - 9, x + 11, z + 9, "#5d8f57", "#2f5e2c", 1.4)
            p.circle(x, z, 1.4, "#2f6e3a", "#1b3d1e")
            for dx in (-6, 6):
                p.rect(x + dx - 3, z - 3, x + dx + 3, z + 3, "#e7a3b4", "none", op=0.8)
            p.furn(x - 1.5, z - 11.6, x + 1.5, z - 10.8, *WOOD)
            p.furn(x - 1.5, z + 10.8, x + 1.5, z + 11.6, *WOOD)
    for x in (-25, 25):
        p.rect(x - 11, 166, x + 11, 175, "#5d8f57", "#2f5e2c", 1.4)
        p.rect(x - 11, 185, x + 11, 194, "#5d8f57", "#2f5e2c", 1.4)
    for x in (-65, 65):
        p.rect(x - 11, 160, x + 11, 172, "#5d8f57", "#2f5e2c", 1.4)
        p.rect(x - 11, 188, x + 11, 200, "#5d8f57", "#2f5e2c", 1.4)
    # the powder lift's service corner, screened
    p.rect(82, 122, 92, 138, "#d9d2c4", "#6b6458", 0.8)
    p.line(80, 120, 80, 140, "#2f5e2c", 4)
    p.line(80, 140, 92, 140, "#2f5e2c", 4)
    p.circle(90, 130, 6, "#d23c3c", "#d23c3c", 1, "3 2", 0.08)
    p.anchor(90, 130, "powder lift", True)
    # sentry box at the route intel
    p.rect(36, 147, 38.4, 149.4, "#37474f", INK, 0.8)
    p.npc(34, 150, "S")
    p.anchor(34, 150, "route intel", True)
    # gate, statues, the hall steps
    for x in (-16, 16):
        p.rect(x - 2, 246, x + 2, 250, "#b0a8a0", INK, 0.8)
    p.rect(-20, 250, 20, 256, "#6b5a3a", INK, 0.8)
    p.text(0, 253, "INNER GATE", 9, "#f3e6c8", "bold")
    p.rect(-30, 100, 30, 106, "#e8dcc4", "#6b5a3a", 0.8)
    p.text(0, 103, "THE HALL STEPS", 9, INK, "bold")
    p.camera = None
    p.anchor(-30, 132, "camera feed", True)
    # killers' route and guests
    p.path([(0, 256), (0, 106)], "#d23c3c", 3, "8 5", 0.7)
    for (x, z) in ((-25, 152), (25, 152), (-65, 205), (65, 152), (-45, 236), (45, 236)):
        p.npc(x, z, "G"); p.npc(x + 1.6, z, "G")
    p.label(-45, 115, "WEST PARTERRES")
    p.label(45, 115, "EAST PARTERRES")
    p.scale_bar(20)
    legend = [("zone:out", "Lawn"), ("walk", "Gravel paths"), ("anchor", "Gameplay spot (stays put)"), ("clear", "Kept clear round the powder lift"),
              ("warm", "Lamp post / lantern"), ("npc:M", "Band in the bandstand"), ("npc:W", "Waiters at the refreshment pavilion"),
              ("npc:G", "Guests, in pairs on the paths and benches"), ("npc:S", "Sentry")]
    notes = [
        "A FORMAL GARDEN READ FROM THE STEPS: the avenue (the killers' route, red dashes) runs to the fountain, then on to the inner gate. Clipped topiary cones line it between the lamp posts.",
        "THE CROSS AXIS at the fountain ends in two pavilions: the band plays in the west one instead of in random corners; waiters serve from the east one.",
        "BENCHES face the flower beds from the hedge gaps and ring the fountain, so guests sit where they would really sit.",
        "THE POWDER LIFT keeps its service corner, screened by a hedge with a gap, with 6 m kept clear.",
        "BIRDS: only on lawns and hedge tops, and the flocks wheel overhead.",
    ]
    p.write("ch5-courtyard.svg", legend, notes)


if __name__ == "__main__":
    west_wing()
    gallery()
    courtyard()
