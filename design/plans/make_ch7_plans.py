"""Draws the four Chapter 7 area plans (design/chapter7-plan.md, section 6) as SVG.

Run:  python3 design/plans/make_ch7_plans.py
World metres match game/scripts/land7.gd: x east, z south (down the page), north at the top.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_plans as mp  # noqa: E402

mp.NPC.update({
    "T": ("SOFOSTAP toy (where they stand or sleep)", "#2f7d4a"),
    "B": ("Beast (on guard or patrol)", "#5a3a2a"),
    "H": ("Ghost (drifts; solid only in light)", "#7f8fb0"),
    "F": ("Shadow-bird flock (perch)", "#3a3a48"),
    "W": ("Wilden soldier", "#6c8f3c"),
    "G": ("Factory worker / Mr Galbraith", "#1565c0"),
})
FOREST = "#cfdcc6"
GRASS = "#dfe8cc"
PATH = "#d9c7a5"
WATER = "#b9d6e6"
TIMBER = "#c9a26e"
BONE = "#efe6cf"
DARKSTONE = "#9a9aa2"
MOON = "#cdd9f2"
GREEN_FIRE = "#7fd08a"


def moonbeam(p, x, z, r=3.0):
    p.circle(x, z, r, MOON, "#8aa0cc", 0.8, dash="3 2", op=0.85)
    p.text(x, z + 0.4, "moonbeam", 7, "#4a5a8a", italic=True)


def tree(p, x, z, r=1.3, col="#8aa878"):
    p.circle(x, z, r, col, "#4e6a3e", 0.7, op=0.9)


def trees_ring(p, cx, cz, rx, rz, n, r=1.4, seed=1, gap=None):
    """A hand-spaced ring of trunks round a space; gap = (angle, width) left open for a path."""
    for i in range(n):
        a = i * math.tau / n + seed * 0.13
        if gap:
            for ga, gw in gap:
                d = (a - ga + math.pi) % math.tau - math.pi
                if abs(d) < gw:
                    break
            else:
                tree(p, cx + math.cos(a) * rx, cz + math.sin(a) * rz, r)
            continue
        tree(p, cx + math.cos(a) * rx, cz + math.sin(a) * rz, r)


def mushrooms(p, x, z, r=1.6, n=7):
    for i in range(n):
        a = i * math.tau / n
        p.dot(x + math.cos(a) * r, z + math.sin(a) * r, 3.2, "#62d0c0", "#2a7a70")


# ------------------------------------------------------------------ 1. the Plot gate
def plot_gate():
    p = mp.Plan("Chapter 7 — Galbraith's Plot gate", "Area plan for approval · where the team sets off at dusk and where Sheepy THUMPs into the gate at dawn · world metres, north at the top",
                -22, 22, 112, 148, 15.0, legend_w=440)
    p.rect(-22, 112, 22, 148, GRASS, "none")
    # the forest edge (north)
    p.rect(-22, 112, 22, 119, FOREST, "none")
    for x in range(-20, 21, 4):
        if abs(x) > 3:
            tree(p, x + (1 if x % 8 else -0.6), 114.5 + (x % 3) * 0.8, 1.4)
    p.text(-14, 113.6, "Orlov Forest begins: the leaves close overhead", 9, "#3e5a30", italic=True)
    # the path into the trees
    p.path([(0, 140), (0, 128), (-1, 121), (-4, 112)], "#b89a6a", 22, op=0.55)
    p.text(-6.5, 116.6, "the forest path", 8, "#6b4c22", italic=True)
    # the factory fence and gatehouse
    p.rect(-22, 140, 22, 148, "#d8d6d0", "none")
    p.line(-22, 140, -3.5, 140, "#4a4e54", 3)
    p.line(3.5, 140, 22, 140, "#4a4e54", 3)
    p.line(-3.5, 140, -5.2, 138.4, "#4a4e54", 2.4)
    p.line(3.5, 140, 5.2, 138.4, "#4a4e54", 2.4)
    p.text(0, 138.9, "gates open", 8, "#3a3e44", italic=True)
    p.rect(-12, 141, -6, 145.5, "#c4c6ca", mp.WALL, 1.2)
    p.text(-9, 143.3, "gatehouse", 8.5, mp.WALL, "bold")
    p.npc(-7, 140.6, "G")
    p.text(0, 146.6, "GALBRAITH'S PLOT · the munitions factory (beyond the fence, not playable)", 9, "#5a5e64", "bold")
    p.label(-17, 138.3, "1 Factory gate", "")
    # 2 loading yard
    p.rect(5, 132, 18, 139, "#e6e2d6", "#9a948a", 0.8, dash="4 3")
    for i, (x, z) in enumerate([(6.5, 133.5), (8.3, 133.5), (6.5, 135.3), (14, 136.5), (15.8, 136.5)]):
        p.rect(x - 0.8, z - 0.8, x + 0.8, z + 0.8, "#c9a77c", "#6b4524", 0.8)
    p.text(7.4, 137.6, "crates", 7.5, "#5a3a1a", italic=True)
    p.rect(10.8, 133, 13.8, 135.2, "#8a8e94", mp.WALL, 0.8)
    p.text(12.3, 134.2, "cart", 7.5, "#fff")
    p.npc(16.5, 133.6, "G")
    p.label(16.5, 131.0, "2 Loading yard", "")
    # 3 the notice board and the send-off
    p.furn(-14.5, 133.4, -11.5, 134.0, "#8a6a4a")
    p.text(-13, 132.4, "notice board", 7.5, "#5a3a1a", italic=True)
    p.text(-13, 135.2, "'DO NOT ENTER THE FOREST AFTER DARK'", 7, "#8a2a2a", italic=True)
    for k, (x, z) in enumerate([(-3, 134), (-1, 135), (1, 134.4), (3, 135.2), (-2, 132.6), (2, 132.8)]):
        p.npc(x, z, "T")
    p.npc(3.6, 131.0, "G")
    p.text(1.0, 129.6, "Mr Galbraith waves them off", 7.5, "#1565c0", italic=True)
    p.label(-14, 130.2, "3 The send-off", "Fizz introduced here")
    # 4 the magical gate
    p.circle(9, 128, 2.8, "#e9dcf4", "#7a4aa8", 1.0, dash="3 2")
    p.line(7, 128, 11, 128, "#b0892a", 5)
    p.dot(7, 128, 7, "#c9a03a", "#6a5010")
    p.dot(11, 128, 7, "#c9a03a", "#6a5010")
    p.text(9, 124.5, "the MAGICAL GATE: brass and rune arch", 8.5, "#5a2a8a", "bold")
    p.text(9, 131.4, "portal lands here · THUMP", 7.5, "#5a2a8a", italic=True)
    p.label(17.0, 128.0, "4 Magical gate", "")
    # 5 the lantern
    p.anchor(-6, 122, "lantern: plot (checkpoint)", left=True)
    p.light(-6, 122)
    p.light(-4, 139.4)
    p.light(4, 139.4)
    p.scale_bar(5)
    p.write("ch7-plot.svg", [
        ("anchor", "Gameplay spot (kept where it is)"),
        ("warm", "Lamp or lantern"),
        ("npc:T", mp.NPC["T"][0]),
        ("npc:G", mp.NPC["G"][0]),
    ], [
        "The safe, ordinary world before the forest: a present-day factory gate, floodlit and tidy, so the step under the trees feels like stepping into a fairy tale.",
        "The team gathers in the open gateway. Mr Galbraith (the cameo) waves them off from the loading yard; the gatehouse guard and a forklift worker are going home for the night.",
        "The notice board's warning is the first spooky beat. The path runs straight north into the trees, so nobody has to look for the way.",
        "The magical gate stands to one side on purpose: you pass it on the way out and it means nothing yet. At dawn Sheepy flies out of the portal straight into it.",
        "Budget: about 30 meshes after batching; 2 real lights (the gate lamps).",
    ])


# ------------------------------------------------------------------ 2. the shack clearing
def shack():
    p = mp.Plan("Chapter 7 — the woodcutter's shack", "Area plan for approval · home base for three beats (the first attack, the night watch and the 2am defence) · world metres, north at the top",
                -26, 26, 8, 54, 14.0, legend_w=440)
    p.rect(-26, 8, 26, 54, FOREST, "none")
    p.circle(0, 31, 22, GRASS, "none")
    # the paths in: south (from the Plot) and north (to the deep wood)
    p.path([(0, 54), (0, 46), (0, 35)], "#b89a6a", 18, op=0.55)
    p.path([(0, 25), (2, 15), (1, 8)], "#b89a6a", 14, op=0.5)
    trees_ring(p, 0, 31, 23.5, 22.5, 30, 1.5, seed=3, gap=[(math.pi / 2, 0.2), (-math.pi / 2, 0.2)])
    p.text(-17, 10.0, "a gap in the trees: the castle's green glow far to the north", 8, "#3e7a3a", italic=True)
    # --- the shack, 10 x 8, door south
    x0, x1, z0, z1 = -5, 5, 26, 34
    p.rect(x0, z0, x1, z1, "#f3e1c4", "none")
    p.wall(x0, z0, x1, z0, 0.35, windows=[(-0.9, 0.9)])
    p.wall(x0, z0, x0, z1, 0.35, windows=[(29.1, 30.9)])
    p.wall(x1, z0, x1, z1, 0.35, windows=[(29.1, 30.9)])
    p.wall(x0, z1, x1, z1, 0.35, gaps=[(-0.8, 0.8)])
    # the partition: back room (bunks) and front room (hearth)
    p.wall(x0, 29.6, x1, 29.6, 0.2, gaps=[(1.4, 2.8)])
    p.text(-2.3, 28.3, "BACK ROOM", 7.5, "#7a5a3a", "bold")
    for bx in (-3.0, -0.6):
        p.furn(bx - 0.9, 26.4, bx + 0.9, 28.0, "#a88458")
        p.npc(bx, 27.2, "T")
    p.furn(3.0, 26.4, 4.6, 28.0, "#a88458")
    p.text(-0.6, 23.6, "bunks (sleepers); planked windows W, E and N", 7, "#5a3a1a", italic=True)
    for k in range(4):
        p.line(3.4, 28.3 + k * 0.3, 4.4, 28.3 + k * 0.3, "#6b4524", 0.7)
    p.text(-1.4, 33.0, "FRONT ROOM", 7.5, "#7a5a3a", "bold")
    p.rect(-4.8, 30.6, -3.6, 32.6, "#9a5a3a", mp.WALL, 1.0)
    p.light(-4.2, 31.6, big=True)
    p.text(-4.2, 33.3, "hearth", 7, "#7a3a1a", italic=True)
    p.furn(-1.6, 30.6, 1.6, 31.8, "#b9824f", label="table", size=7)
    p.furn(-1.6, 30.0, 1.6, 30.3, "#8a6a4a")
    p.furn(-1.6, 32.1, 1.6, 32.4, "#8a6a4a")
    p.furn(3.6, 30.2, 4.7, 31.0, "#8a6a4a")
    p.text(4.1, 31.6, "coat hooks", 6.5, "#5a3a1a", italic=True)
    p.label(0, 36.3, "1 The shack", "")
    p.anchor(-3.5, 37.0, "lantern: hearth (checkpoint)", left=True)
    # porch
    p.rect(-5, 34, 5, 35.4, TIMBER, "#6b4524", 0.6)
    p.light(-4.4, 34.8)
    p.npc(7.5, 36.5, "T")
    p.npc(9.0, 35.0, "T")
    p.text(10.5, 37.6, "Smanbow + Fizz sleep under the eaves", 7, "#2f7d4a", italic=True)
    # 2 the yard
    for k in range(4):
        p.rect(-17.5 + k * 0.1, 34 + k * 0.9, -14.5, 34.7 + k * 0.9, "#a0784a", "#6b4524", 0.6)
    p.text(-16, 38.5, "woodpile", 7.5, "#5a3a1a", italic=True)
    p.circle(-12.0, 41.0, 0.5, "#8a6a4a", "#6b4524", 0.8)
    p.text(-12.0, 42.2, "chopping block", 7, "#5a3a1a", italic=True)
    p.circle(9.5, 26, 1.2, "#b8b0a2", mp.WALL, 1.4)
    p.circle(9.5, 26, 0.7, WATER, "#4a7a96", 0.8)
    p.text(9.5, 28.1, "well", 7.5, mp.WALL, italic=True)
    p.label(-15.0, 45.0, "2 The yard", "")
    # 3 the lookouts
    for name, (lx, lz) in {"south": (0, 48), "east": (19, 31), "west": (-19, 29), "north": (2, 13)}.items():
        p.anchor(lx, lz, f"lookout {name}", left=lx <= 0)
        side = 3.2
        p.light(lx + (side if lx <= 0 else -side), lz + (0 if abs(lx) > 5 else 0))
    p.text(0, 50.5, "each lookout: a post with a lantern 3 m beside it", 8, "#8a4a10", italic=True)
    # the portal ring (beat 7)
    for x, z in [(-6, 44), (-3, 46), (0, 47), (3, 46), (6, 44)]:
        p.circle(x, z, 0.8, "#e9dcf4", "#7a4aa8", 1.0, dash="2 2")
    p.text(9.6, 45.4, "Smanbow's portal ring (beat 7)", 7.5, "#5a2a8a", italic=True)
    # 4 raid windows (defence)
    for wx, wz, t in [(-5, 30, "W"), (5, 30, "E"), (0, 26, "N")]:
        p.circle(wx, wz, 1.6, "#d23c3c", "#d23c3c", 0.8, dash="3 2", op=0.15)
    p.text(-12.5, 22.5, "raiders tear at the planks;", 7.5, "#a02828", italic=True)
    p.text(-12.5, 23.6, "hold Use to nail them back", 7.5, "#a02828", italic=True)
    p.scale_bar(5)
    p.write("ch7-shack.svg", [
        ("anchor", "Gameplay spot (kept where it is)"),
        ("warm", "Lamp, lantern or hearth (warm gold = safe)"),
        ("window", "Window (planked shut)"),
        ("door", "Way in"),
        ("clear", "Window the raiders break in through"),
        ("npc:T", mp.NPC["T"][0]),
    ], [
        "A warm island in a dark wood: everything inside is lantern gold, everything outside is blue-black and mist. The clearing is a rough circle, so trouble can come from any side.",
        "Two rooms: the front room (hearth, table and benches, coat hooks) and the back room (four bunks for the sleepers), plus a loft reached by a ladder, with a lookout window.",
        "The three windows (west, east, north) are the defence's weak spots. The door faces the path home, south.",
        "Outside: the woodpile and chopping block by the path, the well to the north-east, and a lantern post beside each of the four lookouts. The birds snuff those in the first attack.",
        "Smanbow and Fizz sleep on the porch under the eaves, as in the story. The portal ring opens on the south path, between the shack and the Plot.",
        "Budget: about 60 meshes; 2 real lights (the hearth and one porch lantern); the lookout lanterns glow.",
    ])


# ------------------------------------------------------------------ 3. the deep wood
def deep_wood():
    p = mp.Plan("Chapter 7 — the deep wood", "Area plan for approval · between the shack and the castle: crossed on the castle trek and on Sheepy's decoy run · world metres, north at the top",
                -62, 62, -84, 8, 7.0, legend_w=440)
    p.rect(-62, -84, 62, 8, FOREST, "none")
    # dense stands drawn as soft clumps
    for cx, cz, r in [(-48, -8, 9), (-52, -40, 8), (38, -72, 9), (-20, -78, 7), (52, -14, 8), (22, -30, 6), (-24, -46, 6)]:
        p.circle(cx, cz, r, "#a9c09a", "none", op=0.9)
        p.text(cx, cz, "thick wood", 7.5, "#3e5a30", italic=True)
    # the main path
    p.path([(1, 8), (0, -10), (-4, -24), (6, -40), (12, -52), (4, -70), (0, -84)], "#b89a6a", 16, op=0.6)
    p.text(-8, -66, "path to the castle", 8, "#6b4c22", italic=True)
    # the stream
    p.rect(-62, -25.3, 62, -22.7, WATER, "#4a7a96", 0.6, op=0.95)
    for x in (-5.8, -4.4, -3.0):
        p.circle(x, -24, 0.55, "#c8c0b0", mp.WALL, 0.8)
    p.text(-4.4, -27.4, "stepping stones", 7.5, mp.WALL, italic=True)
    p.label(-40, -20.4, "1 The stream", "")
    # 2 the fallen giant
    p.line(30, -10, 44, -40, "#7a5a3a", 14, op=0.85)
    p.text(34.6, -17, "the fallen giant", 8, "#fff", "bold")
    p.text(49, -30, "walk along it: a high route", 7.5, "#5a3a1a", italic=True)
    p.label(36, -5, "2 Fallen giant", "")
    # 3 the moonlit glade
    p.circle(12, -52, 9, GRASS, "#7a9a6a", 0.8)
    moonbeam(p, 12, -52, 3.4)
    mushrooms(p, 16.5, -48, 1.5)
    mushrooms(p, 7, -56.5, 1.2, 6)
    p.anchor(9, -50, "lantern: glade (checkpoint)", left=True)
    p.npc(17, -57, "H")
    p.label(25, -63, "3 Moonlit glade", "mushroom rings")
    # 4 the Wilden post
    p.circle(-40, -66, 8, "#d8cfb4", "#6c8f3c", 1.6, dash="5 3")
    p.rect(-41.5, -67.5, -38.5, -64.5, "#7a9a5a", "#c9a03a", 2.0)
    p.text(-40, -66, "stone", 7, "#fff", "bold")
    p.text(-40, -62.8, "green-and-gold stone, Tonkinese marks", 7, "#4a3a10", italic=True)
    for a in range(0, 360, 60):
        p.npc(-40 + math.cos(math.radians(a)) * 6, -66 + math.sin(math.radians(a)) * 6, "W") if a % 120 == 0 else None
    p.text(-40, -55.6, "thorn fence, two lit braziers", 7.5, "#4a6a2a", italic=True)
    p.light(-34.5, -62)
    p.light(-45.5, -70)
    p.label(-40, -77.4, "4 Wilden post", "the artifact clue")
    # beasts' patrol and bird perches
    p.npc(-14, -36, "B")
    p.npc(22, -66, "B")
    p.npc(-28, -10, "F")
    p.npc(30, -46, "F")
    p.npc(-10, -58, "H")
    # moonbeams along the way
    for x, z in [(-20, -40), (30, -12), (-12, 4), (4, -78)]:
        moonbeam(p, x, z, 2.6)
    # Sheepy's decoy loop
    p.path([(-14, 8), (-30, -20), (-30, -60), (-6, -40), (10, -6), (0, 8)], "#c2185b", 3, dash="7 5", op=0.8)
    p.text(-31.5, -30, "Sheepy's decoy loop (beat 7)", 8, "#c2185b", "bold", anchor="end")
    p.scale_bar(10)
    p.write("ch7-deepwood.svg", [
        ("anchor", "Gameplay spot (kept where it is)"),
        ("warm", "Brazier (glow)"),
        ("walk", "Main path (a worn earth track)"),
        ("npc:B", mp.NPC["B"][0]),
        ("npc:H", mp.NPC["H"][0]),
        ("npc:F", mp.NPC["F"][0]),
        ("npc:W", mp.NPC["W"][0]),
    ], [
        "The scary middle: no buildings, just old trees, mist and moonlight. One worn earth track runs north, so you never get lost; the thick stands on either side are walls of trunks.",
        "Each landmark is a breather or a choice: the stream (stepping stones or wading), the fallen giant (a high route along its trunk), the glade (moonlight, mushroom rings and the checkpoint lantern).",
        "The Wilden post sits off the path to the west: a thorn fence and two braziers round a green-and-gold stone with Tonkinese marks. On the castle trek you see its fire through the trees. On the decoy run, Sheepy's loop goes right past it.",
        "Shafts of foggy moonlight (like the new pictures) fall on the path, the glade and the stream, so the way ahead is always lit in patches.",
        "Budget: trees as batched instances; about 40 other meshes; 2 real lights (the post braziers).",
    ])


# ------------------------------------------------------------------ 4. the castle
def castle():
    p = mp.Plan("Chapter 7 — the Beasts' castle", "Area plan for approval · grown out of the biggest tree in Orlov: trunks, bones and dark stone · world metres, north at the top",
                -66, 40, -176, -94, 8.0, legend_w=440)
    p.rect(-66, -176, 40, -94, FOREST, "none")
    # the outer wall: palisade of trunks
    p.rect(-35, -170, 35, -115, "#d9d2bf", "none")
    for x0, z0, x1, z1 in [(-35, -170, 35, -168.6), (-35, -170, -33.6, -115), (33.6, -170, 35, -115),
                           (-35, -116.4, -2.5, -115), (2.5, -116.4, 35, -115)]:
        p.rect(x0, z0, x1, z1, "#6b5040", "#3a2a1a", 1.2)
    p.text(-20, -113.4, "palisade of sharpened trunks lashed with bone", 8, "#3a2a1a", italic=True)
    # the gate and winch
    p.rect(-2.5, -116.6, 2.5, -114.8, BONE, "#8a7a5a", 1.4)
    p.text(0, -112.6, "bone gate", 8, "#5a4a2a", "bold")
    p.anchor(7, -119, "winch", left=False)
    p.label(15, -108.2, "1 Gate and winch", "Smanbow + Fizz raise it")
    p.npc(-4, -112, "B")
    p.npc(4, -112, "B")
    # the gate group's hide
    p.anchor(0, -100, "gate group waits here", left=False)
    p.light(-6, -103)
    p.text(-6, -104.6, "torch", 7, "#8a4a10", italic=True)
    # the root hollow
    p.path([(-45, -128), (-38, -128), (-30, -128)], "#6b4c22", 7, op=0.6)
    p.circle(-45, -128, 2.2, "#c8b898", "#6b4c22", 1.0)
    p.text(-45, -132.4, "root hollow: a 1.6 m crawl", 7.5, "#5a3a1a", italic=True)
    p.anchor(-46, -122, "lantern: hollow (checkpoint)", left=True)
    p.label(-43, -137.5, "2 Root hollow", "the way in, under the wall")
    # 3 the yard
    for bx, bz in [(-6, -126), (6, -134)]:
        p.rect(bx - 3, bz - 0.6, bx + 3, bz + 0.6, "#a0784a", "#5a3a1a", 1.2)
    p.text(-6, -124.4, "barricade", 7.5, "#5a3a1a", italic=True)
    p.text(6, -132.4, "barricade", 7.5, "#5a3a1a", italic=True)
    for fx, fz in [(-20, -125), (20, -127), (-22, -150), (24, -152)]:
        p.circle(fx, fz, 1.4, GREEN_FIRE, "#3a7a3a", 1.0)
        p.text(fx, fz + 2.6, "fire pit", 7, "#2a6a2a", italic=True)
    for gx, gz, ang in [(-14, -138, 0.4), (14, -122, -0.3), (26, -140, 1.2)]:
        p.line(gx - 2 * math.cos(ang), gz - 2 * math.sin(ang), gx + 2 * math.cos(ang), gz + 2 * math.sin(ang), "#8a6a4a", 6, op=0.9)
    p.text(-14, -135.6, "gnawed logs", 7, "#5a3a1a", italic=True)
    p.rect(26, -126, 32, -120, BONE, "#8a7a5a", 0.8, dash="3 2")
    p.text(29, -123, "bone pile", 7, "#5a4a2a", italic=True)
    p.npc(-12, -130, "B")
    p.npc(12, -142, "B")
    p.npc(-24, -140, "H")
    p.npc(22, -134, "H")
    p.npc(30, -162, "F")
    p.label(-11, -120.8, "3 The yard", "arena for the gate group")
    # 4 the great tree and its hall
    p.circle(0, -156, 17, "#9a8a7a", "#3a2a1a", 2.0, op=0.55)
    p.text(-15, -172.6, "the great trunk (hall inside)", 8.5, "#3a2a1a", "bold")
    x0, x1, z0, z1 = -12, 12, -165, -147
    p.rect(x0, z0, x1, z1, "#e3dccb", "none")
    p.wall(x0, z0, x1, z0, 0.8)
    p.wall(x0, z0, x0, z1, 0.8)
    p.wall(x1, z0, x1, z1, 0.8)
    p.wall(x0, z1, x1, z1, 0.8, gaps=[(-2, 2)])
    for bx, bz in [(-7, -151), (7, -151), (-7, -161), (7, -161)]:
        p.circle(bx, bz, 0.9, GREEN_FIRE, "#2a6a2a", 1.2)
        p.circle(bx, bz, 3.2, "#7fd08a", "#2a6a2a", 0.6, dash="2 2", op=0.18)
    p.text(0, -149.0, "green bonfires: Grizzlemaw is only hurt in their light", 7.5, "#2a6a2a", "bold")
    for k in range(3):
        for sx in (-11.4, 11.4):
            p.dot(sx, -162 + k * 5.5, 4, GREEN_FIRE, "#2a6a2a")
    p.text(0, -146.0, "green wall torches", 7, "#2a6a2a", italic=True)
    p.rect(-1.4, -164.8, 1.4, -161.6, "#c8c0b0", mp.WALL, 1.0)
    for k in range(5):
        p.line(-1.2 + k * 0.6, -164.8, -1.2 + k * 0.6, -161.6, "#5a5a5a", 0.7)
    p.text(0, -160.4, "Dragon's cage", 7.5, mp.WALL, "bold")
    moonbeam(p, 0, -163.2, 1.4)
    p.rect(-5.5, -164.6, -2.6, -162.6, "#8a6a4a", "#3a2a1a", 1.0)
    p.text(-4.05, -161.6, "antler throne", 7, "#3a2a1a", italic=True)
    p.npc(-4, -158, "B")
    p.text(-4, -156.6, "Grizzlemaw", 7.5, "#5a3a2a", "bold")
    p.label(-26, -161, "4 The great hall", "24 × 18 m, door south")
    p.scale_bar(10)
    p.write("ch7-castle.svg", [
        ("anchor", "Gameplay spot (kept where it is)"),
        ("warm", "Torch (warm glow)"),
        ("door", "Way in"),
        ("npc:B", mp.NPC["B"][0]),
        ("npc:H", mp.NPC["H"][0]),
        ("npc:F", mp.NPC["F"][0]),
    ], [
        "Built by the Beasts, not a ruin: a palisade of sharpened trunks lashed with bone round a yard, and the great hall hollowed out of the biggest tree in the forest.",
        "Two ways in for the two groups: Smanbow and Fizz crawl through the root hollow under the west wall and raise the bone gate with the winch; William, Rudolph and Snorlax wait in the trees south of the gate, then storm the yard and smash the two barricades.",
        "The yard is the arena: four green fire pits give the only light, with gnawed logs and a bone pile for cover. The ghosts only turn solid near the fire pits.",
        "The great hall: four green bonfires on a square, an antler-and-root throne at the north end, and Dragon's cage under a single moonbeam from a knot-hole. Six green torches line the walls so the room's shape reads.",
        "Budget: about 80 meshes after batching; 2 real lights (the hall fill and the moonbeam on the cage); the fires and torches glow.",
    ])


if __name__ == "__main__":
    plot_gate()
    shack()
    deep_wood()
    castle()
