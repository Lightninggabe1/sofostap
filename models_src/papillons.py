#!/usr/bin/env python3
"""The Papillons: hovering craft that carry every toy at once. (The name means butterfly; they aren't.) Picked by Gabriel from design/papillon-concepts.jpg.
    python3 models_src/papillons.py   -> game/models/parts/papillons.glb
blade: a small low wedge for racing, on two lift discs.  trio: three blocks that never touch (nose, middle, tail, and the bars of light that float between them).
monolith: a slab of dark metal inside two giant turning rings (body, ring, ramp).
Every body is cut from flat planes; its faces are then covered in armour plates with real gaps (Body.plates). Metres, Y up, -Z is the front. Drawn by papillon.gd."""
import street
from street import *
from scipy.spatial import HalfspaceIntersection, ConvexHull
street.OUT = street.OUT.parent / "papillons.glb"; RNG = np.random.default_rng(3)
def mat(h, kind=0., rough=.5, metal=0.): return (lin(h), kind, rough, metal)
PAINT = (A([1., 1, 1]), 1., .36, .35); DARK = mat("1a1b1e", 0, .5, .5); SHADOW = mat("070708", 0, .9); GLASS = mat("0b1116", 0, .05, .1); STEEL = mat("4a4d52", 0, .38, .8); BOLT = mat("7d7f82", 0, .3, .9); BRASS = mat("8f6a34", 0, .32, .9); RUBBER = mat("111112", 0, .85); SEAT = mat("3b2418", .7, .7)
ICE = glow("9fdcff", 2.6); ICE2 = glow("5fb4ea", 1.2); HEAT = glow("ff5516", 1.7); HEAT2 = glow("b83210", .9); AMBER = glow("ffa040", 2.0); SLATE = (A([1., 1, 1]), 1., .58, .25); ROOM = glow("e0a05a", .42); LAMP_ = glow("fff0d2", 3.0); RED_ = glow("e01f12", 1.6)
def unit(v): v = A(v, float); return v / np.linalg.norm(v)
def order(P, n): c = P.mean(0); a = unit(P[0] - c); b = np.cross(n, a); return P[np.argsort(np.arctan2((P - c) @ b, (P - c) @ a))]
def inset(P, n, d):  # pulls every edge of a flat convex shape in by d; None if nothing is left
    k = len(P); L = []
    for i in range(k): e = unit(P[(i + 1) % k] - P[i]); m = np.cross(n, e); L.append((m, m @ P[i] + d))
    o = []
    for i in range(k):
        (a, p), (b, q) = L[i - 1], L[i]; M_ = np.stack([a, b, n]); 
        if abs(np.linalg.det(M_)) < 1e-4: return None
        o.append(np.linalg.solve(M_, [p, q, n @ P[0]]))
    o = A(o); return o if all(m @ o.mean(0) > q + 1e-4 for m, q in L) and all((o[i] @ L[i][0] > L[i][1] - 1e-6) for i in range(k)) and min(L[i][0] @ q_ - L[i][1] for i in range(k) for q_ in o) > -1e-5 else None
def cut(P, m, q):  # a flat shape split by a plane
    s = P @ m - q; o = [[], []]
    for i in range(len(P)):
        a, b, x, y = P[i], P[(i + 1) % len(P)], s[i], s[(i + 1) % len(P)]
        if x > -1e-7: o[0].append(a)
        if x < 1e-7: o[1].append(a)
        if x * y < -1e-12: p = a + (b - a) * x / (x - y); o[0].append(p); o[1].append(p)
    return [A(t) for t in o if len(t) > 2 and np.linalg.norm(np.cross(A(t)[1:-1] - t[0], A(t)[2:] - t[0]).sum(0)) > 2e-3]
def prism(M, P, n, t, m, bev=.008, base=0.):  # a plate standing t off the surface, its edge softened
    k = len(P); top = inset(P, n, min(bev, t * .6)) if bev and t > 0 else P; top = P if top is None else top; h = max(t - bev, t * .4); V = np.r_[P + n * base, P + n * h, top + n * t]; f = [[2 * k, 2 * k + i, 2 * k + i + 1] for i in range(1, k - 1)]
    for i in range(k): j = (i + 1) % k; f += [[i, j, k + j], [i, k + j, k + i], [k + i, k + j, 2 * k + j], [k + i, 2 * k + j, 2 * k + i]]
    M.tri(V, f, m, 12)
