"""What every photo-measured toy needs: soft shapes, sheets of cloth, a skin pressed flat and painted, tufts, and the file for Godot.
Used by paddington_finish.py and waddle_finish.py. Axes are Godot's: +x is his right hand, +y up, -z his front; he is about 1 tall."""
import json, pathlib, re, struct
import numpy as np, cv2
from numba import njit
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from skimage.measure import marching_cubes
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "game/models/parts"
SIZE, STRIP = 2048, 256
FULL = SIZE - STRIP
A = np.array

def consts(script):
    src = (ROOT / "game/scripts" / script).read_text()
    return lambda n: A([float(v) for v in re.search(r"const %s := Vector3\(([^()]*)\)" % n, src).group(1).split(",")])
def turn(x, y, z):
    cx, cy, cz, sx, sy, sz = np.cos(x), np.cos(y), np.cos(z), np.sin(x), np.sin(y), np.sin(z)
    return A([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ A([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ A([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])

# ---------- shapes, as distances to their surface
_n = {}
def noise3(q, size, seed):
    if seed not in _n:
        g = ndi.gaussian_filter(np.random.default_rng(seed).normal(size=(40, 40, 40)), 1.0, mode="wrap")
        _n[seed] = g / (g.std() * 2)
    return ndi.map_coordinates(_n[seed], (np.atleast_2d(q) / size * 1.6).T % 40, order=1, mode="grid-wrap")
def ell(q, c, r):
    p = (q - A(c)) / A(r)
    k0 = np.linalg.norm(p, axis=1)
    return k0 * (k0 - 1) / (np.linalg.norm(p / A(r), axis=1) + 1e-9)
def cap(q, a, b, ra, rb):
    a, b = A(a, float), A(b, float)
    t = np.clip(((q - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    return np.linalg.norm(q - a - t[:, None] * (b - a), axis=1) - (ra + (rb - ra) * t)
def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)
def lumps(q, seed, k=1.0):
    return k * (0.0060 * noise3(q, 0.085, seed) + 0.0028 * noise3(q, 0.035, seed + 1))
def grad(fn, v, e=.0015):
    return np.stack([fn(v + A(d) * e) - fn(v - A(d) * e) for d in np.eye(3)], 1) / (2 * e)
def mesh_of(fn, lo, hi, step):
    lo, hi = A(lo, float), A(hi, float)
    ax = [np.arange(a, b + step, step) for a, b in zip(lo, hi)]
    g = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
    v, f, _, _ = marching_cubes(fn(g.reshape(-1, 3)).reshape(g.shape[:3]), 0, spacing=(step,) * 3)
    v = v + lo
    e = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0)
    cnt = np.maximum(np.bincount(e.ravel(), minlength=len(v)), 1)[:, None]
    for _ in range(6):  # even the triangles out, keeping them on the surface
        s = np.zeros_like(v); np.add.at(s, e[:, 0], v[e[:, 1]]); np.add.at(s, e[:, 1], v[e[:, 0]])
        v = v + (s / cnt - v) * .6
        for _ in range(2):
            g = grad(fn, v); v = v - g * (fn(v) / np.maximum((g * g).sum(1), .2))[:, None].clip(-step * .5, step * .5)
    f = clean(v, f)
    if (grad(fn, v[f].mean(1)) * cross(v, f)).sum() < 0: f = f[:, ::-1]
    return v, f
def cross(v, f): return np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
def clean(v, f):
    f = A(f, np.int64)
    return f[np.linalg.norm(cross(v, f), axis=1) > 1e-10]
def normals(v, f):
    # corners at the same spot (a sheet's join, a cone's tip) share one normal
    key = np.unique(np.round(v, 6), axis=0, return_inverse=True)[1].ravel()
    n = np.zeros((key.max() + 1, 3)); c = cross(v, f)
    for i in range(3): np.add.at(n, key[f[:, i]], c)
    n = n[key]
    return n / (np.linalg.norm(n, axis=1)[:, None] + 1e-12)

# ---------- cloth: a grid of points [round, along, xyz]
def grid(P, close=False, out=None):
    n, m = P.shape[:2]
    i, j = np.meshgrid(np.arange(n if close else n - 1), np.arange(m - 1), indexing="ij")
    a, b = (i * m + j).ravel(), (((i + 1) % n) * m + j).ravel()
    v = P.reshape(-1, 3)
    f = clean(v, np.concatenate([np.stack([a, b, b + 1], 1), np.stack([a, b + 1, a + 1], 1)]))
    if out is not None and (cross(v, f) * out(v[f].mean(1))).sum() < 0: f = f[:, ::-1]
    return v, f
def shell(P, thick, close=False, out=None):
    """A sheet with a thickness: outside, inside, and the edges turned over."""
    v, f = grid(P, close, out)
    inner = v - normals(v, f) * (thick if np.isscalar(thick) else np.asarray(thick).reshape(-1, 1))
    k = len(v); fs = [f, f[:, ::-1] + k]
    e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
    key = np.unique(np.round(v, 6), axis=0, return_inverse=True)[1].ravel()
    ek = np.sort(key[e], 1); _, inv, cnt = np.unique(ek, axis=0, return_inverse=True, return_counts=True)
    b = e[cnt[inv.ravel()] == 1]
    fs += [np.stack([b[:, 1], b[:, 0], b[:, 0] + k], 1), np.stack([b[:, 1], b[:, 0] + k, b[:, 1] + k], 1)]
    v = np.concatenate([v, inner])
    return v, clean(v, np.concatenate(fs)), k
def tube(path, r, n=6):
    p = A(path, float); d = np.gradient(p, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]
    up = A([.3, .1, 1.0]); s = np.cross(d, up); s /= np.linalg.norm(s, axis=1)[:, None]; t = np.cross(s, d)
    r = np.broadcast_to(r, len(p))
    a = np.arange(n) * 2 * np.pi / n
    P = p[None] + (np.cos(a)[:, None, None] * s + np.sin(a)[:, None, None] * t) * r[None, :, None]
    c = cKDTree(p)
    v, f = grid(P, True, lambda q: q - p[c.query(q)[1]])
    k = len(v); e = [i * len(p) for i in range(n)]; g = [i * len(p) + len(p) - 1 for i in range(n)]
    ends = [(e[0], e[i + 1], e[i]) for i in range(1, n - 1)] + [(g[0], g[i], g[i + 1]) for i in range(1, n - 1)]
    ends = A(ends); cc = cross(v, ends); want = np.where(np.arange(len(ends))[:, None] < n - 2, -d[0], d[-1])
    bad = (cc * want).sum(1) < 0; ends[bad] = ends[bad][:, ::-1]
    return v, np.concatenate([f, ends])
def join(*ms):
    vs, fs, k = [], [], 0
    for v, f in ms: vs.append(v); fs.append(f + k); k += len(v)
    return np.concatenate(vs), np.concatenate(fs)

# ---------- cloth off the photos: brightness detail only, with the lamp's own light and shade taken out
def photo(path): return cv2.imread(str(ROOT / "photos" / path))
def detail(im, sigma, mask=None):
    g = np.log(cv2.cvtColor(im, cv2.COLOR_BGR2GRAY).astype(np.float32) + 6)
    if mask is None: return g - cv2.GaussianBlur(g, (0, 0), sigma)
    m = mask.astype(np.float32) + 1e-4
    return (g - cv2.GaussianBlur(g * m, (0, 0), sigma) / cv2.GaussianBlur(m, (0, 0), sigma)) * (mask > .5)
def tile(jobs, size=640, patch=40, count=800, seed=1, hard=.5, mirror=True):
    """A piece of cloth that repeats: patches of the photos laid over each other. jobs: [(detail, (x0, y0, x1, y1), zoom)]."""
    r = np.random.default_rng(seed)
    cuts = []
    for d, (x0, y0, x1, y1), z in jobs:
        c = d[y0:y1, x0:x1]
        cuts.append(cv2.resize(c, None, fx=z, fy=z, interpolation=cv2.INTER_CUBIC) if z != 1 else c)
    best, val = np.full((size, size), -9, np.float32), np.zeros((size, size), np.float32)
    yy, xx = np.mgrid[-patch:patch, -patch:patch] + .5
    fall = 1 - np.hypot(xx, yy) / patch
    for i in range(count):
        d = cuts[i % len(cuts)]
        a, b = int(r.integers(0, d.shape[1] - 2 * patch + 1)), int(r.integers(0, d.shape[0] - 2 * patch + 1))
        c = d[b:b + 2 * patch, a:a + 2 * patch]
        c = (c - np.median(c)) / (d.std() * .4 + c.std() * .6)
        if mirror and r.random() < .5: c = c[:, ::-1]
        ys, xs = (np.arange(2 * patch) + r.integers(size)) % size, (np.arange(2 * patch) + r.integers(size)) % size
        s = np.minimum(fall * 1.6, .8) + hard * .5 * cv2.GaussianBlur(c, (0, 0), 1.2)
        s = np.where(fall < .02, -9, s)
        k = np.ix_(ys, xs)
        t = np.clip((s - best[k]) / .12 + .5, 0, 1)
        val[k] = val[k] * (1 - t) + c * t
        best[k] = np.maximum(best[k], s)
    val = val - ndi.gaussian_filter(val, 16, mode="wrap")  # no patches lighter than others
    return (val - val.mean()) / val.std()
def wrap(t, q, n, scale):
    """The tile laid on from three sides; scale is pixels of tile per unit of toy."""
    w = np.abs(n) ** 6; w /= w.sum(1)[:, None] + 1e-9
    k = len(t)
    pick = lambda a, b: ndi.map_coordinates(t, [(-b * scale) % k, (a * scale) % k], order=1, mode="grid-wrap")
    s = pick(q[:, 2] + .31, q[:, 1]) * w[:, 0] + pick(q[:, 0] + .17, q[:, 2]) * w[:, 1] + pick(q[:, 0], q[:, 1]) * w[:, 2]
    return s / np.sqrt((w * w).sum(1))
def look(im, x, y): return ndi.map_coordinates(im, [y, x], order=1, mode="nearest")
def ramp(t, deep, mid, tip):
    t = np.clip(t, -1, 1)[:, None]
    deep, mid, tip = A(deep), A(mid), A(tip)
    return np.where(t < 0, mid + (deep - mid) * -t, mid + (tip - mid) * t)
def dense(p, step=.0012):
    p = A(p, float)
    return np.concatenate([np.linspace(a, b, max(int(np.linalg.norm(b - a) / step), 2)) for a, b in zip(p[:-1], p[1:])])
def curve(p, n=40):
    from scipy.interpolate import CubicSpline
    p = A(p, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    return CubicSpline(t, p)(np.linspace(0, t[-1], n))

@njit
def raster(px, f, att, img, own, tag):
    H, W = own.shape
    for t in range(len(f)):
        a, b, c = px[f[t, 0]], px[f[t, 1]], px[f[t, 2]]
        den = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(den) < 1e-9: continue
        for y in range(max(0, int(min(a[1], b[1], c[1]) - 1)), min(H - 1, int(max(a[1], b[1], c[1]) + 1)) + 1):
            for x in range(max(0, int(min(a[0], b[0], c[0]) - 1)), min(W - 1, int(max(a[0], b[0], c[0]) + 1)) + 1):
                u = ((x + .5 - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y + .5 - a[1])) / den
                w = ((b[0] - a[0]) * (y + .5 - a[1]) - (x + .5 - a[0]) * (b[1] - a[1])) / den
                if u >= -1e-4 and w >= -1e-4 and u + w <= 1.0001:
                    own[y, x] = tag
                    for k in range(att.shape[1]):
                        img[y, x, k] = att[f[t, 0], k] * (1 - u - w) + att[f[t, 1], k] * u + att[f[t, 2], k] * w
@njit
def closed_in(p, n, idx, ptr, sp, sn, sa, R):
    """How much of the sky over each corner is taken up by the rest of him."""
    o = np.zeros(len(p))
    for i in range(len(p)):
        s = 0.0
        for k in range(ptr[i], ptr[i + 1]):
            j = idx[k]
            dx, dy, dz = sp[j, 0] - p[i, 0], sp[j, 1] - p[i, 1], sp[j, 2] - p[i, 2]
            r2 = dx * dx + dy * dy + dz * dz
            r = np.sqrt(r2) + 1e-9
            c1 = (dx * n[i, 0] + dy * n[i, 1] + dz * n[i, 2]) / r
            c2 = -(dx * sn[j, 0] + dy * sn[j, 1] + dz * sn[j, 2]) / r
            if c1 > .05 and c2 > 0:
                s += c1 * c2 * sa[j] / (np.pi * r2 + sa[j]) * (1 - r / R)
        o[i] = s
    return o

class Toy:
    def __init__(self, name, joints, rest={}, split=(), loose={}):
        self.name, self.at, self.rest, self.split, self.loose = name, joints, rest, split, loose
        self.pieces, self.tufts = [], []
    def add(self, part, mesh, paint, big=1.0, key=None, inside=.35):
        v, f = mesh[:2]; dull = mesh[2] if len(mesh) > 2 else len(v)  # from this corner on it's the inside of a sheet: less picture for it
        self.pieces.append({"part": part, "v": v, "f": A(f, np.int64), "n": normals(v, f), "paint": paint, "big": big, "dull": dull, "inside": inside, "key": key or paint.__name__})
        print("  %-8s %-10s %5d triangles" % (part, key or paint.__name__, len(f)))
    def world(self, part, v): return v @ self.rest.get(part, np.eye(3)).T + self.at[part]
    def shade(self, part, v, n):
        """1 in the open .. 0 tucked away, on the standing toy."""
        R = .16
        if not hasattr(self, "_s"):
            self._s = []
            r = np.random.default_rng(5)
            for p in self.pieces:
                c = cross(p["v"], p["f"]); a = np.linalg.norm(c, axis=1) / 2
                m = max(int(a.sum() / .00006), 40)
                t = r.choice(len(a), m, p=a / a.sum()); b = r.dirichlet((1, 1, 1), m)
                q = (p["v"][p["f"][t]] * b[..., None]).sum(1); k = c[t] / (np.linalg.norm(c[t], axis=1)[:, None] + 1e-12)
                q, k = self.world(p["part"], q), k @ self.rest.get(p["part"], np.eye(3)).T
                for s in ((1, -1) if p["part"] in self.split else (1,)):
                    self._s.append((p["part"], q * [s, 1, 1], k * [s, 1, 1], np.full(m, a.sum() / m)))
        use = [s for s in self._s if s[0] != self.loose.get(part)]
        sp, sn, sa = (np.concatenate([s[i] for s in use]) for i in (1, 2, 3))
        w, m = self.world(part, v), n @ self.rest.get(part, np.eye(3)).T
        near = cKDTree(sp).query_ball_point(w + m * .003, R)
        ptr = np.r_[0, np.cumsum([len(x) for x in near])].astype(np.int64)
        o = closed_in(w + m * .003, m, np.concatenate([A(x, np.int64) for x in near] + [np.zeros(0, np.int64)]), ptr, sp, sn, sa, R)
        floor = .30 * np.clip(-m[:, 1] * .8 + .2, 0, 1) * np.clip(1 - w[:, 1] / .22, 0, 1)
        return np.clip(1 - 1.25 * o - floor, 0, 1)
    def room(self): return FULL
    def swatched(self): pass  # foekit.py: bits of plain stuff that share a square of the picture
    def press(self):
        AX = A([[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]], float)
        UVW = {0: (2, 1, -1), 1: (2, 1, 1), 2: (0, 2, 1), 3: (0, 2, -1), 4: (0, 1, 1), 5: (0, 1, -1)}
        self.charts = []
        for pi, p in enumerate(self.pieces):
            v, f, n = p["v"], p["f"], p["n"]
            fc = cross(v, f); fc /= np.linalg.norm(fc, axis=1)[:, None] + 1e-12
            hid = (f >= p["dull"]).all(1)
            lab = (fc @ AX.T).argmax(1) + 6 * hid
            key = np.unique(np.round(v, 6), axis=0, return_inverse=True)[1].ravel()
            e = np.sort(key[np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])], axis=1)
            ek = e[:, 0] * len(v) + e[:, 1]; fid = np.tile(np.arange(len(f)), 3)
            o = np.argsort(ek, kind="stable"); same = ek[o][1:] == ek[o][:-1]
            I, J = fid[o][:-1][same], fid[o][1:][same]
            for it in range(40):
                ok = lab[I] == lab[J]
                k, comp = connected_components(coo_matrix((np.ones(ok.sum()), (I[ok], J[ok])), shape=(len(f),) * 2), directed=False)
                size = np.bincount(comp); small = size[comp] < 25
                if not small.any() or it == 39: break
                cand = np.concatenate([np.stack([I, J], 1), np.stack([J, I], 1)])
                cand = cand[(comp[cand[:, 0]] != comp[cand[:, 1]]) & small[cand[:, 0]] & (size[comp[cand[:, 1]]] >= size[comp[cand[:, 0]]])]
                cand = cand[(fc[cand[:, 0]] * AX[lab[cand[:, 1]] % 6]).sum(1) > .12]
                cand = cand[(lab[cand[:, 0]] < 6) == (lab[cand[:, 1]] < 6)]
                if not len(cand): break
                lab[cand[:, 0]] = lab[cand[:, 1]]
            for c in range(k):
                fs, a = f[comp == c], lab[np.argmax(comp == c)]; dim = p["inside"] if a > 5 else 1; a = a % 6
                i, j, s = UVW[a]
                vs, inv = np.unique(fs, return_inverse=True)
                uv = np.stack([v[vs, i] * s, v[vs, j]], 1)
                big = p["big"](a) if callable(p["big"]) else p["big"]
                big = big * dim
                self.charts.append({"p": pi, "vs": vs, "f": inv.reshape(-1, 3), "uv": (uv - uv.min(0)) * big, "wh": np.ptp(uv, axis=0) * big})
        self.swatched()
        PAD = 5
        def pack(scale):
            x = y = row = 0
            for c in sorted((c for c in self.charts if "sw" not in c), key=lambda c: -c["wh"][1]):
                w, h = np.ceil(c["wh"] * scale).astype(int) + PAD
                if x + w > SIZE: x, y, row = 0, y + row, 0
                if w > SIZE or y + h > self.room(): return False
                c["at"] = (x + PAD / 2, y + PAD / 2); x += w; row = max(row, h)
            return True
        lo, hi = 100.0, 6000.0
        while hi - lo > 5:
            m = (lo + hi) / 2
            if pack(m): lo = m
            else: hi = m
        pack(lo); self.lo = lo
        print("  charts %d, %.2f mm of toy per pixel" % (len(self.charts), 1000 / lo))
    def paint(self, bump=1.0):
        self.press(); lo = self.lo
        img, own = np.zeros((SIZE, SIZE, 7), np.float32), np.full((SIZE, SIZE), -1, np.int32)
        for p in self.pieces: p["ao"] = self.shade(p["part"], p["v"], p["n"])
        for c in self.charts:
            p = self.pieces[c["p"]]; px = c["uv"] * lo; px[:, 1] = c["wh"][1] * lo - px[:, 1]
            c["px"] = px + c["at"]
            raster(c["px"], c["f"].astype(np.int64), np.concatenate([p["v"][c["vs"]], p["n"][c["vs"]], p["ao"][c["vs"], None]], 1).astype(np.float32), img, own, c["p"])
        rgb, high = np.zeros((SIZE, SIZE, 3), np.float32), np.zeros((SIZE, SIZE), np.float32)
        for pi, p in enumerate(self.pieces):
            m = own == pi
            if not m.any(): continue
            a = img[m].astype(np.float64); n = a[:, 3:6] / (np.linalg.norm(a[:, 3:6], axis=1)[:, None] + 1e-9)
            col, h = p["paint"](a[:, :3], n)
            ao = .42 + .58 * a[:, 6]
            rgb[m] = col * np.stack([ao ** .92, ao, ao ** 1.05], 1); high[m] = h
        mask = own >= 0
        def spread(a, mask):
            a, mask = a.copy(), mask.copy()
            for _ in range(5):
                k = np.ones((3, 3), np.float32); w = cv2.filter2D(mask.astype(np.float32), -1, k, borderType=cv2.BORDER_CONSTANT)
                s = cv2.filter2D(a * (mask[..., None] if a.ndim == 3 else mask), -1, k, borderType=cv2.BORDER_CONSTANT)
                new = ~mask & (w > 0); a[new] = s[new] / (w[new][:, None] if a.ndim == 3 else w[new]); mask |= new
            return a
        self.rgb, self.high = spread(rgb, mask), spread(high, mask)
        self.alpha = np.ones((SIZE, SIZE), np.float32); self.bump = bump
        self.rgb[FULL:] = .5; self.alpha[FULL:] = 0; self.high[FULL:] = 0
    def bunches(self, slot, ramps, n=17, length=(48, 86), width=(6.2, 8.6), curl=.5, seed=3):
        """Draws a row of little bunches of threads on the strip under the skin; slot 0 or 1. Returns their places."""
        CW, CH = 114, 116; r = np.random.default_rng(seed); g = cv2.GaussianBlur(np.random.default_rng(4).normal(size=(200, 200)).astype(np.float32), (0, 0), .9); g /= g.std()
        yy, xx = np.mgrid[0:CH, 0:CW] + .5; cells = []
        for i in range(n):
            val, hgt, al = (np.zeros((CH, CW), np.float32) for _ in range(3))
            fan, lean, k = r.uniform(.35, .8), r.uniform(-.3, .3), r.integers(7, 10)
            for j in r.permutation(k):
                x0, y0 = CW / 2 + (j / (k - 1) - .5) * CW * .56 + r.uniform(-4, 4), CH - r.uniform(2, 34)
                a, L, bend, w0 = (j / (k - 1) - .5) * fan * 2 + lean + r.uniform(-.45, .45), r.uniform(*length), r.uniform(-.75, .75), r.uniform(*width)
                t = np.linspace(0, 1, 44)
                ang = a + bend * t ** 1.6 + (r.uniform(1.4, 3.6) * r.choice([-1, 1]) * np.clip(t - .62, 0, 1) * 2.2 if r.random() < curl else 0)
                px, py = np.clip(x0 + np.cumsum(np.sin(ang)) * L / 44, 9, CW - 9), np.clip(y0 - np.cumsum(np.cos(ang)) * L / 44, 9, CH)
                w = w0 * (.80 + .28 * np.sin(t * 2.6)) * np.where(t > .8, 1 - .38 * ((t - .8) / .2) ** 2, 1)
                q = np.sqrt((xx[..., None] - px) ** 2 + (yy[..., None] - py) ** 2) / w
                b = q.argmin(-1); q = np.take_along_axis(q, b[..., None], -1)[..., 0]
                G = lambda: g[r.integers(60):, r.integers(60):][:CH, :CW]
                fz = q + .16 * G(); inside = np.clip((1 - fz) * w0 * .55, 0, 1); up = np.sqrt(np.clip(1 - np.minimum(fz, 1) ** 2, 0, 1)); tt = t[b]
                v = -1.05 + 1.33 * up ** .8 + .32 * tt - .35 * (1 - tt) ** 2 + .13 * G() + r.uniform(-.10, .10)
                val = val * (1 - inside) + v * inside; hgt = hgt * (1 - inside) + (up * .0032 + .0012 * tt) * inside; al = np.maximum(al, inside)
            ox, oy = 4 + i * (CW + 6), FULL + 6 + slot * (CH + 8)
            ram = ramps[i % len(ramps)]
            col = ramp(val.ravel(), *ram).reshape(CH, CW, 3); col = np.where(al[..., None] > 0, col, A(ram[1]))
            self.rgb[oy - 3:oy + CH + 3, ox - 3:ox + CW + 3] = A(ram[1])
            self.rgb[oy:oy + CH, ox:ox + CW], self.alpha[oy:oy + CH, ox:ox + CW], self.high[oy:oy + CH, ox:ox + CW] = col, al, hgt
            cells.append((ox, oy))
        return cells
    def plant(self, part, key, count, size, cells, flow, where=None, seed=11, flat=1.0, aspect=.49):
        """Stands bunches up on a piece. flow(q, n): which way they lie. where(v, n): which spots may have one; cells(v): which bunches."""
        r = np.random.default_rng(seed); CW, CH = 114, 116
        ps = [p for p in self.pieces if p["part"] == part and p["key"] == key]
        P = ps[0]; v, f, n = P["v"], P["f"], P["n"]
        area = np.linalg.norm(cross(v, f), axis=1)
        t = r.choice(len(f), count * 14, p=area / area.sum()); b = r.dirichlet((1, 1, 1), len(t))
        p, m = (v[f[t]] * b[..., None]).sum(1), (n[f[t]] * b[..., None]).sum(1)
        m /= np.linalg.norm(m, axis=1)[:, None] + 1e-9
        ok = self.shade(part, p, m) > .30
        if where is not None: ok &= where(p, m)
        p, m = p[ok], m[ok]
        keep, cell, rad = [], {}, np.sqrt(area.sum() / 2 / count) * .62
        for i, q in enumerate(p):
            g = tuple((q // rad).astype(int))
            near = [j for dx in (-1, 0, 1) for dy in (-1, 0, 1) for dz in (-1, 0, 1) for j in cell.get((g[0] + dx, g[1] + dy, g[2] + dz), ())]
            if all(((p[j] - q) ** 2).sum() > rad * rad for j in near): keep.append(i); cell.setdefault(g, []).append(i)
            if len(keep) >= count: break
        p, m = p[keep], m[keep]
        q = p + self.at[part]
        fl = flow(q, m) + np.stack([noise3(q, .13, 101 + i) for i in range(3)], 1) * .8
        fl -= m * (fl * m).sum(1)[:, None]; fl /= np.linalg.norm(fl, axis=1)[:, None] + 1e-9
        a = r.normal(0, .55, len(p))[:, None]; fl = fl * np.cos(a) + np.cross(m, fl) * np.sin(a)
        side, sz, ao = np.cross(fl, m), size * r.uniform(.82, 1.2, len(p)), .42 + .58 * self.shade(part, p, m)
        cs = cells(p) if callable(cells) else [cells] * len(p)
        vs, ns, uv, col, fs = [], [], [], [], []
        for i in range(len(p)):
            ox, oy = cs[i][r.integers(len(cs[i]))]; flip = r.random() < .5; L, W = sz[i], sz[i] * aspect; lift = r.uniform(.6, 1.7) * flat * size / .045
            sag = side[i] * r.uniform(-.18, .18) * L; base = len(vs)
            for j, (al, h) in enumerate(((-.42, -.003), (.12, .0125 * lift), (.58, .0165 * lift))):
                for s in (-1, 1):
                    vs.append(p[i] + fl[i] * al * L + side[i] * s * W + m[i] * h + sag * j * .5)
                    e = m[i] * .85 + fl[i] * .18 * (j - .6) + side[i] * s * .30; ns.append(e / np.linalg.norm(e))
                    uv.append(((ox + (CW - 1 if (s > 0) != flip else 0) + .5) / SIZE, (oy + CH * (1 - j / 2) - .5) / SIZE))
                    k = (.70, .94, 1.0)[j] * ao[i]; col.append((k, k * .995, k * .97))
            for j in (0, 2): fs += [(base + j, base + j + 2, base + j + 1), (base + j + 1, base + j + 2, base + j + 3)]
        vs, ns, fs = A(vs), A(ns), A(fs)
        bad = (cross(vs, fs) * ns[fs[:, 0]]).sum(1) < 0; fs[bad] = fs[bad][:, ::-1]
        self.tufts.append((part, vs, ns, A(uv), A(col), fs))
    def write(self, extra=None):
        gx, gy = cv2.Sobel(self.high, cv2.CV_32F, 1, 0, scale=.125) * self.lo * self.bump, cv2.Sobel(self.high, cv2.CV_32F, 0, 1, scale=.125) * self.lo * self.bump
        gx[FULL:] *= .7; gy[FULL:] *= .7
        nz = np.stack([-gx, gy, np.ones_like(gx)], 2); nz /= np.linalg.norm(nz, axis=2)[..., None]
        to8 = lambda a: np.clip(a * 255 + .5, 0, 255).astype(np.uint8)
        cv2.imwrite(str(OUT / (self.name + "_skin.webp")), np.dstack([to8(self.rgb)[..., ::-1], to8(self.alpha)]), [cv2.IMWRITE_WEBP_QUALITY, 95])
        cv2.imwrite(str(OUT / (self.name + "_bump.webp")), to8(nz * .5 + .5)[..., ::-1], [cv2.IMWRITE_WEBP_QUALITY, 96])
        for s, base in (("_skin", "sheepy_skin"), ("_bump", "sheepy_bump")):  # Godot's import settings, as Sheepy's
            t = OUT / (self.name + s + ".webp.import")
            if not t.exists():
                src = (OUT / (base + ".webp.import")).read_text()
                t.write_text("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[deps]\n\nsource_file=\"res://models/parts/%s%s.webp\"\n\n" % (self.name, s) + src[src.index("[params]"):])
        blob, views, acc, meshes, nodes = bytearray(), [], [], [], []
        def put(a, kind, comp, bounds=False):
            a = np.ascontiguousarray(a)
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes}); blob.extend(a.tobytes()); blob.extend(b"\0" * (-len(blob) % 4))
            d = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind}
            if bounds: d.update(min=a.min(0).tolist(), max=a.max(0).tolist())
            acc.append(d); return len(acc) - 1
        def add(name, v, n, uv, f, col=None):
            a = {"POSITION": put(v.astype("<f4"), "VEC3", 5126, True), "NORMAL": put(n.astype("<f4"), "VEC3", 5126), "TEXCOORD_0": put(uv.astype("<f4"), "VEC2", 5126)}
            if col is not None: a["COLOR_0"] = put(np.concatenate([col, np.ones((len(col), 1))], 1).astype("<f4"), "VEC4", 5126)
            meshes.append({"name": name, "primitives": [{"attributes": a, "indices": put(f.astype("<u4").ravel(), "SCALAR", 5125)}]}); nodes.append({"name": name, "mesh": len(meshes) - 1})
        total = 0
        for part in dict.fromkeys(p["part"] for p in self.pieces):
            vs, ns, uvs, fs, k = [], [], [], [], 0
            for c in self.charts:
                p = self.pieces[c["p"]]
                if p["part"] != part: continue
                vs.append(p["v"][c["vs"]]); ns.append(p["n"][c["vs"]]); uvs.append(c["px"] / SIZE); fs.append(c["f"] + k); k += len(c["vs"])
            add(part, *(np.concatenate(z) for z in (vs, ns, uvs, fs))); a = sum(map(len, fs)); b = 0
            tt = [t for t in self.tufts if t[0] == part]
            if tt:
                off = np.r_[0, np.cumsum([len(t[1]) for t in tt])]
                fa = np.concatenate([t[5] + o for t, o in zip(tt, off)]); b = len(fa)
                add(part + "_tufts", *(np.concatenate([t[i] for t in tt]) for i in (1, 2, 3)), fa, np.concatenate([t[4] for t in tt]))
            total += (a + b) * (2 if part in self.split else 1)
            print("  %-8s %5d + %5d tufts" % (part, a, b))
        js = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
        js += b" " * (-len(js) % 4)
        (OUT / (self.name + "_toy.glb")).write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(blob)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
        print("  all of him: %d triangles" % total)
