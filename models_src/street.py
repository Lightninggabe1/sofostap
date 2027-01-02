#!/usr/bin/env python3
"""Minnashore's street, modelled by hand in numbers: a parked saloon, the Tonkinese van, a street lamp, three shopfronts.
    python3 models_src/street.py   -> game/models/parts/street.glb
Each thing is one mesh with one material (street.gd), so it costs one draw call. What a corner is made of travels with it:
COLOR rgb = its colour, COLOR a = 1 car paint (tinted in the game), .5 stone (gets a grain), 0 plain; UV = roughness, metal (2 + n: glows n).
Metres, Y up, -Z is the front. Shopfronts stand on the ground with their back at z = 0 and face -Z."""
import json, struct, sys
from pathlib import Path
import numpy as np
A = np.array; OUT = Path(__file__).resolve().parent.parent / "game/models/parts/street.glb"
def lin(h): c = A([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]); return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
#            colour          kind rough metal
PAINT = (A([1., 1, 1]),       1., .26, .35); GLASS = (lin("10161c"), 0., .06, .0); TRIM = (lin("15161a"), 0., .62, .0); GAP = (lin("050506"), 0., .9, .0)
TYRE = (lin("1a1a1b"), 0., .88, .0); ALLOY = (lin("8d9196"), 0., .32, .85); CHROME = (lin("b4b8bc"), 0., .16, .95); LAMP = (lin("cfd6da"), 0., .10, .2); TAIL = (lin("5a0a0c"), 0., .14, .0)
PLATE = (lin("cfcab8"), 0., .55, .0); IRON = (lin("24262b"), 0., .48, .55); STONE = (lin("8b8377"), .5, .85, .0); DARKSTONE = (lin("57524c"), .5, .88, .0); TIMBER = (lin("2c3a35"), 0., .5, .0)
BRASS = (lin("a5803f"), 0., .3, .85); SHUT = (lin("5d6165"), 0., .5, .6); DULL = (lin("2f3a33"), 0., .62, .15)
def glow(h, e): return (lin(h), 0., .4, 2. + e)
def shade(m, k): return (m[0] * k,) + m[1:]