def stud(M, p, n, r=.012, h=.007, m=BOLT):
    a = unit(np.cross(n, [.3, .5, .81])); b = np.cross(n, a); w = np.linspace(0, 2 * np.pi, 7)[:-1]; R_ = A([p + r * (np.cos(t) * a + np.sin(t) * b) for t in w]); M.tri(np.r_[R_, R_ * .999 + .001 * p + n * h, [p + n * h * 1.2]], [[i, (i + 1) % 6, 6 + (i + 1) % 6] for i in range(6)] + [[i, 6 + (i + 1) % 6, 6 + i] for i in range(6)] + [[6 + i, 6 + (i + 1) % 6, 12] for i in range(6)], m, 20)

class Body:
    """planes: {name: (which way it faces, a point on it)}. Mirrored pairs: a name ending in * is made for both sides."""
    def __init__(s, M, planes, bev=.03, edge=STEEL):
        s.M = M; s.f = {}; pl = {}
        for k, (n, p) in planes.items():
            n, p = unit(n), A(p, float)
            if k.endswith("*"):
                for sd, t in ((1, "R"), (-1, "L")): q = A([sd, 1, 1]); pl[k[:-1] + t] = (n * q, p * q)
            else: pl[k] = (n, p)
        H_ = np.stack([np.r_[n, -n @ p] for n, p in pl.values()]); V = HalfspaceIntersection(H_, A([0, H_mid(pl), 0.])).intersections; V = V[np.isfinite(V).all(1)]; ins = []
        for k, (n, p) in pl.items():
            q = V[np.abs(V @ n - n @ p) < 1e-6]; q = q[np.unique(np.round(q, 5), axis=0, return_index=True)[1]] if len(q) else q
            if len(q) < 3: continue
            i = inset(order(q, n), n, bev)
            if i is not None: s.f[k] = (n, i); ins.append(i)
        h = ConvexHull(np.concatenate(ins)); P = h.points; fs = []
        for t, e in zip(h.simplices, h.equations):
            if max(e[:3] @ n for n, _ in s.f.values()) > .9999: continue
            fs.append(t if np.cross(P[t[1]] - P[t[0]], P[t[2]] - P[t[0]]) @ e[:3] > 0 else t[::-1])
        M.tri(P, fs, edge, 20)
    def plates(s, face, cuts, pick, gap=.012, back=SHADOW, studs=0.):
        """Covers a face: cut it up with planes (normal, distance[, only where]), then pick(centre) -> (material, thickness) for each piece, or None for a hole."""
        for name in ([face] if face in s.f else [face + "R", face + "L"]):
            if name not in s.f: continue
            n, P = s.f[name]; ps = [P]
            for c in cuts:
                m, q = A(c[0], float), c[1]; sd = -1 if name.endswith("L") and len(c) < 4 else 1; m = m * [sd, 1, 1]; o = []
                for p in ps: o += cut(p, m, q) if len(c) < 3 or c[2] is None or c[2](p.mean(0)) else [p]
                ps = o
            for p in ps:
                r = pick(p.mean(0))
                if r is None: continue
                m, t = r[:2]; s.M.tri(p, [[0, i, i + 1] for i in range(1, len(p) - 1)], back); q = inset(p, n, gap / 2)
                if q is None: continue
                if t > 0: prism(s.M, q, n, t, shade(m, RNG.uniform(.90, 1.08)) if m[1] == 1. else m, .007 if t > .01 else 0)
                if studs and t > .01 and len(r) < 3:
                    w = inset(q, n, studs)
                    if w is not None and len(w) < 7 and min(np.linalg.norm(w[i] - w[i - 1]) for i in range(len(w))) > .10:
                        for v in w: stud(s.M, v + n * t, n)
def H_mid(pl): ys = [p[1] for n, p in pl.values() if abs(n[1]) > .95]; return (min(ys) + max(ys)) / 2
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
def slats(M, c, size, k, axis, m=DARK, tilt=.5):  # a grille: k thin bars over a dark slot
    c = A(c, float); M.box(c, size, SHADOW)
    for i in range(k):
        d = A(size, float); o = np.zeros(3); o[axis] = (-.5 + (i + .5) / k) * size[axis]; d[axis] = size[axis] / k * .42; M.box(c + o, d * [1.25 if axis != 0 else 1, 1, 1.25 if axis == 0 else 1], m)
