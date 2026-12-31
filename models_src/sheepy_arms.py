#!/usr/bin/env python3
"""Builds Sheepy's four weapons: Silverwake, Eventide, Duskhammer and Nightpiercer.
    python3 models_src/sheepy_arms.py    -> game/models/parts/sheepy_arms.glb
Shapes are written as (f, u): f forward along the weapon, u up; x is to the side. The paw is at the origin, for a toy 1 tall.
What arsenal.gd's shader needs rides on each corner: colour, how worn (outside edges) or grimy (inside corners) it is
in the colour's alpha, how much of a metal it is in UV.x and how much it glows in UV.y."""
import json, pathlib, struct
import numpy as np
from scipy.spatial import cKDTree
OUT = pathlib.Path(__file__).resolve().parent.parent / "game/models/parts/sheepy_arms.glb"
A = np.array
# colour (linear), metal
MAT = {"gun": ((.150, .180, .270), .85), "steel": ((.46, .51, .60), 1.), "edge": ((.80, .87, 1.0), 1.), "shell": ((.74, .73, .75), .25), "gold": ((.80, .54, .22), 1.),
       "hide": ((.050, .040, .050), 0.), "void": ((.008, .009, .014), .3), "light": ((.55, .74, 1.), 0.)}

def smooth(p, n):
    """A soft curve through the points, n of them, evenly spread."""
    p = A(p, float); q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); o = []
    for i in range(1, len(q) - 2):
        t = np.linspace(0, 1, 24, endpoint=i == len(q) - 3)[:, None]; a, b, c, d = q[i - 1:i + 3]
        o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    o = np.vstack(o); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(o, axis=0), axis=1))]; w = np.linspace(0, s[-1], n)
    return np.stack([np.interp(w, s, o[:, k]) for k in range(o.shape[1])], 1)

def ears(p):
    """Triangles filling a simple outline."""
    p = A(p); area = np.sum(p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1]); ix = list(range(len(p))) if area > 0 else list(range(len(p)))[::-1]; out = []
    cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(ix) > 3:
        best = None
        for k in range(len(ix)):
            a, b, c = ix[k - 1], ix[k], ix[(k + 1) % len(ix)]
            if cr(p[a], p[b], p[c]) <= 1e-12: continue
            r = p[[i for i in ix if i not in (a, b, c)]]
            if len(r) and np.any((((p[b] - p[a])[0] * (r[:, 1] - p[a][1]) - (p[b] - p[a])[1] * (r[:, 0] - p[a][0])) >= 0) & (((p[c] - p[b])[0] * (r[:, 1] - p[b][1]) - (p[c] - p[b])[1] * (r[:, 0] - p[b][0])) >= 0) & (((p[a] - p[c])[0] * (r[:, 1] - p[c][1]) - (p[a] - p[c])[1] * (r[:, 0] - p[c][0])) >= 0)): continue
            d = np.linalg.norm(p[a] - p[c])
            if best is None or d < best[0]: best = (d, k, (a, b, c))
        if best is None:  # two edges touch: take the shortest corner and carry on
            k = min(range(len(ix)), key=lambda k: np.linalg.norm(p[ix[k - 1]] - p[ix[(k + 1) % len(ix)]])); best = (0, k, (ix[k - 1], ix[k], ix[(k + 1) % len(ix)]))
        out.append(best[2]); ix.pop(best[1])
    out.append(tuple(ix)); return A(out)

