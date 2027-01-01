#!/usr/bin/env python3
"""Everything inside Glenwood castle. Gabriel's brief: modern, elegant and vintage at the same time.
    python3 models_src/manor.py   -> game/models/parts/manor.glb
Fluted walnut, brass, pale stone, opal glass and velvet; slim legs, soft corners, nothing medieval. Shares the bank's toolbox and its one material (bank.gd).
Metres, Y up, -Z is the side you look at. Toys are 1 m tall, so chairs and tables are made to fit them."""
import bank
from bank import *
import street
street.OUT = street.OUT.parent / "manor.glb"
WAL = mat("5b3c27", .85, .34); WAL2 = mat("43291a", .85, .42); OAKP = mat("b08c62", .85, .5); BR = mat("c39a4e", 0, .22, .92); BR2 = mat("8f6e35", 0, .34, .88); CARR = mat("c9c0ae", 0, .42); MARB = mat("d9d3c6", .35, .22); NERO = mat("23262a", .35, .2); TERR = mat("cdc3b2", .5, .5); INK = mat("141b2a", 0, .4)
def vel(h): return mat(h, .7, .88)
MIDN = vel("22335a"); MOSS = vel("2c4a3a"); ROSE = vel("a8626a"); RUST_ = vel("9a4a2a"); CREAMV = vel("cfc4ad"); PLUM = vel("5a2f4c"); LINEN = mat("d8cfbd", 0, .9); WHITEL = mat("e9e4d8", 0, .55)
OPAL = glow("ffe2b4", 1.25); OPAL2 = glow("ffd9a0", .95); EMBER = glow("ff7a2a", 2.2); MOONG = glow("f2ecd8", .95)
def cyl(M, c, r, h, m, n=16, r2=None): T(M, [(.001, 0), (r, 0), (r2 or r, h), (.001, h)], m, c, n)
def ball(M, c, r, m, n=14, k=7): a = np.linspace(-pi / 2 + .02, pi / 2 - .02, k); T(M, [(r * np.cos(x), r * np.sin(x)) for x in a], m, c, n, "y", 60)
def ringt(M, c, R_, r, m, n=28): a = np.linspace(0, 2 * pi, n + 1); M.tube([A(c) + [R_ * np.cos(x), 0, R_ * np.sin(x)] for x in a], r, m, 6)
def flutes(M, x0, x1, y0, y1, z, m, step=.16, d=.05):
    """Half-round reeds side by side: fluted timber."""
    n = max(1, round((x1 - x0) / step)); e = (x1 - x0) / n; g = []
    pts = [];
    for i in range(n):
        for t in (0, .25, .5, .75): pts.append((x0 + e * (i + t), z - d * np.sin(pi * t)))
    pts.append((x1, z)); M.grid([[(x, y0, zz) for x, zz in pts], [(x, y1, zz) for x, zz in pts]], m, False, 50)
def soft(M, c, d, m, b=.06, rot=None): M.box(c, d, m, b, rot)

# ---------- light ----------
def chandelier():
    """Three brass rings of opal globes, 3.4 m across, hanging 3 m down from its rose."""
    M = Mesh("chandelier"); cyl(M, (0, -.08, 0), .34, .08, BR, 20); M.tube([(0, -.05, 0), (0, -1.5, 0), (0, -3.0, 0)], .025, BR, 8)
    for R_, y, n in ((1.55, -2.15, 12), (1.05, -2.6, 8), (.55, -3.0, 5)):
        ringt(M, (0, y, 0), R_, .028, BR, 32)
        for k in range(n): a = 2 * pi * (k + .5 * (n == 8)) / n; p = A([R_ * np.cos(a), y, R_ * np.sin(a)]); cyl(M, p + [0, .02, 0], .06, .09, BR, 8); ball(M, p + A([0, -.13, 0]), .16, OPAL, 12, 6)
        for k in range(4): a = k * pi / 2; rod(M, (0, y + .5, 0), (R_ * np.cos(a), y, R_ * np.sin(a)), .010, BR, 5)
    ball(M, (0, -3.15, 0), .11, BR); return [M]
def pendant():
    M = Mesh("pendant"); cyl(M, (0, -.05, 0), .14, .05, BR, 14); rod(M, (0, 0, 0), (0, -2.0, 0), .012, BR, 6); T(M, [(.05, -2.02), (.30, -2.10), (.31, -2.13), (.05, -2.06)], BR, n=18); ball(M, (0, -2.28, 0), .22, OPAL, 14, 7); return [M]
def sconce2():
    M = Mesh("sconce2"); M.slab((0, 0, -.02), (.16, .62, .04), BR, .01); T(M, [(.06, -.28), (.085, -.26), (.085, .26), (.06, .28)], OPAL, (0, 0, -.13), 10); [T(M, [(.10, y - .02), (.10, y + .02)], BR, (0, 0, -.13), 12) for y in (-.27, .27)]; return [M]
def arclamp():
    M = Mesh("arclamp"); cyl(M, (0, 0, 0), .24, .07, CARR, 18); a = np.linspace(0, pi * .62, 12); M.tube([(0, .07, 0)] + [(.95 - .95 * np.cos(t), .9 + 1.05 * np.sin(t), 0) for t in a], .016, BR, 7); e = (.95 - .95 * np.cos(a[-1]), .9 + 1.05 * np.sin(a[-1]), 0); T(M, [(.03, .02), (.2, -.10), (.24, -.2), (.22, -.2), (.18, -.10)], BR, e, 16); ball(M, A(e) + [0, -.18, 0], .11, OPAL); return [M]
def tablelamp(): M = Mesh("tablelamp"); cyl(M, (0, 0, 0), .07, .02, BR); rod(M, (0, .02, 0), (0, .2, 0), .01, BR, 6); T(M, [(.03, .30), (.13, .27), (.15, .20), (.13, .19)], OPAL2, n=14); return [M]
def moonlamp():
    """The moon over the Moon Hall: 4.4 m across, in a brass ring that says the hours."""
    M = Mesh("moonlamp"); R_ = 2.2; rng = np.random.default_rng(4); n, k = 40, 20; g = []; holes = [(A([np.cos(a) * np.cos(b), np.sin(b), np.sin(a) * np.cos(b)]), r) for a, b, r in zip(rng.uniform(0, 6.3, 26), rng.uniform(-1.1, 1.1, 26), rng.uniform(.08, .30, 26))]
    for j in range(k + 1):
        t = -pi / 2 + .001 + (pi - .002) * j / k; row = []
        for i in range(n + 1):
            a = 2 * pi * i / n; d = A([np.cos(a) * np.cos(t), np.sin(t), np.sin(a) * np.cos(t)]); dip = sum(max(0, 1 - np.linalg.norm(d - h) / r) ** .7 * r * .16 for h, r in holes); row.append(tuple(d * R_ * (1 - dip)))
        g.append(row)
    def m(r, c): p = A(g[r][c]); q = np.linalg.norm(p) / R_; return glow("f4ecd6" if q > .992 else "cfc6b4" if q > .975 else "a9a195", .8)
    M.grid(g, m, True, 60)
    for w, t in ((2.75, .05), (2.95, .02)): ringt(M, (0, 0, 0), w, t, BR, 48)
    for i in range(12): a = i * pi / 6; rod(M, (2.75 * np.cos(a), 0, 2.75 * np.sin(a)), (2.95 * np.cos(a), 0, 2.95 * np.sin(a)), .03, BR, 5)
    for i in range(3): a = i * 2 * pi / 3 + .3; rod(M, (2.75 * np.cos(a), 0, 2.75 * np.sin(a)), (.3 * np.cos(a), 5.5, .3 * np.sin(a)), .012, BR2, 5)
    return [M]

