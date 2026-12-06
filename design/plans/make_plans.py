"""Draws the Chapter 5 showcase floor plans as SVG (design/ch5-architecture-plan.md, step 2).

Run:  python3 design/plans/make_plans.py
Coordinates are the game's world metres: x to the right (east), z down the page (south),
so north is at the top. The control room uses metres from the tower's centre.
"""
import math
import os

OUT = os.path.dirname(os.path.abspath(__file__))

ZONE = {"grand": "#f3e6c8", "cosy": "#f6dcc4", "cold": "#d9e4ec", "corr": "#ece8e0", "out": "#dfe6d8"}
INK = "#2b2a28"
WALL = "#3a3631"


class Plan:
    def __init__(self, title, sub, x0, x1, z0, z1, s, legend_w=330):
        self.x0, self.x1, self.z0, self.z1, self.s = x0, x1, z0, z1, s
        self.ml, self.mt = 70, 120
        self.w = int((x1 - x0) * s) + self.ml + 40 + legend_w
        self.h = int((z1 - z0) * s) + self.mt + 90
        self.lx = int((x1 - x0) * s) + self.ml + 40
        self.parts = []
        self.legend = []
        self.notes = []
        self.title, self.sub = title, sub

    def X(self, x):
        return self.ml + (x - self.x0) * self.s

    def Z(self, z):
        return self.mt + (z - self.z0) * self.s

    def add(self, s):
        self.parts.append(s)

    # ---- shapes, in world metres
    def rect(self, x0, z0, x1, z1, fill="none", stroke=INK, sw=1.0, dash=None, op=1.0, rx=0):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.add(f'<rect x="{self.X(min(x0,x1)):.1f}" y="{self.Z(min(z0,z1)):.1f}" width="{abs(x1-x0)*self.s:.1f}" '
                 f'height="{abs(z1-z0)*self.s:.1f}" rx="{rx}" fill="{fill}" fill-opacity="{op}" stroke="{stroke}" stroke-width="{sw}"{d}/>')

    def circle(self, x, z, r, fill="none", stroke=INK, sw=1.0, dash=None, op=1.0):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.add(f'<circle cx="{self.X(x):.1f}" cy="{self.Z(z):.1f}" r="{r*self.s:.1f}" fill="{fill}" fill-opacity="{op}" '
                 f'stroke="{stroke}" stroke-width="{sw}"{d}/>')

    def dot(self, x, z, px, fill, stroke="none"):
        self.add(f'<circle cx="{self.X(x):.1f}" cy="{self.Z(z):.1f}" r="{px}" fill="{fill}" stroke="{stroke}" stroke-width="1"/>')

    def line(self, x0, z0, x1, z1, stroke=INK, sw=1.0, dash=None, op=1.0):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.add(f'<line x1="{self.X(x0):.1f}" y1="{self.Z(z0):.1f}" x2="{self.X(x1):.1f}" y2="{self.Z(z1):.1f}" '
                 f'stroke="{stroke}" stroke-width="{sw}" stroke-opacity="{op}" stroke-linecap="round"{d}/>')

    def path(self, pts, stroke, sw=3.0, dash=None, op=0.8):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        p = " ".join(f"{self.X(x):.1f},{self.Z(z):.1f}" for x, z in pts)
        self.add(f'<polyline points="{p}" fill="none" stroke="{stroke}" stroke-width="{sw}" stroke-opacity="{op}" '
                 f'stroke-linejoin="round" stroke-linecap="round"{d}/>')

    def text(self, x, z, t, size=12, fill=INK, weight="normal", anchor="middle", italic=False):
        st = ' font-style="italic"' if italic else ""
        t = str(t).replace("&", "&amp;")
        self.add(f'<text x="{self.X(x):.1f}" y="{self.Z(z):.1f}" font-size="{size}" fill="{fill}" font-weight="{weight}" '
                 f'text-anchor="{anchor}" dominant-baseline="middle"{st}>{t}</text>')

    def label(self, x, z, name, sub=""):
        self.text(x, z, name, 14, INK, "bold")
        if sub:
            self.text(x, z + 15 / self.s, sub, 10.5, "#6a645c", italic=True)

    # ---- walls: a run of segments with gaps for doors. Gaps are (from, to) along the wall.
    def wall(self, x0, z0, x1, z1, t=0.8, gaps=(), windows=()):
        along_x = abs(z1 - z0) < 1e-6
        a0, a1 = (x0, x1) if along_x else (z0, z1)
        if a0 > a1:
            a0, a1 = a1, a0
        cuts = sorted(gaps)
        cur = a0
        segs = []
        for g0, g1 in cuts:
            if g0 > cur:
                segs.append((cur, g0))
            cur = max(cur, g1)
        if cur < a1:
            segs.append((cur, a1))
        for s0, s1 in segs:
            if along_x:
                self.rect(s0, z0 - t / 2, s1, z0 + t / 2, WALL, WALL, 0.5)
            else:
                self.rect(x0 - t / 2, s0, x0 + t / 2, s1, WALL, WALL, 0.5)
        for g0, g1 in cuts:  # door swing hint
            if along_x:
                self.line(g0, z0, g1, z0, "#b07a3a", 1.2, "3 3")
            else:
                self.line(x0, g0, x0, g1, "#b07a3a", 1.2, "3 3")
        for w0, w1 in windows:
            if along_x:
                self.rect(w0, z0 - t / 2, w1, z0 + t / 2, "#9fd0ea", "#4a86a8", 0.8)
            else:
                self.rect(x0 - t / 2, w0, x0 + t / 2, w1, "#9fd0ea", "#4a86a8", 0.8)

    # ---- symbols
    def anchor(self, x, z, t, left=False):
        X, Y = self.X(x), self.Z(z)
        if left:
            self.add(f'<path d="M{X:.1f},{Y-7:.1f} L{X+7:.1f},{Y:.1f} L{X:.1f},{Y+7:.1f} L{X-7:.1f},{Y:.1f} Z" fill="#d23c3c" stroke="#fff" stroke-width="1.2"/>')
            self.add(f'<text x="{X-10:.1f}" y="{Y:.1f}" font-size="10" fill="#a02828" font-weight="bold" text-anchor="end" dominant-baseline="middle">{t}</text>')
            return
        self.add(f'<path d="M{X:.1f},{Y-7:.1f} L{X+7:.1f},{Y:.1f} L{X:.1f},{Y+7:.1f} L{X-7:.1f},{Y:.1f} Z" fill="#d23c3c" stroke="#fff" stroke-width="1.2"/>')
        self.add(f'<text x="{X+10:.1f}" y="{Y:.1f}" font-size="10" fill="#a02828" font-weight="bold" dominant-baseline="middle">{t}</text>')

    def npc(self, x, z, kind):
        col = NPC[kind][1]
        X, Y = self.X(x), self.Z(z)
        self.add(f'<circle cx="{X:.1f}" cy="{Y:.1f}" r="5.2" fill="{col}" stroke="#fff" stroke-width="1.2"/>')
        self.add(f'<text x="{X:.1f}" y="{Y+0.5:.1f}" font-size="7" fill="#fff" font-weight="bold" text-anchor="middle" dominant-baseline="middle">{kind}</text>')

    def light(self, x, z, warm=True, big=False):
        col = "#f2a516" if warm else "#2aa7d8"
        r = 9 if big else 5
        X, Y = self.X(x), self.Z(z)
        pts = []
        for i in range(10):
            a = -math.pi / 2 + i * math.pi / 5
            rr = r if i % 2 == 0 else r * 0.45
            pts.append(f"{X + math.cos(a)*rr:.1f},{Y + math.sin(a)*rr:.1f}")
        self.add(f'<polygon points="{" ".join(pts)}" fill="{col}" stroke="#7a5200" stroke-width="0.6"/>')

    def chairs_round(self, x, z, r_table, n=8, kind="G", seated=True):
        self.circle(x, z, r_table, "#fffaf0", "#7a5a3a", 1.2)
        for i in range(n):
            a = i * math.tau / n + math.pi / n
            cx, cz = x + math.cos(a) * (r_table + 0.9), z + math.sin(a) * (r_table + 0.9)
            self.rect(cx - 0.35, cz - 0.35, cx + 0.35, cz + 0.35, "#b9824f", "#6b4524", 0.6)
        if seated:
            for i in (0, 3, 5):
                a = i * math.tau / n + math.pi / n
                self.npc(x + math.cos(a) * (r_table + 0.9), z + math.sin(a) * (r_table + 0.9), kind)

    def furn(self, x0, z0, x1, z1, fill="#c9a77c", stroke="#6b4524", label=None, size=9.5):
        self.rect(x0, z0, x1, z1, fill, stroke, 0.9)
        if label:
            self.text((x0 + x1) / 2, (z0 + z1) / 2, label, size, "#3b2a18")

    def scale_bar(self, metres):
        X = self.ml
        Y = self.mt + (self.z1 - self.z0) * self.s + 40
        w = metres * self.s
        self.add(f'<rect x="{X}" y="{Y}" width="{w/2:.1f}" height="6" fill="{INK}"/>')
        self.add(f'<rect x="{X + w/2:.1f}" y="{Y}" width="{w/2:.1f}" height="6" fill="#fff" stroke="{INK}"/>')
        self.add(f'<text x="{X}" y="{Y+20}" font-size="11" fill="{INK}">0</text>')
        self.add(f'<text x="{X + w:.1f}" y="{Y+20}" font-size="11" fill="{INK}" text-anchor="middle">{metres} m</text>')
        self.add(f'<text x="{X + w + 20:.1f}" y="{Y+6}" font-size="11" fill="#6a645c">A toy is about 1.3 m tall</text>')
        # north arrow
        nx, ny = self.lx - 25, self.mt + 10
        self.add(f'<path d="M{nx},{ny-16} L{nx+8},{ny+8} L{nx},{ny+3} L{nx-8},{ny+8} Z" fill="{INK}"/>'
                 f'<text x="{nx}" y="{ny+22}" font-size="11" text-anchor="middle" fill="{INK}" font-weight="bold">N</text>')

    def write(self, name, legend_items, notes):
        L = []
        L.append(f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" viewBox="0 0 {self.w} {self.h}" '
                 f'font-family="Helvetica Neue, Helvetica, Arial, sans-serif">')
        L.append(f'<rect width="100%" height="100%" fill="#fbf8f2"/>')
        L.append(f'<text x="{self.ml}" y="44" font-size="26" font-weight="bold" fill="{INK}">{self.title}</text>')
        L.append(f'<text x="{self.ml}" y="72" font-size="14" fill="#6a645c">{self.sub}</text>')
        L.extend(self.parts)
        # legend
        y = self.mt + 40
        lx = self.lx
        L.append(f'<text x="{lx}" y="{y}" font-size="15" font-weight="bold" fill="{INK}">Key</text>')
        y += 22
        for kind, txt in legend_items:
            if kind.startswith("npc:"):
                k = kind[4:]
                L.append(f'<circle cx="{lx+8}" cy="{y}" r="6" fill="{NPC[k][1]}" stroke="#fff"/><text x="{lx+8}" y="{y+0.5}" font-size="7.5" fill="#fff" font-weight="bold" text-anchor="middle" dominant-baseline="middle">{k}</text>')
            elif kind == "anchor":
                L.append(f'<path d="M{lx+8},{y-7} L{lx+15},{y} L{lx+8},{y+7} L{lx+1},{y} Z" fill="#d23c3c"/>')
            elif kind == "warm":
                L.append(f'<circle cx="{lx+8}" cy="{y}" r="5" fill="#f2a516"/>')
            elif kind == "cool":
                L.append(f'<circle cx="{lx+8}" cy="{y}" r="5" fill="#2aa7d8"/>')
            elif kind == "walk":
                L.append(f'<line x1="{lx}" y1="{y}" x2="{lx+16}" y2="{y}" stroke="#2f9e5b" stroke-width="4" stroke-opacity="0.75" stroke-dasharray="6 4"/>')
            elif kind == "clear":
                L.append(f'<circle cx="{lx+8}" cy="{y}" r="6" fill="#d23c3c" fill-opacity="0.12" stroke="#d23c3c" stroke-dasharray="3 2"/>')
            elif kind == "mirror":
                L.append(f'<line x1="{lx}" y1="{y}" x2="{lx+16}" y2="{y}" stroke="#8fb7cf" stroke-width="4"/>')
            elif kind == "window":
                L.append(f'<rect x="{lx}" y="{y-3}" width="16" height="6" fill="#9fd0ea" stroke="#4a86a8"/>')
            elif kind == "door":
                L.append(f'<line x1="{lx}" y1="{y}" x2="{lx+16}" y2="{y}" stroke="#b07a3a" stroke-width="1.5" stroke-dasharray="3 3"/>')
            elif kind.startswith("zone:"):
                L.append(f'<rect x="{lx}" y="{y-7}" width="16" height="14" fill="{ZONE[kind[5:]]}" stroke="#9a9184"/>')
            txt = txt.replace("&", "&amp;")
            L.append(f'<text x="{lx+26}" y="{y+1}" font-size="12" fill="{INK}" dominant-baseline="middle">{txt}</text>')
            y += 22
        y += 14
        L.append(f'<text x="{lx}" y="{y}" font-size="15" font-weight="bold" fill="{INK}">Design notes</text>')
        y += 20
        for n in notes:
            for line in wrap(n.replace("&", "&amp;"), 46):
                L.append(f'<text x="{lx}" y="{y}" font-size="11.5" fill="#3d3a35">{line}</text>')
                y += 15
            y += 6
        self.h = max(self.h, y + 30)
        L[0] = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" viewBox="0 0 {self.w} {self.h}" '
                f'font-family="Helvetica Neue, Helvetica, Arial, sans-serif">')
        L.append("</svg>")
        with open(os.path.join(OUT, name), "w") as fh:
            fh.write("\n".join(L))
        print("wrote", name, self.w, "x", self.h)