class Piece:
    def __init__(s): s.v, s.c, s.m, s.sm = [], [], [], []
    def tris(s, v, f, mat, glow=0., crease=38):
        v, f = A(v, float), A(f, int); t = v[f]; n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); L = np.linalg.norm(n, axis=1); ok = L > 1e-12; f, t, n, L = f[ok], t[ok], n[ok], L[ok]
        if not len(f): return
        u = n / L[:, None]; key = np.unique(np.round(v, 6), axis=0, return_inverse=True)[1].ravel(); at = {}
        for i, r in enumerate(f):
            for k in r: at.setdefault(key[k], []).append(i)
        nn = np.zeros((len(f), 3, 3)); cc = np.cos(np.radians(crease))
        for i, r in enumerate(f):
            for j, k in enumerate(r):
                g = A(at[key[k]]); g = g[u[g] @ u[i] >= cc]; w = n[g].sum(0); nn[i, j] = w / max(np.linalg.norm(w), 1e-12)
        col, met = MAT[mat]
        s.v.append(t.reshape(-1, 3)); s.sm.append(nn.reshape(-1, 3)); s.c.append(np.tile(col, (len(f) * 3, 1))); s.m.append(np.tile((met, glow), (len(f) * 3, 1)))
    def closed(s, v, f, mat, glow=0., crease=38):
        v, f = A(v, float), A(f, int); t = v[f]
        if np.einsum("ij,ij->i", t[:, 0], np.cross(t[:, 1], t[:, 2])).sum() < 0: f = f[:, ::-1]
        s.tris(v, f, mat, glow, crease)
    # a flat piece cut to an outline, its edges bevelled
    def plate(s, pts, thick, mat, bevel=.005, x=0., glow=0., round_=0, both=False, lean=0.):
        p = A(pts, float)
        if round_: p = smooth(np.vstack([p, p[:1]]), round_ + 1)[:-1]
        if np.sum(p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1]) < 0: p = p[::-1]
        a, b = p - np.roll(p, 1, 0), np.roll(p, -1, 0) - p; a /= np.linalg.norm(a, axis=1)[:, None] + 1e-12; b /= np.linalg.norm(b, axis=1)[:, None] + 1e-12
        na, nb = np.stack([-a[:, 1], a[:, 0]], 1), np.stack([-b[:, 1], b[:, 0]], 1); into = (na + nb) / np.maximum(1 + (na * nb).sum(1), .45)[:, None]
        nx = np.roll(p, -1, 0) - p; room = np.full(len(p), 9.)  # how far it is to the other side, so that points stay sharp
        for i in range(len(p)):
            den = into[i, 0] * nx[:, 1] - into[i, 1] * nx[:, 0]; den[abs(den) < 1e-9] = 1e-9; w = p - p[i]
            t, k = (w[:, 0] * nx[:, 1] - w[:, 1] * nx[:, 0]) / den, (w[:, 0] * into[i, 1] - w[:, 1] * into[i, 0]) / den; hit = (t > 1e-6) & (k >= -.01) & (k <= 1.01); hit[[i, i - 1]] = False
            if hit.any(): room[i] = t[hit].min()
        q = p + into * np.minimum(bevel, room * .36)[:, None]
        n, h = len(p), thick / 2; e = ears(q)
        for xx in ([x, -x] if both else [x]):
            ring = lambda r, dx: np.stack([xx + dx + lean * np.sign(xx) * (r[:, 1] - p[:, 1].mean()), r[:, 1], -r[:, 0]], 1)
            v = np.vstack([ring(q, -h), ring(p, -h + min(bevel, h * .8)), ring(p, h - min(bevel, h * .8)), ring(q, h)]); f = []
            for r in range(3):
                for i in range(n): j = (i + 1) % n; f += [(r * n + i, r * n + j, r * n + n + i), (r * n + j, r * n + n + j, r * n + n + i)]
            f += [tuple(t[::-1]) for t in e] + [tuple(t + 3 * n) for t in e]
            s.closed(v, f, mat, glow)
    # a round bar along a path of (x, f, u); r a number or one per point; squash flattens it sideways
    def tube(s, path, r, mat, segs=8, glow=0., squash=1., mirror=False):
        p = A(path, float); p = np.stack([p[:, 0], p[:, 2], -p[:, 1]], 1); n = len(p); r = np.broadcast_to(r, n)
        t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; ref = A([1., 0, 0]) if abs(t[:, 0]).max() < .8 else A([0, 1., 0])
        for m in ([1, -1] if mirror else [1]):
            v = []
            for i in range(n):
                a = ref - t[i] * (ref @ t[i]); a /= np.linalg.norm(a); b = np.cross(t[i], a)
                v += [p[i] + r[i] * (np.cos(w) * a * squash + np.sin(w) * b) for w in np.arange(segs) * 2 * np.pi / segs]
            v = A(v + [p[0], p[-1]]) * [m, 1, 1]; f = []
            for i in range(n - 1):
                for k in range(segs): j = (k + 1) % segs; f += [(i * segs + k, i * segs + j, i * segs + segs + k), (i * segs + j, i * segs + segs + j, i * segs + segs + k)]
            for k in range(segs): j = (k + 1) % segs; f += [(n * segs, j, k), (n * segs + 1, (n - 1) * segs + k, (n - 1) * segs + j)]
            s.closed(v, f, mat, glow, 50)
    # turned on a lathe: (f, radius) pairs round a line at (x, u); axis "x" turns it sideways round (f0, u)
    def lathe(s, prof, mat, x=0., u=0., segs=18, glow=0., axis="f", f0=0., squash=1., crease=38):
        p = A(prof, float); n = len(p); w = np.arange(segs) * 2 * np.pi / segs; v = []
        for a, r in p: v += [((x + r * np.cos(k) * squash, u + r * np.sin(k), -a) if axis == "f" else (x + a, u + r * np.sin(k), -f0 - r * np.cos(k))) for k in w]
        f = []
        for i in range(n - 1):
            for k in range(segs): j = (k + 1) % segs; f += [(i * segs + k, i * segs + j, i * segs + segs + k), (i * segs + j, i * segs + segs + j, i * segs + segs + k)]
        v = A(v); g = A(f); t = v[g].mean(1) if len(g) else 0
        s.closed(v, g, mat, glow, crease)
    # a real blade: from the back curve to the cutting edge, hollow-ground, with a groove of light down it
    def blade(s, back, edge, thick, n, bands, taper=.35):
        B, E = smooth(back, n), smooth(edge, n); T = np.linspace(thick, thick * taper, n) / 2; T[-3:] *= [.8, .5, .02]
        for (a, ha, b, hb, mat, glow, s0, s1) in bands:
            i0, i1 = int(s0 * (n - 1)), int(np.ceil(s1 * (n - 1))); v, f = [], []
            for i in range(i0, i1 + 1):
                for w, h in ((a, ha), (b, hb)):
                    q = B[i] + (E[i] - B[i]) * w; v.append((T[i] * h, q[1], -q[0]))
            v = A(v)
            for i in range(i1 - i0): k = 2 * i; f += [(k, k + 1, k + 2), (k + 1, k + 3, k + 2)]
            f = A(f); t = v[f]; flip = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])[:, 0].sum() < 0; f = f[:, ::-1] if flip else f
            s.tris(v, f, mat, glow, 30); s.tris(v * [-1, 1, 1], f[:, ::-1], mat, glow, 30)
    def scroll(s, f, u, r, turns, start, x, mat="gold", thick=.0035, tail=None):
        """A curl of gold laid on both sides."""
        w = np.linspace(0, 1, int(14 * turns) + 6); a = start + w * turns * 2 * np.pi; q = r * (1 - .86 * w); p = np.stack([np.full_like(w, x), f + q * np.cos(a), u + q * np.sin(a)], 1)
        if tail is not None: p = np.vstack([smooth(A([[x, *tail], [x, (tail[0] + p[0, 1]) / 2, (tail[1] + p[0, 2]) / 2 + r * .3], p[0]]), 8)[:-1], p])
        s.tube(p, np.linspace(thick, thick * .45, len(p)), mat, 6, mirror=True)
    def done(s):
        v, n, c, m = map(np.vstack, (s.v, s.sm, s.c, s.m)); t = v.reshape(-1, 3, 3); fn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); ar = np.linalg.norm(fn, axis=1)
        rng = np.random.default_rng(1); k = rng.choice(len(t), 60000, p=ar / ar.sum()); b = rng.dirichlet((1, 1, 1), 60000); P = (t[k] * b[..., None]).sum(1); tr = cKDTree(P); R = .02
        d, j = tr.query(v + n * 1e-4, 48, distance_upper_bound=R); ok = np.isfinite(d); j[~ok] = 0; w = np.where(ok, 1 - d / R, 0)
        cur = (np.einsum("ijk,ik->ij", P[j] - v[:, None], n) * w).sum(1) / np.maximum(w.sum(1), 1e-6) / R  # <0 on outside edges, >0 in corners
        return v, n, np.c_[c, np.clip(.5 - cur * 1.7, 0, 1)], m