# ---------- walls and openings ----------
def casing(name, w, h):
    """Round a doorway: a slim stone frame, fluted walnut inside it, a brass line, a brass sill."""
    M = Mesh(name)
    for s in (-1, 1): M.box((s * (w / 2 + .17), h / 2, 0), (.34, h, .62), CARR); flutes(M, s * (w / 2 + .17) - .11, s * (w / 2 + .17) + .11, .30, h - .1, -.31, WAL, .073, .03); flutes(M, -(s * (w / 2 + .17)) - .11, -(s * (w / 2 + .17)) + .11, .30, h - .1, -.31, WAL, .073, .03) if False else None; M.box((s * (w / 2 + .02), h / 2, 0), (.03, h, .66), BR)
    M.box((0, h + .22, 0), (w + 1.0, .44, .66), CARR); M.box((0, h + .02, 0), (w + .06, .03, .68), BR); M.box((0, h + .47, 0), (w + 1.16, .07, .78), CARR); M.box((0, .006, 0), (w, .012, .5), BR2); return [M]
def window():
    """A tall steel-framed window seen from indoors, 1.9 x 4.4 m: stone surround, slim black bars, a deep walnut seat under it."""
    M = Mesh("window"); w, b, t = .95, .95, 5.35; [M.box((s * (w + .13), (b + t) / 2, -.06), (.26, t - b + .3, .16), CARR) for s in (-1, 1)]; M.box((0, t + .16, -.08), (2.5, .30, .22), CARR); M.box((0, t + .34, -.12), (2.66, .08, .30), CARR)
    for x in (-w, -w / 3, w / 3, w): M.box((x, (b + t) / 2, .0), (.05, t - b, .06), BLACK)
    for i in range(6): M.box((0, b + (t - b) * i / 5, .0), (2 * w, .05, .06), BLACK)
    M.box((0, .46, -.34), (2.5, .86, .68), WAL2); flutes(M, -1.2, 1.2, .08, .80, -.68, WAL, .12, .03); M.box((0, .91, -.36), (2.6, .05, .76), WAL); soft(M, (0, .99, -.36), (2.4, .12, .62), MIDN, .05); [soft(M, (s * .95, 1.18, -.12), (.44, .34, .14), c, .06, rotx(.25)) for s, c in ((-1, RUST_), (1, CREAMV))]; return [M]
def drape(name, c):
    """A pair of curtains on a brass pole."""
    M = Mesh(name); M.tube([(-1.75, 5.75, -.26), (0, 5.75, -.26), (1.75, 5.75, -.26)], .025, BR, 7); [knob(M, (s * 1.78, 5.75, -.26), .06, BR) for s in (-1, 1)]
    for s in (-1, 1):
        u = np.linspace(0, 1, 19); g = []
        for y, pinch in ((5.72, .0), (4.0, .05), (2.0, .30), (1.7, .36), (1.4, .28), (.05, .04)): w = .62 * (1 - pinch); g.append([(s * (1.72 - w * t), y, -.26 + .07 * np.sin(t * 6 * 2 * pi) * (1 - pinch * .8)) for t in u])
        M.grid(g, c, s < 0, 60); M.box((s * (1.72 - .20), 1.7, -.27), (.46, .07, .22), BR)
    return [M]
def glazing():
    """A bay of the galleries' windows on to the courts: 3.6 m wide, 6 m to the crown, all slim black steel."""
    M = Mesh("glazing"); w, s0 = 1.8, 4.2; a = np.linspace(0, pi, 17); arc = [(w * np.cos(t), s0 + w * np.sin(t), 0) for t in a]; M.tube(arc, .05, BLACK, 5); [M.box((x, (s0 + np.sqrt(max(0, w * w - x * x))) / 2, 0), (.05 if abs(x) < w else .09, s0 + np.sqrt(max(0, w * w - x * x)), .07), BLACK) for x in (-w, -.6, .6, w)]
    for y in (.02, 1.05, 2.1, 3.15, 4.2): M.box((0, y, 0), (2 * w, .05, .07), BLACK)
    M.tube([(.6 * np.cos(t), s0 + .6 * np.sin(t), 0) for t in a], .025, BLACK, 4); [rod(M, (.6 * np.cos(t), s0 + .6 * np.sin(t), 0), (w * np.cos(t), s0 + w * np.sin(t), 0), .022, BLACK, 4) for t in (pi / 4, pi / 2, 3 * pi / 4)]; M.box((0, .18, -.05), (3.6, .36, .16), CARR); return [M]
def icolumn(name, h, r=.42):
    M = Mesh(name); cyl(M, (0, 0, 0), r * 1.35, .12, NERO, 24); T(M, [(r * 1.25, .12), (r * 1.25, .26), (r * 1.05, .34)], BR, n=24); n = 20; a = np.linspace(0, 2 * pi, 2 * n + 1); k = [1 - .06 * (i % 2) for i in range(2 * n + 1)]; M.grid([[(r * f * q * np.cos(t), y, r * f * q * np.sin(t)) for t, f in zip(a, k)] for y, q in ((.34, 1), (h * .5, 1), (h - .8, .9))], CARR, True, 30); T(M, [(r * .95, h - .8), (r * 1.0, h - .72), (r * .92, h - .62), (r * 1.35, h - .18), (r * 1.6, h - .1), (r * 1.6, h)], lambda i: BR if i in (0, 1) else CARR, n=24); return [M]
def rail_(name, L):
    """A metre or four of balustrade: brass rods, walnut handrail."""
    M = Mesh(name); M.box((0, .05, 0), (L, .10, .12), CARR); M.box((0, .92, 0), (L, .07, .12), WAL, .0); M.box((0, .86, 0), (L, .03, .05), BR); n = round(L / .25)
    for i in range(n): x = -L / 2 + L * (i + .5) / n; M.box((x, .48, 0), (.018, .76, .018), BR)
    for i in range(round(L / 2)): c = (-L / 2 + 2 * i + 1, .48, 0); a = np.linspace(0, 2 * pi, 17); M.tube([(c[0] + .22 * np.cos(t), c[1] + .22 * np.sin(t), 0) for t in a], .012, BR, 4)
    return [M]

# ---------- sitting ----------
def sofa2(name, c, w=2.3, curve=0.):
    M = Mesh(name); n = 3
    M.box((0, .12, .02), (w - .1, .05, .78), BR); [cyl(M, (x, 0, z), .025, .12, BR, 8) for x in (-w / 2 + .2, w / 2 - .2) for z in (-.28, .30)]; soft(M, (0, .24, .0), (w, .20, .86), c, .08); [soft(M, (-w / 2 + .18 + (w - .36) * (i + .5) / n, .40, -.05), ((w - .36) / n - .015, .16, .70), c, .06) for i in range(n)]
    k = 14; [soft(M, (-w / 2 + .06 + (w - .12) * (i + .5) / k, .56, .34), ((w - .12) / k + .01, .56, .18), c, .05) for i in range(k)]; [soft(M, (s * (w / 2 - .08), .44, .02), (.18, .42, .84), c, .08) for s in (-1, 1)]; return [M]
def tub(name, c):
    M = Mesh(name); [cyl(M, (x, 0, z), .02, .16, BR, 7) for x in (-.24, .24) for z in (-.22, .24)]; cyl(M, (0, .16, 0), .40, .16, c, 22); cyl(M, (0, .30, -.02), .33, .12, c, 22, .31); a = np.linspace(-.35, pi + .35, 15); [soft(M, (.37 * np.cos(t), .48 + .05 * np.sin(t), .37 * np.sin(t)), (.10, .50 + .1 * np.sin(t), .13), c, .045, roty(-t)) for t in a]; return [M]
def dchair(name, c):
    """A dining chair: bent walnut, a round velvet seat."""
    M = Mesh(name); [rod(M, (x * .8, .40, z * .8), (x, 0, z), .018, WAL, 6) for x in (-.21, .21) for z in (-.20, .22)]; cyl(M, (0, .39, 0), .25, .05, WAL, 18); cyl(M, (0, .43, 0), .24, .06, c, 18, .21); a = np.linspace(.35, pi - .35, 9); M.tube([(.25 * np.cos(t), .78, .20 * np.sin(t) + .03) for t in a], .035, WAL, 6); [rod(M, (.24 * np.cos(t), .42, .2 * np.sin(t) + .02), (.25 * np.cos(t), .78, .20 * np.sin(t) + .03), .014, WAL, 5) for t in (a[0], a[2], a[6], a[8])]; M.grid([[(.235 * np.cos(t), y, .19 * np.sin(t) + .02) for t in a[2:7]] for y in (.56, .76)], c, True, 60); M.grid([[(.25 * np.cos(t), y, .205 * np.sin(t) + .03) for t in a[2:7]] for y in (.56, .76)], c, False, 60); return [M]