def disc(M, c, r, h=.20, core=ICE, rim=STEEL, blades=18, arms=4, top=None):
    """A lift disc seen from above and below: an armoured rim, slanted vanes inside it, the light underneath."""
    c = A(c, float); M.lathe([(r * .84, h * .30), (r * .86, h * .95), (r * .95, h), (r, h * .74), (r, h * .30), (r * .96, .0), (r * .86, .0), (r * .84, h * .30)], rim, c, 32, "y", 30)
    M.lathe([(r * .30, h * .5), (r * .34, h * .22), (r * .80, h * .22), (r * .83, h * .36)], lambda a, b: core if a == 1 else DARK, c, 32, "y", 30); M.lathe([(.001, h * .95), (r * .22, h * .9), (r * .30, h * .5)], DARK, c, 20, "y", 30)
    for i in range(blades):
        a = i * 2 * np.pi / blades; R_ = roty(a); M.box(c + R_ @ A([r * .57, h * .62, 0]), (r * .54, .012, r * .15), BOLT, .0, R_ @ rotx(.6))
    for i in range(20): a = (i + .5) * 2 * np.pi / 20; M.box(c + A([r * .985 * np.cos(a), h * .52, r * .985 * np.sin(a)]), (.035, h * .30, .05), DARK, .005, roty(-a))
    for i in range(arms):
        a = (i + .5) * 2 * np.pi / arms; b = c + A([r * .88 * np.cos(a), h * .9, r * .88 * np.sin(a)]); t = c + A([r * .45 * np.cos(a), top if top else h + .18, r * .45 * np.sin(a)]); t[1] = (top if top else c[1] + h + .18); M.tube([b, (b + t) / 2 + [0, .02, 0], t], .035, rim, 8)

# ---------- blade ----------
def blade():
    M = Mesh("blade"); up = lambda c: c[1] > .96
    B = Body(M, {"under": ((0, -1, 0), (0, .42, 0)), "lip": ((0, .15, -1), (0, .55, -2.70)), "hood": ((0, 1.75, -.60), (0, 1.22, -1.05)), "screen": ((0, 1.75, -.80), (0, 1.22, -1.05)), "roof": ((0, 1, .09), (0, 2.02, .72)), "slope": ((0, .80, .85), (0, 1.90, 1.75)), "tail": ((0, -.45, 1), (0, .98, 2.52)),
        "low*": ((1, -.34, 0), (1.06, .96, 0)), "high*": ((1, .44, 0), (1.06, .96, 0)), "cheek*": ((1, .30, -.30), (1.06, .96, -.55)), "jaw*": ((1, -.30, -.30), (1.06, .96, -.55)), "haunch*": ((1, .30, .24), (1.06, .96, 1.25)), "heel*": ((1, -.34, .24), (1.06, .96, 1.25))}, .022)
    glass = lambda c: c[1] > 1.20
    B.plates("under", [(Z, z) for z in (-1.5, -.1, 1.3)], lambda c: (DARK, .012)); B.plates("lip", [(Y, .50), (X, 0, None, 1)], lambda c: (LAMP_, .010) if c[1] > .50 else (DARK, .018))
    B.plates("hood", [(X, 0, lambda c: c[2] > -2.2, 1), (Z, -2.18), (Z, -1.62, lambda c: c[2] > -2.18)], lambda c: (PAINT, .020)); B.plates("screen", [(X, .0, lambda c: c[1] > 1.9, 1)], lambda c: (GLASS, .006)); B.plates("roof", [(Z, 1.42), (X, .30, lambda c: c[2] > 1.42, 1), (X, -.30, lambda c: c[2] > 1.42, 1)], lambda c: (GLASS, .006) if c[2] < 1.42 else (DARK, .012) if abs(c[0]) < .3 else (PAINT, .02))
    B.plates("slope", [(Y, 1.17), (Y, 1.215), (Y, 1.50), (X, .42, lambda c: c[1] > 1.215, 1), (X, -.42, lambda c: c[1] > 1.215, 1)], lambda c: (RED_, .014) if 1.17 < c[1] < 1.215 else (PAINT, .020) if abs(c[0]) > .42 or c[1] < 1.17 else (DARK, .012)); B.plates("tail", [(Y, .54), (Y, .92)], lambda c: (SHADOW, .004) if .54 < c[1] < .92 else (DARK, .016))
    sl = lambda y: 1.75 + (1.90 - y) * .80 / .85  # where the back slope is at this height
    for i in range(5): y = 1.30 + i * .095; M.box((0, y, sl(y) + .03), (.74, .02, .13), STEEL, .006, rotx(.35))
    for sd in (1, -1):  # two engines, each a deep hot throat behind a heavy lip
        M.lathe([(.001, .02), (.12, .03), (.17, .06), (.19, .16), (.205, .24), (.25, .25), (.265, .20), (.265, .0)], lambda i, k: HEAT if i < 2 else HEAT2 if i == 2 else STEEL, (sd * .47, .73, 2.42), 24, "z", 30)
        for k in range(8): a = k * np.pi / 4; M.box((sd * .47 + .235 * np.cos(a), .73 + .235 * np.sin(a), 2.665), (.05, .05, .03), DARK, .008)
    line = ((0, 1, -.42), 1.20 + .0)  # the glass line climbs towards the back
    B.plates("high", [((0, 1, -.10), 1.20), (Z, .42, lambda c: c[1] > 1.24), (Z, 1.30, lambda c: c[1] > 1.24), (Z, .20, lambda c: c[1] < 1.2), (Z, .98, lambda c: c[1] < 1.2)], lambda c: (GLASS, .006) if c[1] > 1.24 and c[2] < 1.30 else (PAINT, .020)); B.plates("cheek", [((0, 1, -.10), 1.28), (Z, -1.62, lambda c: c[1] < 1.3)], lambda c: (GLASS, .006) if c[1] > 1.3 else (PAINT, .020)); B.plates("haunch", [((0, 1, -.10), 1.20), (Z, 2.0)], lambda c: (PAINT, .020))
    B.plates("low", [(Y, .60), (Z, -.10), (Z, .86)], lambda c: (DARK, .014) if c[1] < .60 else (PAINT, .024)); B.plates("jaw", [(Y, .60), (Z, -1.7)], lambda c: (DARK, .014) if c[1] < .60 else (PAINT, .024)); B.plates("heel", [(Y, .60), (Z, 1.85)], lambda c: (DARK, .014) if c[1] < .60 else (PAINT, .024))
    for sd in (1, -1):
        slats(M, (sd * 1.01, .79, .38), (.10, .17, .72), 9, 2, STEEL); M.grid([[(sd * .60, 1.93, .95), (sd * .585, 1.70, 2.00)], [(sd * .60, 2.04, 1.25), (sd * .62, 2.02, 2.30)]], PAINT, sd > 0); M.grid([[(sd * .575, 1.93, .95), (sd * .56, 1.70, 2.00)], [(sd * .575, 2.04, 1.25), (sd * .595, 2.02, 2.30)]], DARK, sd < 0); M.tube([(sd * .588, 1.92, .95), (sd * .588, 2.04, 1.25), (sd * .608, 2.02, 2.30), (sd * .573, 1.70, 2.00)], .018, STEEL, 6)
        M.box((sd * .30, .545, -2.69), (.26, .05, .06), LAMP_, .010); M.box((sd * 1.075, .955, -.10), (.02, .03, .9), ICE2, .006); M.box((sd * 1.075, .975, 1.05), (.03, .04, .20), STEEL, .01)
    M.box((0, .36, 0), (1.3, .14, 4.2), DARK, .03); disc(M, (0, .06, -1.42), .92, .20, top=.44); disc(M, (0, .06, 1.25), 1.18, .22, top=.44); return M

