"""What foes.py builds the enemy soldiers with, on top of toykit: fur combed along any flow, cloth, leather and steel,
eyes with lids, straps laid over a body, crisp-edged gear, and one picture shared by every piece.
Axes are Godot's: +x his right hand, +y up, -z his front. A soldier is about 1 tall to the top of his skull."""
from functools import lru_cache
from concurrent.futures import ThreadPoolExecutor
import os, subprocess, sys
import trimesh
from toykit import *
import toykit

# ---------- shapes
def smax(a, b, k): return -smin(-a, -b, k)
def rbox(q, c, h, r=.008):
    d = np.abs(q - A(c)) - (A(h) - r)
    return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(1), 0) - r
def both(q): return q * [0, 1, 1] + np.abs(q) * [1, 0, 0]
def chain(q, pts, rs, k=.02):
    d = None
    for (a, b, ra, rb) in zip(pts[:-1], pts[1:], rs[:-1], rs[1:]):
        e = cap(q, a, b, ra, rb); d = e if d is None else smin(d, e, k)
    return d
def onto(fn, p, up=0.):
    """Points moved onto the surface, then lifted off it by `up`."""
    p = A(p, float).reshape(-1, 3)
    for _ in range(12):
        g = grad(fn, p); p = p - g * (fn(p) / np.maximum((g * g).sum(1), .05))[:, None].clip(-.03, .03)
    g = grad(fn, p); return p + g / (np.linalg.norm(g, axis=1)[:, None] + 1e-9) * up
def front(fn, x, y, back=False):
    z = np.linspace(-.6, .6, 1201) * (-1 if back else 1); d = fn(np.stack([np.full(1201, x), np.full(1201, y), z], 1)); return A([x, y, z[np.argmax(d < 0)]])
def flip(m): return (m[0] * [-1, 1, 1], m[1][:, ::-1]) + tuple(m[2:])
def pair(m): return join(m[:2], flip(m[:2]))
def step(d, w): return np.clip(d / w + .5, 0, 1)
def bell(d, w): return np.exp(-(d / w) ** 2)

# ---------- crisp gear: every triangle has corners of its own, so that edges stay edges
def crisp(v, f, crease=40):
    v, f = A(v, float), A(f, int); t = v[f]; c = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); L = np.linalg.norm(c, axis=1); f, t, c, L = (a[L > 1e-12] for a in (f, t, c, L))
    u = c / L[:, None]; key = np.unique(np.round(v, 6), axis=0, return_inverse=True)[1].ravel(); at = {}
    for i, r in enumerate(f):
        for k in r: at.setdefault(key[k], []).append(i)
    n = np.zeros((len(f), 3, 3)); cc = np.cos(np.radians(crease))
    for i, r in enumerate(f):
        for j, k in enumerate(r):
            g = A(at[key[k]]); g = g[u[g] @ u[i] >= cc]; w = c[g].sum(0); n[i, j] = w / max(np.linalg.norm(w), 1e-12)
    return t.reshape(-1, 3), np.arange(len(f) * 3).reshape(-1, 3), n.reshape(-1, 3)
def outward(v, f):
    t = v[f]; return f[:, ::-1] if np.einsum("ij,ij->i", t[:, 0] - v.mean(0), np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])).sum() < 0 else f
def block(c, h, bevel=.006, rot=np.eye(3), taper=1.0):
    """A box with its edges taken off. taper: how much narrower the bottom is."""
    pts = []
    for sx in (1, -1):
        for sy in (1, -1):
            for sz in (1, -1):
                for a in range(3):
                    p = A([sx, sy, sz], float) * h; s = A([sx, sy, sz]); p -= s * bevel; p[a] += s[a] * bevel
                    if sy < 0: p[[0, 2]] *= taper
                    pts.append(p)
    hull = trimesh.convex.convex_hull(A(pts)); v, f = A(hull.vertices), A(hull.faces); f = outward(v, f)
    return v @ A(rot).T + A(c), f
def hull(pts):
    h = trimesh.convex.convex_hull(A(pts, float)); v, f = A(h.vertices), A(h.faces); return v, outward(v, f)