def stool(): M = Mesh("stool"); cyl(M, (0, 0, 0), .19, .03, BR, 18); rod(M, (0, .03, 0), (0, .55, 0), .025, BR, 8); ringt(M, (0, .22, 0), .15, .012, BR, 16); cyl(M, (0, .55, 0), .20, .10, RUST_, 18, .19); return [M]
def banquette():
    M = Mesh("banquette"); M.box((0, .14, .05), (3.0, .28, .62), WAL2); soft(M, (0, .36, 0), (3.0, .16, .66), MOSS, .06); [soft(M, (-1.5 + .2 * (i + .5), .74, .30), (.205, .66, .14), MOSS, .05) for i in range(15)]; M.box((0, 1.10, .33), (3.0, .05, .18), WAL); M.box((0, .29, -.27), (3.0, .02, .01), BR); return [M]
# ---------- tables ----------
def coffee(): M = Mesh("coffee"); cyl(M, (0, .30, 0), .58, .05, MARB, 30); ringt(M, (0, .30, 0), .58, .012, BR, 30); [rod(M, (.42 * np.cos(a), .30, .42 * np.sin(a)), (.28 * np.cos(a + .7), 0, .28 * np.sin(a + .7)), .016, BR, 6) for a in np.arange(5) * 2 * pi / 5]; M.box((.1, .365, .08), (.30, .03, .22), vel("7a2a22"), 0, roty(.4)); M.box((.1, .392, .08), (.26, .025, .19), CREAMV, 0, roty(.2)); return [M]
def sidet(): M = Mesh("sidet"); cyl(M, (0, 0, 0), .16, .02, BR, 18); rod(M, (0, .02, 0), (0, .50, 0), .016, BR, 7); cyl(M, (0, .50, 0), .23, .03, NERO, 22); return [M]
def longtable():
    M = Mesh("longtable"); L = 4.6; soft(M, (0, .66, 0), (L, .07, 1.1), WAL, .02); M.box((0, .615, 0), (L - .1, .02, 1.0), BR)
    for s in (-1, 1): x = s * (L / 2 - .7); M.box((x, .03, 0), (.5, .06, .8), BR2); flutes(M, x - .2, x + .2, .06, .61, -.26, WAL2, .08, .03); M.box((x, .33, 0), (.4, .55, .5), WAL2)
    for i in range(6):
        for s in (-1, 1): x = -L / 2 + .45 + i * .74; cyl(M, (x, .697, s * .30), .14, .012, WHITEL, 16); cyl(M, (x + .24, .697, s * .22), .035, .10, CREAM, 8)
    for x in (-1.1, 1.1): T(M, [(.001, 0), (.09, 0), (.13, .08), (.08, .2), (.10, .24)], CARR, (x, .697, 0), 12); [ball(M, (x + .10 * np.cos(k), .98 + .05 * (k % 2), .10 * np.sin(k)), .07, [LEAF, mat("d8a24a", 0, .7), mat("c9605a", 0, .7)][k % 3], 7, 4) for k in range(6)]
    return [M]
def roundmap():
    """The briefing table, 5 m across: the whole kingdom in low relief under lamplight."""
    M = Mesh("roundmap"); cyl(M, (0, 0, 0), 1.5, .10, NERO, 40); a = np.linspace(0, 2 * pi, 61); M.grid([[(1.35 * np.cos(t) * (1 - .03 * (i % 2)), y, 1.35 * np.sin(t) * (1 - .03 * (i % 2))) for i, t in enumerate(a)] for y in (.10, .58)], WAL, True, 30); T(M, [(1.4, .56), (2.42, .60), (2.5, .64), (2.5, .72), (2.42, .74), (2.1, .74)], lambda i: BR if i == 2 else WAL, n=48)
    rng = np.random.default_rng(3); n, k = 48, 12; g = []
    def h(x, z): v = .05 * np.sin(x * 2.1 + 1) * np.cos(z * 1.7) + .05 * np.sin(x * 4.3 + z * 3.1) + .09 * max(0, 1 - ((x + .9) ** 2 + (z + .7) ** 2) * 1.6) + .08 * max(0, 1 - ((x - .8) ** 2 + (z - .2) ** 2) * 2.2); return v
    for j in range(k + 1): r = .02 + 2.08 * j / k; g.append([(r * np.cos(t), .735 + max(0., h(r * np.cos(t), r * np.sin(t))), r * np.sin(t)) for t in np.linspace(0, 2 * pi, n + 1)])
    def m(r, c): p = A(g[r][c]); y = p[1] - .735; return mat("25505e", 0, .15) if y <= .0005 else mat("6f8a4e", 0, .8) if y < .05 else mat("9a8a62", 0, .85) if y < .10 else mat("d6d0c2", 0, .8)
    M.grid(g, m, True, 60)
    for i, (x, z) in enumerate(((.2, .4), (-.9, -.6), (.8, .2), (1.3, -.8), (-.3, 1.2), (-1.3, .6))): y = .735 + max(0, h(x, z)); rod(M, (x, y, z), (x, y + .22, z), .006, BR, 5); M.box((x + .05, y + .19, z), (.10, .06, .006), [MIDN, RUST_, MOSS][i % 3])
    return [M]
def counter():
    """4 m of the canteen's serving counter: fluted walnut, marble, a brass rail, warm glass over the food."""
    M = Mesh("counter"); M.box((0, .05, .06), (4, .10, .7), NERO); M.box((0, .44, .08), (4, .68, .7), WAL2); flutes(M, -2, 2, .10, .78, -.27, WAL, .12, .05); soft(M, (0, .82, 0), (4, .08, .95), CARR, .02); M.tube([(-2, .70, -.42), (0, .70, -.42), (2, .70, -.42)], .022, BR, 7); [rod(M, (x, .72, -.30), (x, .70, -.42), .012, BR, 5) for x in (-1.6, -.5, .5, 1.6)]
    for x in (-1.9, 0, 1.9): rod(M, (x, .86, .05), (x, 1.35, .05), .016, BR, 6)
    M.box((0, 1.36, .02), (4, .05, .5), BR); M.box((0, 1.325, .02), (3.8, .02, .2), OPAL); cs = ["c98a3a", "8a3a2a", "6a8a3a", "e0c070", "b5552a"]
    for i in range(5): x = -1.55 + .78 * i; T(M, [(.001, 0), (.24, 0), (.28, .09), (.26, .09), (.24, .03)], BR2, (x, .86, .1), 16); [ball(M, (x + .13 * np.cos(k * 1.3), .93, .1 + .13 * np.sin(k * 1.3)), .075, mat(cs[i], 0, .7), 7, 4) for k in range(5)]
    return [M]
def backbar():
    """Behind it: shelves of cups, a polished coffee machine, a slate for today's menu."""
    M = Mesh("backbar"); M.box((0, .45, .1), (4, .9, .6), WAL2); [M.slab((-1.5 + i, .46, -.21), (.94, .78, .03), WAL, .01) for i in range(4)]; soft(M, (0, .93, .08), (4, .06, .68), CARR, .015); M.box((0, 1.9, .36), (4, 1.9, .05), vel("2b3b38"))
    for y in (1.45, 1.95, 2.45):
        M.box((0, y, .22), (3.9, .04, .30), WAL); M.box((0, y - .025, .07), (3.9, .012, .01), BR)
        for i in range(16): x = -1.8 + .24 * i; T(M, [(.03, 0), (.055, .09)], [CREAM, MIDN, CARR, RUST_][(i + int(y * 2)) % 4], (x, y + .02, .2), 8) if (i + int(y * 4)) % 5 else ball(M, (x, y + .1, .2), .07, BR, 8, 5)
    cyl(M, (-1.0, .96, 0), .24, .40, BR, 20); ball(M, (-1.0, 1.40, 0), .235, BR, 18, 7); [rod(M, (-1.0 + s * .12, 1.06, -.22), (-1.0 + s * .12, 1.06, -.36), .018, BLACK, 6) for s in (-1, 1)]; return [M]