# ---------- trio ----------
def block(M, front=None, back=None, L=.95, H=2.66):
    """One block: front / back is None for a joint, or how the end is raked."""
    p = {"under": ((0, -1, 0), (0, .62, 0)), "top": ((0, 1, 0), (0, H, 0)), "side*": ((1, .07, 0), (1.06, 1.5, 0)), "sill*": ((.8, -.62, 0), (1.08, 1.02, 0)), "eave*": ((.62, .80, 0), (.98, H - .36, 0))}
    if front: p.update({"screen": ((0, .80, -.60), (0, 1.26, -L - .72)), "chin": ((0, -.42, -1), (0, 1.26, -L - .72)), "nosecut*": ((.66, .22, -.60), (1.02, 1.26, -L - .12))})
    else: p.update({"fore": ((0, 0, -1), (0, 0, -L)), "forecut*": ((.72, 0, -.70), (1.02, 0, -L + .09))})
    if back: p.update({"stern": ((0, .74, .67), (0, 1.40, L + .50)), "heel": ((0, -.45, 1), (0, 1.40, L + .50)), "sterncut*": ((.68, .18, .62), (1.02, 1.40, L + .02))})
    else: p.update({"aft": ((0, 0, 1), (0, 0, L)), "aftcut*": ((.72, 0, .70), (1.02, 0, L - .09))})
    B = Body(M, p, .024, BRASS); B.plates("under", [(X, 0, None, 1)], lambda c: (DARK, .012)); return B