def grip(p, f0, f1, r, wraps, mat="hide", trim="gold", squash=.78):
    w = np.linspace(0, 1, 14); p.lathe([(f0, 0)] + [(f0 + (f1 - f0) * k, r * (1 + .10 * np.sin(k * np.pi * 2.2))) for k in w] + [(f1, 0)], mat, segs=14, squash=squash)
    for sg in (1, -1):
        a = np.linspace(0, wraps * 2 * np.pi, wraps * 12); f = np.linspace(f0 + .015, f1 - .015, len(a)); p.tube(np.stack([np.cos(a) * r * 1.05 * squash, f, sg * np.sin(a) * r * 1.05], 1), r * .15, mat, 5)
    for f in (f0, f1): p.lathe([(f - .010, r * .9), (f - .007, r * 1.28), (f, r * 1.36), (f + .007, r * 1.28), (f + .010, r * .9)], trim, segs=16, squash=.86)

def moon(cf, cu, R, r, shift, n=30, spread=2.35, face=0.):
    """A crescent, horns towards `face`."""
    a = np.linspace(-spread, spread, n) + np.pi + face; out = np.stack([cf + R * np.cos(a), cu + R * np.sin(a)], 1); c = A([cf, cu]) + shift * A([np.cos(face), np.sin(face)])
    b = np.linspace(spread * .93, -spread * .93, n) + np.pi + face; inn = np.stack([c[0] + r * np.cos(b), c[1] + r * np.sin(b)], 1); return np.vstack([out, inn])

