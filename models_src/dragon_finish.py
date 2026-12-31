#!/usr/bin/env python3
"""Turns the plain shapes of dragon.sculta into a soft toy: stuffing lumps, sewn-in dents, puffed wings, and a skin
(colour + bumps) painted by place, with the fleece taken from the photos of the real Dragon (photos/dragon).
    python3 models_src/dragon_finish.py          -> game/models/parts/dragon.glb, dragon_skin.webp, dragon_bump.webp
Everything below is in Godot's axes: x = his right, y = up, -z = his front, in metres."""
import os, pathlib, re, subprocess, sys
import numpy as np, trimesh, cv2
from numba import njit
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
root = pathlib.Path(__file__).resolve().parent.parent
OUT = root / "game/models/parts"
SIZE = 2048
EDGE = 0.013  # longest triangle side
rng = np.random.default_rng(5)

# ---------- the raw shapes, and where they sit when he stands still (from drake.gd, so there is one set of numbers)
raw = root / "models_src/.raw_dragon.glb"  # made here, read, and removed again
r = subprocess.run([sys.executable, str(root / "models_src/build.py"), "dragon"], env={**os.environ, "SCULTA_OUT": str(raw)}, capture_output=True, text=True)
if r.returncode or "WT=ok" not in r.stdout:
    sys.exit(r.stdout + r.stderr)
src = (root / "game/scripts/drake.gd").read_text()
def const(n):
    line = re.search(r"const %s := (.*)" % n, src).group(1)
    return np.array([[float(v) for v in t.split(",")] for t in re.findall(r"Vector3\(([^()]*)\)", line)])
HEAD, JAW, WING, ELBOW, TAIL, ARM, FOOT = (const(n) for n in ("HEAD", "JAW", "WING", "ELBOW", "TAIL", "ARM", "FOOT"))
T = np.cumsum(TAIL, axis=0)
AT = {"drake_belly": [0, 0, 0], "drake_body": [0, 0, 0], "drake_head": HEAD[0], "drake_eyes": HEAD[0], "drake_jaw": HEAD[0] + JAW[0], "drake_tail_a": T[0], "drake_tail_b": T[1],
      "drake_tail_c": T[2], "drake_arm": ARM[0], "drake_foot": FOOT[0], "drake_wing_a": [0, 0, 0], "drake_wing_b": ELBOW[0], "drake_claw": [0, 0, 0]}
WING_REST = [-0.2, -0.27, -0.13]  # as in drake.gd _limbs()
SKINNED = [p for p in AT if p not in ("drake_eyes", "drake_claw")]

def bez(p, n=40):
    t = np.linspace(0, 1, n)[:, None]
    p = [np.array(q, float) for q in p]
    if len(p) == 3:
        return (1 - t) ** 2 * p[0] + 2 * t * (1 - t) * p[1] + t * t * p[2]
    return (1 - t) ** 3 * p[0] + 3 * t * (1 - t) ** 2 * p[1] + 3 * t * t * (1 - t) * p[2] + t ** 3 * p[3]
def dense(pts, step=0.002):
    out = []
    for a, b in zip(pts[:-1], pts[1:]):
        a, b = np.array(a, float), np.array(b, float)
        out.append(a + (b - a) * np.linspace(0, 1, max(int(np.linalg.norm(b - a) / step), 2))[:, None])
    return np.concatenate(out)
# the wing's stitched lines (x out, y up), as on the back photo
V1 = dense(bez([(.150, .2), (.170, .05), (.158, -.116)]))
V2 = dense(bez([(.155, .2), (.262, .15), (.312, 0)]))
V3 = dense(bez([(.150, .195), (.092, .06), (.022, -.05)]))
RIM = dense(np.concatenate([bez([(0, 0), (.11, .03), (.075, .235), (.24, .243)]), bez([(.24, .243), (.3, .247), (.36, .235), (.392, .213)])]))
HEM = dense([(.398, .215), (.352, .13), (.322, .06), (.312, 0), (.235, -.018), (.185, -.065), (.158, -.116), (.09, -.1), (.022, -.112), (0, 0)])
STITCH = cKDTree(np.concatenate([V1, V2, V3]))
RIMT = cKDTree(RIM)
HEMT = cKDTree(HEM)
# where the grey tummy panel meets the green, seen from the side (z, y)
PANEL = np.array([(-.02, .04), (-.012, .1), (-.004, .2), (-.004, .36), (-.022, .5), (-.018, .62), (-.004, .73), (0, .9)])
panel_z = lambda y: np.interp(y, PANEL[:, 1], PANEL[:, 0])
MOUTH = lambda q: q[:, 1] - (0.728 + (-q[:, 2] - 0.09) / 0.31 * 0.024)  # height above the mouth's cut
TAILPATH = cKDTree(dense(np.concatenate([bez([(-.05, .125), (-.13, .125), (-.19, .135), (-.25, .152)]), bez([(-.245, .151), (-.3, .167), (-.345, .195), (-.385, .24)]), bez([(-.383, .238), (-.42, .285), (-.436, .36), (-.446, .475)])])))

