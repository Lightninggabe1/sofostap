"""More enemy creatures, each belonging to one army only, shaped after photographs of the real animal: heads first, then the
limbs, backs and tails that go with them. Same rules as foes.py: the neck joint is at 0, the skull's middle about .15 above it."""
from foes import *

# ================ SKINS
def sow(m, s, n=14000, seed=3, where=None):
    """Points scattered evenly over a shape, none closer than s (a number, or a function of the point)."""
    r = np.random.default_rng(seed); a = np.linalg.norm(cross(*m[:2]), axis=1); t = r.choice(len(a), n, p=a / a.sum()); P = (m[0][m[1][t]] * r.dirichlet((1, 1, 1), n)[..., None]).sum(1)
    if where is not None: P = P[where(P)]
    S = s(P) if callable(s) else np.full(len(P), s); c = S.max(); cells, keep = {}, []
    for i, p in enumerate(P):
        g = tuple((p // c).astype(int)); near = [k for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) for k in cells.get((g[0] + x, g[1] + y, g[2] + z), ())]
        if all(((p - P[k]) ** 2).sum() > S[i] ** 2 for k in near): keep.append(i); cells.setdefault(g, []).append(i)
    return P[keep], S[keep]
def shingle(m, flow, s, seed=3, long=1.0):
    """Feathers (or scales) laid like roof tiles along a flow. Gives each point its own feather's number, how far down it, across it, and in from its edge."""
    P, S = sow(m, s, seed=seed); D = flow(P); D = D / (np.linalg.norm(D, axis=1)[:, None] + 1e-9); tree = cKDTree(P)
    def at(q):
        d, i = tree.query(q, 9); rel = q[:, None] - P[i]; s_ = S[i]; al = (rel * D[i]).sum(2); ac = np.linalg.norm(rel - al[..., None] * D[i], axis=2)
        e = 1 - np.sqrt(((al / s_ - .45 * long) / (1.05 * long)) ** 2 + (ac / s_ / .66) ** 2); j = np.where(e > 0, al / s_, -9).argmax(1); k = np.arange(len(q)); return i[k, j], al[k, j] / s_[k, j], ac[k, j] / s_[k, j], np.clip(e[k, j], 0, 1)
    return at
def plumage(m, flow, s, seed=3, long=1.0, bar=0.):
    at = shingle(m, flow, s, seed, long); tone = np.random.default_rng(seed).normal(0, 1, 20000)
    def f(q):
        i, al, ac, e = at(q); barb = noise3(q, .0032, 41); v = .70 + .07 * tone[i] + .10 * step(e - .16, .2) - .30 * step(.07 - e, .06) + .07 * barb + .07 * bell(ac, .05)
        if bar: v = v * (1 - bar * step(al - .78, .14) * step(1.25 - al, .1) * (tone[i] > -.9))
        return v, .0016 * np.clip(e * 4, 0, 1) + .0003 * barb
    return f
def warty(q, n=None, big=1.0):
    a = np.clip(noise3(q, .017, 301) - .45, 0, 1.2); b = np.clip(noise3(q, .008, 302) - .2, 0, 1); c = noise3(q, .05, 303); return .66 + .10 * c + .20 * a - .07 * b + .05 * noise3(q, .003, 304), (.0052 * a + .0011 * b) * big
def wrinkled(q, n=None, along=(1, .30, 1)):
    a = noise3(q / A(along), .036, 311); cr = np.clip(1 - np.abs(a) * 3.5, 0, 1); b = noise3(q, .006, 312); return .72 + .08 * noise3(q, .05, 313) - .26 * cr + .06 * b, -.0030 * cr + .0005 * b
def chitin(q, n=None): p = np.clip(noise3(q, .0055, 321) - .55, 0, 1); a = noise3(q, .05, 322); return .62 + .12 * a - .20 * p + .05 * noise3(q * [1, .3, 1], .01, 323), -.0010 * p + .0005 * a
def over(r, h, m, col, k, hh=0.):
    """Lays a colour of its own over a dyed surface."""
    k = np.clip(k, 0, 1); return r * (1 - k[:, None]) + (A(col) if np.ndim(col) < 2 else col) * k[:, None], h + hh * k, m * (1 - k)[:, None]
def line(q, pts, w, soft=.004):
    """1 on a stripe drawn through the points; w: how wide at each."""
    return step(-chain(q, A(pts, float), w if np.ndim(w) else [w] * len(pts), .006), soft)
def ivory(q, n): return A([.72, .64, .48]) * (.86 + .10 * noise3(q * [1, .3, 1], .010, 118) + .08 * noise3(q, .03, 119))[:, None], .0005 * noise3(q * [1, .3, 1], .010, 118), np.zeros((len(q), 3))
def horny(dark, pale, y0, y1, ax=1):  # a beak or a claw that darkens along its length
    return lambda q, n: (A(pale) * (1 - np.clip((q[:, ax] - y0) / (y1 - y0), 0, 1))[:, None] + A(dark) * np.clip((q[:, ax] - y0) / (y1 - y0), 0, 1)[:, None] + .03 * noise3(q * [1, 1, .3], .012, 331)[:, None], .0006 * noise3(q * [1, 1, .3], .012, 331), np.zeros((len(q), 3)))
def nostrils(X, at, r=.005): return bell(np.linalg.norm((X - A(at)) * [1, 1, .4], axis=1), r)
def leaf(b, d, L, W, face_, curl=.02, n=(3, 5), thick=.003, tip=(.35, 1, .8, .05)):
    u = np.linspace(-1, 1, n[0]); t = np.linspace(0, 1, n[1]); d = A(d, float) / np.linalg.norm(d); face_ = A(face_, float) / np.linalg.norm(face_); s = np.cross(d, face_); s /= np.linalg.norm(s); w = W * np.interp(t, [0, .3, .65, 1], tip)
    P = A(b) + d * L * t[:, None] + face_ * (curl * np.sin(t * 3))[:, None]; return shell(P[None] + s * (u[:, None] * w)[..., None] - face_ * (np.abs(u)[:, None] * w * .35)[..., None], thick, out=lambda q: np.tile(face_, (len(q), 1)))[:2]
def head(name, f, N, ey, paint, down=.45, lo=(-.21, -.13, -.28), hi=(.21, .32, .19), faces=1800, big=1.45, skin=None, L=.020, size=.0024, res=.0090, lids=.20, **k):
    """A head from its shape f. paint(q, X, v, h, c) finishes the skin: v, h are its fur (or skin), c the eye."""
    fl = from_(N, down); e = eye(f, *ey[:5], **(ey[5] if len(ey) > 5 else {})); m = mesh_of(f, lo, hi, res); sk = skin(m, fl) if skin else (lambda q, n: fur(q, n, fl(q), L=L, size=size))
    T.put(name, m, lambda q, n: paint(q, both(q), *sk(q, n), e[3]), faces, big, key="skin", **k); T.put(name, e[0], e[2], big=2.2, gloss=1.); T.put(name, e[1], lids_paint(lids), big=1.2); return m
def whiskers(name, rows, r=.0011, col=(.60, .57, .50)):
    T.put(name, pair(join(*[tube(curve(p, 4), [r, r, r * .8, r * .3], 3) for p in rows])), flat(col, .05), inside=.6)

# ================ TONKINESE: the rainforest and the river mouths
@piece
def leopard():
    """Clouded leopard: a long broad muzzle, a stripe from the eye and one from the mouth, spots on the brow."""
    def f(q):
        X = both(q); d = ell(q, (0, .150, .010), (.122, .110, .134)); d = smin(d, neck(q, .080), .05); d = smin(d, ell(X, (.066, .102, -.050), (.056, .052, .068)), .035); d = smin(d, cap(q, (0, .116, -.090), (0, .100, -.178), .055, .043), .028)
        d = smin(d, ell(X, (.024, .088, -.190), (.031, .027, .030)), .012); d = smin(d, ell(q, (0, .056, -.158), (.034, .019, .036)), .013); d = smin(d, cap(X, (.018, .174, -.126), (.090, .196, -.088), .016, .020), .020)
        d = smin(d, cap(q, (0, .174, -.116), (0, .134, -.200), .027, .021), .018); d = smin(d, ell(q, (0, .121, -.216), (.022, .013, .012)), .006); return d - .0022 * noise3(q, .06, 403)
    N = A([0, .12, -.22])
    def paint(q, X, v, h, c):
        under = np.clip(step(.094 - q[:, 1] + .010 * noise3(q, .03, 405), .022) * step(-q[:, 2], .05) + bell(np.linalg.norm((X - A([.024, .090, -.20])) / [.034, .028, .04], axis=1), 1.) + .8 * bell(np.linalg.norm((X - A([.050, .125, -.120])) / [.03, .014, .03], axis=1), 1.), 0, 1)
        ly = .074 + .16 * np.abs(X[:, 0] - .022); mouth = bell(q[:, 1] - ly + .004, .0030) * (X[:, 0] < .058) * (q[:, 2] < -.10) + bell(q[:, 0], .0026) * (q[:, 1] < .108) * (q[:, 1] > .074) * (q[:, 2] < -.17)
        rim, nose, mouth, hole = face(q, X, N, c, .029, mouth, (0, .121, -.216), (.024, .0155, .016), 0, (.012, .118, -.228)); bars = line(X, [(.078, .146, -.092), (.104, .128, -.045), (.118, .118, .02)], [.007, .010, .012]) + line(X, [(.060, .092, -.120), (.096, .084, -.060), (.108, .080, .00)], [.005, .008, .010])
        spots = step(noise3(q, .020, 406) - .42, .18) * step(q[:, 1] - .178, .015) + line(X, [(.024, .215, -.085), (.030, .245, -.02), (.032, .245, .05), (.034, .19, .13)], [.005, .008, .010, .012]); wh = bell(np.sin(q[:, 1] * 2 * np.pi / .012) - 1, .35) * bell(np.linalg.norm((X - A([.030, .092, -.20])) / [.022, .016, .05], axis=1), 1.) * .6
        cloud = noise3(q, .050, 407); cl = (bell(cloud - .35, .14) * .8 + step(cloud - .35, .2) * .28) * step(q[:, 2] - .0, .04) * step(X[:, 0] - .05, .03); return finish(v, h, under, rim, nose, mouth + wh, hole, q, (.30, .17, .155), np.clip(bars + spots + cl, 0, 1))
    head("leopard", f, N, (.057, .152, .0225, (.56, .40, .16), "slit", dict(tilt=.38, open_=(12, 30))), paint, L=.015)
    T.put("leopard", pair(ear((.082, .228, .012), (.120, .318, .016), .042, .62, (.42, .02, -1), blunt=True, thick=.012, n=(7, 9))), ear_paint(.75, .35, .23, .32), inside=.9, key="ears"); whiskers("leopard", [[(.034, .092 + .008 * i, -.208), (.075, .090 + .016 * i, -.200), (.125, .070 + .026 * i, -.165)] for i in range(3)])
    tufts_head("leopard", "skin", 80, .042, N, lambda v, m: (v[:, 2] > -.05) & (v[:, 1] < .12) & (v[:, 1] > -.01), down=.9); tufts_head("leopard", "skin", 30, .028, N, lambda v, m: (v[:, 2] > -.04) & (v[:, 1] > .18), seed=12, crown=True)

@piece
def sunbear():
    """Sun bear: sleek and black, a short pale muzzle, ears like coins low on the skull, loose folds over the brow."""
    def f(q):
        X = both(q); d = ell(q, (0, .150, .010), (.136, .118, .134)); d = smin(d, neck(q, .096), .06); d = smin(d, ell(X, (.076, .100, -.040), (.058, .058, .070)), .035); d = smin(d, cap(q, (0, .118, -.088), (0, .098, -.180), .062, .045), .024)
        d = smin(d, ell(X, (.022, .082, -.184), (.029, .025, .028)), .012); d = smin(d, ell(q, (0, .056, -.140), (.036, .020, .040)), .012); d = smin(d, cap(X, (.016, .182, -.116), (.092, .192, -.086), .018, .022), .022); d = smin(d, ell(q, (0, .124, -.216), (.027, .018, .014)), .007)
        return d - .0028 * noise3(q, .06, 413) - .0035 * np.sin(q[:, 1] * 2 * np.pi / .017 + 8 * X[:, 0]) * bell(q[:, 1] - .205, .022) * step(-q[:, 2] - .06, .03)
    N = A([0, .12, -.22])
    def paint(q, X, v, h, c):
        under = np.clip(step(1 - np.linalg.norm((q - A([0, .100, -.185])) / [.074, .066, .098], axis=1) + .10 * noise3(q, .03, 415), .20), 0, 1); ly = .072 + .12 * np.abs(X[:, 0] - .02)
        mouth = bell(q[:, 1] - ly, .0034) * (X[:, 0] < .062) * (q[:, 2] < -.095) + bell(q[:, 0], .0028) * (q[:, 1] < .110) * (q[:, 1] > .072) * (q[:, 2] < -.17); rim, nose, mouth, hole = face(q, X, N, c, .025, mouth, (0, .124, -.216), (.030, .020, .018), 0, (.0145, .121, -.229))
        fold = np.clip(-np.sin(q[:, 1] * 2 * np.pi / .017 + 8 * X[:, 0]), 0, 1) * bell(q[:, 1] - .205, .022) * (q[:, 2] < -.06) * .5; return finish(v, h, under, rim, nose, mouth, hole, q, (.10, .08, .075), fold)
    head("sunbear", f, N, (.055, .158, .0170, (.42, .26, .12), "round", dict(tilt=.30, open_=(14, 30), sink=.5)), paint, L=.011, size=.0019); T.put("sunbear", pair(ear((.112, .196, .020), (.150, .248, .022), .030, .50, (.5, .0, -1), thick=.013, blunt=True, n=(6, 8))), ear_paint(0, .9, .19, .25), inside=.9, key="ears")
    tufts_head("sunbear", "skin", 46, .030, N, lambda v, m: (v[:, 2] > -.03) & (v[:, 1] < .14) & (v[:, 1] > -.01), down=.9, flat=.7)

def tile(m, f, rows, W, L, lift=.006, thick=.007, seed=5, mid=(0, .15), tip=(.75, 1, .92, .25)):
    """Real overlapping scales: rows of (points at, which way they lie)."""
    out = []
    for p, d in rows: b = onto(f, [p])[0]; g = grad(f, b[None])[0]; g /= np.linalg.norm(g); d = A(d, float); d -= g * (d @ g); d /= np.linalg.norm(d); k = .88 + .24 * np.random.default_rng(abs(hash((round(p[0], 3), round(p[1], 3)))) % 999).random(); out.append(leaf(b + g * .001, d + g * .22, L * k, W * k, g, .004, (3, 4), thick, tip))
    return out
def horn_scale(q, n):
    s = np.sin((q[:, 1] * .8 + q[:, 2]) * 2 * np.pi / .0055 + 2 * noise3(q, .02, 421)); a = noise3(q, .020, 422); return grey(.60 + .10 * a + .07 * s + .07 * noise3(q, .05, 423)), .0007 * s, dye(np.full(len(q), .92), 0)
@piece
def pangolin():
    """Pangolin: a narrow cone of a head, bare pink-grey skin in front, and an overlapping helmet of horn from the brow back."""
    def f(q):
        X = both(q); d = ell(q, (0, .148, .018), (.100, .094, .124)); d = smin(d, neck(q, .084), .06); d = smin(d, ell(X, (.046, .112, -.040), (.046, .046, .070)), .035); d = smin(d, cap(q, (0, .138, -.060), (0, .092, -.222), .066, .023), .030)
        d = smin(d, cap(q, (0, .088, -.050), (0, .070, -.190), .036, .013), .014); d = smin(d, ell(q, (0, .096, -.238), (.018, .014, .013)), .007); d = smin(d, cap(X, (.016, .172, -.098), (.070, .184, -.062), .014, .017), .018); return d - .002 * noise3(q, .05, 424)
    N = A([0, .095, -.25])
    def paint(q, X, v, h, c):
        bare = step(-(q[:, 2] + .04) - .25 * (q[:, 1] - .15), .04); w, hh = wrinkled(q, along=(1, 1, .5)); v = v * (1 - bare) + w * bare; ly = .076 + .06 * np.clip(q[:, 2] + .16, 0, 1); mouth = bell(q[:, 1] - ly, .0026) * step(-q[:, 2] - .12, .01); rim, nose, mouth, hole = face(q, X, N, c, .025, mouth, (0, .096, -.238), (.020, .016, .016), 0, (.009, .097, -.249))
        return finish(v, h * (1 - bare) + hh * bare, np.clip(bare + step(.08 - q[:, 1], .03), 0, 1), rim, nose, mouth, hole, q, (.30, .20, .18))
    m = head("pangolin", f, N, (.058, .146, .0180, (.16, .10, .06), "round", dict(tilt=.22, open_=(16, 30), out=.6)), paint, down=.2, lo=(-.18, -.13, -.28), hi=(.18, .29, .18), faces=1300); rows = []
    for i, z in enumerate((.115, .080, .045, .010, -.025, -.060, -.092)):  # back to front, each row lying over the one behind
        k = 7 if i < 5 else 5
        for j in range(k):
            a = (j - (k - 1) / 2 + (.5 if i % 2 else 0)) * (.50 if i < 5 else .40)
            if abs(a) < 1.85: rows.append(((np.sin(a) * .2, .145 + np.cos(a) * .2, z), (np.sin(a) * .25, -.10, 1)))
    for y in (.085, .050, .015):
        for a in np.linspace(-1.5, 1.5, 7): rows.append(((np.sin(a) * .2, y, .02 + np.cos(a) * .2), (0, -1, .15)))
    T.put("pangolin", join(*tile(m, f, rows, .030, .056)), horn_scale, big=1.1, inside=.3, key="scales"); T.put("pangolin", pair(ear((.086, .140, -.006), (.110, .172, .004), .016, .5, (.6, .0, -1), thick=.008, blunt=True, n=(5, 6))), ear_paint(0, .9, .13, .17), inside=.9)

@piece
def hornbill():
    """Rhinoceros hornbill: black, with a great curved bill and a horn of its own above it, weathered and chipped."""
    def f(q):
        X = both(q); d = ell(q, (0, .160, .010), (.098, .098, .112)); d = smin(d, neck(q, .066, .012), .05); d = smin(d, ell(X, (.040, .135, -.052), (.046, .050, .050)), .03); d = smin(d, cap(X, (.012, .196, -.080), (.074, .194, -.052), .014, .016), .018); return d - .002 * noise3(q, .05, 433)
    N = A([0, .14, -.16]); S = A([1.55, 1, 1])
    def paint(q, X, v, h, c): w, hh = wrinkled(q); ring = step(.040 - np.linalg.norm((X - c) * [1, 1, .7], axis=1), .008); r, h, m = finish(v, h, 0 * v, .9 * step(.028 - np.linalg.norm((X - c) * [1, 1.1, .6], axis=1), .006), 0 * v, 0 * v, 0 * v, q, (0, 0, 0)); return over(r, h * (1 - ring) + hh * ring, m, A([.34, .16, .11]) * w[:, None], ring * .75)
    head("hornbill", f, N, (.070, .168, .0200, (.66, .17, .07), "round", dict(tilt=.20, open_=(16, 32), out=.6)), paint, down=.5, lo=(-.16, -.13, -.17), hi=(.16, .29, .17), faces=1200, skin=lambda m, fl: (lambda p: lambda q, n: p(q))(plumage(m, fl, .017)))
    up = lambda q: chain(q * S, [(0, .150, -.060), (0, .153, -.160), (0, .130, -.245), (0, .078, -.315)], [.046, .040, .026, .006], .02); low = lambda q: chain(q * S, [(0, .110, -.060), (0, .104, -.150), (0, .080, -.230), (0, .050, -.285)], [.032, .026, .016, .005], .02); casque = lambda q: chain(q * S, [(0, .196, -.045), (0, .206, -.120), (0, .212, -.195), (0, .246, -.258)], [.020, .036, .031, .008], .03)
    chip = lambda q: .0016 * noise3(q * [1, 1, .4], .014, 434)
    def bill(q, n):
        g = noise3(q * [1, 1, .22], .008, 435); a = noise3(q, .03, 436); t = np.clip((-q[:, 2] - .07) / .25, 0, 1); col = A([.64, .55, .38]) * (.92 + .10 * a + .09 * g)[:, None] * (1 - .30 * t[:, None]); k = step(-casque(q) + .004, .004); hot = A([.46, .17, .075]) * (.95 + .22 * a + .16 * g)[:, None]; col = col * (1 - k[:, None]) + hot * k[:, None]
        base = step(q[:, 2] + .075, .012) * .6; cut = np.clip(-noise3(q, .010, 437) - .8, 0, 1); return col * (1 - base - .4 * cut)[:, None].clip(0), .0007 * g - .001 * cut, np.zeros((len(q), 3))
    box = ((-.06, .02, -.335), (.06, .29, -.03)); T.put("hornbill", mesh_of(lambda q: smin(up(q), casque(q), .008) - chip(q), *box, .0075), bill, 760, 1.35, key="bill", gloss=.10); T.put("hornbill", mesh_of(lambda q: low(q) - chip(q), *box, .0075), bill, 300, 1.2, key="bill2", gloss=.10)
    tufts_head("hornbill", "skin", 54, .050, N, lambda v, m: (v[:, 2] > -.01) & (v[:, 1] > .0) & (v[:, 1] < .15), down=1., flat=.9); tufts_head("hornbill", "skin", 30, .060, N, lambda v, m: (v[:, 2] > .0) & (v[:, 1] > .18) & (np.abs(v[:, 0]) < .05), seed=12, down=.0, flat=2.0, crown=True)

@piece
def turtle():
    """Snapping turtle: a blunt hooked beak, eyes set high and far forward, a thick neck in folds and warts."""
    def f(q):
        X = both(q); d = ell(q, (0, .140, .004), (.120, .088, .136)); nk = neck(q, .080, .016) - .004 * np.sin(q[:, 1] * 2 * np.pi / .034 + 2 * noise3(q, .09, 441)); d = smin(d, nk, .04); d = smin(d, ell(q, (0, .122, -.105), (.088, .060, .082)), .03); d = smin(d, ell(q, (0, .074, -.080), (.086, .034, .092)), .008)
        d = smin(d, chain(q, [(0, .140, -.160), (0, .108, -.190), (0, .078, -.196)], [.026, .019, .007], .012), .014); d = smin(d, cap(X, (.030, .186, -.122), (.078, .180, -.060), .016, .020), .018); return d - .003 * noise3(q, .04, 443)
    N = A([0, .11, -.19])
    def paint(q, X, v, h, c):
        under = step(.088 - q[:, 1] + .012 * noise3(q, .03, 445), .03); ly = .094 + .020 * np.sin(np.clip(X[:, 0] / .085, 0, 1) * 3.0) - .030 * bell(X[:, 0], .016); mouth = bell(q[:, 1] - ly, .0034) * step(-q[:, 2] - .045, .012); horn_ = bell(q[:, 1] - ly, .022) * step(-q[:, 2] - .06, .02); streak = step(noise3(q * [1, 1, .4], .018, 446) - .35, .2) * .35
        rim = step(.026 - np.linalg.norm((X - c) * [1, 1.1, .6], axis=1), .008); r, h, m = finish(v, h * (1 - horn_), under, rim, 0 * v, mouth, nostrils(X, (.009, .140, -.184), .0042), q, (0, 0, 0), streak); return over(r, h, m, A([.33, .28, .18]) * (.9 + .5 * noise3(q * [1, .25, 1], .007, 447))[:, None], horn_ * .55 * (1 - mouth))
    m = head("turtle", f, N, (.058, .162, .0185, (.58, .52, .22), "round", dict(tilt=.20, open_=(16, 30), out=.5)), paint, lo=(-.19, -.13, -.23), hi=(.19, .27, .19), skin=lambda m, fl: warty, faces=1700); r = np.random.default_rng(6)
    P, _ = sow(m, .032, 3000, 9, lambda p: (p[:, 2] > -.02) & (np.abs(p[:, 0]) > .05) & (p[:, 1] > .045)); g = grad(f, P); T.put("turtle", join(*[tube([p - n_ * .006, p + n_ * .010, p + n_ * r.uniform(.014, .022) + A([0, -.004, .004])], [.0095, .0065, .0015], 5) for p, n_ in zip(P[:44], g)]), lambda q, n: (grey(.55 + .1 * noise3(q, .01, 448)), 0 * q[:, 0], dye(np.ones(len(q)), 0)), inside=.5)

@piece
def crab():
    """Mud crab: a wide toothed carapace for a skull, eyes on stalks, and a mouth of folding plates."""
    def f(q):
        X = both(q); top = ell(q, (0, .150, .010), (.190, .074, .138)); low = ell(q, (0, .135, .006), (.165, .062, .118)); d = smin(smax(top, .138 - q[:, 1], .012), low, .004); d = smin(d, neck(q, .072, .01), .03); d = smin(d, ell(X, (.050, .190, .010), (.050, .034, .060)), .03)
        for i in range(7): a = .30 + i * .165; d = smin(d, cap(X, (np.sin(a) * .178, .146, .010 - np.cos(a) * .128), (np.sin(a) * .214, .156, .002 - np.cos(a) * .168), .016, .002), .006)
        return d - .0025 * noise3(q, .05, 451)
    def shellp(q, n):
        v, h = chitin(q); a = noise3(q, .035, 453); X = both(q); w, _ = warty(q * 1.0); low = step(.136 - q[:, 1], .008); gr = bell(np.abs(X[:, 0] - .055 - .25 * np.abs(q[:, 2] - .01)) - .0, .006) * step(q[:, 1] - .17, .01); v = v * (.80 + .22 * a) + .10 * (w - .66); low = low * (.35 + .4 * step(.105 - q[:, 1], .03)); return grey(v * (1 - .45 * gr)), h + .0012 * (w - .66) * 6 - .002 * gr, dye(1 - low, 0) + dye(low, 1)
    T.put("crab", mesh_of(f, (-.22, -.13, -.18), (.22, .25, .17), .0095), shellp, 2000, 1.30, key="skin", gloss=.16)
    for s in (1,):
        T.put("crab", pair(tube([(.034, .150, -.120), (.046, .176, -.140), (.052, .196, -.146)], [.013, .010, .012], 7)), shellp, gloss=.16); T.put("crab", pair(move(turned([(0, -.022), (.013, -.018), (.0185, 0), (.013, .016), (0, .020)], 10), (.054, .208, -.148), turn(.3, 0, -.2))), flat((.022, .018, .016), .3), gloss=1.)
        for x, y, w, h in ((.0205, .092, .0195, .040), (.058, .104, .016, .030)): gear("crab", pair(block((x, y + .004, -.098 + .38 * x), (w * 1.05, h, .012), .007, turn(.30, -.20, .04), .84)), lambda q, n: (grey(chitin(q)[0] * .95), chitin(q)[1], dye(np.ones(len(q)), 0)), gloss=.16)
    T.put("crab", pair(tube(curve([(.014, .150, -.126), (.030, .172, -.190), (.070, .205, -.235)], 7), np.linspace(.0045, .001, 7), 4)), flat((.20, .13, .09)))

# ================ THE ROYALISTS: every Tonkinese soldier until the king died. Seven animals, one red and gold uniform
@piece
def tiger():
    """Tiger: a heavier, squarer cat than the leopard. Black bars across the brow, hoops round the cheeks, a white ruff."""
    def f(q):
        X = both(q); d = ell(q, (0, .152, .010), (.136, .120, .136)); d = smin(d, neck(q, .092), .05); d = smin(d, ell(X, (.078, .098, -.044), (.062, .060, .070)), .035); d = smin(d, cap(q, (0, .118, -.088), (0, .098, -.176), .064, .050), .028)
        d = smin(d, ell(X, (.028, .086, -.190), (.036, .031, .031)), .012); d = smin(d, ell(q, (0, .050, -.156), (.040, .023, .037)), .013); d = smin(d, cap(X, (.020, .180, -.124), (.098, .202, -.088), .018, .023), .020)
        d = smin(d, cap(q, (0, .178, -.116), (0, .134, -.202), .032, .027), .018); d = smin(d, ell(q, (0, .121, -.218), (.027, .015, .013)), .006); return d - .0024 * noise3(q, .06, 503)
    N = A([0, .12, -.22])
    def paint(q, X, v, h, c):
        near = lambda p, r, k=1.: bell(np.linalg.norm((X - A(p)) / A(r), axis=1), k); w = noise3(q, .045, 505)
        under = np.clip(step(.074 - q[:, 1] + .010 * w, .016) * step(-q[:, 2] + .03, .05) + near((.030, .082, -.20), (.034, .026, .038)) + near((.056, .196, -.108), (.032, .014, .05)) + near((.104, .092, -.050), (.022, .032, .036)) * .8, 0, 1)
        ly = .070 + .15 * np.abs(X[:, 0] - .024); mouth = bell(q[:, 1] - ly + .002, .0032) * (X[:, 0] < .064) * (q[:, 2] < -.10) + bell(q[:, 0], .0028) * (q[:, 1] < .108) * (q[:, 1] > .070) * (q[:, 2] < -.17)
        rim, nose, mouth, hole = face(q, X, N, c, .029, mouth, (0, .121, -.218), (.029, .018, .017), 0, (.0145, .118, -.231))
        a = np.arctan2(-(q[:, 2] - .01), q[:, 1] - .140); brow = np.sin((a + 1.6 * X[:, 0] + .10 * w) * 2 * np.pi / .27) - .50 - 2.2 * bell(X[:, 0], .010) * (noise3(q, .03, 506) > 0); top = step(q[:, 1] - .176 - .10 * X[:, 0], .012) * step(1.10 - a, .08)
        r = np.linalg.norm((q - A([0, .125, -.20])) * [1, .9, 1], axis=1); hoop = np.sin((r + .010 * w) * 2 * np.pi / .046) - .48 - .9 * step(noise3(q * [1, .5, 1], .030, 507) - .9, .3); side = step(X[:, 0] - .060, .016) * (1 - top) * step(q[:, 1] - .03, .02)
        bars = step(brow, .25) * top + step(hoop, .25) * side; wh = bell(np.sin(q[:, 1] * 2 * np.pi / .012) - 1, .35) * near((.034, .090, -.20), (.026, .018, .05)) * .55; tear = line(X, [(.040, .150, -.135), (.030, .130, -.165)], [.004, .003])
        return finish(v, h, under, rim, nose, mouth + wh, hole, q, (.36, .19, .165), np.clip(1.15 * bars * (1 - near((.03, .09, -.20), (.045, .04, .05))) + tear, 0, 1))
    head("tiger", f, N, (.060, .155, .0225, (.62, .46, .14), "round", dict(tilt=.36, open_=(12, 30))), paint, L=.018, faces=1900)
    T.put("tiger", pair(ear((.092, .236, .014), (.130, .312, .016), .043, .60, (.40, .02, -1), blunt=True, thick=.014, n=(7, 10))), ear_paint(.85, .30, .235, .31), inside=.9, key="ears"); whiskers("tiger", [[(.040, .090 + .008 * i, -.208), (.085, .088 + .016 * i, -.204), (.140, .066 + .026 * i, -.170)] for i in range(3)])
    tufts_head("tiger", "skin", 110, .052, N, lambda v, m: (v[:, 2] > -.05) & (v[:, 1] < .13) & (v[:, 1] > -.01) & (np.abs(v[:, 0]) > .04), down=.9); tufts_head("tiger", "skin", 34, .030, N, lambda v, m: (v[:, 2] > -.04) & (v[:, 1] > .18), seed=12, crown=True)

HORN = [(.060, .218, .030), (.120, .236, .046), (.190, .240, .066), (.252, .262, .080), (.290, .312, .078), (.298, .372, .056), (.284, .424, .026)]
@piece
def buffalo():
    """Water buffalo: a long heavy face in cracked dark hide, a pale band behind the wet muzzle, flat ridged horns."""
    def f(q):
        X = both(q); d = ell(q, (0, .158, .014), (.124, .112, .130)); d = smin(d, neck(q, .104), .06); d = smin(d, ell(X, (.064, .112, -.045), (.054, .058, .070)), .035); d = smin(d, cap(q, (0, .150, -.080), (0, .088, -.196), .070, .054), .035); d = smin(d, cap(q, (0, .078, -.050), (0, .052, -.170), .048, .034), .015)
        d = smin(d, ell(q, (0, .082, -.214), (.060, .042, .034)), .018); d = smin(d, cap(X, (.030, .196, -.104), (.096, .200, -.062), .019, .023), .022); d = smin(d, cap(X, (.030, .232, .010), (.090, .226, .034), .044, .040), .03)
        return d - .0026 * noise3(q, .06, 513) + .004 * bell(np.linalg.norm((X - A([.026, .094, -.246])) * [1, 1.3, .6], axis=1), .009)
    N = A([0, .09, -.24])
    def paint(q, X, v, h, c):
        w, hh = wrinkled(q, along=(1, .7, 1)); bare = np.clip(step(-(q[:, 2] + .07), .07) * .8 + .25, 0, 1) * (1 - .8 * step(q[:, 1] - .20, .03)); v, h = v * (1 - bare) + w * bare, h * (1 - bare) + hh * bare
        wet = step(-(q[:, 2] + .217) + .3 * (q[:, 1] - .09), .006) * step(q[:, 1] - .060, .006); pale = np.clip(bell(q[:, 2] + .196, .014) + step(.056 - q[:, 1], .012) * (q[:, 2] < -.10), 0, 1) * (1 - wet); ly = .060 + .12 * np.clip(q[:, 2] + .19, 0, 1); mouth = bell(q[:, 1] - ly, .0034) * step(-q[:, 2] - .10, .01)
        rim = step(.030 - np.linalg.norm((X - c) * [1, 1.15, .6], axis=1), .010); hole = step(.0115 - np.linalg.norm((X - A([.026, .094, -.244])) @ A([[.85, .5, 0], [-.55, 1.25, 0], [0, 0, .3]]).T, axis=1), .004); r, h, m = finish(v, h, pale, .8 * rim, 0 * v, mouth, hole, q, (0, 0, 0)); cr = np.clip(1 - np.abs(noise3(q, .011, 515)) * 3, 0, 1)
        r, h, m = over(r, h, m, A([.052, .046, .046]) * ((1.1 - .45 * cr) * (1 - .75 * hole))[:, None], np.maximum(wet, hole)); return r, h - .0014 * cr * wet, m
    head("buffalo", f, N, (.070, .166, .0215, (.24, .13, .07), "bar", dict(tilt=.22, open_=(16, 30), out=.5)), paint, L=.020, size=.0030, lo=(-.20, -.14, -.28), faces=1800)
    path = curve(HORN, 24); t = np.linspace(0, 1, 24); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]; tree = cKDTree(path)
    def horn(q, n): i = tree.query(both(q))[1]; l = L[i] + noise3(q, .02, 516) * .003; k = np.clip(1 - t[i] * 1.5, 0, 1); s = np.sin(l * 2 * np.pi / .019); return A([.20, .18, .165])[None] * (.85 + .24 * s * k + .16 * noise3(q * [.4, 1, 1], .014, 517) + .5 * bell(t[i] - .8, .25))[:, None], .0030 * s * k + .0005 * noise3(q, .008, 518), np.zeros((len(q), 3))
    T.put("buffalo", pair(tube(path, np.interp(t, [0, .12, .5, .85, 1], [.040, .042, .031, .015, .003]) * (1 + .03 * np.sin(t * 50) * (t < .6)), 10)), horn, big=1.2, key="horn", gloss=.10)
    T.put("buffalo", pair(ear((.106, .172, .006), (.222, .150, -.014), .036, .6, (.25, -.25, -1), n=(6, 8))), ear_paint(.2, .9, .12, .2), inside=.9, key="ears"); tufts_head("buffalo", "skin", 46, .046, N, lambda v, m: (v[:, 2] < .03) & (v[:, 2] > -.07) & (v[:, 1] > .225) & (np.abs(v[:, 0]) < .06), seed=12, down=.8, flat=1.2); tufts_head("buffalo", "skin", 50, .036, N, lambda v, m: (v[:, 2] > -.02) & (v[:, 1] < .12) & (v[:, 1] > -.01), down=.9, flat=.8)
@piece
def horn_gold():
    """Champion Goldhorn's caps, on the tips of a buffalo's horns."""
    p = curve(HORN, 24)[15:]; t = np.linspace(0, 1, 24)[15:]; T.put("horn_gold", pair(tube(p, np.interp(t, [0, .5, .85, 1], [.05, .0335, .0175, .005]), 10)), iron((.66, .47, .17), .4, 519), metal=1.); T.put("horn_gold", pair(tube(p[:2], [.030, .029], 10)), BRASS, metal=1.)

@piece
def crane():
    """Red-crowned crane: a small high head on a long neck, a bare red cap, a white cheek and a black throat."""
    def f(q):
        X = both(q); d = ell(q, (0, .300, -.004), (.076, .072, .096)); d = smin(d, chain(q, [(0, -.06, .018), (0, .05, .034), (0, .15, .040), (0, .24, .026), (0, .29, .006)], [.074, .054, .047, .048, .050], .02), .035); d = smin(d, ell(X, (.030, .282, -.055), (.034, .034, .046)), .02); d = smin(d, cap(X, (.014, .330, -.066), (.056, .334, -.040), .012, .013), .014); return d - .0018 * noise3(q, .05, 523)
    N = A([0, .29, -.12])
    def paint(q, X, v, h, c):
        w = noise3(q, .03, 525); throat = np.clip(step(.268 - q[:, 1] - 1.2 * (q[:, 2] + .03) + .006 * w, .012) * step(.055 - q[:, 2] + .25 * (.2 - q[:, 1]), .010) + step(.292 - q[:, 1] + .2 * X[:, 0] + .005 * w, .008) * step(-q[:, 2] - .030, .015) + step(-q[:, 2] - .084, .008), 0, 1) * step(q[:, 1] - .03, .03)
        rim = step(.025 - np.linalg.norm((X - c) * [1, 1.1, .6], axis=1), .007); r, h, m = finish(v, h, throat, .75 * rim, 0 * v, 0 * v, 0 * v, q, (0, 0, 0)); wt, wh = warty(q * 2.2); red = step(q[:, 1] - .340 - .18 * np.clip(q[:, 2] - .01, 0, 1) + .004 * w, .005) * step(.040 - q[:, 2], .008)
        return over(r, h * (1 - red) + .5 * wh * red, m, A([.27, .026, .022]) * (wt * 1.3)[:, None], red)
    head("crane", f, N, (.056, .306, .0185, (.44, .24, .08), "round", dict(tilt=.16, open_=(16, 32), out=.6)), paint, down=.9, lo=(-.13, -.15, -.15), hi=(.13, .40, .16), faces=1300, skin=lambda m, fl: (lambda p: lambda q, n: p(q))(plumage(m, fl, .0095, long=1.3)))
    S = A([1.35, 1, 1]); up = lambda q: chain(q * S, [(0, .304, -.070), (0, .298, -.150), (0, .282, -.245), (0, .268, -.325)], [.031, .019, .0125, .004], .012); low = lambda q: chain(q * S, [(0, .281, -.070), (0, .276, -.150), (0, .266, -.240), (0, .258, -.310)], [.022, .013, .009, .0035], .012)
    def bill(q, n): g = noise3(q * [1, 1, .2], .007, 526); t = np.clip((-q[:, 2] - .08) / .24, 0, 1); slot = line(both(q), [(.014, .303, -.125), (.010, .297, -.170)], [.0035, .0025], .002); return (A([.36, .34, .22]) * (1 - t)[:, None] + A([.52, .46, .32]) * t[:, None]) * (.95 + .12 * g - .7 * slot)[:, None], .0006 * g - .0015 * slot, np.zeros((len(q), 3))
    box = ((-.04, .235, -.34), (.04, .35, -.05)); T.put("crane", mesh_of(up, *box, .0060), bill, 420, 1.35, key="bill", gloss=.10); T.put("crane", mesh_of(low, *box, .0060), bill, 240, 1.2, key="bill2", gloss=.10)

def trimmed(rgb, g, wide, gold): return rgb * (1 - .80 * np.clip(wide - g, 0, 1) - g)[:, None].clip(0) + gold * g[:, None]
GOLDTHREAD = lambda q, s=0: A([.43, .295, .095]) * (.94 + .05 * np.sin((q[:, 0] + q[:, 1] * .7 + q[:, 2]) * 2 * np.pi / .0110) + .07 * noise3(q, .005, 531 + s) + .05 * noise3(q, .03, 541 + s))[:, None]
@piece
def royal():
    """The red tunic: double row of brass, gold collar, piping and hem, black belt and cross belt. Pressed and clean."""
    COAT = [(.190, .200, -.178, .184), (.26, .187, -.166, .170), (.35, .168, -.148, .148), (.43, .149, -.131, .129), (.50, .170, -.149, .141), (.58, .197, -.165, .150), (.64, .206, -.157, .150), (.69, .178, -.126, .140), (.73, .116, -.092, .112), (.765, .088, -.080, .096)]; body = barrel(COAT); K = (.740, .106, .114, .014, .036, .012); nk = lambda q: collar(q, *K)
    def f(q):
        X = both(q); sk = np.clip((.40 - q[:, 1]) / .2, 0, 1); d = body(q) - rucks(q, .45) - .0060 * sk * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 8 + .8); d = smin(d, cap(X, (.10, .678, .008), (.188, .657, .006), .064, .068), .045); d = smin(d, nk(q), .010)
        d = d - .0045 * step(q[:, 0] + .066, .005) * (q[:, 2] < 0) * (q[:, 1] < .68); return np.maximum(d, -(body(q) + .030) * (q[:, 1] < .30) - 9 * (q[:, 1] >= .30))
    def paint(q, n):
        v, h = weave(q, n); X = np.abs(q[:, 0]); fr = q[:, 2] < 0; low = q[:, 1] < .695; edge = step(.0042 - np.abs(q[:, 0] + .068), .0014) * fr * low; hem = step(.0095 - np.abs(q[:, 1] - .212), .0016) + step(.0022 - np.abs(q[:, 1] - .231), .0010); neck_ = step(.006 - nk(q), .003) * step(q[:, 1] - .712, .004)
        pk = np.maximum(np.abs(X - .112) - .040, np.abs(q[:, 1] - .345 + .12 * (X - .112)) - .013); flap = step(.0028 - np.abs(pk), .0012) * fr; back = step(.0030 - np.abs(X - .052 - .05 * np.clip(.43 - q[:, 1], 0, 1)), .0012) * (~fr) * (q[:, 1] < .41); g = np.clip(edge + hem + neck_ + flap + back, 0, 1); W = .0048; wide = np.clip(step(.0042 + W - np.abs(q[:, 0] + .068), .0016) * fr * low + step(.0095 + W - np.abs(q[:, 1] - .212), .0016) + step(.0022 + W - np.abs(q[:, 1] - .231), .0016) + step(.006 + W - nk(q), .003) * step(q[:, 1] - .706, .004) + step(.0028 + W - np.abs(pk), .0016) * fr + step(.0030 + W - np.abs(X - .052 - .05 * np.clip(.43 - q[:, 1], 0, 1)), .0016) * (~fr) * (q[:, 1] < .416), 0, 1)
        seam = np.clip(bell(X - (.118 + .10 * np.clip(.62 - q[:, 1], 0, 1)), .0024) * (q[:, 1] > .44) * (q[:, 1] < .66) + bell(q[:, 0], .0026) * (~fr) * (q[:, 1] < .36) + bell(nk(q) - .012, .003) * (q[:, 1] > .70) * .7, 0, 1); rgb, m = muddy(grey(v * (1 - .42 * seam)), dye(np.ones(len(q)), 2), dirt(q, .20, .22))
        leafy = step(np.sin(np.arctan2(q[:, 0], q[:, 2]) * 26 + 3 * np.abs(q[:, 1] - .74) / .018) * bell(q[:, 1] - .740, .026) - .35, .2) * neck_; return trimmed(rgb, g, wide, GOLDTHREAD(q) * (1 - .30 * leafy)[:, None]), h - .0018 * seam + .0016 * g - .0008 * leafy, m * (1 - g)[:, None]
    T.put("royal", mesh_of(f, (-.29, .16, -.23), (.29, .85, .23), .0105), paint, 2100, .85, key="cloth"); g0 = lambda q: body(q) - .010
    T.put("royal", plate(g0, np.stack([[(np.sin(t) * .16, .430 + k * .020, -np.cos(t) * .14) for t in np.linspace(0, 2 * np.pi, 26)] for k in (-1, 0, 1)]), .004, .007), BLACK, gloss=.12); gear("royal", block(front(g0, 0, .43) + A([0, 0, -.011]), (.029, .023, .004), .002), BRASS, metal=1.); gear("royal", block(front(g0, 0, .43) + A([0, 0, -.016]), (.012, .012, .003), .002, turn(0, 0, .785)), iron((.66, .47, .17), .4, 532), metal=1.)
    brass_buttons("royal", f, [(x, y) for x in (.047, -.047) for y in (.650, .600, .550, .500, .375, .315, .262)], .0100)
    for z in (-1, 1): T.put("royal", strap(g0, [(-.112, .692, z * .12), (-.02, .57, z * .2), (.112, .445, z * .2)], .027, .009, .006, 14), BLACK, gloss=.12)
    p = onto(lambda q: g0(q) - .014, [(.018, .532, -.25)])[0]; gear("royal", block(p, (.016, .019, .003), .003, turn(0, 0, .8)), BRASS, metal=1.)
