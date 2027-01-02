#!/usr/bin/env python3
"""Hallow Harbour for chapter 10, modelled by hand in numbers: the steps and their houses, the quay, the ferry, two rooms, the props.
    python3 models_src/harbour.py   -> game/models/parts/harbour.glb
One mesh each and one shared material (harbour10.gd). COLOR a says what a corner is made of, UV is roughness and metal; for window light (.2) UV.y is 10 + the
number of the lamp behind it, so each window can be lit by itself. Metres, Y up, house fronts stand at z = 0 and face -Z."""
import street
from street import *
from castle import quad, T, mirror
street.OUT = street.OUT.parent / "harbour.glb"; pi = np.pi; rng = np.random.default_rng(10)
PLAIN, STEEL, LIT, WY, WX, WZ, GRAN, BRK, REND, SLATE, COB, SMOOTH, CLOTH, PAPER = 0., .1, .2, .3, .36, .42, .48, .54, .60, .66, .72, .78, .84, .90
def mat(h, kind=PLAIN, rough=.5, metal=0.): return (lin(h), kind, rough, metal)
def lit(h, slot=0, k=1.): return (lin(h) * k, LIT, .1, 10. + slot)
GRANITE = mat("7d7f80", GRAN, .78); STONE_ = mat("8b8c8b", SMOOTH, .72); DARKG = mat("5c5f61", SMOOTH, .75); SETTS = mat("6a6a69", COB, .62); ROOF = mat("3d434c", SLATE, .50); BRICK = mat("84493a", BRK, .85); SOOT = mat("5f3a31", BRK, .88)
IRON = mat("1d2024", STEEL, .48, .55); PAINT = mat("c9c6ba", PLAIN, .55); CLAY = mat("8a4a33", PLAIN, .8); BRASS = mat("a5803f", PLAIN, .28, .9); RUBBER = mat("141415", PLAIN, .85); ROPE = mat("a08c66", CLOTH, .95); ZINC = mat("7b8288", STEEL, .45, .7)
OAK = lambda k=WX, h="7a5a3c": mat(h, k, .55)

class M_(Mesh):
    """A mesh that can be drawn in somebody else's corner: everything put in goes through the turn and the place on top."""
    def __init__(s, n): super().__init__(n); s.at = [(np.eye(3), np.zeros(3))]
    def tri(s, v, f, m, crease=38): R, t = s.at[-1]; super().tri(A(v, float) @ R.T + t, f, m, crease)
    def soft(s, g, m):
        """A flat sheet facing -z whose colour changes smoothly: m(x, y) -> material at each corner."""
        R, t = s.at[-1]; G = A(g, float); r, c = G.shape[:2]; n0 = s.n; nn = R @ A([0, 0, -1.])
        for p in G.reshape(-1, 3): q = m(p[0], p[1]); s.P.append(R @ p + t); s.N.append(nn); s.C.append(list(q[0]) + [q[1]]); s.U.append([q[2], q[3]]); s.n += 1
        for i in range(r - 1):
            for j in range(c - 1): a = n0 + i * c + j; s.F += [[a, a + 1, a + c], [a + 1, a + c + 1, a + c]]
    def go(s, t, R=None): R0, t0 = s.at[-1]; s.at.append((R0 @ (np.eye(3) if R is None else R), R0 @ A(t, float) + t0)); return s
    def __enter__(s): return s
    def __exit__(s, *a): s.at.pop()