NPC = {
    "G": ("Guest, seated or standing", "#8e44ad"),
    "D": ("Dancing couple (waltz ring)", "#c2185b"),
    "M": ("Musician", "#6d4c41"),
    "W": ("Waiter / servant", "#2e7d32"),
    "S": ("Guard / watchman", "#37474f"),
    "K": ("The King", "#c49000"),
    "C": ("Cook", "#00838f"),
    "O": ("Officer / office worker", "#1565c0"),
    "R": ("Resting staff (sleeping, eating, reading)", "#ef6c00"),
}


def wrap(s, n):
    out, cur = [], ""
    for w in s.split():
        if len(cur) + len(w) + 1 > n:
            out.append(cur)
            cur = w
        else:
            cur = (cur + " " + w).strip()
    if cur:
        out.append(cur)
    return out


# =====================================================================================
def ballroom():
    p = Plan("The Hourglass Hall — ballroom", "Grand zone · floor 0 · 120 × 120 m, 30 m to the ceiling · the dome is 40 m across",
             -64, 64, -24, 104, 6.6)
    p.rect(-60, -20, 60, 100, ZONE["grand"], "none")
    # side aisles, slightly darker floor
    p.rect(-60, -20, -42, 100, "#ead9b4", "none")
    p.rect(42, -20, 60, 100, "#ead9b4", "none")
    # marble floor grid in the nave
    for x in range(-36, 42, 6):
        p.line(x, -20, x, 100, "#e2cfa6", 0.6)
    for z in range(-18, 100, 6):
        p.line(-42, z, 42, z, "#e2cfa6", 0.6)
    # dome outline (overhead)
    p.circle(0, 40, 20, "#bfe0f5", "#4a86a8", 1.2, "8 5", 0.35)
    p.text(-12, 15.6, "dome overhead (dashed):", 9.5, "#3a6e8c", italic=True)
    p.text(-12, 17.4, "moonlight on the hourglass", 9.5, "#3a6e8c", italic=True)
    # dance floor inlay
    p.circle(0, 40, 18, "#fff4dc", "#b08d4f", 2.0)
    p.circle(0, 40, 15, "none", "#c9a96b", 1.0)
    for i in range(16):
        a = i * math.tau / 16
        r0, r1 = (6, 15) if i % 2 == 0 else (6, 11)
        p.line(math.cos(a) * r0, 40 + math.sin(a) * r0, math.cos(a) * r1, 40 + math.sin(a) * r1, "#c9a96b", 1.0)
    # the hourglass
    p.circle(0, 40, 4.2, "#f0d48a", "#8a6a1e", 2.0)
    p.text(0, 40, "HOURGLASS", 9, "#5a4410", "bold")
    # carpet runners (deep red), the processional axis
    p.rect(-3, 58, 3, 99.6, "#9b1f2a", "#6e121b", 0.8)
    p.rect(-3, -6, 3, 22, "#9b1f2a", "#6e121b", 0.8)
    # the dais with steps and a canopy
    p.rect(-15, -19.6, 15, -6, "#c7a26a", "#6b4a1e", 1.2)
    for k, z in enumerate([-6, -7.2, -8.4]):
        p.line(-15 + k, z, 15 - k, z, "#6b4a1e", 0.9)
    p.rect(-5, -19.6, 5, -11, "none", "#9b1f2a", 2.0, "5 3")
    p.furn(-1.6, -16.5, 1.6, -13.5, "#e2b93b", "#7a5a10", "")
    p.npc(0, -15, "K")
    p.text(0, -9.6, "DAIS · THRONE UNDER A CANOPY", 9.5, "#5a3d12", "bold")
    for x in (-13, 13):
        p.npc(x, -7, "S")
    # banners behind the throne and portraits either side on the north wall
    for x in (-9, -6, 6, 9):
        p.rect(x - 0.9, -19.6, x + 0.9, -18.8, "#9b1f2a", "none")
    for x in (-36, -24, 24, 36):
        p.rect(x - 3, -19.6, x + 3, -18.9, "#7a5a2a", "none")
    p.text(-30, -17.6, "portraits", 9, "#6a4a1a", italic=True)
    p.text(30, -17.6, "portraits", 9, "#6a4a1a", italic=True)
    # colonnades: 2.4 m columns every 12 m, gap at the cross axis
    colz = [-8, 4, 16, 28, 52, 64, 76, 88]
    for x in (-42, 42):
        for z in colz:
            p.circle(x, z, 1.2, "#f7efe0", "#7a6a50", 1.4)
    # pilasters on the side walls, mirrors between
    for x in (-60, 60):
        for z in colz:
            p.rect(x - 0.9 if x > 0 else x - 0.2, z - 0.9, x + 0.2 if x < 0 else x + 0.9, z + 0.9, "#e8dcc2", "#7a6a50", 0.8)
        for z0, z1 in [(-6, 2), (6, 14), (18, 26), (54, 62), (66, 74), (78, 86)]:
            xi = x + (0.6 if x < 0 else -0.6)
            p.line(xi, z0 + 0.5, xi, z1 - 0.5, "#8fb7cf", 3.0)
    # outer walls
    p.wall(-60, -20, 60, -20, 2.0)
    p.wall(-60, 100, 60, 100, 2.0, gaps=[(-8, 8)])
    p.wall(-60, -20, -60, 100, 2.0, gaps=[(35, 45)])
    p.wall(60, -20, 60, 100, 2.0, gaps=[(35, 45)])
    # tables for 8 in the four quadrants
    for sx in (-1, 1):
        for x in (24, 33):
            for z in (2, 11):
                p.chairs_round(sx * x, z, 1.5)
            for z in (68, 76, 84):
                p.chairs_round(sx * x, z, 1.5)
    p.label(-28.5, -2.8, "VIP TABLES")
    p.label(28.5, -2.8, "VIP TABLES")
    p.label(-28.5, 91.5, "GUEST TABLES")
    p.label(28.5, 91.5, "GUEST TABLES")
    # east aisle: champagne bar (north), buffet (south)
    p.furn(55.5, -2, 57.5, 22, "#d8c7a8", "#6b4524")
    p.text(53.2, 10, "BAR", 10, "#3b2a18", "bold")
    for z in (2, 10, 18):
        p.npc(58.6, z, "W")
    p.npc(50.5, 6, "G"); p.npc(50.5, 14, "G")
    p.furn(51, 50, 53, 66, "#fff6e4", "#6b4524")
    p.furn(51, 70, 53, 86, "#fff6e4", "#6b4524")
    p.text(48.6, 68, "BUFFET", 10, "#3b2a18", "bold")
    for z in (54, 62, 74, 82):
        p.npc(55, z, "W")
    p.npc(48.5, 58, "G"); p.npc(48.5, 79, "G")
    # west aisle: orchestra (north), lounge (south)
    p.rect(-58.5, -4, -46, 26, "#d8b98a", "#6b4a1e", 1.2)
    p.text(-52.2, -2.2, "ORCHESTRA", 10, "#5a3d12", "bold")
    p.text(-52.2, 24.4, "raised 0.6 m", 8.5, "#5a3d12", italic=True)
    # arcs of players facing east toward the conductor
    for r, n in ((4.5, 5), (8.0, 7)):
        for i in range(n):
            a = math.radians(120 + 120 * i / (n - 1))
            p.npc(-46.8 + math.cos(a) * r, 11 + math.sin(a) * r, "M")
    p.npc(-44.2, 11, "M")
    p.text(-44.2, 13.4, "conductor", 8.5, "#5a3d12", italic=True)
    for z in (60, 72, 84):
        p.rect(-57, z - 4, -47, z + 4, "#b8434d", "#7a2530", 0.8, op=0.35)
        p.furn(-56, z - 1.6, -54.6, z + 1.6, "#6e3b4e", "#3a1e28")
        p.furn(-49.4, z - 1.6, -48, z + 1.6, "#6e3b4e", "#3a1e28")
        p.circle(-51.8, z, 1.0, "#c9a77c", "#6b4524", 0.8)
        p.npc(-55.2, z - 0.6, "G"); p.npc(-48.8, z + 0.6, "G")
    p.label(-51.8, 52.5, "LOUNGE")
    # dancers on the ring
    for i in range(10):
        a = i * math.tau / 10
        p.npc(math.cos(a) * 11, 40 + math.sin(a) * 11, "D")
    # guards
    for x, z in ((-10, 96.5), (10, 96.5), (-57.5, 32.5), (-57.5, 47.5), (57.5, 32.5), (57.5, 47.5)):
        p.npc(x, z, "S")
    # walkways
    walk = "#2f9e5b"
    p.path([(0, 103), (0, 58)], walk, 4, "8 5")
    p.path([(60, 40), (44, 40), (44, 50), (49, 58), (49, 86)], walk, 4, "8 5")
    p.path([(-60, 40), (-20, 40)], walk, 4, "8 5")
    p.path([(44, 40), (20, 40)], walk, 4, "8 5")
    p.path([(-44, -12), (-44, 96)], walk, 3, "3 6", 0.6)
    p.path([(44, -12), (44, 96)], walk, 3, "3 6", 0.6)
    p.circle(0, 40, 19.8, "none", walk, 3, "8 5", 0.7)
    # chandeliers and keep-clear circles where they fall
    for x, z in ((-30, 30), (30, 30), (0, 85)):
        p.circle(x, z, 4.5, "#d23c3c", "#d23c3c", 1.2, "5 4", 0.08)
        p.light(x, z, True, True)
    p.text(-30, 36, "chandelier · falls here", 9, "#a02828", italic=True)
    p.text(30, 36, "chandelier · falls here", 9, "#a02828", italic=True)
    # sconces on every pilaster, candelabra on tables
    for x in (-59, 59):
        for z in colz:
            p.light(x, z)
    for x in (-36, -24, -12, 12, 24, 36):
        p.light(x, 99)
    # gameplay anchors
    p.anchor(-57, 30, "rope W")
    p.anchor(57, 30, "rope E", True)
    p.anchor(20, 97, "rope S")
    p.anchor(57.4, 88, "Hedwig's duct (high)", True)
    p.anchor(0, 100, "main doors")
    p.anchor(-60, 40, "to study wing")
    p.anchor(60, 40, "to staff wing", True)
    p.scale_bar(20)
    legend = [("zone:grand", "Grand zone floor"), ("walk", "Walkway (kept clear)"), ("clear", "Keep clear: chandelier falls"),
              ("anchor", "Gameplay spot (stays put)"), ("warm", "Warm light: chandelier, sconce"), ("door", "Doorway"), ("mirror", "Wall mirror between pilasters"),
              ("npc:K", NPC["K"][0]), ("npc:G", NPC["G"][0]), ("npc:D", NPC["D"][0]), ("npc:M", NPC["M"][0]),
              ("npc:W", NPC["W"][0]), ("npc:S", NPC["S"][0])]
    notes = [
        "STRUCTURE: two colonnades of 2.4 m columns every 12 m split the hall into a nave and two side aisles. Pilasters on the walls line up with every column; a cornice runs round at 24 m and the ceiling is coffered round the dome.",
        "AXES: the long axis runs main doors → red carpet → dance floor and hourglass → carpet → throne. The cross axis runs staff-wing door → hourglass → study-wing door. Every group is placed square to one of them.",
        "FOCAL POINTS: the hourglass under the moonlit dome is the centre. The throne under its red canopy closes the far end.",
        "ZONES: dancing in the middle; tables in four mirrored blocks; the bar and buffet in the east aisle (next to the kitchen); the orchestra and lounge in the west aisle.",
        "THE BRAWL: the dance floor, the carpet and both aisles stay open. Nothing solid stands under a chandelier.",
        "LIGHT: warm chandeliers and sconces against one cool shaft of moonlight from the dome onto the hourglass. Mirrors on the side walls double the candlelight.",
        "NPCs: no one wanders. Guests sit in real chairs, dancers keep to the ring, waiters walk the service loop, guards stand at the doors and the dais.",
    ]
    p.write("ch5-ballroom.svg", legend, notes)


