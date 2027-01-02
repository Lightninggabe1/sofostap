#!/usr/bin/env python3
"""The outsides of Glenwood castle (the Observatory) and Quincer castle (the Rings), in pieces that repeat.
    python3 models_src/castle.py   -> game/models/parts/castle.glb
castle_kit.gd stands the pieces up in rows, so a palace 160 m wide costs a few dozen small models. One mesh each, one shared material.
COLOR a says what a corner is made of: .85 wood, .75 roof (copper or tiles), .65 great blocks with deep joints, .5 cut stone, .35 smooth carved stone, .2 window glass, 0 plain.
Metres, Y up, -Z is the side you look at; walls have their face at z = 0."""
import street
from street import *
import sys
street.OUT = street.OUT.parent / "castle.glb"; pi = np.pi
def mat(h, kind=0., rough=.5, metal=0.): return (lin(h), kind, rough, metal)
def T(M, prof, m, at=(0, 0, 0), n=16, axis="y", crease=34):
    N = len(prof); M.lathe(prof[::-1], (lambda r, k: m(N - 2 - r)) if callable(m) else m, at, n, axis, crease)
def quad(M, a, b, c, d, m): M.tri([a, b, c, d], [[0, 1, 2], [0, 2, 3]], m)
def mirror(f): [f(s) for s in (-1, 1)]
GLASS = mat("131a22", .2, .08, .1); IRON = mat("23262b", 0, .45, .6); BRASS = mat("b08a45", 0, .28, .9)
class Look: pass
G = Look(); G.wall = mat("d9cbae", .5, .82); G.base = mat("c4b596", .65, .88); G.trim = mat("ece1c9", .35, .62); G.dark = mat("a3957a", .35, .8); G.roof = mat("6a9c80", .75, .55, .15); G.door = mat("2b3f4a", .85, .45)
Q = Look(); Q.wall = mat("b39c78", .5, .9); Q.base = mat("94805f", .65, .92); Q.trim = mat("c9b590", .35, .75); Q.dark = mat("7c6a4e", .35, .85); Q.roof = mat("9a4a34", .75, .75); Q.door = mat("4a3220", .85, .7)

def wall(M, x0, x1, y0, y1, m, hole=None, z=0., deep=.42, trim=None, seg=8):
    """A wall with one window or doorway: hole = (middle, half width, foot, spring, arched)."""
    Z = lambda x, y, d=0.: (x, y, z + d)
    if hole is None: return quad(M, Z(x1, y0), Z(x0, y0), Z(x0, y1), Z(x1, y1), m)
    c, h, b, s, arch = hole; wall(M, x0, c - h, y0, y1, m, None, z); wall(M, c + h, x1, y0, y1, m, None, z)
    if b > y0: wall(M, c - h, c + h, y0, b, m, None, z)
    a = np.linspace(0, pi, seg + 1); top = [(c + h * np.cos(t), s + h * np.sin(t)) for t in a] if arch else [(c + h, s), (c - h, s)]
    for p, q in zip(top, top[1:]): quad(M, Z(*p), Z(*q), Z(q[0], y1), Z(p[0], y1), m)
    ring = [(c + h, b)] + top + [(c - h, b)]; r = trim or m
    for p, q in zip(ring, ring[1:]): quad(M, Z(*q), Z(*p), Z(*p, deep), Z(*q, deep), r)
    quad(M, Z(c - h, b), Z(c - h, b, deep), Z(c + h, b, deep), Z(c + h, b), r)
def pane(M, c, h, b, s, arch, z, cols=2, rows=3, seg=8, bar=IRON, m=GLASS):
    a = np.linspace(0, pi, seg + 1); top = [(c + h * np.cos(t), s + h * np.sin(t)) for t in a] if arch else [(c + h, s), (c - h, s)]
    pts = [(c + h, b, z), (c - h, b, z)] + [(x, y, z) for x, y in top[::-1]]; M.tri(pts, [[0, i, i + 1] for i in range(1, len(pts) - 1)], m)
    f = lambda x, y, w, t: quad(M, (x + w / 2, y - t / 2, z - .03), (x - w / 2, y - t / 2, z - .03), (x - w / 2, y + t / 2, z - .03), (x + w / 2, y + t / 2, z - .03), bar)
    for i in range(1, cols): x = c - h + 2 * h * i / cols; e = s + (np.sqrt(max(0, h * h - (x - c) ** 2)) if arch else 0); f(x, (b + e) / 2, .07, e - b)
    for j in range(1, rows + 1): f(c, b + (s - b) * j / rows, 2 * h, .07)
def hood(M, c, h, s, m, z=-.12, w=.24, t=.16, seg=8, key=True):
    """A moulded arch over an opening, with its keystone."""
    a = np.linspace(0, pi, seg + 1); g = [[(c + r * np.cos(x), s + r * np.sin(x), d) for x in a] for r, d in ((h, z + t), (h, z), (h + w * .7, z), (h + w, z + t * .6), (h + w, z + t))]; M.grid(g, m, True, 30)
    if key: M.slab((c, s + h + w * .45, z - .03), (.34, w * 1.7, t + .1), m)
def course(M, x0, x1, prof, m, ends=False):
    """A moulding run along the wall: prof = (height, how far it stands out) from the bottom up."""
    g = [[(x0, y, -d), (x1, y, -d)] for y, d in prof]; M.grid(g, m, False, 20)
    if ends:
        for x, fl in ((x0, True), (x1, False)):
            v = [(x, y, -d) for y, d in prof] + [(x, prof[-1][0], .0), (x, prof[0][0], .0)]; c = A(v).mean(0); M.tri([tuple(c)] + v, [[0, i, i % len(v) + 1] if fl else [0, i % len(v) + 1, i] for i in range(1, len(v) + 1)], m)
