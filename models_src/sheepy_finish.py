#!/usr/bin/env python3
"""Makes Sheepy from the photos of the real toy (photos/sheepy): soft shapes measured off the pictures, a skin whose
wool, bare knit, tan plush and stitches come from the pictures, and tufts of his own wool cut out to stand on top.
    python3 models_src/sheepy_finish.py    -> game/models/parts/sheepy_toy.glb, sheepy_skin.webp, sheepy_bump.webp
Godot's axes: x = his right... seen from the front it is on the left; y = up, -z = his front, in metres (he is 1 tall)."""
import json, pathlib, re, struct, sys
import numpy as np, cv2
from numba import njit
from scipy import ndimage as ndi
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from skimage.measure import marching_cubes
root = pathlib.Path(__file__).resolve().parent.parent
OUT = root / "game/models/parts"
SIZE, STRIP = 2048, 256  # the skin, and the strip along its foot that holds the cut-out tufts
rng = np.random.default_rng(7)
A = np.array

# ---------- joints: one set of numbers, read from the body script
src = (root / "game/scripts/lambkin.gd").read_text()
def const(n):
    return A([float(v) for v in re.search(r"const %s := Vector3\(([^()]*)\)" % n, src).group(1).split(",")])
AT = {"body": np.zeros(3), "scarf": np.zeros(3), "head": const("HEAD"), "ear": const("HEAD") + const("EAR"), "arm": const("ARM"), "leg": const("LEG"), "tail": const("TAIL")}
def turn(x, y, z):
    cx, cy, cz, sx, sy, sz = np.cos(x), np.cos(y), np.cos(z), np.sin(x), np.sin(y), np.sin(z)
    return A([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ A([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ A([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
REST = {"arm": turn(0, 0, 0.35)}  # how each hangs when he stands still (toy.gd)

# ---------- the shapes, as distances to their surface (each in its own part's place)
def noise3(q, size, seed):
    g = ndi.gaussian_filter(np.random.default_rng(seed).normal(size=(40, 40, 40)), 1.0, mode="wrap")
    g /= g.std() * 2
    return ndi.map_coordinates(g, (q / size * 1.6).T % 40, order=1, mode="grid-wrap")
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

BY = A([.125, .16, .20, .26, .32, .40, .48, .55, .60, .66])
BW = A([.02, .120, .185, .222, .232, .224, .202, .178, .138, .09])  # half as wide as he is there
def torso(q):
    x, y, z = q.T
    w = np.interp(y, BY, BW)
    w = (w + np.interp(y - .02, BY, BW) + np.interp(y + .02, BY, BW)) / 3
    d = w * np.interp(y, [.2, .32, .5, .62], [.66, .64, .62, .72])
    zc = np.interp(y, [.15, .3, .45, .6], [0, -.012, -.006, .0])
    s = np.hypot(x / w, (z - zc) / d)
    return np.maximum((s - 1) * np.minimum(w, d) * 0.9, np.maximum(BY[0] + .02 - y, y - .655)) - lumps(q, 11)
def skull(q):
    q = q + AT["head"]
    return smin(ell(q, (0, .806, .012), (.200, .172, .158)), ell(q, (0, .728, .02), (.176, .118, .135)), .04) - lumps(q, 21, .8)
# stitches traced on the front photo (pixels of the crop), and the way from there to him
def P(px):  # crop pixels -> x, y on his face; the head lies tilted 5 degrees in the picture
    d, a = (A(px, float) - A([432, 277])) / 1150.0, .075
    return np.stack([d[:, 1] * np.sin(a) - d[:, 0] * np.cos(a), .752 - d[:, 0] * np.sin(a) - d[:, 1] * np.cos(a)], 1)
def Pinv(x, y):
    a, u = .075, y - .752
    return 432 + (-x * np.cos(a) - u * np.sin(a)) * 1150, 277 + (x * np.sin(a) - u * np.cos(a)) * 1150
Z = lambda pts: [(240 + x / 3, 40 + y / 3) for x, y in pts]  # traced on the 3x zoom
STITCH = [P(Z(s)) for s in ([(486, 628), (520, 662), (550, 690), (573, 712)], [(670, 608), (648, 645), (612, 684), (573, 712)], [(573, 712), (572, 760), (590, 830), (602, 920), (612, 1000), (617, 1076)],
          [(322, 958), (330, 1005), (365, 1042), (430, 1064), (520, 1082), (617, 1076), (680, 1078), (740, 1048), (790, 1028), (860, 1036), (915, 1018), (944, 985), (940, 925)])]
def dense(p, step=.0012):
    out = [np.linspace(a, b, max(int(np.linalg.norm(b - a) / step), 2)) for a, b in zip(p[:-1], p[1:])]
    return np.concatenate(out)
from scipy.spatial import cKDTree
SEW = cKDTree(np.concatenate([dense(s) for s in STITCH]))
NOSE = cKDTree(np.concatenate([dense(s) for s in STITCH[:2]]))
def muzzle(q, dents=True):
    q = q + AT["head"]
    f = smin(ell(q, (0, .757, -.100), (.180, .146, .148)), ell(q, (0, .872, -.106), (.118, .082, .080)), .085)
    f = smin(f, ell(q, (0, .686, -.105), (.158, .088, .118)), .05)
    if dents:
        d = SEW.query(q[:, :2])[0]
        f = f + np.where(q[:, 2] < -.13, .0055 * np.exp(-(d / .010) ** 2), 0)
    return f - .0022 * noise3(q, .06, 31)
def head(q):
    a, b = skull(q), muzzle(q)
    return smin(a, b, .006)
def earspace(q):
    """Ear's own directions: along it, across it, and out of its hollow."""
    u = A([.91, .36, .03]); w = A([.52, -.68, -.46]); u /= np.linalg.norm(u); w -= u * (u @ w); w /= np.linalg.norm(w)
    v = np.cross(w, u)
    return q @ u, q @ v, q @ w
def ear_mid(u, v):
    r2 = ((u - .092) / .104) ** 2 + (v / .108) ** 2
    c = .088 * (1 + .5 * np.exp(-(u / .06) ** 2)) * np.where(v < 0, 1.0, .82)  # the front half folds down further
    m = c * np.abs(v / .108) ** 1.7 + .02 * ((u - .09) / .1) ** 2 - .02
    return m, r2, 1 / np.sqrt(1 + (1.7 * c / .108 * np.abs(v / .108) ** .7) ** 2)
def ear(q):
    u, v, w = earspace(q)
    m, r2, k = ear_mid(u, v)
    t = .0165 * np.sqrt(np.clip(1.02 - r2, 0, 1))
    edge = (np.sqrt(r2) - 1.0) * .095
    gap = np.abs(w - m) * k
    return np.where(edge > 0, np.hypot(edge, gap), gap - t) - .005 - lumps(q, 41, .3)
def arm(q):
    return smin(cap(q, (-.012, .012, 0), (.0, -.10, -.004), .050, .066), cap(q, (0, -.10, -.004), (.004, -.178, -.012), .066, .068), .03) - lumps(q + AT["arm"], 51, .8)
def leg(q):
    f = smin(cap(q, (-.012, .03, .012), (0, -.07, 0), .070, .080), ell(q, (.008, -.118, -.030), (.100, .076, .112)), .06)
    return np.maximum(f, -(q[:, 1] + .188) * .9) - lumps(q + AT["leg"], 61, .7)
def tail(q):
    return smin(cap(q, (0, -.005, -.02), (0, .012, .065), .036, .044), ell(q, (0, .012, .098), (.056, .036, .050)), .03) - lumps(q + AT["tail"], 71, .3)
SHAPE = {"body": torso, "head": head, "ear": ear, "arm": arm, "leg": leg, "tail": tail}
SPLIT = ("ear", "arm", "leg")  # there are two of these, one the other's mirror

# the scarf is a folded band, swept round his neck, with its knot at the back
def scarf():
    n, m = 64, 14
    v, f = [], []
    for i in range(n):
        a = 2 * np.pi * i / n  # 0 = front
        front = np.clip(np.cos(a), 0, 1)
        k = A([np.sin(a), 0, -np.cos(a)])
        lump = lambda sz, sd: float(noise3(A([k * .15]), sz, sd)[0])
        c = A([k[0] * .167, .603 - .026 * front ** 2 + .005 * lump(.09, 83), k[2] * (.134 + .030 * front ** 3) - .004]) + k * .004 * lump(.05, 84)
        h = .024 + .016 * front + .004 * lump(.07, 85)
        for j in range(m):
            b = 2 * np.pi * j / m
            groove = .0065 * np.exp(-((np.sin(b) - .25 * lump(.12, 86)) / .28) ** 2) * (np.cos(b) > 0)  # between the two rolls
            crease = .0035 * lump(.028, 87 + (np.sin(b) > 0))
            v.append(c + k * (np.cos(b) * .0155 - groove + crease - .012 * front * np.sin(b)) + A([0, 1, 0]) * np.sin(b) * h)
    for i in range(n):
        for j in range(m):
            a, b, c, d = i * m + j, ((i + 1) % n) * m + j, ((i + 1) % n) * m + (j + 1) % m, i * m + (j + 1) % m
            f += [(a, b, c), (a, c, d)]
    v, f = A(v), A(f)
    c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    if ((v[f].mean(1) - A([0, .59, 0])) * c).sum() < 0: f = f[:, ::-1]
    knot = lambda q: smin(ell(q, (.018, .598, .136), (.030, .023, .020)), smin(cap(q, (.02, .592, .138), (.074, .566, .146), .013, .015), cap(q, (.012, .592, .140), (-.034, .580, .150), .012, .010), .008), .010) - .002 * noise3(q, .02, 81)
    kv, kf = mesh_of(knot, A([-.09, .53, .09]), A([.12, .65, .19]), .0085)
    return np.concatenate([v, kv]), np.concatenate([f, kf + len(v)])

def grad(fn, v, e=.0015):
    return np.stack([fn(v + A(d) * e) - fn(v - A(d) * e) for d in np.eye(3)], 1) / (2 * e)
def mesh_of(fn, lo, hi, step):
    ax = [np.arange(a, b + step, step) for a, b in zip(lo, hi)]
    g = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
    vol = fn(g.reshape(-1, 3)).reshape(g.shape[:3])
    v, f, _, _ = marching_cubes(vol, 0, spacing=(step,) * 3)
    v = v + lo
    e = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0)
    cnt = np.maximum(np.bincount(e.ravel(), minlength=len(v)), 1)[:, None]
    for _ in range(6):  # even the triangles out, keeping them on the surface
        s = np.zeros_like(v); np.add.at(s, e[:, 0], v[e[:, 1]]); np.add.at(s, e[:, 1], v[e[:, 0]])
        v = v + (s / cnt - v) * .6
        for _ in range(2):
            g = grad(fn, v); v = v - g * (fn(v) / np.maximum((g * g).sum(1), .2))[:, None].clip(-step * .5, step * .5)
    # collapse slivers: marching cubes leaves many tiny triangles
    c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    f = f[np.linalg.norm(c, axis=1) > 1e-12]
    c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    if (grad(fn, v[f].mean(1)) * c).sum() < 0: f = f[:, ::-1]
    return v, f.astype(np.int64)
def normals(v, f):
    c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    n = np.zeros_like(v)
    for i in range(3): np.add.at(n, f[:, i], c)
    return n / (np.linalg.norm(n, axis=1)[:, None] + 1e-12)

STEP = {"body": .0215, "head": .0185, "ear": .0140, "arm": .0185, "leg": .0190, "tail": .0150}
BOX = {"body": ((-.27, .10, -.2), (.27, .69, .2)), "head": ((-.24, -.02, -.29), (.24, .42, .21)), "ear": ((-.09, -.19, -.17), (.26, .24, .17)), "arm": ((-.11, -.29, -.12), (.11, .10, .11)),
       "leg": ((-.13, -.22, -.18), (.14, .14, .13)), "tail": ((-.10, -.08, -.08), (.10, .10, .18))}
pieces = {}
for part, fn in SHAPE.items():
    v, f = mesh_of(fn, A(BOX[part][0]), A(BOX[part][1]), STEP[part])
    pieces[part] = [v, f, normals(v, f)]
v, f = scarf()
pieces["scarf"] = [v, f, normals(v, f)]
for k, p in pieces.items(): print("%-6s %5d triangles" % (k, len(p[1])))

# ---------- how closed-in each place is on the standing toy, straight from the shapes
def world(part, v):
    return v @ REST.get(part, np.eye(3)).T + AT[part]
LOOSE = {"body": "arm", "arm": "body"}  # his arms swing, so they never shade his sides for good
def dist(w, skip=None):
    d = w[:, 1] + .045  # the floor, not too heavily: he picks his feet up
    for part, fn in SHAPE.items():
        if part == skip: continue
        for side in ((1, -1) if part in SPLIT else (1,)):
            q = (w * [side, 1, 1] - AT[part]) @ REST.get(part, np.eye(3))
            d = np.minimum(d, fn(q))
    r = np.hypot(w[:, 0] / .150, w[:, 2] / .13) - 1
    return np.minimum(d, np.hypot(np.maximum(np.abs(r) * .13 - .012, 0), np.maximum(np.abs(w[:, 1] - .59) - .03, 0)))
def shade_of(part, v, n):
    w, m = world(part, v), n @ REST.get(part, np.eye(3)).T
    s = np.ones(len(v))
    for h, k in ((.012, .22), (.03, .30), (.07, .30), (.14, .22)):
        s -= k * np.clip(1 - dist(w + m * h, LOOSE.get(part)) / h, 0, 1)
    return .40 + .60 * np.clip(s, 0, 1)

# ---------- pictures of him: brightness detail only, with the lamp's own light and shade taken out
def photo(n, flip=False):
    im = cv2.imread(str(root / "photos/sheepy" / n))
    return cv2.rotate(im, cv2.ROTATE_90_COUNTERCLOCKWISE) if flip else im
FRONT, BACK = photo("front.jpg", True), photo("back.jpg", True)
FRONT, BACK = FRONT[580:1720, 250:1250], BACK[670:1820, 320:1220]
def woolly(im):
    """Which pixels are wool: pale and not brown."""
    f = cv2.GaussianBlur(im, (0, 0), .8).astype(np.float32)
    s = np.clip((f[..., 0] / (f[..., 2] + 1) - .78) / .08, 0, 1) * np.clip((f[..., 1] - 78) / 30, 0, 1)
    return s
def detail(im, sigma, mask=None):
    g = np.log(cv2.cvtColor(im, cv2.COLOR_BGR2GRAY).astype(np.float32) + 6)
    if mask is None: return g - cv2.GaussianBlur(g, (0, 0), sigma)
    m = mask.astype(np.float32) + 1e-4
    return (g - cv2.GaussianBlur(g * m, (0, 0), sigma) / cv2.GaussianBlur(m, (0, 0), sigma)) * (mask > .5)
WF, WB = woolly(FRONT), woolly(BACK)
DF, DB = detail(FRONT, 26, WF), detail(BACK, 26, WB)
TANF = detail(FRONT, 14)

# a tile of wool that repeats: patches of the photos laid over each other, cut along the gaps between tufts
def tile(jobs, size=640, patch=44, count=700, seed=1, hard=.55):
    r = np.random.default_rng(seed)
    best, val = np.full((size, size), -9, np.float32), np.zeros((size, size), np.float32)
    yy, xx = np.mgrid[-patch:patch, -patch:patch] + .5
    fall = 1 - np.hypot(xx, yy) / patch
    for i in range(count):
        d, (x0, y0, x1, y1) = jobs[i % len(jobs)]
        a, b = int(r.integers(x0, x1 - 2 * patch + 1)), int(r.integers(y0, y1 - 2 * patch + 1))
        c = d[b:b + 2 * patch, a:a + 2 * patch]
        c = (c - np.median(c)) / (jobs_std[id(d)] * .4 + c.std() * .6)
        if r.random() < .5: c = c[:, ::-1]
        ys, xs = (np.arange(2 * patch) + r.integers(size)) % size, (np.arange(2 * patch) + r.integers(size)) % size
        s = np.minimum(fall * 1.6, .8) + hard * .5 * cv2.GaussianBlur(c, (0, 0), 1.2)
        s = np.where(fall < .02, -9, s)
        k = np.ix_(ys, xs)
        t = np.clip((s - best[k]) / .12 + .5, 0, 1)
        val[k] = val[k] * (1 - t) + c * t
        best[k] = np.maximum(best[k], s)
    return (val - val.mean()) / val.std()
jobs_std = {id(DF): .17, id(DB): .17, id(TANF): .07}
WOOL = tile([(DF, (55, 385, 230, 510)), (DF, (690, 380, 900, 500)), (DF, (255, 915, 440, 1060)), (DF, (520, 930, 710, 1070)), (DB, (300, 90, 640, 330)), (DB, (300, 90, 640, 330))])
TAN = tile([(TANF, (300, 160, 400, 240)), (TANF, (480, 160, 590, 250)), (TANF, (380, 140, 500, 235))], patch=38, count=900, seed=3, hard=.35)

def wrap(t, q, n, scale):
    w = np.abs(n) ** 6; w /= w.sum(1)[:, None] + 1e-9
    k = len(t)
    pick = lambda a, b: ndi.map_coordinates(t, [(-b * scale) % k, (a * scale) % k], order=1, mode="grid-wrap")
    s = pick(q[:, 2] + .31, q[:, 1]) * w[:, 0] + pick(q[:, 0] + .17, q[:, 2]) * w[:, 1] + pick(q[:, 0], q[:, 1]) * w[:, 2]
    return s / np.sqrt((w * w).sum(1))

# where a point of him is in each picture: (detail, wool mask, which way he faces it, map)
S = 1075.0
def look(im, x, y):
    return ndi.map_coordinates(im, [y, x], order=1, mode="nearest")
VIEWS = {  # part: [(picture, mask, facing, function to pixels)]
    "body": [(DF, WF, (0, 0, -1), lambda q: (502 - q[:, 0] * S, 1100 - q[:, 1] * S)), (DB, WB, (0, 0, 1), lambda q: (437 + q[:, 0] * S * .92, 853 - (q[:, 1] - .16) * S * .92))],
    "head": [(DB, WB, (0, 0, 1), lambda q: (431 + q[:, 0] * S * 1.02, 34 + (.978 - q[:, 1]) * S * 1.02))],
    "leg": [(DF, WF, (0, 0, -1), lambda q: (490 - q[:, 0] * S * 1.03, 1100 - q[:, 1] * S))],
    "arm": [(DF, WF, (0, 0, -1), lambda q: (262 + (q[:, 1] - AT["arm"][1]) * S, 445 - (q[:, 0] - AT["arm"][0]) * S))],
}

# ---------- what covers each place: wool, tan plush, or both sides of the seam between
def tan_of(part, v, n):
    """> 0 on the tan plush, in metres from the seam."""
    if part == "head": return skull(v) - muzzle(v, False)
    if part == "ear":
        u, a, w = earspace(v); m, r2, c = ear_mid(u, a)
        return np.minimum((w - m) * c - .001, (1.0 - np.sqrt(r2)) * .1 + .008)
    if part == "leg": return -(v[:, 1] + .163 + .55 * np.minimum(v[:, 2] + .045, 0))
    if part == "tail": return np.minimum(-(v[:, 1] - .004) + .2 * (v[:, 2] - .07), (v[:, 2] - .045)) 
    return np.full(len(v), -1.0)

# ---------- flat charts, as for Dragon: pressed flat along the way they mostly face, then packed together
AX = A([[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]], float)
UVW = {0: (2, 1, -1), 1: (2, 1, 1), 2: (0, 2, 1), 3: (0, 2, -1), 4: (0, 1, 1), 5: (0, 1, -1)}
charts = []
for part, (v, f, n) in pieces.items():
    fn = n[f].mean(1)
    lab = (fn @ AX.T).argmax(1)
    e = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), axis=1)
    key = e[:, 0] * len(v) + e[:, 1]
    fid = np.tile(np.arange(len(f)), 3)
    o = np.argsort(key, kind="stable"); same = key[o][1:] == key[o][:-1]
    I, J = fid[o][:-1][same], fid[o][1:][same]
    for it in range(40):
        ok = lab[I] == lab[J]
        k, comp = connected_components(coo_matrix((np.ones(ok.sum()), (I[ok], J[ok])), shape=(len(f),) * 2), directed=False)
        size = np.bincount(comp)
        small = size[comp] < 25
        if not small.any() or it == 39: break
        cand = np.concatenate([np.stack([I, J], 1), np.stack([J, I], 1)])
        cand = cand[(comp[cand[:, 0]] != comp[cand[:, 1]]) & small[cand[:, 0]] & (size[comp[cand[:, 1]]] >= size[comp[cand[:, 0]]])]
        cand = cand[(fn[cand[:, 0]] * AX[lab[cand[:, 1]]]).sum(1) > .12]
        if not len(cand): break
        lab[cand[:, 0]] = lab[cand[:, 1]]
    for c in range(k):
        fs = f[comp == c]
        a = lab[np.argmax(comp == c)]
        i, j, s = UVW[a]
        vs, inv = np.unique(fs, return_inverse=True)
        uv = np.stack([v[vs, i] * s, v[vs, j]], 1)
        big = 1.35 if part == "head" and a == 5 else (.8 if part == "scarf" else 1.0)  # his face gets the sharpest cloth
        charts.append({"p": part, "vs": vs, "f": inv.reshape(-1, 3), "uv": (uv - uv.min(0)) * big, "wh": np.ptp(uv, axis=0) * big, "big": big})
PAD, FULL = 6, SIZE - STRIP
def pack(scale):
    x = y = row = 0
    for c in sorted(charts, key=lambda c: -c["wh"][1]):
        w, h = np.ceil(c["wh"] * scale).astype(int) + PAD
        if x + w > SIZE: x, y, row = 0, y + row, 0
        if w > SIZE or y + h > FULL: return False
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
                u = ((x + .5 - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y + .5 - a[1])) / den
                w = ((b[0] - a[0]) * (y + .5 - a[1]) - (x + .5 - a[0]) * (b[1] - a[1])) / den
                if u >= -1e-4 and w >= -1e-4 and u + w <= 1.0001:
                    own[y, x] = tag
                    for k in range(att.shape[1]):
                        img[y, x, k] = att[f[t, 0], k] * (1 - u - w) + att[f[t, 1], k] * u + att[f[t, 2], k] * w
img = np.zeros((SIZE, SIZE, 7), np.float32)
own = np.full((SIZE, SIZE), -1, np.int32)
for ci, c in enumerate(charts):
    v, f, n = pieces[c["p"]]
    px = c["uv"] * lo
    px[:, 1] = c["wh"][1] * lo - px[:, 1]
    c["px"] = px + c["at"]
    ao = shade_of(c["p"], v[c["vs"]], n[c["vs"]]) if c["p"] != "scarf" else np.ones(len(c["vs"]))
    raster(c["px"], c["f"].astype(np.int64), np.concatenate([v[c["vs"]], n[c["vs"]], ao[:, None]], 1).astype(np.float32), img, own, ci)

# ---------- paint
def ramp(t, deep, mid, tip):
    t = np.clip(t, -1, 1)[:, None]
    deep, mid, tip = A(deep), A(mid), A(tip)
    return np.where(t < 0, mid + (deep - mid) * -t, mid + (tip - mid) * t)
CREAM = ((.56, .51, .44), (.915, .893, .845), (1.0, .99, .965))
PLUSH = ((.53, .44, .355), (.745, .65, .55), (.87, .79, .69))
def wool_at(part, v, n):
    """The wool's light and dark at points of a part: off the picture where one shows it, else from the tile."""
    q = v + AT[part]
    t = wrap(WOOL, q, n, S * .95) * .46
    for d, mask, to, px in VIEWS.get(part, []):
        x, y = px(q)
        w = np.clip((n @ A(to, float) - .42 + .05 * t) / .14, 0, 1)
        w = w * np.clip((look(cv2.erode(mask, np.ones((9, 9))), x, y) - .4) / .3, 0, 1)
        t = t * (1 - w) + np.clip(look(d, x, y) / .17 * .40, -1.3, 1.3) * w
    return t
rgb, high = np.zeros((SIZE, SIZE, 3), np.float32), np.zeros((SIZE, SIZE), np.float32)
owner = A([c["p"] for c in charts] + ["-"])[own]
grain = lambda q, s: noise3(q, .004, s)
for part, (pv, pf, pn) in pieces.items():
    m = owner == part
    a = img[m].astype(np.float64)
    v, n, ao = a[:, :3], a[:, 3:6], a[:, 6]
    n = n / (np.linalg.norm(n, axis=1)[:, None] + 1e-9)
    q = v + AT[part]
    if part == "scarf":
        fine = grain(q * [1, 1.6, 1], 91) * .5 + noise3(q, .03, 92) * .5
        col = ramp(fine * .5, (.018, .020, .034), (.050, .054, .084), (.115, .12, .165))
        ang, up = np.arctan2(q[:, 0], -q[:, 2]), q[:, 1] - (.603 - .026 * np.clip(-q[:, 2] / .15, 0, 1) ** 2)
        s, t = ang * .145, up  # print: a leaf sprig and loose brush marks, nothing that spells anything
        outer = (n * np.stack([np.sin(ang), 0 * ang, -np.cos(ang)], 1)).sum(1) > .3
        ink = np.zeros(len(q))
        for cx, cy, k in ((.045, -.016, 1), (-.21, .002, -1)):
            x, y = (s - cx) * k, t - cy
            ink = np.maximum(ink, np.clip(1.5 - np.abs(y - .1 * x) / .0009, 0, 1) * (np.abs(x) < .024))
            w = np.abs((x * .8 - np.abs(y) * .9) % .0062 - .0031)
            ink = np.maximum(ink, np.clip(1.6 - w / .0009, 0, 1) * (np.abs(x) < .022) * (np.abs(y) < .0105 * np.clip(1.25 - np.abs(x + .004) / .024, 0, 1)))
        for cx, cy, ax, ay in ((-.02, .006, .6, 1), (-.045, -.004, -.5, 1), (.004, .012, 1, .35), (-.075, .010, .5, 1), (-.10, -.008, -.7, 1), (.09, .012, .9, .5), (.115, .004, .3, 1)):
            l = np.hypot(ax, ay); x, y = ((s - cx) * ax + (t - cy) * ay) / l, ((s - cx) * ay - (t - cy) * ax) / l
            ink = np.maximum(ink, np.clip(1.5 - np.abs(y - 9 * x * x) / .0019, 0, 1) * (np.abs(x) < .0075))
        ink = ink * outer * np.clip(1.0 + .5 * grain(q, 93), 0, 1)
        col = col * (1 - ink[:, None] * .93) + A([.86, .87, .88]) * ink[:, None] * .93
        hem = np.exp(-((np.abs(up) - .021) / .0016) ** 2) * outer
        rgb[m] = col * (1 - .35 * hem)[:, None]
        high[m] = fine * .0004 - .001 * hem
        continue
    t = wool_at(part, v, n)
    hue = noise3(q, .12, 95)
    wool = ramp(t, *CREAM) * (1 + .035 * noise3(q, .05, 94))[:, None] * (1 + hue[:, None] * A([.004, -.006, -.028]))
    d = tan_of(part, v, n)
    k = wrap(TAN, q, n, S * 1.05) * .24
    if part == "head":
        x, y = Pinv(q[:, 0], q[:, 1])
        w = np.clip((-n[:, 2] - .30) / .25, 0, 1) * np.clip((d - .006) / .012, 0, 1) * np.clip((.158 - np.abs(q[:, 0])) / .02, 0, 1) * np.clip((q[:, 1] - .620) / .012, 0, 1) * np.clip((.88 - q[:, 1]) / .02, 0, 1)
        w = np.where(SEW.query(q[:, :2])[0] < .0045, 0, w)  # the thread is sewn on below, sharp
        k = k * (1 - w) + np.clip(look(TANF, x, y) / .07 * .21, -1.2, 1.2) * w
    plush = ramp(k, *PLUSH) * (1 + .05 * noise3(q, .07, 96))[:, None]
    # wool hangs over the seam, so its edge is ragged
    on = np.clip((d + t * .006 - .001) / .0015 + .5, 0, 1)
    col = wool + (plush - wool) * on[:, None]
    h = t * .0075 * (1 - on) + k * .0004 * on
    dark = 1 - .30 * np.exp(-((d + .001) / .0035) ** 2) * (on > .3)
    if part == "head":
        s = SEW.query(q[:, :2])[0] + np.where(q[:, 2] < -.13, 0, 9)
        wide = np.where(NOSE.query(q[:, :2])[0] < .004, .0021, .0014)
        thread = np.clip(1.5 - s / wide, 0, 1)
        twist = .5 + .5 * np.sin((q[:, 0] * .7 + q[:, 1]) * 1900)
        dark = dark * (1 - .30 * np.exp(-(s / .006) ** 2))
        col = col * (1 - thread[:, None]) + (A([.075, .045, .035]) + A([.11, .075, .055]) * twist[:, None]) * thread[:, None]
        h = h - .0022 * np.exp(-(s / .0055) ** 2) + .0006 * thread * twist
    cool = np.stack([ao ** .92, ao, ao ** 1.05], 1)
    rgb[m] = col * dark[:, None] * cool
    high[m] = h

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
rgb, high = spread(rgb, mask), spread(high, mask)
rgb[~mask & (rgb.sum(2) == 0)] = CREAM[1]
alpha = np.ones((SIZE, SIZE), np.float32)

# ---------- tufts: little bunches of chenille loops like the ones that stand up on him, drawn thread by thread
CW, CH = 114, 116  # one bunch on the skin
strip = np.zeros((STRIP, SIZE, 4), np.float32)
nh = np.zeros((STRIP, SIZE), np.float32)
cells = []
yy, xx = np.mgrid[0:CH, 0:CW] + .5
def bunch(r, curly):
    val, hgt, al = np.zeros((CH, CW), np.float32), np.zeros((CH, CW), np.float32), np.zeros((CH, CW), np.float32)
    fan, lean = r.uniform(.35, .8), r.uniform(-.3, .3)
    n = r.integers(7, 10)
    for k in r.permutation(n):
        x0 = CW / 2 + (k / (n - 1) - .5) * CW * .56 + r.uniform(-4, 4)
        y0 = CH - r.uniform(2, 34)
        a = (k / (n - 1) - .5) * fan * 2 + lean + r.uniform(-.45, .45)
        L, bend, w0 = r.uniform(48, 86), r.uniform(-.75, .75), r.uniform(6.2, 8.6)
        t = np.linspace(0, 1, 44)
        ang = a + bend * t ** 1.6 + (r.uniform(1.4, 3.6) * r.choice([-1, 1]) * np.clip(t - .62, 0, 1) * 2.2 if r.random() < (.9 if curly else .3) else 0)
        px = np.clip(x0 + np.cumsum(np.sin(ang)) * L / 44, 9, CW - 9); py = np.clip(y0 - np.cumsum(np.cos(ang)) * L / 44, 9, CH)
        w = w0 * (.80 + .28 * np.sin(t * 2.6)) * np.where(t > .8, 1 - .38 * ((t - .8) / .2) ** 2, 1)
        d2 = (xx[..., None] - px) ** 2 + (yy[..., None] - py) ** 2
        q = np.sqrt(d2) / w
        i = q.argmin(-1); q = np.take_along_axis(q, i[..., None], -1)[..., 0]
        fuzzy = q + .16 * grain2[r.integers(60):, r.integers(60):][:CH, :CW]
        inside = np.clip((1 - fuzzy) * w0 * .55, 0, 1)
        up = np.sqrt(np.clip(1 - np.minimum(fuzzy, 1) ** 2, 0, 1))
        tt = t[i]
        v = -1.05 + 1.33 * up ** .8 + .32 * tt - .35 * (1 - tt) ** 2 + .13 * grain2[r.integers(60):, r.integers(60):][:CH, :CW] + r.uniform(-.10, .10)
        val = val * (1 - inside) + v * inside
        hgt = hgt * (1 - inside) + (up * .0032 + .0012 * tt) * inside
        al = np.maximum(al, inside)
    return val, hgt, al
grain2 = cv2.GaussianBlur(np.random.default_rng(4).normal(size=(200, 200)).astype(np.float32), (0, 0), .9)
grain2 /= grain2.std()
for i in range(34):
    v, hh, al = bunch(rng, i >= 17)
    ox, oy = 4 + (i % 17) * (CW + 6), 6 + (i // 17) * (CH + 8)
    strip[oy:oy + CH, ox:ox + CW, :3] = ramp(v.ravel(), *CREAM).reshape(CH, CW, 3); strip[oy:oy + CH, ox:ox + CW, 3] = al
    nh[oy:oy + CH, ox:ox + CW] = hh
    cells.append((ox, oy + FULL))
strip[..., :3] = np.where(strip[..., 3:] > 0, strip[..., :3], A(CREAM[1]))
rgb[FULL:] = strip[..., :3]; alpha[FULL:] = strip[..., 3]; high[FULL:] = nh
gx, gy = cv2.Sobel(high, cv2.CV_32F, 1, 0, scale=.125) * lo, cv2.Sobel(high, cv2.CV_32F, 0, 1, scale=.125) * lo
gx[FULL:] *= .7; gy[FULL:] *= .7
nz = np.stack([-gx, gy, np.ones_like(gx)], 2)
nz /= np.linalg.norm(nz, axis=2)[..., None]
to8 = lambda a: np.clip(a * 255 + .5, 0, 255).astype(np.uint8)
cv2.imwrite(str(OUT / "sheepy_skin.webp"), np.dstack([to8(rgb)[..., ::-1], to8(alpha)]), [cv2.IMWRITE_WEBP_QUALITY, 95])
cv2.imwrite(str(OUT / "sheepy_bump.webp"), to8(nz * .5 + .5)[..., ::-1], [cv2.IMWRITE_WEBP_QUALITY, 96])

# ---------- plant the tufts: thick on head, ears, arms and legs; on his body only where the pictures show some left
HOW_MANY = {"body": 720, "head": 600, "ear": 170, "arm": 250, "leg": 260, "tail": 60}
def thick(part, v, n):
    """0 where the wool has worn away to the knit, 1 where it is thick."""
    if part not in ("body", "head"): return np.ones(len(v))
    out, q = np.full(len(v), .8), v + AT[part]
    for (d, mk, to, px), rough in zip(VIEWS[part], (RF, RB) if part == "body" else (RB,)):
        x, y = px(q)
        w = np.clip((n @ A(to, float) - .25) / .3, 0, 1)
        out = out * (1 - w) + look(rough, x, y) * w
    if part == "head":  # rubbed bare under his ears, by the scarf
        out = np.minimum(out, np.clip(np.linalg.norm((q - A([-.18, .70, .03])) / A([.09, .05, .06]), axis=1) - .5, 0, 1))
    return out
def rough(d):  # curls make strong light and dark; bare knit is fine and even
    b = cv2.GaussianBlur(d, (0, 0), 1.6)
    s = np.sqrt(cv2.GaussianBlur(b * b, (0, 0), 7))
    return np.clip((s - .060) / .06, 0, 1)
RF, RB = rough(DF), rough(DB)
def plant(part):
    v, f, n = pieces[part]
    c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    area = np.linalg.norm(c, axis=1)
    want = HOW_MANY[part]
    t = rng.choice(len(f), want * 40, p=area / area.sum())
    b = rng.dirichlet((1, 1, 1), len(t))
    p, m = (v[f[t]] * b[..., None]).sum(1), (n[f[t]] * b[..., None]).sum(1)
    m /= np.linalg.norm(m, axis=1)[:, None]
    ok = (tan_of(part, p, m) < -.004) & (dist(world(part, p) + (m @ REST.get(part, np.eye(3)).T) * .02, LOOSE.get(part)) > .010)
    ok &= rng.random(len(p)) < thick(part, p, m) ** 2
    if part == "leg": ok &= p[:, 1] > -.168
    p, m = p[ok], m[ok]
    keep = []  # spread them out: throw away any that land on another
    cell, r = {}, np.sqrt(area.sum() / 2 / want) * .62
    for i, q in enumerate(p):
        g = tuple((q // r).astype(int))
        near = [j for dx in (-1, 0, 1) for dy in (-1, 0, 1) for dz in (-1, 0, 1) for j in cell.get((g[0] + dx, g[1] + dy, g[2] + dz), ())]
        if all(((p[j] - q) ** 2).sum() > r * r for j in near):
            keep.append(i); cell.setdefault(g, []).append(i)
        if len(keep) >= want: break
    p, m = p[keep], m[keep]
    q = p + AT[part]
    flow = np.stack([noise3(q, .13, 101), noise3(q, .13, 102), noise3(q, .13, 103)], 1) * 1.1  # combed every which way
    down = {"body": A([0, -.9, 0]), "head": A([0, -.5, .1]), "ear": A([.75, -.15, .3]), "arm": A([0, -1.0, 0]), "leg": A([0, -.7, -.2]), "tail": A([0, 0, .9])}[part]
    flow = flow + down
    if part == "head": flow = flow + (q - A([0, .97, -.06])) * 4
    flow -= m * (flow * m).sum(1)[:, None]
    flow /= np.linalg.norm(flow, axis=1)[:, None] + 1e-9
    size = {"body": .040, "head": .054, "ear": .041, "arm": .050, "leg": .052, "tail": .036}[part] * rng.uniform(.82, 1.2, len(p))
    ao = shade_of(part, p, m)
    a = rng.normal(0, 1.1 if part == "body" else .55, len(p))[:, None]  # and every bunch its own way
    flow = flow * np.cos(a) + np.cross(m, flow) * np.sin(a)
    side = np.cross(flow, m)
    vs, ns, uv, col, fs = [], [], [], [], []
    for i in range(len(p)):
        ox, oy = cells[rng.integers(17) + (17 if part == "body" or rng.random() < .25 else 0)]
        flip = rng.random() < .5
        L, W = size[i], size[i] * .49
        lift = rng.uniform(.6, 1.7)
        sag = side[i] * rng.uniform(-.18, .18) * L
        base = len(vs)
        for r_, (al, hgt) in enumerate(((-.42, -.004), (.12, .0125 * lift), (.58, .0165 * lift))):
            for s_ in (-1, 1):
                pos = p[i] + flow[i] * al * L + side[i] * s_ * W + m[i] * hgt + sag * r_ * .5
                bulge = m[i] * .85 + flow[i] * .18 * (r_ - .6) + side[i] * s_ * .30
                vs.append(pos); ns.append(bulge / np.linalg.norm(bulge))
                uu = (ox + (CW - 1 if (s_ > 0) != flip else 0) + .5) / SIZE
                uv.append((uu, (oy + CH * (1 - r_ / 2) - .5) / SIZE))
                k = (.70, .94, 1.0)[r_] * ao[i]
                col.append((k, k * .995, k * .975 if r_ else k * .95))
        for r_ in (0, 2):
            fs += [(base + r_, base + r_ + 2, base + r_ + 1), (base + r_ + 1, base + r_ + 2, base + r_ + 3)]
    fs = A(fs)
    vs, ns = A(vs), A(ns)
    c = np.cross(vs[fs[:, 1]] - vs[fs[:, 0]], vs[fs[:, 2]] - vs[fs[:, 0]])
    bad = (c * ns[fs[:, 0]]).sum(1) < 0
    fs[bad] = fs[bad][:, ::-1]
    return vs, ns, A(uv), A(col), fs

# ---------- the finished parts, one mesh each, and one more each for the tufts
blob, views, acc, meshes, nodes = bytearray(), [], [], [], []
def put(a, kind, comp, bounds=False):
    a = np.ascontiguousarray(a)
    views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes}); blob.extend(a.tobytes()); blob.extend(b"\0" * (-len(blob) % 4))
    d = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind}
    if bounds: d.update(min=a.min(0).tolist(), max=a.max(0).tolist())
    acc.append(d)
    return len(acc) - 1
def add(name, v, n, uv, f, col=None):
    a = {"POSITION": put(v.astype("<f4"), "VEC3", 5126, True), "NORMAL": put(n.astype("<f4"), "VEC3", 5126), "TEXCOORD_0": put(uv.astype("<f4"), "VEC2", 5126)}
    if col is not None: a["COLOR_0"] = put(np.concatenate([col, np.ones((len(col), 1))], 1).astype("<f4"), "VEC4", 5126)
    meshes.append({"name": name, "primitives": [{"attributes": a, "indices": put(f.astype("<u4").ravel(), "SCALAR", 5125)}]})
    nodes.append({"name": name, "mesh": len(meshes) - 1})
total = 0
for part in pieces:
    v, f, n = pieces[part]
    vs, ns, uvs, fs, k = [], [], [], [], 0
    for c in charts:
        if c["p"] != part: continue
        vs.append(v[c["vs"]]); ns.append(n[c["vs"]]); uvs.append(c["px"] / SIZE); fs.append(c["f"] + k); k += len(c["vs"])
    add(part, *(np.concatenate(z) for z in (vs, ns, uvs, fs)))
    t = 0
    if part in HOW_MANY:
        tv, tn, tuv, tc, tf = plant(part)
        add(part + "_tufts", tv, tn, tuv, tf, tc); t = len(tf)
    total += (len(f) + t) * (2 if part in SPLIT else 1)
    print("%-6s %5d + %5d tufts" % (part, len(f), t))
js = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
js += b" " * (-len(js) % 4)
(OUT / "sheepy_toy.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(blob)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
if len(sys.argv) > 1:  # a look at the workings
    chk = np.full((STRIP, SIZE, 3), (.2, .3, .1), np.float32); chk = chk * (1 - strip[..., 3:]) + strip[..., :3] * strip[..., 3:]
    cv2.imwrite(sys.argv[1] + "/strip.png", to8(chk)[..., ::-1]); cv2.imwrite(sys.argv[1] + "/skin.png", to8(rgb)[..., ::-1])
    cv2.imwrite(sys.argv[1] + "/tiles.png", to8(np.hstack([ramp(WOOL.ravel() * .4, *CREAM).reshape(640, 640, 3), ramp(TAN.ravel() * .33, *PLUSH).reshape(640, 640, 3)]))[..., ::-1])
print("all of him, without his eyes:", total)