def rotz(a): c, s = np.cos(a), np.sin(a); return A([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def face(M, x0, x1, y0, y1, m, holes=(), deep=.16, z=0., rim=None):
    """A wall facing -z with square openings (x0, x1, y0, y1); m may depend on the height: m(y)."""
    f = m if callable(m) else (lambda y: m); X = sorted({x0, x1, *[h[i] for h in holes for i in (0, 1)]}); Y = sorted({y0, y1, *getattr(f, "cuts", ()), *[h[i] for h in holes for i in (2, 3)]})
    for a, b in zip(X, X[1:]):
        for c, d in zip(Y, Y[1:]):
            x, y = (a + b) / 2, (c + d) / 2
            if c < y0 or d > y1 or any(h[0] < x < h[1] and h[2] < y < h[3] for h in holes): continue
            quad(M, (b, c, z), (a, c, z), (a, d, z), (b, d, z), f(y))
    for a, b, c, d in holes:
        r = rim or f((c + d) / 2); e = z + deep; quad(M, (a, c, z), (a, c, e), (a, d, e), (a, d, z), r); quad(M, (b, c, e), (b, c, z), (b, d, z), (b, d, e), r); quad(M, (b, c, z), (b, c, e), (a, c, e), (a, c, z), r); quad(M, (a, d, z), (a, d, e), (b, d, e), (b, d, z), r)
def inside(M, a, b, c, d, z, slot, k=1., seed=0):
    """A lit room through a window: bright round its lamp, darker to the floor and the corners, with a few dark shapes standing in it."""
    nx, ny = 7, 9; X, Y = np.linspace(b, a, nx), np.linspace(c, d, ny); q = np.random.default_rng(seed); lx, ly = a + (b - a) * q.uniform(.3, .7), c + (d - c) * .86; R = np.hypot(b - a, d - c); bx, bw, bh = a + (b - a) * q.uniform(.25, .75), (b - a) * q.uniform(.10, .18), (d - c) * q.uniform(.20, .34)
    def light(x, y): e = np.hypot(x - lx, y - ly) / R; u = (y - c) / (d - c); return lit("ffb264", slot, k * (.14 + .95 * np.exp(-(e / .42) ** 2)) * (.35 + .65 * min(1, max(0, (u - .06) / .22))))
    M.soft([[(x, y, z) for x in X] for y in Y], light); t = np.linspace(0, 2 * pi, 9); w = (b - a) * .10; M.tri([(lx, ly, z - .004)] + [(lx - w * np.cos(u), ly + w * .55 * np.sin(u), z - .004) for u in t[:-1]], [[0, 1 + i, 1 + (i + 1) % 8] for i in range(8)], lit("ffe6b8", slot, k * 2.0))
    v = np.linspace(pi, 0, 7); M.tri([(bx, c, z - .006)] + [(bx - bw * np.cos(u), c + bh * (.35 + .65 * np.sin(u)) if 0 < i < 6 else c, z - .006) for i, u in enumerate(v)], [[0, 1 + i, 2 + i] for i in range(6)], lit("5a2c14", slot, k * .30))
def sash(M, x, y, w, h, slot, frame=PAINT, curtain="7a3a30", plant=False, bars=1, z=.16):
    """A sash window in its hole: frame, bars, and the room behind, brightest near the ceiling where its lamp is."""
    a, b, c, d = x - w / 2, x + w / 2, y - h / 2, y + h / 2; inside(M, a, b, c, d, z + .05, slot, 1., int(abs(x * 31 + y * 17)))
    for s in (-1, 1):  # curtains drawn back, in folds
        n = 7; u = np.linspace(0, 1, n); top = x + s * (w / 2 - u * w * .27); low = x + s * (w / 2 - u * w * .17); k = z + .025 + .012 * np.cos(u * 5 * pi); M.grid([np.stack([low, 0 * u + c, k], 1), np.stack([x + s * (w / 2 - u * w * .16), 0 * u + c + h * .42, k], 1), np.stack([top, 0 * u + d, k], 1)], lambda r, i: lit(curtain, slot, .75 if i % 2 else .45), s < 0)
    t = .050; e = z - .03
    for cx, cy, ww, hh in ((a + t / 2, y, t, h), (b - t / 2, y, t, h), (x, c + t / 2, w, t), (x, d - t / 2, w, t), (x, y, w - .05, .042)): M.slab((cx, cy, e), (ww, hh, .05), frame, .008)
    for i in range(bars): M.slab((a + w * (i + 1) / (bars + 1), y, e + .008), (.022, h - .05, .03), frame)
    if plant:
        M.lathe([(.001, .0), (.045, .0), (.062, .11), (.052, .11)][::-1], CLAY, (x + .16, c + .05, z + .01), 8)
        for i in range(9): q = i * 2.4; M.tri([(x + .16, c + .15, z + .01), (x + .16 + .10 * np.cos(q), c + .24 + .09 * (i % 3), z + .01 - .03 * np.sin(q)), (x + .16 + .05 * np.cos(q + .5), c + .22 + .05 * (i % 3), z)], [[0, 1, 2], [0, 2, 1]], mat("2f4028", PLAIN, .7))
def sill(M, x, y, w, h, top=True): M.slab((x, y - h / 2 - .045, -.035), (w + .22, .09, .17), STONE_, .012); M.slab((x, y + h / 2 + .09, -.008), (w + .26, .18, .05), STONE_, .010) if top else None
def front_door(M, x, y, w, h, col, slot, hood=True):
    wood = mat(col, WY, .42); a = x - w / 2; M.slab((x, y + h / 2, .13), (w, h, .05), wood); dark = shade(wood, .62)
    for i in (-1, 1):
        for yy, hh in ((.50, .62), (1.28, .66)): M.slab((x + i * w * .235, y + yy, .098), (w * .36, hh, .014), dark, .006); M.slab((x + i * w * .235, y + yy, .092), (w * .25, hh - .12, .016), wood, .010)
    M.slab((x, y + .88, .090), (.24, .055, .018), BRASS, .005); M.lathe([(.001, -.05), (.026, -.045), (.030, -.025), (.014, 0)], BRASS, (x + w * .40, y + .93, .09), 8, "z"); t = .10
    for i in (-1, 1): M.slab((x + i * (w / 2 + t / 2), y + (h + .32) / 2, -.018), (t, h + .32, .07), PAINT, .010)
    quad(M, (x + w / 2, y + h + .06, .12), (a, y + h + .06, .12), (a, y + h + .30, .12), (x + w / 2, y + h + .30, .12), lit("ffcf90", slot, .8)); M.slab((x, y + h + .03, .06), (w, .06, .10), PAINT, .01); [M.slab((a + w * k / 3, y + h + .18, .09), (.02, .24, .03), PAINT) for k in (1, 2)]
    if hood:
        M.slab((x, y + h + .40, -.16), (w + .44, .09, .36), PAINT, .018); M.slab((x, y + h + .47, -.15), (w + .48, .03, .40), mat("50565c", PLAIN, .4, .4), .008)
        for i in (-1, 1): M.tri([(x + i * (w / 2 + .05) + s * .035, yy, zz) for s in (-1, 1) for yy, zz in ((y + h + .36, -.02), (y + h + .36, -.28), (y + h + .10, -.02))], [[0, 2, 1], [3, 4, 5], [0, 1, 4], [0, 4, 3], [1, 2, 5], [1, 5, 4], [2, 0, 3], [2, 3, 5]], PAINT, 10)
    M.slab((x, y - .09, -.17), (w + .34, .18, .42), STONE_, .018)
def gable_roof(M, x0, x1, E, D, rise, over=.34, side=.07, m=ROOF):
    """Ridge along x, slates on both slopes, a fascia and a gutter on the street side."""
    zs = [(-over, E - over * rise / (D / 2)), (D / 2, E + rise), (D + .2, E - .2 * rise / (D / 2))]; a, b = x0 - side, x1 + side; n = 8
    for (z0, y0), (z1, y1), k in ((zs[0], zs[1], 0), (zs[1], zs[2], 1)): quad(M, (b, y0, z0), (a, y0, z0), (a, y1, z1), (b, y1, z1), m)
    for x, s in ((a, -1), (b, 1)):
        for (z0, y0), (z1, y1) in zip(zs, zs[1:]): q = [(x, y0 - .10, z0), (x, y1 - .10, z1), (x, y1, z1), (x, y0, z0)]; quad(M, *(q if s < 0 else q[::-1]), shade(m, .8))
    for i in range(n): xx = a + (b - a) * (i + .5) / n; M.box((xx, E + rise + .015, D / 2), ((b - a) / n - .012, .07, .22), mat("4a3b36", PLAIN, .7), .02)
    z, y = zs[0]; M.slab((x0 / 2 + x1 / 2, y - .09, z + .05), (b - a, .17, .04), PAINT); w = np.linspace(0, pi, 6); g = [[(x, y - .05 - .065 * np.sin(t), z - .055 - .065 * np.cos(t)) for t in w] for x in (a, b)]; M.grid(g, ZINC, True); M.grid(g, shade(ZINC, .5), False)
def chimney(M, x, y, z, h, pots=2, m=SOOT):
    M.box((x, y + h / 2, z), (.50 + .22 * (pots - 1), h, .50), m); M.box((x, y + h - .18, z), (.60 + .22 * (pots - 1), .10, .60), m); M.box((x, y + h + .04, z), (.58 + .22 * (pots - 1), .09, .58), STONE_, .02)
    for i in range(pots): M.lathe([(.11, 0), (.095, .30), (.12, .33), (.12, .37), (.08, .37)][::-1], CLAY, (x + (i - (pots - 1) / 2) * .30, y + h + .08, z), 9)
def dish(M, x, y): M.tube([(x, y, 0), (x, y + .02, -.20)], .016, ZINC, 5); R = rotx(-.5) @ roty(.5); g = [[A([x, y + .05, -.24]) + R @ A([r * np.cos(t), r * np.sin(t), .06 - .55 * r * r * 1.0 - .06]) for t in np.linspace(0, 2 * pi, 13)] for r in (.001, .14, .27)]; M.grid(g, mat("9a9c9c", PLAIN, .5), True); M.grid(g, mat("6f7172", PLAIN, .5), False); M.tube([A([x, y - .15, -.28]), A([x, y + .05, -.24]) + R @ A([0, 0, -.30])], .009, ZINC, 4)

STYLES = {  # wall, eaves, rise, door, curtains, hood, chimney pots
    "a": (mat("a9a79c", REND, .85), 5.25, 1.55, "26404a", ("7a3a30", "6a6a4a", "7a3a30"), True, 2), "b": (BRICK, 5.55, 1.45, "3a2320", ("53607a", "8a6a3a", "53607a"), True, 3),
    "c": (mat("8798a0", REND, .85), 4.95, 1.70, "5a2a22", ("6f6a5c", "6a3a44", "44605a"), False, 2), "d": (mat("b09a70", REND, .85), 5.35, 1.40, "2b3a2c", ("465a70", "465a70", "7c5a34"), False, 1)}
def house(k, up):
    """One of the houses on the steps. The street climbs towards x * up; windows 0, 1 and 2 each have their own lamp."""
    wall_, E, rise, dcol, cur, hood, pots = STYLES[k]; M = M_("house_%s%s" % (k, "l" if up > 0 else "r")); D, L = 3.8, 2.88; dx, dy, dw = 1.60 * up, .68, .96; W = [(-1.2 * up, 1.75, 0), (-1.2 * up, 3.75, 1), (1.3 * up, 3.75, 2)]; w, h = .95, 1.15; base = .88
    skin = lambda y: GRANITE if y < base else wall_
    skin.cuts = (base,); face(M, -L, L, -1.7, E, skin, [(x - w / 2, x + w / 2, y - h / 2, y + h / 2) for x, y, _ in W] + [(dx - dw / 2, dx + dw / 2, dy, dy + 2.25)], .17)
    for s in (-1, 1): q = [(s * L, -1.7, 0), (s * L, -1.7, D), (s * L, E, D), (s * L, E + rise, D / 2), (s * L, E, 0)]; M.tri(q, [[0, 1, 2], [0, 2, 3], [0, 3, 4]] if s < 0 else [[0, 2, 1], [0, 3, 2], [0, 4, 3]], shade(wall_, .9))
    for s in (-1, 1):
        with M.go((s * L, 0, D / 2), roty(-s * pi / 2)): yy = E - .15; M.slab((0, yy, -.005), (.62, .82, .03), lit("20242a", 3)); [M.slab((xx, yy, -.03), (.05, .86, .04), PAINT, .006) for xx in (-.30, 0, .30)]; [M.slab((0, yy + k_, -.03), (.64, .05, .04), PAINT, .006) for k_ in (-.41, 0, .41)]; M.slab((0, yy - .48, -.05), (.82, .09, .14), STONE_, .012); M.slab((0, yy + .52, -.01), (.86, .16, .05), STONE_, .01); M.tube([(1.55, E - .5, -.06), (1.55, -1.2, -.06)], .045, mat("2c3134", STEEL, .5, .4), 6)
    for i, (x, y, s) in enumerate(W): sash(M, x, y, w, h, s, curtain=cur[i], plant=i == (ord(k) % 3), bars=1 if k in "ab" else 0); sill(M, x, y, w, h)
    front_door(M, dx, dy, dw, 1.93, dcol, 0, hood); M.slab((0, base + .03, -.02), (2 * L - 2.6, .07, .07), STONE_, .012) if 0 else None
    if k in "bd":  # corner stones
        for i in range(9):
            for s in (-1, 1): M.slab((s * (L - (.16 if i % 2 else .10)), base + .25 + i * .47, -.012), (.32 if i % 2 else .20, .42, .03), STONE_, .008)
    if k == "b": M.slab((0, 2.86, -.02), (2 * L, .14, .05), STONE_, .012)
    gable_roof(M, -L, L, E, D, rise); chimney(M, 2.35 * up, E + rise - .55, D / 2, 1.5, pots)
    px = -2.66 * up; M.tube([(px, E - .38, -.34), (px, E - .48, -.30), (px, E - .72, -.07), (px, .25, -.07), (px, .12, -.13)], .040, mat("2c3134", STEEL, .5, .4), 7); [M.slab((px, y, -.05), (.13, .03, .10), IRON) for y in (1.1, 2.6, 4.1)]
    if k in "ac": dish(M, 2.3 * up, 4.9 if k == "a" else 4.5)
    if k == "d": M.box((.15 * up, 3.75 - .68, -.14), (.9, .17, .20), mat("3a4a40", WX, .6), .012) if 0 else M.slab((-1.2 * up, 3.10, -.15), (1.0, .17, .18), OAK(WX, "4a3a2a"), .01); [M.tri([(-1.2 * up - .45 + .9 * i / 15, 3.18, -.15), (-1.2 * up - .50 + .9 * i / 15, 3.32 + .05 * (i % 3), -.19), (-1.2 * up - .39 + .9 * i / 15, 3.30, -.17)], [[0, 1, 2], [0, 2, 1]], mat("34472c" if i % 4 else "8a4650", PLAIN, .8)) for i in range(16)]
    M.slab((dx - .72 * up, dy + 1.45, -.01), (.15, .11, .02), mat("c8c4b4", PLAIN, .3), .004); M.box((dx - .72 * up, .55, -.20), (.30, .34, .30), CLAY, .03) if k in "ac" else None
    if k in "ac":
        for i in range(14): q = i * 2.4; c = A([dx - .72 * up, .72, -.20]); M.tri([c, c + A([.20 * np.cos(q), .22 + .10 * (i % 3), .15 * np.sin(q)]), c + A([.13 * np.cos(q + .6), .14, .11 * np.sin(q + .6)])], [[0, 1, 2], [0, 2, 1]], mat("2c3c27", PLAIN, .75))
    return M
def wren_house():
    """At the head of the steps, its gable to the sea. The window under the gable belongs to Wren."""
    M = M_("wren_house"); W, E, R, D = 3.9, 5.6, 2.9, 5.2; w_ = mat("bdb9ac", REND, .85); skin = lambda y: GRANITE if y < .75 else w_
    skin.cuts = (.75,); y0 = 4.7; holes = [(-.73, .73, y0 - .73, min(E, y0 + .73)), (-2.9, -1.9, 1.15, 2.35), (1.9, 2.9, 1.15, 2.35), (-.50, .50, .16, 2.40)]; face(M, -W, W, -1, E, skin, holes, .17)
    face(M, -.73, .73, E, E, w_) if 0 else None; M.tri([(W, E, 0), (-W, E, 0), (0, E + R, 0)], [[0, 1, 2]], w_)
    for s in (-1, 1): q = [(s * W, -1, 0), (s * W, -1, D), (s * W, E, D), (s * W, E, 0)]; quad(M, *(q if s < 0 else q[::-1]), shade(w_, .9)); n = A([s * R, W, 0]) / np.hypot(R, W); e = A([0, E + R + .05, 0]); f = A([s * (W + .35), E + .05 - .35 * R / W, 0]); a, b, c, d = e + A([0, 0, -.30]), f + A([0, 0, -.30]), f + A([0, 0, D]), e + A([0, 0, D]); quad(M, *((a, b, c, d) if s < 0 else (d, c, b, a)), ROOF); lo = A([0, -.24, 0]); quad(M, *((a + lo, b + lo, b, a) if s > 0 else (a, b, b + lo, a + lo)), PAINT); quad(M, *((a + lo, d + lo, c + lo, b + lo) if s < 0 else (b + lo, c + lo, d + lo, a + lo)), shade(PAINT, .5))
    for x in (-2.4, 2.4): sash(M, x, 1.75, 1.0, 1.2, 1); sill(M, x, 1.75, 1.0, 1.2)
    sill(M, 0, y0, 1.46, 1.46, False); M.slab((0, y0 + .82, -.01), (1.75, .18, .05), STONE_, .01); front_door(M, 0, .16, 1.0, 1.93, "2f4350", 1); chimney(M, 2.3, E + .8, 3.2, 2.6, 2)
    M.tube([(0, E + R, .1), (0, E + R + 1.1, .1)], .02, IRON, 5); M.slab((.05, E + R + .9, .1), (.55, .05, .02), IRON); M.tri([(.45, E + R + .78, .1), (.45, E + R + 1.02, .1), (.20, E + R + .9, .1)], [[0, 1, 2], [0, 2, 1]], IRON)
    return M
def wren_window(): M = M_("wren_window"); sash(M, 0, 0, 1.46, 1.46, 0, curtain="8a5a3a", bars=1, z=.05); return M

def steps():
    """Thirty-six steps of setts with granite edges, a drain down each side, and the square at the top."""
    M = M_("steps")
    for k in range(36):
        z, y = 6 + 1.5 * k, .22 * (k + 1); xs = np.r_[-3.72, np.sort(rng.uniform(-3.4, 3.4, 6) * .25 + np.linspace(-2.7, 2.7, 6)), 3.72]
        for a, b in zip(xs, xs[1:]): M.slab(((a + b) / 2, y - .115 - .002 * rng.random(), z + .16), (b - a - .010, .23, .32), shade(STONE_, .86 + .22 * rng.random()), .022); quad(M, (b - .005, y, z + .02), (a + .005, y, z + .02), (a + .005, y, z + .32), (b - .005, y, z + .32), shade(STONE_, .86 + .2 * rng.random()))
        for a, b, m in ((-3.72, -3.42, DARKG), (-3.42, 3.42, SETTS), (3.42, 3.72, DARKG)): d = .03 if m is DARKG else .004; quad(M, (b, y - d, z + .32), (a, y - d, z + .32), (a, y - d, z + 1.52), (b, y - d, z + 1.52), m)
    y = .22 * 36; quad(M, (15, y, 60), (-15, y, 60), (-15, y, 76), (15, y, 76), SETTS)
    for s in (-1, 1): quad(M, *[(s * x, yy, 60) for x, yy in ((15, -1), (3.72, -1), (3.72, y), (15, y))][::s], GRANITE)
    return M
def hill():
    """The town behind: terraces with walls of granite, where more houses stand and look at the sea."""
    M = M_("hill")
    for s in (-1, 1):
        for k in range(4): z = 15 + 11.5 * k; y = 1.6 + 1.9 * k; a, b = (8.2, 46); q = [(s * b, -2, z), (s * a, -2, z), (s * a, y, z), (s * b, y, z)]; quad(M, *(q if s > 0 else q[::-1]), GRANITE); q = [(s * b, y, z), (s * a, y, z), (s * a, y, z + 11.6), (s * b, y, z + 11.6)]; quad(M, *(q if s > 0 else q[::-1]), SETTS); M.slab((s * 27, y + .5, z + .1), (37.6, .10, .28), STONE_); q = [(s * b, y, z + .02), (s * a, y, z + .02), (s * a, y + .48, z + .02), (s * b, y + .48, z + .02)]; quad(M, *(q if s > 0 else q[::-1]), GRANITE)
    return M
def quay():
    M = M_("quay"); Q = -4.2; xs = np.arange(-30, 30.1, 1.25)
    for a, b in zip(xs, xs[1:]):
        c = shade(STONE_, .82 + .25 * rng.random()); M.slab(((a + b) / 2, -.17, Q + .36), (b - a - .012, .36, .72), c, .035); quad(M, (b - .006, .01, Q + .035), (a + .006, .01, Q + .035), (a + .006, .01, Q + .72), (b - .006, .01, Q + .72), c)
    face(M, -30, 30, -5, -.3, GRANITE, z=Q + .02); X = [-30, -7.5, 7.5, 30]
    quad(M, (30, 0, Q + .72), (-30, 0, Q + .72), (-30, 0, 6.02), (30, 0, 6.02), SETTS)
    for z in (-2.55, 1.9):  # the crane's rails, sunk in the setts
        for a, b in ((-30, -4.6), (4.6, 30)): quad(M, (b, .008, z), (a, .008, z), (a, .008, z + .34), (b, .008, z + .34), DARKG); M.box(((a + b) / 2, .012, z + .17), (b - a, .02, .07), mat("70757a", PLAIN, .25, .8)); M.box(((a + b) / 2, .011, z + .24), (b - a, .006, .05), mat("0c0c0d", PLAIN, .9))
    for x in (-26, -21.5, -17, -12.5, -8, 8, 12.5, 17, 21.5, 26):
        for dx in (-.55, .55): M.box((x + dx, -1.4, Q - .09), (.24, 2.5, .20), OAK(WY, "3f3022"), .02)
        M.lathe([(.24, -.10), (.38, -.08), (.42, 0), (.38, .08), (.24, .10)], RUBBER, (x, -.75, Q - .22), 14, "z"); M.tube([(x - .2, -.45, Q - .2), (x - .25, -.1, Q - .03)], .02, IRON, 5)
    for x in (-15, -5.2, 6.2, 14): bollard(M, x, -3.62)
    for s in (-.19, .19): M.tube([(-3.9 + s, .28, Q + .25), (-3.9 + s, .30, Q - .02), (-3.9 + s, .1, Q - .12), (-3.9 + s, -3, Q - .12)], .022, IRON, 6)
    for i in range(9): M.tube([(-4.09, -.15 - .28 * i, Q - .12), (-3.71, -.15 - .28 * i, Q - .12)], .014, IRON, 5)
    for x, z in ((3.4, .8), (-9, .2)): M.box((x, .006, z), (.62, .02, .62), IRON); [M.box((x - .22 + .11 * i, .018, z), (.05, .012, .5), mat("08090a", PLAIN, .9)) for i in range(5)]
    return M
def bollard(M, x, z, s=1.): M.lathe([(.001, 0), (.25, 0), (.25, .05), (.17, .08), (.135, .20), (.145, .36), (.21, .42), (.215, .47), (.15, .53), (.001, .55)][::-1], IRON, (x, 0, z), 16)
def bollard_(): M = M_("bollard"); bollard(M, 0, 0); return M
def warehouse():
    M = M_("warehouse"); W, E, R, D = 4.95, 6.6, 2.5, 8.; skin = lambda y: GRANITE if y < 1.1 else BRICK
    skin.cuts = (1.1,); holes = [(-1.6, 1.6, 0, 3.1), (-4.0, -2.7, 1.5, 3.3), (2.7, 4.0, 1.5, 3.3), (-.85, .85, 4.3, 6.4), (-3.9, -2.6, 4.5, 6.1), (2.6, 3.9, 4.5, 6.1)]; face(M, -W, W, -1, E, skin, holes, .30, rim=SOOT); M.tri([(W, E, 0), (-W, E, 0), (0, E + R, 0)], [[0, 1, 2]], BRICK)
    for s in (-1, 1):
        q = [(s * W, -1, 0), (s * W, -1, D), (s * W, E, D), (s * W, E, 0)]; quad(M, *(q if s < 0 else q[::-1]), shade(BRICK, .9)); a, b, c, d = A([0, E + R + .06, -.18]), A([s * (W + .25), E + .06 - .25 * R / W, -.18]), A([s * (W + .25), E + .06 - .25 * R / W, D]), A([0, E + R + .06, D]); quad(M, *((a, b, c, d) if s < 0 else (d, c, b, a)), ROOF); lo = A([0, -.26, 0]); quad(M, *((a + lo, b + lo, b, a) if s > 0 else (a, b, b + lo, a + lo)), STONE_)
        for i in range(8): M.slab((s * .8 * (1 if 1 else 0), 0, 0), (0.001, .001, .001), STONE_) if 0 else None
        for i in range(8): M.slab((s * (1.85 - .0), .30 + i * .44, -.02), (.42 if i % 2 else .28, .40, .05), STONE_, .012)
    M.slab((0, 3.32, -.03), (4.3, .42, .08), STONE_, .02); M.slab((0, 6.52, -.02), (2.2, .24, .06), STONE_, .015)
    for s in (-1, 1):  # sliding doors, one not quite shut
        x = s * .80; M.slab((x, 1.52, .20 if s > 0 else .26), (1.62, 3.05, .07), mat("3b4a47", WY, .6)); [M.slab((x, y, (.20 if s > 0 else .26) - .05), (1.58, .15, .05), mat("324040", WX, .6), .01) for y in (.25, 1.5, 2.85)]
        M.slab((s * .42, 5.34, .20), (.82, 2.06, .06), mat("3b4a47", WY, .6)); [M.slab((s * .42, y, .16), (.80, .13, .04), mat("324040", WX, .6)) for y in (4.5, 6.1)]
    M.box((0, 3.06, .02), (3.9, .12, .10), IRON); M.box((0, 7.15, -.9), (.20, .28, 2.2), mat("23282c", STEEL, .5, .5)); M.lathe([(.16, -.04), (.17, 0), (.16, .04)], IRON, (0, 6.9, -1.7), 12, "x"); M.tube([(.16, 6.85, -1.7), (.16, 4.9, -1.7)], .012, IRON, 4); M.box((.16, 4.8, -1.7), (.12, .2, .10), mat("7c6320", STEEL, .6), .02)
    for a, b, c, d in holes[1:3] + holes[4:]:
        quad(M, (b, c, .26), (a, c, .26), (a, d, .26), (b, d, .26), lit("20242a", 3)); M.slab(((a + b) / 2, d + .12, -.01), (b - a + .3, .24, .06), SOOT, .01); M.slab(((a + b) / 2, c - .06, -.05), (b - a + .2, .12, .16), STONE_, .015)
        for i in range(1, 4): M.slab((a + (b - a) * i / 4, (c + d) / 2, .22), (.035, d - c, .04), IRON)
        for i in range(1, 4): M.slab(((a + b) / 2, c + (d - c) * i / 4, .23), (b - a, .030, .04), IRON)
    for x in (-4.6,): M.tube([(x, E - .1, -.10), (x, .2, -.10)], .055, IRON, 7)
    return M
def lattice(M, a, b, w0, w1, n, m, r=.045):
    """A girder of four rails with crossed struts between them, from a to b."""
    a, b = A(a, float), A(b, float); d = (b - a) / np.linalg.norm(b - a); u = np.cross(d, [0, 0, 1.] if abs(d[2]) < .9 else [1., 0, 0]); u /= np.linalg.norm(u); v = np.cross(d, u); P = lambda t, i: a + (b - a) * t + (u * (1 if i in (0, 3) else -1) + v * (1 if i < 2 else -1)) * (w0 + (w1 - w0) * t) / 2
    for i in range(4): M.tube([P(0, i), P(1, i)], r, m, 5)
    for k in range(n):
        for i in range(4): M.tube([P(k / n, i), P((k + 1) / n, (i + 1) % 4)], r * .55, m, 3); M.tube([P((k + 1) / n, i), P((k + 1) / n, (i + 1) % 4)], r * .55, m, 3)
def crane():
    """A portal crane on the quay rails, its jib up and its hook swinging over the water."""
    M = M_("crane"); Y = mat("8c7434", STEEL, .6, .2); G = mat("4b555c", STEEL, .55, .3)
    for x in (-2.3, 2.3):
        for z in (-2.22, 2.22): M.tube([(x, .5, z), (x * .62, 6.2, z * .55)], [.20, .16], G, 8); M.box((x, .28, z), (1.1, .36, .34), G, .04); [M.lathe([(.001, -.06), (.19, -.06), (.19, .06), (.001, .06)], IRON, (x + k, .19, z), 12, "z") for k in (-.32, .32)]
        M.tube([(x * .84, 2.8, -1.8), (x * .84, 2.8, 1.8)], .09, G, 6); M.tube([(x, .5, -2.2), (x * .84, 2.8, 1.8)], .06, G, 5)
    for z in (-1, 1): M.tube([(-1.95, 2.8, z * 1.8), (1.95, 2.8, z * 1.8)], .09, G, 6); M.tube([(-2.3, .5, z * 2.2), (1.95, 2.8, z * 1.8)], .06, G, 5)
    M.box((0, 6.35, 0), (3.6, .35, 3.2), G, .05); M.lathe([(.9, 6.5), (.9, 6.9)][::-1], IRON, n=18); M.box((0, 7.05, .5), (2.4, .24, 4.4), Y, .03); M.box((0, 8.2, 1.3), (2.2, 2.1, 2.4), Y, .06); M.box((0, 9.35, 1.3), (2.4, .14, 2.7), G, .03); M.box((0, 7.9, 2.9), (2.0, 1.1, .8), IRON, .05)
    M.box((1.45, 8.0, -.9), (.95, 1.5, 1.2), Y, .05); quad(M, (1.86, 7.75, -1.51), (1.04, 7.75, -1.51), (1.04, 8.6, -1.51), (1.86, 8.6, -1.51), lit("20242a", 3)); quad(M, (1.93, 7.75, -.4), (1.93, 7.75, -1.4), (1.93, 8.6, -1.4), (1.93, 8.6, -.4), lit("20242a", 3))
    tip = A([0, 19.5, -11.5]); lattice(M, (0, 7.4, -.9), tip, 1.15, .45, 15, Y, .055); lattice(M, (0, 7.2, 1.4), (0, 12.6, 1.9), .8, .5, 5, Y, .05)
    for t in (.55, 1.): p = A([0, 7.4, -.9]) * (1 - t) + tip * t; [M.tube([(s * .18, 12.6, 1.9), p + A([s * .15, .1, 0])], .020, IRON, 3) for s in (-1, 1)]
    M.lathe([(.24, -.05), (.26, 0), (.24, .05)], IRON, tip, 12, "x"); [M.tube([tip + A([s * .06, 0, -.25]), A([s * .06, 7.0, -11.75])], .014, IRON, 3) for s in (-1, 1)]; M.box((0, 6.75, -11.75), (.3, .5, .22), mat("7c6320", STEEL, .5), .04); M.tube([(0, 6.5, -11.75), (0, 6.25, -11.75), (.12, 6.1, -11.75), (.16, 6.22, -11.75)], .035, IRON, 6)
    for i in range(20): M.box((-1.55, .9 + i * .27, -1.25 + .00 * i), (.34, .025, .025), IRON)
    [M.tube([(-1.55 + s * .17, .5, -1.25), (-1.55 + s * .17, 6.4, -1.25)], .018, IRON, 4) for s in (-1, 1)]
    return M
def seawall():
    """The long sea wall, curving out to a white lighthouse. Its lamp is out: that is why the boats need Wren's."""
    M = M_("seawall"); P = np.stack([smooth(np.linspace(0, 1, 26), [0, .3, .65, 1], [-28, -41, -49, -44]), np.linspace(-3, -125, 26)], 1); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; n = np.stack([-d[:, 1], d[:, 0]], 1); prof = [(-3.4, -4), (-2.6, .9), (-1.7, .95), (-1.65, 2.1), (-1.0, 2.1), (-.95, .9), (2.4, .85), (3.2, -4)]
    M.grid([[(p[0] + m[0] * a, y, p[1] + m[1] * a) for p, m in zip(P, n)] for a, y in prof], lambda r, c: SETTS if r == 5 else (STONE_ if r in (1, 3) else GRANITE), True, 20); return M
def beacon():
    """The lighthouse as it is seen from the quay, far off."""
    M = M_("beacon"); c = (-44, .8, -127); w_ = mat("c9cac6", REND, .7)
    M.lathe([(5.2, -5), (5.0, 0), (4.6, .3), (3.0, .3)][::-1], GRANITE, c, 22); M.lathe([(2.6, .2), (2.5, 2), (2.1, 9), (1.8, 15), (1.78, 15.4), (2.2, 15.9), (2.6, 16.0), (2.6, 16.2), (1.4, 16.2)][::-1], w_, c, 24); M.lathe([(1.25, 16.2), (1.25, 17.0)][::-1], w_, c, 14); M.lathe([(1.2, 17.0), (1.2, 18.8)][::-1], lit("20242a", 3), c, 12); M.lathe([(1.45, 18.8), (1.4, 18.95), (.8, 19.8), (.18, 20.1), (.14, 20.6), (.001, 20.9)][::-1], mat("23282d", STEEL, .5, .5), c, 14)
    for i in range(12): a = i * pi / 6; M.tube([(c[0] + 2.5 * np.cos(a), c[1] + 16.2, c[2] + 2.5 * np.sin(a)), (c[0] + 2.5 * np.cos(a), c[1] + 17.2, c[2] + 2.5 * np.sin(a))], .035, IRON, 4); M.box((c[0] + 1.22 * np.cos(a), c[1] + 17.9, c[2] + 1.22 * np.sin(a)), (.07, 1.8, .07), IRON)
    a = np.linspace(0, 2 * pi, 19); M.tube(np.stack([c[0] + 2.5 * np.cos(a), 0 * a + c[1] + 17.2, c[2] + 2.5 * np.sin(a)], 1), .035, IRON, 4); return M
def headland():
    """The land the town stands in front of, for when it is seen from out at sea: two dark arms of moor ending in cliffs, and a hill behind."""
    import scipy.ndimage as nd; M = M_("headland"); q = np.random.default_rng(8); x, z = np.linspace(-210, 210, 85), np.linspace(-14, 190, 42); X, Z = np.meshgrid(x, z); n = nd.gaussian_filter(q.normal(size=X.shape), 2.2); n /= np.abs(n).max(); f = nd.gaussian_filter(q.normal(size=X.shape), .8); f /= np.abs(f).max(); sm = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1))
    shore = -6 + 34 * sm((np.abs(X) - 70) / 130) + 9 * n; cliff = sm((Z - shore) / 9) * sm((np.abs(X) - 31) / 9); back = sm((Z - 66) / 16); H = -5 + np.maximum(cliff, back) * (13 + 5 * n + 1.3 * f) + 17 * sm((Z - 66) / 90) * (1 + .5 * n); H = np.where((np.abs(X) < 46) & (Z < 66), np.minimum(H, -3 + .1 * Z), H)
    G = np.stack([X, H, Z], 2); st = np.gradient(H, z, axis=0) ** 2 + np.gradient(H, x, axis=1) ** 2; tone = q.uniform(.75, 1.2, X.shape); M.grid(G, lambda a, b: shade(GRANITE, .55 * tone[a, b]) if st[a, b] > .45 or H[a, b] < 1.5 else shade(mat("39402c", CLOTH, .95), tone[a, b]), True, 40); return M