def baluster(M, x, y, z, h, m): T(M, [(.10, 0), (.055, h * .2), (.12, h * .45), (.06, h)], m, (x, y, z), 4, "y", 20)
def rail(M, x0, x1, y, L, step=.62, z=-.30):
    M.box(((x0 + x1) / 2, y + .09, z), (x1 - x0, .18, .44), L.trim); M.box(((x0 + x1) / 2, y + 1.10, z), (x1 - x0, .16, .46), L.trim); n = max(1, round((x1 - x0) / step)); [baluster(M, x0 + (x1 - x0) * (i + .5) / n, y + .18, z, .84, L.trim) for i in range(n)]
def pilaster(M, x, y0, y1, L, w=.92, d=.26):
    mirror(lambda s: None); M.slab((x, y0 + .22, -d / 2 - .05), (w + .22, .44, d + .10), L.trim); M.slab((x, (y0 + .44 + y1 - 1.0) / 2, -d / 2), (w, y1 - 1.0 - y0 - .44, d), L.trim, .05)
    M.slab((x, y1 - .92, -d / 2 - .03), (w + .10, .14, d + .06), L.trim); [M.slab((x + k * w * .33, y1 - .58, -d / 2 - .06 - .05 * (k == 0)), (w * .30, .56, d + .10), L.trim, .04) for k in (-1, 0, 1)]; M.slab((x, y1 - .14, -d / 2 - .12), (w + .34, .28, d + .22), L.trim)
CORN = [(0, .10), (.34, .14), (.36, .22), (.72, .22), (.74, .18), (1.12, .18), (1.16, .34), (1.34, .40), (1.36, .78), (1.60, .84), (1.72, .96), (1.74, .96)]
def dentils(M, x0, x1, y, m, step=.5): n = round((x1 - x0) / step); [M.slab((x0 + (x1 - x0) * (i + .5) / n, y, -.50), (.26, .20, .40), m) for i in range(n)]

# ---------- Glenwood ----------
def g_bay(name, round_):
    """5 m of the palace front, 22 m tall: great blocks with an arched window, two storeys behind giant pilasters, cornice and balustrade."""
    M = Mesh(name); L = G; w = 2.5
    course(M, -w, w, [(0, .34), (.9, .34), (1.0, .22), (1.0, 0)], L.base); wall(M, -w, w, 0, 6.3, L.base, (0, .95, 1.7, 3.9, True), deep=.55, trim=L.dark); hood(M, 0, .95, 3.9, L.trim); pane(M, 0, .95, 1.7, 3.9, True, .5, 2, 2); M.slab((0, 1.60, -.16), (2.5, .20, .34), L.trim)
    course(M, -w, w, [(6.3, 0), (6.3, .20), (6.62, .26), (6.70, .36), (6.86, .36), (6.90, 0)], L.trim)
    wall(M, -w, w, 6.3, 13.9, L.wall, (0, .92, 8.3, 11.9, False), trim=L.trim); pane(M, 0, .92, 8.3, 11.9, False, .38, 2, 4)
    mirror(lambda s: M.slab((s * 1.07, 10.1, -.06), (.28, 3.9, .14), L.trim)); M.slab((0, 12.18, -.10), (2.7, .50, .22), L.trim); mirror(lambda s: M.slab((s * 1.16, 12.60, -.17), (.24, .40, .36), L.trim, .05))
    M.slab((0, 12.86, -.26), (3.0, .16, .54), L.trim)
    if round_: a = np.linspace(.32, pi - .32, 7); g = [[(r * np.cos(t) * 1.0, 12.35 + r * np.sin(t), d) for t in a] for r, d in ((1.20, -.02), (1.20, -.50), (1.48, -.54), (1.48, 0))]; M.grid(g, L.trim, True, 30)
    else:
        for s in (-1, 1): p = [(s * 1.5, 12.94), (0, 13.66), (0, 13.44), (s * 1.16, 12.94)]; v = [(x, y, -.52) for x, y in p] + [(x, y, 0.) for x, y in p]; fl = [[0, 1, 2], [0, 2, 3], [0, 4, 5], [0, 5, 1]]; M.tri(v, fl if s > 0 else [f[::-1] for f in fl], L.trim)
    M.box((0, 7.62, -.28), (2.5, 1.1, .1), L.dark) if False else rail(M, -1.25, 1.25, 6.95, L, .5, -.28)
    wall(M, -w, w, 13.9, 18.7, L.wall, (0, .86, 15.0, 16.9, False), trim=L.trim); pane(M, 0, .86, 15.0, 16.9, False, .38, 2, 2); [M.slab((0, y, -.08), (2.3, .26, .18), L.trim) for y in (14.86, 17.04)]; mirror(lambda s: M.slab((s * 1.0, 15.95, -.06), (.24, 2.0, .14), L.trim))
    mirror(lambda s: pilaster(M, s * (w - .46), 6.9, 18.7, L)); course(M, -w, w, [(18.7 + y, d) for y, d in CORN] + [(20.5, 0)], L.trim); dentils(M, -w, w, 19.96, L.trim, .62); rail(M, -w, w, 20.44, L, .62); M.box((w, 21.05, -.30), (.62, 1.3, .6), L.trim); return [M]
def g_upper():
    """One more storey, 9 m, for the corner pavilions and the great block under the dome. Its foot is the balustrade's."""
    M = Mesh("g_upper"); L = G; w = 2.5; course(M, -w, w, [(0, .16), (.8, .16), (.9, 0)], L.trim); wall(M, -w, w, 0, 7.0, L.wall, (0, .98, 1.5, 4.6, True), trim=L.trim); pane(M, 0, .98, 1.5, 4.6, True, .38, 2, 3); hood(M, 0, .98, 4.6, L.trim); M.slab((0, 1.40, -.14), (2.5, .20, .3), L.trim)
    mirror(lambda s: pilaster(M, s * (w - .40), .9, 7.0, L, .78, .22)); course(M, -w, w, [(7.0 + y, d) for y, d in CORN] + [(8.8, 0)], L.trim); dentils(M, -w, w, 8.26, L.trim, .62); course(M, -w, w, [(8.74, .30), (9.5, .30), (9.5, 0)], L.trim); return [M]