P = {}
# ================ EVENTIDE: a great curved blade of dark moon-steel, a river of light in its back, a crescent for a guard
e = P["eventide"] = Piece()
BACK = [(.10, .052), (.24, .070), (.42, .064), (.64, .050), (.86, .066), (1.05, .122), (1.25, .245)]
EDGE = [(.10, -.052), (.24, -.080), (.42, -.118), (.64, -.146), (.88, -.128), (1.09, -.022), (1.25, .245)]
e.blade(BACK, EDGE, .050, 64, [(0, 0, .035, .55, "steel", 0, 0, 1), (.035, .55, .20, 1, "gun", 0, 0, 1), (.20, 1, .27, 1, "gun", 0, 0, 1), (.27, 1, .285, .55, "void", 0, 0, .8), (.285, .55, .335, .55, "light", 1, .02, .78), (.335, .55, .35, 1, "void", 0, 0, .8),
    (.27, 1, .35, 1, "gun", 0, .78, 1), (.35, 1, .60, .94, "gun", 0, 0, 1), (.60, .94, .635, .80, "gold", 0, 0, .86), (.60, .94, .635, .80, "gun", 0, .86, 1), (.635, .80, .80, .56, "steel", 0, 0, 1), (.80, .56, 1, 0, "edge", 0, 0, 1)])
e.plate(moon(.115, 0, .150, .122, .046), .034, "steel", .008); e.plate(moon(.108, 0, .124, .108, .030, spread=2.0), .042, "gold", .004)
e.plate([(-.03, .024), (.06, .040), (.16, .058), (.235, .050), (.30, .012), (.235, -.040), (.16, -.056), (.06, -.040), (-.03, -.024)], .062, "gun", .012, round_=40)
e.plate([(.30, .058), (.44, .078), (.56, .112), (.60, .150), (.50, .118), (.38, .094), (.27, .084)], .020, "steel", .007, round_=36)  # the fang on its back
for sx in (.033,):
    e.lathe([(-.001, .036), (.006, .034), (.008, .027), (.002, .025)], "gold", x=sx, u=0, f0=.125, axis="x", segs=26); e.lathe([(-.008, .036), (-.006, .034), (.001, .036)], "gold", x=-sx, u=0, f0=.125, axis="x", segs=26)
    for q in (1, -1): e.lathe([(q * .028, .0255), (q * .037, .021), (q * .041, .011), (q * .042, .0001)], "light", u=0, f0=.125, axis="x", segs=22, glow=1.)
