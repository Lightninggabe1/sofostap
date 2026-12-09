"""Draws the Chapter 6 Wilden camp plan (design/ch6-camp-plan.md) as SVG.

Run:  python3 design/plans/make_ch6_camp.py
World metres: x east, z south (down the page), so north (the fields) is at the top.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_plans as mp  # noqa: E402

mp.NPC.update({
    "W": ("Wilden guard on a beat (cone = what he sees)", "#4f7a2e"),
    "C": ("Catapult crew", "#7a5a2e"),
    "Z": ("Wilden asleep (scenery)", "#8aa070"),
    "K": ("Resin cook (scenery)", "#a0662e"),
})
FOREST = "#cfdcc0"
MUD = "#e2d3bb"
TENT = "#d9e7c4"
PALIS = "#5d7d44"


def tree(p, x, z, r=2.0, fill="#9cc47e"):
    p.circle(x, z, r, fill, "#5d7d44", 0.7, op=0.85)


def cone(p, x, z, yaw_deg, rng=9.0):
    import math
    a0 = math.radians(yaw_deg - 47)
    a1 = math.radians(yaw_deg + 47)
    pts = [(x, z)] + [(x + math.sin(a) * rng, z - math.cos(a) * rng) for a in [a0 + (a1 - a0) * k / 8 for k in range(9)]]
    d = " ".join(f"{p.X(px):.1f},{p.Z(pz):.1f}" for px, pz in pts)
    p.add(f'<polygon points="{d}" fill="#e8c34a" fill-opacity="0.22" stroke="#c9a227" stroke-width="0.6"/>')


def camp():
    p = mp.Plan("Chapter 6 — the Wilden camp", "Area plan for approval · in the forest edge, everything grown not made · world metres, north (the fields) at the top",
                -106, 66, 104, 184, 5.6, legend_w=400)
    p.rect(-106, 104, 66, 184, FOREST, "none")
    p.rect(-106, 104, 66, 112, "#e6e0b4", "none")
    p.text(-80, 107.5, "the wheat (fields)", 9, "#7a6a30", italic=True)
    p.line(-106, 112, 66, 112, "#5d7d44", 1.5, "6 3")
    p.text(30, 113.8, "treeline", 8.5, "#4a6a34", italic=True)
    # the camp clearing, a thorn palisade round it with three ways in
    p.rect(-60, 118, 60, 180, MUD, "none", rx=14)
    p.path([(-60, 128), (-60, 180), (60, 180), (60, 132)], PALIS, 3.2, None, 0.9)
    p.path([(-60, 118), (-14, 118)], PALIS, 3.2, None, 0.9)
    p.path([(-6, 118), (6, 118)], PALIS, 0.1, None, 0.0)
    p.path([(14, 118), (60, 118), (60, 122)], PALIS, 3.2, None, 0.9)
    p.text(-36, 183, "thorn palisade (low, burning later)", 8.5, PALIS, italic=True)
    p.text(-66, 124, "west gap", 8.5, PALIS, italic=True, anchor="end")
    p.text(64, 128, "east gap", 8.5, PALIS, italic=True, anchor="start")
    # the road in, the parade arch
    p.rect(-3, 104, 3, 184, "#d8c7a6", "none")
    p.rect(-7, 116.5, -5, 119.5, "#8a6a3a", mp.WALL, 0.8)
    p.rect(5, 116.5, 7, 119.5, "#8a6a3a", mp.WALL, 0.8)
    p.line(-6, 118, 6, 118, "#c07a9a", 4)
    p.label(0, 110, "1 Parade arch", "")
    # the parade ground and the float's berth
    p.circle(0, 138, 13, "#d6c6a6", "#a08a64", 1.0, dash="4 3")
    p.label(0, 138, "2 Parade ground", "the float's berth: roots torn up")
    for x in (-12, -6, 6, 12):
        p.dot(x, 124, 3.5, "#c07a9a")
        p.dot(x, 152, 3.5, "#c07a9a")
    p.text(17, 124, "leaf banners", 8, "#a0507a", italic=True, anchor="start")
    # catapult yard along the north edge
    for i, (x, z) in enumerate([(-44, 126), (12, 130), (52, 124)]):
        p.rect(x - 2.3, z - 2.5, x + 2.3, z + 2.5, "#b08a5a", mp.WALL, 1.2)
        p.text(x, z, "catapult", 7.5, "#fff")
        p.npc(x - 1.6, z - 2.0, "C")
        p.npc(x + 1.6, z - 2.0, "C")
        p.dot(x + 4.2, z + 1.5, 5, "#f08a2a", "#a0501a")
        p.dot(x + 5.2, z + 2.6, 4, "#f08a2a", "#a0501a")
    p.label(-30, 131.5, "3 Catapult yard", "glowing resin gourds piled by each")
    # the drum stage
    p.rect(-31.5, 146.5, -20.5, 153.5, "#b9824f", mp.WALL, 1.4)
    for k in range(4):
        p.circle(-29.6 + k * 2.4, 150.8, 0.9, "#d8c08a", "#6b4524", 1.0)
    p.anchor(-26, 145.8, "cut the drumskins")
    p.anchor(-30, 147.0 - 2.2, "note: drum orders", left=True)
    p.label(-26, 157.5, "4 Drum stage", "")
    p.furn(-35, 148, -33, 152, "#a88458", label="", size=7)
    p.text(-38.5, 152.5, "spare drums", 7.5, "#5a5048", anchor="end")
    # Hask's grand tent: front door north (guarded), back flap south
    p.rect(22, 155.5, 34, 164.5, TENT, "#5d7d44", 1.8)
    p.line(27.1, 155.5, 28.9, 155.5, "#b07a3a", 3)
    p.line(31.1, 164.5, 32.9, 164.5, "#b07a3a", 3, "2 2")
    p.label(28, 152.2, "5 Hask's grand tent", "")
    p.text(37.5, 166.5, "back flap", 8, "#8a5a2a", italic=True)
    p.furn(26.6, 161.2, 29.4, 162.4, "#8a6a4a", label="table", size=7)
    p.anchor(28, 160.0, "the parade plan")
    p.circle(24.6, 158.4, 1.4, "#bcd7e6", "#4a7a96", 1)
    p.text(24.6, 158.4, "mirror", 6.5)
    p.furn(31.6, 162.4, 33.4, 164.0, "#9a7a5a", label="throne", size=6.5)
    p.anchor(30.5, 158.5, "note: seating plan")
    p.npc(26.0, 154.0, "W")
    cone(p, 26.0, 154.0, 0, 9)
    # the resin cookery
    p.circle(48, 146, 1.8, "#d27a3a", mp.WALL, 1.2)
    p.light(48, 146, big=True)
    for k in range(5):
        import math
        a = k * math.tau / 5
        p.circle(48 + math.cos(a) * 3.0, 146 + math.sin(a) * 3.0, 0.5, "#c9a24a", "#6b4524", 0.8)
    p.furn(53, 141, 56, 142, "#a88458", label="", size=7)
    p.text(57, 139.6, "drying racks", 7.5, "#5a5048", anchor="start")
    p.npc(45, 149.5, "K")
    p.npc(51, 149, "K")
    p.anchor(45, 141, "note: recipe", left=True)
    p.label(48, 154.5, "6 Resin cookery", "")
    # the sleeping lines
    for k in range(6):
        x = -16 + k * 4.4
        p.rect(x - 1.6, 166, x + 1.6, 172, "#d0dfb0", "#7d9a5a", 0.8)
        p.npc(x - 0.6, 169, "Z")
        p.npc(x + 0.7, 169.5, "Z")
    p.circle(-5, 175, 1.2, "#d27a3a", mp.WALL, 0.8)
    p.text(-5, 177.5, "campfire (out)", 7.5, "#6a645c", italic=True)
    p.label(-6, 162.5, "7 Sleeping lines", "lean-tos of leaves over moss beds")
    p.anchor(-42, 168, "note: letter home", left=True)
    p.rect(-46, 165, -38, 171, "#d0dfb0", "#7d9a5a", 0.8)
    # the forest team's way in: ferns, the pine, the mud bank
    p.rect(-104, 110, -88, 124, "#b9d3a0", "#7d9a5a", 0.8, dash="3 3")
    p.label(-96, 128, "8 Fern hide", "the forest team starts here")
    p.anchor(-88, 106, "lantern: forest", left=True)
    p.light(-88, 106.5)
    p.anchor(-86, 122, "note: muddy page", left=True)
    p.circle(-56, 120, 3.4, "#6f9a62", "#3d5a30", 1.2)
    p.text(-56, 120, "pine", 8, "#fff", "bold")
    p.anchor(-53.6, 118.6, "Hedwig's lookout")
    p.label(-56, 113.5, "", "")
    p.rect(-39, 110, -29, 118, "#a88a6a", "#6b4524", 0.8)
    p.anchor(-34, 111, "mudslide")
    p.label(-34, 108, "9 Mud bank", "")
    # cover along the sneaking routes
    for x, z, w, d in [(-78, 118, 3, 2), (-68, 124, 3, 2), (-50, 136, 2.5, 2), (-38, 140, 3, 1.5),
                       (-24, 162, 3, 2), (8, 160, 2.5, 2), (16, 172, 3, 1.5), (38, 172, 2.5, 2), (40, 160, 2, 2)]:
        p.rect(x - w / 2, z - d / 2, x + w / 2, z + d / 2, "#8fae6e", "#4f7a2e", 0.8)
    p.text(-44, 143.5, "cover: log piles, leaf heaps, gourd stacks", 8, "#4f7a2e", italic=True, anchor="start")
    # sneaking routes
    p.path([(-96, 117), (-80, 121), (-66, 126), (-56, 123)], "#2f9e5b", 3.5, "6 4", 0.75)
    p.path([(-66, 126), (-52, 136), (-40, 142), (-30, 145)], "#2f9e5b", 3.5, "6 4", 0.75)
    p.path([(-40, 142), (-36, 160), (-24, 163), (-6, 178), (16, 174), (32, 168), (32, 164.5)], "#2f9e5b", 3.5, "6 4", 0.75)
    p.path([(32, 165), (40, 176), (58, 160), (60, 140)], "#2f9e5b", 2.5, "2 4", 0.5)
    p.path([(28, 156), (10, 150), (-20, 140), (-34, 118)], "#1f6fb0", 3, "6 4", 0.7)
    p.text(-6, 146.5, "Lasagna's dash to the bank (after the plan)", 8, "#1f6fb0", italic=True)
    # guard beats (existing, unchanged)
    for (sx, sz), pts, yaw in [((-40, 140), [(-40, 140), (-10, 140)], 90), ((-14, 158), [(-14, 158), (-14, 174)], 180),
                               ((14, 150), [(14, 150), (14, 168), (40, 168)], 180), ((40, 156), [(40, 156), (40, 136)], 0),
                               ((20, 154), [(20, 154), (36, 154)], 90)]:
        p.path(pts, "#4f7a2e", 1.6, "3 3", 0.8)
        cone(p, sx, sz, yaw, 9)
        p.npc(sx, sz, "W")
    # glowing mushrooms along the paths (no real lights)
    for x, z in [(-20, 130), (-10, 156), (10, 156), (20, 140), (36, 150), (-40, 156), (40, 140)]:
        p.dot(x, z, 3, "#b6f06a", "#5a8a2a")
    p.scale_bar(20)
    p.write("ch6-camp.svg", [
        ("anchor", "Gameplay spot (all kept where they are)"),
        ("walk", "Sneaking routes past the beats (green)"),
        ("npc:W", mp.NPC["W"][0]),
        ("npc:C", mp.NPC["C"][0]),
        ("npc:K", mp.NPC["K"][0]),
        ("npc:Z", mp.NPC["Z"][0]),
        ("warm", "Real light: the cookery fire, the tent, the forest lantern"),
        ("door", "Way in"),
    ], [
        "One idea runs through the camp: Wilden grows everything. Tents are woven leaves on bent saplings, drums are hollow logs with leaf skins, lamps are glowing mushrooms, the palisade is a thorn hedge.",
        "It's a stealth space, so it's built around sight lines. Cover (log piles, leaf heaps, gourd stacks) sits where the sneaking routes cross the guard beats, so there's always a next hiding place.",
        "Hask's tent gets a guarded front door on the parade ground and an unguarded back flap. You choose: take out the door guard, or go round through the sleeping lines.",
        "The parade ground is where the Grand Bloom stood before the march: a torn-up root hollow, leaf banners and an arch of seed pods over the road.",
        "The catapult yard faces the fields, with glowing resin gourds piled beside each catapult, so you can see what's being thrown at the village.",
        "Budget: about 100 meshes after merging; 2 new real lights (cookery, tent). The mushrooms glow without lights.",
    ])


if __name__ == "__main__":
    camp()