def trio_nose():
    M = Mesh("trio_nose"); B = block(M, front=True); w = lambda c: 1.50 < c[1]
    B.plates("screen", [(Y, 1.50), (Y, 2.40), (X, 0, lambda c: c[1] > 2.4, 1)], lambda c: (GLASS, .006) if 1.5 < c[1] < 2.4 else (PAINT, .022)); B.plates("chin", [(Y, 1.14), (Y, 1.04), (X, .30, None, 1), (X, -.30, None, 1)], lambda c: (LAMP_, .012) if 1.04 < c[1] < 1.14 and abs(c[0]) > .30 else (DARK, .012) if c[1] < 1.14 else (PAINT, .022)); B.plates("nosecut", [(Y, 1.50), (Y, 1.06)], lambda c: (GLASS, .006) if c[1] > 1.5 else (PAINT, .022) if c[1] > 1.06 else (DARK, .014))
    B.plates("side", [(Y, 1.50), (Y, 2.18), (Z, .30, w), (Z, -.10, lambda c: c[1] < 1.5)], lambda c: (GLASS, .006) if 1.5 < c[1] < 2.18 and c[2] < .30 else (PAINT, .022), studs=.05); common(B)
    for i in range(5): M.box((0, .72 + i * .055, -1.455 - i * .023), (.50, .02, .05), STEEL, .005)
    disc(M, (0, .20, -.05), 1.02, .22, top=.64); return M
def common(B):
    B.plates("top", [(Z, .0), (X, .36, None, 1), (X, -.36, None, 1)], lambda c: (PAINT, .020) if abs(c[0]) > .36 else (DARK, .030)); B.plates("sill", [(Z, 0)], lambda c: (DARK, .018)); B.plates("eave", [(Z, -.1), (Z, .35)], lambda c: (PAINT, .020))
    for f in ("fore", "aft"):
        if f in B.f: B.plates(f, [(Y, .80), (Y, 2.50), (X, .55, lambda c: .8 < c[1] < 2.5, 1), (X, -.55, lambda c: .8 < c[1] < 2.5, 1)], lambda c: (glow("a8541c", .55), .006) if abs(c[0]) < .55 and .8 < c[1] < 2.5 else (DARK, .03))
        B.plates(f + "cut", [(Y, 1.1), (Y, 2.1)], lambda c: (PAINT, .020))
def trio_mid():
    M = Mesh("trio_mid"); B = block(M, H=2.92); m = lambda c: 1.34 < c[1] < 2.18
    B.plates("side", [(Y, 1.34), (Y, 2.18), (Z, -.62, m), (Z, .62, m), (Z, .0, m), (Z, -.34, lambda c: c[1] < 1.34), (Z, .34, lambda c: c[1] < 1.34)], lambda c: (ROOM, .004, 0) if m(c) and abs(c[2]) < .62 else (PAINT, .022), studs=.05); common(B)
    for sd in (1, -1):
        for z in (-.31, .31): M.box((sd * 1.062, 1.76, z), (.03, .80, .022), BRASS, .005)
        for x in (-.62, 0, .62): M.box((sd * 1.065, 1.76, x), (.045, .86, .045), STEEL, .01)
        for z in (-.46, -.14, .2, .48): M.box((sd * 1.044, 1.44, z), (.006, .18, .20), SEAT, .0)
        M.box((sd * 1.10, 1.24, 0), (.05, .035, 1.0), BRASS, .012); M.box((sd * .99, .99, 0), (.14, .045, .74), STEEL, .012, A([[1, 0, 0], [0, 1, 0], [0, 0, 1]]))
    M.box((0, 2.99, 0), (.44, .09, 1.1), DARK, .02)
    for i in range(6): M.box((0, 3.035, -.42 + i * .168), (.36, .025, .05), STEEL, .006)
    disc(M, (0, .20, 0), 1.02, .22, top=.64); return M
def trio_tail():
    M = Mesh("trio_tail"); B = block(M, back=True); w = lambda c: 1.5 < c[1] < 2.18
    B.plates("side", [(Y, 1.50), (Y, 2.18), (Z, -.60, w), (Z, .46, w), (Z, .15, lambda c: c[1] < 1.5)], lambda c: (ROOM, .004, 0) if w(c) and -.60 < c[2] < .46 else (PAINT, .022), studs=.05); common(B)
    B.plates("stern", [(Y, 1.72), (Y, 2.36), (X, 0, lambda c: 1.72 < c[1] < 2.36, 1)], lambda c: (GLASS, .006) if 1.72 < c[1] < 2.36 else (PAINT, .022)); B.plates("heel", [(Y, 1.28), (Y, 1.20), (X, .42, lambda c: c[1] < 1.2, 1), (X, -.42, lambda c: c[1] < 1.2, 1)], lambda c: (RED_, .012) if 1.20 < c[1] < 1.28 else (PAINT, .022) if c[1] > 1.28 else (DARK, .016)); B.plates("sterncut", [(Y, 1.5), (Y, 1.1)], lambda c: (PAINT, .022))
    for sd in (1, -1):
        M.box((sd * 1.058, 1.84, -.10), (.045, .72, .045), STEEL, .01); [M.box((sd * 1.040, 1.60, z), (.006, .18, .20), SEAT, .0) for z in (-.4, -.1, .2)]
        for i in range(3): M.tube([(sd * (.24 + i * .17), 2.68, -.72), (sd * (.24 + i * .17), 2.74, -.45), (sd * (.24 + i * .17), 2.70, .05)], .045, BRASS, 8)
    disc(M, (0, .20, .05), 1.02, .22, top=.64); return M