def rock(M, c, r, q, m=GRANITE):
    """A boulder: a ball pushed about by a few flat cuts."""
    import trimesh; b = trimesh.creation.icosphere(2, 1.); v = A(b.vertices); d = q.normal(size=(11, 3)); d /= np.linalg.norm(d, axis=1)[:, None]; k = q.uniform(.55, .95, 11); h = v @ d.T; v = v * np.min(np.where(h > 1e-3, k / np.maximum(h, 1e-3), 9), axis=1).clip(0, 1)[:, None]; M.tri(v * A(r) + A(c), b.faces, m, 24)
def lighthouse():
    """The great light at the end of the wall, close to: its gallery is 34 up, and somebody has to stand on it in a storm. Its middle is 4.9 behind the place he stands."""
    M = M_("lighthouse"); q = np.random.default_rng(3); C = A([0, 0, 4.9]); w_ = mat("c9cac6", REND, .7); S = lambda p, m, n=40: M.lathe(p[::-1], m, C, n)
    S([(13.5, -5), (12.2, -.4), (11.6, .9), (11.3, 1.0), (6.9, 1.05)], GRANITE); S([(7.1, 1.0), (7.0, 2.6), (6.85, 2.7)], STONE_)
    R_ = lambda y: 4.75 + 2.1 * (1 - (y - 2.7) / 29.6) ** 1.7
    for a, b, m in ((2.7, 13, w_), (13, 18.5, w_), (18.5, 32.3, w_)): S([(R_(y), y) for y in np.linspace(a, b, 7)], m)
    for y in (13, 18.5, 30.6): S([(R_(y), y - .14), (R_(y) + .10, y - .10), (R_(y) + .10, y + .10), (R_(y), y + .14)], STONE_)
    S([(4.75, 32.2), (5.2, 32.5), (5.35, 32.9), (7.35, 33.45), (7.62, 33.52), (7.70, 33.60), (7.70, 33.92), (7.62, 34.0)], STONE_, 64); S([(7.62, 34.0), (7.10, 34.0)], DARKG, 64); S([(7.10, 34.0), (2.1, 34.0)], GRANITE, 64)
    for i in range(28):
        t = i * 2 * pi / 28
        with M.go(C, roty(t)): M.box((0, 32.95, -5.9), (.30, .62, 1.5), STONE_, .05, rotx(.24))
    for i in range(44):
        t = i * 2 * pi / 44; x, z = 7.42 * np.sin(t), 7.42 * np.cos(t); big = i % 4 == 0; M.tube([C + A([x, 34, z]), C + A([x, 34.55 + .06 * big, z])], .034 if big else .016, IRON, 6)
        if big: M.lathe([(.001, 0), (.05, .03), (.06, .065), (.04, .11), (.001, .125)][::-1], IRON, C + A([x, 34.60, z]), 8); M.lathe([(.09, 0), (.08, .03), (.04, .05)][::-1], IRON, C + A([x, 34, z]), 8)
    a = np.linspace(0, 2 * pi, 65)
    for y, rr in ((34.55, .034), (34.28, .015), (34.10, .015)): M.tube(np.stack([7.42 * np.sin(a), 0 * a + y, 4.9 + 7.42 * np.cos(a)], 1), rr, IRON, 6)
    # the lantern house. Its lamp is out
    S([(2.1, 34), (2.1, 34.9), (2.22, 34.95), (2.22, 35.08), (2.0, 35.08)], w_, 32); S([(1.95, 35.05), (1.95, 37.9)], lit("20242a", 3), 24); S([(2.35, 37.85), (2.38, 38.05), (2.2, 38.15), (1.8, 38.9), (1.1, 39.5), (.45, 39.75), (.42, 40.0), (.55, 40.15), (.50, 40.5), (.12, 40.72), (.05, 40.8), (.02, 43.2), (.001, 43.3)], mat("2b3a3c", STEEL, .5, .5), 32)
    for i in range(12):
        t = i * pi / 6; x, z = np.sin(t), np.cos(t); M.tube([C + A([1.99 * x, 35.05, 1.99 * z]), C + A([1.99 * x, 37.9, 1.99 * z])], .035, IRON, 5); u = t + pi / 6; M.tube([C + A([1.98 * x, 36.45, 1.98 * z]), C + A([1.98 * np.sin(u), 36.45, 1.98 * np.cos(u)])], .024, IRON, 5)
    for t, y in ((.5, 9), (2.3, 15.7), (4.1, 22), (5.9, 27), (3.2, 27), (1.3, 22)):  # slit windows up the stair
        with M.go(C, roty(t)): rr = R_(y); M.box((0, y, -rr + .05), (.62, 1.5, .30), STONE_, .04); M.slab((0, y, -rr - .112), (.34, 1.15, .01), lit("20242a", 3)); M.box((0, y, -rr - .12), (.03, 1.15, .03), IRON); M.box((0, y - .78, -rr - .08), (.80, .12, .30), STONE_, .03)
    with M.go(C, roty(pi)): M.box((0, 2.3, -6.95), (1.9, 2.9, .5), STONE_, .06); M.slab((0, 2.1, -7.21), (1.15, 2.1, .04), mat("27414a", WY, .5), .01)
    for i in range(46): t = q.uniform(0, 2 * pi); rr = q.uniform(11.2, 15.5); k = q.uniform(.9, 2.3) * (1.15 - (rr - 11) * .08); rock(M, (rr * np.sin(t), q.uniform(-.9, .35) - (rr - 11) * .22, 4.9 + rr * np.cos(t)), k * q.uniform(.75, 1.2, 3) * A([1, .72, 1]), q, shade(GRANITE, q.uniform(.55, .85)))
    return M
