"""Draws the Chapter 6 mill-and-farm plan (design/ch6-mill-plan.md) as SVG.

Run:  python3 design/plans/make_ch6_mill.py
World metres: x east, z south (down the page), so north (the village) is at the top.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_plans as mp  # noqa: E402

mp.NPC.update({
    "D": ("The farm dog, guarding the gate", "#8a6a4a"),
    "N": ("Hens", "#e0b040"),
    "O": ("The farm horse, in its stall", "#6b4524"),
})
GRASS = "#dfe8cc"
WHEAT = "#efe0a4"
HEDGE = "#5d7d44"
TRACK = "#d8c7a6"
YARD = "#e2d6bc"


def mill():
    p = mp.Plan("Chapter 6 — the windmill and the farm", "Area plan for approval · the fire team's windmill and the farm next to it · world metres, north (the village) at the top",
                -126, -38, -6, 72, 7.0, legend_w=420)
    p.rect(-126, -6, -38, 72, GRASS, "none")
    # wheat, cut back round the farmstead and the mill yard
    p.rect(-126, 8, -116, 30, WHEAT, "none", op=0.9)
    p.rect(-62, 8, -38, 30, WHEAT, "none", op=0.9)
    p.rect(-126, 42, -76, 53.4, WHEAT, "none", op=0.9)
    p.rect(-48, 42, -38, 53.4, WHEAT, "none", op=0.9)
    p.rect(-126, 54.6, -38, 66, WHEAT, "none", op=0.9)
    p.rect(-126, 53.4, -38, 54.6, "#8a6a4a", "none", op=0.9)
    p.text(-108, 56.6, "firebreak strip", 8, "#6b4524", italic=True)
    p.anchor(-82, 54, "rig the firebreak (Rocket)")
    # the hedges, farm gates in the gaps at x -88
    for z in (2, 36):
        p.rect(-126, z - 0.9, -91, z + 0.9, HEDGE, "none")
        p.rect(-85, z - 0.9, -49, z + 0.9, HEDGE, "none")
        p.rect(-43, z - 0.9, -38, z + 0.9, HEDGE, "none")
        p.line(-91, z, -89.5, z - 2.6, "#8a6a3a", 2)
        p.line(-85, z, -86.5, z - 2.6, "#8a6a3a", 2)
    p.text(-120, 0.0, "hedge (back line)", 8.5, HEDGE, anchor="start", italic=True)
    p.text(-120, 34.0, "hedge", 8.5, HEDGE, anchor="start", italic=True)
    # tracks: the headlands along the hedges, the farm track, the mill track
    p.rect(-88.5, 2.9, -38, 5.6, TRACK, "none")
    p.text(-56, 4.6, "headland track to the road →", 8, "#6a5a40", italic=True)
    p.rect(-89.5, 28, -86.5, 39, TRACK, "none")
    p.rect(-89.5, 37.6, -58, 40.4, TRACK, "none")
    p.text(-72, 39.4, "farm track to the mill", 8, "#6a5a40", italic=True)
    # 1 the farmhouse (burning roof), the kitchen garden, the woodpile
    p.rect(-94.5, 9, -85.5, 15, "#efe4cf", mp.WALL, 1.6)
    p.text(-90, 12.4, "farmhouse", 9, mp.WALL, "bold")
    p.light(-90, 13.6, big=True)
    p.text(-90, 16.8, "roof burning", 7.5, "#a04010", italic=True)
    p.line(-90.9, 9, -89.1, 9, "#b07a3a", 3)
    p.label(-104, 4.0, "1 Farmhouse", "")
    for x0, x1 in ((-96.5, -91.2), (-88.4, -85.5)):
        for k in range(3):
            p.rect(x0, 3.8 + k * 1.6, x1, 4.8 + k * 1.6, "#8aa060", "#6b7a40", 0.5)
    p.text(-99, 6.6, "kitchen garden", 7.5, "#4a6a34", anchor="end", italic=True)
    p.furn(-97.2, 10, -95.8, 14, "#a88458", label="", size=6)
    p.text(-96.5, 16.4, "woodpile, axe", 7.5, "#5a5048", italic=True)
    p.furn(-93.4, 7.4, -91.4, 8.2, "#a88458", label="", size=6)
    p.text(-93.4, 7.0, "bench", 7, "#5a5048", anchor="end", italic=True)
    p.circle(-85, 8.4, 0.6, "#8a6a4a", "#5a4030", 0.8)
    p.npc(-88, 0.6, "D")
    # 2 the yard: trough, pump, the empty pigsty, hens
    p.rect(-86, 16, -76, 28, YARD, "none")
    p.rect(-86.3, 16, -85.7, 28, "#a8a29a", mp.WALL, 0.8)
    p.rect(-76.3, 16, -75.7, 28, "#a8a29a", mp.WALL, 0.8)
    p.rect(-86.3, 27.7, -86.3 + 3.0, 28.3, "#a8a29a", mp.WALL, 0.8)
    p.rect(-83.3 + 3.0, 27.7, -75.7, 28.3, "#a8a29a", mp.WALL, 0.8)
    p.furn(-80.1, 19.6, -77.9, 20.4, "#8a9aa0", label="", size=6)
    p.text(-79, 18.8, "trough", 7.5, "#5a5048", italic=True)
    p.dot(-84.2, 18, 5, "#5a6a70")
    p.text(-84.2, 17.0, "pump", 7.5, "#5a5048", italic=True)
    p.rect(-80.5, 23.6, -76.3, 27.7, "#cbb594", "#6b4524", 1.0)
    p.text(-78.4, 25.4, "pigsty", 7.5, "#5a3a1a", "bold")
    p.text(-78.4, 26.8, "(empty: the pigs got out)", 6.5, "#5a3a1a", italic=True)
    for x, z in ((-83, 21), (-81.5, 24.5), (-84, 25.5)):
        p.npc(x, z, "N")
    p.label(-81, 31.2, "2 Farmyard", "")
    # 3 the barn and cart shed, the horse
    p.rect(-112, 14, -100, 22, "#d6c3a0", mp.WALL, 1.6)
    p.line(-100, 15, -100, 21, "#d6c3a0", 3.2)
    p.text(-99.2, 18.4, "open front", 7.5, "#5a3a1a", anchor="start", italic=True)
    p.furn(-110.6, 15, -107.6, 17.6, "#e8d890", label="hay", size=7)
    p.furn(-106.8, 15.4, -103.0, 17.4, "#a88458", label="hay wagon", size=6.5)
    p.rect(-111, 18.6, -107.6, 21.4, "none", "#6b4524", 0.8)
    p.npc(-109.3, 20, "O")
    p.furn(-104.6, 21.0, -101.4, 21.7, "#8a6a4a", label="", size=6)
    p.text(-103, 23.1, "harness pegs, plough", 7.5, "#5a5048", italic=True)
    p.label(-106, 11.6, "3 Barn and cart shed", "")
    # 4 the rick yard
    for x in (-111, -104):
        p.circle(x, 27, 2.4, "#e6c766", "#8a6a2a", 1.0)
        p.text(x, 27.3, "rick", 7.5, "#6a4a10")
    p.label(-107.5, 31.6, "4 Rick yard", "")
    # 5 the duck pond
    p.circle(-68, 22, 3.6, "#bcd7e6", "#4a7a96", 1.0)
    for a in range(0, 360, 40):
        r = math.radians(a)
        p.line(-68 + math.cos(r) * 3.6, 22 + math.sin(r) * 3.6, -68 + math.cos(r) * 4.4, 22 + math.sin(r) * 4.4, "#7d9a5a", 1.4)
    p.label(-68, 15.0, "5 Pond", "")
    # 6 the mill yard
    p.rect(-76, 40.4, -48, 53.4, YARD, "none", op=0.9)
    p.label(-43, 48.6, "6 Mill yard", "")
    p.circle(-62, 46, 4.2, "#c8c2b6", mp.WALL, 1.8)
    p.text(-62, 46.4, "windmill", 9, mp.WALL, "bold")
    p.circle(-62, 46, 4.6, "none", "#8a6a3a", 0.8, dash="2 2")
    p.line(-63.3, 50.4, -60.7, 50.4, "#b07a3a", 3)
    p.anchor(-62, 51, "climb the mill (door, ladder)")
    p.anchor(-61.4, 48.6, "turn the wind (gallery, 10 m up)", left=True)
    p.furn(-58.6, 48.6, -56.6, 50.4, "#e8e0c8", label="", size=6)
    p.text(-56.0, 49.2, "flour sacks", 7.5, "#5a5048", anchor="start", italic=True)
    p.furn(-55.2, 45.4, -52.4, 46.8, "#a88458", label="", size=6)
    p.text(-52.0, 46.4, "sack barrow", 7.5, "#5a5048", anchor="start", italic=True)
    p.circle(-67.2, 49.6, 1.0, "#a8a29a", mp.WALL, 0.8)
    p.text(-72.0, 51.0, "spare millstone", 7.5, "#5a5048", anchor="end", italic=True)
    p.furn(-71, 43, -68.6, 45, "#a88458", label="", size=6)
    p.text(-69.8, 46.6, "grain bins", 7.5, "#5a5048", italic=True)
    p.path([(-59, 41), (-58.5, 39.5), (-50, 39.4), (-40, 39.4)], "#9a8a6a", 1.2, "3 2", 0.9)
    p.text(-44, 42.0, "cart ruts (gone to the palace)", 7.5, "#6a5a40", italic=True)
    p.anchor(-52, 38, "lantern: mill", left=False)
    p.light(-52, 38)
    p.scale_bar(10)
    p.write("ch6-mill.svg", [
        ("anchor", "Gameplay spot (all kept where they are)"),
        ("npc:D", mp.NPC["D"][0]),
        ("npc:N", mp.NPC["N"][0]),
        ("npc:O", mp.NPC["O"][0]),
        ("warm", "Light: the burning farmhouse roof and the mill lantern (both existing)"),
        ("door", "Way in"),
    ], [
        "A working farm the family left an hour ago: the roof's on fire, the dog won't leave, the pigs have bolted, the hens don't care.",
        "The windmill is the fire team's climb. It gets a real door, a ladder up the south side to the gallery, a big brake lever where Thor turns the wind, and proper lattice sails instead of a plain cross (one mesh, still turning).",
        "The miller has gone to the palace with the flour: sacks by the door, an empty barrow, cart ruts heading north.",
        "The wheat is cut back round the farmstead and the mill yard, and tracks join them: the headland along the back hedge to the road, and a farm track through the hedge gate to the mill.",
        "New buildings: an open-fronted barn and cart shed with the farm horse, a rick yard, a stone pigsty in the yard, a pond.",
        "Budget: about 30 meshes after batching; no new lights.",
    ])


if __name__ == "__main__":
    mill()