def trio_link():
    """What floats between two blocks, centred on its own middle: tall bars of light, with loose brass hoops turning round them (hoops are trio_hoop)."""
    M = Mesh("trio_link")
    for x in (-.58, 0, .58):
        M.tube([(x, -.86, 0), (x, -.80, 0), (x, 0, 0), (x, .80, 0), (x, .86, 0)], [.01, .050, .036, .050, .01], AMBER, 9)
        for y in (-.93, .93): M.lathe([(.001, .05), (.09, .04), (.11, .0), (.09, -.04), (.001, -.05)], DARK, (x, y, 0), 12); M.lathe([(.118, .016), (.126, 0), (.118, -.016)], BRASS, (x, y, 0), 14)
    return M
def trio_hoop():
    M = Mesh("trio_hoop")
    pr = [(.120, -.020), (.158, -.026), (.170, 0), (.158, .026), (.120, .020), (.112, 0), (.120, -.020)]; M.lathe(pr[::-1], BRASS, (0, 0, 0), 20)
    for i in range(6): a = i * np.pi / 3; M.box((.168 * np.cos(a), 0, .168 * np.sin(a)), (.03, .065, .045), DARK, .008, roty(-a))
    return M

# ---------- monolith ----------
MY = 2.45
def monolith():
    M = Mesh("monolith"); slit = lambda c: 2.60 < c[1] < 2.82
    B = Body(M, {"under": ((0, -1, 0), (0, 1.15, 0)), "top": ((0, 1, 0), (0, 3.75, 0)), "side*": ((1, 0, 0), (1.32, 0, 0)), "low*": ((1, -1, 0), (1.32, 1.58, 0)), "high*": ((1, 1, 0), (1.32, 3.30, 0)), "brow": ((0, .42, -1), (0, 2.71, -3.72)), "chin": ((0, -.50, -1), (0, 2.71, -3.72)), "back": ((0, .16, 1), (0, 2.4, 3.62)), "foot": ((0, -.7, 1), (0, 1.9, 3.69)),
        "browcut*": ((.72, .26, -.66), (1.32, 2.71, -3.06)), "chincut*": ((.72, -.30, -.66), (1.32, 2.71, -3.06)), "backcut*": ((.75, .0, .66), (1.32, 0, 3.22))}, .030, DARK)
    door = lambda c: 1.98 < c[2] < 3.0 and c[1] < 2.74; S1, S2 = (Y, 2.60), (Y, 2.82); near = lambda c: c[2] < .42
    pick = lambda c: (HEAT, .002, 0) if slit(c) and c[2] < .42 else (SLATE, .030)
    B.plates("side", [(Z, .42), (Y, 2.60, near), (Y, 2.82, near), (Z, 1.98), (Z, 3.0), (Y, 2.74, lambda c: 1.98 < c[2] < 3.0), ((0, .25, 1), -1.15, lambda c: near(c) and not slit(c)), (Y, 2.12, lambda c: -1.7 < c[2] < .42 and c[1] < 2.6), (Y, 2.3, lambda c: .42 < c[2] < 1.98), (Z, 1.2, lambda c: .42 < c[2] < 1.98 and c[1] > 2.3), (Y, 2.0, lambda c: c[2] < -1.7 and c[1] < 2.6)], lambda c: (None if c[0] > 0 else (SLATE, .030)) if door(c) else pick(c), .016, studs=.07)
    B.plates("brow", [S2, (X, .0, lambda c: c[1] > 2.82, 1), (Y, 3.3)], lambda c: (HEAT, .002, 0) if c[1] < 2.82 else (SLATE, .030), .016, studs=.07); B.plates("chin", [S1, (Y, 1.9), (X, .5, lambda c: c[1] < 1.9, 1), (X, -.5, lambda c: c[1] < 1.9, 1)], lambda c: (HEAT, .002, 0) if c[1] > 2.60 else (SLATE, .030), .016, studs=.07)
    B.plates("browcut", [S2], lambda c: (HEAT, .002, 0) if c[1] < 2.82 else (SLATE, .030), .016); B.plates("chincut", [S1, (Y, 1.9)], lambda c: (HEAT, .002, 0) if c[1] > 2.60 else (SLATE, .030), .016)
    B.plates("back", [(Y, 2.62), (Y, 2.70), (X, 0, lambda c: c[1] > 2.7, 1), (Y, 3.2), (X, .45, lambda c: c[1] < 2.62, 1), (X, -.45, lambda c: c[1] < 2.62, 1)], lambda c: (HEAT2, .004, 0) if 2.62 < c[1] < 2.70 else (SLATE, .030), .016, studs=.07); B.plates("foot", [(X, 0, None, 1)], lambda c: (DARK, .02)); B.plates("backcut", [(Y, 2.0), (Y, 3.0)], lambda c: (SLATE, .030), .016)
    B.plates("top", [(Z, -1.9), (Z, 0.1), (Z, 1.9), (X, .42, None, 1), (X, -.42, None, 1)], lambda c: (SLATE, .030) if abs(c[0]) > .42 else (DARK, .05), .016, studs=.07)
    for f in ("low", "high"): B.plates(f, [(Z, -2.2), (Z, -1.1), (Z, .3), (Z, 1.98), (Z, 3.0)], lambda c: (SLATE if c[1] > 2 else DARK, .026), .016)
    B.plates("under", [(Z, -1.7), (Z, 0), (Z, 1.7), (X, .5, None, 1), (X, -.5, None, 1)], lambda c: (DARK, .02))
    for z in (-2.5, 0, 2.6): M.box((0, 1.11, z), (.70, .08, .90), DARK, .02); M.box((0, 1.065, z), (.56, .02, .76), HEAT2, .005)
    # the room behind the ramp
    x0, x1, y0, y1, z0, z1 = -.55, 1.30, 1.20, 2.74, 1.99, 2.99; wall, floor_ = mat("54483c", 0, .75), mat("2b2a29", 0, .6, .4); q = lambda a, b, c, d, m: M.tri([a, b, c, d], [[0, 1, 2], [0, 2, 3]], m)
    q((x0, y0, z0), (x0, y0, z1), (x1, y0, z1), (x1, y0, z0), floor_); q((x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1), wall); q((x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1), glow("8a5a30", .35)); q((x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), glow("6e4a2c", .25)); q((x0, y0, z1), (x0, y1, z1), (x1, y1, z1), (x1, y0, z1), glow("6e4a2c", .25))
    for z in (2.16, 2.82): M.box((.35, 2.715, z), (1.5, .03, .07), AMBER, .008); M.box((.30, 1.58, 2.06 if z < 2.5 else 2.92), (1.4, .05, .16), SEAT, .015); M.box((.30, 1.86, 2.01 if z < 2.5 else 2.97), (1.4, .34, .04), SEAT, .015)
    for z in (1.955, 3.025): M.box((1.345, 1.95, z), (.07, 1.66, .06), STEEL, .012)
    M.box((1.345, 2.775, 2.49), (.07, .06, 1.13), STEEL, .012); M.box((1.37, 2.86, 2.49), (.05, .04, .5), AMBER, .01)
    for z in (-1.75, 1.35):  # arms that hold the rings without touching them
        for k in range(4):
            a = np.pi / 4 + k * np.pi / 2; d = A([np.cos(a), np.sin(a), 0]); R_ = A([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]]); c = A([0, MY, z]); M.box(c + d * 1.60, (.34, .30, .46), DARK, .05, R_); M.box(c + d * 1.79, (.10, .20, .34), STEEL, .025, R_); M.box(c + d * 1.85, (.03, .13, .26), HEAT, .008, R_)
    return M