class Mesh:
    def __init__(s, name): s.name = name; s.P, s.N, s.C, s.U, s.F, s.n = [], [], [], [], [], 0
    def tri(s, v, f, m, crease=38):
        """Adds triangles; edges flatter than `crease` degrees are shaded as one smooth surface. m: one material, or one for each triangle."""
        v, f = A(v, float), A(f, int); k = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); ar = np.linalg.norm(k, axis=1); keep = ar > 1e-9
        ms = m if isinstance(m, list) else [m] * len(f); ms = [x for x, y in zip(ms, keep) if y]; f, k = f[keep], k[keep]; u = k / np.linalg.norm(k, axis=1)[:, None]
        key = np.unique(np.round(v, 5), axis=0, return_inverse=True)[1].ravel(); at = {}
        for i, t in enumerate(f):
            for c in t: at.setdefault(key[c], []).append(i)
        lim = np.cos(np.radians(crease)); seen = {}
        for i, t in enumerate(f):
            o = []
            for c in t:
                near = [j for j in at[key[c]] if u[i] @ u[j] > lim]; n = k[near].sum(0); n /= np.linalg.norm(n) + 1e-12; q = ms[i]
                h = (key[c], tuple(np.round(n, 3)), id(q))
                if h not in seen: seen[h] = s.n; s.n += 1; s.P.append(v[c]); s.N.append(n); s.C.append(list(q[0]) + [q[1]]); s.U.append([q[2], q[3]])
                o.append(seen[h])
            s.F.append(o)
    def grid(s, g, m, flip=False, crease=38):
        """A sheet of points g[row][col]; m may be a function (row, col) -> material, None for a hole."""
        g = A(g, float); R, C = g.shape[:2]; f, ms = [], []
        for r in range(R - 1):
            for c in range(C - 1):
                q = m(r, c) if callable(m) else m
                if q is None: continue
                a, b, d, e = r * C + c, r * C + c + 1, (r + 1) * C + c, (r + 1) * C + c + 1
                f += [[a, d, b], [b, d, e]] if flip else [[a, b, d], [b, e, d]]; ms += [q, q]
        s.tri(g.reshape(-1, 3), f, ms, crease)
    def box(s, c, d, m, bev=.0, rot=None):
        """A box with its edges taken off by bev."""
        d = A(d, float) / 2; b = min(bev, d.min() * .9); pts, f = [], []
        for ax in range(3):
            for sg in (-1, 1):
                u, w = (ax + 1) % 3, (ax + 2) % 3; q = []
                for a_, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p = np.zeros(3); p[ax] = sg * d[ax]; p[u] = a_ * (d[u] - b); p[w] = b_ * (d[w] - b); q.append(p)
                i = len(pts); pts += q; f += [[i, i + 1, i + 2], [i, i + 2, i + 3]] if sg > 0 else [[i, i + 2, i + 1], [i, i + 3, i + 2]]
        if b > 0:
            P = A(pts)
            from scipy.spatial import ConvexHull
            h = ConvexHull(P); f = [list(t) if np.cross(P[t[1]] - P[t[0]], P[t[2]] - P[t[0]]) @ P[t].mean(0) > 0 else [t[0], t[2], t[1]] for t in h.simplices]
        P = A(pts) @ (np.eye(3) if rot is None else A(rot).T) + A(c); s.tri(P, f, m, 80 if b > 0 else 10)
    def slab(s, c, d, m, bev=.0):
        """A block standing on a wall: only the front, its softened edges and its sides, since nobody sees the back."""
        x, y, z = c; w, h, t = A(d) / 2; b = bev; F = [(-w + b, -h + b, -t), (w - b, -h + b, -t), (w - b, h - b, -t), (-w + b, h - b, -t)]; E = [(-w, -h, -t + b), (w, -h, -t + b), (w, h, -t + b), (-w, h, -t + b)]; B = [(-w, -h, t), (w, -h, t), (w, h, t), (-w, h, t)]
        f = [[0, 2, 1], [0, 3, 2]]
        for i in range(4):
            j = (i + 1) % 4; f += [[i, j, 4 + j], [i, 4 + j, 4 + i], [4 + i, 4 + j, 8 + j], [4 + i, 8 + j, 8 + i]] if b else [[i, j, 8 + j], [i, 8 + j, 8 + i]]
        s.tri(A(F + E + B) + A([x, y, z]), f, m, 50 if b else 10)
    def lathe(s, prof, m, at=(0, 0, 0), n=16, axis="y", crease=38):
        g = []
        for r, y in prof:
            a = np.linspace(0, 2 * np.pi, n + 1); x, z = r * np.cos(a), r * np.sin(a); yy = np.full(n + 1, y)
            g.append(np.stack([x, yy, z] if axis == "y" else [yy, z, x] if axis == "x" else [z, x, yy], 1))
        s.grid(A(g) + A(at), m, False, crease)
    def tube(s, path, rad, m, n=10):
        path = A(path, float); g = []; up = A([0, 0, 1.]); last = A([1., 0, 0]); way = path[-1] - path[0]; up = A([0, 1., 0]) if abs(way[2]) > .9 * np.linalg.norm(way) + 1e-9 else up
        for i, p in enumerate(path):
            t = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]; t /= np.linalg.norm(t); a = np.cross(up, t); a = a if np.linalg.norm(a) > .05 else last; a /= np.linalg.norm(a); last = a; b = np.cross(t, a); w = np.linspace(0, 2 * np.pi, n + 1)
            r = rad[i] if hasattr(rad, "__len__") else rad; g.append(p + r * (np.cos(w)[:, None] * a + np.sin(w)[:, None] * b))
        s.grid(g, m, False)
def smooth(x, xs, ys):  # a soft curve through points
    from scipy.interpolate import PchipInterpolator
    return PchipInterpolator(xs, ys)(x)
def rotx(a): c, s = np.cos(a), np.sin(a); return A([[1, 0, 0], [0, c, -s], [0, s, c]])
def roty(a): c, s = np.cos(a), np.sin(a); return A([[c, 0, s], [0, 1, 0], [-s, 0, c]])