def noise3(q, size, seed):
    """Smooth lumps about `size` metres across, -1..1."""
    g = ndi.gaussian_filter(np.random.default_rng(seed).normal(size=(40, 40, 40)), 1.0, mode="wrap")
    g /= g.std() * 2
    return ndi.map_coordinates(g, (q / size * 1.6).T % 40, order=1, mode="grid-wrap").astype(np.float32)

def seams(part, q, n):
    """Distance to the nearest sewn line at rest-pose points q (normals n)."""
    d = np.full(len(q), 9.0, np.float32)
    x, y, z = q.T
    wob = noise3(q, 0.05, 3) * 0.0012  # nobody sews dead straight
    if part == "drake_belly":
        d = np.where(np.abs(z - panel_z(y)) < 0.05, np.abs(z - panel_z(y)) * np.clip(np.abs(n[:, 0]) + 0.25, 0, 1), d)
        d = np.minimum(d, np.abs(x + wob))  # up his tummy and down his back
        d = np.minimum(d, np.abs(y - 0.485 - 0.03 * np.clip(z / 0.1, -1, 1)) + 0.0015)  # neck to body
    elif part in ("drake_head", "drake_jaw"):
        d = np.minimum(d, np.where(MOUTH(q) > 0, np.abs(x + wob), 9))  # over the crown and down his nose
        d = np.minimum(d, np.abs(z + 0.106 + 0.02 * np.cos(np.clip(x / 0.11, -1, 1) * 1.5)))  # muzzle to skull
    elif part.startswith("drake_tail"):
        k = tail_side(q)
        d = np.minimum(np.abs(k) , np.where(n[:, 1] > 0, np.abs(x + wob), 9))
    elif part == "drake_foot":
        l = q - AT[part]
        d = np.where((n[:, 1] > -0.2), np.abs(l[:, 0] * 0.96 + l[:, 2] * 0.28 + wob - 0.002), 9)
    elif part == "drake_arm":
        l = q - AT[part]
        d = np.where(np.abs(n[:, 0]) < 0.6, np.abs(l[:, 0] - 0.03 * np.clip(-l[:, 1] / 0.2, 0, 1) + wob) + 0.001, 9)
    return d.astype(np.float32)

def tail_side(q):
    """Below 0 on the grey underside of the tail, above it on the green; in metres round the tail."""
    pts = np.stack([-0 + q[:, 2] * -1, q[:, 1]], 1)
    _, i = TAILPATH.query(pts)
    c = TAILPATH.data[i]
    j = np.clip(i, 1, len(TAILPATH.data) - 2)
    t = TAILPATH.data[j + 1] - TAILPATH.data[j - 1]
    t /= np.linalg.norm(t, axis=1)[:, None] + 1e-9
    up = np.stack([t[:, 1], -t[:, 0]], 1)
    h = ((pts - c) * up).sum(1) * np.where(t[:, 0] < 0, 1, -1)  # height over the tail's own middle
    r = np.hypot(h, q[:, 0]) + 1e-6
    return (np.arcsin(np.clip(h / r, -1, 1)) + 0.75) * r

# ---------- stuffing: finer triangles, rounder curves, lumps, dents along the seams, quilting
scene = trimesh.load(raw)
raw.unlink()
pieces = []  # dicts: part, mat, v (part's own place), f, n
for name, g in scene.geometry.items():
    part = name.split("__")[0]
    pieces.append({"part": part, "mat": g.visual.material.name.replace("_Mat", ""), "v": np.array(g.vertices), "f": np.array(g.faces)})