@piece
def arm_royal():
    """Its sleeve: a deep cuff edged in gold, a black glove, a gold shoulder board with a fringe."""
    def f(q): d = limb(q, (.071, .067, .058, .051, .044)) - .55 * sleeve_folds(q); d = smin(d, cap(q, (.009, -.212, .0), (.004, -.280, -.034), .063, .060), .003); return smin(d, fist(q), .008)
    def paint(q, n):
        v, h = weave(q, n); l = q[:, 1] - .45 * (q[:, 2] + .02); g = step(-(q[:, 1] + .292 + (q[:, 2] + .036) * -.35), .004); a, b, _ = BLACK(q, n); k = np.clip(step(.0052 - np.abs(l + .212), .0014) + step(.0022 - np.abs(l + .228), .001) + step(.0036 - np.abs(l + .284), .0014), 0, 1) * (1 - g); rgb = grey(v * (1 - .45 * bell(l + .201, .004))) * (1 - g[:, None]) + a * g[:, None]
        W = .0045; wide = np.clip(step(.0052 + W - np.abs(l + .212), .0016) + step(.0022 + W - np.abs(l + .228), .0016) + step(.0036 + W - np.abs(l + .284), .0016), 0, 1) * (1 - g); return trimmed(rgb, k, wide, GOLDTHREAD(q, 1)), h * (1 - g) + b * g + .0015 * k, dye((1 - g) * (1 - k), 2)
    T.put("arm_royal", mesh_of(f, (-.10, -.41, -.13), (.10, .09, .09), .0074), paint, 740, .9, key="arm"); board_(0); gold_fringe("arm_royal")