# =====================================================================================
def east_wing():
    p = Plan("The staff wing (east wing)", "Cosy zone, present-day · floor 0 · 140 × 100 m shell split into 12 rooms off a staff corridor",
             56, 204, -14, 94, 6.2)
    rooms = [
        # x0, x1, z0, z1, zone, name, sub
        (60, 96, -10, 18, "cosy", "BUTLER'S PANTRY", "silver, china, glassware"),
        (96, 126, -10, 18, "cold", "COLD ROOM & DRY STORE", "walk-in fridges"),
        (126, 152, -10, 18, "cosy", "STAFF QUARTERS", "bunk room"),
        (60, 96, 18, 48, "cosy", "SERVERY", "waiters collect plates"),
        (96, 126, 18, 48, "cold", "KITCHEN", "modern · 30 × 30 m"),
        (126, 152, 18, 32, "cosy", "HEAD CHEF'S OFFICE", ""),
        (126, 152, 32, 48, "cold", "STAFF WASHROOM", ""),
        (60, 152, 48, 56, "corr", "", ""),
        (152, 162, -10, 90, "corr", "", ""),
        (60, 96, 56, 90, "cosy", "STAFF CANTEEN", "tea, meals, off-duty"),
        (96, 116, 56, 90, "grand", "AIDE'S ANTEROOM", ""),
        (116, 152, 56, 90, "grand", "GENERAL'S OFFICE", "palace guard command"),
        (162, 200, -10, 30, "cosy", "STAFF CHANGING ROOM", "lockers, uniforms"),
        (162, 200, 30, 60, "cosy", "HOUSEKEEPER'S OFFICE", "runs the household"),
        (162, 200, 60, 90, "cold", "LAUNDRY & PLANT ROOM", "machines, boiler, fuses"),
    ]
    for x0, x1, z0, z1, zn, _, _ in rooms:
        p.rect(x0, z0, x1, z1, ZONE[zn], "none")
    p.text(106, 52, "STAFF CORRIDOR", 11, "#6a645c", "bold")
    p.add(f'<text x="{p.X(157):.1f}" y="{p.Z(14):.1f}" font-size="11" fill="#6a645c" font-weight="bold" text-anchor="middle" '
          f'transform="rotate(-90 {p.X(157):.1f} {p.Z(14):.1f})">BACK CORRIDOR</text>')

    # ---- kitchen (x 96–126, z 18–48)
    p.furn(97, 18.6, 121, 21.2, "#9aa3ab", "#3d454c", "COOK LINE · induction, grill, fryers", 8.5)
    p.rect(97, 18.4, 121, 22.4, "none", "#3d454c", 0.8, "4 3")
    p.furn(101, 25.2, 119, 27.2, "#c9d0d6", "#3d454c", "PLATING ISLAND", 8.5)
    p.furn(101, 33, 117, 35, "#c9d0d6", "#3d454c", "PREP ISLAND", 8.5)
    p.furn(118.5, 37.6, 123.5, 39.4, "#c9d0d6", "#3d454c", "tasting", 7.5)
    p.furn(97.2, 45, 106.5, 47.4, "#b6c2cc", "#3d454c", "SINKS", 8.5)
    p.furn(114.5, 45, 121, 47.4, "#b6c2cc", "#3d454c", "DISHWASHER", 8)
    p.furn(96.4, 23, 98, 43, "#e6c25a", "#7a5a10")  # the pass shelf
    p.text(99.2, 29, "", 8)
    for x in (100, 106, 112, 118):
        p.npc(x, 22.6, "C")
    p.npc(104, 30.5, "C"); p.npc(114, 28.6, "C")
    p.npc(108, 36.4, "C")
    p.npc(104, 43.6, "W")
    for x in (102, 108, 114, 120):
        p.light(x, 30.5, warm=False)
    # ---- servery (x 60–96, z 18–48)
    p.furn(91.6, 22, 95.6, 44, "#e8d9b8", "#6b4524", "")
    p.add(f'<text x="{p.X(93.6):.1f}" y="{p.Z(33):.1f}" font-size="8.5" fill="#3b2a18" text-anchor="middle" dominant-baseline="middle" '
          f'transform="rotate(-90 {p.X(93.6):.1f} {p.Z(33):.1f})">THE PASS · heat lamps</text>')
    for z in (25, 33, 41):
        p.light(93.6, z, True)
    p.furn(64, 20, 84, 22.2, "#c9a77c", "#6b4524", "TRAY & GLASS RACKS", 8)
    p.furn(72, 30, 82, 34, "#d8c7a8", "#6b4524", "waiters' station", 8)
    for x, z in ((88.8, 26), (88.8, 33), (88.8, 40), (70, 36)):
        p.npc(x, z, "W")
    # ---- butler's pantry
    for z0 in (-8, 4):
        p.furn(60.8, z0, 63, z0 + 10, "#d6ecf5", "#4a86a8")
    p.furn(93, -8, 95.2, 14, "#d6ecf5", "#4a86a8")
    p.furn(72, -1, 86, 5, "#c9a77c", "#6b4524", "POLISHING TABLE", 8)
    p.npc(76, -2.4, "W"); p.npc(82, 6.4, "W")
    p.text(66, 15.5, "glass-front cabinets", 8.5, "#3a6e8c", italic=True)
    p.light(79, 2)
    # ---- cold room
    p.furn(98, -8.5, 109, 6, "#e4eef4", "#4a6a80", "WALK-IN 1", 8.5)
    p.furn(111, -8.5, 124, 6, "#e4eef4", "#4a6a80", "WALK-IN 2", 8.5)
    p.furn(98, 13, 124, 16.6, "#d7c8a8", "#6b4524", "DRY-STORE SHELVING", 8)
    # ---- staff quarters (bunks)
    for i, x in enumerate((128, 134, 140, 146)):
        p.furn(x, -9.2, x + 4.6, -6.6, "#9db5d0", "#3e5a78")
        p.furn(x, 14.6, x + 4.6, 17.2, "#9db5d0", "#3e5a78")
        p.light(x + 4.2, -6.2)
    p.furn(134, 3, 144, 7, "#c9a77c", "#6b4524", "table & chairs", 8)
    p.npc(131, -7.9, "R"); p.npc(143, 15.9, "R"); p.npc(138, 8.4, "R")
    p.furn(150, -8, 151.4, 6, "#8d969e", "#3d454c")
    # ---- head chef's office
    p.furn(140, 22, 148, 25, "#c9a77c", "#6b4524", "desk", 8)
    p.rect(151.2, 20, 151.6, 30, "#f1e6c7", "#6b4524", 0.6)
    p.text(146, 29, "order-ticket wall", 8.5, "#6a4a1a", italic=True)
    p.npc(144, 26.6, "C")
    p.light(144, 21.5)
    # ---- washroom
    for x in (128, 132, 136):
        p.rect(x, 33, x + 3.4, 38, "#e8eef2", "#6a7a86", 0.8)
    p.furn(140, 46, 150, 47.4, "#e8eef2", "#6a7a86", "basins", 7.5)
    # ---- staff canteen (x 60–96, z 56–90)
    for z in (64, 73, 82):
        p.furn(68, z - 1.2, 90, z + 1.2, "#c9a77c", "#6b4524")
        for x in (70, 74, 78, 82, 86):
            p.rect(x - 0.4, z - 2.4, x + 0.4, z - 1.6, "#b9824f", "#6b4524", 0.5)
            p.rect(x - 0.4, z + 1.6, x + 0.4, z + 2.4, "#b9824f", "#6b4524", 0.5)
        p.light(79, z)
    p.npc(74, 62, "R"); p.npc(82, 66, "R"); p.npc(70, 75, "R"); p.npc(86, 71, "R")
    p.furn(60.8, 58, 63, 88, "#d8c7a8", "#6b4524")
    p.add(f'<text x="{p.X(61.9):.1f}" y="{p.Z(78):.1f}" font-size="8" fill="#3b2a18" text-anchor="middle" dominant-baseline="middle" '
          f'transform="rotate(-90 {p.X(61.9):.1f} {p.Z(78):.1f})">SELF-SERVICE COUNTER</text>')
    p.furn(77.6, 70.8, 82.4, 73.2, "#b8b8b8", "#555", "urn", 7.5)
    # ---- aide's anteroom
    p.furn(100, 63, 110, 66, "#6b4a2e", "#3a2414", "aide's desk", 8)
    p.npc(105, 61.6, "O")
    for z in (74, 78, 82):
        p.rect(97, z - 1, 99, z + 1, "#6e3b4e", "#3a1e28", 0.6)
    p.text(101, 86, "waiting chairs", 8.5, "#6a4a1a", italic=True)
    p.light(105, 67)
    # ---- general's office
    p.rect(122, 62, 146, 84, "#8c2a33", "#5a141c", 0.8, op=0.25)
    p.furn(126, 77, 142, 80.6, "#5a3a22", "#2a1a0e", "THE GENERAL'S DESK", 8.5)
    p.rect(132, 87.6, 136, 89.2, "#c0392b", "#7a1e14", 0.6)
    p.text(134, 86.4, "flag", 8, "#7a1e14", italic=True)
    p.npc(134, 82.4, "O")
    for x in (130, 138):
        p.rect(x - 1, 73, x + 1, 75, "#6e3b4e", "#3a1e28", 0.6)
    p.furn(127, 64, 141, 69, "#3f5a46", "#1f3024", "MAP TABLE", 8.5)
    p.rect(116.6, 60, 117.4, 86, "#3f5a46", "#1f3024", 0.6)
    p.add(f'<text x="{p.X(118.8):.1f}" y="{p.Z(73):.1f}" font-size="8.5" fill="#1f3024" text-anchor="middle" dominant-baseline="middle" '
          f'transform="rotate(-90 {p.X(118.8):.1f} {p.Z(73):.1f})">MAP WALL · palace plans</text>')
    for z in (60, 70, 80):
        p.furn(149.6, z, 151.4, z + 7, "#6b4a2e", "#3a2414")
    p.text(147.6, 87, "bookcases", 8.5, "#6a4a1a", italic=True)
    p.npc(133, 66.6, "O")
    p.npc(146.6, 53.4, "S")
    p.light(134, 76, True); p.light(127, 81, True)
    # ---- changing room (x 162–200, z -10..30)
    for z0 in (2, 12):
        p.furn(166, z0, 180, z0 + 1.6, "#8d969e", "#3d454c")
        p.furn(166, z0 + 1.6, 180, z0 + 3.2, "#8d969e", "#3d454c")
        p.furn(167, z0 + 4.4, 179, z0 + 5.2, "#c9a77c", "#6b4524")
    p.furn(186.5, 10.6, 189.5, 13.4, "#6b4a2e", "#3a2414")
    p.text(193, 14.8, "uniform wardrobe", 8.5, "#6a4a1a", italic=True)
    p.furn(198.4, -8, 199.4, 6, "#bfe0f5", "#4a86a8")
    p.text(195.6, -1, "mirrors", 8, "#3a6e8c", italic=True)
    p.furn(180, 26, 184, 28.6, "#e8eef2", "#6a7a86", "linen", 7.5)
    p.npc(172, 19.4, "W"); p.npc(176, 9.6, "W")
    # ---- housekeeper's office
    p.furn(172, 40, 184, 43.4, "#6b4a2e", "#3a2414", "desk", 8)
    p.npc(178, 45, "O")
    p.furn(191, 52, 197, 53, "#c49000", "#7a5a10")
    p.text(194, 55.2, "key cabinet", 8.5, "#7a5a10", italic=True)
    for z in (33, 37):
        p.furn(163, z, 165.4, z + 3, "#8d969e", "#3d454c")
    p.circle(190, 38, 2.2, "#b8434d", "#7a2530", 0.8, op=0.3)
    p.text(190, 34.8, "armchair & lamp", 8.5, "#6a4a1a", italic=True)
    p.light(178, 39); p.light(190, 38)
    # ---- laundry & plant room
    for x in range(165, 190, 4):
        p.furn(x, 61, x + 3.2, 64, "#e8eef2", "#6a7a86")
    p.text(176, 66.2, "washers & dryers", 8.5, "#3d454c", italic=True)
    p.furn(166, 76, 180, 80, "#d8c7a8", "#6b4524", "FOLDING TABLE", 8)
    p.circle(192, 84, 3.4, "#9aa3ab", "#3d454c", 1.0)
    p.text(192, 84, "boiler", 8.5, "#2b2a28")
    p.rect(171, 71, 173, 73, "#555", "#222", 1.0, "2 2")
    p.npc(170, 79, "W")
    p.light(176, 70, False); p.light(186, 70, False)

    # ---- walls (outer 1.2 m, inner 0.5 m) with doors and windows
    p.wall(60, -10, 200, -10, 1.2, windows=[(66, 90), (130, 150), (166, 196)])
    p.wall(60, 90, 200, 90, 1.2, gaps=[(153.5, 160.5)], windows=[(64, 92), (100, 112), (120, 148), (166, 196)])
    p.wall(60, -10, 60, 90, 1.2, gaps=[(35, 45)])
    p.wall(200, -10, 200, 90, 1.2, windows=[(-4, 24), (34, 44), (64, 70)])
    T = 0.5
    p.wall(60, 18, 152, 18, T, gaps=[(76, 80), (122, 125.5)])
    p.wall(96, -10, 96, 18, T)
    p.wall(126, -10, 126, 18, T)
    p.wall(96, 18, 96, 48, T, gaps=[(23, 43)])
    p.wall(126, 18, 126, 48, T, gaps=[(23, 26), (40, 43)])
    p.wall(126, 32, 152, 32, T)
    p.wall(60, 48, 152, 48, T, gaps=[(80, 85), (108, 113), (142, 146)])
    p.wall(60, 56, 152, 56, T, gaps=[(76, 80), (104, 108), (140, 144)])
    p.wall(96, 56, 96, 90, T)
    p.wall(116, 56, 116, 90, T, gaps=[(66, 69)])
    p.wall(152, -10, 152, 48, T, gaps=[(2, 6), (24, 27), (38, 42)])
    p.wall(152, 56, 152, 90, T, gaps=[(58, 61)])
    p.wall(162, -10, 162, 90, T, gaps=[(14, 18), (44, 48), (66, 70)])
    p.wall(162, 30, 200, 30, T)
    p.wall(162, 60, 200, 60, T)
    # room labels
    for x0, x1, z0, z1, zn, name, sub in rooms:
        if name and name != "KITCHEN":
            cz = z0 + 4.2 if name not in ("SERVERY",) else z0 + 6.5
            if name == "STAFF QUARTERS":
                cz = 10.0
            if name == "COLD ROOM & DRY STORE":
                cz = 8.6
            if name == "LAUNDRY & PLANT ROOM":
                cz = 84.6
                (x0, x1) = (162, 188)
            if name == "STAFF CANTEEN":
                cz = 59.4
            if name == "GENERAL'S OFFICE":
                cz = 59.6
            if name == "AIDE'S ANTEROOM":
                p.text((x0 + x1) / 2, 58.8, "AIDE'S", 12, INK, "bold"); p.text((x0 + x1) / 2, 61.2, "ANTEROOM", 12, INK, "bold")
                continue
            if name == "STAFF WASHROOM":
                p.text(139, 42, "WASHROOM", 12, INK, "bold"); continue
            if name == "HEAD CHEF'S OFFICE":
                p.text(133, 21, "CHEF'S", 11, INK, "bold"); p.text(133, 23.2, "OFFICE", 11, INK, "bold"); continue
            p.label((x0 + x1) / 2, cz, name, sub)
    p.label(111, 41.4, "KITCHEN", "modern, 30 × 30 m")
    # corridor
    p.furn(160.6, 50, 161.6, 54.6, "#f2a516", "#7a5200")
    p.text(158.4, 58.8, "bell board", 8, "#7a5200", italic=True)
    for x in (70, 90, 110, 130, 145):
        p.light(x, 52)
    for z in (0, 20, 40, 70, 84):
        p.light(157, z)
    # walkways: waiters' loop and the staff route
    walk = "#2f9e5b"
    p.path([(56, 40), (66, 40), (88, 40), (88, 26)], walk, 3.5, "8 5")
    p.path([(82.5, 47), (82.5, 52), (157, 52), (157, 94)], walk, 3.5, "8 5")
    p.path([(110.5, 47), (110.5, 52)], walk, 3.5, "8 5")
    p.path([(157, 52), (157, -6)], walk, 3, "3 6", 0.7)
    # anchors
    p.anchor(60, 40, "hall door")
    p.anchor(155, 90, "back door")
    p.anchor(110, 30, "the pass")
    p.anchor(120, 40, "chef's whites")
    p.anchor(80, 72, "tea urn")
    p.anchor(160, 52, "cook's bell")
    p.anchor(185, 12, "footman")
    p.anchor(182, 24, "linen")
    p.anchor(194, 50, "key hook", True)
    p.anchor(172, 72, "vent hatch")
    p.anchor(197, 75, "fuse box", True)
    p.scale_bar(20)
    legend = [("zone:cosy", "Staff rooms (warm, lived-in)"), ("zone:cold", "Working rooms (steel, tiles)"),
              ("zone:grand", "The general's suite (wood, leather)"), ("zone:corr", "Corridor"),
              ("walk", "Walkway (kept clear)"), ("door", "Doorway"), ("window", "Window (moonlight)"),
              ("anchor", "Gameplay spot (stays put)"), ("warm", "Warm light"), ("cool", "Cool task light"),
              ("npc:C", NPC["C"][0]), ("npc:W", NPC["W"][0]), ("npc:O", NPC["O"][0]), ("npc:R", NPC["R"][0]), ("npc:S", NPC["S"][0])]
    notes = [
        "ONE BIG BOX BECOMES 12 ROOMS: an L-shaped staff corridor runs from the hall door to the back door, and every room opens off it.",
        "THE KITCHEN is a modern 30 × 30 m professional kitchen. The cook line runs along the north wall under one long steel hood, then a plating island, a prep island and a sink line. The pass opens straight into the servery.",
        "THE WAITERS' LOOP: hall door → servery → the pass → back. It is short, so waiters never cross the kitchen.",
        "THE SERVANTS' TEAM ROOMS: the changing room (the footman disguise and the wardrobe), the housekeeper's office (the key hook), the laundry (the vent hatch and the fuse box), the canteen (the tea urn).",
        "THE GENERAL'S OFFICE is the one formal room: dark wood, a map wall of the palace, a big desk under the flag. A guard stands outside and his aide works in the anteroom.",
        "Interior walls are 7 m high with a ceiling, so each room reads as a room. The outer windows let the moonlight in.",
        "Every gameplay spot stays exactly where it is now.",
    ]
    p.write("ch5-east-wing.svg", legend, notes)