e.scroll(.215, .018, .026, 1.6, 2.6, .0315, tail=(.155, .036)); e.scroll(.215, -.016, .022, 1.5, -2.4, .0315, tail=(.155, -.034)); e.scroll(.285, .004, .018, 1.4, 1.2, .0285, tail=(.235, .0)); e.scroll(.062, .014, .014, 1.4, 1.2, .0315, tail=(.02, .012)); e.scroll(.062, -.014, .014, 1.4, -1.2, .0315, tail=(.02, -.012))
# line work cut into the flat of the blade and filled with gold: a long stem with curls off it
for sx in (1,):
    st = smooth([(.30, -.036), (.42, -.030), (.54, -.044), (.66, -.050), (.80, -.036)], 26); e.tube(np.c_[np.linspace(.0245, .0205, 26), st], np.linspace(.0030, .0010, 26), "gold", 5, mirror=True)
    for f, u, r, a in ((.375, -.052, .015, 1.7), (.445, -.012, .013, 4.4), (.520, -.064, .014, 1.7), (.590, -.026, .011, 4.4), (.665, -.070, .011, 1.7)): e.scroll(f, u, r, 1.3, a, .0245 - (f - .3) * .008, thick=.0024, tail=(f - .040, -.036))
bk = smooth(BACK, 64)[:40]; e.tube(np.c_[np.zeros(40), bk + [0, .002]], np.linspace(.008, .002, 40), "gold", 6)
grip(e, -.30, -.03, .0215, 8); e.lathe([(-.175, .020), (-.172, .029), (-.165, .031), (-.158, .029), (-.155, .020)], "gold", segs=16, squash=.86)
e.lathe([(-.380, 0), (-.362, .010), (-.338, .021), (-.320, .026), (-.305, .022)], "steel", segs=12); e.plate(moon(-.335, 0, .052, .043, .017, spread=2.1, face=np.pi), .016, "gold", .004); e.lathe([(-.354, .0245), (-.348, .0275), (-.342, .0245)], "light", segs=14, glow=.8)

# ================ SILVERWAKE: a hilt that opens like talons round a blade of pure moonlight
h = P["silverwake"] = Piece()
grip(h, -.170, -.020, .0165, 6, trim="steel"); h.lathe([(-.235, 0), (-.222, .007), (-.200, .017), (-.186, .021), (-.176, .017)], "steel", segs=12); h.plate(moon(-.198, 0, .036, .030, .012, spread=2.0, face=np.pi), .012, "gold", .003)
h.plate([(-.025, .018), (.02, .032), (.075, .026), (.105, .010), (.105, -.010), (.075, -.026), (.02, -.032), (-.025, -.018)], .036, "gun", .009, round_=30)
for q in (1, -1):
    h.plate([(-.012, q * .020), (.030, q * .034), (.085, q * .062), (.150, q * .076), (.215, q * .058), (.150, q * .058), (.100, q * .040), (.060, q * .020)], .019, "steel", .006, round_=34)
    h.plate([(.000, q * .026), (.040, q * .044), (.092, q * .071), (.150, q * .083), (.110, q * .066), (.070, q * .044)], .025, "gold", .003, round_=26)
    for a in (1, -1): h.tube(smooth([(a * .012, .02, q * .008), (a * .030, .07, q * .014), (a * .026, .125, q * .010), (a * .008, .165, q * .004)], 12), np.linspace(.0065, .0015, 12), "steel", 6)
    h.lathe([(q * .016, .0125), (q * .021, .011), (q * .024, .0001)], "light", u=0, f0=.030, axis="x", segs=16, glow=1.)
h.scroll(.045, 0, .012, 1.3, 3.0, .0195, thick=.0025)
SB, SE = [(.055, .014), (.25, .034), (.50, .030), (.74, .050), (.93, .115)], [(.055, -.014), (.25, -.012), (.50, -.030), (.76, -.012), (.93, .115)]
h.blade(SB, SE, .013, 40, [(0, .1, .3, 1, "light", 1, 0, 1), (.3, 1, .7, 1, "light", 1, 0, 1), (.7, 1, 1, .1, "light", 1, 0, 1)], .4)

