"""The tools the toys' weapons are modelled with (sheepy_arms.py, retro_arms.py).
Shapes are written as (f, u): f forward along the weapon, u up; x is to the side. The paw is at the origin, for a toy 1 tall.
What arsenal.gd's shader needs rides on each corner: colour, how worn (outside edges) or grimy (inside corners) it is
in the colour's alpha, how much of a metal it is in UV.x and how much it glows in UV.y."""
import json, pathlib, struct
import numpy as np
from scipy.spatial import cKDTree
PARTS = pathlib.Path(__file__).resolve().parent.parent / "game/models/parts"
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

def write(out, P, more=None):
    blob, views, acc, meshes, nodes = bytearray(), [], [], [], []
    def put(a, kind, comp, bounds=False):
        a = np.ascontiguousarray(a); views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes}); blob.extend(a.tobytes()); blob.extend(b"\0" * (-len(blob) % 4))
        q = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind}
        if bounds: q.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        acc.append(q); return len(acc) - 1
    for name, (v, n, c, m) in [(k, p.done()) for k, p in P.items()] + (more or []):
        al, ix, inv = np.unique(np.round(np.c_[v, n, c, m], 5), axis=0, return_index=True, return_inverse=True); v, n, c, m = v[ix], n[ix], c[ix], m[ix]; f = inv.ravel()
        a = {"POSITION": put(v.astype("<f4"), "VEC3", 5126, True), "NORMAL": put(n.astype("<f4"), "VEC3", 5126), "TEXCOORD_0": put(m.astype("<f4"), "VEC2", 5126), "COLOR_0": put(c.astype("<f4"), "VEC4", 5126)}
        meshes.append({"name": name, "primitives": [{"attributes": a, "indices": put(f.astype("<u4"), "SCALAR", 5125)}]}); nodes.append({"name": name, "mesh": len(meshes) - 1}); print("%-20s %6d triangles" % (name, len(f) // 3))
    js = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode(); js += b" " * (-len(js) % 4)
    (PARTS / out).write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(blob)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
