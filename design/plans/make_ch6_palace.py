"""Draws the Chapter 6 palace plan (design/ch6-palace-plan.md) as SVG.

Run:  python3 design/plans/make_ch6_palace.py
World metres: x east, z south (down the page), so north (behind the palace) is at the top.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_plans as mp  # noqa: E402

mp.NPC.update({
    "G": ("Home guard (scenery)", "#3a5aa8"),
    "V": ("Villager helping (scenery)", "#a07a4a"),
    "O": ("Messenger horse", "#6b4524"),
})
COBBLE = "#e4dccb"
STONE = "#b8b0a2"
TIMBER = "#c9a26e"
PZ = -165  # the palace centre


def Z(dz):
    return PZ + dz


def palace():
    p = mp.Plan("Chapter 6 — the Moonlit palace", "Area plan for approval · rebuilt in a hundred days after Chapter 4, and this time it holds · world metres, north at the top",
                -24, 24, -186, -132, 11.0, legend_w=430)
    p.rect(-24, -186, 24, -132, "#dfe8cc", "none")
    p.rect(-17, Z(-17), 17, Z(17), COBBLE, "none")
    # the gate square outside is done (village plan)
    p.rect(-14, -149, 14, -134, "#ece8dc", "#9a948a", 1.0, dash="4 3", op=0.9)
    p.text(0, -136.4, "gate square (already dressed with the village)", 9, "#7a746a", italic=True)
    p.anchor(6, -141, "lantern: gate", left=False)
    # walls and towers
    for x0, z0, x1, z1 in [(-16.8, Z(-16.8), 16.8, Z(-15.2)), (-16.8, Z(-16.8), -15.2, Z(16.8)), (15.2, Z(-16.8), 16.8, Z(16.8)),
                           (-16.8, Z(15.2), -4, Z(16.8)), (4, Z(15.2), 16.8, Z(16.8))]:
        p.rect(x0, z0, x1, z1, STONE, mp.WALL, 1.2)
    for cx, cz in [(-16, -16), (16, -16), (-16, 16), (16, 16), (-4, 16), (4, 16)]:
        p.rect(cx - 2, Z(cz) - 2, cx + 2, Z(cz) + 2, "#a8a092", mp.WALL, 1.4)
    # 1 the gatehouse: gates open, portcullis up
    p.line(-2, Z(16.8), -3.4, Z(18.6), "#6b4524", 3)
    p.line(2, Z(16.8), 3.4, Z(18.6), "#6b4524", 3)
    p.line(-2, Z(15.6), 2, Z(15.6), "#555", 1.4, "2 2")
    p.text(0, Z(20.6), "gates open · portcullis raised", 8, "#5a3a1a", italic=True)
    p.npc(-3.2, Z(19.8), "G")
    p.npc(3.2, Z(19.8), "G")
    p.label(-11, Z(21.6), "1 Gatehouse", "")
    # 2 the wall-walk and its stairs
    p.rect(-14, Z(11.5), 14, Z(13.8), TIMBER, "#6b4524", 1.0)
    p.text(0, Z(12.9), "wall-walk (6 m up)", 8, "#5a3a1a", "bold")
    for sx in (-13.5, 13.5):
        p.rect(sx - 1.0, Z(0), sx + 1.0, Z(11.5), "#d8c09a", "#6b4524", 1.0)
        for k in range(12):
            p.line(sx - 1.0, Z(0.5 + k * 0.95), sx + 1.0, Z(0.5 + k * 0.95), "#8a6a3a", 0.6)
    p.text(-13.5, Z(-1.2), "stairs up", 8, "#5a3a1a", italic=True)
    p.text(13.5, Z(-1.2), "stairs up", 8, "#5a3a1a", italic=True)
    for cx in (-11, -7, 7, 11):
        p.rect(cx - 0.6, Z(12.0), cx + 0.6, Z(14.4), "#4a4a50", "none")
    p.text(4.2, Z(10.8), "4 cannons, powder kegs, shot, gunners", 7.5, "#3a3a40", italic=True)
    p.npc(-9, Z(12.6), "G")
    p.npc(9, Z(12.6), "G")
    p.circle(0, Z(16), 0.9, "#f0a040", "#a0501a", 1.0)
    p.text(0, Z(21.9), "beacon + signal flags (gatehouse roof)", 7.5, "#8a4a10", italic=True)
    p.label(16.8 + 4.2, Z(9.0), "2 Wall-walk", "the view over the battle")
    # 3 the courtyard fountain
    p.circle(0, Z(5), 2.2, "#bcd7e6", "#4a7a96", 1.2)
    p.circle(0, Z(5), 0.6, "#d8d0e8", "#6a6a8a", 1.0)
    p.text(0, Z(8.4), "3 Moon fountain", 9, mp.WALL, "bold")
    # 4 the field kitchen (west)
    p.circle(-8.5, Z(0), 0.9, "#d27a3a", mp.WALL, 1.0)
    p.text(-8.5, Z(-1.6), "soup cauldron", 7.5, "#7a3a1a", italic=True)
    for z in (Z(3.0), Z(6.0)):
        p.furn(-11.2, z - 0.5, -5.8, z + 0.5, "#a88458", label="", size=6)
    p.text(-8.5, Z(8.0), "trestle tables, bread, blankets", 7.5, "#5a5048", italic=True)
    p.furn(-6.4, Z(-1.0), -4.8, Z(0.0), "#8a6a4a", label="", size=6)
    p.npc(-7, Z(0.8), "V")
    p.npc(-10, Z(1.4), "V")
    p.text(-8.5, Z(9.6), "4 Field kitchen", 9, mp.WALL, "bold")
    # 5 the muster ground (east)
    for z in (Z(-1), Z(2.5)):
        p.dot(9.0, z, 6, "#c8a050")
        p.dot(11.0, z, 6, "#c8a050")
    p.text(10, Z(4.4), "straw dummies", 7.5, "#5a5048", italic=True)
    p.furn(5.4, Z(6.6), 8.4, Z(7.4), "#8a6a4a", label="", size=6)
    p.text(6.9, Z(8.6), "weapon racks", 7.5, "#5a5048", italic=True)
    p.rect(10.2, Z(5.6), 12.6, Z(8.8), "#cbb594", "#6b4524", 0.8)
    p.text(11.4, Z(10.0), "powder store", 7.5, "#5a3a1a", italic=True)
    p.npc(7, Z(1), "G")
    p.text(10.0, Z(-2.6), "5 Muster ground", 9, mp.WALL, "bold")
    # 6 the keep
    p.rect(-10, Z(-13.5), 10, Z(-4.5), "#d8d0c0", mp.WALL, 2.0)
    p.text(0, Z(-9.4), "THE KEEP", 11, mp.WALL, "bold")
    for sx in (-8.5, 8.5):
        p.circle(sx, Z(-11), 2.2, "#c8c0b0", mp.WALL, 1.4)
    p.rect(-2.4, Z(-4.5), 2.4, Z(-2.6), "#d8d0c0", mp.WALL, 0.8)
    p.text(0, Z(-3.2), "steps", 7, mp.WALL, italic=True)
    p.npc(-2.8, Z(-3.4), "G")
    p.npc(2.8, Z(-3.4), "G")
    p.text(0, Z(-1.6), "door guards, banners, planters", 7.5, "#5a5048", italic=True)
    p.label(0, Z(-15.8), "6 The keep", "")
    # 7 the builders' corner (west of the keep)
    p.rect(-14.8, Z(-14.6), -10.6, Z(-5.4), "#e6dcc4", "#8a6a3a", 0.8, dash="3 2")
    for k in range(3):
        p.rect(-14.2, Z(-13.6 + k * 2.6), -12.6, Z(-12.4 + k * 2.6), "#c8c0b0", mp.WALL, 0.6)
    p.line(-10.6, Z(-13), -6.3, Z(-13), "#8a6a3a", 2, "2 2")
    p.text(-12.7, Z(-4.4), "7 Builders' corner", 9, mp.WALL, "bold")
    p.text(-12.7, Z(-3.2), "stone blocks, mortar, scaffold on the tower", 7, "#5a5048", italic=True)
    # 8 the messenger stable (east of the keep)
    p.rect(10.6, Z(-14.6), 14.8, Z(-5.4), "#d6c3a0", mp.WALL, 1.0)
    p.npc(12.7, Z(-12), "O")
    p.npc(12.7, Z(-8.8), "O")
    p.text(12.7, Z(-4.4), "8 Messenger stable", 9, mp.WALL, "bold")
    p.scale_bar(5)
    p.write("ch6-palace.svg", [
        ("anchor", "Gameplay spot (kept where it is)"),
        ("npc:G", mp.NPC["G"][0]),
        ("npc:V", mp.NPC["V"][0]),
        ("npc:O", mp.NPC["O"][0]),
        ("door", "Way in"),
    ], [
        "The palace was flattened in Chapter 4 and rebuilt in a hundred days. Today it's the safe place everyone runs to, and it holds.",
        "The gate stands open for the villagers you lead up, with the portcullis raised and two home guards.",
        "New: you can climb to the wall-walk by stairs in either corner and stand where the opening camera stood, looking over the whole battle. Cannons, powder kegs, shot and gunners line it; a beacon and signal flags sit on the gatehouse roof.",
        "Inside, the courtyard is busy: a field kitchen with water barrels for the villagers (west), the home guard's muster ground (east), and a moon fountain in the middle that keeps the path from the gate to the keep clear.",
        "Behind, the builders haven't quite finished: stone blocks and a scaffold still on one tower. On the other side, the messenger horses wait.",
        "Budget: about 40 meshes after batching; no new lights (the cauldron and the beacon glow).",
    ])


if __name__ == "__main__":
    palace()