def column(name, L, h, r, n=14):
    M = Mesh(name); M.box((0, .2, 0), (r * 2.9, .4, r * 2.9), L.trim); T(M, [(r * 1.36, .4), (r * 1.42, .55), (r * 1.3, .70), (r * 1.12, .76), (r * 1.2, .86), (r * 1.02, .98)], L.trim, n=n)
    a = np.linspace(0, 2 * pi, 2 * n + 1); fl = [1 - .07 * (i % 2) for i in range(2 * n + 1)]; ys = [.98, h * .33, h * .7, h - 1.5]; rs = [1., 1., .94, .86]; g = [[(r * k * f * np.cos(t), y, r * k * f * np.sin(t)) for t, f in zip(a, fl)] for y, k in zip(ys, rs)]; M.grid(g, L.trim, True, 20)
    T(M, [(r * .86, h - 1.5), (r * .98, h - 1.44), (r * .9, h - 1.34), (r * .92, h - 1.0), (r * 1.3, h - .55), (r * 1.36, h - .32)], L.trim, n=n)
    for i in range(8): t = i * pi / 4; d = A([np.cos(t), 0, np.sin(t)]); R_ = roty(-t); M.box(d * r * 1.10 + [0, h - .95, 0], (.16, .62, r * .55), L.trim, 0, R_); M.box(d * r * 1.32 + [0, h - .55, 0], (.22, .22, r * .42), L.trim, 0, R_)
    M.box((0, h - .16, 0), (r * 2.95, .32, r * 2.95), L.trim); return [M]
def g_pediment():
    """The great gable over the front doors, 48 m wide: cornices and the moon of Moonlit in a ring of carved rays."""
    M = Mesh("g_pediment"); L = G; W, H, D = 24.6, 7.4, 9.0
    f = lambda k: [(-W + k * 3.0, 0 + k * .9), (W - k * 3.0, 0 + k * .9), (0, H - k * 1.0)]; quad(M, (W, 0, 0), (-W, 0, 0), (-.01, H, 0), (.01, H, 0), L.wall)
    for s in (-1, 1):
        d = A([-s * W, H, 0]); ln = np.linalg.norm(d); u = d / ln; nrm = A([s * H, W, 0]) / ln
        sec = [(-.9, -.0), (-.9, .5), (-.3, .6), (-.28, 1.0), (.1, 1.2), (.12, 0)]; g = [[tuple(A([s * W, 0, 0]) + u * t + nrm * o + A([0, 0, -p])) for t in (-.6, ln)] for o, p in sec]; M.grid(g, L.trim, s > 0, 20)
        n = 26; [M.box(A([s * W, 0, 0]) + u * ln * (i + .5) / n + nrm * -.62 + [0, 0, -.75], (.5, .3, .4), L.trim, 0, A([[u[0], nrm[0], 0], [u[1], nrm[1], 0], [0, 0, 1]])) for i in range(n)]
        v = [A([s * W, 0, 0]) - u * .6 + nrm * .12 + [0, 0, -1.2], A([0, H + .12 * W / ln, -1.2]), A([0, H + .12 * W / ln, D]), A([s * W, 0, 0]) - u * .6 + nrm * .12 + [0, 0, D]]; M.tri(v, [[0, 1, 2], [0, 2, 3]] if s > 0 else [[0, 2, 1], [0, 3, 2]], L.roof)
    c = (0, 2.95, 0); T(M, [(1.9, 0), (1.95, -.35), (2.2, -.42), (2.35, -.2), (2.35, 0)][::-1], L.trim, c, 32, "z"); a = np.linspace(-1.95, 1.95, 15); o = [(1.55 * np.cos(t + pi), 1.55 * np.sin(t + pi)) for t in a]; i_ = [(.62 + 1.28 * np.cos(t * .96 + pi), 1.28 * np.sin(t * .96 + pi)) for t in a]; M.grid([[(x, 2.95 + y, -.30) for x, y in o], [(x, 2.95 + y, -.42) for x, y in i_]], BRASS, True, 60); M.grid([[(x, 2.95 + y, 0) for x, y in o], [(x, 2.95 + y, -.30) for x, y in o]], BRASS, True, 60)
    for i in range(-9, 10):
        if abs(i) < 2: continue
        x = i * 1.9; h = H * (1 - abs(x) / W) - 1.5
        if h > .5: M.slab((x, .35 + h / 2, -.10), (.5, h, .22), L.trim, .06)
    return [M]