def board_(_=0, part="arm_royal"): gear(part, block((-.020, .074, 0), (.046, .0065, .029), .004, turn(0, 0, -.30)), lambda q, n: (GOLDTHREAD(q, 2) * (1 - .55 * (np.abs(q[:, 2]) < .006))[:, None], .0012 * (np.abs(q[:, 2]) > .024), np.zeros((len(q), 3))), gloss=.1); gear(part, move(turned([(0, 0), (.0075, 0), (.0075, .004), (0, .007)], 8), (-.048, .089, 0), turn(0, 0, -.30)), BRASS, metal=1.)
def gold_fringe(part):
    w = np.linspace(-1.5, 1.5, 15); rows = A([[(.006 + np.cos(a) * r_, y, np.sin(a) * r_ * 1.05) for y, r_ in ((.066, .030), (.060, .064), (.045, .079), (.010, .084))] for a in w]); m = shell(rows, .004, out=lambda q: q - A([0, -.02, 0]))
    def paint(q, n): a = np.arctan2(q[:, 2], q[:, 0]); s = np.sin(a * 46) * step(.046 - q[:, 1], .004); return GOLDTHREAD(q, 3) * (1 + .35 * s)[:, None], .003 * s, np.zeros((len(q), 3))
    T.put(part, m, paint, big=1., gloss=.1)