def warship(hit=False):
    """A Royalist ship of the line, close to: bow at -z. hit: the lightning has been down her main mast."""
    M = M_("warship_hit" if hit else "warship"); q = np.random.default_rng(5); TAR = mat("232126", WZ, .5); RED = mat("7c1a1c", WZ, .5); GOLD = mat("b08a45", PLAIN, .32, .85); SP = mat("4a3626", WY, .6); SX = mat("4a3626", WX, .6); CL = mat("7e3029", CLOTH, .95); CHAR = mat("0d0b0b", CLOTH, .95); EM = lambda k: lit("ff5a18", 1, k)
    z = np.r_[np.linspace(-7.9, 3.3, 20), np.linspace(3.5, 7.4, 7)]; w = 2.35 * np.sqrt(np.clip(1 - np.clip((-z - 1) / 6.95, 0, 1) ** 2.2, .004, 1)) * np.interp(z, [-8, 3, 7.4], [1, 1, .76]); up = .020 * z ** 2 + .85 * (z > 3.4) + .35 * np.clip((-z - 5) / 2, 0, 1)
    hs = [1, .955, .95, .78, .73, .72, .62, .52, .42, .30, .16, .0, -.3]; prof = [(np.interp(h, [-.3, .2, .6, 1], [.62, .96, 1.03, 1.0]), h) for h in hs]; tone = q.uniform(.75, 1.25, 20); cols = lambda r, c: GOLD if r in (0, 4) else (shade(RED, tone[r]) if r in (2, 3) else shade(TAR, tone[r]))
    Y = lambda h, u: np.where(h > 0, h * (2.95 + u), h * 4)
    for s in (-1, 1): M.grid([[(s * k * a, y, b) for a, b, y in zip(w, z, Y(h, up))] for k, h in prof], cols, s < 0, 24)
    f = [[(s * w[0] * k * 1.01, float(Y(h, up[0])), -7.9) for s in (-1, 1)] for k, h in prof]; M.grid(f, TAR, False); M.grid(f, TAR, True); M.tube([(0, 3.5, -7.9), (0, 1.6, -7.98), (0, -1.1, -7.9)], .20, shade(TAR, 1.2), 8)
    for s in (-1, 1): M.grid([[(s * (a - .12) * (a > .2), y, b) for a, b, y in zip(w, z, Y(1, up) - d)] for d in (0, .75)], shade(TAR, 1.5), s > 0); M.grid([[(s * max(a - o, 0), y + .03, b) for a, b, y in zip(w, z, Y(1, up))] for o in (-.06, .16)], SX, s < 0)
    e = [(s * w[-1] * k, Y(h, up[-1]), 7.4) for s in (1, -1) for k, h in prof]; n = len(prof); M.tri(e, [f for i in range(n - 1) for f in ([i, i + 1, n + i], [i + 1, n + i + 1, n + i])] + [f for i in range(n - 1) for f in ([i, n + i, i + 1], [i + 1, n + i, n + i + 1])], RED)
    zs = np.linspace(-2.2, 2.2, 17)
    for lo, hi, dy in ((-7.6, 3.4, 2.25), (3.4, 7.35, 3.25)):  # decks
        k = (z >= lo - .2) & (z <= hi + .1); M.grid([[(s * a * .97, dy - .012 + .020 * b * b * (dy < 3), b) for a, b in zip(w[k], z[k])] for s in (-1, 1)], mat('1c1712', WZ, .7), False)
        for xa, xb in zip(zs, zs[1:]):
            m_ = max(abs(xa), abs(xb)); ok = np.linspace(lo, hi, 60); ok = ok[np.interp(ok, z, w) > m_ + .05]
            if len(ok) < 3 or ok[-1] - ok[0] < .8: continue
            cut = np.r_[ok[0], np.sort(q.uniform(ok[0] + .3, ok[-1] - .3, 2)), ok[-1]]
            for a, b in zip(cut, cut[1:]): f_ = lambda t: dy + .020 * t * t * (dy < 3); m = shade(mat("77664f", WZ, .55), q.uniform(.6, 1.1) * (.35 if hit and abs((a + b) / 2) < 3 else 1)); quad(M, (xb - .008, f_(a), a), (xa + .008, f_(a), a), (xa + .008, f_(b), b), (xb - .008, f_(b), b), m)
    M.slab((0, 2.95, 3.4), (4.3, 1.5, .10), shade(TAR, 1.4)); [M.slab((x, 2.95, 3.33), (.5, .55, .03), lit("ffb264", 0, .9)) for x in (-1.35, 1.35)]; M.slab((0, 2.85, 3.33), (.7, 1.1, .04), RED)
    with M.go((0, 0, 7.43), roty(pi)):
        for i in range(4): x = -1.05 + .7 * i; inside(M, x - .22, x + .22, 2.45, 3.05, -.01, 0, 1., i); [M.box((x + o, 2.75, -.03), (.05, .66, .05), GOLD, .01) for o in (-.24, 0, .24)]; M.box((x, 2.75, -.03), (.48, .04, .05), GOLD, .01)
    M.box((0, 2.30, 7.47), (3.2, .10, .08), GOLD, .02); M.box((0, 3.22, 7.47), (3.2, .10, .08), GOLD, .02)
    for x in (-1.25, 1.25): M.tube([(x, 4.5, 7.2), (x, 5.25, 7.4)], .05, IRON, 6); M.lathe([(.001, 0), (.14, .03), (.18, .12), (.16, .42), (.08, .52), (.001, .58)][::-1], lit("ffc070", 0, 1.8), (x, 5.25, 7.4), 10); M.lathe([(.18, .44), (.05, .66), (.001, .70)][::-1], GOLD, (x, 5.25, 7.4), 10)
    for s in (-1, 1):  # gun ports, their lids up
        for zz in (-4.4, -2.5, -.6, 1.3, 3.2, 5.1):
            a, u = np.interp(zz, z, w), np.interp(zz, z, up); y = float(Y(.40, u))
            with M.go((s * (a * 1.005), y, zz), roty(-s * pi / 2)): M.slab((0, 0, 0), (.52, .46, .06), mat("050505", PLAIN, .9)); M.slab((0, .36, -.18), (.56, .05, .40), RED, .01); M.lathe([(.001, 0), (.09, .02), (.09, .40), (.12, .46), (.06, .46)], IRON, (0, 0, 0), 9, "z") if 0 else M.tube([(0, 0, .1), (0, 0, -.42)], .095, IRON, 8)
        M.tube([(s * .95, 2.6, -6.7), (s * 1.25, 1.1, -6.9)], .03, IRON, 4); M.box((s * 1.27, .9, -6.9), (.08, .9, .08), IRON); M.box((s * 1.27, .5, -6.9), (.08, .10, .7), IRON, .02)
    M.tube([(0, 3.3, -6.6), (0, 5.0, -10.6), (0, 5.7, -12.4)], [.19, .12, .05], SP, 8); M.box((0, 2.42, -2.2), (1.3, .24, 1.3), shade(TAR, 1.3), .03); [M.slab((0, 2.56, -2.75 + .22 * i), (1.1, .03, .06), shade(SX, .7)) for i in range(6)]
    M.lathe([(.001, .75), (.34, .72), (.36, .62), (.20, .55), (.18, .2), (.30, .05), (.30, 0)], SP, (0, 2.3, -5.4), 12)
    with M.go((.0, 2.62, 1.95)): g = [[(k * .62 * np.sin(t), .42 - .42 * np.cos(t * .98), v) for t in np.linspace(-1.45, 1.45, 7)] for v, k in ((-1.15, .15), (-.7, .8), (0, 1), (.7, .9), (1.05, .7))]; M.grid(g, shade(SX, 1.5), False); M.grid(g, shade(SX, 1.1), True)
    def sail(at, R, a, b, wa, wb, torn, c=CL, seed=0):
        """One square sail, bellied by the wind. torn: how much of it the fire has had."""
        nx, ny = (18, 12) if torn else (12, 6); r_ = np.random.default_rng(seed); u, t = np.linspace(-1, 1, nx + 1), np.linspace(0, 1, ny + 1)
        def pt(x, k): return (x * (wa + (wb - wa) * k), a + (b - a) * k + .5 * (1 - k) * x * x, -.1 - 1.05 * np.sin(pi * (k * .8 + .1)) * (1 - .6 * x * x))
        with M.go(at, R):
            M.tube([(-wb - .45, b + .1, 0), (0, b + .12, 0), (wb + .45, b + .1, 0)], [.05, .10, .05], SX, 6)
            if not torn:
                g = [[pt(x, k) for x in u] for k in t]; m = lambda r, k: shade(c, (.86 if k % 3 == 0 else 1) * (.6 + .5 * r / ny)); M.grid(g, m, False, 50); M.grid(g, m, True, 50); return
            import scipy.ndimage as nd; F = nd.gaussian_filter(r_.random((ny + 1, nx + 1)), (1.5, .9)); F = (F - F.min()) / np.ptp(F) + .9 * (t[:, None] - .5); lim = np.quantile(F, torn); v, f, ms = [], [], []
            for i in range(ny):  # every small triangle of cloth is cut along the line the fire reached
                for k in range(nx):
                    for tri in (((i, k), (i, k + 1), (i + 1, k)), ((i, k + 1), (i + 1, k + 1), (i + 1, k))):
                        o = []
                        for (r0, c0), (r1, c1) in zip(tri, tri[1:] + tri[:1]):
                            e0, e1 = F[r0, c0] - lim, F[r1, c1] - lim
                            if e0 > 0: o.append((c0, r0))
                            if e0 * e1 < 0: h = e0 / (e0 - e1); o.append((c0 + (c1 - c0) * h, r0 + (r1 - r0) * h))
                        if len(o) < 3: continue
                        n0 = len(v); v += [pt(2 * x / nx - 1, y / ny) for x, y in o]; d = np.mean([F[q_] for q_ in tri]) - lim; m = EM(1.1) if d < .035 else CHAR if d < .14 else shade(c, .55); q_ = [[n0, n0 + j + 1, n0 + j + 2] for j in range(len(o) - 2)]; f += q_; ms += [m] * len(q_)
            M.tri(v, f, ms, 50); M.tri(v, [x[::-1] for x in f], ms, 50)
    for j, (mz, H) in enumerate(((-4.4, 13.0), (.3, 15.0), (4.8, 11.5))):
        y0 = 2.2 if mz < 3 else 3.2; hh = H * A([.36, .62, .82, .95]); broken = hit and j == 1; I = np.eye(3)
        if broken:
            M.tube([(0, y0, mz), (.03, 6.2, mz)], [.25, .21], shade(SP, .35), 9); [M.tube([(.14 * np.cos(t), 6.0, mz + .14 * np.sin(t)), (.17 * np.cos(t) + .05, 6.0 + l, mz + .17 * np.sin(t))], [.07, .008], EM(1.3) if i % 2 else shade(SP, 1.9), 4) for i, (t, l) in enumerate(zip(np.linspace(0, 5.6, 8), q.uniform(.5, 1.5, 8)))]
            R = rotz(-1.95) @ roty(.3); o = A([.5, 6.1, mz - .2]); D = o - R @ A([0, 6.2, 0])
            with M.go(D, R): M.tube([(0, 6.3, 0), (0, H, 0)], [.20, .07], shade(SP, .5), 8)
            for i in range(1, 3): sail(D, R, hh[i] + .25, hh[i + 1] - .25, 3.7 - .8 * i, 3.3 - .8 * i, .55, seed=40 + i)
            sail((0, 0, mz), I, 3.9, 5.5, 3.5, 3.3, .62, seed=9); continue
        M.tube([(0, y0, mz), (0, H * .5, mz), (0, H, mz)], [.25, .19, .06], SP, 9); [M.lathe([(.27 - .1 * k / H, 0), (.27 - .1 * k / H, .12)][::-1], IRON, (0, k, mz), 9) for k in (y0 + 1, H * .5)]; M.lathe([(.12, 0), (.75, .05), (.78, .14), (.10, .15)][::-1], SP, (0, H * .60, mz), 12); M.lathe([(.001, 0), (.10, .04), (.10, .10), (.001, .16)][::-1], GOLD, (0, H, mz), 8)
        for i in range(3):
            a, b = hh[i] + .25, hh[i + 1] - .25; wa, wb = (3.9 - .85 * i) * (.88 if j == 2 else 1), (3.5 - .85 * i) * (.88 if j == 2 else 1); sail((0, 0, mz), I, a, b, wa, wb, (.42 + .1 * i) if hit else 0, CL if i != 1 else shade(CL, 1.25), 10 * j + i)
        for s in (-1, 1):
            for k in (.35, .9, 1.45): M.tube([(s * .1, H * .60, mz), (s * np.interp(mz + k, z, w) * .98, float(Y(1, np.interp(mz + k, z, up))), mz + k)], .032, K_, 4)
        f = np.linspace(0, 1, 9); g = [[(.1 + 2.3 * t, H - .15 - .34 * v * (1 - .6 * t) - .35 * t * t + .10 * np.sin(t * 9), mz + .22 * np.sin(t * 7)) for t in f] for v in (0, 1)]; [M.grid(g, mat("a01f22", CLOTH, .9), s) for s in (False, True)] if not hit else None
    for a, b in (((0, 12.4, -4.4), (0, 5.6, -12.2)), ((0, 9.2, -4.4), (0, 5.0, -10.4)), ((0, 14.4, .3), (0, 8.2, -4.3)), ((0, 11, 4.8), (0, 7, .5))): (M.tube([a, b], .032, K_, 4) if not (hit and a[1] == 14.4) else None)
    if not hit: j = [(0, 11.6, -4.9), (0, 4.9, -5.4), (0, 5.6, -11.6)]; M.tri(j, [[0, 1, 2], [0, 2, 1]], CL)
    return M
K_ = mat("17130f", PLAIN, .9)