def g_dome():
    """The moon dome: a drum ringed with columns and windows, 24 copper ribs, and a lantern. Its foot sits on the great block. 19 m radius."""
    M = Mesh("g_dome"); L = G; R_ = 17.6; n = 24; T(M, [(20.4, 0), (20.4, 1.6), (19.9, 1.7), (19.9, 2.2), (R_, 2.2)], L.trim, n=48)
    for i in range(n):
        t = 2 * pi * i / n; c, s = np.cos(t), np.sin(t); Ry = roty(-t); tmp = Mesh("x"); w = R_ * np.tan(pi / n); wall(tmp, -w, w, 2.2, 11.0, L.wall, (0, 1.0, 3.9, 7.6, True), trim=L.trim); pane(tmp, 0, 1.0, 3.9, 7.6, True, .38, 2, 3, 6); hood(tmp, 0, 1.0, 7.6, L.trim, seg=6)
        put(M, tmp, roty(-t) @ roty(pi / 2 * 0), (0, 0, 0), R_, t)
        for d in ((t + pi / n),): p = (18.9 * np.cos(d), 2.2, 18.9 * np.sin(d)); T(M, [(.72, 0), (.72, .3), (.52, .45), (.48, 7.2), (.56, 7.3), (.8, 8.1), (.8, 8.4)], L.trim, p, 9, "y", 40)
    T(M, [(R_, 10.4), (19.6, 10.4), (19.6, 11.3), (19.7, 12.0), (20.3, 12.2), (20.5, 12.7), (20.5, 12.9), (19.2, 13.0), (18.9, 13.2), (18.9, 14.6), (18.5, 14.8)], L.trim, n=48)
    a = np.linspace(0, pi / 2 * .93, 11); dm = [(18.5 * np.cos(x), 14.8 + 18.5 * np.sin(x) * 1.04) for x in a]; T(M, dm, L.roof, n=48, crease=60)
    for i in range(n):
        t = 2 * pi * (i + .5) / n; d = A([np.cos(t), 0, np.sin(t)]); q = A([-np.sin(t), 0, np.cos(t)]); g = []
        for k, (r, y) in enumerate(dm): e = 1 + .022 * (1 - .4 * k / 10); w = .42 * (1 - .07 * k); g.append([d * r * 1.0 + q * w + [0, y, 0], d * r * e + q * w * .6 + [0, (y - 14.8) * e + 14.8, 0], d * r * e - q * w * .6 + [0, (y - 14.8) * e + 14.8, 0], d * r - q * w + [0, y, 0]])
        M.grid(g, shade(L.roof, 1.15), True, 30)
    y = 14.8 + 18.5 * 1.04 * .99; T(M, [(3.2, y - .6), (3.2, y + .4), (2.5, y + .5), (2.5, y + .9), (1.9, y + .9)], L.trim, n=20); T(M, [(1.75, y + .9), (1.75, y + 4.6)], GLASS, n=12)
    for i in range(8): t = i * pi / 4; T(M, [(.24, 0), (.20, 3.5), (.34, 3.7)], L.trim, (2.05 * np.cos(t), y + .9, 2.05 * np.sin(t)), 7, "y", 40)
    T(M, [(2.5, y + 4.5), (2.6, y + 5.0), (2.3, y + 5.1), (2.0, y + 6.2), (1.2, y + 7.3), (.3, y + 7.9), (.14, y + 8.3), (.10, y + 10.2)], lambda i: L.trim if i < 2 else L.roof if i < 5 else BRASS, n=20)
    moon(M, (0, y + 11.5, 0), 1.25); return [M]
def moon(M, c, r, m=BRASS):
    """A crescent you can see from every side: two, crossed."""
    for R_ in (np.eye(3), roty(pi / 2)):
        a = np.linspace(-2.2, 2.2, 15); o = [A([r * np.cos(t + pi), r * np.sin(t + pi), 0]) for t in a]; i_ = [A([r * .36 + r * .84 * np.cos(t * .95 + pi), r * .84 * np.sin(t * .95 + pi), 0]) for t in a]
        for z, fl in ((-.10, False), (.10, True)): M.grid([[R_ @ (p + [0, 0, z]) + A(c) for p in o], [R_ @ (p + [0, 0, z]) + A(c) for p in i_]], m, fl, 60)
def put(M, t, R_, at, out=0., ang=0.):
    """Puts a flat wall piece (face at z = 0, looking along -Z) round a tower: at angle ang, out metres from the middle."""
    d = A([np.cos(ang), 0, np.sin(ang)]); q = A([-np.sin(ang), 0, np.cos(ang)]); B_ = np.stack([q, A([0, 1, 0]), -d], 1)  # its right, up, back
    if np.linalg.det(B_) < 0: B_[:, 0] *= -1
    P = A(t.P) @ B_.T + d * out + A(at); N = A(t.N) @ B_.T; M.P += list(P); M.N += list(N); M.C += t.C; M.U += t.U; M.F += [[i + M.n for i in f] for f in t.F]; M.n += t.n
def g_cap():
    """The smaller dome of a corner pavilion, and the North Turret's: 10 m radius."""
    M = Mesh("g_cap"); L = G; T(M, [(10.4, 0), (10.4, .8), (9.8, .9), (9.8, 2.6), (10.4, 2.8), (10.6, 3.2), (9.5, 3.3)], L.trim, n=32); a = np.linspace(0, pi / 2 * .9, 8); dm = [(9.4 * np.cos(x), 3.3 + 9.4 * np.sin(x)) for x in a]; T(M, dm, L.roof, n=32, crease=60)
    for i in range(12):
        t = 2 * pi * i / 12; d = A([np.cos(t), 0, np.sin(t)]); q = A([-np.sin(t), 0, np.cos(t)]); M.grid([[d * r + q * .26 + [0, y, 0], d * r * 1.025 + [0, 3.3 + (y - 3.3) * 1.02, 0], d * r - q * .26 + [0, y, 0]] for r, y in dm], shade(L.roof, 1.15), True, 30)
    for i in range(12): t = 2 * pi * (i + .5) / 12; d = A([np.cos(t), 0, np.sin(t)]); T(M, [(.75, 0), (.75, .2)], L.trim, d * 9.85 + A([0, 1.7, 0]), 12, "y") if False else None
    y = 3.3 + 9.4 * .985; T(M, [(1.9, y - .4), (1.9, y + .2), (1.5, y + .3), (1.3, y + .4)], L.trim, n=14); T(M, [(1.15, y + .4), (1.15, y + 2.6)], GLASS, n=10); [T(M, [(.13, 0), (.13, 2.2)], L.trim, (1.3 * np.cos(k * pi / 3), y + .4, 1.3 * np.sin(k * pi / 3)), 6) for k in range(6)]
    T(M, [(1.6, y + 2.6), (1.65, y + 2.9), (1.4, y + 3.0), (1.0, y + 3.9), (.2, y + 4.6), (.08, y + 5.0), (.06, y + 6.6)], lambda i: L.trim if i < 2 else L.roof if i < 4 else BRASS, n=14); moon(M, (0, y + 7.3, 0), .7); return [M]