# ================ DUSKHAMMER: a hand cannon, two long jaws with bare light between them
d = P["duskhammer"] = Piece()
d.plate([(-.085, .058), (-.04, .036), (.05, .026), (.15, .030), (.17, .048), (.15, .078), (-.05, .084), (-.095, .076)], .040, "gun", .008, round_=0)
d.plate([(-.030, .040), (.022, .034), (.012, -.020), (-.006, -.070), (-.022, -.118), (-.076, -.112), (-.062, -.060), (-.050, -.005)], .038, "hide", .012, round_=44); d.plate([(-.018, -.108), (-.024, -.136), (-.086, -.128), (-.080, -.102)], .043, "steel", .008)
for k in range(5): d.plate([(-.046 - k * .0045, .008 - k * .021), (.000 - k * .0055, .004 - k * .021), (-.001 - k * .0055, -.002 - k * .021), (-.047 - k * .0045, .002 - k * .021)], .0415, "gun", .002)
d.tube(smooth([(0, .030, .034), (0, .066, .012), (0, .060, -.030), (0, .022, -.040), (0, .000, -.024)], 18), .0058, "steel", 7); d.tube(smooth([(0, .030, .030), (0, .036, .006), (0, .026, -.014)], 8), [.006, .0055, .005, .0045, .004, .004, .0035, .003], "gold", 6, squash=.7)
d.plate([(.130, .052), (.215, .046), (.330, .050), (.392, .058), (.372, .036), (.300, .016), (.200, .004), (.140, .012)], .034, "gun", .009, round_=40); d.plate([(.170, .036), (.330, .043), (.300, .028), (.205, .016)], .039, "steel", .004, round_=24)
d.lathe([(.10, .0085), (.385, .0085)], "light", u=.0715, segs=12, glow=1.); d.lathe([(.06, 0), (.06, .017), (.135, .017), (.150, .012)], "steel", u=.0715, segs=18)
for f in (.190, .235, .280, .325): d.lathe([(f - .005, .0125), (f - .004, .0165), (f + .004, .0165), (f + .005, .0125), (f - .005, .0125)], "gold", u=.0715, segs=16)
d.lathe([(.360, .013), (.364, .025), (.392, .028), (.404, .026), (.404, .0155), (.372, .013)], "steel", u=.0715, segs=22); d.lathe([(.3985, .0245), (.4065, .0225), (.4055, .0185)], "gold", u=.0715, segs=22)
for q in (1, -1): d.lathe([(q * .019, .021), (q * .025, .019), (q * .0265, .013), (q * .024, .012)], "gold", u=.054, f0=.030, axis="x", segs=22); d.lathe([(q * .020, .0125), (q * .0245, .009), (q * .026, .0001)], "light", u=.054, f0=.030, axis="x", segs=16, glow=1.)
d.scroll(.088, .050, .015, 1.4, 2.4, .0205, thick=.0026, tail=(.056, .062)); d.scroll(-.036, .058, .011, 1.3, .8, .0205, thick=.0024, tail=(.0, .062))
# the top jaw kicks back with every shot
t = P["duskhammer_slide"] = Piece()
t.plate([(-.110, .080), (-.128, .100), (-.085, .124), (.030, .131), (.160, .124), (.290, .110), (.398, .101), (.420, .092), (.380, .086), (.200, .087), (.020, .083)], .042, "shell", .010, round_=0); t.plate([(.150, .098), (.300, .0955), (.395, .0935), (.300, .1035), (.170, .112)], .0455, "gun", .003, round_=22)
t.plate([(-.090, .121), (.030, .136), (.180, .127), (.170, .121), (.030, .127), (-.080, .115)], .016, "gold", .003); t.plate([(-.118, .112), (-.100, .148), (-.070, .152), (-.082, .124)], .018, "steel", .005)
for k in range(5): t.plate([(-.078 + k * .017, .094), (-.070 + k * .017, .094), (-.060 + k * .017, .117), (-.068 + k * .017, .117)], .0455, "gun", .0015)
t.plate([(.365, .104), (.392, .103), (.384, .122), (.376, .122)], .007, "gold", .002); t.scroll(.070, .108, .012, 1.4, 3.0, .0218, thick=.0025, tail=(.036, .100)); t.scroll(.112, .106, .009, 1.3, 0.2, .0218, thick=.0022, tail=(.084, .097))
# side fins that swing open while it charges
P["duskhammer_fin"] = v = Piece(); v.plate([(0, -.016), (.060, -.022), (.150, -.012), (.185, .002), (.120, .014), (.050, .018), (0, .014)], .008, "shell", .003, round_=30); v.plate([(.018, -.004), (.120, -.005), (.145, .001), (.110, .005), (.018, .005)], .0095, "gold", .002)