def monolith_ring():
    """One giant ring, centred on its own middle, turning about Z: 18 armour blocks on a glowing track."""
    M = Mesh("monolith_ring"); n, ri, ro, w = 18, 1.96, 2.26, .25
    M.grid([[(r * np.cos(a), r * np.sin(a), z) for a in np.linspace(0, 2 * np.pi, 73)] for r, z in ((ri + .05, w * .62), (ri + .05, -w * .62), (ro - .07, -w * .62), (ro - .07, w * .62), (ri + .05, w * .62))], lambda i, k: HEAT if i == 0 else HEAT2 if i in (1, 3) else DARK, False, 20)
    for i in range(n):
        a0, a1 = (i + .06) * 2 * np.pi / n, (i + .94) * 2 * np.pi / n; am = (a0 + a1) / 2
        for sd in (1, -1):  # a cheek each side, leaving the track showing between them
            P = [A([r * np.cos(a), r * np.sin(a), 0]) for r, a in ((ri, a0 + .02), (ro, a0), (ro, am), (ro, a1), (ri, a1 - .02), (ri, am))]; P = A(P) + [0, 0, sd * w * .45]; n_ = A([0, 0, float(sd)]); prism(M, P if sd > 0 else P[::-1], n_, w * .55, shade(SLATE, .9 + .2 * ((i * 5) % 4) / 4), .018)
            for a in (a0 + .05, a1 - .05): stud(M, A([(ro - .06) * np.cos(a), (ro - .06) * np.sin(a), sd * w]), n_, .022, .012)
        R_ = A([[np.cos(am), -np.sin(am), 0], [np.sin(am), np.cos(am), 0], [0, 0, 1]])
        M.box(A([np.cos(am), np.sin(am), 0]) * (ro - .005), (.07, .50 if i % 3 else .30, .34), DARK if i % 3 else STEEL, .018, R_)
        if i % 3 == 0: M.box(A([np.cos(am), np.sin(am), 0]) * (ro + .035), (.05, .12, .18), HEAT, .01, R_)
    return M