def g_drumstorey():
    """7 m of the North Turret: round, 9 m radius, eight tall windows."""
    M = Mesh("g_turret"); L = G; n = 16; R_ = 9.0
    for i in range(n):
        t = 2 * pi * i / n; tmp = Mesh("x"); w = R_ * np.tan(pi / n); win = i % 2 == 0; wall(tmp, -w, w, 0, 7, L.wall, (0, .8, 1.6, 4.4, True) if win else None, trim=L.trim)
        if win: pane(tmp, 0, .8, 1.6, 4.4, True, .38, 2, 3, 6); hood(tmp, 0, .8, 4.4, L.trim, seg=6); tmp.slab((0, 1.5, -.14), (2.1, .2, .3), L.trim)
        else: pilaster(tmp, 0, .3, 6.6, L, .7, .2)
        put(M, tmp, None, (0, 0, 0), R_, t)
    T(M, [(9.2, 0), (9.45, .0), (9.45, .3), (9.2, .4)], L.trim, n=32); T(M, [(9.1, 6.5), (9.5, 6.6), (9.9, 6.9), (9.9, 7.05), (9.0, 7.1)], L.trim, n=32); return [M]
def steps(name, L, w, n, run=.42, rise=.16):
    M = Mesh(name)
    for i in range(n): d = run * (n - i); M.box((0, rise * (i + .5), d / 2 * -1 + 0), (w + 2 * d, rise, d), L.trim)
    return [M]
def g_door():
    """The great doors, 4.4 m wide and 7 m tall, with a fan of glass over them; they stand in the wall behind the columns."""
    M = Mesh("g_door"); L = G; wall(M, -2.5, 2.5, 0, 6.3 + 7.6, L.base, None, .30); hood(M, 0, 2.3, 5.2, L.trim, -.20, .42, .5); mirror(lambda s: M.slab((s * 2.51, 2.6, -.0), (.42, 5.2, .5), L.trim, .05)); a = np.linspace(0, pi, 9)
    M.tri([(0, 5.2, .18)] + [(2.3 * np.cos(t), 5.2 + 2.3 * np.sin(t), .18) for t in a], [[0, i + 1, i] for i in range(1, 9)][::1], GLASS); [M.box((1.15 * np.cos(t), 5.2 + 1.15 * np.sin(t), .12), (.07, 2.3, .06), BRASS, 0, A([[np.sin(t), np.cos(t), 0], [-np.cos(t), np.sin(t), 0], [0, 0, 1]])) for t in a[1:-1]]; M.slab((0, 5.2, .02), (4.7, .22, .3), L.trim)
    for s in (-1, 1):
        M.slab((s * 1.14, 2.55, .12), (2.24, 5.1, .14), L.door); [M.slab((s * 1.14, y, .02), (1.66, h, .08), shade(L.door, 1.25), .05) for y, h in ((.85, 1.0), (2.45, 1.7), (4.2, 1.3))]; T(M, [(.001, -.06), (.07, -.05), (.07, 0)], BRASS, (s * .22, 2.3, .03), 10, "z"); M.slab((s * 1.14, .16, .03), (2.1, .28, .05), BRASS)
    return [M]
def battle(M, x0, x1, y, L, z=0., t=1.6, n=None):
    """Battlements both sides of a wall top; z is the wall's middle."""
    n = n or max(1, round((x1 - x0) / 2.0)); e = (x1 - x0) / n
    for s in (-1, 1):
        zz = z + s * (t / 2 - .2); M.box(((x0 + x1) / 2, y + .45, zz), (x1 - x0, .9, .4), L.wall); [(M.box((x0 + e * (i + .5), y + 1.3, zz), (e * .56, .8, .4), L.wall), M.box((x0 + e * (i + .5), y + 1.74, zz), (e * .56 + .12, .1, .52), L.trim)) for i in range(n)]
def rampart(name, L, h, w=4., t=1.6, slit=True, deep=0.):
    M = Mesh(name)
    for s in (-1, 1):
        tmp = Mesh("x"); course(tmp, -w / 2, w / 2, [(0, .45), (.9, .40), (1.5, .05), (1.5, 0)], L.base); wall(tmp, -w / 2, w / 2, 0, h, L.wall, (0, .12, h * .42, h * .42 + 1.5, False) if slit else None, deep=.5, trim=L.dark)
        if slit: quad(tmp, (.12, h * .42, .5), (-.12, h * .42, .5), (-.12, h * .42 + 1.5, .5), (.12, h * .42 + 1.5, .5), mat("08080a", 0, .9))
        course(tmp, -w / 2, w / 2, [(h - .5, 0), (h - .35, .22), (h, .28), (h + .02, 0)], L.trim); [tmp.slab((-w / 2 + w * (i + .5) / 4, h - .72, -.12), (.34, .5, .28), L.trim) for i in range(4)]
        put(M, tmp, None, (0, 0, 0), t / 2, pi / 2 if s > 0 else -pi / 2)
    quad(M, (-w / 2, h, t / 2), (w / 2, h, t / 2), (w / 2, h, -t / 2), (-w / 2, h, -t / 2), L.dark); battle(M, -w / 2, w / 2, h, L, 0, t + .5); return [M]