def lips(q):
    """0 where head and jaw meet, so both keep the same edge there and the shut mouth has no gap; 1 away from it."""
    a = np.where(q[:, 2] < -0.075, np.abs(MOUTH(q)), 9)
    b = np.where(MOUTH(q) < 0.004, np.abs(q[:, 2] + 0.09), 9)
    return np.clip((np.minimum(a, b) - 0.001) / 0.012, 0, 1)

def weld(v, f):
    _, first, inv = np.unique(np.round(v, 5), axis=0, return_index=True, return_inverse=True)
    f = inv.reshape(-1)[f]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    return v[first], f

def normals(v, f):
    c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    n = np.zeros_like(v)
    for i in range(3):
        np.add.at(n, f[:, i], c)
    return n / (np.linalg.norm(n, axis=1)[:, None] + 1e-12)

for p in pieces:
    if p["part"] not in SKINNED:
        p["v"], p["f"] = weld(p["v"], p["f"]); p["n"] = normals(p["v"], p["f"]); continue
    at = np.array(AT[p["part"]], float)
    v, f = weld(p["v"], p["f"])
    if p["mat"] != "ink":
        v, f = trimesh.remesh.subdivide_to_size(v, f, EDGE * (1.0 if p["mat"] in ("fur", "dark", "band") else 3.0), max_iter=12)
    v, f = weld(v, f)
    if p["mat"] in ("fur", "dark", "band") and not p["part"].startswith("drake_wing"):  # round off the facets
        e = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), axis=1), axis=0)
        cnt = np.bincount(e.ravel(), minlength=len(v))[:, None]
        q0 = v + at
        hold = np.ones(len(v))
        if p["part"] in ("drake_head", "drake_jaw"):
            hold = lips(q0)
        for it in range(10):
            s = np.zeros_like(v)
            np.add.at(s, e[:, 0], v[e[:, 1]]); np.add.at(s, e[:, 1], v[e[:, 0]])
            v = v + (s / np.maximum(cnt, 1) - v) * (0.5 if it % 2 == 0 else -0.52) * hold[:, None]
    n = normals(v, f)
    q = v + at
    if p["mat"] in ("fur", "dark") and not p["part"].startswith("drake_wing"):
        amp = {"drake_head": 0.6, "drake_jaw": 0.6}.get(p["part"], 1.0)
        push = amp * (noise3(q, 0.07, 1) * 0.0042 + noise3(q, 0.032, 2) * 0.0016)
        if p["mat"] == "fur":
            d = seams(p["part"], q, n)
            push -= 0.0026 * np.exp(-(d / 0.009) ** 2)
            if p["part"].startswith("drake_tail"):  # the cloth bunches where the tail bends
                push += 0.0016 * np.sin(q[:, 2] * 230 + noise3(q, 0.06, 9) * 2) * np.clip(noise3(q, 0.09, 8) + 0.5, 0, 1)
            if p["part"] in ("drake_head", "drake_jaw"):
                push *= lips(q)
        v = v + n * push[:, None]
    elif p["mat"] == "dark":  # wings: two layers of cloth with a little stuffing, held down by the stitches
        w = q[:, :2]
        d = np.minimum(np.minimum(STITCH.query(w)[0], HEMT.query(w)[0]), RIMT.query(w)[0] - 0.009)
        puff = 0.0125 * (1 - np.exp(-(np.maximum(d, 0) / 0.02) ** 2)) + noise3(q, 0.04, 6) * 0.0016
        flat = np.abs(n[:, 2]) > 0.5
        v = v + np.stack([0 * d, 0 * d, np.where(flat, np.sign(n[:, 2]) * (puff - 0.0015), 0)], 1)
    elif p["mat"] == "leaf" or p["mat"] == "grip":  # cut felt is never quite flat
        if not p["part"].startswith("drake_tail"):
            v = v + np.stack([noise3(q, 0.04, 12) * 0.0022, 0 * q[:, 0], 0 * q[:, 0]], 1)
    if p["part"].startswith("drake_wing"):
        v = v + np.stack([0 * v[:, 0], 0 * v[:, 0], noise3(q * [1, 1, 0], 0.12, 7) * 0.006 * np.clip(q[:, 0] / 0.1, 0, 1)], 1)
    p["v"], p["f"], p["n"] = v, f, normals(v, f)