def wheel(M, x, y, z, r, w, spokes=5, steel=False):
    sd = np.sign(x); o = x + sd * w / 2; i = x - sd * w / 2; g = [(r * .70, i), (r * .93, i), (r, i + sd * .03), (r, o - sd * .03), (r * .93, o), (r * .72, o - sd * .006)]
    M.lathe([(a, b) for a, b in (g if sd > 0 else g)], TYRE, (0, y, z), 26, "x") if sd < 0 else M.lathe(g[::-1], TYRE, (0, y, z), 26, "x")
    rim = [(r * .72, o - sd * .006), (r * .69, o - sd * .012), (r * .64, o - sd * .05), (.001, o - sd * .055)]
    M.lathe(rim if sd < 0 else rim[::-1], lambda a, b: ALLOY if (a == 0 if sd < 0 else a == 2) else (shade(IRON, .5)), (0, y, z), 26, "x")
    for k in range(spokes):
        a = k * 2 * np.pi / spokes + .3; R = rotx(a)
        for off in ((-.022, .022) if not steel else (0,)): M.box(A([o - sd * .024, y, z]) + R @ A([0, r * .36, off]), (.022, r * .62, .024 if not steel else .07), ALLOY if not steel else SHUT, .006, R)
    M.lathe([(r * .17, o - sd * .045), (r * .15, o - sd * .008), (.001, o - sd * .006)] if sd < 0 else [(.001, o - sd * .006), (r * .15, o - sd * .008), (r * .17, o - sd * .045)], CHROME, (0, y, z), 12, "x")

def hull(M, zs, sec, arches, R, sill, colour):
    """The body shell: a rib at each z (sec(z) -> half outline, sill to middle of the top), joined up and mirrored, with round holes for the wheels."""
    zs = sorted(set(np.round(list(zs) + [c + R * np.cos(a) for c in arches for a in np.linspace(0, np.pi, 11)], 4))); ribs = []
    for z in zs:
        p = A(sec(z), float); cut = 0
        for c in arches:
            if abs(z - c) < R: cut = max(cut, .33 + np.sqrt(R * R - (z - c) ** 2))
        for i in range(len(p)): p[i, 1] = max(p[i, 1], cut + .0015 * i)
        ribs.append(np.c_[p[:, 0], p[:, 1], np.full(len(p), z)])
    g = A(ribs)
    for sd in (1, -1): M.grid(g * [sd, 1, 1], lambda r, c: colour(r, c, zs), sd < 0, 32)
    for end, fl in ((g[0], 0), (g[-1], 1)):  # nose and tail
        full = np.r_[end, (end * [-1, 1, 1])[::-1]]; mid = full.mean(0); n = len(full)
        M.tri(np.r_[full, [mid]], [[i, (i + 1) % n, n] if fl else [i, n, (i + 1) % n] for i in range(n)], colour(0 if not fl else len(zs) - 2, 3, zs), 20)
    for c in arches:
        a = np.linspace(-.1, np.pi + .1, 13)
        for sd in (1, -1):
            w = A(sec(c))[2, 0]; rim = np.stack([np.full(13, w - .004), .33 + R * np.sin(a), c + R * np.cos(a)], 1); ins = rim * [0, 1, 1] + [.50, 0, 0]; lip = rim + np.stack([np.full(13, .010), .022 * np.sin(a), .022 * np.cos(a)], 1)
            M.grid(A([ins, rim]) * [sd, 1, 1], GAP, sd > 0); M.grid(A([rim + [.008, 0, 0], lip]) * [sd, 1, 1], TRIM, sd > 0)
            M.box((sd * .48, .42, c), (.02, .60, R * 2), GAP)
    return lambda z: A(sec(z), float)