@piece
def leg_royal():
    """Black trousers with the gold stripe, and boots to the knee."""
    def f(q): d = chain(q, A([(0, .0, 0), (.004, -.090, -.010), (.004, -.170, -.012), (.004, -.238, .006)]), (.082, .074, .058, .050), .03); d = d - .0045 * np.sin((q[:, 1] + q[:, 2] * .4) * 2 * np.pi / .036 + 1.8 * noise3(q, .07, 541)) * bell(q[:, 1] + .150, .035) - .003 * noise3(q, .05, 542); return smin(smin(d, cap(q, (.004, -.196, -.002), (.004, -.260, .010), .058, .053), .004), boot(q, -.215), .003)
    def paint(q, n):
        v, h = weave(q, n); g = step(-(q[:, 1] + .190 + .10 * q[:, 2]), .003); a, b = boot_paint(q, n); a2, b2, _ = BLACK(q, n); shaft = step(q[:, 1] + .275, .01); a, b = a * (1 - shaft[:, None]) + a2 * 1.1 * shaft[:, None], b * (1 - shaft) + b2 * shaft; s = step(.0085 - np.abs(q[:, 2] + .004 + .03 * q[:, 1]), .0015) * (q[:, 0] > .03) * (1 - g); rgb = A([.085, .078, .082]) * (v * 1.5)[:, None] * (1 - s[:, None]) + GOLDTHREAD(q, 4) * s[:, None]
        rgb = rgb * (1 - g[:, None]) + a * g[:, None]; m = np.zeros((len(q), 3)); rgb, m = muddy(rgb, m, dirt(q + A([0, .365, 0]), .10, .25)); return rgb, h * (1 - g) + b * g + .001 * s, m
    T.put("leg_royal", mesh_of(f, (-.10, -.375, -.15), (.11, .09, .10), .0078), paint, 820, .95, key="leg", gloss=.05)