# ---------- slim every piece to what a phone can draw (Sculta's own reducer): the fine detail goes into the skin
KEEP = {("drake_belly", "fur"): 5000, ("drake_body", "fur"): 1100, ("drake_head", "fur"): 5200, ("drake_head", "dark"): 1000, ("drake_jaw", "fur"): 900,
        ("drake_tail_a", "fur"): 1000, ("drake_tail_b", "fur"): 700, ("drake_tail_c", "fur"): 700, ("drake_arm", "fur"): 1700, ("drake_foot", "fur"): 2000,
        ("drake_wing_a", "dark"): 1500, ("drake_wing_a", "band"): 500, ("drake_wing_b", "dark"): 2200, ("drake_wing_b", "band"): 700}
def slim(jobs):
    code, tmp = "", []
    for i, (p, want) in enumerate(jobs):
        t = root / ("models_src/.slim_%d.obj" % i)
        trimesh.Trimesh(p["v"], p["f"], process=False).export(t, include_normals=False)
        tmp.append(t)
        code += 's%d = load("models_src/.slim_%d.obj") | decimate(faces=%d)\n' % (i, i, want)
    recipe, res = root / "models_src/.slim.sculta", root / "models_src/.slim.glb"
    recipe.write_text(code)
    r = subprocess.run([sys.executable, str(root / "models_src/build.py"), ".slim"], env={**os.environ, "SCULTA_OUT": str(res)}, capture_output=True, text=True)
    if not res.exists(): sys.exit("slimming failed: " + r.stdout[:3000] + r.stderr)
    got = trimesh.load(res)
    for t in tmp + [recipe, res]: t.unlink()
    for i, (p, want) in enumerate(jobs):
        g = got.geometry["s%d" % i]
        v = np.array(g.vertices)
        p["v"], p["f"] = weld(np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1), np.array(g.faces))  # Sculta stands things up on z
        p["n"] = normals(p["v"], p["f"])
slim([(p, KEEP[p["part"], p["mat"]]) for p in pieces if (p["part"], p["mat"]) in KEEP and len(p["f"]) > KEEP[p["part"], p["mat"]]])

extra = []
for p in pieces:
    v, f = p["v"], p["f"]
    at = np.array(AT[p["part"]], float)
    if p["part"] in ("drake_head", "drake_jaw") and p["mat"] == "fur":  # the inside of his mouth is a piece of its own
        q = v[f].mean(1) + at
        fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        fn /= np.linalg.norm(fn, axis=1)[:, None] + 1e-12
        inside = ((np.abs(MOUTH(q)) < 0.003) & (np.abs(fn[:, 1]) > 0.9) & (q[:, 2] < -0.08)) | ((np.abs(q[:, 2] + 0.09) < 0.003) & (np.abs(fn[:, 2]) > 0.9) & (MOUTH(q) < 0.003))
        extra.append({"part": p["part"], "mat": "mouth", "v": v, "f": f[inside]})
        extra[-1]["n"] = normals(v, f[inside])
        p["f"] = f[~inside]
        p["n"] = normals(v, p["f"])
pieces += extra

# ---------- how closed-in each place is, from the whole toy standing still: a soft count of toy nearby
VOX = 0.006
LO = np.array([-0.6, -0.03, -0.5])
DIM = tuple(int(v) for v in np.ceil(np.array([1.2, 1.15, 1.1]) / VOX))
def rot(a):
    cx, cy, cz, sx, sy, sz = *np.cos(a), *np.sin(a)
    return np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
def place(part, v):
    """Part's own points -> where they are on the standing toy (right side)."""
    if part == "drake_arm":
        return v @ rot([0.1, 0, 0.42]).T + ARM[0]
    if part.startswith("drake_wing"):
        return (v + AT[part]) * 0.95 @ rot(WING_REST).T + WING[0]
    return v + AT[part]