def turned(prof, segs=16, squash=(1, 1), close=True):
    """Turned on a lathe round y: (radius, height) pairs."""
    p = A(prof, float); a = np.arange(segs) * 2 * np.pi / segs
    P = np.stack([np.cos(a)[:, None] * p[None, :, 0] * squash[0], np.broadcast_to(p[None, :, 1], (segs, len(p))), np.sin(a)[:, None] * p[None, :, 0] * squash[1]], 2)
    v, f = grid(P, True); t = v[f]; c = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    return v, (f[:, ::-1] if np.einsum("ij,ij->i", t[:, 0], c).sum() < 0 else f)
def move(m, at=(0, 0, 0), rot=np.eye(3), scl=1.): return (m[0] * scl @ A(rot).T + A(at), m[1])
def plate(fn, pts, up=.006, thick=.006):
    """A strap or a panel: a grid of points [across, along] laid on a body."""
    P = A(pts, float); s = P.shape; Q = onto(fn, P.reshape(-1, 3), up).reshape(s); v, f, k = shell(Q, thick, out=lambda q: grad(fn, q)); return v, f
def strap(fn, path, width, up=.005, thick=.006, n=14, across=3):
    p = curve(path, n) if len(path) > 2 else np.linspace(path[0], path[-1], n); p = onto(fn, p); t = np.gradient(p, axis=0); g = grad(fn, p); s = np.cross(t, g); s /= np.linalg.norm(s, axis=1)[:, None]
    return plate(fn, np.stack([p + s * w * width / 2 for w in np.linspace(-1, 1, across)]), up, thick)

SW, SW_ROW, SW_TALL = 108, 18, 2 * 112  # small squares of plain stuff (steel, straps, leather) that any number of bits can share
def plain(paint): paint.sw = True; return paint
# ---------- surfaces. Each gives colour, height and what may be dyed: (coat, underside, cloth)
def _fine(q, size, seed): return noise3(q + seed * .37, size, seed)
def comb(q, n, flow, L=.020, size=.0024, seed=21, k=13):
    """Strands: fine noise smeared along the way the hair lies."""
    d = flow - n * (flow * n).sum(1)[:, None]; d = d + np.stack([noise3(q, .05, 31 + i) for i in range(3)], 1) * .30; d = d / (np.linalg.norm(d, axis=1)[:, None] + 1e-9)
    s = 0
    for w in np.linspace(-.5, .5, k): s = s + noise3(q + d * w * L, size, seed)
    return s / (k ** .5 * .5 + .001) * .62
def dye(m, which): z = np.zeros((len(m), 3)); z[:, which] = m; return z
def grey(v): return np.repeat(np.clip(v, .01, 1.)[:, None], 3, 1)
def fur(q, n, flow, L=.022, size=.0024, dark=1.0, seed=21):
    a = comb(q, n, flow, L, size, seed); b = comb(q, n, flow, L * 1.9, size * 2.8, seed + 1, 7)
    v = .74 + .135 * a + .095 * b + .05 * noise3(q, .09, 41)
    return v * dark, a * .0009 + b * .0013
def weave(q, n, creases=1.0):
    """Drill cloth: a slanting rib, soft creases, faded where it rubs."""
    f = noise3(q * [1, .55, 1], .055, 51); g = noise3(q * [1.6, .8, 1.6], .026, 52); r = _fine(q, .0042, 53)
    w = np.abs(n) ** 4; w /= w.sum(1)[:, None]; a = (q[:, 0] + q[:, 2]) * (w[:, 0] + w[:, 2]) + q[:, 0] * w[:, 1]; rib = np.sin((a + q[:, 1] * .8) * 2 * np.pi / .0058)
    ridge = (1 - np.abs(f)) ** 3 * .8 + (1 - np.abs(g)) ** 4 * .4
    return .70 + creases * (.16 * f + .08 * g + .05 * ridge) + .045 * r + .030 * rib, creases * (.0042 * f + .0022 * g + .0012 * ridge) + .00022 * rib + .0002 * r
def dirt(q, y0=.30, k=.45):
    return np.clip(1 - (q[:, 1] - .02) / y0, 0, 1) ** 1.3 * k * np.clip(.7 + .7 * noise3(q, .05, 61), 0, 1.3)