def drum(name, L, r, h, roof, n=24, lit=True, flare=.7, storey=5.):
    """A round tower: battered foot, windows, a ring of brackets, battlements, and a pointed roof."""
    M = Mesh(name); k = n // 4; T(M, [(r + .7, 0), (r + .6, 1.2), (r + .06, 2.4), (r, 2.4)], L.base, n=n); ys = [2.4]; y = 2.4
    fl = max(1, int((h - 2.4) / storey)); e = (h - 2.4) / fl
    for j in range(fl):
        y0 = 2.4 + e * j
        for i in range(n):
            t = 2 * pi * (i + .5) / n; w = r * np.tan(pi / n); tmp = Mesh("x"); win = (i + j * 2) % k == k // 2; hw = min(.5, w * .62); wall(tmp, -w, w, y0, y0 + e, L.wall, (0, hw, y0 + e * .34, y0 + e * .60, True) if win else None, trim=L.trim, seg=5)
            if win: pane(tmp, 0, hw, y0 + e * .34, y0 + e * .60, True, .36, 1, 2, 5); hood(tmp, 0, hw, y0 + e * .60, L.trim, w=.2, t=.14, seg=5, key=False); tmp.slab((0, y0 + e * .34 - .08, -.1), (hw * 2.6, .16, .24), L.trim)
            put(M, tmp, None, (0, 0, 0), r / np.cos(pi / n) * np.cos(pi / n), t)
        if j: T(M, [(r, y0 - .1), (r + .16, y0 - .05), (r + .16, y0 + .15), (r, y0 + .2)], L.trim, n=n)
    R2 = r + flare; nb = round(r * 3.2); T(M, [(r, h - .3), (r + .1, h - .2), (R2, h + .7), (R2 + .1, h + .8), (R2 + .1, h + 1.0), (R2, h + 1.05)], L.trim, n=n)
    for i in range(nb): t = 2 * pi * i / nb; M.box((np.cos(t) * (r + flare * .55), h - .1, np.sin(t) * (r + flare * .55)), (flare * .9, .9, .32), L.trim, 0, roty(-t))
    T(M, [(R2, h + 1.05), (R2, h + 1.9), (R2 - .4, h + 1.9), (R2 - .4, h + .9), (.01, h + .9)], L.wall, n=n); nm = round(r * 2.2)
    for i in range(nm): t = 2 * pi * i / nm; c = A([np.cos(t) * (R2 - .2), 0, np.sin(t) * (R2 - .2)]); M.box(c + [0, h + 2.3, 0], (.4, .8, R2 * 2 * pi / nm * .55), L.wall, 0, roty(-t)); M.box(c + [0, h + 2.74, 0], (.52, .1, R2 * 2 * pi / nm * .55 + .1), L.trim, 0, roty(-t))
    if roof:
        ri = r * .86; T(M, [(ri, h + .9), (ri, h + 3.4)], L.wall, n=n); T(M, [(ri, h + 3.2), (r * 1.10, h + 3.1), (r * 1.12, h + 3.3)], L.trim, n=n); T(M, [(r * 1.12, h + 3.3), (r * .84, h + 3.3 + roof * .22), (r * .40, h + 3.3 + roof * .62), (.10, h + 3.3 + roof)], L.roof, n=n, crease=60)
        T(M, [(.16, h + 3.2 + roof), (.26, h + 3.5 + roof), (.10, h + 3.8 + roof), (.05, h + 4.2 + roof), (.04, h + 6.0 + roof)], BRASS, n=8)
    return [M]
def g_range():
    """4 m of the service buildings either side of the gate court: an arch below, a small window above. 6 m tall."""
    M = Mesh("g_range"); L = G; w = 2.; wall(M, -w, w, 0, 4.0, L.base, (0, 1.25, 0, 1.9, True), deep=.5, trim=L.dark); quad(M, (1.25, 0, .5), (-1.25, 0, .5), (-1.25, 3.2, .5), (1.25, 3.2, .5), L.door); hood(M, 0, 1.25, 1.9, L.trim, w=.2); course(M, -w, w, [(4.0, 0), (4.0, .12), (4.24, .16), (4.26, 0)], L.trim)
    wall(M, -w, w, 4.0, 6.0, L.wall, (0, .5, 4.6, 5.5, False), trim=L.trim); pane(M, 0, .5, 4.6, 5.5, False, .38, 2, 1); course(M, -w, w, [(5.8, 0), (5.9, .2), (6.1, .34), (6.2, .34), (6.2, 0)], L.trim); return [M]

def g_gate():
    """The gate itself: 6 m wide, an arch 4 m wide to walk through, 7 m to the roof, where the beacon stands."""
    M = Mesh("g_gate"); L = G
    for s in (-1, 1): tmp = Mesh("x"); wall(tmp, -3.4, 3.4, 0, 7, L.base, (0, 2.0, 0, 3.1, True), deep=1.6, trim=L.dark, seg=10); hood(tmp, 0, 2.0, 3.1, L.trim, -.2, .42, .3, 10); course(tmp, -3.4, 3.4, [(6.3, 0), (6.4, .25), (6.9, .34), (7.0, .34), (7.0, 0)], L.trim); put(M, tmp, None, (0, 0, 0), 1.6, -pi / 2 if s < 0 else pi / 2)
    quad(M, (-3.4, 7, 1.6), (3.4, 7, 1.6), (3.4, 7, -1.6), (-3.4, 7, -1.6), L.dark); moon(M, (0, 5.9, -1.95), .01) if False else None; [M.box((-2.6 + 1.3 * i, 7.35, s * 1.45), (.75, .7, .3), L.wall) for i in range(5) for s in (-1, 1)]; return [M]