def range_():
    """The kitchens' island: an enamelled range, six rings, copper pans, a copper hood above."""
    M = Mesh("range"); E_ = mat("27423c", 0, .18); soft(M, (0, .40, 0), (3.6, .74, 1.3), E_, .03); M.box((0, .80, 0), (3.7, .06, 1.4), STEEL); M.tube([(-1.8, .66, -.78), (0, .66, -.78), (1.8, .66, -.78)], .022, BR, 7)
    for i in range(3): x = -1.15 + 1.15 * i; M.slab((x, .36, -.66), (.95, .42, .03), shade(E_, 1.4), .01); M.box((x, .52, -.70), (.6, .025, .025), BR); [cyl(M, (x + s * .27, .83, z), .17, .02, BLACK, 14) for s in (-1, 1) for z in (-.3, .3)]; [T(M, [(.001, 0), (.04, 0), (.04, .03), (.001, .035)], BR, (x - .3 + .15 * k, .70, -.70), 8, "z") for k in range(5)]
    CU = mat("b5643a", 0, .22, .9); [(T(M, [(.001, 0), (r, 0), (r, h), (r - .015, h), (r - .015, .02)], CU, (x, .85, z), 16), rod(M, (x + r, .85 + h * .8, z), (x + r + .3, .85 + h * .9, z), .014, BR2, 5)) for x, z, r, h in ((-1.4, -.3, .16, .2), (-.3, .3, .2, .13), (.9, -.3, .14, .18))]
    p = [(.95, 2.3), (.9, 2.34), (.55, 3.0), (.35, 3.3), (.35, 7.4)]; M.grid([[(x * r * 1.9, y, z * r * .85) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))] for r, y in p], CU, False, 10); M.grid([[(x * r * 1.9, y, z * r * .85) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))] for r, y in ((.95, 2.3), (.55, 2.95))], shade(CU, .5), True, 10); ringt(M, (0, 2.1, 0), .7, .018, BR, 24); [(rod(M, (.7 * np.cos(a), 2.1, .7 * np.sin(a)), (.7 * np.cos(a), 1.9, .7 * np.sin(a)), .008, BR, 4), T(M, [(.001, -.02), (.15, -.02), (.16, .05)], CU, (.7 * np.cos(a), 1.72, .7 * np.sin(a)), 12, "z")) for a in np.arange(6) * pi / 3]; return [M]
# ---------- rooms of their own ----------
def hearth():
    M = Mesh("hearth"); M.box((0, .06, -.35), (3.2, .12, 1.3), NERO); [M.box((s * 1.15, 1.0, 0), (.62, 1.9, .7), CARR) for s in (-1, 1)]; [flutes(M, s * 1.15 - .28, s * 1.15 + .28, .12, 1.85, -.35, CARR, .14, .05) for s in (-1, 1)]; soft(M, (0, 2.05, -.05), (3.3, .22, .92), CARR, .03); M.box((0, 1.72, .05), (1.7, .46, .6), CARR); M.box((0, .8, .30), (1.7, 1.5, .05), BLACK); M.box((0, 1.47, -.27), (1.68, .03, .03), BR); [M.box((s * .83, .8, -.27), (.03, 1.36, .03), BR) for s in (-1, 1)]
    M.box((0, 4.6, .1), (2.3, 4.9, .5), CARR); a = np.linspace(0, 2 * pi, 33); T(M, [(.80, 0), (.82, -.05), (.92, -.05), (.94, 0)][::-1], BR, (0, 3.7, -.16), 36, "z"); T(M, [(.001, -.012), (.80, -.012)], mat("aebfca", 0, .04, .95), (0, 3.7, -.16), 36, "z")
    for k in range(3): M.tube([(-.5 + .1 * k, .22 + .09 * k, -.02 + .1 * (k - 1)), (0, .24 + .09 * k, .0), (.5 - .1 * k, .22 + .09 * k, .1 * (1 - k))], .07, WAL2, 7)
    for k in range(9): x = -.42 + .105 * k; h = .26 + .22 * abs(np.sin(k * 2.3)); T(M, [(.07, 0), (.08, h * .3), (.001, h)], EMBER, (x, .30, .02 + .08 * np.sin(k * 1.7)), 5, "y", 60)
    return [M]
def libbay():
    """4 m of library, 6.6 m tall: fluted posts, cupboards below, seven shelves, a lamp over each bay."""
    M = Mesh("libbay"); H, W = 6.6, 4.; M.box((0, H / 2, .20), (W, H, .04), WAL2); M.box((0, .45, 0), (W, .9, .5), WAL2); [M.slab((-1.5 + i, .46, -.26), (.92, .74, .03), WAL, .012) for i in range(4)]; M.box((0, .92, -.02), (W, .05, .56), WAL); [flutes(M, s * 1.97 - .09, s * 1.97 + .03 + .03, .95, H - .3, -.20, WAL, .06, .025) for s in (-1, 1)]; [M.box((x, 3.6, 0), (.07, 5.4, .42), WAL) for x in (-1.96, -.65, .65, 1.96)]; soft(M, (0, H - .12, -.04), (W, .26, .56), WAL, .02); M.box((0, H - .27, -.25), (W, .025, .02), BR); rng = np.random.default_rng(11); cols = ["5b2a22", "24402f", "26365c", "7a5f34", "2b2b30", "8a7a55", "4a2a42", "b0a07c"]
    for j in range(7):
        y = .98 + .76 * j; M.box((0, y - .02, 0), (W - .1, .035, .40), WAL)
        for b in (-1.3, 0, 1.3):
            x = b - .60
            while x < b + .58:
                if rng.random() < .07: x += rng.uniform(.06, .18); continue
                w = rng.uniform(.05, .13); h = rng.uniform(.40, .64); M.slab((x + w / 2, y + h / 2, -.02), (w - .006, h, .28), mat(cols[int(rng.integers(0, 8))], .7, .7)); x += w
    M.tube([(-1.9, 5.9, -.34), (0, 5.9, -.34), (1.9, 5.9, -.34)], .018, BR, 6); return [M]
def ladder(): M = Mesh("ladder"); [rod(M, (s * .26, 0, -1.2), (s * .22, 5.95, -.02), .028, WAL, 6) for s in (-1, 1)]; [rod(M, (-.25, .3 + .4 * i, -1.2 + 1.18 * (.3 + .4 * i) / 5.95), (.25, .3 + .4 * i, -1.2 + 1.18 * (.3 + .4 * i) / 5.95), .018, WAL, 5) for i in range(14)]; [T(M, [(.05, -.02), (.05, .02)], BR, (s * .26, .05, -1.2), 10, "x") for s in (-1, 1)]; return [M]
def readtable():
    M = Mesh("readtable"); soft(M, (0, .66, 0), (3.2, .07, 1.3), WAL, .02); M.box((0, .698, 0), (2.9, .008, 1.0), MOSS); [M.box((s * 1.35, .32, z), (.09, .63, .09), WAL2) for s in (-1, 1) for z in (-.5, .5)]; [M.box((s * 1.35, .05, z), (.11, .10, .11), BR) for s in (-1, 1) for z in (-.5, .5)]
    for x in (-.9, .9): cyl(M, (x, .70, 0), .09, .02, BR, 12); rod(M, (x, .72, 0), (x, .98, 0), .012, BR, 6); a = np.linspace(-.1, pi + .1, 9); g = [[(x + sx, .98 + .07 * np.sin(t), -.10 * np.cos(t)) for t in a] for sx in (-.2, .2)]; M.grid(g, mat("1c5a3a", 0, .14), True); M.grid([[(p[0], p[1] - .006, p[2] * .93) for p in r] for r in g], OPAL, False)
    M.box((.1, .72, .3), (.34, .03, .24), CREAMV, 0, roty(.2)); M.box((-.3, .73, -.3), (.24, .06, .32), vel("5b2a22"), 0, roty(-.3)); return [M]