@piece
def cap_royal():
    """The one cap they all wear: red crown, gold band, black peak."""
    def f(q):
        o = SK(.012)(q); d = smax(o, .194 - q[:, 1], .006); p = q - A([0, .268, .002]); p = p @ turn(-.14, 0, 0); d = smin(d, ell(p, (0, 0, 0), (.158, .034, .158)), .014); pk = np.maximum(np.abs(q[:, 1] - .196 - .55 * (q[:, 2] + .13) + 2.4 * q[:, 0] ** 2) - .0045, np.maximum(np.hypot(q[:, 0] / 1.05, (q[:, 2] + .115) / .86) - .102, q[:, 2] + .105)); return smax(smin(d, pk, .005), -SK(.002)(q), .003)
    def paint(q, n):
        v, h = weave(q, n, .9); pk = step(-(q[:, 2] + .137), .004) * step(.226 - q[:, 1], .003); trim = pk * step(np.hypot(q[:, 0] / 1.05, (q[:, 2] + .115) / .86) - .0985, .0015); band = step(.230 - q[:, 1], .002) * (1 - pk); pipe = step(.0030 - np.abs(np.hypot(q[:, 0], q[:, 2]) - .150), .0012) * step(q[:, 1] - .262, .004); g = np.clip(band + pipe + trim, 0, 1); a, b, _ = BLACK(q, n); ins = np.clip(bell(q[:, 1] - .214, .0016) * band, 0, 1)
        rgb = grey(v * 1.05) * (1 - pk[:, None]) + a * pk[:, None]; wide = np.clip(step(.235 - q[:, 1], .002) * (1 - pk) + step(.0075 - np.abs(np.hypot(q[:, 0], q[:, 2]) - .150), .0016) * step(q[:, 1] - .258, .004), 0, 1); return trimmed(rgb, g, np.maximum(wide, g), GOLDTHREAD(q, 5) * (1 - .6 * ins)[:, None]), h + .0012 * g, dye((1 - pk) * (1 - g), 2)
    T.put("cap_royal", mesh_of(f, (-.18, .14, -.24), (.18, .33, .18), .0085), paint, 800, .95, key="cloth"); p = front(lambda q: SK(.014)(q), 0, .238); s = [hull([p + A([x, y, -.004]), p + A([x + .004, y, .002]), p + A([x - .004, y, .002]), p + A([x * 1.5, y + h, -.003])]) for x, y, h in ((0, 0, .034), (.008, -.002, .024), (-.008, -.002, .024))]; gear("cap_royal", join(*s), BRASS, metal=1.); gear("cap_royal", block(p + A([0, -.005, -.003]), (.015, .005, .004), .002), BRASS, metal=1.)