def monolith_ramp():  # lies flat from its hinge, outwards along +X
    M = Mesh("monolith_ramp"); M.box((.90, -.035, 0), (1.80, .07, .98), SLATE, .014)
    for i in range(11): M.box((.12 + i * .158, .008, 0), (.05, .018, .84), DARK, .004)
    for z in (-.47, .47): M.box((.90, .02, z), (1.76, .05, .035), STEEL, .008)
    M.tube([(0, -.03, -.50), (0, -.03, 0), (0, -.03, .50)], .045, STEEL, 10); return M

# ---------- the race track ----------
def gate(name, light, light2):
    """What you race through: a bent steel frame 8 m across with a strip of light inside it, on two heavy feet."""
    M = Mesh(name); P = A([(-4.0, .0), (-4.25, 1.9), (-3.1, 3.75), (3.1, 3.75), (4.25, 1.9), (4.0, 0)]); q = A([0, 1.6])
    for a, b in zip(P, P[1:]):
        d = b - a; L = np.hypot(*d); t = np.arctan2(d[1], d[0]); R_ = A([[np.cos(t), -np.sin(t), 0], [np.sin(t), np.cos(t), 0], [0, 0, 1]]); c = (a + b) / 2; n = A([-d[1], d[0]]) / L; n = n if n @ (q - c) > 0 else -n
        M.box((*c, 0), (L + .06, .20, .34), DARK, .03, R_); M.box((*(c - n * .09), 0), (L - .30, .10, .24), STEEL, .02, R_); M.box((*(c + n * .105), 0), (L - .10, .03, .10), light, .006, R_)
        for z in (-.172, .172): M.box((*c, z), (L - .5, .035, .02), light2, .004, R_)
    for p in P[1:-1]: M.box((*p, 0), (.34, .34, .42), STEEL, .07, A([[.7071, -.7071, 0], [.7071, .7071, 0], [0, 0, 1]]))
    for x in (-4.0, 4.0): M.box((x, .14, 0), (.62, .30, .95), DARK, .06); M.box((x, .31, 0), (.40, .06, .66), STEEL, .02); [stud(M, A([x + i, .342, j]), A([0, 1., 0]), .03, .02) for i in (-.14, .14) for j in (-.25, .25)]
    return M
def cell(name, light, r):
    """A charge cell: a cut block of light in a steel cage. 1 m tall before scaling."""
    M = Mesh(name); w = np.linspace(0, 2 * np.pi, 7)[:-1]; ring = lambda R_, y: A([(R_ * np.cos(a), y, R_ * np.sin(a)) for a in w]); V = np.r_[ring(.20, -.22), ring(.20, .22), [(0, .42, 0)], [(0, -.42, 0)]]
    M.tri(V, [t for i in range(6) for j in [(i + 1) % 6] for t in ([i, 6 + i, 6 + j], [i, 6 + j, j], [6 + i, 12, 6 + j], [i, j, 13])], light, 10)
    for i, a in enumerate(w + np.pi / 6):
        if i % 2: continue
        u = A([np.cos(a), 0, np.sin(a)]); M.tube([u * .06 + [0, .50, 0], u * .27 + [0, .26, 0], u * .27 - [0, .26, 0], u * .06 - [0, .50, 0]], .028, STEEL, 6)
    for y in (-.5, .5): M.lathe([(.001, .05), (.08, .05), (.11, .0), (.08, -.05), (.001, -.05)], DARK, (0, y, 0), 8)
    return M

if __name__ == "__main__": write([blade(), trio_nose(), trio_mid(), trio_tail(), trio_link(), trio_hoop(), monolith(), monolith_ring(), monolith_ramp(), gate("gate", ICE, ICE2), gate("gate_start", AMBER, HEAT2), cell("cell", ICE, 1), cell("cell_high", AMBER, 1)])