def ship():
    """One of the Royalists' black ships: three masts, square sails taken in by the storm."""
    M = M_("ship"); K = mat("0b0c10", PLAIN, .9); S = mat("101218", PLAIN, .95); z = np.linspace(-7.6, 7.4, 17); w = 2.3 * np.sqrt(np.clip(1 - np.clip((-z - 1) / 6.7, 0, 1) ** 2.2, .001, 1)) * np.interp(z, [-8, 4, 7.4], [1, 1, .72]); top = 2.6 + .022 * z ** 2 + .7 * (z > 4.2); g = [[(s * ww * k, yy, zz) for zz, ww, yy in zip(z, w, t)] for s, k, t in ((1, 1, top), (1, 1.05, top * .5), (1, .72, top * 0 - 1), (-1, .72, top * 0 - 1), (-1, 1.05, top * .5), (-1, 1, top), (1, 1, top))]
    M.grid(g, K, False); M.tri([(s * w[-1], y, 7.4) for s, y in ((1, 4.5), (1, -1), (-1, -1), (-1, 4.5))], [[0, 1, 2], [0, 2, 3]], K); M.tube([(0, 3.9, -7), (0, 6.4, -12.5)], [.16, .06], K, 5)
    for mz, H in ((-4.4, 16), (.3, 19), (4.8, 14)):
        M.tube([(0, 2, mz), (0, H, mz)], [.24, .09], K, 6); hs = H * A([.34, .58, .78, .92])
        for i in range(3):
            a, b = hs[i] + .25, hs[i + 1] - .30; wa, wb = 3.9 - .85 * i, 3.5 - .85 * i; M.tube([(-wb - .5, b + .1, mz), (wb + .5, b + .1, mz)], .09, K, 4); u = np.linspace(-1, 1, 7); gg = [[(x * (wa + (wb - wa) * t), a + (b - a) * t + .55 * (1 - t) * x * x, mz - .1 - 1.1 * np.sin(pi * (t * .8 + .1)) * (1 - .6 * x * x)) for x in u] for t in (0, .33, .66, 1)]
            if (mz, i) not in ((4.8, 0), (.3, 2)): M.grid(gg, S, False); M.grid(gg, S, True)
            else: M.tube([(-wb, b, mz), (0, b - .12, mz), (wb, b, mz)], .24, S, 5)
        for s in (-1, 1): [M.tube([(0, H * .8, mz), (s * 2.2, 2.6, mz + k)], .03, K, 3) for k in (.5, 1.1)]
    M.tri([(0, 14, -4.4), (0, 4.6, -5), (0, 6.2, -12.3)], [[0, 1, 2], [0, 2, 1]], S); return M

WHITE = mat("b9bab4", STEEL, .45, .05); HULL = mat("1d3a44", STEEL, .5, .1); DECK = mat("6d6557", WX, .6)
def ferry():
    """The harbour ferry. Her deck is at 0, her quay side is +z, and there's a gap in the rail there from x = -2.7 to 2."""
    M = M_("ferry"); x = np.r_[np.linspace(-7.6, -5, 9), np.linspace(-4, 4.5, 7), np.linspace(5, 7.6, 9)]; hw = 3.2 * (1 - .62 * np.clip((np.abs(x) - 5) / 2.6, 0, 1) ** 2.4); sheer = .05 + .012 * np.clip(np.abs(x) - 3, 0, 9) ** 2
    prof = [(1.0, .0), (1.012, -.28), (1.05, -.30), (1.05, -.46), (1.0, -.48), (.95, -1.15), (.90, -1.25), (.78, -2.8)]; cols = [HULL, shade(HULL, .6), mat("23211e", WX, .7), shade(HULL, .6), HULL, mat("8f8d84", STEEL, .6), mat("4a1f1a", STEEL, .7)]
    for s in (-1, 1): M.grid([[(xx * (1 if k > .9 else .98), y + (sh - .05) * (k >= .99), s * h * k) for xx, h, sh in zip(x, hw, sheer)] for k, y in prof], lambda r, c: cols[r], s > 0, 25)
    for e, f in ((0, False), (-1, True)): M.grid([[(x[e] * (1 if k > .9 else .98), y, s * hw[e] * k) for s in (-1, 1)] for k, y in prof], lambda r, c: cols[r], f, 20)
    M.grid([[(xx, .010, s * h) for xx, h in zip(x, hw)] for s in (-1, 1)], mat("120f0c", PLAIN, .9), True); zs = np.linspace(-3.15, 3.15, 40)
    for za, zb in zip(zs, zs[1:]):
        m_ = max(abs(za), abs(zb)); ok = x[hw >= m_ - .03]; cut = np.r_[ok[0], np.sort(rng.uniform(ok[0] + 1, ok[-1] - 1, 2)), ok[-1]]
        for xa, xb in zip(cut, cut[1:]): quad(M, (xb - .006, .02, za + .007), (xa + .006, .02, za + .007), (xa + .006, .02, zb - .007), (xb - .006, .02, zb - .007), shade(mat("7d7060", WX, .55), .72 + .42 * rng.random()))
    def bulwark(i0, i1, s):
        X, H = x[i0:i1], hw[i0:i1] - .05; M.grid([[(a, y, s * h) for a, h in zip(X, H)] for y in (.02, .42)], WHITE, s < 0); M.grid([[(a, y, s * (h - .06)) for a, h in zip(X, H)] for y in (.02, .42)], shade(WHITE, .9), s > 0); M.grid([[(a, .42, s * (h + d)) for a, h in zip(X, H)] for d in (-.09, .03)], OAK(WX, "5a4128"), s < 0)
        for y, r in ((1.0, .026), (.72, .014)): M.tube(np.stack([X, 0 * X + y, s * (H - .03)], 1), r, WHITE, 6)
        [M.tube([(a, .42, s * (h - .03)), (a, 1.0, s * (h - .03))], .018, WHITE, 5) for a, h in zip(X[::1 if len(X) > 14 else 1], H)]
    bulwark(0, len(x), -1); i = int(np.searchsorted(x, -2.7)); j = int(np.searchsorted(x, 2.0)); bulwark(0, i + 1, 1); bulwark(j, len(x), 1)
    for e in (0, -1): M.grid([[(x[e], y, z) for z in (-hw[e], hw[e])] for y in (.02, .42)], WHITE, e == 0); M.tube([(x[e], 1.0, -hw[e]), (x[e], 1.0, hw[e])], .026, WHITE, 6)
    # the cabin, with lit windows, and the wheelhouse over it
    def cabin(x0, x1, z0, z1, y0, y1, wins, slot, m=WHITE):
        for (a, b, R, t) in ((x0, x1, np.eye(3), (0, 0, z0)), (-x1, -x0, roty(pi), (0, 0, z1)), (-z1, -z0, roty(pi / 2), (x0, 0, 0)), (z0, z1, roty(-pi / 2), (x1, 0, 0))):
            with M.go(t, R):
                n = max(1, int((b - a - .3) / wins[0])); hs = [(a + (b - a) * (i + .5) / n - wins[1] / 2, a + (b - a) * (i + .5) / n + wins[1] / 2, wins[2], wins[3]) for i in range(n)]; face(M, a, b, y0, y1, m, hs, .07)
                for p, q, c, d in hs: inside(M, p, q, c, d, .06, slot, .9, int(abs(p * 37 + R[0, 2] * 5))); [M.slab(((p + q) / 2, yy, -.012), (q - p + .10, .05, .03), IRON) for yy in (c - .02, d + .02)]; [M.slab((xx, (c + d) / 2, -.012), (.05, d - c + .08, .03), IRON) for xx in (p - .02, q + .02)]
        M.box(((x0 + x1) / 2, y1 + .05, (z0 + z1) / 2), (x1 - x0 + .36, .10, z1 - z0 + .36), mat("7d8280", STEEL, .55, .1), .03)
    cabin(-7.0, -2.1, -2.6, .2, .02, 2.45, (1.15, .72, 1.15, 1.90), 1); cabin(-6.0, -3.0, -2.2, -.1, 2.55, 4.15, (.95, .76, 3.15, 3.90), 2)
    M.lathe([(.36, 2.5), (.38, 4.3), (.42, 4.35), (.42, 4.75), (.38, 4.8), (.38, 5.35), (.30, 5.35)][::-1], lambda r, c: mat("8a4a24", STEEL, .5) if r in (2, 3, 4) else mat("22282c", STEEL, .5, .2), (-6.55, 0, -1.2), 16)
    M.tube([(-4.5, 4.25, -1.2), (-4.5, 6.6, -1.2)], [.05, .03], WHITE, 6); M.box((-4.5, 5.5, -1.2), (.16, .14, 1.5), mat("9a9c98", PLAIN, .5), .03); M.tube([(-4.5, 6.0, -1.8), (-4.5, 6.0, -.6)], .018, WHITE, 5)
    M.lathe([(.001, -.55), (.20, -.5), (.24, -.3), (.24, .3), (.20, .5), (.001, .55)], mat("a8a9a4", PLAIN, .5), (-2.55, 2.78, -1.3), 12, "z"); [M.box((-2.55, 2.6, -1.3 + k), (.5, .12, .06), IRON) for k in (-.3, .3)]
    # the cabin's end, where everybody sits: a bench, a lifebuoy, a locker, a door
    M.box((-1.78, .46, -1.6), (.42, .05, 1.7), OAK(WZ, "6a4c30"), .012); M.box((-2.04, .80, -1.6), (.05, .34, 1.7), OAK(WZ, "6a4c30"), .012); [M.box((-1.80, .23, z), (.36, .44, .05), IRON) for z in (-2.3, -.9)]
    for cx, cz, R in ((-3.28, .26, np.eye(3)), (4.2, 3.08, roty(pi))):
        with M.go((cx, 1.45 if cz < 1 else .74, cz), R): a = np.linspace(0, 2 * pi, 25); M.tube(np.stack([.25 * np.cos(a), .25 * np.sin(a), 0 * a], 1), .062, mat("a5401c", PLAIN, .5), 9); [M.tube(np.stack([.25 * np.cos(b), .25 * np.sin(b), 0 * b], 1), .066, mat("c2c0b6", PLAIN, .5), 9) for b in (np.linspace(k * pi / 2 + .6, k * pi / 2 + .95, 4) for k in range(4))]
    M.box((-5.9, .30, .52), (1.5, .56, .55), mat("8f8d84", STEEL, .6), .04); M.box((-5.9, .60, .52), (1.56, .05, .60), WHITE, .015)
    for (cx, cz), R, n_ in (((-2.1, -1.2), roty(-pi / 2), 2.6), ((-4.55, .2), roty(pi), 4.7)):
        with M.go((cx, 0, cz), R): M.slab((0, .12, -.012), (n_, .20, .03), HULL); M.slab((0, .95, -.006), (n_, .035, .012), shade(WHITE, .8)); M.tube([(-n_ / 2 + .2, 1.03, -.06), (n_ / 2 - .2, 1.03, -.06)], .016, OAK(WX, "5a4128"), 6) if n_ < 3 else None; [M.slab((q, 1.25, -.003), (.012, 2.3, .006), shade(WHITE, .55)) for q in np.linspace(-n_ / 2 + .05, n_ / 2 - .05, 4 if n_ > 3 else 3)]; M.slab((0, 2.18, -.02), (n_, .10, .04), HULL)
    with M.go((-2.55, 0, .2), roty(pi)): M.slab((0, .62, -.07), (.34, .46, .14), mat("7a2418", STEEL, .5), .015); M.slab((0, 1.50, -.008), (.30, .42, .012), mat("b8b4a4", PLAIN, .5)); [M.slab((0, 1.64 - .065 * k, -.016), (.22 - .05 * (k % 3 == 2), .018, .003), mat("2a2c2e", PLAIN, .6)) for k in range(5)]
    with M.go((-4.2, 0, .2), roty(pi)): M.slab((0, 1.0, -.02), (.86, 1.9, .06), mat("2d4a50", STEEL, .5), .02); M.lathe([(.001, -.05), (.14, -.05), (.15, -.02)], lit("ffd6a0", 1, .7), (0, 1.45, -.02), 14, "z"); M.slab((.33, 1.0, -.07), (.04, .22, .05), BRASS, .01)
    M.box((3.6, .16, -1.0), (1.2, .28, 1.0), mat("5f686a", STEEL, .6, .2), .04) if 0 else None
    for cx, cz in ((5.9, 1.55), (-6.9, 1.9)):  # coils of rope
        for k in range(4): a = np.linspace(0, 2 * pi, 17); M.tube(np.stack([cx + (.30 - .025 * k) * np.cos(a), .06 + .055 * k + 0 * a, cz + (.30 - .025 * k) * np.sin(a)], 1), .032, ROPE, 6)
    for cx in (3.2, 7.0, -3.6): [M.box((cx + d, .12, 2.86 if abs(cx) < 6 else 1.2), (.10, .24, .14), IRON, .03) for d in (-.16, .16)]; M.box((cx, .24, 2.86 if abs(cx) < 6 else 1.2), (.56, .07, .12), IRON, .03)
    for cx in (-6.2, -4, 3, 5.0): M.lathe([(.22, -.09), (.36, -.08), (.40, 0), (.36, .08), (.22, .09)], RUBBER, (cx, -.55, 3.42), 14, "z"); M.tube([(cx, -.2, 3.42), (cx, .1, 3.2)], .015, ROPE, 4)
    # the lamp, and the bell's post
    M.tube([(.6, 0, 1.28), (.6, 3.16, 1.28), (.6, 3.24, 1.34), (.6, 3.24, 1.4)], .036, IRON, 8); M.lathe([(.12, 3.10), (.15, 3.14), (.10, 3.20), (.04, 3.25)][::-1], IRON, (.6, 0, 1.4), 12); M.lathe([(.001, 2.86), (.055, 2.87), (.075, 2.94), (.075, 3.10)][::-1], lit("ffe2b0", 0, 1.9), (.6, 0, 1.4), 10); [M.tube([(.6 + .09 * np.cos(a), 3.1, 1.4 + .09 * np.sin(a)), (.6 + .085 * np.cos(a), 2.9, 1.4 + .085 * np.sin(a)), (.6, 2.83, 1.4)], .006, IRON, 4) for a in np.arange(4) * pi / 2]
    M.tube([(1.75, 0, 1.75), (1.75, 2.44, 1.75)], .048, IRON, 9); M.lathe([(.14, 0), (.14, .03), (.06, .08)][::-1], IRON, (1.75, 0, 1.75), 12); M.tube([(1.75, 2.40, 1.75), (1.92, 2.52, 1.87), (2.20, 2.54, 2.06), (2.44, 2.47, 2.22)], [.045, .036, .032, .026], IRON, 7); M.tube([(1.75, 2.05, 1.75), (1.98, 2.48, 1.91)], .02, IRON, 5)
    return M
def bell():
    M = M_("bell"); M.lathe([(.001, -.045), (.045, -.05), (.072, -.075), (.083, -.13), (.095, -.20), (.125, -.265), (.168, -.305), (.170, -.315), (.150, -.318), (.118, -.270), (.085, -.20), (.07, -.10), (.001, -.09)], lambda r, c: shade(BRASS, .45) if r > 8 else (shade(BRASS, 1.15) if r in (4, 6) else BRASS), n=28); a = np.linspace(0, 2 * pi, 11); M.tube(np.stack([.032 * np.cos(a), -.018 + .032 * np.sin(a), 0 * a], 1), .010, BRASS, 6); M.tube([(0, -.10, 0), (0, -.29, 0)], .010, IRON, 5); M.lathe([(.001, -.35), (.028, -.335), (.030, -.31), (.001, -.285)][::-1], IRON, n=10); return M