def globe():
    M = Mesh("globe"); [rod(M, (.34 * np.cos(a), 0, .34 * np.sin(a)), (.10 * np.cos(a), .42, .10 * np.sin(a)), .022, WAL, 6) for a in np.arange(3) * 2 * pi / 3]; cyl(M, (0, .40, 0), .12, .03, BR); ringt(M, (0, .92, 0), .56, .022, BR, 30); n, k = 28, 14
    g = [[(.5 * np.cos(t) * np.cos(a), .92 + .5 * np.sin(t), .5 * np.cos(t) * np.sin(a)) for a in np.linspace(0, 2 * pi, n + 1)] for t in np.linspace(-1.55, 1.55, k + 1)]
    def m(r, c): a, t = c * .45, r * .5; return mat("9a8a5c", 0, .6) if np.sin(a * 1.1 + 2) * np.cos(t * .9) + .5 * np.sin(a * 2.3 + t) > .25 else mat("2f5664", 0, .25)
    M.grid(g, m, True, 60); return [M]
def piano():
    M = Mesh("piano"); B_ = mat("0c0d10", 0, .07); out = [(-.78, -.95), (.78, -.95), (.78, .1), (.66, .55), (.30, .78), (.10, 1.25), (-.25, 1.5), (-.62, 1.42), (-.78, 1.1)]
    def slab(y0, y1, k=1.): n = len(out); v = [(x * k, y, z * k) for y in (y0, y1) for x, z in out]; f = [[i, n + i, n + (i + 1) % n] for i in range(n)] + [[i, n + (i + 1) % n, (i + 1) % n] for i in range(n)]; M.tri(v, f, B_, 30); M.tri([(x * k, y1, z * k) for x, z in out], [[0, i + 1, i] for i in range(1, n - 1)], B_); M.tri([(x * k, y0, z * k) for x, z in out], [[0, i, i + 1] for i in range(1, n - 1)], B_)
    slab(.58, .86); M.tri([(x * .96, .865, z * .96) for x, z in out], [[0, i + 1, i] for i in range(1, 8)], BR2); M.box((0, .68, -1.02), (1.5, .05, .24), B_); M.box((0, .712, -1.04), (1.36, .02, .18), WHITE); [M.box((-.65 + .045 * i, .73, -1.0), (.022, .025, .10), BLACK) for i in range(29) if i % 7 not in (2, 6)]
    for x, z in ((-.62, -.7), (.62, -.7), (-.2, 1.1)): T(M, [(.03, 0), (.045, .06), (.05, .5), (.075, .58)], B_, (x, 0, z), 8); ball(M, (x, .03, z), .035, BR, 6, 4)
    L_ = [(x * .98, .90 + (.78 + x * .98) * .98, z * .98) for x, z in out]; M.tri(L_, [[0, i + 1, i] for i in range(1, 8)], B_); M.tri(L_, [[0, i, i + 1] for i in range(1, 8)], B_); rod(M, (.55, .86, 0), (.40, 1.95, 0), .012, BR, 5); M.box((0, 1.02, -.62), (.8, .32, .02), B_, 0, rotx(.3)); soft(M, (0, .44, -1.6), (.8, .1, .34), BLACKL, .03); [rod(M, (s * .34, 0, -1.6 + z), (s * .34, .4, -1.6 + z), .02, B_, 6) for s in (-1, 1) for z in (-.12, .12)]; return [M]
def billiard():
    M = Mesh("billiard"); soft(M, (0, .58, 0), (2.9, .20, 1.6), WAL, .04); M.box((0, .675, 0), (2.56, .02, 1.26), vel("1f5a46")); [M.box((0, .70, s * .68), (2.66, .06, .10), vel("1a4a3a")) for s in (-1, 1)]; [M.box((s * 1.33, .70, 0), (.10, .06, 1.4), vel("1a4a3a")) for s in (-1, 1)]; [T(M, [(.05, 0), (.09, .1), (.07, .3), (.12, .5)], WAL2, (x, 0, z), 10) for x in (-1.2, 1.2) for z in (-.6, .6)]; [cyl(M, (x, .705, z), .06, .006, BLACK, 10) for x in (-1.3, 0, 1.3) for z in (-.66, .66)]
    k = 0
    for r in range(4):
        for i in range(r + 1): ball(M, (.5 + .075 * r, .72, -.043 * r + .086 * i), .04, mat(["d8b030", "2a4a9a", "b02a2a", "5a2a7a", "d0702a", "2a7a4a", "7a2020", "141414", "e8e4d8", "c05050"][k], 0, .1), 8, 5); k += 1
    ball(M, (-.7, .72, .1), .04, WHITE, 8, 5); rod(M, (-1.5, .76, .3), (-.3, .73, .05), .012, OAKP, 5); rod(M, (0, 2.1, 0), (0, 3.4, 0), .01, BR, 4); M.box((0, 2.05, 0), (2.0, .05, .05), BR); [(T(M, [(.05, 0), (.22, -.16), (.20, -.16)], mat("1c5a3a", 0, .2), (x, 2.05, 0), 14), ball(M, (x, 1.93, 0), .09, OPAL, 8, 5)) for x in (-.8, 0, .8)]; return [M]
def cinseat():
    M = Mesh("cinseat"); [soft(M, (s * .36, .36, 0), (.10, .50, .56), WAL, .03) for s in (-1, 1)]; soft(M, (0, .32, -.04), (.60, .16, .54), PLUM, .05); soft(M, (0, .68, .24), (.60, .66, .14), PLUM, .06, rotx(.14)); M.box((.36, .62, -.1), (.10, .02, .30), BR); return [M]
def screen():
    M = Mesh("screen"); M.box((0, 3.1, .08), (9.4, 4.5, .1), BLACK); M.slab((0, 3.1, 0), (8.8, 3.9, .04), glow("93a4c8", .55)); [M.box((0, y, -.04), (9.5, .12, .16), BR) for y in (.84, 5.36)]; u = np.linspace(0, 1, 31)
    for s in (-1, 1): M.grid([[(s * (4.5 + 1.5 * t), y, -.25 + .10 * np.sin(t * 9 * 2 * pi)) for t in u] for y in (5.9, .05)], PLUM, s > 0, 60)
    M.grid([[(-6 + 12 * t, y, -.34 + .07 * np.sin(t * 30 * 2 * pi)) for t in np.linspace(0, 1, 121)] for y in (6.3, 5.3 )], PLUM, False, 60); M.box((0, .2, -.7), (11, .4, 1.6), WAL2); M.box((0, .41, -.7), (11, .02, 1.6), WAL); M.box((0, .36, -1.5), (11, .03, .02), BR); return [M]
