"""Draws the Chapter 6 bridge-and-fields plan (design/ch6-fields-plan.md) as SVG.

Run:  python3 design/plans/make_ch6_fields.py
World metres: x east, z south (down the page), so north (the village) is at the top.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_plans as mp  # noqa: E402

mp.NPC.update({
    "M": ("Moonlit soldier holding the line (scenery)", "#3a5aa8"),
    "R": ("Rai and his officers", "#1f3a80"),
    "H": ("Field medic", "#d0d8f0"),
})
GRASS = "#dfe8cc"
WHEAT = "#efe0a4"
HEDGE = "#5d7d44"
WATER = "#bcd7e6"
ROAD = "#d8c7a6"
BURN = "#5a4a40"

HEDGES = [72.0, 36.0, 2.0]
GAPS = [0.0, -46.0, 46.0, -88.0, 88.0]


def fields():
    p = mp.Plan("Chapter 6 — the bridge and the fields", "Area plan for approval · the Moonlit army's three hedgerow lines, the crash field and the bridge · world metres, north (the village) at the top",
                -146, 146, -58, 114, 3.4, legend_w=400)
    p.rect(-146, -58, 146, 114, GRASS, "none")
    # the stream, the fords, the bridge
    p.rect(-146, -46, 146, -38, WATER, "none")
    for f in (-72, 72):
        for k in range(5):
            p.circle(f + (k - 2) * 1.6, -42 + (k - 2) * 1.6, 0.8, "#a8a29a", mp.WALL, 0.6)
    p.text(-72, -49.5, "west ford", 9, "#4a7a96", italic=True)
    p.text(72, -49.5, "east ford", 9, "#4a7a96", italic=True)
    p.rect(-3, -58, 3, 114, ROAD, "none")
    p.rect(-5.3, -49, 5.3, -35, "#c9c2b4", mp.WALL, 1.4)
    p.label(-24, -53.5, "1 The stone bridge", "the last line")
    for x, z in ((-5.6, -49), (5.6, -49), (-5.6, -35), (5.6, -35)):
        p.light(x, z)
    p.furn(-9, -54, -3.4, -52.6, "#a88458", label="", size=7)
    p.furn(3.4, -54, 9, -52.6, "#a88458", label="", size=7)
    p.text(12, -55.5, "cart barricade, gap on the road", 8, "#5a5048", anchor="start", italic=True)
    p.anchor(9, -50, "lantern: bridge", left=False)
    p.npc(-3.8, -51.5, "M")
    p.npc(3.8, -51.5, "M")
    # 2 the banks: reeds, willows at the fords, a jetty
    for x0, x1 in ((-40, -8), (8, 40)):
        for side in (-47, -37):
            p.rect(x0, side - 0.6, x1, side + 0.6, "#9cbf7a", "none", op=0.9)
    for x, z in ((-78, -50), (-66, -34), (66, -50), (78, -34)):
        p.circle(x, z, 3.0, "#9cc47e", HEDGE, 0.8, op=0.9)
    p.rect(20, -48, 23, -44, "#b9824f", mp.WALL, 0.8)
    p.text(26, -45, "jetty + rowboat", 7.5, "#5a5048", anchor="start", italic=True)
    p.label(-110, -42, "2 Stream banks", "reeds, willows at the fords")
    # 3 Thump's crash field
    p.rect(-36, -34, 36, 0, "none", "#b0702e", 1.0, dash="5 4")
    p.label(-22, -19, "3 The crash field", "Thump's charge lanes stay clear")
    for (x, z), r in [((-15, -12), 2.2), ((16, -20), 2.2), ((-8, -26), 2.0), ((22, -4), 2.0)]:
        p.circle(x, z, r, "#e6c766", "#8a6a2a", 1.0)
        p.text(x, z + 0.4, "hay", 7, "#6a4a10")
    p.furn(-27.8, -3, -24.2, -1, "#a88458", label="", size=7)
    p.text(-26, -5, "hay cart", 7.5, "#5a5048", italic=True)
    p.rect(27, -24.2, 33, -19.8, "#b8aea0", mp.WALL, 1.4)
    p.text(30, -22, "byre", 7.5, "#fff", "bold")
    p.furn(34, -21, 36, -19.5, "#8a9aa0", label="", size=6)
    p.text(37, -18, "trough, hurdles", 7.5, "#5a5048", anchor="start", italic=True)
    for x in (-6.5, 6.5):
        p.circle(x, -34, 1.6, "none", "#b0702e", 1.0, dash="2 2")
    p.text(0, -31.5, "bridge piers (crash)", 7.5, "#b0702e", italic=True)
    # 4 the aid post behind the last hedge
    p.rect(46, -16, 58, -8, "#cfd8ee", "#3a5aa8", 1.2)
    for k in range(3):
        p.furn(48 + k * 3.4, -14.5, 49.2 + k * 3.4, -10.5, "#f0eee8", label="", size=6)
    p.npc(52, -6.5, "H")
    p.label(76, -12, "4 Aid post", "Moonlit canvas, stretchers")
    # the hedges, their gates, stakes and the soldiers behind them
    for i, z in enumerate(HEDGES):
        xs = sorted([-142] + [g - 3 for g in GAPS] + [g + 3 for g in GAPS] + [142])
        for a, b in zip(xs[0::2], xs[1::2]):
            p.rect(a, z - 0.9, b, z + 0.9, HEDGE, "none")
        for g in GAPS:
            for x in range(-130, 131, 6):
                if abs(x - g) < 6:
                    continue
            if g != 0:
                p.line(g - 3, z + 0.9, g - 5, z + 3.2, "#8a6a3a", 1.4)
        # stakes along the front (south) side
        for x in range(-128, 129, 4):
            if min(abs(x - g) for g in GAPS) < 5:
                continue
            p.line(x, z + 1.2, x, z + 3.0, "#8a5a2a", 1.0)
        # a line of Moonlit soldiers on the north side, in the middle stretches
        for x in (-30, -20, -12, 12, 20, 30, 60, 70) + ((-60, -70) if z > 60 else ()):
            p.npc(x, z - 3.0, "M")
    p.text(-142, 2 - 2.0, "back hedge (last line)", 8.5, HEDGE, anchor="start", italic=True)
    p.text(-142, 36 - 2.0, "second hedge", 8.5, HEDGE, anchor="start", italic=True)
    p.text(-142, 72 - 2.0, "front hedge (first line)", 8.5, HEDGE, anchor="start", italic=True)
    p.text(-142, 5.6, "sharpened stakes face the forest", 8, "#8a5a2a", anchor="start", italic=True)
    p.label(-104, 88, "5 The hedge lines", "stakes, open gates, soldiers behind")
    # 6 wheat bands (the middle field gets a scarecrow and a lone oak)
    for z0, z1 in ((8, 30), (42, 66), (78, 108)):
        p.rect(-134, z0, -4, z1, WHEAT, "none", op=0.9)
        p.rect(4, z0, 134, z1, WHEAT, "none", op=0.9)
    # the mill and farm stay out of this plan
    p.rect(-146, -2, -48, 50, "#ece8dc", "#9a948a", 1.0, dash="4 3", op=0.95)
    p.text(-97, 22, "mill and farm", 11, "#7a746a", "bold")
    p.text(-97, 28, "(its own plan, next)", 9, "#7a746a", italic=True)
    p.circle(40, 19, 4.0, "#9cc47e", HEDGE, 1.0)
    p.text(40, 19.4, "oak", 7.5, "#2a4a1a", "bold")
    p.furn(38, 23.4, 42, 24.4, "#a88458", label="", size=6)
    p.dot(-20, 18, 5, "#8a5a2a")
    p.text(-20, 22.5, "scarecrow", 7.5, "#5a5048", italic=True)
    p.furn(22, 26, 26, 28.4, "#a88458", label="hay wain", size=6.5)
    p.label(70, 22, "6 Middle field", "")
    # 7 the firebreak field
    p.rect(-134, 53.4, 134, 54.6, "#8a6a4a", "none", op=0.9)
    p.text(110, 51.5, "ploughed firebreak strip", 8, "#6b4524", italic=True)
    for x in (-82, -30, 30, 82):
        p.anchor(x, 54, "rig the firebreak")
        p.dot(x + 2.4, 56, 4, "#c97a2a")
    p.text(58, 58.6, "oil jars, fuse coil, red flag at each", 7.5, "#8a5a2a", italic=True)
    p.label(70, 46, "7 Firebreak field", "")
    # 8 Rai's command post
    p.rect(6, 56, 16, 64, "#cfd8ee", "#3a5aa8", 1.4)
    p.furn(8.6, 59, 13.4, 61, "#a88458", label="map table", size=6.5)
    p.npc(-1.0, 62.0, "R")
    p.npc(11, 62.6, "R")
    p.dot(0, 62, 6, "#3a5aa8")
    p.text(-3.4, 65.4, "moon banner", 7.5, "#1f3a80", anchor="end", italic=True)
    p.anchor(3, 60, "mudslide arrives (Lasagna)", left=True)
    p.furn(18, 57, 22, 59.4, "#a88458", label="", size=6)
    p.furn(18, 61, 22, 63.4, "#a88458", label="", size=6)
    p.text(23, 60.3, "supply wagons", 7.5, "#5a5048", anchor="start", italic=True)
    p.furn(-30, 63, -26, 63.8, "#8a6a4a", label="", size=6)
    p.text(-30.5, 63.8, "spear rack", 7.5, "#5a5048", anchor="end", italic=True)
    p.label(40, 66.5, "8 Rai's command post", "")
    # 9 the front hedge lookout
    p.rect(-9.5, 66.5, -6.5, 69.5, "#b9824f", mp.WALL, 1.2)
    p.text(-12, 68.4, "lookout platform", 7.5, "#5a5048", anchor="end", italic=True)
    p.label(-30, 79, "9 Lookout", "at the front gate")
    # 10 the approach: trampled lanes, burning wheat, a plough left behind
    for x in (0, -46, 46):
        p.path([(x * 0.6, 112), (x, 75)], "#a8986a", 5, None, 0.7)
    p.text(-26, 104, "trampled lanes from the forest", 8, "#6a5a30", italic=True)
    for x, z, r in ((-70, 96, 7), (60, 88, 7)):
        p.circle(x, z, r, BURN, "none", op=0.55)
        p.light(x, z, big=True)
    p.text(-70, 106, "wheat burning", 8, "#7a3a1a", italic=True)
    p.furn(28, 96, 31, 97.2, "#8a6a4a", label="", size=6)
    p.text(32, 99, "abandoned plough", 7.5, "#5a5048", anchor="start", italic=True)
    p.label(96, 102, "10 The approach", "where Wilden comes from")
    p.line(-146, 112, 146, 112, HEDGE, 1.5, "6 3")
    p.text(110, 110.5, "treeline (the camp beyond)", 8.5, "#4a6a34", italic=True)
    p.scale_bar(40)
    p.write("ch6-fields.svg", [
        ("anchor", "Gameplay spot (all kept where they are)"),
        ("npc:M", mp.NPC["M"][0]),
        ("npc:R", mp.NPC["R"][0]),
        ("npc:H", mp.NPC["H"][0]),
        ("warm", "Light: the bridge lamps (glow only) and the burning wheat (existing)"),
    ], [
        "The fields tell one story: Moonlit's army falls back through three hedgerows, and the bridge is the line nobody crosses.",
        "Each hedge becomes a defended line: sharpened stakes facing the forest, open field gates, Moonlit soldiers standing behind it.",
        "The crash field stays open so Colonel Thump's beetle has room to charge. Only the things he crashes into get dressed: real haystacks, the hay cart, the stone byre.",
        "The firebreak shows what Rocket's job is before you do it: a ploughed strip across the wheat, oil jars and a red flag at each spot.",
        "Rai gets a real command post behind the front hedge: a Moonlit-blue tent, the map table, supply wagons. That's where Lasagna brings the stolen parade plan.",
        "The wheat stops looking like yellow blocks: a fringe of stalks along every edge, trampled lanes where Wilden marched in.",
        "Budget: about 60 meshes after batching; no new real lights.",
    ])


if __name__ == "__main__":
    fields()