@njit
def fill(v, f, dim, out):
    for t in range(len(f)):
        a, b, c = v[f[t, 0]], v[f[t, 1]], v[f[t, 2]]
        den = (b[0] - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (b[2] - a[2])
        if abs(den) < 1e-12: continue
        for i in range(max(0, int(np.ceil(min(a[0], b[0], c[0])))), min(dim[0] - 1, int(np.floor(max(a[0], b[0], c[0])))) + 1):
            for k in range(max(0, int(np.ceil(min(a[2], b[2], c[2])))), min(dim[2] - 1, int(np.floor(max(a[2], b[2], c[2])))) + 1):
                u = ((i - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (k - a[2])) / den
                w = ((b[0] - a[0]) * (k - a[2]) - (i - a[0]) * (b[2] - a[2])) / den
                if u >= 0 and w >= 0 and u + w <= 1:
                    y = int(np.ceil(a[1] + u * (b[1] - a[1]) + w * (c[1] - a[1])))
                    if 0 <= y < dim[1]: out[i, y, k] += 1
solid = np.zeros(DIM, bool)
for part in SKINNED:
    for side in ([1, -1] if part.startswith(("drake_arm", "drake_foot", "drake_wing")) else [1]):
        for mat in {p["mat"] for p in pieces if p["part"] == part} - {"mouth"}:
            cnt = np.zeros(DIM, np.int32)
            for p in pieces:
                if p["part"] == part and (p["mat"] == mat or (mat == "fur" and p["mat"] == "mouth")):
                    w = place(part, p["v"]) * [side, 1, 1]
                    fill((w - LO) / VOX + 0.00137, p["f"].astype(np.int64), DIM, cnt)
            solid |= np.cumsum(cnt, axis=1) % 2 == 1
solid = ndi.binary_opening(solid, iterations=1) | False
solid[:, :int(0.03 / VOX), :] = True  # the floor
near = ndi.gaussian_filter(solid.astype(np.float32), 0.011 / VOX)
wide = ndi.gaussian_filter(solid.astype(np.float32), 0.032 / VOX)
def closed(w, n):
    s = lambda vol, off: ndi.map_coordinates(vol, ((w + n * off - LO) / VOX).T, order=1, mode="nearest")
    a = np.clip((s(near, 0.010) - 0.24) / 0.6, 0, 1)
    b = np.clip((s(wide, 0.026) - 0.22) / 0.5, 0, 1)
    return a, b

# ---------- flat charts: each patch of cloth is pressed flat along the way it mostly faces, then all are packed together
AX = np.array([[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]], float)
UVW = {0: (2, 1, -1), 1: (2, 1, 1), 2: (0, 2, 1), 3: (0, 2, -1), 4: (0, 1, 1), 5: (0, 1, -1)}  # across, up, flip
charts = []
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
for pi, p in enumerate(pieces):
    if p["part"] not in SKINNED or not len(p["f"]): continue
    v, f = p["v"], p["f"]
    fn = p["n"][f].mean(1)
    lab = (fn @ AX.T).argmax(1)
    e = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), axis=1)
    key = e[:, 0].astype(np.int64) * len(v) + e[:, 1]
    fid = np.tile(np.arange(len(f)), 3)
    o = np.argsort(key, kind="stable"); same = key[o][1:] == key[o][:-1]
    A, B = fid[o][:-1][same], fid[o][1:][same]
    for it in range(40):  # small islands join the patch next door
        ok = lab[A] == lab[B]
        k, comp = connected_components(coo_matrix((np.ones(ok.sum()), (A[ok], B[ok])), shape=(len(f),) * 2), directed=False)
        size = np.bincount(comp)
        small = size[comp] < 40
        if not small.any() or it == 39: break
        cand = np.concatenate([np.stack([A, B], 1), np.stack([B, A], 1)])
        cand = cand[(comp[cand[:, 0]] != comp[cand[:, 1]]) & small[cand[:, 0]] & (size[comp[cand[:, 1]]] >= size[comp[cand[:, 0]]])]
        cand = cand[(fn[cand[:, 0]] * AX[lab[cand[:, 1]]]).sum(1) > 0.12]
        if not len(cand): break
        lab[cand[:, 0]] = lab[cand[:, 1]]
    for c in range(k):
        fs = f[comp == c]
        a = lab[np.argmax(comp == c)]
        i, j, s = UVW[a]
        vs, inv = np.unique(fs, return_inverse=True)
        uv = np.stack([v[vs, i] * s, v[vs, j] * (-1 if a in (2,) else 1)], 1)
        charts.append({"p": pi, "vs": vs, "f": inv.reshape(-1, 3), "uv": uv - uv.min(0), "wh": np.ptp(uv, axis=0)})