def gramophone(): M = Mesh("gramophone"); soft(M, (0, .35, 0), (.62, .70, .56), WAL, .03); [M.slab((0, y, -.285), (.5, .26, .02), WAL2, .008) for y in (.2, .5)]; cyl(M, (0, .70, .02), .22, .02, BLACK, 24); cyl(M, (0, .722, .02), .06, .004, RUST_, 12); M.tube([(.2, .74, .2), (.2, 1.0, .25), (.1, 1.15, .1)], .025, BR, 7); a = [(.03, 0), (.06, .2), (.14, .42), (.30, .58), (.42, .64)]; R_ = rotx(-1.0); tmp = Mesh("t"); T(tmp, a, BR, n=14); T(tmp, [(r * .97, y) for r, y in a][::-1], BR2, n=14); M.P += [R_ @ A(p) + A([.1, 1.12, .1]) for p in tmp.P]; M.N += [R_ @ A(p) for p in tmp.N]; M.C += tmp.C; M.U += tmp.U; M.F += [[i + M.n for i in f] for f in tmp.F]; M.n += tmp.n; return [M]
def harp(): M = Mesh("harp"); soft(M, (0, .06, 0), (.34, .12, .62), WAL, .03); M.tube([(0, .1, .25), (0, .9, .42), (0, 1.55, .45)], [.11, .08, .04], WAL, 8); M.tube([(0, .1, -.25), (0, .9, -.32), (0, 1.75, -.34)], .035, BR, 8); M.tube([(0, 1.55, .45), (0, 1.48, .2), (0, 1.62, -.05), (0, 1.78, -.34)], .04, BR, 8); [rod(M, (0, .2 + .11 * i, .27 + .018 * i), (0, 1.55 - .004 * i * i + .02 * i, .33 - .055 * i), .003, BR, 3) for i in range(12)]; return [M]
def throne(name, c):
    """Modern thrones: a tall fan of velvet channels inside a brass ring like the moon."""
    M = Mesh(name); cyl(M, (0, 0, 0), .75, .10, CARR, 36); cyl(M, (0, .10, 0), .5, .30, NERO, 30); soft(M, (0, .48, -.05), (.92, .18, .82), c, .07); a = np.linspace(.15, pi - .15, 9); [soft(M, (.46 * np.cos(t), 1.05 + .62 * np.sin(t), .36), (.20, 1.0 + .5 * np.sin(t), .14), c, .06, rotz((t - pi / 2) * .32)) for t in a]; T(M, [(1.02, 0), (1.05, -.06), (1.13, -.06), (1.16, 0), (1.13, .06), (1.05, .06), (1.02, 0)], BR, (0, 1.5, .48), 48, "z"); [soft(M, (s * .52, .62, -.02), (.12, .22, .74), c, .05) for s in (-1, 1)]; [M.box((s * .52, .74, -.02), (.10, .03, .70), BR) for s in (-1, 1)]; return [M]
def armwall():
    """A wall for weapons: back-lit, cork-dark velvet in a walnut frame, brass pegs. 3 m wide."""
    M = Mesh("armwall"); M.box((0, 1.75, .05), (3.0, 2.9, .10), WAL); M.slab((0, 1.75, -.02), (2.76, 2.66, .04), vel("1c2430")); M.box((0, 3.02, -.07), (2.7, .05, .06), OPAL); M.box((0, .36, -.08), (3.0, .10, .3), WAL); M.box((0, .15, 0), (3.0, .3, .24), WAL2); M.box((0, .315, -.13), (3.0, .015, .02), BR); return [M]
def armplinth(): M = Mesh("armplinth"); cyl(M, (0, 0, 0), .34, .06, NERO, 24); flut = np.linspace(0, 2 * pi, 41); M.grid([[(.28 * (1 - .05 * (i % 2)) * np.cos(t), y, .28 * (1 - .05 * (i % 2)) * np.sin(t)) for i, t in enumerate(flut)] for y in (.06, .78)], WAL, True, 30); cyl(M, (0, .78, 0), .32, .06, CARR, 24); ringt(M, (0, .79, 0), .315, .01, BR, 24); return [M]
def bench2(): M = Mesh("bench2"); soft(M, (0, .36, 0), (1.9, .14, .5), MIDN, .05); M.box((0, .27, 0), (1.86, .04, .46), WAL); [M.box((s * .8, .13, 0), (.04, .26, .42), BR) for s in (-1, 1)]; return [M]
def cabinet():
    """A glass case for relics, 1.6 m wide, lit from inside."""
    M, G_ = Mesh("cabinet"), Mesh("cabinet_g"); M.box((0, .30, 0), (1.6, .6, .8), WAL2); flutes(M, -.78, .78, .06, .56, -.40, WAL, .1, .03); M.box((0, .62, 0), (1.66, .05, .86), BR); M.box((0, .65, 0), (1.5, .02, .7), vel("1c2430")); M.box((0, 2.0, 0), (1.66, .08, .86), WAL); M.box((0, 1.95, 0), (1.3, .02, .1), OPAL); [M.box((x, 1.3, z), (.03, 1.34, .03), BR) for x in (-.79, .79) for z in (-.39, .39)]; G_.box((0, 1.3, 0), (1.56, 1.3, .76), GL); return [M, G_]
def ring():
    """The sparring ring, 7 m square."""
    M = Mesh("ring"); M.box((0, .25, 0), (7, .5, 7), WAL2); M.box((0, .515, 0), (7, .03, 7), CREAMV); M.box((0, .533, 0), (5.6, .006, 5.6), vel("b9ad96")); [flutes(M, -3.5, 3.5, .04, .46, -3.5, WAL, .2, .04)]
    for s in (-1, 1):
        for q in (-1, 1): cyl(M, (s * 3.3, .5, q * 3.3), .07, 1.05, BR, 12); ball(M, (s * 3.3, 1.58, q * 3.3), .09, BR); soft(M, (s * 3.2, 1.05, q * 3.2), (.16, .7, .16), MIDN, .04, roty(pi / 4))
        for y, c in ((.85, CREAMV), (1.15, MIDN), (1.45, CREAMV)):
            M.tube([(s * 3.3, y, -3.3), (s * 3.3, y - .03, 0), (s * 3.3, y, 3.3)], .025, c, 6)
            if s > 0: M.tube([(-3.3, y, 3.3), (0, y - .03, 3.3), (3.3, y, 3.3)], .025, c, 6)
    return [M]
def bag(): M = Mesh("bag"); rod(M, (0, 7.2, 0), (0, 1.75, 0), .012, BLACK, 4); T(M, [(.001, .75), (.18, .75), (.21, .80), (.21, 1.6), (.17, 1.68), (.05, 1.75)], BROWNL, n=16); [T(M, [(.214, y), (.214, y + .05)], BR, n=16) for y in (.9, 1.5)]; return [M]
def wallbars(): M = Mesh("wallbars"); [M.box((x, 1.6, -.06), (.07, 3.2, .14), WAL) for x in (-1.5, -.5, .5, 1.5)]; [rod(M, (-1.5, .3 + .25 * i, -.12), (1.5, .3 + .25 * i, -.12), .022, OAKP, 6) for i in range(12)]; return [M]
def target(): M = Mesh("target"); [rod(M, (s * .4, 0, .3), (s * .1, 1.9, 0), .03, WAL, 6) for s in (-1, 1)]; rod(M, (0, 0, -.1 + .7), (0, 1.8, .05), .03, WAL, 6); [T(M, [(.001, -.03 - .006 * i), (r, -.03 - .006 * i), (r, .05)][:2 if i else 3][::1], c, (0, 1.15, -.1), 26, "z") for i, (r, c) in enumerate(((.62, CREAMV), (.48, MIDN), (.34, CREAMV), (.20, RUST_), (.08, BR)))]; return [M]
def hospbed(): M = Mesh("hospbed"); [M.tube([(s * .42, 0, z), (s * .42, .95 if z > 0 else .7, z), (0, 1.05 if z > 0 else .8, z), (-s * .42, .95 if z > 0 else .7, z)], .02, BR, 6) for s in (1,) for z in (-.85, .85)]; [rod(M, (-.42, 0, z), (-.42, .9 if z > 0 else .66, z), .02, BR, 6) for z in (-.85, .85)]; M.box((0, .34, 0), (.84, .06, 1.7), WHITEL); soft(M, (0, .46, 0), (.84, .18, 1.68), LINEN, .05); soft(M, (0, .57, -.22), (.9, .08, 1.2), vel("7f9aa0"), .03); soft(M, (0, .62, .62), (.62, .14, .34), WHITEL, .06); return [M]
def medcab(): M = Mesh("medcab"); soft(M, (0, 1.0, 0), (1.4, 2.0, .5), WHITEL, .03); [M.slab((s * .34, 1.0, -.26), (.62, 1.8, .03), mat("cfd8d4", 0, .2), .01) for s in (-1, 1)]; [M.box((s * .08, 1.0, -.30), (.02, .4, .03), BR) for s in (-1, 1)]; M.box((0, 1.5, -.285), (.10, .34, .02), ROSE); M.box((0, 1.5, -.285), (.34, .10, .02), ROSE); return [M]
def lounger(): M = Mesh("lounger"); soft(M, (0, .28, -.2), (.66, .10, 1.2), CREAMV, .04); soft(M, (0, .46, .56), (.66, .10, .7), CREAMV, .04, rotx(-.62)); [rod(M, (x, 0, z), (x, .24, z), .02, WAL, 6) for x in (-.28, .28) for z in (-.7, .3)]; M.box((0, .22, -.15), (.62, .04, 1.3), WAL); return [M]
def planter(name, s, n):
    """A tall plant in a fluted stone pot."""
    M = Mesh(name); a = np.linspace(0, 2 * pi, 37); M.grid([[(r * (1 - .05 * (i % 2)) * np.cos(t), y, r * (1 - .05 * (i % 2)) * np.sin(t)) for i, t in enumerate(a)] for r, y in ((.24 * s, 0), (.34 * s, .5 * s), (.34 * s, .56 * s), (.29 * s, .56 * s))], TERR, True, 30); cyl(M, (0, .5 * s, 0), .30 * s, .01, SOIL, 14); rng = np.random.default_rng(int(s * 10) + n)
    for k in range(n):
        a = k * 2.399; lean = .25 + .75 * ((k * .618) % 1); hi = s * (1.5 + .9 * (1 - lean)); d = A([np.cos(a), 0, np.sin(a)]); q = A([-np.sin(a), 0, np.cos(a)]); pts = [A([0, .5 * s, 0]) + d * (lean * s * .95 * t ** 1.6) + A([0, hi * (1.25 * t - .45 * t ** 2.6), 0]) for t in np.linspace(0, 1, 7)]; w = [.01, .06, .13, .16, .14, .08, .002]; g = [[p - q * v * s + A([0, .03 * s, 0]), p, p + q * v * s + A([0, .03 * s, 0])] for p, v in zip(pts, w)]; c = LEAF if k % 3 else LEAF2; M.grid(g, c, False, 60); M.grid(g, c, True, 60)
    return [M]