@piece
def carapace():
    """The turtle's own shell, standing out of the back of its coat: three keels of ringed plates and a saw-toothed rim."""
    C = A([0, .482, .118]); R = A([.192, .204, .098]); hx = A([(x, y) for x in (-.132, 0, .132) for y in A((-.168, -.084, 0, .084, .168)) + (.042 if x else 0)]); tree = cKDTree(hx)
    def f(q):
        X = both(q); d = ell(q, C, R); uv = (q - C)[:, :2]; w, _ = tree.query(uv, 2); pk = np.clip(1 - w[:, 0] / .07, 0, 1); d = d - .017 * pk ** 1.3 * (q[:, 2] > C[2])
        rim = np.abs(np.hypot((q[:, 0] - C[0]) / R[0], (q[:, 1] - C[1]) / R[1]) - 1.02) * .2; a = np.arctan2(q[:, 0], q[:, 1] - C[1]); d = smin(d, np.maximum(rim - .012 - .006 * np.sin(a * 22), np.abs(q[:, 2] - C[2] - .004) - .012), .010); return smax(d, C[2] - .020 - q[:, 2], .006)
    def paint(q, n):
        uv = (q - C)[:, :2]; w, _ = tree.query(uv, 2); seam = bell(w[:, 1] - w[:, 0], .0055); ring = np.sin((w[:, 1] - w[:, 0]) * 2 * np.pi / .0210 + .9 * noise3(q, .025, 551)) * step(w[:, 0] - .014, .01); a = noise3(q, .035, 552); alg = step(noise3(q, .028, 553) - .6, .4) * .5
        rgb = A([.27, .225, .135])[None] * (.95 + .22 * a + .07 * ring - .55 * seam)[:, None]; return rgb * (1 - alg[:, None]) + A([.13, .16, .075]) * alg[:, None], .0011 * ring - .0035 * seam, np.zeros((len(q), 3))
    T.put("carapace", mesh_of(f, (-.24, .25, .07), (.24, .76, .26), .0100), paint, 1100, .95, key="shell", gloss=.10)