def patch(M, a, b, c, d, us, vs, m, bulge=(0, 0, 0), flip=False, lift=0.0):
    """A curved pane between corners a b (bottom) and c d (top), cut at us / vs; m(u, v) picks what each piece is made of."""
    a, b, c, d = map(lambda q: A(q, float), (a, b, c, d)); g = []
    for v in vs: g.append([(a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v + A(bulge) * (4 * u * (1 - u)) * (4 * v * (1 - v)) ** .5 for u in us])
    M.grid(g, lambda r, k: m((us[k] + us[k + 1]) / 2, (vs[r] + vs[r + 1]) / 2), flip, 30)
def seam(M, sec, z, i0, i1, sd, w=.007, m=GAP, off=.003):  # a door gap drawn up the side
    p = A(sec(z))[i0:i1 + 1]; L = np.c_[p + [off, 0], np.full(len(p), z - w / 2)]; r = np.c_[p + [off, 0], np.full(len(p), z + w / 2)]; M.grid(A([L, r]) * [sd, 1, 1], m, sd < 0)

def saloon():
    M = Mesh("saloon"); Zs = np.r_[-2.2, -2.19, -2.15, -2.06, np.linspace(-1.95, 2.0, 22), 2.08, 2.15, 2.18]
    def sec(z):
        w = .915 - .17 * max(0, abs(z + .02) / 2.2 - .62) ** 1.5 * 3.0 - (.05 if abs(z) > 2.18 else .018 if abs(z) > 2.14 else 0)
        top = float(smooth(z, [-2.2, -2.12, -1.9, -1.0, .2, 1.35, 2.0, 2.12, 2.18], [.60, .69, .745, .865, .905, .945, .935, .90, .80])); lo = float(smooth(z, [-2.2, -1.9, -1.4, 1.5, 2.0, 2.18], [.30, .22, .19, .20, .25, .34])); h = top - lo
        return [(w - .07, lo), (w - .020, lo + .10 * h), (w - .004, lo + .30 * h), (w, lo + .52 * h), (w - .010, lo + .66 * h), (w - .004, lo + .70 * h), (w - .030, lo + .86 * h), (w - .062, top - .020), (w - .11, top), (w * .55, top + .022), (w * .30, top + .030), (0, top + .032)]
    s = hull(M, Zs, sec, (-1.36, 1.34), .375, .19, lambda r, c, z: TRIM if c == 0 else PAINT)
    belt = lambda z: float(A(sec(z))[8, 1]) - .004
    ab, at, ct, cb = (.775, belt(-.98), -.98), (.575, 1.375, -.20), (.565, 1.36, .78), (.745, belt(1.46), 1.46); mx = lambda p: (-p[0], p[1], p[2])
    N = lambda *a: A(sorted(a)); E = np.linspace(0, 1, 9)
    patch(M, mx(ab), ab, mx(at), at, N(0, .045, .2, .35, .5, .65, .8, .955, 1), N(0, .05, .3, .55, .8, .93, 1), lambda u, v: PAINT if u < .045 or u > .955 or v > .93 else TRIM if v < .05 else GLASS, (0, .03, -.13), True)  # windscreen
    patch(M, mx(at), at, mx(ct), ct, E, np.linspace(0, 1, 7), PAINT if 0 else (lambda u, v: PAINT), (0, .055, 0), True)
    patch(M, mx(ct), ct, mx(cb), cb, N(0, .07, .2, .35, .5, .65, .8, .93, 1), N(0, .08, .3, .55, .8, .92, 1), lambda u, v: PAINT if u < .07 or u > .93 or v < .08 or v > .92 else GLASS, (0, .03, .11), True)
    side = lambda u, v: PAINT if v > .93 else TRIM if v < .05 or .485 < u < .525 else PAINT if u < .055 - .0 * v or u > .875 else TRIM if u > .80 and u < .815 else GLASS
    for sd in (1, -1):
        q = lambda p: (p[0] * sd, p[1], p[2]); patch(M, q(ab), q(cb), q(at), q(ct), N(0, .055, .2, .35, .485, .525, .66, .80, .815, .875, 1), N(0, .05, .3, .55, .8, .93, 1), side, (.055 * sd, 0, 0), sd > 0)
        M.tube([q(ab), q(A(ab) * .5 + A(at) * .5), q(at), q(A(at) * .5 + A(ct) * .5), q(ct), q(A(ct) * .5 + A(cb) * .5), q(cb)], .020, PAINT, 8)
        for z in (-.86, .22, 1.02): seam(M, sec, z, 1, 7, sd)
        seam(M, sec, -.9, 7, 11, sd, .009)
        for z in (.06, .86): M.box((sd * (sec(z)[6][0] + .016), .735, z), (.022, .026, .17), PAINT, .008)
        M.box((sd * .965, .965, -.66), (.20, .125, .10), PAINT, .035); M.box((sd * .965, .965, -.607), (.16, .09, .012), CHROME, .004); M.box((sd * .86, .925, -.66), (.12, .03, .05), TRIM, .01)
        M.box((sd * .640, .590, -2.120), (.34, .095, .11), LAMP, .03, roty(sd * -.30)); M.box((sd * .640, .645, -2.125), (.35, .014, .11), TRIM, .004, roty(sd * -.30)); M.box((sd * .62, .34, -2.145), (.24, .09, .10), TRIM, .02, roty(sd * -.2))
        M.box((sd * .66, .735, 2.115), (.36, .125, .12), TAIL, .03, roty(sd * .26)); M.box((sd * .66, .735, 2.155), (.30, .022, .08), LAMP, .006, roty(sd * .26))
        M.box((sd * .50, .265, 2.16), (.13, .05, .09), CHROME, .02); M.box((sd * .905, .245, 0), (.03, .07, 1.85), TRIM, .012)
        for z in (-1.36, 1.34): wheel(M, sd * .80, .33, z, .33, .205)
        M.box((sd * .27, belt(-.98) + .022, -.965), (.50, .014, .018), TRIM, .004, roty(sd * .08))
    M.box((0, .535, -2.185), (.86, .135, .05), GAP, .02)
    for i in range(4): M.box((0, .487 + i * .032, -2.208), (.80, .009, .02), CHROME, .003)
    M.box((0, .30, -2.175), (1.05, .12, .06), TRIM, .02); M.box((0, .385, -2.205), (.50, .105, .014), PLATE, .004); M.box((0, .30, 2.14), (1.30, .13, .08), TRIM, .03); M.box((0, .55, 2.185), (.50, .105, .014), PLATE, .004); M.box((0, .845, 2.16), (.62, .016, .03), CHROME, .004)
    M.box((0, .22, 0), (1.5, .06, 3.9), GAP); return M

def van():
    M = Mesh("van"); Zs = np.r_[-2.62, -2.60, -2.52, -2.4, -2.2, -2.02, -1.95, np.linspace(-1.9, -1.2, 8), np.linspace(-1.0, 2.3, 12), 2.45, 2.53, 2.56]
    def sec(z):
        w = 1.00 - .22 * max(0, (-z - 1.5) / 1.1) ** 2.2 - (.03 if z > 2.54 or z < -2.61 else 0)
        top = float(smooth(z, [-2.62, -2.5, -1.95, -1.84, -1.30, -1.1, -.6, 2.4, 2.56], [.86, .98, 1.17, 1.27, 2.08, 2.22, 2.30, 2.30, 2.24])); lo = float(smooth(z, [-2.62, -2.3, -1.9, 2.0, 2.56], [.40, .30, .27, .28, .36])); tall = max(0, top - 1.2); m_ = min(top, 1.2)
        return [(w - .06, lo), (w - .008, lo + .07), (w, lo + .25), (w, m_ * .62), (w - .006, m_ - .13 if top < 1.3 else 1.07), (w - .03, min(top - .05, 1.22)), (w - .03 - .05 * tall, top - .12 - .30 * min(tall, .3)), (w - .07 - .05 * tall, top - .07), (w - .17 - .05 * tall, top - .008), (w * .45, top + .012), (w * .2, top + .018), (0, top + .02)]
    def col(r, c, z):
        zz = (z[r] + z[r + 1]) / 2; return TRIM if c == 0 else GLASS if c >= 8 and -1.86 < zz < -1.28 else DULL
    hull(M, Zs, sec, (-1.72, 1.55), .41, .27, col); P = lambda z, y, sd, off=.004: (sd * (np.interp(y, A(sec(z))[:, 1], A(sec(z))[:, 0]) + off), y, z)
    def decal(z0, z1, y0, y1, m, sd, off=.004, nz=5, ny=4, slope=0.):
        zs, ys = np.linspace(z0, z1, nz), np.linspace(y0, y1, ny); M.grid([[P(z + slope * (y - y0), y, sd, off) for z in zs] for y in ys], m, sd > 0)
    band = glow("3fe38f", .55)
    for sd in (1, -1):
        decal(-1.62, -.72, 1.24, 1.90, TRIM, sd, .003, 7, 5, .45); decal(-1.56, -.77, 1.28, 1.84, GLASS, sd, .006, 7, 5, .45); decal(-.60, 2.42, .86, .93, band, sd, .004, 9, 2); decal(-.60, 2.42, .80, .825, shade(PLATE, .6), sd, .004, 9, 2)
        for z in (-1.55, -.66, .62): decal(z - .006, z + .006, .42, 2.0 if z > -1 else 1.2, GAP, sd, .005, 2, 9)
        for y in (1.20, 1.98): decal(-.60, 2.3, y, y + .03, shade(DULL, .55), sd, .012, 9, 2)
        M.box((sd * 1.012, 1.02, -.80), (.03, .035, .17), TRIM, .01); M.box((sd * 1.012, 1.02, .52), (.03, .035, .17), TRIM, .01); M.box((sd * 1.13, 1.42, -1.56), (.15, .33, .12), TRIM, .03); M.box((sd * 1.02, 1.30, -1.56), (.16, .03, .04), TRIM, .01)
        M.box((sd * .70, .80, -2.53), (.34, .20, .14), glow("ffe9c4", 2.2), .04, roty(sd * -.30)); M.box((sd * .70, .80, -2.475), (.41, .27, .14), TRIM, .04, roty(sd * -.30)); M.box((sd * .90, 1.15, 2.545), (.12, .46, .05), glow("7a0f10", .5), .015); M.box((sd * 1.0, .40, -.1), (.03, .10, 2.3), TRIM, .012)
        for z in (-1.72, 1.55): wheel(M, sd * .86, .36, z, .36, .24, 8, True)
    M.box((0, .84, -2.60), (.96, .22, .06), GAP, .02)
    for i in range(5): M.box((0, .765 + i * .037, -2.632), (.92, .014, .02), TRIM, .004)
    M.box((0, .50, -2.58), (1.72, .26, .20), TRIM, .06); M.box((0, .53, -2.69), (.50, .11, .014), PLATE, .004); M.box((0, .42, 2.56), (1.86, .18, .16), TRIM, .04); M.box((0, 1.3, 2.566), (.014, 1.6, .012), GAP); M.box((0, .68, 2.575), (.50, .11, .014), PLATE, .004)
    for sd in (1, -1): M.box((sd * .44, 1.72, 2.566), (.62, .46, .012), GLASS, .004); M.box((sd * .10, 1.12, 2.59), (.03, .34, .035), TRIM, .01)
    M.box((0, 2.36, -.95), (1.30, .09, .20), TRIM, .03)
    for sd in (1, -1): M.box((sd * .42, 2.375, -.95), (.40, .085, .205), glow("3fe38f", 2.4), .03)
    for z in (.2, 1.0, 1.8): M.box((0, 2.35, z), (1.72, .04, .05), IRON, .01)
    M.box((0, .28, 0), (1.6, .06, 4.6), GAP); return M

def lamp():
    M = Mesh("lamp"); M.lathe([(.001, .0), (.19, .0), (.19, .035), (.165, .055), (.125, .07), (.118, .62), (.100, .68), (.082, .74)][::-1], IRON, n=14)
    M.lathe([(.082, .74), (.074, 2.4), (.060, 4.3), (.052, 4.62)][::-1], IRON, n=12); M.lathe([(.088, 1.0), (.092, 1.02), (.092, 1.06), (.088, 1.08)][::-1], SHUT, n=14)
    a = np.linspace(0, np.pi / 2, 9); M.tube(np.r_[[[0, 4.55, 0]], np.stack([0 * a, 4.62 + .60 * np.sin(a), -.62 * (1 - np.cos(a))], 1), [[0, 5.235, -.95]]], np.linspace(.052, .034, 11), IRON)
    M.box((0, 5.245, -1.14), (.25, .075, .58), IRON, .03); M.box((0, 5.292, -1.06), (.17, .03, .30), IRON, .012)
    for i in range(5): M.box((0, 5.31, -.95 - i * .055), (.15, .03, .010), IRON, .003)
    M.box((0, 5.205, -1.18), (.19, .012, .42), glow("ffcf96", 5.0), .004); M.box((0, .36, .116), (.11, .30, .014), SHUT, .004)
    for x in (-.14, .14):
        for z in (-.14, .14): M.box((x * .85, .045, z * .85), (.03, .03, .03), SHUT, .006)
    return M

W, H = 5.9, 4.2  # every shopfront is this wide and high, so they stand in a row
def frame(M, name_board=TIMBER):  # pilasters, plinth, the board where a name goes, and the cornice over it
    for sd in (1, -1):
        x = sd * (W / 2 - .24); M.slab((x, .28, -.14), (.50, .56, .32), DARKSTONE, .02); M.slab((x, 1.82, -.11), (.40, 2.56, .22), STONE, .018); M.slab((x, 1.80, -.226), (.24, 2.20, .03), shade(STONE, .86), .01); M.slab((x, 3.16, -.14), (.50, .16, .30), STONE, .03); M.slab((x, 3.56, -.17), (.34, .62, .30), STONE, .04)
    M.slab((0, 3.56, -.12), (W - .80, .62, .18), name_board, .012); M.slab((0, 3.56, -.214), (W - 1.0, .46, .012), shade(name_board, .7), .004)
    for y, d, h in ((3.93, .34, .09), (4.02, .44, .09), (4.12, .52, .11)): M.slab((0, y, -d / 2), (W, h, d), STONE, .025)
    for i in range(23): M.slab((-W / 2 + .2 + i * .25, 3.87, -.25), (.10, .07, .10), STONE, .01)
def pane(M, x, y, w, h, cols, rows, lit, z=-.05, goods=0, seed=1):  # a window with its bars, and a dim lit room behind it
    r = np.random.default_rng(seed); g = [[(x - w / 2 + w * i / 8, y - h / 2 + h * j / 6, z + .01) for i in range(9)] for j in range(7)]
    M.grid(g, lambda j, i: glow(lit, (.16 + .62 * (j / 5) ** 1.5) * (1 - .45 * abs(i - 3.5) / 3.5)), True)
    for k in range(goods):
        gw, gh = r.uniform(.16, .40), r.uniform(.30, .92); gx = x - w / 2 + .2 + (w - .4) * (k + .5) / goods; lv = y - h / 2; M.slab((gx, lv + gh / 2, z - .012), (gw, gh, .03), shade(GAP, 2.), .01)
        if k % 2: M.slab((gx, lv + gh + .07, z - .012), (gw * .5, .13, .03), shade(GAP, 2.), .03)
    if goods: M.slab((x, y + h * .10, z - .012), (w, .025, .03), shade(GAP, 2.))
    for i in range(cols + 1): M.slab((x - w / 2 + w * i / cols, y, z - .04), (.055 if i in (0, cols) else .032, h + .05, .08), TIMBER, .01)
    for j in range(rows + 1): M.slab((x, y - h / 2 + h * j / rows, z - .04), (w + .05, .055 if j in (0, rows) else .032, .075), TIMBER, .01)
def door(M, x, w, lit, z=.02):
    M.slab((x, .05, -.10), (w + .1, .10, .42), DARKSTONE, .015); M.slab((x, 1.20, z - .03), (w, 2.2, .06), TIMBER, .01)
    for y, h in ((.55, .62), ): M.slab((x, y, z - .065), (w - .28, h, .02), shade(TIMBER, .75), .008)
    M.grid([[(x - w / 2 + .15, 1.0, z - .063), (x + w / 2 - .15, 1.0, z - .063)], [(x - w / 2 + .15, 2.12, z - .063), (x + w / 2 - .15, 2.12, z - .063)]], glow(lit, .45), True)
    M.tube([(x + w / 2 - .09, 1.0, z - .10), (x + w / 2 - .088, 1.12, z - .115), (x + w / 2 - .09, 1.3, z - .10)], .013, BRASS, 6); M.slab((x, .30, z - .064), (w - .12, .16, .012), BRASS, .003)
    for sd in (1, -1): M.slab((x + sd * (w / 2 + .05), 1.45, -.06), (.10, 2.9, .14), TIMBER, .015)
def shop_window():
    M = Mesh("shop_window"); frame(M); M.slab((-.62, .33, -.10), (3.72, .66, .16), TIMBER, .015)
    for i in range(3): M.slab((-1.86 + i * 1.24, .35, -.19), (1.05, .40, .02), shade(TIMBER, .75), .008)
    M.slab((-.62, .69, -.13), (3.80, .07, .26), STONE, .015); pane(M, -.62, 1.84, 3.66, 2.16, 3, 1, "ffc98a", goods=7, seed=3); pane(M, -.62, 3.07, 3.66, .26, 6, 1, "ffc98a"); door(M, 1.86, .98, "ffc98a"); pane(M, 1.86, 2.78, 1.0, .74, 1, 1, "ffc98a"); return M
def shop_shut():
    M = Mesh("shop_shut"); frame(M, (lin("3b2523"), 0., .55, .0)); n = 30; g = []
    for i in range(n + 1): y = .12 + 2.72 * i / n; g += [[(-2.42, y, -.045), (1.28, y, -.045)], [(-2.42, y + .055, -.075), (1.28, y + .055, -.075)]]
    M.grid(g, lambda r, c: shade(SHUT, .80 + .20 * ((r * 7) % 5) / 4), True, 15); M.slab((-.57, .075, -.07), (3.74, .11, .09), IRON, .015); M.slab((-.57, 3.03, -.13), (3.80, .36, .26), IRON, .03); M.slab((-.57, .25, -.10), (.30, .05, .04), BRASS, .01)
    for x in (-2.46, 1.32): M.slab((x, 1.5, -.07), (.08, 2.95, .12), IRON, .01)
    door(M, 1.90, .92, "6f7f9c"); pane(M, 1.90, 2.78, .94, .74, 1, 1, "6f7f9c"); return M
def townhouse():
    M = Mesh("townhouse"); M.slab((0, 2.0, .03), (W, 4.0, .04), DARKSTONE); M.slab((0, .40, -.07), (W, .80, .16), DARKSTONE, .02)
    for j in range(9):  # big cut blocks, one course over another
        y = .98 + j * .355; L = 5; off = .5 * (j % 2)
        for i in range(-1, L + 1):
            x0, x1 = -W / 2 + (i + off) * W / L, -W / 2 + (i + 1 + off) * W / L; x0, x1 = max(x0, -W / 2), min(x1, W / 2)
            holes = [(-2.35, -.85, .95, 2.95), (.95, 2.45, .95, 2.95), (-.62, .62, 0, 2.95)]
            for a_, b_, lo, hi in holes:
                if lo < y < hi:
                    if x0 >= a_ and x1 <= b_: x1 = x0
                    elif x0 < a_ < x1: x1 = a_
                    elif x0 < b_ < x1: x0 = b_
            if x1 - x0 > .05: M.slab(((x0 + x1) / 2, y, -.05), (x1 - x0 - .012, .343, .14), shade(STONE, .86 + .14 * ((i * 3 + j * 5) % 4) / 3), .016)
    for x, lit in ((-1.6, "ffb870"), (1.7, "53627e")):
        pane(M, x, 1.95, 1.34, 1.86, 2, 2, lit, -.02); M.slab((x, .98, -.17), (1.72, .09, .26), STONE, .02); M.slab((x, 2.98, -.14), (1.66, .16, .16), STONE, .03)
        for sd in (1, -1): M.slab((x + sd * .47, 1.95, -.035), (.28, 1.78, .012), (lin("3a2b2b"), 0., .95, .0), .004)
    door(M, 0, 1.02, "ffb870"); M.slab((0, .06, -.30), (1.7, .12, .50), DARKSTONE, .02)
    a = np.linspace(0, np.pi, 11)
    M.grid([np.stack([.0 * a, 2.42 + 0 * a, 0 * a - .05], 1), np.stack([.50 * np.cos(a), 2.42 + .46 * np.sin(a), 0 * a - .05], 1)], glow("ffb870", .5), False)
    for i in range(7): t = (i + .5) * np.pi / 7; M.box((.62 * np.cos(t), 2.42 + .58 * np.sin(t), -.12), (.20, .27, .16), STONE, .02, A([[np.sin(t), np.cos(t), 0], [-np.cos(t), np.sin(t), 0], [0, 0, 1]]))
    for y, d, h in ((4.02, .24, .09), (4.12, .34, .11)): M.slab((0, y, -d / 2), (W, h, d), STONE, .025)
    M.lathe([(.001, 2.50), (.05, 2.50), (.075, 2.56), (.085, 2.78), (.05, 2.84), (.001, 2.88)][::-1], lambda r, c: glow("ffc98a", 3.) if r in (2, ) else IRON, (-.84, 0, -.24), 8); M.slab((-.84, 2.70, -.14), (.03, .03, .16), IRON, .005); return M

def write(meshes):
    blob, views, acc, ms, nodes = b"", [], [], [], []
    def put(a, typ, comp, mm=False):
        nonlocal blob; a = np.ascontiguousarray(a); views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes}); blob += a.tobytes(); blob += b"\0" * (-len(blob) % 4)
        d = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a) if a.ndim > 1 else a.size, "type": typ}
        if mm: d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
        acc.append(d); return len(acc) - 1
    for m in meshes:
        f = lambda x: A(x, "<f4"); F = A(m.F, "<u4")[:, [0, 1, 2]]
        ms.append({"name": m.name, "primitives": [{"attributes": {"POSITION": put(f(m.P), "VEC3", 5126, True), "NORMAL": put(f(m.N), "VEC3", 5126), "COLOR_0": put(f(m.C), "VEC4", 5126), "TEXCOORD_0": put(f(m.U), "VEC2", 5126)}, "indices": put(F.ravel(), "SCALAR", 5125), "material": 0}]}); nodes.append({"name": m.name, "mesh": len(ms) - 1}); print("  %-12s %5d triangles" % (m.name, len(F)))
    j = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": ms, "materials": [{"name": "street"}], "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode(); j += b" " * (-len(j) % 4)
    OUT.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(blob)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
if __name__ == "__main__": write([saloon(), van(), lamp(), shop_window(), shop_shut(), townhouse()])