def rattan(): M = Mesh("rattan"); W_ = mat("b08a55", .85, .6); [rod(M, (x, 0, z), (x * .9, .36, z * .9), .02, W_, 6) for x in (-.26, .26) for z in (-.24, .24)]; cyl(M, (0, .34, 0), .30, .05, W_, 18); soft(M, (0, .42, -.02), (.5, .1, .48), CREAMV, .05); a = np.linspace(.1, pi - .1, 13); M.tube([(.42 * np.cos(t), .55 + .62 * np.sin(t), .18 + .16 * np.sin(t)) for t in a], .022, W_, 6); [rod(M, (.05 * np.cos(t), .38, .24), (.42 * np.cos(t), .55 + .62 * np.sin(t), .18 + .16 * np.sin(t)), .010, W_, 4) for t in a]; return [M]
def lift():
    """The lift: a brass birdcage with a walnut floor and a lamp in its roof. 2.6 m across, doors folded open."""
    M = Mesh("lift"); cyl(M, (0, 0, 0), 1.3, .08, WAL2, 32); ringt(M, (0, .08, 0), 1.28, .03, BR, 32); n = 28
    for i in range(n):
        a = 2 * pi * i / n + pi / n
        if abs((a - 3 * pi / 2 + pi) % (2 * pi) - pi) < .52: continue
        rod(M, (1.25 * np.cos(a), .08, 1.25 * np.sin(a)), (1.25 * np.cos(a), 2.7, 1.25 * np.sin(a)), .016, BR, 5)
    [ringt(M, (0, y, 0), 1.25, .022, BR, 32) for y in (2.7, 2.45)]; T(M, [(1.3, 2.7), (1.2, 2.9), (.8, 3.25), (.25, 3.5), (.08, 3.6), (.08, 4.0)], BR2, n=24, crease=60); cyl(M, (0, 2.68, 0), .4, .04, OPAL, 18); a = np.linspace(.25, pi - .25, 9); [M.box((1.18 * np.cos(t), .55, 1.18 * np.sin(t)), (.05, .9, .44), WAL, 0, roty(-t)) for t in a]; M.tube([(1.1 * np.cos(t), 1.0, 1.1 * np.sin(t)) for t in a], .02, BR, 6); M.box((1.0, 1.25, -.25), (.05, .34, .18), BR2, 0, roty(.2)); [ball(M, (.97, 1.15 + .1 * i, -.25), .025, OPAL, 6, 4) for i in range(3)]; return [M]
def bust():
    """A turned marble figure on a plinth: a sheaf of ribbon round a sphere. Nobody in particular."""
    M = Mesh("bust"); cyl(M, (0, 0, 0), .36, .08, NERO, 24); flutes_ = np.linspace(0, 2 * pi, 33); M.grid([[(.28 * (1 - .06 * (i % 2)) * np.cos(t), y, .28 * (1 - .06 * (i % 2)) * np.sin(t)) for i, t in enumerate(flutes_)] for y in (.08, 1.0)], CARR, True, 30); cyl(M, (0, 1.0, 0), .34, .07, CARR, 24); t = np.linspace(0, 4 * pi, 40); M.tube([(.24 * np.cos(x) * (1 - x / 30), 1.1 + .065 * x, .24 * np.sin(x) * (1 - x / 30)) for x in t], np.linspace(.07, .02, 40), CARR, 8); ball(M, (0, 1.5, 0), .13, BR, 16, 8); return [M]
def desk2():
    M = Mesh("desk2"); soft(M, (0, .66, 0), (2.2, .07, 1.0), WAL, .025); M.box((0, .698, -.05), (1.1, .006, .6), MIDN); [(M.box((s * .86, .36, 0), (.40, .50, .86), WAL2), flutes(M, s * .86 - .2, s * .86 + .2, .12, .60, .43 * -1, WAL, .08, .025), M.box((s * .86, .06, 0), (.34, .10, .7), BR)) for s in (-1, 1)]; flutes(M, -.66, .66, .2, .62, .30, WAL2, .1, .02); M.box((.5, .71, .1), (.34, .02, .26), CREAMV, 0, roty(.2)); return [M]
def radio():
    """A signals set: dials, valves and a brass horn, as tall as a toy."""
    M = Mesh("radio"); soft(M, (0, .62, 0), (1.5, 1.24, .6), WAL, .05); M.slab((0, .86, -.31), (1.34, .56, .03), mat("20262c", 0, .35), .01); [T(M, [(.001, -.03), (.13, -.03), (.15, -.01), (.15, 0)], BR, (x, .92, -.33), 20, "z") for x in (-.42, 0, .42)]; [T(M, [(.001, -.035), (.115, -.035)], OPAL2, (x, .92, -.33), 18, "z") for x in (-.42, 0, .42)]; [M.box((x + .03, .95, -.375), (.012, .09, .006), BLACK, 0, rotz(.5 * x)) for x in (-.42, 0, .42)]; [T(M, [(.001, -.05), (.03, -.05), (.035, 0)], BR, (-.52 + .17 * i, .68, -.33), 8, "z") for i in range(7)]; flutes(M, -.62, .62, .10, .50, -.30, MOSS, .05, .01); [(cyl(M, (-.45 + .3 * i, 1.24, .05), .07, .03, BR, 10), ball(M, (-.45 + .3 * i, 1.35, .05), .07, OPAL2, 8, 5)) for i in range(4)]; return [M]