MUD = A([.235, .195, .150])
def muddy(rgb, m, d): return rgb * (1 - d[:, None]) + MUD * d[:, None], m * (1 - d[:, None])
@lru_cache(None)
def hide(tone=(.13, .095, .075), scuff=.5, seed=71):
    def paint(q, n):
        a, b = noise3(q, .030, seed), _fine(q, .0060, seed + 1); s = np.clip(noise3(q, .014, seed + 2) - .55, 0, 1) * scuff
        return A(tone) * (1 + .30 * a + .22 * b)[:, None] + A([.34, .27, .21]) * s[:, None], .0010 * a + .0006 * b - .0006 * s, np.zeros((len(q), 3))
    return plain(paint)
@lru_cache(None)
def iron(tone=(.40, .42, .45), scratch=.6, seed=81, rust=0.):
    def paint(q, n):
        a, b = noise3(q, .045, seed), _fine(q * [1, 3.5, 1], .012, seed + 1); s = np.clip(noise3(q * [.35, 2.2, .8], .010, seed + 2) - .75, 0, 1)
        g = np.clip(noise3(q, .06, seed + 3) - .1, 0, 1) * rust
        c = A(tone) * (1 + .14 * a + .12 * b + scratch * s)[:, None]; return c * (1 - g[:, None]) + A([.30, .17, .10]) * g[:, None], .0005 * a + .0003 * b - .0010 * s, np.zeros((len(q), 3))
    return plain(paint)
@lru_cache(None)
def webbing(value=.62, rib=.0060, seed=91, mask=1.):
    def paint(q, n):
        r = np.sin(q[:, 1] * 2 * np.pi / rib) * (np.abs(n[:, 1]) < .7); a = noise3(q, .035, seed); b = _fine(q, .005, seed + 1)
        return grey(value + .10 * a + .06 * b + .05 * r), .0006 * a + .0003 * r + .0002 * b, dye(np.full(len(q), mask), 2)
    return plain(paint)
@lru_cache(None)
def flat(rgb, grain=.12, seed=95):
    def paint(q, n): b = _fine(q, .006, seed); return A(rgb) * (1 + grain * b + grain * noise3(q, .04, seed + 1))[:, None], .0003 * b, np.zeros((len(q), 3))
    return plain(paint)

# ---------- eyes: a wet ball under real lids
def eye(fn, x, y, r, iris, pupil="slit", sink=.55, tilt=.30, open_=(24, 34), out=.35):
    p = front(fn, x, y); g = grad(fn, p[None])[0]; g /= np.linalg.norm(g); d = g * out + A([0, 0, -1]) * (1 - out); d /= np.linalg.norm(d); c = p - d * r * sink
    lat = np.cross(A([0, 1., 0]), d); lat /= np.linalg.norm(lat); up = np.cross(d, lat)
    if lat[0] < 0: lat, up = -lat, -up
    if up[1] < 0: up = -up
    a, b = np.cos(tilt), np.sin(tilt); L, U = lat * a + up * b, up * a - lat * b  # the outer corner sits higher
    w, th = np.arange(12) * 2 * np.pi / 12, np.radians([0, 16, 32, 50, 70, 88])
    P = c + r * (np.cos(th)[None, :, None] * d + np.sin(th)[None, :, None] * (np.cos(w)[:, None, None] * L + np.sin(w)[:, None, None] * U))
    ball = grid(P, True, lambda q: q - c)
    def lid(a0, a1, R):
        be, al = np.radians(np.linspace(8, 172, 9)), np.radians(np.linspace(a0, a1, 3))
        # the edge bows: open in the middle, shut at the corners
        sh = al[None, :] + (1 - np.linspace(0, 1, 3))[None, :] * (-np.sign(a1) * np.radians(16)) * (1 - np.sin(be))[:, None]
        Q = c + R * (np.cos(be)[:, None, None] * L + np.sin(be)[:, None, None] * (np.cos(sh)[..., None] * d + np.sin(sh)[..., None] * U)); return shell(Q, r * .16, out=lambda q: q - c)[:2]
    lids = join(lid(open_[0], 112, r * 1.17), lid(-open_[1], -112, r * 1.14))
    look_ = d * .55 + A([0, -.06, -1.]) * .45; look_ /= np.linalg.norm(look_)
    def paint(q, n):
        k = (q - c) / r; k[:, 0] = np.where(q[:, 0] * x < 0, (-q[:, 0] - c[0]) / r, k[:, 0]); u, v = k @ L, k @ U; t = np.hypot(u - look_ @ L * .25, v - look_ @ U * .25)
        a = np.arctan2(v, u); ray = noise3(np.stack([np.cos(a), np.sin(a), t * .5], 1) * .09, .012, 7)
        i = A(iris) * (1.05 - .75 * step(t - .52, .12) + .22 * ray * (t > .2) + .35 * np.clip(-v, 0, 1))[:, None]
        hole = {"slit": np.abs(u - look_ @ L * .25) - .135 * np.clip(1 - (v / .52) ** 2, 0, 1), "round": t - .27, "bar": np.maximum(np.abs(v - look_ @ U * .25) - .10, np.abs(u - look_ @ L * .25) - .40)}[pupil]
        i = i * step(hole, .10)[:, None] + .006; white = step(t - .68, .08)[:, None]; return i * (1 - white) + A([.30, .24, .20]) * white, np.zeros(len(q)), np.zeros((len(q), 3))
    return pair(ball), pair(lids), paint, c