PAD = 6
def pack(scale):
    x = y = row = 0
    for c in sorted(charts, key=lambda c: -c["wh"][1]):
        w, h = np.ceil(c["wh"] * scale).astype(int) + PAD
        if x + w > SIZE: x, y, row = 0, y + row, 0
        if w > SIZE or y + h > SIZE: return False
        c["at"] = (x + PAD / 2, y + PAD / 2)
        x += w; row = max(row, h)
    return True
lo, hi = 100.0, 6000.0
while hi - lo > 5:
    m = (lo + hi) / 2
    if pack(m): lo = m
    else: hi = m
pack(lo)
print("charts %d, %.2f mm of toy per pixel" % (len(charts), 1000 / lo))

@njit
def raster(px, f, att, img, own, tag):
    H, W = own.shape
    for t in range(len(f)):
        a, b, c = px[f[t, 0]], px[f[t, 1]], px[f[t, 2]]
        den = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(den) < 1e-9: continue
        for y in range(max(0, int(min(a[1], b[1], c[1]) - 1)), min(H - 1, int(max(a[1], b[1], c[1]) + 1)) + 1):
            for x in range(max(0, int(min(a[0], b[0], c[0]) - 1)), min(W - 1, int(max(a[0], b[0], c[0]) + 1)) + 1):
                u = ((x + 0.5 - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y + 0.5 - a[1])) / den
                w = ((b[0] - a[0]) * (y + 0.5 - a[1]) - (x + 0.5 - a[0]) * (b[1] - a[1])) / den
                if u >= -1e-4 and w >= -1e-4 and u + w <= 1.0001:
                    own[y, x] = tag
                    for k in range(att.shape[1]):
                        img[y, x, k] = att[f[t, 0], k] * (1 - u - w) + att[f[t, 1], k] * u + att[f[t, 2], k] * w
img = np.zeros((SIZE, SIZE, 6), np.float32)
own = np.full((SIZE, SIZE), -1, np.int32)
for ci, c in enumerate(charts):
    p = pieces[c["p"]]
    px = c["uv"] * lo
    px[:, 1] = c["wh"][1] * lo - px[:, 1]  # up on the toy is up in the picture
    c["px"] = px + c["at"]
    raster(c["px"], c["f"].astype(np.int64), np.concatenate([p["v"][c["vs"]], p["n"][c["vs"]]], 1).astype(np.float32), img, own, ci)

# ---------- fleece: many small round pieces cut from the photos' plush, scattered into one tile that repeats
def swatch(places, size=512, patch=46, seed=1, blur=9.0):
    r = np.random.default_rng(seed)
    pics = {}
    acc, wgt = np.zeros((size, size), np.float32), np.zeros((size, size), np.float32)
    yy, xx = np.mgrid[-patch:patch, -patch:patch] + 0.5
    w = np.clip(1 - np.hypot(xx, yy) / patch, 0, 1) ** 1.5
    for i in range(420):
        n, x0, y0, x1, y1 = places[i % len(places)]
        if n not in pics:
            g = cv2.cvtColor(cv2.imread(str(root / ("photos/dragon/%d.jpg" % n))), cv2.COLOR_BGR2GRAY).astype(np.float32) + 4
            d = np.log(g) - np.log(cv2.GaussianBlur(g, (0, 0), blur))
            pics[n] = d
        a, b = int(r.integers(x0, x1 - 2 * patch + 1)), int(r.integers(y0, y1 - 2 * patch + 1))
        d = pics[n][b:b + 2 * patch, a:a + 2 * patch]
        d = (d - d.mean()) / (d.std() + 1e-6)
        if r.random() < 0.5: d = d[:, ::-1]
        ys, xs = (np.arange(2 * patch) + r.integers(size)) % size, (np.arange(2 * patch) + r.integers(size)) % size
        acc[np.ix_(ys, xs)] += d * w; wgt[np.ix_(ys, xs)] += w * w
    t = acc / np.sqrt(wgt + 1e-4)
    return (t / t.std()).astype(np.float32)