def scope():
    M = Mesh("scope"); cyl(M, (0, 0, 0), .8, .12, NERO, 30); T(M, [(.4, .12), (.3, .5), (.26, 1.5), (.34, 1.6)], WAL, n=18); R_ = rotx(.85); tmp = Mesh("t"); T(tmp, [(.001, -1.5), (.16, -1.5), (.16, -1.1), (.24, -1.05), (.24, .9), (.34, 1.0), (.34, 1.9), (.30, 1.9), (.30, 1.7), (.001, 1.7)], lambda i: INK if i in (2, 3, 5, 6) else BR, n=20); M.P += [R_ @ A(p) + A([0, 2.0, 0]) for p in tmp.P]; M.N += [R_ @ A(p) for p in tmp.N]; M.C += tmp.C; M.U += tmp.U; M.F += [[i + M.n for i in f] for f in tmp.F]; M.n += tmp.n; T(M, [(.10, -.45), (.14, -.4), (.14, .4), (.10, .45)], BR, (0, 1.9, 0), 14, "x"); return [M]
def bed():
    """A flying bed, 1.3 x 2.2 m: a walnut sledge with a velvet moon for a headboard, brass couplings on all four sides, and a soft light where the legs would be.
    The quilt is white so the game can dye it for whoever sleeps there."""
    M, Q_ = Mesh("bed"), Mesh("bed_quilt"); soft(M, (0, .30, 0), (1.34, .16, 2.24), WAL, .06); M.box((0, .385, 0), (1.30, .02, 2.2), BR); soft(M, (0, .48, .0), (1.18, .20, 2.06), LINEN, .07)
    a = np.linspace(0, pi, 11); [soft(M, (.54 * np.cos(t), .72 + .34 * np.sin(t), 1.04), (.18, .5 + .36 * np.sin(t), .13), MIDN, .05, rotz((t - pi / 2) * .4)) for t in a]; M.tube([(.68 * np.cos(t), .66 + .72 * np.sin(t), 1.10) for t in a], .03, BR, 7)
    soft(M, (0, .46, -1.10), (1.30, .40, .10), WAL, .04); M.tube([(-.62, .68, -1.10), (0, .72, -1.10), (.62, .68, -1.10)], .025, BR, 6); soft(M, (0, .66, .70), (.84, .18, .42), WHITEL, .08, rotx(-.18))
    for x, z, ax in ((.70, .55, "x"), (.70, -.55, "x"), (-.70, .55, "x"), (-.70, -.55, "x"), (0, -1.18, "z"), (0, 1.18, "z")): T(M, [(.001, -.05), (.07, -.05), (.09, -.02), (.09, .02), (.07, .05), (.001, .05)], BR, (x, .30, z), 12, ax)
    T(M, [(.20, .22), (.24, .17), (.16, .14), (.001, .13)][::-1], MOONG, (0, 0, .62), 16); T(M, [(.20, .22), (.24, .17), (.16, .14), (.001, .13)][::-1], MOONG, (0, 0, -.62), 16)
    W_ = mat("ffffff", .7, .92); u = np.linspace(-1, 1, 13); v = np.linspace(.42, -1.03, 11); g = [[(x * .655, .60 + .035 * (1 - abs(x) ** 6) + .018 * np.sin(x * 9 + z * 4) * np.cos(z * 7) - (.22 * max(0, abs(x) - .88) / .12), z) for x in u] for z in v]; Q_.grid(g, W_, False, 60); Q_.grid([[(x * .66, .655, .30), (x * .66, .675, .42)] for x in u], mat("e9e4d8", .7, .9), True, 60); return [M, Q_]
def nook():
    """A window nook for one member of the club: curved bench, cushions, a shelf and a round window with a brass rim. 3.6 m wide."""
    M = Mesh("nook"); M.box((0, .2, -.35), (3.2, .4, .9), WAL2); flutes(M, -1.55, 1.55, .04, .38, -.80, WAL, .11, .03); soft(M, (0, .48, -.35), (3.1, .16, .9), CREAMV, .06); [soft(M, (x, .74, -.04), (.50, .42, .16), c, .07, rotx(.2)) for x, c in ((-1.15, ROSE), (-.6, PLUM), (.62, MOSS), (1.17, ROSE))]
    T(M, [(1.05, 0), (1.07, -.08), (1.20, -.08), (1.24, 0)][::-1], BR, (0, 2.5, 0), 40, "z"); M.box((0, 2.5, -.01), (.04, 2.1, .05), BR); M.box((0, 2.5, -.01), (2.1, .04, .05), BR); M.box((0, 4.0, -.16), (3.0, .06, .34), WAL); [M.box((-1.3 + .12 * i, 4.03 + .2, -.14), (.09, .34 + .08 * (i % 3), .22), [PLUM, MOSS, CREAMV, RUST_][i % 4]) for i in range(8)]; ball(M, (.6, 4.15, -.16), .12, BR); cyl(M, (1.1, 4.03, -.16), .09, .2, CARR, 12); [(M.box((s * 1.72, 2.4, -.2), (.16, 4.8, .5), WAL), M.box((s * 1.72, 2.4, -.46), (.03, 4.8, .02), BR)) for s in (-1, 1)]; return [M]
def firepit():
    """The club's sunken fire: a ring of stone with a brass hood hanging over it."""
    M = Mesh("firepit"); T(M, [(.75, 0), (1.15, 0), (1.15, .34), (1.08, .40), (.80, .40), (.75, .34), (.75, .0)], CARR, n=32); T(M, [(1.16, .18), (1.16, .22)], BR, n=32); cyl(M, (0, .02, 0), .76, .08, BLACK, 20); [T(M, [(.10, 0), (.12, .15), (.001, .45 + .2 * np.sin(k * 2.1))], EMBER, (.38 * np.cos(k * .9) * (k % 3) / 2, .1, .38 * np.sin(k * .9) * (k % 3) / 2), 5, "y", 60) for k in range(9)]; T(M, [(1.0, 2.5), (1.02, 2.56), (.6, 3.0), (.22, 3.5), (.16, 8.5)], BR, n=28, crease=50); T(M, [(.96, 2.5), (.56, 2.96)][::-1], BLACK, n=28); return [M]
def easel_(): M = Mesh("easel"); [rod(M, (s * .35, 0, -.1), (s * .05, 1.5, .1), .018, WAL, 5) for s in (-1, 1)]; rod(M, (0, 0, .5), (0, 1.4, .1), .018, WAL, 5); M.box((0, .85, -.03), (.8, .6, .03), LINEN, 0, rotx(.14)); M.box((-.1, .9, -.055), (.3, .25, .01), MIDN, 0, rotx(.14)); M.box((.15, .78, -.05), (.25, .2, .01), RUST_, 0, rotx(.14)); return [M]
ALL = [chandelier, pendant, sconce2, arclamp, tablelamp, moonlamp, lambda: casing("casing3", 3.0, 4.2), lambda: casing("casing5", 5.0, 5.2), window, lambda: drape("drape_blue", MIDN), lambda: drape("drape_cream", CREAMV), lambda: drape("drape_rust", RUST_), glazing, lambda: icolumn("column7", 7.5), lambda: icolumn("column15", 15.5, .62), lambda: rail_("rail4", 4.), lambda: rail_("rail2", 2.),
       lambda: sofa2("sofa_blue", MIDN), lambda: sofa2("sofa_moss", MOSS), lambda: sofa2("sofa_rust", RUST_), lambda: tub("tub_cream", CREAMV), lambda: tub("tub_rust", RUST_), lambda: tub("tub_rose", ROSE), lambda: dchair("dchair_moss", MOSS), lambda: dchair("dchair_blue", MIDN), stool, banquette, coffee, sidet, longtable, roundmap, counter, backbar, range_, hearth, libbay, ladder, readtable, globe, piano, billiard, cinseat, screen, gramophone, harp, lambda: throne("throne_king", MIDN), lambda: throne("throne_queen", ROSE),
       armwall, armplinth, bench2, cabinet, ring, bag, wallbars, target, hospbed, medcab, lounger, lambda: planter("palm", 1.5, 16), lambda: planter("fern", .8, 12), rattan, lift, bust, desk2, radio, scope, bed, nook, firepit, easel_]
if __name__ == "__main__": ms = [m for f in ALL for m in f() if m.F]; write(ms); print(len(ms), "pieces", sum(len(m.F) for m in ms), "triangles", street.OUT.stat().st_size // 1024, "KB")