def ear(base, tip, wide, cup, lean, thick=.010, nose_=.0, n=(7, 9), belly=.34, blunt=False):
    """A leaf of skin and fur, cupped to the front."""
    base, tip = A(base, float), A(tip, float); t = np.linspace(0, 1, n[1]); u = np.linspace(-1, 1, n[0]); ax = tip - base; ax /= np.linalg.norm(ax)
    face = A(lean, float); face -= ax * (face @ ax); face /= np.linalg.norm(face); side = np.cross(ax, face)
    w = wide * np.interp(t, [0, belly * .5, belly, .72, .9, 1], [.72, .95, 1, .62, .28, .03]); w = wide * np.interp(t, [0, .25, .5, .7, .85, .95, 1], [.80, .98, 1, .90, .68, .40, .12]) if blunt else w; mid = base + (tip - base) * t[:, None] - face * (.5 * nose_ * np.sin(t * np.pi))[:, None]
    P = mid[None] + side * (u[:, None] * w[None])[..., None] + face * (cup * (u[:, None] ** 2) * w[None])[..., None]
    return shell(P, thick * np.tile(np.interp(t, [0, .7, 1], [1, .7, .25]), (n[0], 1)).ravel(), out=lambda q: np.tile(-face, (len(q), 1)))

# ---------- the whole army on one picture
class Army(Toy):
    def __init__(s, name): super().__init__(name, {}); s.want = {}
    def put(s, part, mesh, paint, faces=None, big=1.0, glow=0., metal=0., gloss=0., hard=None, inside=.35, key=None, tint=None):
        if part not in s.at: s.at[part] = A([(len(s.at) + 1) * 3., 0, 0])
        if hard is not None:
            v, f, n = crisp(mesh[0], mesh[1], hard); s.add(part, (v, f), paint, big, key or "p%d" % len(s.pieces), inside); s.pieces[-1]["n"] = n
        else: s.add(part, mesh, paint, big, key or "p%d" % len(s.pieces), inside)
        s.pieces[-1].update(fx=(glow, metal, gloss), want=faces)
    def slim(s):
        """Fewer triangles where it's flat (Sculta's reducer): the fine detail is in the picture. It holds 32 files at
        a time and drops the oldest, so the pieces go in batches, three at once."""
        jobs = [p for p in s.pieces if p["want"] and len(p["f"]) > p["want"]]; lots = [jobs[i:i + 12] for i in range(0, len(jobs), 12)]
        def lot(k):
            tmp, code = [], ""; name = ".foe%d" % k
            for i, p in enumerate(lots[k]): t = ROOT / ("models_src/%s_%d.obj" % (name, i)); trimesh.Trimesh(p["v"], p["f"], process=False).export(t, include_normals=False); tmp.append(t); code += 's%d = load("models_src/%s") | decimate(faces=%d)\n' % (i, t.name, p["want"])
            rec, res = ROOT / ("models_src/%s.sculta" % name), ROOT / ("models_src/%s.glb" % name); rec.write_text(code)
            r = subprocess.run([sys.executable, str(ROOT / "models_src/build.py"), name], cwd=ROOT, env={**os.environ, "SCULTA_OUT": str(res)}, capture_output=True, text=True)
            got = trimesh.load(res) if res.exists() else None
            for t in tmp + [rec, res]: t.unlink(missing_ok=True)
            if got is None: return r.stdout[:3000] + r.stderr
            for i, p in enumerate(lots[k]):
                g = got.geometry[got.graph["s%d" % i][1]];  # two of the same shape share one mesh
                v = A(g.vertices); v = np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)
                q, inv = np.unique(np.round(v, 6), axis=0, return_inverse=True); f = clean(q, inv.ravel()[A(g.faces)]); p.update(v=q, f=f, n=normals(q, f), dull=len(q))
        with ThreadPoolExecutor(3) as pool: bad = [b for b in pool.map(lot, range(len(lots))) if b]
        if bad: sys.exit("slimming failed: " + bad[0])
    def room(s): return FULL - SW_TALL
    def swatched(s):
        """Bits of plain stuff all lie on that stuff's square of the picture."""
        s.swatches, s.rnd = [], np.random.default_rng(8)
        for c in s.charts:
            fn = s.pieces[c["p"]]["paint"]
            if getattr(fn, "sw", False):
                if fn not in s.swatches: s.swatches.append(fn)
                i = s.swatches.index(fn); c["sw"] = A([(i % SW_ROW) * (SW + 4) + 2., FULL - SW_TALL + (i // SW_ROW) * (SW + 4) + 2.])
        if len(s.swatches) > 2 * SW_ROW: sys.exit("too many swatches: %d" % len(s.swatches))
    def paint(s, bump=1.0):
        s.press(); lo = s.lo; img, own = np.zeros((SIZE, SIZE, 7), np.float32), np.full((SIZE, SIZE), -1, np.int32)
        for p in s.pieces: p["ao"] = s.shade(p["part"], p["v"], p["n"])
        for c in s.charts:
            p = s.pieces[c["p"]]; px = c["uv"] * lo; px[:, 1] = c["wh"][1] * lo - px[:, 1]
            if "sw" in c: k = min(1, (SW - 6) / max(np.ptp(px, axis=0).max(), 1)); px = (px - px.min(0)) * k; c["px"] = px + c["sw"] + 3 + s.rnd.random(2) * (SW - 6 - np.ptp(px, axis=0)); continue
            c["px"] = px + c["at"]
            raster(c["px"], c["f"].astype(np.int64), np.concatenate([p["v"][c["vs"]], p["n"][c["vs"]], p["ao"][c["vs"], None]], 1).astype(np.float32), img, own, c["p"])
        rgb, high, mask = np.zeros((SIZE, SIZE, 3), np.float32), np.zeros((SIZE, SIZE), np.float32), np.zeros((SIZE, SIZE, 3), np.float32)
        for pi, p in enumerate(s.pieces):
            m = own == pi
            if not m.any(): continue
            a = img[m].astype(np.float64); n = a[:, 3:6] / (np.linalg.norm(a[:, 3:6], axis=1)[:, None] + 1e-9); col, h, z = p["paint"](a[:, :3], n); ao = .38 + .62 * a[:, 6]
            rgb[m] = np.clip(col, 0, 1) * np.stack([ao ** .92, ao, ao ** 1.05], 1); high[m] = h; mask[m] = z
        for i, fn in enumerate(s.swatches):
            x, y = (i % SW_ROW) * (SW + 4), FULL - SW_TALL + (i // SW_ROW) * (SW + 4); yy, xx = np.mgrid[0:SW + 4, 0:SW + 4]; q = np.stack([xx.ravel() / 900, yy.ravel() / 900, np.full(xx.size, .1 * i)], 1); col, h, z = fn(q, np.tile(A([0, 0, -1.]), (len(q), 1)))
            g = np.s_[y:y + SW + 4, x:x + SW + 4]; rgb[g], high[g], mask[g], own[g] = np.clip(col, 0, 1).reshape(SW + 4, SW + 4, 3), h.reshape(SW + 4, SW + 4) * lo ** 0 * 900 / lo, z.reshape(SW + 4, SW + 4, 3), 999
        on = own >= 0
        def spread(a, on):
            a, on = a.copy(), on.copy(); k = np.ones((3, 3), np.float32)
            for _ in range(5):
                w = cv2.filter2D(on.astype(np.float32), -1, k, borderType=cv2.BORDER_CONSTANT); t = cv2.filter2D(a * (on[..., None] if a.ndim == 3 else on), -1, k, borderType=cv2.BORDER_CONSTANT)
                new = ~on & (w > 0); a[new] = t[new] / (w[new][:, None] if a.ndim == 3 else w[new]); on |= new
            return a
        s.rgb, s.high, s.mask = spread(rgb, on), spread(high, on), spread(mask, on); s.alpha = np.ones((SIZE, SIZE), np.float32); s.bump = bump; s.rgb[FULL:] = .5; s.alpha[FULL:] = 0; s.high[FULL:] = 0
        s.mask[FULL:FULL + 128] = (1, 0, 0); s.mask[FULL + 128:] = (0, 1, 0)
    def write(s):
        gx, gy = (cv2.Sobel(s.high, cv2.CV_32F, *d, scale=.125) * s.lo * s.bump for d in ((1, 0), (0, 1))); nz = np.stack([-gx, gy, np.ones_like(gx)], 2); nz /= np.linalg.norm(nz, axis=2)[..., None]
        to8 = lambda a: np.clip(a * 255 + .5, 0, 255).astype(np.uint8)
        cv2.imwrite(str(OUT / (s.name + "_skin.webp")), np.dstack([to8(s.rgb)[..., ::-1], to8(s.alpha)]), [cv2.IMWRITE_WEBP_QUALITY, 94])
        cv2.imwrite(str(OUT / (s.name + "_bump.webp")), to8(nz * .5 + .5)[..., ::-1], [cv2.IMWRITE_WEBP_QUALITY, 94])
        cv2.imwrite(str(OUT / (s.name + "_dye.webp")), to8(cv2.resize(s.mask, (1024, 1024), interpolation=cv2.INTER_AREA))[..., ::-1], [cv2.IMWRITE_WEBP_QUALITY, 92])
        for a, base in (("_skin", "sheepy_skin"), ("_bump", "sheepy_bump"), ("_dye", "sheepy_skin")):
            t = OUT / (s.name + a + ".webp.import")
            if not t.exists(): src = (OUT / (base + ".webp.import")).read_text(); t.write_text("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[deps]\n\nsource_file=\"res://models/parts/%s%s.webp\"\n\n" % (s.name, a) + src[src.index("[params]"):])
        blob, views, acc, meshes, nodes = bytearray(), [], [], [], []
        def put(a, kind, comp, bounds=False):
            a = np.ascontiguousarray(a); views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes}); blob.extend(a.tobytes()); blob.extend(b"\0" * (-len(blob) % 4)); d = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind}
            if bounds: d.update(min=a.min(0).tolist(), max=a.max(0).tolist())
            acc.append(d); return len(acc) - 1
        for part in list(s.at) + [k for k in dict.fromkeys(t[0] for t in s.tufts) if k not in s.at]:
            vs, ns, uv, col, fs, k = [], [], [], [], [], 0
            for c in s.charts:
                p = s.pieces[c["p"]]
                if p["part"] != part: continue
                m = len(c["vs"]); vs.append(p["v"][c["vs"]]); ns.append(p["n"][c["vs"]]); uv.append(c["px"] / SIZE); col.append(np.c_[np.tile(p["fx"], (m, 1)), (.38 + .62 * p["ao"][c["vs"]]) if "sw" in c else np.ones(m)]); fs.append(c["f"] + k); k += m
            solid = sum(map(len, fs))
            for t in s.tufts:
                if t[0] == part: vs.append(t[1]); ns.append(t[2]); uv.append(t[3]); col.append(np.c_[np.zeros((len(t[1]), 3)), t[4][:, 0]]); fs.append(t[5] + k); k += len(t[1])
            v, n, u, c, f = map(np.concatenate, (vs, ns, uv, col, fs))
            a = {"POSITION": put(v.astype("<f4"), "VEC3", 5126, True), "NORMAL": put(n.astype("<f4"), "VEC3", 5126), "TEXCOORD_0": put(u.astype("<f4"), "VEC2", 5126), "COLOR_0": put(c.astype("<f4"), "VEC4", 5126)}
            meshes.append({"name": part, "primitives": [{"attributes": a, "indices": put(f.astype("<u4").ravel(), "SCALAR", 5125)}]}); nodes.append({"name": part, "mesh": len(meshes) - 1}); print("  %-14s %5d + %4d tufts" % (part, solid, len(f) - solid))
        js = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode(); js += b" " * (-len(js) % 4)
        (OUT / (s.name + ".glb")).write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(blob)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
