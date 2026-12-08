"""Draws the Chapter 6 village plan (design/ch6-village-plan.md) as SVG.

Run:  python3 design/plans/make_ch6_village.py
World metres: x east, z south (down the page), so north (the palace) is at the top.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_plans as mp  # noqa: E402

mp.NPC.update({
    "V": ("Villager (waiting to be led out)", "#c0782a"),
    "H": ("Home guard (wounded, then healed)", "#37474f"),
    "E": ("Evacuated villager, waiting safe", "#7d9a3a"),
})
GRASS = "#dde7cf"
COBBLE = "#d6d0c6"
ROAD = "#e3d6bf"
HOUSE = "#efe2cc"
ROOM = "#f6dcc4"
CHAPEL = "#e6e0ee"
GREEN = "#c9deb0"
ORCH = "#d3e3bd"


def house(p, cx, cz, w, d, yaw_deg, name=None, door=True, fill=HOUSE):
    """A cottage footprint (closed or enterable). yaw 0: door on the south (+z) side."""
    swap = yaw_deg in (90, -90, 270)
    hw, hd = (d / 2, w / 2) if swap else (w / 2, d / 2)
    p.rect(cx - hw, cz - hd, cx + hw, cz + hd, fill, mp.WALL, 1.4)
    if door:
        if yaw_deg == 0:
            p.line(cx - 0.9, cz + hd, cx + 0.9, cz + hd, "#b07a3a", 3)
        elif yaw_deg == 180:
            p.line(cx - 0.9, cz - hd, cx + 0.9, cz - hd, "#b07a3a", 3)
        elif yaw_deg == -90:
            p.line(cx - hw, cz - 0.9, cx - hw, cz + 0.9, "#b07a3a", 3)
    if name:
        p.text(cx, cz, name, 9, "#5a5048")


def tree(p, x, z, r=2.2, fill="#9cc47e"):
    p.circle(x, z, r, fill, "#5d7d44", 0.8, op=0.9)


def village():
    p = mp.Plan("Chapter 6 — Glenwood Village", "Area plan for approval · storm morning, being evacuated · world metres, north (the palace) at the top",
                -72, 72, -152, -48, 6.4, legend_w=380)
    # ground
    p.rect(-72, -152, 72, -48, GRASS, "none")
    p.rect(-72, -46, 72, -38, "#bcd7e6", "none")  # the stream
    p.text(-40, -42, "the stream", 10, "#4a7a96", italic=True)
    p.rect(-5, -48, 5, -38, "#cfc3ad", mp.WALL, 0.8)
    p.text(0, -43, "bridge", 9)
    # palace wall and gate square
    p.rect(-72, -152, 72, -149, "#c9b49a", mp.WALL, 1.2)
    p.text(-40, -150.5, "palace south wall", 9, "#5a4a3a")
    p.rect(-14, -149, 14, -134, COBBLE, "#9a9184", 0.8)
    p.label(-29, -143, "1 Gate square", "safe point: the evacuees gather")
    # roads
    p.rect(-3, -134, 3, -48, ROAD, "none")
    p.rect(-50, -92.25, 50, -87.75, COBBLE, "none")
    p.text(30, -90, "the lane (moved 6 m north)", 8.5, "#6a645c", italic=True)
    p.label(9.5, -128, "2 High street", "")
    # gate square dressing
    p.furn(-11, -146, -6, -143.5, "#c9a77c", label="cart")
    p.furn(6, -147, 10, -144.5, "#c9a77c", label="cart")
    p.furn(-4.5, -139, -1.5, -137.8, label="table")
    p.npc(-3, -136.6, "S")
    for i, (x, z) in enumerate([(-10, -140), (-8.5, -138.5), (-11.5, -137), (8, -141), (10, -139), (11, -141.5), (-7, -141.5), (9, -137)]):
        p.npc(x, z, "E")
    p.anchor(6, -141, "lantern: gate")
    p.light(6, -141.5)
    # high-street houses (closed) + stalls
    for cx, cz, yaw in [(-12, -122, 0), (14, -124, 0)]:
        house(p, cx, cz, 7, 5.5, yaw)
    for z in (-82, -76):
        p.furn(-8.5, z, -5.5, z + 3, "#e7c9a0", label="stall")
    p.furn(5.5, -74, 8.5, -71, "#e7c9a0", label="stall")
    p.furn(4.5, -66, 9, -63.5, "#a98258", label="tipped cart")
    p.text(-14, -79, "abandoned market:", 8.5, "#6a645c", italic=True)
    p.text(-14, -76.5, "apples spilt, bunting", 8.5, "#6a645c", italic=True)
    # the green, north of the moved lane
    p.rect(-31, -104, -9, -93, GREEN, "#7d9a5a", 1.0, rx=8)
    p.label(-38, -96.5, "3 The green", "")
    p.circle(-20, -98, 1.2, "#bfb6a6", mp.WALL, 1.2)
    p.text(-20, -98, "well", 8)
    p.furn(-14.5, -102.5, -12, -102, "#a98258", label="")
    p.text(-13, -101, "notice board", 8, "#5a5048")
    for x, z in [(-26, -100), (-17, -101), (-24, -95)]:
        p.furn(x - 1.1, z - 0.6, x + 1.1, z + 0.6, "#e8d9a8")
        p.npc(x, z, "H")
    p.text(-27, -102.6, "straw beds", 8, "#6a645c", italic=True)
    p.npc(-22, -97, "V")
    p.anchor(-11, -94, "lantern: green")
    p.light(-11, -94.6)
    p.anchor(-20, -96.4, "bucket chain")
    p.path([(-20, -97), (-9, -95), (14, -95), (19, -105), (22, -111)], "#2a7fb8", 2.5, "2 5", 0.8)
    p.text(4, -97.6, "buckets pass to the chapel", 8, "#2a7fb8", italic=True)
    # enterable rooms
    p.rect(-18, -111, -10, -105, ROOM, mp.WALL, 1.6)
    p.line(-14.9, -105, -13.1, -105, "#b07a3a", 3)
    p.label(-14, -116.5, "4 Family cottage", "")
    p.furn(-17.6, -110.6, -16, -109, "#8a6a4a", label="", size=7)
    p.text(-16.8, -108.4, "hearth", 7)
    p.furn(-15.4, -109.4, -13.4, -108.2, label="")
    p.text(-12, -110.2, "beds", 7)
    p.furn(-12.6, -110.6, -10.4, -109.6, "#d9b98f")
    p.npc(-15.5, -107.5, "V")
    p.anchor(-15.5, -109.5, "note: diary", left=True)
    # weaver
    p.rect(-42, -107, -34, -101, ROOM, mp.WALL, 1.6)
    p.line(-38.9, -101, -37.1, -101, "#b07a3a", 3)
    p.label(-38, -113.5, "5 Weaver's", "")
    p.furn(-41.5, -106.5, -38.5, -104.5, "#c4a27a", label="loom", size=7)
    p.furn(-36.5, -106.6, -34.4, -105.6, label="cloth", size=7)
    p.npc(-39, -103, "V")
    # bakery
    p.rect(12, -87, 20, -81, ROOM, mp.WALL, 1.6)
    p.line(15.1, -87, 16.9, -87, "#b07a3a", 3)
    p.label(16, -77.5, "6 Bakery", "")
    p.furn(12.4, -82.4, 15, -81.4, "#a07050", label="oven", size=7)
    p.light(13.7, -83)
    p.furn(16, -85.5, 19.5, -84.6, label="counter", size=7)
    p.npc(17.5, -85, "V")
    # smithy
    p.rect(-34.5, -83.5, -25.5, -76.5, ROOM, mp.WALL, 1.6)
    p.line(-30.9, -83.5, -29.1, -83.5, "#b07a3a", 3)
    p.label(-30, -72.5, "7 Smithy", "")
    p.furn(-34, -79, -32, -77, "#a05a3a", label="forge", size=7)
    p.light(-33, -78)
    p.furn(-30, -79.5, -28.8, -78.8, "#6a6a6a", label="", size=7)
    p.text(-28, -80.3, "anvil", 7)
    p.npc(-31, -77.5, "V")
    # the chapel, turned to face the high street, in a walled churchyard
    p.rect(18, -123, 43, -101, "#e9e4d8", "#8a8174", 1.2, dash="5 3")
    p.line(18, -113.5, 18, -110.5, "#e9e4d8", 4)
    p.rect(22, -117, 38, -107, CHAPEL, mp.WALL, 1.8)
    p.rect(19.6, -113.6, 22, -110.4, "#c7bfb0", mp.WALL, 1.2)
    p.line(22, -112.9, 22, -111.1, "#b07a3a", 3)
    p.label(31, -127, "8 Chapel + churchyard", "turned to face the street")
    for i in range(4):
        p.furn(25 + i * 3, -115.5, 26.6 + i * 3, -113.4, "#b9824f")
        p.furn(25 + i * 3, -110.6, 26.6 + i * 3, -108.5, "#b9824f")
    p.furn(36, -113, 37.4, -111, "#e8e0c8", label="", size=7)
    p.npc(30, -112, "V")
    p.text(21, -115, "bell tower", 7)
    p.light(30, -111.5, big=True)
    p.text(33, -104.3, "roof fire", 8, "#b04a1a", italic=True)
    for x, z in [(39.5, -120), (40.8, -104.5), (20.5, -120.5)]:
        tree(p, x, z, 1.8, "#6f9a62")
    for x, z in [(24, -120.8), (27, -121), (30, -120.6), (33, -121)]:
        p.rect(x - 0.4, z - 0.3, x + 0.4, z + 0.3, "#b8b2a6", "#7d776c", 0.6)
    # the orchard and beehives
    p.rect(-70, -114, -46, -92, ORCH, "#8aa36a", 1.0, dash="4 3")
    p.label(-58, -118, "9 Orchard + beehives", "")
    for i in range(3):
        for j in range(3):
            tree(p, -66 + i * 7, -110 + j * 7, 2.0)
    for x in (-52, -49.5):
        p.furn(x - 0.6, -96.4, x + 0.6, -95.2, "#e5c34a")
    p.text(-50.5, -93.6, "hives", 7.5)
    p.npc(-52, -100, "V")
    # the east barricade toward the ford
    p.label(52, -60, "10 East barricade", "raiders come up from the ford")
    for x0 in (30, 38, 52):
        p.furn(x0, -69.5, x0 + 6, -67.5, "#a98258", label="cart / crates", size=7)
    p.path([(66, -54), (60, -62), (48, -68), (46, -80)], "#c0392b", 3, "6 4", 0.7)
    p.text(64, -50, "raid route", 8.5, "#c0392b", italic=True)
    p.npc(44, -71, "S")
    p.npc(49, -71.5, "S")
    p.npc(40, -96, "V")
    # gardens and washing lines south of the lane
    p.rect(-46, -70, -21, -54, "#e2e8c9", "#a5b07a", 0.8, dash="3 3")
    p.label(-33.5, -50.5, "11 Vegetable plots", "washing lines, a scarecrow")
    for z in (-67, -62, -57):
        p.line(-44, z, -23, z, "#a5b07a", 2)
    # closed cottages around
    for cx, cz, yaw in [(-36, -120, 0), (-48, -84, 180), (46, -122, 0), (36, -80, 180), (-16, -72, 180),
                        (52, -80, 180), (-56, -128, 0), (60, -104, -90)]:
        house(p, cx, cz, 7, 5.5, yaw)
    p.text(52, -77, "(moved off the lane)", 7.5, "#6a645c", italic=True)
    p.text(46, -126.5, "burning", 8, "#b04a1a", italic=True)
    p.light(46, -122)
    # evacuation walk
    p.path([(-15.5, -104), (-8, -93), (-8, -90), (-1.5, -90), (-1.5, -134), (-8, -139)], "#2f9e5b", 4, "6 4", 0.7)
    p.text(-17, -70, "(moved off the smithy)", 7.5, "#6a645c", italic=True)
    p.text(-1, -100, "", 8)
    p.scale_bar(20)
    p.write("ch6-village.svg", [
        ("zone:cosy", "Rooms you can walk into"),
        ("zone:out", "Open ground"),
        ("anchor", "Gameplay spot (kept)"),
        ("walk", "Villagers' walk to the gate (on the road only)"),
        ("warm", "Real light: lanterns, forge, oven, fires"),
        ("door", "Doorway"),
        ("npc:V", mp.NPC["V"][0]),
        ("npc:E", mp.NPC["E"][0]),
        ("npc:H", mp.NPC["H"][0]),
        ("npc:S", "Home guard on duty"),
    ], [
        "Every space has one job tonight: getting everyone out. The focal point of the village is the green and its well, which is where the bucket chain starts.",
        "Fixes: the lane ran straight across the green. It moves 6 m north, so the green sits between the lane and the family cottage's front door. One cottage moves off the lane.",
        "The chapel turns to face the high street, behind a low churchyard wall. The bucket chain runs from the well to its burning roof.",
        "People you lead out walk the road to the gate square and stay there, so you can see the village filling the square, instead of vanishing.",
        "Each room gets a kit of 5–10 props: hearth, beds, loom, oven, forge, pews. No random scatter. Shutters closed against the storm. Wilden's 'bunting is encouraged' bunting hangs over the market.",
        "Budget: about 120 meshes after merging, plus 2 new real lights (forge, oven). The lanterns and fires are already counted.",
    ])


if __name__ == "__main__":
    village()