FLEECE = swatch([(3, 440, 690, 590, 800), (3, 440, 850, 590, 960), (1, 640, 1220, 760, 1450), (1, 780, 1220, 900, 1450), (2, 880, 740, 1010, 900), (4, 640, 1120, 780, 1290)])
DARKPILE = swatch([(4, 1060, 960, 1160, 1060), (4, 480, 860, 580, 960)], seed=2)
def cloth(t, q, n, scale):
    """The tile wrapped round the toy from three sides, keeping its contrast where they blend."""
    w = np.abs(n) ** 5
    w /= w.sum(1)[:, None] + 1e-9
    pick = lambda a, b: ndi.map_coordinates(t, [(-b * scale) % 512, (a * scale) % 512], order=1, mode="grid-wrap")
    s = pick(q[:, 2] + 0.31, q[:, 1]) * w[:, 0] + pick(q[:, 0] + 0.17, q[:, 2]) * w[:, 1] + pick(q[:, 0], q[:, 1]) * w[:, 2]
    return s / np.sqrt((w * w).sum(1))
PXM = 1 / 0.00076  # the photos show 0.76 mm of toy (as the game sizes him) in a pixel

# ---------- paint
COL = {"green": [(.19, .23, .18), (.418, .474, .374), (.59, .635, .515)], "grey": [(.37, .34, .305), (.645, .61, .56), (.80, .765, .715)], "dark": [(.09, .075, .09), (.225, .19, .215), (.36, .32, .35)],
       "band": [(.11, .095, .11), (.27, .235, .26), (.42, .375, .405)], "grip": [(.03, .025, .03), (.085, .07, .075), (.17, .145, .15)], "leaf": [(.12, .19, .07), (.29, .42, .165), (.44, .56, .28)],
       "ink": [(.02, .02, .025)] * 3, "mouth": [(.10, .03, .04), (.34, .10, .12), (.5, .18, .2)]}  # deep in the pile, on it, its tips
rgb, high, fuzz = np.zeros((SIZE, SIZE, 3), np.float32), np.zeros((SIZE, SIZE), np.float32), np.zeros((SIZE, SIZE), np.float32)
owner = np.array([c["p"] for c in charts] + [-1])[own]
for pi, p in enumerate(pieces):
    m = owner == pi
    if not m.any(): continue
    a = img[m]
    v, n = a[:, :3].astype(np.float64), a[:, 3:].astype(np.float64)
    n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9
    q = v + AT[p["part"]]
    mat, part = p["mat"], p["part"]
    turn = {"drake_arm": rot([0.1, 0, 0.42]), "drake_wing_a": rot(WING_REST), "drake_wing_b": rot(WING_REST)}.get(part, np.eye(3))
    c1, c2 = closed(place(part, v), n @ turn.T)
    grey = np.zeros(len(q), np.float32)
    d = np.full(len(q), 9.0, np.float32)
    lip = np.zeros(len(q), np.float32)
    pile = cloth(FLEECE if mat == "fur" else DARKPILE, q, n, PXM)
    if mat == "fur":
        d = seams(part, q, n)
        edge = pile * 0.0012
        if part in ("drake_head", "drake_jaw"):  # the shut mouth: a deep crease that fades at its corners
            lip = np.exp(-(MOUTH(q) / 0.0032) ** 2) * np.clip((0.118 - np.abs(q[:, 0])) / 0.03, 0, 1) * (q[:, 2] < -0.2)
        if part == "drake_belly": grey = np.clip((panel_z(q[:, 1]) - q[:, 2] + edge) / 0.0015 + 0.5, 0, 1)
        elif part.startswith("drake_tail"): grey = np.clip((-tail_side(q) + edge) / 0.0015 + 0.5, 0, 1)
        amp, bump, up = 0.34, 0.0016, 1.0
    elif mat in ("dark", "band"):
        if part.startswith("drake_wing"):
            d = STITCH.query(q[:, :2])[0].astype(np.float32)
            if mat == "dark": d = np.minimum(d, np.abs(RIMT.query(q[:, :2])[0] - 0.0125))
        amp, bump, up = 0.30, 0.0009, 0.55
    elif mat in ("leaf", "grip"):
        pile = cloth(DARKPILE, q, n, PXM * 0.6)
        amp, bump, up = 0.30, 0.0005, 0.0
    else:
        amp, bump, up = 0.25 if mat == "mouth" else 0.0, 0.0004, 0.0
    t = np.clip(pile * amp, -1, 1)[:, None]
    def shade(k):
        lo3, mid, tip = (np.array(x) for x in COL[k])
        return np.where(t < 0, mid + (lo3 - mid) * -t, mid + (tip - mid) * t)
    col = shade({"fur": "green"}.get(mat, mat))
    if grey.any(): col = col + (shade("grey") - col) * grey[:, None]
    col = col * (1 + 0.05 * noise3(q, 0.09, 21) + 0.035 * noise3(q, 0.02, 22))[:, None]  # brushed this way and that
    thread = np.exp(-(d / 0.0017) ** 2) * (0.75 + 0.25 * np.sin(q.sum(1) * 900))
    dip = np.exp(-(d / 0.0065) ** 2)
    dark = 1 - (0.55 if mat != "fur" else 0.26) * thread - (0.16 if mat != "fur" else 0.09) * dip
    warm = np.maximum(np.stack([1 - 0.55 * c1, 1 - 0.53 * c1, 1 - 0.49 * c1], 1) * (1 - 0.3 * c2)[:, None], 0.42)  # shadow is a touch blue
    rgb[m] = col * (dark * (1 - 0.62 * lip))[:, None] * warm
    high[m] = pile * bump - 0.002 * dip - 0.001 * thread
    fuzz[m] = np.clip(0.5 + pile * 0.28, 0.02, 1) * up * (1 - 0.7 * dip)