@piece
def arm_pincer():
    """The crab's one giant claw, out of a sleeve turned back at the elbow."""
    H = A([.004, -.285, -.050])
    def up(q): d = limb(q, (.071, .067, .058, .051, .044)) - .55 * sleeve_folds(q); d = smin(d, cap(q, (.011, -.150, .014), (.010, -.190, .006), .068, .066), .004); return np.maximum(d, -.204 - q[:, 1])
    def claw(q): d = cap(q, (.010, -.175, .008), H + A([0, .045, .030]), .040, .044); d = smin(d, ell(q, H, (.062, .086, .078)), .02); return smin(d, chain(q, H + A([(.0, -.045, -.020), (.0, -.110, -.040), (.0, -.158, -.088), (.0, -.165, -.128)]), [.046, .034, .020, .005], .02), .014) - .0016 * noise3(q, .05, 561)
    def thumb(q): return chain(q, H + A([(.0, .020, -.062), (.0, .004, -.118), (.0, -.050, -.158), (.0, -.110, -.158)]), [.032, .030, .019, .005], .015) - .0012 * noise3(q, .05, 562)
    def paint(q, n): v, h = weave(q, n); k = np.clip(step(.0052 - np.abs(q[:, 1] + .156), .0014) + step(.0030 - np.abs(q[:, 1] + .190), .0014), 0, 1); wide = np.clip(step(.0097 - np.abs(q[:, 1] + .156), .0016) + step(-.1825 - q[:, 1], .0016), 0, 1); return trimmed(grey(v), k, wide, GOLDTHREAD(q, 6)), h + .0015 * k, dye(1 - k, 2)
    def shellp(q, n): v, h = chitin(q); a = noise3(q, .035, 563); t = np.clip((np.linalg.norm(q - H, axis=1) - .085) / .09, 0, 1); d = dye(1 - step(-.3 - n[:, 0] + 0 * a, .3) * .7, 0) + dye(step(-.3 - n[:, 0], .3) * .7, 1); r = grey(v * (.85 + .2 * a)); return r * (1 - t[:, None]) + A([.50, .30, .17]) * (.9 + .2 * a)[:, None] * t[:, None], h * 1.5, d * (1 - t)[:, None]
    lo, hi = (-.10, -.49, -.27), (.11, -.09, .08); T.put("arm_pincer", mesh_of(up, (-.10, -.23, -.10), (.11, .09, .10), .0078), paint, 440, .9, key="arm"); T.put("arm_pincer", mesh_of(claw, lo, hi, .0085), shellp, 620, 1.1, key="skin", gloss=.16); T.put("arm_pincer", mesh_of(thumb, lo, hi, .0080), shellp, 300, 1.1, key="skin2", gloss=.16)
    teeth = [H + A([0, -.060 - .020 * i, -.064 - .016 * i]) for i in range(5)]; T.put("arm_pincer", join(*[move(turned([(0, -.012), (.0115, -.006), (.009, .006), (0, .012)], 6), p, turn(-.9, 0, 0)) for p in teeth]), IVORY_, gloss=.1); board_(0, "arm_pincer"); gold_fringe("arm_pincer")