def rampart_gun():
    """The wall the cannons look over: a low sill outside, nothing inside."""
    M = Mesh("g_rampart_gun"); L = G
    for s in (-1, 1):
        tmp = Mesh("x"); course(tmp, -2, 2, [(0, .3), (.9, .26), (1.5, .05), (1.5, 0)], L.base); wall(tmp, -2, 2, 0, 6, L.wall); course(tmp, -2, 2, [(5.5, 0), (5.65, .22), (6.0, .28), (6.02, 0)], L.trim); [tmp.slab((-2 + 4 * (i + .5) / 4, 5.28, -.12), (.34, .5, .28), L.trim) for i in range(4)]; put(M, tmp, None, (0, 0, 0), .8, pi / 2 if s > 0 else -pi / 2)
    quad(M, (-2, 6, .8), (2, 6, .8), (2, 6, -.8), (-2, 6, -.8), L.dark); [(M.box((x, 6.6, -.85), (1.1, 1.2, .4), L.wall), M.box((x, 7.24, -.85), (1.22, .1, .52), L.trim)) for x in (-2 + .2, 2 - .2)]; M.box((0, 6.1, -.85), (4, .22, .4), L.wall); return [M]

# ---------- Quincer ----------
def q_keep():
    """5 m of the square keep's wall, one storey of 10 m: a flat buttress, a pair of narrow windows."""
    M = Mesh("q_keep"); L = Q; w = 2.5; wall(M, -w, 0, 0, 10, L.wall, (-1.0, .42, 3.6, 6.6, True), trim=L.trim, seg=5); wall(M, 0, w, 0, 10, L.wall, (1.0, .42, 3.6, 6.6, True), trim=L.trim, seg=5)
    for s in (-1, 1): pane(M, s * 1.0, .42, 3.6, 6.6, True, .36, 1, 4, 5); hood(M, s * 1.0, .42, 6.6, L.trim, w=.2, t=.14, seg=5, key=False)
    M.slab((0, 3.5, -.14), (3.4, .2, .3), L.trim); [M.slab((s * 2.2, 5, -.25), (.6, 10, .5), L.wall, .06) for s in (-1, 1)]; course(M, -w, w, [(9.5, 0), (9.55, .55), (9.8, .6), (10, .6), (10, 0)], L.trim); return [M]
def q_crown():
    """5 m of the keep's top: stone brackets and big battlements."""
    M = Mesh("q_crown"); L = Q; w = 2.5; [M.slab((-w + 5 * (i + .5) / 6, .5, -.3), (.4, 1.1, .7), L.trim) for i in range(6)]; course(M, -w, w, [(1.0, 0), (1.0, .8), (1.4, .9), (1.4, .8), (2.6, .8), (2.6, .2)], L.wall); [(M.box((x, 3.2, -.5), (1.4, 1.2, .6), L.wall), M.box((x, 3.86, -.5), (1.56, .14, .76), L.trim)) for x in (-1.25, 1.25)]; return [M]
def q_gate():
    """The gatehouse front between its two towers: 8 m wide, an arch 5 m wide to walk through, the king's wheel of cheese carved over it."""
    M = Mesh("q_gate"); L = Q
    for s in (-1, 1): tmp = Mesh("x"); wall(tmp, -4, 4, 0, 16, L.wall, (0, 3.2, 0, 3.0, True), deep=2.1, trim=L.base, seg=12); hood(tmp, 0, 3.2, 3.0, L.trim, -.2, .5, .3, 12); course(tmp, -4, 4, [(8.2, 0), (8.3, .25), (8.6, .3), (8.6, 0)], L.trim); [(pane(tmp, x, .5, 10, 12.2, True, -.02, 1, 3, 5), hood(tmp, x, .5, 12.2, L.trim, seg=5, key=False)) for x in (-1.6, 1.6)]; course(tmp, -4, 4, [(15.2, 0), (15.6, .5), (16, .6), (16, 0)], L.trim); put(M, tmp, None, (0, 0, 0), 2.1, -pi / 2 if s < 0 else pi / 2)
    battle(M, -4, 4, 16, L, 0, 4.6, 4); quad(M, (-4, 16, 2.1), (4, 16, 2.1), (4, 16, -2.1), (-4, 16, -2.1), L.dark); return [M]