# ================ NIGHTPIERCER: three slim accelerators round one line of light, in a long dark spine
r = P["nightpiercer"] = Piece()
r.plate([(-.150, .050), (-.040, .032), (.100, .026), (.210, .034), (.330, .040), (.345, .056), (.330, .080), (.100, .092), (-.060, .090), (-.150, .078)], .046, "gun", .010)
r.plate([(-.340, -.012), (-.352, .066), (-.330, .090), (-.200, .094), (-.130, .084), (-.140, .062), (-.225, .064), (-.262, .046), (-.240, .018), (-.150, .040), (-.120, .030), (-.215, -.006), (-.300, -.030)], .034, "shell", .009); r.plate([(-.362, -.020), (-.372, .072), (-.350, .080), (-.338, -.024)], .042, "hide", .007); r.plate([(-.320, .082), (-.200, .0975), (-.135, .089), (-.200, .088), (-.315, .074)], .0375, "gold", .002)
r.plate([(-.012, .036), (.034, .030), (.022, -.030), (.006, -.092), (-.046, -.086), (-.036, -.030)], .036, "hide", .011, round_=34); r.plate([(.008, -.084), (.004, -.106), (-.052, -.100), (-.048, -.078)], .041, "steel", .006)
r.tube(smooth([(0, .040, .030), (0, .078, .006), (0, .070, -.030), (0, .030, -.040), (0, .008, -.026)], 16), .0052, "steel", 7); r.tube(smooth([(0, .040, .028), (0, .046, .006), (0, .036, -.014)], 8), .0042, "gold", 6)
r.plate([(.092, .034), (.150, .036), (.176, -.050), (.160, -.098), (.112, -.092), (.110, -.040)], .028, "shell", .008, round_=0); r.plate([(.118, .018), (.142, .018), (.158, -.050), (.148, -.078), (.128, -.075), (.130, -.036)], .032, "light", .003, glow=.8)
r.plate([(.205, .042), (.420, .046), (.470, .034), (.440, .014), (.360, .006), (.250, .012), (.215, .024)], .040, "shell", .010, round_=0); r.plate([(.240, .030), (.430, .034), (.405, .022), (.260, .021)], .0435, "gun", .003)
r.lathe([(.30, .0055), (.695, .0055)], "light", u=.066, segs=10, glow=1.)
for a in (90, 210, 330):
    x, u = .0225 * np.cos(np.radians(a)), .066 + .0225 * np.sin(np.radians(a)); r.lathe([(.30, .0088), (.480, .0088), (.484, .0074), (.690, .0060), (.712, .0032), (.720, .0001)], "steel", x=x, u=u, segs=10)