# colours run a little past each patch's edge so no gaps show, then the bumps
def spread(a, mask, steps=5):
    a, mask = a.copy(), mask.copy()
    for _ in range(steps):
        k = np.ones((3, 3), np.float32)
        w = cv2.filter2D(mask.astype(np.float32), -1, k, borderType=cv2.BORDER_CONSTANT)
        s = cv2.filter2D(a * (mask[..., None] if a.ndim == 3 else mask), -1, k, borderType=cv2.BORDER_CONSTANT)
        new = ~mask & (w > 0)
        a[new] = s[new] / (w[new][:, None] if a.ndim == 3 else w[new])
        mask |= new
    return a
mask = own >= 0
rgb, high, fuzz = spread(rgb, mask), spread(high, mask), spread(fuzz, mask)
rgb[~mask & (rgb.sum(2) == 0)] = (.44, .48, .36)
gx, gy = cv2.Sobel(high, cv2.CV_32F, 1, 0, scale=0.125) * lo, cv2.Sobel(high, cv2.CV_32F, 0, 1, scale=0.125) * lo
nz = np.stack([-gx, gy, np.ones_like(gx)], 2)
nz /= np.linalg.norm(nz, axis=2)[..., None]
to8 = lambda a: np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)
# (webp throws away the colour under a clear pixel, so the fuzz never goes quite to nothing)
cv2.imwrite(str(OUT / "dragon_skin.webp"), np.dstack([to8(rgb)[..., ::-1], np.maximum(to8(fuzz), 6)]), [cv2.IMWRITE_WEBP_QUALITY, 95])
cv2.imwrite(str(OUT / "dragon_bump.webp"), to8(nz * 0.5 + 0.5)[..., ::-1], [cv2.IMWRITE_WEBP_QUALITY, 96])

# ---------- the finished parts, one mesh each
out = trimesh.Scene()
tris = 0
for part in AT:
    vs, ns, uvs, fs, k = [], [], [], [], 0
    if part in SKINNED:
        for c in charts:
            p = pieces[c["p"]]
            if p["part"] != part: continue
            vs.append(p["v"][c["vs"]]); ns.append(p["n"][c["vs"]]); uvs.append(c["px"] / SIZE); fs.append(c["f"] + k); k += len(c["vs"])
    else:
        for p in pieces:
            if p["part"] != part: continue
            vs.append(p["v"]); ns.append(p["n"]); uvs.append(np.zeros((len(p["v"]), 2))); fs.append(p["f"] + k); k += len(p["v"])
    uv = np.concatenate(uvs) * [1, -1] + [0, 1]  # trimesh counts v from the bottom
    f = np.concatenate(fs)
    vis = trimesh.visual.TextureVisuals(uv=uv, material=trimesh.visual.material.PBRMaterial(name="skin"))
    out.add_geometry(trimesh.Trimesh(np.concatenate(vs), f, vertex_normals=np.concatenate(ns), visual=vis, process=False), node_name=part, geom_name=part)
    tris += len(f)
    print("%-14s %6d triangles" % (part, len(f)))
out.export(OUT / "dragon.glb", include_normals=True)
print("all", tris)