def twisted(M, P, r, m, turns=42, n=9):
    """A laid rope: three strands wound round each other."""
    P = A(P, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; t = np.linspace(0, L[-1], int(turns * L[-1] * 4) + 2); Q = np.stack([np.interp(t, L, P[:, i]) for i in range(3)], 1); d = np.gradient(Q, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; u = np.cross(d, [.9, .1, .43]); u /= np.linalg.norm(u, axis=1)[:, None]; v = np.cross(d, u)
    for k in range(3): w = t * turns * 2 * pi / 3 + k * 2 * pi / 3; M.tube(Q + (u * np.cos(w)[:, None] + v * np.sin(w)[:, None]) * r * .52, r * .56, shade(m, .88 + .12 * k), 5)
def rope(): M = M_("rope"); twisted(M, [(0, .55, 0), (0, -.40, 0)], .0155, ROPE, 20); M.lathe([(.001, -.36), (.026, -.375), (.030, -.40), (.026, -.425), (.018, -.44)], ROPE, n=10); [M.tube([(.012 * np.cos(a), -.43, .012 * np.sin(a)), (.024 * np.cos(a), -.55, .024 * np.sin(a))], [.007, .004], shade(ROPE, 1.1), 4) for a in np.arange(9) * .7]; return M
def mooring(): M = M_("mooring"); twisted(M, [(0, .0, -.75), (0, -.05, -.25), (0, -.03, .35), (0, 0, .62)], .034, ROPE, 7); a = np.linspace(-pi / 2, 3 * pi / 2, 20); twisted(M, np.stack([.195 * np.cos(a), .004 * a, .80 + .195 * np.sin(a)], 1), .032, ROPE, 7); return M
def gangway():
    M = M_("gangway"); P = mat("6e7376", STEEL, .5, .5); M.box((0, .02, 0), (2.2, .06, 1.45), P, .012); [M.box((0, .06, -.60 + i * .2), (2.0, .025, .035), shade(P, .8), .006) for i in range(7)]; [M.box((s * 1.06, .10, 0), (.06, .14, 1.45), mat("8c7434", STEEL, .6), .01) for s in (-1, 1)]; return M
def gate():
    M = M_("gate"); P = mat("9a9d9a", STEEL, .5, .3); M.tube([(.06, 1.15, 0), (1.90, 1.15, 0), (1.95, 1.10, 0), (1.95, .25, 0), (1.90, .20, 0), (.06, .20, 0)], .026, P, 8); M.tube([(.06, .15, 0), (.06, 1.20, 0)], .030, P, 8); M.tube([(.06, .68, 0), (1.95, .68, 0)], .018, P, 6); [M.tube([(x, .20, 0), (x, 1.15, 0)], .009, P, 4) for x in np.linspace(.18, 1.82, 14)]; M.slab((1.0, .90, -.02), (.62, .30, .02), mat("b8b4a4", PLAIN, .4), .006); [M.slab((1.0, .97 - .07 * i, -.034), (.48 - .12 * (i == 2), .028, .004), mat("2a2c2e", PLAIN, .6)) for i in range(3)]; M.box((1.93, .78, 0), (.10, .16, .07), IRON, .015); return M
def gatepost(): M = M_("gatepost"); M.box((0, .7, 0), (.17, 1.4, .17), mat("3a4246", STEEL, .5, .3), .02); M.box((0, .05, 0), (.26, .10, .26), IRON, .015); M.lathe([(.11, 1.40), (.11, 1.44), (.07, 1.47), (.085, 1.53), (.05, 1.60), (.001, 1.61)][::-1], IRON, n=10); M.box((0, 1.05, -.088), (.172, .10, .004), mat("a89038", PLAIN, .5)); return M
def lamppost():
    M = M_("lamppost"); I = mat("20272a", STEEL, .5, .4); M.lathe([(.19, 0), (.19, .10), (.15, .14), (.13, .55), (.10, .62), (.075, .70), (.060, 1.6), (.075, 1.64), (.075, 1.70), (.052, 1.75), (.042, 2.95), (.075, 2.99), (.085, 3.06), (.03, 3.10)][::-1], I, n=14); M.tube([(-.26, 2.84, 0), (.26, 2.84, 0)], .014, I, 5)
    b, t, y0, y1 = .105, .165, 3.10, 3.50; c = [(-1, -1), (1, -1), (1, 1), (-1, 1)]; M.box((0, y0, 0), (.25, .03, .25), I, .008)
    for i in range(4): p, q = c[i], c[(i + 1) % 4]; quad(M, *[(s[0] * w, y, s[1] * w) for s, w, y in ((q, b, y0), (p, b, y0), (p, t, y1), (q, t, y1))], lit("ffdcA4".lower(), 0, 1.25)); M.tube([(p[0] * b, y0, p[1] * b), (p[0] * t, y1, p[1] * t)], .012, I, 4); M.tri([(p[0] * .20, y1, p[1] * .20), (0, y1 + .17, 0), (q[0] * .20, y1, q[1] * .20)], [[0, 1, 2], [0, 2, 1]], I, 10)
    M.box((0, y1, 0), (.40, .022, .40), I, .006); M.lathe([(.04, y1 + .14), (.05, y1 + .20), (.02, y1 + .25), (.001, y1 + .30)][::-1], I, n=8); return M

# ---------- what stands about on the quay ----------
def fishbox(M, c, col, R=None, full=False):
    m = mat(col, PLAIN, .5); w, h, d, t = .62, .20, .40, .018
    with M.go(c, R): M.box((0, t / 2, 0), (w, t, d), m); [M.box((s * (w / 2 - t / 2), h / 2, 0), (t, h, d), m) for s in (-1, 1)]; [M.box((0, h / 2, s * (d / 2 - t / 2)), (w, h, t), m) for s in (-1, 1)]; [M.box((0, h - .012, s * d / 2), (w + .03, .03, .03), shade(m, .8), .005) for s in (-1, 1)]; [M.box((s * w / 2, h - .012, 0), (.03, .03, d), shade(m, .8), .005) for s in (-1, 1)]; (M.box((0, h * .72, 0), (w - .04, .05, d - .04), mat("9aa6ac", CLOTH, .3)), [fish(M, (-.2 + .085 * i, h * .80 + .02, .02 * (i % 2)), .32, pi / 2 + .12 * (i % 3 - 1)) for i in range(6)]) if full else None
def fish(M, c, L, a): t = np.linspace(0, 1, 7); r = L * A([.015, .09, .13, .125, .09, .04, .03]); R = roty(a); P = A(c) + np.stack([(t - .5) * L, 0 * t, 0 * t], 1) @ R.T; M.tube(P, r * .62, mat("7f8b93", PLAIN, .22, .35), 6); e = P[-1]; M.tri([e, e + R @ A([L * .17, .01, L * .10]), e + R @ A([L * .17, .01, -L * .10])], [[0, 1, 2], [0, 2, 1]], mat("59646b", PLAIN, .4))
def creel(M, c, R=None):
    with M.go(c, R):
        M.box((0, .02, 0), (.72, .035, .46), OAK(WX, "4a3a28")); a = np.linspace(0, pi, 11)
        for x in (-.33, 0, .33): M.tube(np.stack([0 * a + x, .05 + .32 * np.sin(a), .22 * np.cos(a)], 1), .014, mat("3a2f22", PLAIN, .8), 5)
        N = mat("35523f", PLAIN, .85)
        for i in range(1, 10): M.tube([(-.34, .05 + .32 * np.sin(a[i]), .22 * np.cos(a[i])), (.34, .05 + .32 * np.sin(a[i]), .22 * np.cos(a[i]))], .0045, N, 3)
        for x in np.linspace(-.28, .28, 9): M.tube(np.stack([0 * a + x + .02 * np.sin(a * 5), .05 + .315 * np.sin(a), .215 * np.cos(a)], 1), .0045, N, 3)
def creels():
    M = M_("creels"); [creel(M, (x, y, z), roty(r)) for x, y, z, r in ((-.45, 0, 0, .05), (.40, 0, .03, -.08), (-.05, .37, .02, .15), (.1, 0, .62, 1.3), (1.25, 0, .1, .4))]
    for k in range(4): a = np.linspace(0, 2 * pi, 15); M.tube(np.stack([-1.15 + (.25 - .03 * k) * np.cos(a), .03 + .05 * k + 0 * a, .2 + (.25 - .03 * k) * np.sin(a)], 1), .028, mat("3f6a78", CLOTH, .9), 5)
    for p, c in (((1.3, .12, .62), "a8501f"), ((1.52, .11, .48), "b9a23a"), ((-.75, .12, .62), "a8501f")): M.lathe([(.001, -.13), (.07, -.11), (.11, -.03), (.10, .06), (.03, .14), (.001, .15)][::-1], mat(c, PLAIN, .45), p, 12)
    return M
def boxes():
    M = M_("fishboxes"); [fishbox(M, (x, y, z), c, roty(r), f) for x, y, z, c, r, f in ((0, 0, 0, "2c5068", .05, 0), (.02, .205, 0, "8a8c86", -.06, 0), (-.01, .41, .01, "2c5068", .08, 0), (0, .615, 0, "2c5068", -.02, 1), (.72, 0, .05, "8a8c86", -.15, 0), (.70, .205, .03, "2c5068", .02, 1), (.25, 0, -.62, "8a4a26", .5, 0))]; return M
def stall():
    """A stall of the fish market, left as it was."""
    M = M_("stall"); I = mat("2b3438", STEEL, .5, .4)
    for x in (-1.45, 1.45): M.tube([(x, 0, -.75), (x, 2.05, -.75)], .026, I, 6); M.tube([(x, 0, .75), (x, 2.45, .75)], .026, I, 6); M.tube([(x, 2.05, -.95), (x, 2.45, .80)], .020, I, 5)
    u = np.linspace(-1.6, 1.6, 17); t = np.linspace(0, 1, 6); g = [[(x, 2.03 + .42 * q - .05 * np.sin(q * pi) - .03 * np.sin((x + 1.6) * pi / 1.5) ** 2 * np.sin(q * pi), -1.05 + 1.9 * q) for x in u] for q in t]; c = lambda r, k: mat("b5b2a4", CLOTH, .7) if k % 2 else mat("2b4a5c", CLOTH, .7); M.grid(g, c, True); M.grid(g, lambda r, k: shade(c(r, k), .55), False); f = [[(x, 2.03 - d * (1 - .25 * np.cos(x * 8)), -1.05 - .02 * (d > 0)) for x in u] for d in (0, .20)]; M.grid(f, c, True); M.grid(f, c, False)
    M.box((0, .74, -.15), (2.8, .05, 1.1), OAK(WX, "6f5a42"), .01); [M.box((x, .36, z), (.06, .72, .06), OAK(WY, "5b4a36")) for x in (-1.3, 1.3) for z in (-.6, .3)]; M.slab((0, .52, -.70), (2.8, .42, .03), OAK(WX, "55443a")); M.box((-.1, .80, -.2), (2.4, .08, .8), mat("a3b0b6", CLOTH, .25), .03)
    [fish(M, (-1.05 + .17 * i, .865, -.18 + .05 * (i % 2)), .44 - .05 * (i % 3), pi / 2 + .15 * np.sin(i * 2.)) for i in range(11)]; M.box((1.12, .85, -.1), (.30, .16, .26), ZINC, .02); M.lathe([(.001, 0), (.13, .01), (.15, .03)][::-1], ZINC, (1.12, .95, -.1), 14); M.slab((.0, 1.12, -.66), (.55, .34, .02), mat("15181a", PLAIN, .7), .006); M.box((0, .92, -.65), (.03, .1, .02), OAK(WY)); [M.slab((.0, 1.21 - .08 * i, -.675), (.40 - .1 * (i % 2), .018, .003), mat("a9aaa4", PLAIN, .8)) for i in range(4)]
    return M
def barrels():
    M = M_("drums"); [M.lathe([(.001, 0), (.28, 0), (.29, .02), (.285, .28), (.30, .30), (.285, .32), (.285, .58), (.30, .60), (.285, .62), (.29, .86), (.28, .88), (.26, .86), (.001, .86)][::-1], mat(c, STEEL, .5, .3), (x, 0, z), 18) for x, z, c in ((0, 0, "2f4a52"), (.64, .08, "5a2c20"), (.3, .58, "2f4a52"))]
    for i in range(5): M.box((1.55, .06 + .0 * i, -.4 + .22 * i), (1.1, .025, .13), OAK(WX, "77634a")); M.box((1.55, .135, -.4 + .22 * i), (1.1, .025, .13), OAK(WX, "77634a"))
    [M.box((1.05 + .5 * i, .095, .04), (.09, .075, 1.0), OAK(WZ, "6b583f")) for i in range(3)]; return M

# ---------- carried ----------
def duffel():
    M = M_("duffel"); C = mat("4a5038", CLOTH, .9); z = np.linspace(-.30, .30, 13); r = np.r_[.10, .155, .165, .168, .165, .170, .166, .168, .164, .166, .165, .155, .10]; a = np.linspace(0, 2 * pi, 19); M.grid([[(rr * 1.02 * np.cos(t) * (1 + .03 * np.sin(5 * t + 9 * zz)), rr * (1.05 * np.sin(t) if np.sin(t) > 0 else .92 * np.sin(t)) - .006 * np.sin(11 * zz + 3 * t), zz) for t in a] for zz, rr in zip(z, r)], C, False, 50)
    for e, f in ((z[0], True), (z[-1], False)): M.tri([(0, 0, e * 1.03)] + [(.10 * 1.02 * np.cos(t), .10 * np.sin(t), e) for t in a[:-1]], [[0, 1 + i, 1 + (i + 1) % 18] if not f else [0, 1 + (i + 1) % 18, 1 + i] for i in range(18)], shade(C, .85))
    W = mat("2b2a24", CLOTH, .9)
    for zz in (-.13, .13): b = np.linspace(-pi * .5, 1.5 * pi, 21); M.grid([[(.176 * np.cos(t), .178 * np.sin(t) if np.sin(t) > 0 else .160 * np.sin(t), zz + d) for t in b] for d in (-.02, .02)], W, False)
    for s in (-1, 1): M.tube([(s * .12, .13, -.13), (s * .07, .24, -.09), (s * .03, .27, 0), (s * .07, .24, .09), (s * .12, .13, .13)], .013, W, 6)
    M.box((0, .176, 0), (.012, .006, .46), BRASS, .002); return M
def little_coat():
    """Wren's: a small yellow raincoat, hanging from somebody's hand by its loop."""
    import foekit as K; M = M_("little_coat"); Y = mat("a8802a", CLOTH, .42)
    def f(q):
        X = K.both(q); w = np.interp(q[:, 1], [-.17, -.05, .06, .125], [.128, .110, .100, .080]); fold = .007 * np.cos(q[:, 0] * 62) * np.clip((.06 - q[:, 1]) * 6, 0, 1); d = np.maximum((np.sqrt((q[:, 0] / w) ** 2 + (q[:, 2] / (.044 + fold)) ** 2) - 1) * .042, np.maximum(-.165 - q[:, 1], q[:, 1] - .118))
        d = K.smin(d, K.chain(X, [(.072, .098, 0), (.126, .052, .006), (.160, -.020, .012), (.170, -.088, .010)], [.030, .029, .026, .029], .012), .009); d = np.maximum(d, -.100 - q[:, 1] - 9 * (np.abs(q[:, 0]) < .138)); h = np.maximum(K.ell(q, (0, .118, .040), (.070, .060, .046)), -K.ell(q, (0, .150, .022), (.046, .050, .030))); return K.smin(d, h, .008)
    v, fc = K.mesh_of(f, (-.23, -.19, -.09), (.23, .20, .11), .0085)[:2]; M.tri(v, fc, Y, 75); M.tube([(-.018, .155, .0), (-.012, .195, 0), (.012, .195, 0), (.018, .155, 0)], .005, shade(Y, .6), 5); M.slab((.0, -.01, -.052), (.022, .29, .010), shade(Y, .8), .003)
    for y in (.08, .01, -.06, -.13): M.lathe([(.001, -.006), (.009, -.005), (.010, 0)], mat("2f2a22", PLAIN, .4), (0, y, -.057), 8, "z")
    for s in (-1, 1): M.slab((s * .072, -.085, -.050), (.060, .030, .014), shade(Y, .82), .004)
    return M
def lantern():
    """A storm lantern of worn brass, with its own flame. It hangs from its ring at 0."""
    M = M_("lantern"); a = np.linspace(0, 2 * pi, 15); M.tube(np.stack([.030 * np.cos(a), -.030 + .030 * np.sin(a), 0 * a], 1), .0055, BRASS, 6); T(M, [(.085, -.36), (.090, -.355), (.090, -.335), (.070, -.318), (.060, -.300)], BRASS, n=18); T(M, [(.001, -.36), (.085, -.36)], shade(BRASS, .5), n=18); T(M, [(.066, -.135), (.078, -.125), (.058, -.100), (.034, -.088), (.034, -.070), (.020, -.060), (.001, -.058)], BRASS, n=18)
    T(M, [(.052, -.300), (.066, -.262), (.068, -.215), (.058, -.165), (.052, -.135)], (lambda r: lit("ffb45e", 0, (.22, .85, 1.25, .45)[min(r, 3)])), n=16)
    for i in range(4): w = i * pi / 2 + .4; M.tube([(.072 * np.cos(w), -.320, .072 * np.sin(w)), (.080 * np.cos(w), -.220, .080 * np.sin(w)), (.066 * np.cos(w), -.128, .066 * np.sin(w))], .0042, BRASS, 5)
    for y in (-.262, -.185): M.tube(np.stack([.079 * np.cos(a), 0 * a + y, .079 * np.sin(a)], 1), .0035, BRASS, 4)
    M.tube([(.066, -.115, 0), (.085, -.07, 0), (.05, -.02, 0), (0, -.058, 0)][:3], .004, IRON, 5); return M
def flame(): M = M_("flame"); T(M, [(.001, -.045), (.016, -.035), (.024, -.012), (.018, .018), (.008, .045), (.001, .068)], lit("ffd890", 0, 3.2), n=10); return M
def suitcase(): M = M_("suitcase"); C = mat("5a3a26", CLOTH, .6); M.box((0, 0, 0), (.13, .26, .38), C, .025); [M.box((0, 0, z), (.136, .268, .025), shade(C, .55), .006) for z in (-.11, .11)]; M.tube([(0, .125, -.05), (0, .165, -.035), (0, .165, .035), (0, .125, .05)], .010, shade(C, .5), 6); [M.box((s * .062, sy * .115, sz * .175), (.018, .05, .05), BRASS, .005) for s in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]; return M

# ---------- two rooms ----------
def chair(M, h=.44, m=None):
    m = m or OAK(WY, "6b4a2e"); M.box((0, h, 0), (.40, .035, .40), OAK(WX, "6b4a2e"), .01); [M.box((x, h / 2, z), (.038, h, .038), m, .006) for x in (-.17, .17) for z in (-.17, .17)]; [M.box((x, h + .26, .18), (.036, .52, .034), m, .006) for x in (-.17, .17)]; [M.box((0, h + y, .18), (.32, .06, .022), OAK(WX, "6b4a2e"), .006) for y in (.24, .40, .49)]; [M.box((0, h * .4, z), (.32, .025, .022), m) for z in (-.17, .17)]
def boards(M, x0, x1, z0, z1, col="665240", w=.145):
    n = int(round((x1 - x0) / w))
    for i in range(n): a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n; quad(M, (b - .003, 0, z0), (a + .003, 0, z0), (a + .003, 0, z1), (b - .003, 0, z1), shade(mat(col, WZ, .5), .8 + .35 * rng.random()))
    quad(M, (x1, -.006, z0), (x0, -.006, z0), (x0, -.006, z1), (x1, -.006, z1), mat("0c0907", PLAIN, .9))
def mug(M, c, col, r=.038): M.lathe([(.001, 0), (r * .9, 0), (r, .09), (r * .88, .09), (r * .8, .01), (.001, .012)][::-1], mat(col, PLAIN, .3), c, 10)
def plate(M, c, R, col="c4c2b6"):
    with M.go(c, R): M.lathe([(.001, 0), (.07, 0), (.115, .016), (.112, .022), (.07, .008), (.001, .008)][::-1], mat(col, PLAIN, .25), n=16)
def drawing(M, c, w, h, kind):
    """A child's drawing, pinned up."""
    x, y, z = c; M.slab((x, y, z), (w, h, .004), mat("cdc6b2", PLAIN, .9)); k = lambda p, m: M.tri([(x + a * w, y + b * h, z - .004) for a, b in p], [[0, i + 1, i + 2] for i in range(len(p) - 2)], m); sea = [(.45, -.45), (-.45, -.45), (-.45, -.18), (.45, -.15)]; k(sea, mat("3c5d78", PLAIN, .9))
    if kind == 0: k([(.25, -.20), (-.30, -.20), (-.22, -.08), (.32, -.08)][::-1], mat("7a3222", PLAIN, .9)); k([(.02, -.07), (.02, .34), (-.24, -.04)], mat("8f8a78", PLAIN, .9)); k([(.05, -.07), (.25, -.05), (.05, .28)], mat("8f8a78", PLAIN, .9))
    else: k([(.12, -.2), (-.12, -.2), (-.07, .25), (.07, .25)], mat("a94a30", PLAIN, .9)); k([(.1, .25), (-.1, .25), (0, .36)], mat("3b3b3b", PLAIN, .9)); k([(.07, .24), (.45, .36), (.45, .10)], mat("c9a63c", PLAIN, .9))
def kitchen():
    """Left in a hurry: two bowls still steaming, a chair on its back, the door open on the dark."""
    M = M_("kitchen"); WALL = mat("8f9a86", PAPER, .8); LOW = mat("56665c", WY, .55); tile = mat("a9aca4", PLAIN, .25); boards(M, -2.6, 3.4, -3, 2.4); S = lambda y: LOW if y < .85 else WALL
    S.cuts = (.85,); z = 2.4; hole = [(.85, 1.85, 0, 1.95), (-1.75, -.85, 1.15, 1.95)]; face(M, -2.6, 3.4, 0, 3, S, hole, .14, z=z, rim=PAINT); M.slab((0.4, .87, z - .012), (.9, .05, .04), OAK(WX, "5b4a38")) ; M.slab((-.9 + .0, 0, 0), (.001, .001, .001), PAINT) if 0 else None
    with M.go((-2.6, 0, 0), roty(-pi / 2)): face(M, -3, 2.4, 0, 3, S); M.slab((-.3, .87, -.012), (5.4, .05, .04), OAK(WX, "5b4a38"), .006); M.slab((-.3, .06, -.012), (5.4, .12, .03), LOW, .006)
    with M.go((3.4, 0, 0), roty(pi / 2)): face(M, -2.4, 3, 0, 3, S); M.slab((.3, .87, -.012), (5.4, .05, .04), OAK(WX, "5b4a38"), .006); M.slab((.3, .06, -.012), (5.4, .12, .03), LOW, .006); [M.box((-.9 + .0 * k, .42 + .44 * k, -.17), (1.1, .03, .32), OAK(WX, "6b4a2e"), .006) for k in range(4)]; [M.box((-.9 + s_ * .56, .87, -.17), (.03, 1.74, .33), OAK(WY, "6b4a2e"), .006) for s_ in (-1, 1)]; [plate(M, (-1.25 + .16 * i, .87 + .11, -.10), rotx(-1.3)) for i in range(5)]; [M.lathe([(.001, 0), (.07, 0), (.085, .10), (.07, .17), (.05, .19), (.001, .19)][::-1], mat(c_, PLAIN, .35), (-1.2 + .28 * i, .435, -.17), 12) for i, c_ in enumerate(("6f6a58", "7a4630", "4d6068"))]; [mug(M, (-1.3 + .15 * i, 1.315, -.17), c_) for i, c_ in enumerate(("a79a6c", "3f5f6a", "7a3f2a", "a79a6c", "56684c"))]
    quad(M, (3.4, 0, 3.6), (-2.6, 0, 3.6), (-2.6, 3, 3.6), (3.4, 3, 3.6), mat("05060a", PLAIN, 1.)); quad(M, (1.85, .0, 2.4), (.85, .0, 2.4), (.85, 0, 3.6), (1.85, 0, 3.6), mat("2a2b2c", COB, .4))
    for s in (-1, 1): M.slab((1.35 + s * .55, 1.02, z - .02), (.10, 2.05, .06), PAINT, .012)
    M.slab((1.35, 2.03, z - .02), (1.24, .11, .07), PAINT, .012)
    with M.go((1.84, 0, 2.36), roty(1.92)):  # the door, flung open
        D = mat("2d4752", WY, .45); M.box((.49, .98, 0), (.96, 1.94, .045), D); [M.box((.49 + i * .22, y, -.024), (.32, h, .012), shade(D, .7), .004) for i in (-1, 1) for y, h in ((.50, .62), (1.34, .78))]; [M.box((.49 + i * .22, y, .024), (.32, h, .012), shade(D, .7), .004) for i in (-1, 1) for y, h in ((.50, .62), (1.34, .78))]; [M.lathe([(.001, -.06), (.026, -.05), (.026, -.03), (.010, -.02)], BRASS, (.88, .95, 0), 10, "z") for _ in (0,)]
    a, b, c, d = hole[1]; M.grid([[(b, y, z + .13), (a, y, z + .13)] for y in (c, d)], mat("0a0e16", PLAIN, .06), False); [M.slab((x, 1.55, z + .05), (.05, .8, .05), PAINT, .006) for x in (-1.725, -1.3, -.875)]; [M.slab((-1.3, y, z + .05), (.9, .05, .05), PAINT, .006) for y in (1.175, 1.55, 1.925)]
    for s in (-1, 1): u = np.linspace(0, 1, 9); M.grid([np.stack([-1.3 + s * (.62 - .25 * u * k), 0 * u + y, z - .05 - .018 * np.cos(u * 6 * pi)], 1) for y, k in ((1.02, .8), (1.4, .7), (2.06, 1.2))], mat("8d4a36", CLOTH, .9), s < 0)
    M.tube([(-2.05, 2.08, z - .06), (-.55, 2.08, z - .06)], .012, BRASS, 6)
    W = mat("4f6660", WY, .5)  # the units under the window, sink and all
    M.box((-1.35, .40, z - .28), (2.3, .72, .54), W, .008); M.box((-1.35, .79, z - .29), (2.36, .05, .60), OAK(WX, "7d5c3c"), .012); [M.slab((-2.20 + .57 * i, .41, z - .56), (.52, .62, .02), shade(W, 1.12), .008) for i in range(4)]; [M.lathe([(.001, -.03), (.014, -.025), (.008, 0)], BRASS, (-2.02 + .57 * i, .62, z - .57), 8, "z") for i in range(4)]; M.box((-1.3, .80, z - .29), (.62, .06, .42), mat("b4b6b0", PLAIN, .2), .02); M.box((-1.3, .832, z - .29), (.52, .004, .32), mat("3a3c3c", PLAIN, .2)); M.tube([(-1.3, .82, z - .08), (-1.3, 1.02, z - .08), (-1.3, 1.07, z - .14), (-1.3, 1.05, z - .22), (-1.3, 1.00, z - .22)], .013, ZINC, 7)
    for i in range(16): M.slab((-2.42 + .145 * i, .93, z - .008), (.135, .135, .014), shade(tile, .85 + .25 * rng.random()), .006) if not (-1.78 < -2.42 + .145 * i < -.82 and 0) else None
    for i in range(3): plate(M, (-2.15 + .0 * i, .86 + .10, z - .16 - .05 * i), rotx(-1.25))
    for i, cc in enumerate(("7a3f2a", "3f5f6a", "a79a6c")): mug(M, (-.62 + .12 * i, .816, z - .22 + .05 * (i % 2)), cc)
    M.box((-.36 + .0, 1.45, z - .11), (.70, .03, .20), OAK(WX, "6b4a2e"), .006); [M.box((-.64 + .56 * i, 1.38, z - .08), (.03, .12, .14), OAK(WY, "6b4a2e")) for i in range(2)]; [M.lathe([(.001, 0), (.045, 0), (.048, .11), (.030, .13), (.036, .15), (.001, .155)][::-1], mat(cc, PLAIN, .3), (-.60 + .12 * i, 1.465, z - .11), 10) for i, cc in enumerate(("7c6a44", "5a2c22", "4a5a4a", "8a8474", "7c6a44"))]
    # the range on the left wall, a pan still on it
    with M.go((-2.6, 0, .25), roty(-pi / 2)): B = mat("202427", STEEL, .4, .3); M.box((0, .40, -.30), (.86, .76, .58), B, .02); M.box((0, .80, -.30), (.92, .04, .62), shade(B, .7), .01); M.slab((-.0, .40, -.60), (.60, .42, .03), shade(B, 1.3), .015); M.tube([(-.26, .66, -.65), (.26, .66, -.65)], .012, BRASS, 6); M.lathe([(.001, .82), (.15, .82), (.16, .98), (.15, .98), (.14, .85), (.001, .85)][::-1], mat("7a3b24", PLAIN, .35, .2), (.18, 0, -.28), 16); M.tube([(.18, .94, -.43), (.16, .96, -.72)], .012, IRON, 6); M.lathe([(.001, .82), (.10, .82), (.12, .90), (.09, 1.0), (.03, 1.03), (.001, 1.05)][::-1], mat("49606a", PLAIN, .3, .1), (-.22, 0, -.30), 14); M.tube([(-.22 + .1, .92, -.30), (-.06, .98, -.30), (-.03, 1.0, -.30)], .014, mat("49606a", PLAIN, .3, .1), 6); M.box((0, 1.95, -.24), (.9, .5, .46), mat("6f7a70", STEEL, .5), .03); M.tube([(-.42, 1.55, -.03), (.42, 1.55, -.03)], .010, IRON, 5); [(M.tube([(x, 1.55, -.04), (x, 1.30, -.04)], .008, ZINC, 5), M.lathe([(.001, 0), (.045, .01), (.05, .025)][::-1], ZINC, (x, 1.27, -.05), 9)) for x in (-.3, -.12, .1, .28)]
    drawing(M, (.45, 1.42, z - .006), .26, .20, 0); drawing(M, (.20, 1.72, z - .006), .20, .24, 1); M.slab((2.55, 1.55, z - .02), (.9, .10, .03), OAK(WX, "5b4a38"), .006); [M.tube([(2.2 + .23 * i, 1.55, z - .03), (2.2 + .23 * i, 1.53, z - .10), (2.2 + .23 * i, 1.57, z - .12)], .010, BRASS, 5) for i in range(4)]; u = np.linspace(0, 2 * pi, 15); M.grid([[(2.43 + w * np.cos(t), y, z - .11 + .05 * np.sin(t) * (1 + .3 * np.sin(4 * t))) for t in u] for y, w in ((1.53, .03), (1.44, .13), (1.1, .16), (.72, .19))], mat("3a4658", CLOTH, .9), False, 60)
    for x, dz in ((.45, .0), (.62, -.05)):  # small boots by the door
        M.tube([(x, .26, z - .15 + dz), (x, .10, z - .15 + dz), (x, .05, z - .18 + dz)], [.052, .050, .052], mat("7d2b20", PLAIN, .35), 9); M.tube([(x, .045, z - .15 + dz), (x, .040, z - .28 + dz)], [.048, .040], mat("7d2b20", PLAIN, .35), 9)
    # the table
    M.box((0, .745, .3), (1.5, .04, .95), OAK(WX, "86694a"), .012); M.box((0, .67, .3), (1.32, .10, .78), OAK(WX, "6b4a2e")); [T(M, [(.022, 0), (.030, .06), (.024, .12), (.036, .45), (.030, .52), (.038, .70)], OAK(WY, "6b4a2e"), (x, 0, zz), 9) for x in (-.64, .64) for zz in (-.06, .66)]
    for x in (-.38, .34): M.lathe([(.001, 0), (.055, 0), (.060, .012), (.105, .055), (.125, .088), (.118, .090), (.098, .062), (.001, .060)][::-1], lambda r, c: mat("a89c84", PLAIN, .25) if r > 1 else mat("5a3216", PLAIN, .2), (x, .765, .25), 20); M.tube([(x + .17, .772, .17), (x + .175, .776, .27)], .005, ZINC, 5); M.lathe([(.001, 0), (.018, .002), (.020, .006)][::-1], ZINC, (x + .176, .772, .295), 9)
    M.lathe([(.001, 0), (.10, 0), (.13, .035), (.11, .09), (.05, .115), (.001, .12)][::-1], mat("7a4f26", CLOTH, .9), (.0, .765, .52), 14); M.box((0, .768, .52), (.40, .012, .26), OAK(WX, "9a7448"), .004); M.slab((.19, .782, .42), (.22, .006, .02), ZINC); mug(M, (-.14, .765, .36), "3f5f6a"); mug(M, (.60, .765, .40), "a79a6c")
    with M.go((.60, .765, .12), roty(.5)): M.box((0, .004, 0), (.20, .006, .20), mat("7a3a34", CLOTH, .95))
    with M.go((.78, .205, -.52), roty(.6) @ rotx(-pi / 2)): M.go((0, 0, -.0)); chair(M); M.at.pop()
    with M.go((-.55, 0, 1.02), roty(.25)): chair(M)
    M.tube([(-.1, 3.0, .2), (-.1, 2.22, .2)], .008, IRON, 5); T(M, [(.24, 2.02), (.235, 2.03), (.10, 2.17), (.03, 2.22)], mat("2f4a40", STEEL, .4), (-.1, 0, .2), 20); M.lathe([(.225, 2.03), (.09, 2.16)], mat("b9b6a4", PLAIN, .6), (-.1, 0, .2), 20); M.lathe([(.001, 1.99), (.035, 2.0), (.045, 2.04), (.03, 2.09)][::-1], lit("ffe2b0", 0, 2.4), (-.1, 0, .2), 12); quad(M, (-2.6, 3, -3), (3.4, 3, -3), (3.4, 3, 2.4), (-2.6, 3, 2.4), mat("7d7a6c", PLAIN, .9))
    return M
def room():
    """Wren's, under the gable. The window looks down the whole street and out to sea."""
    M = M_("room"); OUT_ = mat("bdb9ac", REND, .85); IN = mat("7d8a94", PAPER, .85); W = PAINT; h = [(-.75, .75, .55, 2.1)]; face(M, -3.2, 3.2, -1.2, 3.4, OUT_, h, .07, z=-.07, rim=W)
    with M.go((0, 0, .07), roty(pi)): face(M, -2.47, 2.3, 0, 2.8, IN, h, .07, rim=W); M.slab((0, .06, -.012), (4.7, .12, .03), W, .008)
    M.slab((0, .50, -.13), (1.74, .09, .22), STONE_, .014); M.slab((0, 2.20, -.09), (1.76, .20, .06), STONE_, .012)
    for cx, cy, w, hh in ((-.72, 1.32, .06, 1.55), (.72, 1.32, .06, 1.55), (0, .58, 1.5, .06), (0, 2.07, 1.5, .06), (0, 1.47, 1.5, .042)): M.box((cx, cy, 0), (w, hh, .07), W, .010)
    M.box((0, .545, .13), (1.62, .035, .18), W, .010)
    for x, r in ((-.52, .3), (-.34, -.4), (.55, .9)):  # paper boats on the sill
        with M.go((x, .562, .14), roty(r)): P = mat("c9c3b0", PLAIN, .9); f = [[0, 1, 2], [0, 2, 1]]; M.tri([(-.055, .035, 0), (-.03, 0, .016), (.03, 0, .016)], f, P, 5); M.tri([(-.055, .035, 0), (.03, 0, .016), (.055, .035, 0)], f, P, 5); M.tri([(-.055, .035, 0), (-.03, 0, -.016), (.03, 0, -.016)], f, shade(P, .8), 5); M.tri([(-.055, .035, 0), (.03, 0, -.016), (.055, .035, 0)], f, shade(P, .8), 5); M.tri([(-.025, .018, 0), (.025, .018, 0), (0, .062, 0)], f, P, 5)
    for s in (-1, 1): u = np.linspace(0, 1, 9); M.grid([np.stack([s * (1.02 - .30 * u * k), 0 * u + y, .13 + .020 * np.cos(u * 6 * pi)], 1) for y, k in ((.42, .9), (1.1, .65), (2.28, 1.1))], mat("7e6a3e", CLOTH, .9), s < 0); M.grid([np.stack([s * (1.02 - .30 * u * k), 0 * u + y, .13 + .020 * np.cos(u * 6 * pi)], 1) for y, k in ((.42, .9), (1.1, .65), (2.28, 1.1))], mat("7e6a3e", CLOTH, .9), s > 0)
    M.tube([(-1.15, 2.30, .13), (1.15, 2.30, .13)], .012, BRASS, 6); boards(M, -2.5, 2.5, 0, 8, "5d4b3a")
    with M.go((-2.3, 0, 0), roty(-pi / 2)): face(M, 0, 3.6, 0, 2.8, IN); M.slab((1.8, .06, -.012), (3.6, .12, .03), W, .008)
    face(M, -2.47, 2.47, 0, 2.8, IN, [(-.77, .77, 0, 1.95)], .14, z=3.53, rim=W); [M.slab((s * .83, 1.0, 3.51), (.12, 2.0, .05), W, .012) for s in (-1, 1)]; M.slab((0, 2.01, 3.51), (1.78, .12, .06), W, .012); [M.slab((s * 1.68, .06, 3.52), (1.56, .12, .03), W, .008) for s in (-1, 1)]
    with M.go((2.5, 0, 0), roty(pi / 2)): face(M, -3.53, 0, 0, 2.8, IN); M.slab((-1.77, .06, -.012), (3.5, .12, .03), W, .008)
    for hx, hs in ((-3.3, -1), (4.4, 1)):
        with M.go((hx, 0, 0), roty(hs * pi / 2)): face(M, *((3.6, 7.6) if hs < 0 else (-7.6, -3.6)), 0, 2.8, mat("5d686c", PAPER, .9))
    with M.go((0, 0, 3.67), roty(pi)): face(M, -4.5, 3.4, 0, 2.8, mat("5d686c", PAPER, .9), [(-.77, .77, 0, 1.95)], .01)
    quad(M, (4.5, -.004, 3.6), (-3.4, -.004, 3.6), (-3.4, -.004, 7.6), (4.5, -.004, 7.6), mat("3a2c20", WX, .6)); face(M, -3.4, 4.5, 0, 2.8, mat("5d686c", PAPER, .9), z=7.55); M.slab((.2, .06, 7.54), (7, .12, .03), W, .008); M.slab((.0, 1.5, 7.535), (.50, .62, .03), OAK(WX, "3e2c1e"), .01); M.slab((0, 1.5, 7.52), (.38, .50, .01), mat("3b4b54", PLAIN, .4)); quad(M, (-2.5, 2.8, 0), (4.5, 2.8, 0), (4.5, 2.8, 8), (-2.5, 2.8, 8), mat("8d8a7e", PLAIN, .9)); [M.box((0, 2.72, z), (5, .16, .14), OAK(WX, "4a3524"), .01) for z in (1.1, 2.6)]
    # the bed: turned down, a patchwork quilt sliding off it
    x0, zc = -1.74, 2.35; [M.box((x0 + sx * .45, .36 if sz > 0 else .26, zc + sz * .84), (.05, .72 if sz > 0 else .52, .05), OAK(WY, "6b4a2e"), .008) for sx in (-1, 1) for sz in (-1, 1)]; M.box((x0, .48, zc + .84), (.86, .34, .03), OAK(WX, "6b4a2e"), .008); M.box((x0, .34, zc - .84), (.86, .22, .03), OAK(WX, "6b4a2e"), .008); M.box((x0, .22, zc), (.92, .09, 1.66), OAK(WZ, "6b4a2e"), .008); M.box((x0, .33, zc), (.88, .15, 1.60), mat("aaa48f", CLOTH, .95), .05)
    M.lathe([(.001, -.27), (.08, -.25), (.12, -.15), (.125, .15), (.08, .25), (.001, .27)], mat("b9b3a0", CLOTH, .95), (0, 0, 0), 12, "x") if 0 else M.box((x0, .445, zc + .58), (.62, .12, .34), mat("b9b3a0", CLOTH, .95), .055)
    Qs = ["7a3a30", "4a6070", "a08a50", "56684c", "8a6a5a", "3f4a5c"]; nx, nz = 9, 11; u = np.linspace(-.62, .60, nx); v = np.linspace(-.80, .30, nz); hgt = lambda a, b: .425 + .018 * np.sin(a * 17 + b * 5) + .015 * np.sin(b * 21) - 1.25 * max(0, a - .42) * 1.5 - 1.2 * max(0, -a - .44); M.grid([[(x0 + min(a, .50) + .03 * np.sin(b * 9), max(.05, hgt(a, b)), zc + b) for a in u] for b in v], lambda r, c: mat(Qs[(r * 5 + c * 3) % 6], CLOTH, .95), True, 50)
    M.box((-2.05, .30, 1.10), (.42, .60, .46), OAK(WY, "5b4029"), .012); M.slab((-1.835, .42, 1.10), (.001, .001, .001), W) if 0 else None; M.box((-2.05, .615, 1.10), (.46, .03, .50), OAK(WZ, "6b4a2e"), .008); [M.box((-2.06 + .01 * i, .65 + .035 * i, 1.08), (.20 - .02 * i, .032, .27 - .02 * i), mat(c, PLAIN, .7), .004) for i, c in enumerate(("6a2f28", "3c5560", "8a7a4a"))]
    with M.go((-2.3, 0, 4.6), roty(-pi / 2)):  # the wall over the bed, seen in the close shots
        M.box((-2.35, 1.42, -.10), (1.15, .028, .20), OAK(WX, "6b4a2e"), .006); [M.box((-2.35 + s * .48, 1.36, -.07), (.025, .10, .13), OAK(WY, "6b4a2e")) for s in (-1, 1)]; x = -2.82
        with M.go((-2.62, 1.435, -.10)): M.box((0, .035, 0), (.26, .05, .07), mat("6d2f22", PLAIN, .5), .02); M.tube([(0, .06, 0), (0, .25, 0)], .005, OAK(WY), 5); f = [[0, 1, 2], [0, 2, 1]]; M.tri([(.01, .08, 0), (.01, .24, 0), (.10, .09, 0)], f, mat("b9b3a0", CLOTH, .9)); M.tri([(-.01, .08, 0), (-.01, .20, 0), (-.09, .09, 0)], f, mat("b9b3a0", CLOTH, .9))
        for xx, r, c in ((-2.30, .045, "b59a80"), (-2.18, .035, "a8a496"), (-2.06, .04, "8d6a58")): t = np.linspace(0, 5 * pi, 30); k = np.exp(-.13 * t); M.tube(np.stack([xx + r * k * np.cos(t), 1.435 + r + r * k * np.sin(t) * .9, -.10 - .05 * (1 - k)], 1), r * .55 * k, mat(c, PLAIN, .35), 7)
        M.lathe([(.001, 0), (.045, 0), (.048, .10), (.035, .125), (.038, .14)][::-1], lit("20242a", 3), (-1.90, 1.435, -.10), 10); drawing(M, (-2.75, 1.86, -.006), .34, .26, 0); drawing(M, (-2.30, 1.93, -.006), .24, .32, 1); drawing(M, (-1.90, 1.82, -.006), .30, .24, 0); drawing(M, (-1.45, 1.55, -.006), .24, .30, 1)
    M.box((0, STOOL - .018, .55), (.38, .036, .38), OAK(WX, "7a5a3c"), .012); [M.tube([(s * .17, 0, .55 + q * .17), (s * .13, STOOL - .03, .55 + q * .13)], .018, OAK(WY, "7a5a3c"), 7) for s in (-1, 1) for q in (-1, 1)]; [M.tube([(s * .155, .15, .40), (s * .155, .15, .70)], .010, OAK(WY, "7a5a3c"), 5) for s in (-1, 1)]
    a = np.linspace(0, 2 * pi, 29); [M.grid([[(r * .95 * np.cos(t) + .1, .006 + .002 * (i % 2), 2.1 + r * .62 * np.sin(t)) for t in a] for r in (r0, r0 + .145)], mat(c, CLOTH, .95), True) for i, (r0, c) in enumerate(((.001, "7a3a30"), (.15, "a08a60"), (.30, "44586a"), (.45, "a08a60"), (.60, "7a3a30"), (.75, "4c5a48")))]
    return M
STOOL = .42
ALL = [lambda k=k, u=u: house(k, u) for k in STYLES for u in (1, -1)] + [wren_house, wren_window, steps, hill, quay, bollard_, warehouse, crane, seawall, beacon, headland, lighthouse, warship, lambda: warship(True), ship, ferry, bell, rope, mooring, gangway, gate, gatepost, lamppost, creels, boxes, stall, barrels, duffel, little_coat, lantern, flame, suitcase, kitchen, room]
if __name__ == "__main__": write([f() for f in ALL])