for f, w, m in ((.345, .034, "gold"), (.405, .0335, "gun"), (.500, .0325, "gold"), (.590, .0315, "gun"), (.672, .0310, "gold")): r.lathe([(f - .006, w - .010), (f - .005, w), (f + .005, w), (f + .006, w - .010), (f - .006, w - .010)], m, u=.066, segs=20)
r.plate([(-.030, .090), (.030, .112), (.150, .112), (.190, .088)], .014, "gun", .004); r.lathe([(.010, .0165), (.014, .0205), (.135, .0205), (.146, .0245), (.156, .0245), (.156, .0175), (.140, .0165)], "gun", u=.134, segs=20); r.lathe([(.146, .0170), (.147, .0001)], "light", u=.134, segs=16, glow=.55); r.lathe([(.012, .0165), (.0115, .0001)], "light", u=.134, segs=16, glow=.35)
for f in (.040, .105): r.lathe([(f - .005, .0200), (f - .004, .0228), (f + .004, .0228), (f + .005, .0200)], "gold", u=.134, segs=20)
r.scroll(-.060, .062, .014, 1.4, 2.6, .0235, thick=.0026, tail=(-.012, .066)); r.scroll(-.100, .060, .010, 1.3, .4, .0235, thick=.0024, tail=(-.076, .070)); r.scroll(.245, .062, .013, 1.4, 2.8, .0235, thick=.0026, tail=(.195, .066))
for q in (1, -1): r.lathe([(q * .022, .0165), (q * .0275, .0145), (q * .0285, .010), (q * .026, .0095)], "gold", u=.062, f0=.060, axis="x", segs=20); r.lathe([(q * .023, .010), (q * .027, .007), (q * .028, .0001)], "light", u=.062, f0=.060, axis="x", segs=14, glow=1.)
# two long vanes that spread open as it fires
P["nightpiercer_vane"] = v = Piece(); v.plate([(0, -.012), (.120, -.017), (.260, -.010), (.330, .000), (.240, .010), (.110, .015), (0, .012)], .008, "shell", .003, round_=34); v.plate([(.020, -.0035), (.230, -.0040), (.285, .0), (.220, .0040), (.020, .0035)], .0095, "gold", .0015)

# ---------------- the glow round Silverwake's blade: sheets with (along, across) in their UVs, for the shader
def aura():
    b, g = smooth(SB, 28), smooth(SE, 28); mid, V, U, F = (b + g) / 2, [], [], []
    for turn in (0, 1.05, -1.05):
        k = len(V)
        for i in range(28):
            w = .080 * (1 - .55 * (i / 27) ** 3)
            for q in (-1, 0, 1): V.append((np.sin(turn) * q * w, mid[i, 1] + np.cos(turn) * q * w, -mid[i, 0])); U.append((i / 27, q * .5 + .5))
        for i in range(27):
            for q in (0, 1): a = k + i * 3 + q; F += [(a, a + 1, a + 3), (a + 1, a + 4, a + 3)]
    V, U, F = A(V), A(U), A(F).ravel(); return V[F], np.tile((0., 0, 1), (len(F), 1)), np.ones((len(F), 4)), U[F]

blob, views, acc, meshes, nodes = bytearray(), [], [], [], []
def put(a, kind, comp, bounds=False):
    a = np.ascontiguousarray(a); views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes}); blob.extend(a.tobytes()); blob.extend(b"\0" * (-len(blob) % 4))
    q = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind}
    if bounds: q.update(min=a.min(0).tolist(), max=a.max(0).tolist())
    acc.append(q); return len(acc) - 1
for name, (v, n, c, m) in [(k, p.done()) for k, p in P.items()] + [("silverwake_aura", aura())]:
    al, ix, inv = np.unique(np.round(np.c_[v, n, c, m], 5), axis=0, return_index=True, return_inverse=True); v, n, c, m = v[ix], n[ix], c[ix], m[ix]; f = inv.ravel()
    a = {"POSITION": put(v.astype("<f4"), "VEC3", 5126, True), "NORMAL": put(n.astype("<f4"), "VEC3", 5126), "TEXCOORD_0": put(m.astype("<f4"), "VEC2", 5126), "COLOR_0": put(c.astype("<f4"), "VEC4", 5126)}
    meshes.append({"name": name, "primitives": [{"attributes": a, "indices": put(f.astype("<u4"), "SCALAR", 5125)}]}); nodes.append({"name": name, "mesh": len(meshes) - 1}); print("%-20s %6d triangles" % (name, len(f) // 3))
js = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode(); js += b" " * (-len(js) % 4)
OUT.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(blob)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