def q_hall():
    """The front of the king's hall: 24 m wide, 20 m tall, a rose window over great doors that stay shut. It stands on the keep's near side."""
    M = Mesh("q_hall"); L = Q; W = 12.; wall(M, -W, W, 0, 14, L.wall, (0, 2.6, .9, 5.0, True), deep=1.2, trim=L.trim, seg=12); M.tri([(W, 14, 0), (-W, 14, 0), (0, 23, 0)], [[0, 1, 2]], L.wall)
    for k, w in ((0, .5), (.3, .35)): hood(M, 0, 2.6 + k * 1.6, 5.0, L.trim, -.25 + k * .5, w, .3, 12, k == 0)
    a = np.linspace(0, pi, 9); M.tri([(0, .9, 1.1)] + [(2.6, .9, 1.1)] + [(2.6 * np.cos(t), 5 + 2.6 * np.sin(t), 1.1) for t in a] + [(-2.6, .9, 1.1)], [[0, i + 1, i] for i in range(1, 11)], L.door); M.slab((0, 4.2, 1.02), (.10, 6.6, .1), IRON)
    for y in (1.8, 3.4, 5.0): mirror(lambda s: M.slab((s * 1.2, y, 1.04), (2.0, .18, .06), IRON))
    for s in (-1, 1): [M.slab((s * 1.2 + i * .8, y, 1.0), (.12, .12, .1), IRON, .03) for i in (-1, 0, 1) for y in (1.8, 3.4, 5.0)]; M.box((s * 11.2, 8, -.8), (1.8, 16, 2.2), L.wall); M.box((s * 11.2, 17.2, -.3), (1.5, 2.4, 1.4), L.wall); T(M, [(1.1, 0), (.6, 1.6), (.06, 5)], L.roof, (s * 11.2, 18.4, -.3), 8); M.box((s * 6.6, 6.0, -.5), (1.2, 12, 1.2), L.wall); T(M, [(.9, 0), (.05, 2.4)], L.trim, (s * 6.6, 12, -.5), 4)
    c = (0, 13.6, 0); T(M, [(2.9, 0), (2.9, -.3), (3.4, -.45), (3.7, -.2), (3.7, 0)][::-1], L.trim, c, 32, "z"); b = np.linspace(0, 2 * pi, 25); M.tri([(0, 13.6, -.04)] + [(2.9 * np.cos(t), 13.6 + 2.9 * np.sin(t), -.04) for t in b[:-1]], [[0, (i + 1) % 24 + 1, i + 1] for i in range(24)], GLASS)
    for i in range(12): t = i * pi / 6; M.box((1.75 * np.cos(t), 13.6 + 1.75 * np.sin(t), -.10), (2.2, .14, .14), L.trim, 0, A([[np.cos(t), -np.sin(t), 0], [np.sin(t), np.cos(t), 0], [0, 0, 1]]))
    T(M, [(.55, 0), (.7, -.25), (.9, -.2), (.95, 0)][::-1], L.trim, c, 16, "z"); [(pane(M, s * 4.0, .5, 3, 8.5, True, -.03, 1, 5, 5), hood(M, s * 4.0, .5, 8.5, L.trim, seg=5, key=False), pane(M, s * 9.0, .5, 3, 8.5, True, -.03, 1, 5, 5), hood(M, s * 9.0, .5, 8.5, L.trim, seg=5, key=False)) for s in (-1, 1)]
    for s in (-1, 1): v = [(s * 12.6, 13.5, -.9), (0, 23.5, -.9), (0, 23.5, 38.5), (s * 12.6, 13.5, 38.5)]; M.tri(v, [[0, 1, 2], [0, 2, 3]] if s > 0 else [[0, 2, 1], [0, 3, 2]], L.roof); e = A([s * -12.6, 10, 0]); u = e / np.linalg.norm(e); [M.box(A([s * 12.6, 13.5, -.5]) + e * (i + .5) / 9, (1.8, .5, 1.0), L.trim, 0, A([[u[0], -u[1], 0], [u[1], u[0], 0], [0, 0, 1]])) for i in range(9)]
    return [M]
def q_house():
    """One of the thousands: 6 m wide, timber over stone, a steep tiled roof. Seen only from far off."""
    M = Mesh("q_house"); L = Q; W_ = mat("cdb991", 0, .9); M.box((0, 1.4, 0), (5.6, 2.8, 5.6), L.wall); M.box((0, 4.3, 0), (6.1, 3.0, 6.1), W_)
    for s in (-1, 1): v = [(-3.05, 5.8, s * 3.05), (3.05, 5.8, s * 3.05), (0, 9.6, s * 3.05)]; M.tri(v, [[0, 1, 2]] if s > 0 else [[0, 2, 1]], W_); v = [(s * 3.5, 5.3, -3.4), (0, 9.9, -3.4), (0, 9.9, 3.4), (s * 3.5, 5.3, 3.4)]; M.tri(v, [[0, 1, 2], [0, 2, 3]] if s > 0 else [[0, 2, 1], [0, 3, 2]], L.roof)
    for x in (-3, 0, 3): M.slab((x, 4.3, -3.08), (.22, 3.0, .08), L.door)
    M.slab((0, 5.75, -3.1), (6.1, .22, .1), L.door); M.slab((0, 2.85, -3.1), (6.1, .22, .1), L.door); [quad(M, (x + .42, y, -3.1), (x - .42, y, -3.1), (x - .42, y + 1.0, -3.1), (x + .42, y + 1.0, -3.1), GLASS) for x, y in ((-1.5, 3.9), (1.5, 3.9), (0, 6.6))]; quad(M, (1.9, 1.0, -2.82), (.9, 1.0, -2.82), (.9, 2.0, -2.82), (1.9, 2.0, -2.82), GLASS); quad(M, (-.6, 0, -2.82), (-1.7, 0, -2.82), (-1.7, 2.1, -2.82), (-.6, 2.1, -2.82), L.door); M.box((1.8, 9.2, 1.2), (.7, 2.4, .7), L.base); return [M]
def q_steeple(): return drum("q_steeple", Q, 3.0, 24, 16, 12, flare=.3)
ALL = [lambda: g_bay("g_bay_a", False), lambda: g_bay("g_bay_b", True), g_upper, lambda: column("g_column", G, 14.6, .95), g_pediment, g_dome, g_cap, g_drumstorey, lambda: steps("g_steps", G, 50, 9), g_door, lambda: rampart("g_rampart", G, 6.), lambda: drum("g_tower", G, 4.4, 15, 11, 20), lambda: drum("g_gate_tower", G, 3.1, 17, 9, 16), g_range, g_gate, rampart_gun,
       lambda: rampart("q_rampart", Q, 12., 4., 3.), lambda: rampart("q_inner", Q, 20., 4., 3.), lambda: drum("q_tower", Q, 6.2, 20, 11, 24), lambda: drum("q_inner_tower", Q, 5.6, 31, 13, 24), lambda: drum("q_gate_tower", Q, 5.2, 24, 11, 24), lambda: drum("q_keep_tower", Q, 4.6, 56, 14, 20, storey=7.), q_keep, q_crown, q_gate, q_hall, q_house, q_steeple, lambda: rampart("q_curtain", Q, 6., 4., 1.4)]
if __name__ == "__main__":
    ms = [m for f in ALL for m in f() if m.F]; write(ms); print("\n".join("%-14s %6d triangles" % (m.name, len(m.F)) for m in ms)); print(street.OUT, street.OUT.stat().st_size // 1024, "KB")