IVORY_ = lambda q, n: ivory(q, n)
@piece
def tail_cat():
    P = curve([(0, 0, 0), (.01, -.09, .07), (.03, -.17, .15), (.06, -.17, .25), (.09, -.08, .31), (.10, .02, .31)], 9); f = lambda q: chain(q, P, np.interp(np.linspace(0, 1, 9), [0, .8, 1], [.030, .024, .014]), .02) - .002 * noise3(q, .04, 571); tr = cKDTree(curve(P, 80)); L = np.linspace(0, 1, 80)
    def paint(q, n): v, h = fur(q, n, np.tile(A([.2, -.1, 1.]), (len(q), 1)), L=.018); t = L[tr.query(q)[1]]; r = np.clip(step(np.sin(t * 2 * np.pi * 8 + .5 * noise3(q, .03, 572)) - .15, .25) + step(t - .93, .02), 0, 1); return grey(v * (1 - .75 * r)), h, dye(np.ones(len(q)), 0)
    T.put("tail_cat", mesh_of(f, (-.06, -.22, -.05), (.15, .06, .36), .0095), paint, 420, .8, key="skin")
@piece
def tail_tuft():
    P = [(0, 0, 0), (.0, -.05, .040), (.004, -.14, .060), (.010, -.22, .066), (.012, -.27, .070), (.012, -.33, .072)]; f = lambda q: chain(q, P, [.026, .020, .014, .013, .028, .006], .02)
    def paint(q, n): v, h = fur(q, n, np.tile(A([0, -1., .1]), (len(q), 1)), L=.030); t = step(-(q[:, 1] + .225), .01); return grey(v * (1 - .6 * t)), h, dye(np.ones(len(q)), 0)
    T.put("tail_tuft", mesh_of(f, (-.05, -.36, -.05), (.07, .04, .12), .0090), paint, 260, .8, key="skin")
@piece
def tail_snap():
    P = [(0, .01, -.02), (.004, -.05, .050), (.014, -.11, .120), (.030, -.14, .190), (.045, -.14, .245)]; f = lambda q: chain(q, P, [.046, .038, .026, .014, .004], .02) - .005 * bell(q[:, 0] - .012, .008) * np.abs(np.sin(q[:, 2] * 2 * np.pi / .05))
    def paint(q, n): v, h = warty(q); return grey(v), h, dye(np.ones(len(q)), 0)
    T.put("tail_snap", mesh_of(f, (-.06, -.18, -.07), (.09, .07, .27), .0095), paint, 320, .8, key="skin")
@piece
def tophat_royal():
    """An officer's silk hat: black, with a red and gold band."""
    f = lambda q: np.minimum(0 * q[:, 0], 0)
    T.put("tophat_royal", hat_mesh(), hat_silk, 560, .9, key="hat", gloss=.14)
def hat_mesh():
    prof = [(0, .400), (.118, .402), (.126, .396), (.123, .350), (.118, .290), (.121, .232), (.128, .224), (.170, .220), (.188, .230), (.190, .224), (.172, .210), (.124, .206), (.112, .206)]
    m = turned([(a, b) for a, b in prof[::-1]], 28); v = m[0].copy(); v[:, 1] += 1.3 * np.maximum(np.abs(v[:, 0]) - .12, 0) ** 1.6 * (v[:, 1] < .24); v[:, 2] = v[:, 2] * 1.06; return v, m[1]
def hat_silk(q, n):
    a = np.arctan2(q[:, 0], q[:, 2]); nap = noise3(np.stack([a * .1, q[:, 1] * .15, 0 * a], 1), .006, 581); b = step(.019 - np.abs(q[:, 1] - .256), .0012) * (np.hypot(q[:, 0], q[:, 2]) < .135); g = step(.0032 - np.abs(np.abs(q[:, 1] - .256) - .016), .001) * b; base = A([.040, .036, .040]) * (1 + .25 * nap)[:, None]
    rgb = base * (1 - b[:, None]) + A([.24, .022, .028]) * (1 + .1 * nap)[:, None] * b[:, None]; return rgb * (1 - g[:, None]) + GOLDTHREAD(q, 7) * g[:, None], .0008 * b + .0003 * nap, np.zeros((len(q), 3))