# =====================================================================================
def control_room():
    p = Plan("Sentry tower — control room", "Cold zone · floor 14 m · 22 × 22 m tower, 20 × 20 m inside · centre at world (-236, 14, -112)",
             -12.5, 13.5, -12.5, 12.5, 30)
    p.rect(-10.2, -10.2, 10.2, 10.2, ZONE["cold"], "none")
    # raised floor grid
    for v in range(-10, 11, 1):
        p.line(v, -10.2, v, 10.2, "#c6d3dd", 0.5)
        p.line(-10.2, v, 10.2, v, "#c6d3dd", 0.5)
    # the camera wall (west)
    p.rect(-10.2, -8.4, -9.4, 6.4, "#20262b", "#0e1114", 1.0)
    for i in range(6):
        z = -7.5 + i * 2.6
        p.rect(-9.4, z - 1.15, -9.25, z + 1.15, "#5fd0ff", "#1d6f95", 0.6)
    p.add(f'<text x="{p.X(-8.6):.1f}" y="{p.Z(-1):.1f}" font-size="11" fill="#1d6f95" font-weight="bold" text-anchor="middle" dominant-baseline="middle" '
          f'transform="rotate(-90 {p.X(-8.6):.1f} {p.Z(-1):.1f})">CAMERA WALL · 3 rows × 6 screens</text>')
    # front console row (slight curve)
    for i, z in enumerate((-4.8, -1.6, 1.6, 4.8)):
        off = 0.35 if i in (0, 3) else 0.0
        p.furn(-6.6 + off, z - 1.4, -5.6 + off, z + 1.4, "#3a4249", "#14181b")
        p.rect(-6.55 + off, z - 1.0, -6.35 + off, z - 0.1, "#5fd0ff", "none")
        p.rect(-6.55 + off, z + 0.1, -6.35 + off, z + 1.0, "#5fd0ff", "none")
        p.circle(-4.8 + off, z, 0.45, "#5b6670", "#20262b", 0.8)
    p.npc(-4.8, -1.6, "S")
    p.text(-5.4, 7.2, "FRONT CONSOLES", 10, "#20262b", "bold")
    # raised platform with two steps
    p.rect(-3.6, -7.2, 4.8, 7.2, "#c3d0da", "#4f6170", 1.2)
    p.line(-3.6, -7.2, -3.6, 7.2, "#4f6170", 2.0)
    p.line(-3.2, -7.2, -3.2, 7.2, "#4f6170", 0.8)
    p.text(0.6, -6.6, "LOW DAIS +0.12 m (no step to trip on)", 9.5, "#33414d", "bold")
    for z in (-3.75, -1.25, 1.25, 3.75):
        p.furn(-2.4, z - 1.15, -1.4, z + 1.15, "#3a4249", "#14181b")
        p.rect(-2.35, z - 0.8, -2.15, z + 0.8, "#5fd0ff", "none")
        p.circle(-0.6, z, 0.42, "#5b6670", "#20262b", 0.8)
    p.text(-1.9, 5.6, "REAR CONSOLES", 9, "#20262b", "bold")
    p.furn(1.6, -1.6, 2.8, 1.6, "#4a3a2c", "#1e140c")
    p.circle(3.6, 0, 0.48, "#5b6670", "#20262b", 0.8)
    p.npc(3.6, 0, "S")
    p.text(2.2, 2.4, "supervisor", 9, "#33414d", italic=True)
    p.light(2.2, -1.1, True)
    # map table
    p.furn(6.0, -2.0, 8.2, 2.0, "#1d3a55", "#0b1a28")
    p.rect(6.2, -1.8, 8.0, 1.8, "#2f87c9", "none", op=0.7)
    p.text(7.1, 2.9, "MAP TABLE", 9.5, "#0b1a28", "bold")
    # comms bay (NE)
    p.rect(5.6, -10.2, 10.2, -6.0, "#c4cdd5", "none")
    p.furn(6.0, -10.0, 10.0, -9.0, "#20262b", "#0e1114")
    for x in (6.6, 7.4, 8.2, 9.0, 9.6):
        p.dot(x, -9.5, 2.2, "#ff3b30")
    p.text(7.9, -7.6, "COMMS BAY · radio rack", 9.5, "#20262b", "bold")
    # break nook (SW) behind a glass partition
    p.rect(-10.2, 6.2, -1.0, 10.2, "#e9dccb", "none")
    p.rect(-10.2, 6.0, -6.0, 6.3, "#9fd0ea", "#4a86a8", 0.8)
    p.furn(-10.2, 7.1, -9.4, 10.1, "#d8c7a8", "#6b4524")
    p.text(-8.2, 9.6, "coffee · fridge", 8.5, "#3b2a18", italic=True)
    p.furn(-9.6, 6.6, -6.4, 7.8, "#6e7d8a", "#2b343c")
    p.text(-6.0, 8.4, "sofa → sea view", 8.5, "#3b2a18", italic=True)
    p.npc(-7.6, 7.6, "S")
    p.light(-6, 8.4, True)
    p.text(-6.8, 6.9, "", 8)
    # entry vestibule (SE)
    p.rect(6.0, 6.0, 10.2, 10.2, "#d1d9df", "none")
    p.furn(9.4, 6.2, 10.1, 8.0, "#8d969e", "#3d454c")
    p.text(8.3, 6.6, "lockers", 8.5, "#33414d", italic=True)
    p.rect(9.8, 6.6, 10.1, 7.3, "#2e7d32", "none")
    p.text(8.4, 6.8, "badge reader", 8.5, "#33414d", italic=True)
    p.text(8.1, 7.6, "ENTRY", 10, "#20262b", "bold")
    # whiteboard (north wall)
    p.rect(-6.0, -10.15, -2.0, -9.85, "#ffffff", "#7b8a96", 0.8)
    p.text(-4.0, -9.2, "duty roster board", 8.5, "#33414d", italic=True)
    p.furn(9.0, 4.0, 10.0, 5.0, "#4c8a4a", "#24461f")
    # walls: glass all round except the camera wall, door on the east wall near the south corner
    p.wall(-10.6, -10.6, 10.6, -10.6, 0.8, windows=[(-9.5, -7), (-1, 5), (5.5, 9.5)])
    p.wall(-10.6, 10.6, 10.6, 10.6, 0.8, windows=[(-9.5, -1.5), (0.5, 9.5)])
    p.wall(-10.6, -10.6, -10.6, 10.6, 0.8)
    p.wall(10.6, -10.6, 10.6, 10.6, 0.8, gaps=[(8.3, 10.5)], windows=[(-9.5, -6.5), (-4, 6)])
    p.rect(10.6, 7.6, 12.6, 12.4, "#9aa3ab", "#3d454c", 0.8)
    p.text(11.6, 12.0, "stair", 8.5, "#2b2a28", italic=True)
    # ceiling light strips over the console rows (cool)
    for x in (-5.0, -0.8):
        p.line(x, -6.5, x, 5.6, "#2aa7d8", 3.0, "1 0", 0.55)
    p.light(-5.0, -6.5, False); p.light(-0.8, -6.5, False)
    # walkway: door → round the platform → front consoles and the camera wall
    walk = "#2f9e5b"
    p.path([(12.6, 9.4), (5.2, 9.4), (5.2, -4.0)], walk, 4, "8 5")
    p.path([(5.2, 9.4), (-0.4, 8.4), (-4.0, 8.4), (-8.0, 7.2)], walk, 3, "8 5")
    p.path([(-4.0, 8.4), (-4.0, -8.6), (5.2, -8.6), (5.2, -4.0)], walk, 3, "3 6", 0.7)
    p.anchor(10.6, 9.4, "door", False)
    p.anchor(-4.8, 0.0, "Rocket at the screens")
    p.scale_bar(4)
    legend = [("zone:cold", "Cold zone floor (raised tiles)"), ("walk", "Walkway (kept clear)"), ("window", "Glass (the night outside)"),
              ("door", "Doorway"), ("anchor", "Gameplay spot (stays put)"), ("cool", "Cool light: strips, screens"),
              ("warm", "Warm accent: one desk lamp, the coffee"), ("npc:S", NPC["S"][0] + " (3, taken out)")]
    notes = [
        "FOCAL POINT: the 18-screen camera wall. Everything faces it, like a real ops centre.",
        "TIERS: a front row of consoles on the floor, then a low dais with the rear row and the supervisor's desk. It is only 12 cm high, so nobody trips on a step mid-fight.",
        "THE CORNERS each do one job: comms (NE), break nook behind glass (SW), the entry with lockers and a badge reader (SE). The middle stays clear for the fight when guards come up.",
        "LIGHT: dim and cool, so the screens glow. There is one warm desk lamp at the supervisor and a warm glow over the coffee bar, plus red standby LEDs on the radio rack and the searchlight sweeping past the glass.",
        "NPCs: one watchman at a front console, one at the supervisor's desk, one getting coffee. They are where the cams team takes them out.",
    ]
    p.write("ch5-control-room.svg", legend, notes)


if __name__ == "__main__":
    ballroom()
    east_wing()
    control_room()
