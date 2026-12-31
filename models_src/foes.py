#!/usr/bin/env python3
"""Sculpts the enemy soldiers: heads of seven kinds of creature, bodies, arms, legs, headgear, weapons and kit for three armies.
    python3 models_src/foes.py            -> game/models/parts/foes.glb, foes_skin.webp, foes_bump.webp, foes_dye.webp
    ONLY=lynx,field python3 models_src/foes.py   just those pieces, for a quick look (then run it whole again)
trooper.gd puts soldiers together from these, dyes their coats and cloth, and moves them. Original creatures: nobody else's."""
from foekit import *
T = Army("foes")
ONLY = [x for x in os.environ.get("ONLY", "").split(",") if x]
MAKE = []
def piece(fn): MAKE.append(fn); return fn
LEATHER, BLACK, STRAPS = hide(), hide((.060, .055, .055), .35, 75), webbing(.50)
STEEL, DARK, BRASS = iron((.30, .315, .335), .7, 81, .35), iron((.105, .110, .120), .9, 85), iron((.52, .38, .17), .5, 88)

# ================ HEADS. The joint is where the neck meets the collar; the skull's middle is about .15 above it
def neck(q, r=.070, back=.02): return cap(q, (0, -.05, back), (0, .10, .005), r, r * .95)
def tufts_head(part, key, n, size, nose, where, seed=11, slot=0, down=.5, flat=1.0, crown=False):
    flow = lambda q, m: (q - T.at[part] - A(nose)) * [1, .8, 1] / (np.linalg.norm(q - T.at[part] - A(nose), axis=1)[:, None] + 1e-6) + A([0, -down, 0])
    PLANT.append((part, key, n, size, slot, flow, where, seed, flat) + ((True,) if crown else ()))
PLANT = []
def from_(nose, down=.45):
    nose = A(nose, float)
    def f(v): d = v - nose; d /= np.linalg.norm(d, axis=1)[:, None] + 1e-6; return d + A([0, -down, .15])
    return f

@piece
def lynx():
    def f(q):
        X = both(q); d = ell(q, (0, .150, .005), (.132, .122, .138))
        d = smin(d, neck(q, .078), .05); d = smin(d, ell(X, (.074, .098, -.050), (.064, .056, .070)), .035)
        d = smin(d, cap(q, (0, .108, -.095), (0, .096, -.158), .056, .040), .030)
        d = smin(d, ell(X, (.022, .086, -.170), (.027, .023, .028)), .012); d = smin(d, ell(q, (0, .056, -.140), (.030, .017, .034)), .014)
        d = smin(d, cap(X, (.018, .172, -.128), (.094, .200, -.090), .017, .021), .020)  # a heavy brow
        d = smin(d, cap(q, (0, .175, -.118), (0, .128, -.182), .024, .017), .018); d = smin(d, ell(q, (0, .117, -.198), (.019, .012, .012)), .006)
        return d - .0025 * noise3(q, .06, 3)
    N = A([0, .12, -.20]); fl = from_(N)
    ball, lids, ep, c = eye(f, .060, .152, .0240, (.72, .47, .12), tilt=.40, open_=(13, 30))
    def coat(q, n):
        X = both(q); v, h = fur(q, n, fl(q), L=.018)
        under = np.clip(step(.092 + .10 * np.clip(-q[:, 2] - .12, 0, 1) - q[:, 1] + .010 * noise3(q, .03, 5), .022) * step(-q[:, 2] - .0, .05) + bell(np.linalg.norm((X - A([.024, .088, -.180])) / [.032, .026, .04], axis=1), 1.0), 0, 1)
        rim = step(.031 - np.linalg.norm((X - c) * [1, 1.15, .6], axis=1), .010); tear = bell(X[:, 0] - (.036 - .10 * (.15 - q[:, 1])), .0055) * step(.146 - q[:, 1], .01) * step(q[:, 1] - .100, .02) * (q[:, 2] < -.10)
        bars = step(np.sin((q[:, 2] * .9 + q[:, 1] * .5) * 2 * np.pi / .042 + 1.3 * noise3(q, .05, 6)) - .55, .3) * step(q[:, 1] - .20, .03) * bell(X[:, 0] - .045, .030)
        cheek = step(np.sin((q[:, 1] * 1.0 + X[:, 0] * .5) * 2 * np.pi / .036 + noise3(q, .05, 7)) - .6, .3) * step(X[:, 0] - .078, .02) * step(.15 - q[:, 1], .03) * step(-q[:, 2] + .03, .03)
        v = v * (1 - .72 * np.clip(rim + tear, 0, 1)) * (1 - .60 * np.clip(bars + cheek, 0, 1)) * (1 - .10 * under)
        rgb, m = grey(v), dye(1 - under, 0) + dye(under, 1)
        nose = step(1 - np.linalg.norm((q - A([0, .117, -.200])) / [.021, .0135, .016], axis=1), .12); ly = .074 + .20 * np.abs(X[:, 0] - .020); fr = q[:, 2] < -.10
        mouth = (bell(q[:, 1] - ly + .006, .0032) * (X[:, 0] < .052) + bell(q[:, 0], .0028) * (q[:, 1] < .106) * (q[:, 1] > .074)) * fr; mouth = np.clip(mouth, 0, 1); hole = bell(np.linalg.norm((X - A([.0105, .115, -.21])) * [1, 1, .3], axis=1), .0048)
        spots = bell(np.sin(q[:, 1] * 2 * np.pi / .011) - 1, .35) * bell(np.sin(X[:, 0] * 2 * np.pi / .011) - 1, .35) * bell(np.linalg.norm((X - A([.026, .088, -.19])) / [.02, .014, .05], axis=1), 1.) * .6
        dark = np.clip(mouth + hole * .9 + spots, 0, 1)
        rgb = rgb * (1 - nose[:, None]) + A([.17, .10, .095]) * (1 + .25 * noise3(q, .008, 8))[:, None] * nose[:, None]; rgb = rgb * (1 - .85 * dark[:, None]); return rgb, h * (1 - nose) - .003 * mouth - .002 * hole, m * (1 - np.maximum(nose, dark * .6))[:, None]
    T.put("lynx", mesh_of(f, (-.20, -.13, -.25), (.20, .31, .19), .0090), coat, 1900, 1.55, key="skin")
    print("eye lynx", np.round(c, 3)); T.put("lynx", ball, ep, big=2.2, gloss=1.); T.put("lynx", lids, lambda q, n: (grey(np.full(len(q), .20) + .05 * noise3(q, .01, 9)), 0 * q[:, 0], dye(np.ones(len(q)), 0)), big=1.2)
    e = ear((.088, .222, .010), (.158, .400, .030), .050, .62, (.42, .05, -1))
    def ears(q, n):
        v, h = fur(q, n, np.tile(A([.3, 1., .1]), (len(q), 1))); t = np.clip((q[:, 1] - .23) / .17, 0, 1); ins = step((n * A([np.sign(q[:, 0]) * .42, 0, -1]).T if False else np.stack([np.sign(q[:, 0]) * .38, 0 * t, -.92 + 0 * t], 1) * n).sum(1) - .1, .3)
        v = v * (1 - .80 * step(t - .62, .10)); return grey(v * (1 - .45 * ins)), h, dye(1 - ins, 0) + dye(ins, 1)
    T.put("lynx", pair(e), ears, big=1.0, inside=.9, key="ears")
    skull = lambda v, m: (v[:, 2] > -.075) & (v[:, 1] < .235) & (v[:, 1] > -.01)
    tufts_head("lynx", "skin", 120, .050, N, lambda v, m: skull(v, m) & (np.abs(v[:, 0]) > .055) & (v[:, 1] < .15), down=.9)
    tufts_head("lynx", "skin", 46, .034, N, lambda v, m: (v[:, 2] > -.06) & (v[:, 1] > .17), seed=12, crown=True)
    tufts_head("lynx", "skin", 26, .040, N, lambda v, m: (v[:, 1] < .075) & (v[:, 2] < -.02) & (v[:, 1] > .0), seed=13, slot=1, down=1.2)

# ================ BODIES. Stood on the ground; the collar is at .76, the shoulders at (.205, .655)
from scipy.interpolate import PchipInterpolator as Pchip
def barrel(tab, p=2.3):
    """Half width, front and back at each height."""
    t = A(tab, float); W, F, B = (Pchip(t[:, 0], t[:, i]) for i in (1, 2, 3)); y0, y1 = t[0, 0], t[-1, 0]
    def f(q):
        y = np.clip(q[:, 1], y0, y1); w, a, b = W(y), F(y), B(y); d, c = (b - a) / 2, (a + b) / 2
        s = (np.abs(q[:, 0] / w) ** p + np.abs((q[:, 2] - c) / d) ** p) ** (1 / p); g = (s - 1) * np.minimum(w, d) * .85; out = np.maximum(np.maximum(y0 - q[:, 1], q[:, 1] - y1), 0)
        return np.where(out > 0, np.hypot(np.maximum(g, 0), out), g)
    return f
def rucks(q, k=1.0):  # cloth pulls into folds at the waist and under the arms
    X = np.abs(q[:, 0]); a = np.sin((q[:, 1] * 1.0 + X * .55) * 2 * np.pi / .062 + 2.2 * noise3(q, .12, 14)) * bell(q[:, 1] - .50, .055); b = np.sin((q[:, 1] * .8 - X * 1.2) * 2 * np.pi / .055 + 2 * noise3(q, .1, 15)) * bell(np.hypot(X - .175, q[:, 1] - .585), .055)
    return k * (.0040 * a + .0038 * b + .0045 * noise3(q * [1, .6, 1], .07, 16))
def collar(q, y=.735, rx=.090, rz=.092, z=.008, h=.032, th=.010): e = np.sqrt((q[:, 0] / rx) ** 2 + ((q[:, 2] - z) / rz) ** 2); return np.hypot((e - 1) * rx, np.maximum(np.abs(q[:, 1] - y - .25 * (q[:, 2] - z)) - h, 0)) - th
JACKET = [(.285, .172, -.142, .145), (.34, .172, -.142, .145), (.43, .150, -.128, .128), (.50, .168, -.145, .140), (.58, .192, -.158, .148), (.64, .200, -.150, .148), (.69, .172, -.120, .135), (.73, .110, -.086, .108), (.765, .082, -.074, .090)]
SHOULDER = A([.200, .655, .004])
def gear(part, m, paint, hard=40, **k): T.put(part, m, paint, hard=hard, **k)
def pouch(part, fn, x, y, w=.030, h=.040, d=.017, paint=None, back=False, tilt=0.):
    """A pouch buckled onto a belt, turned to lie against the body."""
    p = onto(fn, front(fn, x, y, back)[None])[0]; g = grad(fn, p[None])[0] * [1, .15, 1]; g /= np.linalg.norm(g); up = A([np.sin(tilt), np.cos(tilt), 0]); up -= g * (up @ g); up /= np.linalg.norm(up); s = np.cross(up, g); R = np.stack([s, up, g], 1)
    c = p + g * d * .75; P = paint or STRAPS
    gear(part, block(c, (w, h, d), .007, R, .94), P); gear(part, block(c + up * h * .52 + g * .004, (w * 1.06, h * .50, d * 1.05), .006, R), P); gear(part, block(c + up * h * .02 + g * (d * 1.06 + .003), (.006, .009, .003), .0015, R), BRASS, metal=1.)

def jacket_paint(fn, extra=None, sag=True):
    def paint(q, n):
        X = np.abs(q[:, 0]); v, h = weave(q, n); fr = n[:, 2] < -.2
        flap = bell(q[:, 0] - .020, .0026) * fr; st = bell(q[:, 0] - .012, .0016) * fr * (np.sin(q[:, 1] * 2 * np.pi / .008) > -.2)
        hem = bell(q[:, 1] - .302, .0024); yoke = bell(q[:, 1] - (.625 + .06 * X), .0024); v = v * (1 - .45 * flap) * (1 - .18 * st) * (1 - .3 * hem) * (1 - .30 * yoke); h = h - .0016 * flap - .0010 * hem - .0010 * yoke
        rgb, m = grey(v * (1 - .35 * bell(q[:, 1] - .43, .05))), dye(np.ones(len(q)), 2)
        if extra: rgb, h, m = extra(q, n, rgb, h, m)
        rgb, m = muddy(rgb, m, dirt(q, .46, .35)); return rgb, h, m
    return paint
@piece
def field():
    body = barrel(JACKET)
    def f(q):
        X = both(q); d = body(q) - rucks(q); d = smin(d, cap(X, (.10, .672, .008), (.185, .650, .006), .060, .066), .045); d = smin(d, collar(q), .012)
        for (x, y, w, h) in ((.090, .585, .042, .036),): d = smin(d, rbox(X, (x, y, -.150), (w, h, .014), .008), .005); d = smin(d, rbox(X, (x, y + .026, -.156), (w + .003, .014, .013), .005), .003)
        return d
    T.put("field", mesh_of(f, (-.29, .26, -.20), (.29, .80, .20), .0100), jacket_paint(f), 1700, .85, key="cloth")
    B = lambda a, y, w: [(np.sin(t) * .3, y, -np.cos(t) * .3) for t in a]
    g = lambda q: body(q) - .006
    ring = lambda y, w, n=26: plate(g, np.stack([[(np.sin(t) * .16, y + k * w / 2, -np.cos(t) * .14) for t in np.linspace(0, 2 * np.pi, n)] for k in (-1, 0, 1)]), .004, .007)
    T.put("field", ring(.428, .036), STRAPS); gear("field", block(front(f, 0, .428) + A([0, 0, -.013]), (.021, .017, .004), .002), DARK, metal=1.)
    for s in (1, -1):
        T.put("field", strap(f, [(s * .070, .435, -.2), (s * .100, .56, -.2), (s * .118, .66, -.14), (s * .112, .715, .0), (s * .080, .64, .2), (s * .035, .52, .2), (s * .060, .44, .2)], .026, .004, .006, 22), STRAPS)
        gear("field", block(front(f, s * .084, .500) + A([0, 0, -.012]), (.015, .008, .003), .0015), DARK, metal=1.)
    for x in (.062, -.062, .122, -.122): pouch("field", f, x, .400)
    pouch("field", f, .085, .395, .042, .046, .024, back=True); pouch("field", f, -.075, .390, .034, .050, .026, LEATHER, back=True)

# ================ ARMS (the right one; the left is its mirror). The joint is the shoulder; the fist closes round something that points ahead
FIST = A([.004, -.332, -.062])
def fist(q, k=1.0):
    d = rbox(q, FIST + A([.004, .012, 0]), (.027, .030, .036), .020)
    for i in range(4): z = FIST[2] - .032 + i * .021; d = smin(d, chain(q, A([(.026, .010, z), (.028, -.022, z - .002), (.006, -.036, z - .002), (-.016, -.022, z)]) + [FIST[0], FIST[1], 0], (.0125, .0125, .0120, .0105)), .006)
    return smin(d, chain(q, FIST + A([(-.018, .028, .010), (-.030, .006, -.014), (-.022, -.014, -.030)]), (.015, .0135, .011)), .008)
def limb(q, rs=(.066, .062, .054, .047, .040)): return chain(q, A([(0, -.004, 0), (.008, -.085, .010), (.012, -.170, .016), (.008, -.240, -.012), (.004, -.292, -.040)]), rs, .03)
def sleeve_folds(q): return .0040 * np.sin((q[:, 1] + q[:, 2] * .6) * 2 * np.pi / .034 + 1.6 * noise3(q, .06, 17)) * bell(q[:, 1] + .165, .040) + .0035 * noise3(q, .045, 18)
@piece
def arm_sleeve():
    def f(q): d = limb(q) - sleeve_folds(q); d = smin(d, cap(q, (.006, -.262, -.024), (.004, -.284, -.036), .050, .050), .006); return smin(d, fist(q), .010)
    glove = lambda q: step(-(q[:, 1] + .286 + (q[:, 2] + .036) * -.35), .004)
    def paint(q, n):
        v, h = weave(q, n); g = glove(q); a, b, _ = BLACK(q, n); cuff = bell(q[:, 1] + .258, .0024); sm = bell(q[:, 2] - .004, .0022) * (np.abs(n[:, 0]) > .5) * (q[:, 1] < -.03); v = v * (1 - .35 * cuff) * (1 - .25 * sm)
        kn = np.clip(np.sin((q[:, 2] + .001) * 2 * np.pi / .021) * -1 - .6, 0, 1) * g; rgb = grey(v) * (1 - g[:, None]) + a * (1 - .6 * kn[:, None]) * g[:, None]; m = dye(1 - g, 2); d = dirt(q + A([0, .37, 0]), .2, .25); rgb, m = muddy(rgb, m, d); return rgb, h * (1 - g) + b * g - .001 * cuff, m
    T.put("arm_sleeve", mesh_of(f, (-.09, -.41, -.13), (.10, .09, .09), .0072), paint, 760, .9, key="arm")

# ================ LEGS (the right one). The joint is the hip at (.083, .365); the sole is .365 below
def boot(q, top=-.245):
    s_ = cap(q, (.004, top, .010), (.004, -.300, .012), .051, .047); s_ = smin(s_, cap(q, (.004, -.312, .022), (.012, -.322, -.060), .044, .040), .022); s_ = smin(s_, ell(q, (.014, -.326, -.088), (.046, .032, .040)), .018)
    s_ = smin(s_, cap(q, (.004, top + .004, .010), (.004, top - .006, .010), .056, .056), .004); return smin(s_, rbox(q, (.010, -.353, -.030), (.049, .012, .100), .011), .003)
def boot_paint(q, n):
    a, b, _ = BLACK(q, n); X = np.abs(q[:, 0] - .008); fr = n[:, 2] < .1; lz = np.clip(-q[:, 2] - .02, 0, 1)
    lace = np.clip(1.6 * np.sin((q[:, 1] - lz * .9) * 2 * np.pi / .0155) - .5, 0, 1) * (X < .018) * fr * (q[:, 1] > -.322) * (q[:, 2] > -.085); tongue = bell(X - .021, .0022) * fr * (q[:, 1] > -.325) * (q[:, 2] > -.085); cap_ = bell(q[:, 2] + .078 + .5 * X ** 1.5, .0025) * (q[:, 1] > -.338)
    sole = step(-(q[:, 1] + .3425), .002); welt = bell(q[:, 1] + .3405, .0016); tr = np.clip(2 * np.sin((q[:, 2] + np.sign(q[:, 0]) * .003) * 2 * np.pi / .017), 0, 1) * sole * (q[:, 1] < -.349)
    a = a * (1 + 1.3 * lace[:, None]) * (1 - .6 * np.clip(tongue + cap_ + welt, 0, 1)[:, None]) * (1 - .35 * sole[:, None]) * (1 - .6 * tr[:, None]); return a, b + .0022 * lace - .0016 * (tongue + cap_) - .003 * tr
@piece
def leg_boot():
    def f(q):
        d = chain(q, A([(0, .0, 0), (.004, -.090, -.010), (.004, -.180, -.012), (.004, -.238, .006)]), (.082, .074, .062, .060), .03); d = d - .0050 * np.sin((q[:, 1] + q[:, 2] * .4) * 2 * np.pi / .036 + 1.8 * noise3(q, .07, 19)) * bell(q[:, 1] + .195, .050) - .004 * noise3(q, .05, 20)
        d = smin(d, rbox(q, (.076, -.120, -.006), (.012, .038, .034), .008), .008); return smin(d, boot(q), .003)
    def paint(q, n):
        v, h = weave(q, n); g = step(-(q[:, 1] + .247), .003); a, b = boot_paint(q, n); side = q[:, 0] > .055
        pk = np.clip(bell(np.maximum(np.abs(q[:, 1] + .120) - .040, np.abs(q[:, 2] + .006) - .036), .0025) + bell(q[:, 1] + .098, .0022) * (np.abs(q[:, 2] + .006) < .036), 0, 1) * side; rgb = grey(v * (1 - .45 * pk) * (1 - .5 * bell(q[:, 1] + .243, .007))) * (1 - g[:, None]) + a * g[:, None]; m = dye(1 - g, 2)
        rgb, m = muddy(rgb, m, dirt(q + A([0, .365, 0]), .24, .42)); return rgb, (h - .001 * pk) * (1 - g) + b * g, m
    T.put("leg_boot", mesh_of(f, (-.10, -.375, -.15), (.11, .09, .10), .0078), paint, 820, .95, key="leg")

# ================ TAILS. The joint is at the seat of the trousers
@piece
def tail_brush():
    P, R = A([(0, 0, 0), (.01, -.05, .07), (.03, -.10, .15), (.055, -.09, .235), (.075, -.02, .300)]), (.030, .040, .050, .045, .012)
    f = lambda q: chain(q, P, R, .03) - .003 * noise3(q, .04, 4)
    def paint(q, n): v, h = fur(q, n, np.tile(A([.2, -.1, 1.]), (len(q), 1)), L=.026); t = step(q[:, 2] - .205 + .012 * noise3(q, .03, 9), .03); r = step(np.sin(q[:, 2] * 2 * np.pi / .055) - .5, .3) * (1 - t); return grey(v * (1 - .7 * t) * (1 - .4 * r)), h, dye(np.ones(len(q)), 0)
    T.put("tail_brush", mesh_of(f, (-.08, -.18, -.05), (.14, .04, .34), .0095), paint, 420, .8, key="skin")
    PLANT.append(("tail_brush", "skin", 90, .060, 0, lambda q, m: np.tile(A([.2, .0, 1.]), (len(q), 1)), lambda v, m: v[:, 2] > .05, 31, 1.2))

# ================ THE OTHER HEADS
def face(q, X, N, c, rim_r, mouth, nose_c, nose_r, nose_col, nostril):
    """What every face shares: dark round the eyes, the line of the mouth, wet nose leather."""
    rim = step(rim_r - np.linalg.norm((X - c) * [1, 1.15, .6], axis=1), .010); nose = step(1 - np.linalg.norm((q - A(nose_c)) / A(nose_r), axis=1), .12); hole = bell(np.linalg.norm((X - A(nostril)) * [1, 1, .3], axis=1), .0050)
    return rim, nose, np.clip(mouth, 0, 1), hole
def finish(v, h, under, rim, nose, mouth, hole, q, nose_col, extra=0.):
    v = v * (1 - .72 * np.clip(rim + extra, 0, 1)); rgb, m = grey(v), dye(1 - under, 0) + dye(under, 1); dark = np.clip(mouth + .9 * hole, 0, 1)
    rgb = rgb * (1 - nose[:, None]) + A(nose_col) * (1 + .25 * noise3(q, .008, 8))[:, None] * nose[:, None]; rgb = rgb * (1 - .85 * dark[:, None]); return rgb, h * (1 - nose) - .003 * mouth - .002 * hole, m * (1 - np.maximum(nose, dark * .6))[:, None]
def lids_paint(k=.20): return lambda q, n: (grey(np.full(len(q), k) + .05 * noise3(q, .01, 9)), 0 * q[:, 0], dye(np.ones(len(q)), 0))
def eyes(part, e, big=2.2): print("eye", part, np.round(e[3], 3)); T.put(part, e[0], e[2], big=big, gloss=1.); T.put(part, e[1], lids_paint(), big=1.2)
def ear_paint(tip=.8, y0=.62, lo=.23, hi=.40, face_=(.38, 0, -.92), inner=.45):
    def f(q, n):
        v, h = fur(q, n, np.tile(A([.3, 1., .1]), (len(q), 1))); t = np.clip((q[:, 1] - lo) / (hi - lo), 0, 1); d = np.stack([np.sign(q[:, 0]) * face_[0], np.full(len(q), face_[1]), np.full(len(q), face_[2])], 1); ins = step((d * n).sum(1) - .1, .3)
        return grey(v * (1 - tip * step(t - y0, .10)) * (1 - inner * ins)), h, dye(1 - ins, 0) + dye(ins, 1)
    return f

@piece
def jackal():
    def f(q):
        X = both(q); d = ell(q, (0, .158, .010), (.116, .108, .130)); d = smin(d, neck(q, .072), .05); d = smin(d, ell(X, (.060, .115, -.050), (.050, .050, .066)), .035)
        d = smin(d, cap(q, (0, .132, -.080), (0, .103, -.218), .052, .029), .030); d = smin(d, cap(q, (0, .084, -.050), (0, .068, -.180), .038, .018), .012); d = smin(d, ell(X, (.016, .094, -.215), (.020, .018, .030)), .010)
        d = smin(d, cap(X, (.016, .176, -.112), (.082, .204, -.075), .016, .019), .020); d = smin(d, ell(q, (0, .114, -.246), (.018, .013, .013)), .006); return d - .0025 * noise3(q, .06, 103)
    N = A([0, .11, -.25]); fl = from_(N, .3); e = eye(f, .054, .160, .0215, (.70, .62, .30), "round", tilt=.44, open_=(12, 30)); c = e[3]
    def coat(q, n):
        X = both(q); v, h = fur(q, n, fl(q), L=.018); under = np.clip(step(.098 - q[:, 1] + .010 * noise3(q, .03, 105), .020) * step(-q[:, 2] - .0, .05) + bell(np.linalg.norm((X - A([.020, .092, -.20])) / [.03, .020, .06], axis=1), 1.), 0, 1)
        saddle = step(q[:, 1] - .215 + .03 * step(-q[:, 2] - .03, .05) - .010 * noise3(q, .025, 106), .02) + bell(X[:, 0], .020) * step(q[:, 1] - .125, .02) * (q[:, 2] < -.08); ly = .0815 + .10 * np.clip(-q[:, 2] - .10, 0, 1) * 0 + .14 * np.clip(q[:, 2] + .13, 0, 1)
        mouth = bell(q[:, 1] - ly, .0030) * step(-q[:, 2] - .075, .01) + bell(q[:, 0], .0026) * (q[:, 1] < .104) * (q[:, 1] > .08) * (q[:, 2] < -.2); rim, nose, mouth, hole = face(q, X, N, c, .029, mouth, (0, .114, -.246), (.020, .0145, .017), 0, (.0095, .113, -.258))
        tear = bell(X[:, 0] - (.036 - .22 * (.155 - q[:, 1])), .005) * step(.152 - q[:, 1], .01) * step(q[:, 1] - .118, .015) * (q[:, 2] < -.08); return finish(v, h, under, rim, nose, mouth, hole, q, (.075, .06, .06), .80 * np.clip(saddle, 0, 1) + tear)
    T.put("jackal", mesh_of(f, (-.19, -.13, -.29), (.19, .30, .18), .0090), coat, 1900, 1.45, key="skin"); eyes("jackal", e)
    T.put("jackal", pair(ear((.062, .232, .012), (.108, .425, .018), .043, .70, (.35, .0, -1))), ear_paint(.75, .70, .24, .42), inside=.9, key="ears")
    tufts_head("jackal", "skin", 80, .048, N, lambda v, m: (v[:, 2] > -.06) & (v[:, 1] < .12) & (v[:, 1] > -.01) & (np.abs(v[:, 0]) > .04), down=.9); tufts_head("jackal", "skin", 40, .040, N, lambda v, m: (v[:, 2] > .0) & (v[:, 1] > .16), seed=12, crown=True)

@piece
def boar():
    def f(q):
        X = both(q); d = ell(q, (0, .150, .015), (.136, .122, .136)); d = smin(d, neck(q, .092), .06); d = smin(d, ell(X, (.078, .082, -.050), (.058, .056, .076)), .035)
        d = smin(d, cap(q, (0, .122, -.080), (0, .096, -.195), .074, .047), .035); d = smin(d, cap(q, (0, .066, -.050), (0, .058, -.165), .046, .026), .015); d = smin(d, ell(X, (.042, .076, -.160), (.022, .020, .032)), .012)
        d = smin(d, cap(X, (.020, .184, -.116), (.100, .206, -.082), .020, .024), .022); s = np.maximum(np.hypot(q[:, 0] / 1.15, q[:, 1] - .098) - .042, np.abs(q[:, 2] + .232) - .010) - .006; d = smin(d, s, .012); return d - .0035 * noise3(q, .05, 113) - .003 * np.sin(q[:, 2] * 2 * np.pi / .024) * bell(q[:, 1] - .150, .03) * step(-q[:, 2] - .12, .03)
    N = A([0, .11, -.24]); fl = from_(N, .3); e = eye(f, .064, .160, .0185, (.46, .20, .07), "round", tilt=.42, open_=(10, 26), sink=.5); c = e[3]
    def coat(q, n):
        X = both(q); v, h = fur(q, n, fl(q), L=.026, size=.0030); under = step(.07 - q[:, 1] + .012 * noise3(q, .03, 115), .03) * .8; disc = step(-(q[:, 2] + .214), .004); ly = .076 + .10 * np.clip(q[:, 2] + .15, 0, 1)
        mouth = bell(q[:, 1] - ly, .0034) * step(-q[:, 2] - .070, .01) * (1 - disc); hole = step(.0115 - np.linalg.norm((X - A([.018, .097, -.24])) * [1.15, .8, .2], axis=1), .004) * disc
        rim = step(.027 - np.linalg.norm((X - c) * [1, 1.15, .6], axis=1), .012); ridge = step(np.sin(q[:, 2] * 2 * np.pi / .020 + noise3(q, .03, 117)) - .5, .4) * step(-q[:, 2] - .13, .02) * bell(q[:, 1] - .15, .03) * .5
        mane = bell(q[:, 0], .038) * step(q[:, 1] - .17, .03) * .55; r, hh, m = finish(v, h, under, rim, disc, mouth, hole, q, (.255, .175, .155), ridge + mane); return r, hh, m
    T.put("boar", mesh_of(f, (-.20, -.13, -.28), (.20, .31, .19), .0090), coat, 1900, 1.45, key="skin"); eyes("boar", e)
    T.put("boar", pair(ear((.104, .222, .015), (.200, .300, -.010), .046, .55, (.45, -.15, -1))), ear_paint(.4, .8, .22, .30, inner=.55), inside=.9, key="ears")
    tusk = lambda P, r: pair(tube(curve(P, 9), np.linspace(r, .0022, 9), 8)); ivory = lambda q, n: (A([.74, .66, .50]) * (.80 + .20 * step(q[:, 1] - .085, .03) + .06 * noise3(q * [1, .3, 1], .01, 118))[:, None], 0 * q[:, 0], np.zeros((len(q), 3)))
    T.put("boar", tusk([(.045, .070, -.178), (.070, .078, -.204), (.082, .106, -.214), (.076, .140, -.206)], .0125), ivory, big=1.3, gloss=.12); T.put("boar", tusk([(.040, .084, -.190), (.056, .092, -.212), (.060, .112, -.218)], .0085), ivory, big=1.3, gloss=.12)
    tufts_head("boar", "skin", 60, .070, N, lambda v, m: (np.abs(v[:, 0]) < .035) & (v[:, 1] > .17) & (v[:, 2] > -.10), down=-.9, flat=2.6, crown=True); tufts_head("boar", "skin", 90, .050, N, lambda v, m: (v[:, 2] > -.07) & (v[:, 1] < .15) & (v[:, 1] > -.01) & (np.abs(v[:, 0]) > .05), seed=12, down=.9)

@piece
def lizard():
    def f(q):
        X = both(q); d = ell(q, (0, .152, .020), (.118, .094, .138)); d = smin(d, neck(q, .080), .06); d = smin(d, ell(X, (.068, .105, -.020), (.050, .048, .070)), .04); Q = q * [.72, 1, 1]
        d = smin(d, cap(Q, (0, .138, -.070), (0, .112, -.205), .044, .030), .030); d = smin(d, cap(Q, (0, .088, -.040), (0, .080, -.190), .036, .020), .008); d = smin(d, cap(X, (.034, .190, -.120), (.094, .206, -.060), .014, .022), .016)
        d = smin(d, ell(X, (.018, .130, -.215), (.014, .012, .016)), .010); d = smin(d, cap(q, (0, .055, -.045), (0, .000, -.045), .036, .040), .04); return d - .002 * noise3(q, .05, 123)
    e = eye(f, .068, .166, .0225, (.62, .68, .12), "slit", tilt=.34, open_=(16, 32), out=.5, sink=.45); c = e[3]
    M = mesh_of(f, (-.20, -.13, -.27), (.20, .29, .20), .0090); r = np.random.default_rng(3); a = np.linalg.norm(cross(*M), axis=1); t = r.choice(len(a), 14000, p=a / a.sum()); P = (M[0][M[1][t]] * r.dirichlet((1, 1, 1), len(t))[..., None]).sum(1); keep = []
    grid_ = {}
    for p in P:  # scales: big plates on top, fine beads on the throat
        s = .0125 if p[1] > .15 else .0092; g = tuple((p // .0125).astype(int)); near = [k for i in (-1, 0, 1) for j in (-1, 0, 1) for l in (-1, 0, 1) for k in grid_.get((g[0] + i, g[1] + j, g[2] + l), ())]
        if all(np.linalg.norm(p - k) > s for k in near): keep.append(p); grid_.setdefault(g, []).append(p)
    keep = A(keep); tree = cKDTree(keep); tone = r.normal(0, 1, len(keep))
    def coat(q, n):
        X = both(q); d, i = tree.query(q, 2); gap = d[:, 1] - d[:, 0]; ln = 1 - step(gap - .0022, .0022); up = np.clip(gap / .008, 0, 1); v = .70 + .09 * tone[i[:, 0]] + .10 * up - .30 * ln; under = step(.098 - q[:, 1] + .008 * noise3(q, .03, 125), .03)
        band = step(np.sin((q[:, 2] * .8 + np.abs(q[:, 0]) * .5) * 2 * np.pi / .070 + noise3(q, .06, 126)) - .35, .3) * step(q[:, 1] - .13, .03) * .55; ly = .098 + .05 * np.sin((q[:, 2] + .21) * 20) * .12 + .10 * np.clip(q[:, 2] + .10, 0, 1); mouth = bell(q[:, 1] - ly, .0032) * step(-q[:, 2] - .035, .01); hole = bell(np.linalg.norm((X - A([.021, .134, -.227])) * [1, 1, .5], axis=1), .0050)
        rim = step(.028 - np.linalg.norm((X - c) * [1, 1.15, .6], axis=1), .008); return finish(v, .0022 * up - .001 * ln, under, rim, 0 * v, mouth, hole, q, (0, 0, 0), band)
    T.put("lizard", M, coat, 1900, 1.6, key="skin"); eyes("lizard", e); horn = lambda q, n: (grey(.30 + .30 * np.clip((q[:, 1] - .2) * 5, 0, 1) + .08 * noise3(q * [1, .3, 1], .01, 128)), 0 * q[:, 0], dye(np.full(len(q), .7), 0))
    for z, h in ((-.045, .030), (-.005, .042), (.038, .050), (.080, .046), (.115, .036)):
        b = onto(f, [(0, .24, z)] if z < .08 else [(0, .20, z + .03)])[0]; g_ = grad(f, b[None])[0]; g_ /= np.linalg.norm(g_); tip = b + g_ * h + A([0, .0, .5 * h]); gear("lizard", hull([b + A([.008, 0, .012]) - g_ * .008, b + A([-.008, 0, .012]) - g_ * .008, b + A([.010, 0, -.016]) - g_ * .008, b + A([-.010, 0, -.016]) - g_ * .008, tip, tip - A([0, 0, .004])]), horn, 30)
    for y, z, h in ((.205, .050, .050), (.165, .075, .044), (.120, .085, .032)): b = front(lambda q: f(q[:, [2, 1, 0]]), z, y, True)[[2, 1, 0]]; gear("lizard", pair(tube([b - A([.012, 0, 0]), b + A([h * .5, .004, h * .4]), b + A([h * .8, .010, h * .95])], [.011, .0075, .002], 6)), horn, 50)

@piece
def ram():
    def f(q):
        X = both(q); d = ell(q, (0, .160, .012), (.114, .112, .128)); d = smin(d, neck(q, .082), .06); d = smin(d, ell(X, (.056, .118, -.045), (.050, .052, .066)), .035)
        d = smin(d, cap(q, (0, .158, -.080), (0, .098, -.190), .054, .036), .030); d = smin(d, cap(q, (0, .085, -.050), (0, .064, -.165), .038, .024), .014); d = smin(d, ell(q, (0, .082, -.200), (.038, .030, .028)), .015); d = smin(d, cap(X, (.030, .186, -.104), (.090, .198, -.062), .016, .020), .020); return d - .0025 * noise3(q, .06, 133)
    N = A([0, .09, -.23]); fl = from_(N, .5); e = eye(f, .064, .166, .0215, (.74, .60, .30), "bar", tilt=.26, open_=(14, 30), out=.5); c = e[3]
    def coat(q, n):
        X = both(q); v, h = fur(q, n, fl(q), L=.014); w = noise3(q, .020, 136); wool = step(.02 + q[:, 2] - .10 * (q[:, 1] - .20) * -4 + .010 * w, .03); v = v * (1 - wool) + (.74 + .16 * w) * wool; h = h * (1 - wool) + .004 * w * wool
        ly = .076 + .10 * np.clip(q[:, 2] + .17, 0, 1); mouth = bell(q[:, 1] - ly, .0030) * step(-q[:, 2] - .10, .01) + bell(q[:, 0], .0025) * (q[:, 1] < .09) * (q[:, 1] > .076) * (q[:, 2] < -.2); hole = step(.010 - np.linalg.norm((X - A([.019, .096, -.222])) @ A([[.8, .5, 0], [-.6, 1.3, 0], [0, 0, .3]]).T, axis=1), .004)
        rim = step(.029 - np.linalg.norm((X - c) * [1, 1.15, .6], axis=1), .010); return finish(v, h, 1 - wool, rim, 0 * v, mouth, hole, q, (0, 0, 0), .5 * step(-(q[:, 2] + .17), .03))
    T.put("ram", mesh_of(f, (-.19, -.13, -.26), (.19, .30, .18), .0090), coat, 1700, 1.45, key="skin"); eyes("ram", e); t = np.linspace(0, 1, 26); a = np.radians(75) - t * np.radians(420); r = .078 * (1 - .52 * t)
    path = np.stack([.066 + .070 * t ** .8 + .030 * t ** 3, .182 + r * np.sin(a), .046 - r * np.cos(a) * 1.0], 1); rr = np.interp(t, [0, .15, .6, 1], [.030, .033, .022, .004]) * (1 + .07 * np.sin(t * 2 * np.pi * 17)); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]; pt = cKDTree(path)
    def horn(q, n): l = L[pt.query(both(q))[1]] + noise3(q, .02, 137) * .002; s = np.sin(l * 2 * np.pi / .016); return A([.50, .42, .31])[None] * (.72 + .22 * s + .12 * noise3(q, .02, 138) - .35 * np.clip(l / L[-1] - .75, 0, 1) * 2)[:, None], .0022 * s, np.zeros((len(q), 3))
    T.put("ram", pair(tube(path, rr, 9)), horn, big=1.1, key="horn"); T.put("ram", pair(ear((.100, .140, .000), (.195, .105, -.020), .026, .6, (.3, -.3, -1), n=(5, 6))), ear_paint(.2, .9, .1, .2), inside=.9)
    tufts_head("ram", "skin", 60, .040, N, lambda v, m: (v[:, 2] > -.02) & (v[:, 1] > -.01) & (v[:, 1] < .17), down=.6, flat=1.4); tufts_head("ram", "skin", 40, .040, N, lambda v, m: (v[:, 2] > -.07) & (v[:, 1] > .17), seed=12, down=.6, flat=1.4, crown=True)

@piece
def bear():
    def f(q):
        X = both(q); d = ell(q, (0, .155, .010), (.142, .128, .140)); d = smin(d, neck(q, .098), .06); d = smin(d, ell(X, (.082, .095, -.040), (.062, .060, .074)), .035); d = smin(d, cap(q, (0, .118, -.085), (0, .104, -.170), .060, .043), .025)
        d = smin(d, cap(q, (0, .072, -.050), (0, .060, -.150), .042, .025), .012); d = smin(d, ell(X, (.022, .088, -.185), (.026, .022, .026)), .012); d = smin(d, cap(X, (.018, .184, -.122), (.100, .202, -.086), .021, .024), .024); d = smin(d, ell(q, (0, .128, -.206), (.024, .016, .013)), .006); return d - .003 * noise3(q, .06, 143)
    N = A([0, .12, -.21]); fl = from_(N, .45); e = eye(f, .058, .157, .0180, (.40, .22, .08), "round", tilt=.40, open_=(12, 28), sink=.5); c = e[3]
    def coat(q, n):
        X = both(q); v, h = fur(q, n, fl(q), L=.026, size=.0030); under = np.clip(bell(np.linalg.norm((X - A([.015, .10, -.18])) / [.055, .048, .075], axis=1), 1.) + step(.05 - q[:, 1], .03) * (q[:, 2] < 0) * .8, 0, 1); ly = .076 + .16 * np.abs(X[:, 0] - .02)
        mouth = (bell(q[:, 1] - ly, .0034) * (X[:, 0] < .060) * (q[:, 2] < -.095) + bell(q[:, 0], .0030) * (q[:, 1] < .114) * (q[:, 1] > .076) * (q[:, 2] < -.15)); rim, nose, mouth, hole = face(q, X, N, c, .026, mouth, (0, .128, -.207), (.026, .0175, .017), 0, (.013, .126, -.219))
        sd = np.abs((q[:, 0] - .062) + .35 * (q[:, 1] - .157) + .004 * np.sin(q[:, 1] * 90)); scar = step(.0042 - sd, .003) * step(.062 - np.abs(q[:, 1] - .155), .012) * (q[:, 2] < -.04); r, hh, m = finish(v, h, under, rim, nose, mouth, hole, q, (.085, .07, .07))
        return r * (1 - scar[:, None]) + A([.42, .24, .21]) * (.9 + .3 * noise3(q, .008, 147))[:, None] * scar[:, None], hh - .0022 * scar, m * (1 - scar)[:, None]
    T.put("bear", mesh_of(f, (-.21, -.13, -.26), (.21, .32, .19), .0092), coat, 1900, 1.45, key="skin"); eyes("bear", e)
    T.put("bear", pair(ear((.094, .238, .012), (.134, .312, .014), .043, .60, (.35, .0, -1), thick=.015, blunt=True, n=(7, 11))), ear_paint(0, .9, .23, .31), inside=.9, key="ears"); tufts_head("bear", "skin", 120, .054, N, lambda v, m: (v[:, 2] > -.07) & (v[:, 1] < .16) & (v[:, 1] > -.01) & (np.abs(v[:, 0]) > .05), down=.9); tufts_head("bear", "skin", 40, .040, N, lambda v, m: (v[:, 2] > -.03) & (v[:, 1] > .17), seed=12, crown=True)

@piece
def stag():
    def f(q):
        X = both(q); d = ell(q, (0, .160, .012), (.104, .106, .124)); d = smin(d, neck(q, .074), .05); d = smin(d, ell(X, (.050, .122, -.045), (.046, .050, .066)), .035); d = smin(d, cap(q, (0, .148, -.075), (0, .100, -.205), .048, .029), .030)
        d = smin(d, cap(q, (0, .088, -.045), (0, .072, -.185), .034, .019), .012); d = smin(d, ell(q, (0, .104, -.224), (.026, .021, .018)), .010); d = smin(d, cap(X, (.024, .184, -.102), (.082, .202, -.062), .014, .018), .018); return d - .0025 * noise3(q, .06, 153)
    N = A([0, .11, -.24]); fl = from_(N, .4); e = eye(f, .060, .166, .0220, (.34, .52, .16), "round", tilt=.34, open_=(12, 30), out=.45); c = e[3]
    def coat(q, n):
        X = both(q); v, h = fur(q, n, fl(q), L=.016); under = np.clip(step(.092 - q[:, 1] + .010 * noise3(q, .03, 155), .025) * (q[:, 2] < .02), 0, 1); ly = .086 + .12 * np.clip(q[:, 2] + .16, 0, 1); mouth = bell(q[:, 1] - ly, .0028) * step(-q[:, 2] - .10, .01)
        rim, nose, mouth, hole = face(q, X, N, c, .031, mouth, (0, .106, -.228), (.027, .021, .018), 0, (.013, .106, -.240)); blaze = bell(X[:, 0], .022) * step(q[:, 1] - .13, .02) * (q[:, 2] < -.06); moss = step(noise3(q, .035, 156) - .35 + 3 * (.22 - q[:, 1]), .3)
        r, hh, m = finish(v, h, under, rim, nose, mouth, hole, q, (.07, .055, .05), .55 * blaze); g = A([.20, .27, .09]) * (.8 + .4 * noise3(q, .006, 157))[:, None]; k = (moss * (q[:, 1] > .17) * .85)[:, None]; return r * (1 - k) + g * k, hh + .002 * k[:, 0] * noise3(q, .006, 157), m * (1 - k)
    T.put("stag", mesh_of(f, (-.18, -.13, -.28), (.18, .30, .18), .0090), coat, 1700, 1.45, key="skin"); eyes("stag", e); T.put("stag", pair(ear((.088, .196, .022), (.222, .212, .030), .034, .75, (.2, .1, -1), n=(6, 7))), ear_paint(.3, .8, .19, .22), inside=.9)
    J = lambda P, r0, r1: tube(curve(P, 9), np.linspace(r0, r1, 9), 6)
    ant = join(J([(.042, .250, .005), (.075, .310, .040), (.140, .370, .055), (.170, .450, .020)], .0165, .004), J([(.050, .265, .012), (.060, .320, -.040), (.066, .365, -.075)], .011, .003), J([(.118, .350, .054), (.150, .375, .105), (.158, .430, .130)], .011, .003), J([(.152, .392, .047), (.205, .415, .035), (.232, .455, .015)], .009, .003))
    def bark(q, n): a = noise3(q * [1, .28, 1], .012, 158); g = step(noise3(q, .03, 159) - .5, .3); return A([.25, .185, .125]) * (1 + .55 * a)[:, None] * (1 - g[:, None]) + A([.20, .28, .09]) * g[:, None], .0022 * a, np.zeros((len(q), 3))
    T.put("stag", pair(ant), bark, big=.9, key="horn"); tufts_head("stag", "skin", 90, .052, N, lambda v, m: (v[:, 2] > -.05) & (v[:, 1] < .12) & (v[:, 1] > -.01), down=1.0)

# ================ THE OTHER BODIES
def scaly(q, n, size=.0125):
    """Diamond scales like a snake's, laid round a body or a limb."""
    u = np.arctan2(q[:, 0], -q[:, 2]) * np.maximum(np.hypot(q[:, 0], q[:, 2]).mean(), .045) / (size * 1.5) + .10 * noise3(q, .03, 169); r = q[:, 1] / (size * 1.9); a, b = u + r, u - r; e = np.minimum(.5 - np.abs(a % 1 - .5), .5 - np.abs(b % 1 - .5)); ln = 1 - step(e - .075, .05); tone = noise3(np.stack([np.floor(a) * .37, np.floor(b) * .53, 0 * u], 1), .3, 167)
    return .70 + .13 * tone + .16 * e - .30 * ln + .07 * noise3(q, .05, 168), .0035 * np.minimum(e, .3) - .0008 * ln
def furred(q, n, flow, L=.022, size=.0024, scales=False): return scaly(q, n) if scales else fur(q, n, flow, L=L, size=size)
def bark_paint(q, n):
    a, b = noise3(q * [1, .24, 1], .013, 161), noise3(q * [1, .4, 1], .035, 162); cr = np.clip(1 - np.abs(a) * 3.2, 0, 1); g = step(noise3(q, .04, 163) - .45, .35) * .9
    return A([.27, .205, .145]) * (1 + .22 * b + .20 * a - .55 * cr)[:, None] * (1 - g[:, None]) + A([.20, .27, .10]) * (.9 + .4 * noise3(q, .006, 164))[:, None] * g[:, None], .003 * a - .003 * cr + .001 * g, np.zeros((len(q), 3))
plain(bark_paint)
def leaf_paint(q, n): v = noise3(q, .012, 165); return grey(.62 + .16 * v + .12 * noise3(q, .05, 166)), .0012 * v, dye(np.ones(len(q)), 2)
def brass_buttons(part, fn, xy, r=.0095):
    for x, y in xy: p = front(fn, x, y); g_ = grad(fn, p[None])[0]; g_ /= np.linalg.norm(g_); s = np.cross(A([0, 1., 0]), g_); s /= np.linalg.norm(s); gear(part, move(turned([(0, -.002), (r, -.002), (r, .0025), (r * .6, .005), (0, .0055)], 8), p, np.stack([s, g_, np.cross(s, g_)], 1)), BRASS, metal=1.)
plain(leaf_paint)
@piece
def carrier():
    body = barrel(JACKET)
    def f(q): X = both(q); d = body(q) - rucks(q); d = smin(d, cap(X, (.10, .672, .008), (.185, .650, .006), .060, .066), .045); return smin(d, collar(q), .012)
    T.put("carrier", mesh_of(f, (-.29, .26, -.20), (.29, .80, .20), .0100), jacket_paint(f), 1350, .75, key="cloth"); g0 = lambda q: body(q) - .004
    def vest(q):
        X = both(q); o = body(q) - .026; k = smax(np.maximum(np.abs(q[:, 1] - .575) - .108, X[:, 0] - (.138 - .30 * np.clip(q[:, 1] - .60, 0, 1))), -99 + 0 * o, .01); side = np.maximum(np.abs(q[:, 1] - .515) - .040, -99); d = smax(o, np.minimum(k, side), .010); return np.maximum(d, -(body(q) + .004))
    def vp(q, n): r, h, m = webbing(.56)(q, n); row = np.sin((q[:, 1] - .47) * 2 * np.pi / .026); ed = step(row - .55, .25) * (np.abs(n[:, 1]) < .6); tack = step(np.sin(q[:, 0] * 2 * np.pi / .040) - .92, .05) * (1 - ed); return r * (1 - .28 * ed - .25 * tack)[:, None], h - .0022 * ed - .001 * tack, m
    T.put("carrier", mesh_of(vest, (-.24, .43, -.22), (.24, .72, .21), .0095), vp, 1100, .85, key="vest"); V = lambda q: np.minimum(vest(q), f(q))
    for s in (1, -1): T.put("carrier", strap(f, [(s * .095, .672, -.2), (s * .110, .715, -.05), (s * .112, .715, .05), (s * .095, .672, .2)], .046, .006, .012, 10), STRAPS)
    for x in (0, .070, -.070): pouch("carrier", V, x, .505, .030, .046, .017)
    pouch("carrier", V, .082, .612, .024, .040, .015); pouch("carrier", V, -.055, .610, .044, .020, .008); T.put("carrier", tube([(.088, .650, -.185), (.092, .685, -.186), (.096, .715, -.184)], [.0045, .004, .003], 5), flat((.05, .05, .055)))
    belt = lambda q: body(q) - .006; T.put("carrier", plate(belt, np.stack([[(np.sin(t) * .16, .420 + k * .018, -np.cos(t) * .14) for t in np.linspace(0, 2 * np.pi, 24)] for k in (-1, 0, 1)]), .004, .007), STRAPS); pouch("carrier", f, .080, .395, .040, .044, .024, back=True); pouch("carrier", f, -.150, .392, .026, .044, .018, BLACK)
@piece
def greatcoat():
    COAT = [(.135, .196, -.176, .186), (.22, .184, -.166, .172), (.33, .170, -.150, .152), (.43, .152, -.134, .132), (.50, .172, -.152, .144), (.58, .196, -.166, .152), (.64, .206, -.158, .152), (.69, .178, -.126, .140), (.73, .116, -.092, .112), (.765, .088, -.080, .096)]; body = barrel(COAT)
    def f(q):
        X = both(q); sk = np.clip((.40 - q[:, 1]) / .2, 0, 1); d = body(q) - rucks(q, .7) - .0085 * sk * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 9 + .8); d = smin(d, cap(X, (.10, .676, .008), (.186, .654, .006), .064, .068), .045); d = smin(d, collar(q, .738, .098, .100, .008, .038, .012), .012)
        d = d - .005 * step(q[:, 0] + .062, .006) * (q[:, 2] < 0) * (q[:, 1] < .66); return np.maximum(d, -(body(q) + .030) * (q[:, 1] < .30) - 9 * (q[:, 1] >= .30))
    def ex(q, n, rgb, h, m):
        fr = q[:, 2] < 0; X = np.abs(q[:, 0]); e = bell(q[:, 0] + .062, .0028) * fr * (q[:, 1] < .66); lap = (bell(X - (.030 + .42 * np.clip(q[:, 1] - .565, 0, 1)), .0030) * (q[:, 1] > .565) + bell(X - (.115 - .62 * np.clip(.690 - q[:, 1], 0, 1)), .0030) * (q[:, 1] > .565) * (q[:, 1] < .69)) * fr; vent = bell(q[:, 0], .003) * (~fr) * (q[:, 1] < .36); hem = bell(q[:, 1] - .152, .0024); pk = bell(np.maximum(np.abs(X - .105) - .042, np.abs(q[:, 1] - .345) - .014), .0028) * fr
        k = np.clip(e + lap + vent + .6 * hem + pk, 0, 1); return rgb * (1 - .5 * k[:, None]), h - .0024 * k, m
    T.put("greatcoat", mesh_of(f, (-.29, .11, -.23), (.29, .81, .23), .0110), jacket_paint(f, ex), 2100, .80, key="cloth"); g0 = lambda q: body(q) - .010
    T.put("greatcoat", plate(g0, np.stack([[(np.sin(t) * .16, .430 + k * .020, -np.cos(t) * .14) for t in np.linspace(0, 2 * np.pi, 26)] for k in (-1, 0, 1)]), .004, .007), BLACK, gloss=.1); gear("greatcoat", block(front(g0, .0, .43) + A([0, 0, -.010]), (.026, .021, .004), .002), BRASS, metal=1.)
    brass_buttons("greatcoat", f, [(x, y) for x in (.045, -.045) for y in (.545, .490, .365, .305)]); T.put("greatcoat", strap(g0, [(-.110, .690, -.12), (-.02, .57, -.2), (.110, .445, -.2)], .026, .009, .006, 14), BLACK, gloss=.1); T.put("greatcoat", strap(g0, [(-.110, .690, .12), (-.02, .57, .2), (.110, .445, .2)], .026, .009, .006, 14), BLACK, gloss=.1)
@piece
def steel():
    TAB = [(.235, .186, -.158, .160), (.33, .172, -.146, .148), (.43, .150, -.130, .130), (.50, .168, -.146, .142), (.58, .192, -.160, .150), (.64, .200, -.152, .150), (.69, .172, -.122, .137), (.73, .112, -.088, .110), (.765, .084, -.076, .092)]; body = barrel(TAB)
    def f(q): X = both(q); d = body(q) - .4 * rucks(q); d = smin(d, cap(X, (.10, .672, .008), (.185, .650, .006), .060, .066), .045); return smin(d, collar(q, .738, .092, .094, .008, .030, .012), .012)
    def quilt(q, n): v, h = weave(q, n, .5); a = np.arctan2(q[:, 0], -q[:, 2]) * .165; u, w = (a + q[:, 1]) / .044, (a - q[:, 1]) / .044; k = np.maximum(bell(u - np.round(u), .055), bell(w - np.round(w), .055)); puff = np.abs(np.sin(np.pi * u) * np.sin(np.pi * w)); rgb, m = muddy(grey(v * (.86 + .22 * puff) * (1 - .4 * k)), dye(np.ones(len(q)), 2), dirt(q, .42, .35)); return rgb, h + .0045 * puff - .001 * k, m
    T.put("steel", mesh_of(f, (-.29, .21, -.21), (.29, .81, .21), .0105), quilt, 1300, .80, key="cloth")
    def cuir(q):
        X = both(q); o = body(q) - .020 - .016 * bell(X[:, 0], .045) * (q[:, 2] < 0) * step(q[:, 1] - .46, .1); hole = np.linalg.norm((X - A([.215, .655, 0])) * [1, 1, .9], axis=1) - .100; nk = np.linalg.norm(q - A([0, .770, -.02]), axis=1) - .110; d = smax(o, np.abs(q[:, 1] - .565) - .130, .006); d = smax(d, -hole, .006); d = smax(d, -nk, .006)
        roll = lambda e: np.hypot(e, o + .002) - .0070; return np.maximum(np.minimum(np.minimum(d, np.maximum(roll(hole), np.abs(q[:, 1] - .565) - .13)), np.maximum(roll(nk), np.abs(q[:, 1] - .565) - .13)), -(body(q) + .002))
    def plate_paint(q, n): r, h, m = STEEL(q, n); X = np.abs(q[:, 0]); s = np.clip(bell(X - (.105 - .25 * (q[:, 1] - .5)), .0026) * (q[:, 2] < 0) + bell(q[:, 1] - .452, .0024), 0, 1); rv = bell(np.hypot(X - .135, (q[:, 1] - .49) % .05 - .025), .0045); return r * (1 - .6 * s[:, None]) * (1 + .5 * rv[:, None]), h - .0020 * s + .003 * rv, m
    T.put("steel", mesh_of(cuir, (-.24, .41, -.23), (.24, .74, .22), .0092), plate_paint, 1300, .85, key="plate", metal=1.)
    for i, y in enumerate((.408, .372)):  # the skirt of plates below it
        T.put("steel", plate(lambda q: body(q) - .012 - .004 * i, np.stack([[(np.sin(t) * .17, y + k * .022, -np.cos(t) * .15) for t in np.linspace(-1.9, 1.9, 18)] for k in (-1, 0, 1)]), .004, .008), STEEL, metal=1.)
    T.put("steel", plate(lambda q: body(q) - .016, np.stack([[(np.sin(t) * .16, .440 + k * .014, -np.cos(t) * .14) for t in np.linspace(0, 2 * np.pi, 24)] for k in (-1, 0, 1)]), .006, .007), LEATHER); gear("steel", block(front(cuir, 0, .445) + A([0, 0, -.012]), (.018, .016, .004), .002), BRASS, metal=1.); pouch("steel", f, -.105, .395, .034, .038, .022, LEATHER, back=True)
def bark_body(name, scales):
    TAB = [(.300, .160, -.132, .138), (.36, .158, -.134, .138), (.43, .146, -.126, .128), (.50, .164, -.144, .140), (.58, .192, -.160, .150), (.64, .200, -.152, .150), (.69, .172, -.120, .138), (.73, .118, -.090, .110), (.775, .086, -.074, .092)]; body = barrel(TAB)
    f = lambda q: smin(body(q) - .004 * noise3(q, .06, 171), cap(both(q), (.10, .672, .008), (.185, .650, .006), .060, .066), .045)
    def coat(q, n): v, h = furred(q, n, np.tile(A([0, -1., 0]), (len(q), 1)), .030, .0032, scales); u = bell(q[:, 0], .10) * step(-n[:, 2], .4); return grey(v), h, dye(1 - u, 0) + dye(u, 1)
    T.put(name, mesh_of(f, (-.29, .27, -.19), (.29, .81, .20), .0105), coat, 1150, .75, key="skin"); r = np.random.default_rng(9)
    def slab(x, y, w, h, back=False, t=.016, tilt=0., up=.008):
        o = [(-w, -h * .8), (-w * .6, -h), (w * .5, -h * .92), (w, -h * .6), (w * .94, h * .7), (w * .35, h), (-w * .5, h * .9), (-w * .96, h * .5)]; o = A(o) * r.uniform(.88, 1.1, (8, 2)); o = o @ A([[np.cos(tilt), np.sin(tilt)], [-np.sin(tilt), np.cos(tilt)]]); P = onto(f, [(x + a, y + b, (.25 if back else -.25)) for a, b in o]); g_ = grad(f, P); g_ /= np.linalg.norm(g_, axis=1)[:, None]; c = P.mean(0); cg = g_.mean(0)
        gear(name, hull(np.vstack([P + g_ * up, c + (P - c) * .86 + g_ * (up + t), [c + cg * (up + t * 1.25)]])), bark_paint, 32)
    for a in ((.060, .600, .058, .066), (-.062, .596, .058, .070), (.050, .492, .052, .044), (-.054, .488, .054, .046)): slab(*a)
    for a in ((.062, .605, .062, .070), (-.060, .600, .060, .072), (0, .490, .075, .046)): slab(*a, back=True)
    rope = lambda q, n: (A([.33, .27, .16]) * (.8 + .3 * np.sin((q[:, 0] + q[:, 1] + q[:, 2]) * 2 * np.pi / .013))[:, None], .002 * np.sin((q[:, 0] + q[:, 1] + q[:, 2]) * 2 * np.pi / .013), np.zeros((len(q), 3)))
    ring = onto(f, [(np.sin(t) * .16, .420 + .006 * np.sin(5 * t), -np.cos(t) * .14) for t in np.linspace(0, 2 * np.pi, 25)], .009); T.put(name, tube(ring, .011, 6), rope)
    for s in (1, -1): T.put(name, tube(onto(f, curve([(s * .13, .70, -.1), (s * .02, .56, -.25), (-s * .13, .44, -.2)], 12), .026), .0065, 5), rope)
    def leaf(b, d, L, W, face_): u = np.linspace(-1, 1, 3); t = np.linspace(0, 1, 5); d = A(d, float) / np.linalg.norm(d); s = np.cross(d, A(face_, float)); s /= np.linalg.norm(s); w = W * np.interp(t, [0, .3, .65, 1], [.35, 1, .8, .05]); P = A(b) + d * L * t[:, None] + A(face_) * (.02 * np.sin(t * 3))[:, None]; return shell(P[None] + s * (u[:, None] * w)[..., None] - A(face_) * (np.abs(u)[:, None] * w * .35)[..., None], .003, out=lambda q: np.tile(A(face_, float), (len(q), 1)))[:2]
    ls = []
    for i, a in enumerate(np.linspace(0, 2 * np.pi, 13)[:-1]): d = A([np.sin(a), 0, -np.cos(a)]); b = onto(f, [d * .16 + A([0, .415, 0])], .008)[0]; ls.append(leaf(b, d * .18 + A([0, -1, 0]), .125 + .02 * (i % 3), .036, d))
    for s in (1, -1):
        for i, a in enumerate(np.linspace(-1.2, 1.2, 5)): d = A([s * np.cos(a), .25, np.sin(a)]); ls.append(leaf(A([s * .155, .708, np.sin(a) * .05]), d + A([0, -.75, 0]), .125, .036, A([s * .5 * np.cos(a), .8, .5 * np.sin(a)])))
        for i, a in enumerate((-.9, 0., .9)): ls.append(leaf(A([s * .120, .728, np.sin(a) * .06]), A([s, -.35, np.sin(a)]), .090, .030, A([s * .3, 1., .2 * np.sin(a)])))
    T.put(name, join(*ls), leaf_paint, big=.8, inside=.5, key="leaf")
@piece
def bark(): bark_body("bark", False)
@piece
def bark_scaly(): bark_body("bark_scaly", True)

# ================ THE OTHER ARMS
CLAW = plain(lambda q, n: (A([.12, .10, .085]) * (1.1 + .5 * noise3(q, .01, 181))[:, None], 0 * q[:, 0], np.zeros((len(q), 3))))
def claws(part): T.put(part, join(*[tube([FIST + A([-.012, -.022, z]), FIST + A([-.024, -.012, z]), FIST + A([-.030, .004, z])], [.0055, .004, .0012], 5) for z in (-.032, -.011, .010, .031)]), CLAW, gloss=.15)
def hairy(q, n): return fur(q, n, np.tile(A([0, -1., -.15]), (len(q), 1)), L=.026)
@piece
def arm_rolled():
    def f(q): d = limb(q, (.066, .064, .050, .043, .036)) - sleeve_folds(q) * step(q[:, 1] + .185, .02); d = smin(d, cap(q, (.012, -.158, .014), (.011, -.186, .010), .060, .057), .005); return smin(d, fist(q), .012)
    def paint(q, n): v, h = weave(q, n); a, b = hairy(q, n); g = step(-(q[:, 1] + .196), .003); sm = bell(q[:, 1] + .160, .0024); kn = np.clip(-np.sin((q[:, 2] + .001) * 2 * np.pi / .021) - .6, 0, 1) * step(-(q[:, 1] + .31), .02); rgb = grey(v * (1 - .4 * sm)) * (1 - g[:, None]) + grey(a * (1 - .7 * kn) * (1 - .45 * bell(q[:, 1] + .200, .010))) * g[:, None]; return rgb, h * (1 - g) + b * g, dye(1 - g, 2) + dye(g, 0)
    T.put("arm_rolled", mesh_of(f, (-.09, -.41, -.13), (.10, .09, .09), .0072), paint, 780, .9, key="arm"); claws("arm_rolled")
@piece
def arm_coat():
    def f(q): d = limb(q, (.071, .067, .059, .053, .046)) - .7 * sleeve_folds(q); d = smin(d, cap(q, (.008, -.222, -.004), (.004, -.280, -.034), .061, .060), .004); return smin(d, fist(q), .008)
    def paint(q, n):
        v, h = weave(q, n); g = step(-(q[:, 1] + .292 + (q[:, 2] + .036) * -.35), .004); a, b, _ = BLACK(q, n); l = q[:, 1] - .45 * (q[:, 2] + .02); br = np.clip(sum(step(.0032 - np.abs(l + y), .0012) for y in (.236, .249)), 0, 1) * (1 - g); rgb = grey(v * (1 - .5 * bell(q[:, 1] + .222, .003))) * (1 - g[:, None]) + a * g[:, None]
        return rgb * (1 - br[:, None]) + A([.58, .44, .20]) * (.9 + .25 * np.sin(q[:, 2] * 1500))[:, None] * br[:, None], h * (1 - g) + b * g + .0014 * br, dye((1 - g) * (1 - br), 2)
    T.put("arm_coat", mesh_of(f, (-.10, -.41, -.13), (.10, .09, .09), .0074), paint, 740, .9, key="arm"); gear("arm_coat", block((-.022, .072, .0), (.044, .006, .026), .004, turn(0, 0, -.30)), flat((.42, .32, .15), .2)); gear("arm_coat", move(turned([(0, 0), (.007, 0), (.007, .004), (0, .006)], 8), (-.046, .086, 0), turn(0, 0, -.30)), BRASS, metal=1.)
@piece
def arm_steel():
    def f(q): d = limb(q, (.064, .060, .053, .046, .040)); return smin(d, fist(q), .010)
    def paint(q, n):  # mail on the arm, a leather palm
        r = np.sin(q[:, 1] * 2 * np.pi / .0090) * np.sin((q[:, 2] + q[:, 0]) * 2 * np.pi / .0090 + np.pi * np.round(q[:, 1] / .0090)); g = step(-(q[:, 1] + .286), .004); a, b, _ = LEATHER(q, n); return (A([.25, .265, .285]) * (.75 + .5 * r)[:, None]) * (1 - g[:, None]) + a * g[:, None], .0020 * r * (1 - g) + b * g, np.zeros((len(q), 3))
    T.put("arm_steel", mesh_of(f, (-.09, -.41, -.13), (.10, .09, .09), .0076), paint, 640, .8, key="arm", metal=.6)
    lame = lambda c, R, y0, y1, tl: grid(A([[A(c) + turn(0, 0, tl) @ (A([np.cos(w) * np.cos(p), np.sin(p), np.sin(w) * np.cos(p)]) * R) for p in np.linspace(y0, y1, 5)] for w in np.linspace(-1.75, 1.75, 11)]), False, lambda q: q - A(c)); three = [lame((-.004, .002, 0), (.096, .092, .094), -.15, 1.45, -.15), lame((.004, -.040, .002), (.084, .070, .084), -.55, .75, -.10), lame((.006, -.074, .005), (.077, .062, .078), -.65, .5, -.05)]
    for m in three: v, f_ = m; k = len(v); inn = v - normals(v, f_) * .006; T.put("arm_steel", (np.concatenate([v, inn]), np.concatenate([f_, f_[:, ::-1] + k])), STEEL, big=.9, metal=1.)
    T.put("arm_steel", grid(A([[(.010 + np.cos(w) * r_ , y, z + np.sin(w) * r_) for y, z, r_ in ((-.150, .014, .072), (-.170, .012, .067), (-.235, -.012, .062), (-.280, -.034, .063), (-.290, -.038, .071))] for w in np.arange(12) * 2 * np.pi / 12]), True, lambda q: q - A([.01, 0, 0]) - q * [0, 1, 0] - A([0, 0, -.01])), STEEL, big=.9, metal=1.)
    gear("arm_steel", block(FIST + A([.028, .010, 0]), (.010, .026, .036), .006, turn(0, 0, .1)), STEEL, metal=1.)
def bark_arm(name, scales):
    f = lambda q: smin(limb(q, (.068, .066, .054, .047, .038)) - .003 * noise3(q, .05, 182), fist(q), .012)
    def paint(q, n): v, h = scaly(q, n, .0105) if scales else hairy(q, n); kn = np.clip(-np.sin((q[:, 2] + .001) * 2 * np.pi / .021) - .6, 0, 1) * step(-(q[:, 1] + .31), .02); return grey(v * (1 - .7 * kn)), h, dye(np.ones(len(q)), 0)
    T.put(name, mesh_of(f, (-.09, -.41, -.13), (.10, .09, .09), .0074), paint, 700, .85, key="skin"); claws(name); r = np.random.default_rng(4)
    for w in np.linspace(-1.5, 1.5, 4): d = A([np.cos(w), 0, np.sin(w)]); c = A([.008, -.228, -.008]) + d * .050; s = np.cross(d, A([0, 1., 0])); R = np.stack([s, A([0, 1., 0]), -d], 1) @ turn(-.35 * np.sin(w), 0, 0); gear(name, block(c, (.021, .050 + r.uniform(-.008, .008), .008), .005, R, .9), bark_paint)
    w = np.linspace(0, 6 * np.pi, 40); T.put(name, tube(np.stack([.008 + np.cos(w) * .064, -.200 - w / w[-1] * .055, -.002 - w / w[-1] * .018 + np.sin(w) * .062], 1), .0045, 4), flat((.30, .25, .15), .3))
    if not scales: PLANT.append((name, "skin", 40, .050, 0, lambda q, m: np.tile(A([0, -1., 0]), (len(q), 1)), lambda v, m: (v[:, 1] > -.17) & (v[:, 1] < .03) & (v[:, 0] > .0), 33, 1.0))
@piece
def arm_bark(): bark_arm("arm_bark", False)
@piece
def arm_scaly(): bark_arm("arm_scaly", True)

# ================ THE OTHER LEGS
@piece
def leg_steel():
    f = lambda q: smin(chain(q, A([(0, .0, 0), (.004, -.090, -.010), (.004, -.180, -.010), (.004, -.300, .010)]), (.080, .070, .054, .046), .03), boot(q), .006)
    def paint(q, n): v, h = weave(q, n); s = np.sin(q[:, 1] * 2 * np.pi / .030); g = step(-(q[:, 1] + .285), .003); a, b = boot_paint(q, n); rgb, m = muddy(grey(v * (.9 + .12 * s)) * (1 - g[:, None]) + a * g[:, None], dye(1 - g, 2), dirt(q + A([0, .365, 0]), .24, .4)); return rgb, (h + .002 * s) * (1 - g) + b * g, m
    T.put("leg_steel", mesh_of(f, (-.10, -.375, -.15), (.11, .09, .10), .0080), paint, 640, .85, key="leg")
    def sh(rows, w0, w1, n=10): m = grid(A([[(.004 + np.sin(w) * r_, y, z - np.cos(w) * r_) for y, z, r_ in rows] for w in np.linspace(w0, w1, n)]), False, lambda q: q - q * [0, 1, 0] - A([.004, 0, 0])); return m
    T.put("leg_steel", sh(((-.205, -.004, .064), (-.225, .0, .061), (-.275, .006, .058), (-.318, .010, .054), (-.326, .010, .060)), -2.0, 2.0), STEEL, big=.9, metal=1.); T.put("leg_steel", sh(((-.148, -.012, .060), (-.166, -.012, .073), (-.186, -.010, .077), (-.206, -.006, .067)), -1.4, 1.4, 9), STEEL, big=.9, metal=1.)
    toe = lambda q: smax(smax(boot(q) - .0075, -(boot(q) + .002), .003), np.maximum(q[:, 2] + .012, -.347 - q[:, 1]), .004)
    def lames(q, n): r, h, m = STEEL(q, n); k = bell((q[:, 2] - .35 * q[:, 1]) % .026 - .013, .0022); return r * (1 - .6 * k[:, None]), h - .003 * k, m
    T.put("leg_steel", mesh_of(toe, (-.10, -.375, -.16), (.11, -.24, .02), .0065), lames, 320, .9, key="plate", metal=1.)
def fur_leg(name, scales):
    P = A([(0, .0, 0), (.004, -.100, -.022), (.004, -.175, -.022), (.004, -.262, .030), (.004, -.325, .016)])
    def f(q):
        d = chain(q, P, (.084, .078, .056, .042, .040), .03); d = smin(d, cap(q, (.004, -.336, .008), (.010, -.342, -.080), .036, .030), .02)
        for x in (-.026, .010, .046): d = smin(d, ell(q, (x, -.346, -.106), (.019, .019, .028)), .008)
        return np.maximum(d, -.365 - q[:, 1]) - .003 * noise3(q, .05, 191)
    def paint(q, n): v, h = scaly(q, n, .0115) if scales else fur(q, n, np.tile(A([0, -1., -.1]), (len(q), 1)), L=.026); w = step(.034 - np.abs(q[:, 1] + .275), .004); a, b, _ = webbing(.6, .0075)(q, n); ln = np.clip(np.sin((q[:, 1] + .25 * q[:, 0]) * 2 * np.pi / .015) - .3, 0, 1); toe = bell(np.abs(q[:, 0] - .010) - .018, .0035) * (q[:, 2] < -.075); rgb = grey(v * (1 - .6 * toe)) * (1 - w[:, None]) + a * (.95 - .5 * ln[:, None]) * w[:, None]; rgb, _ = muddy(rgb, rgb, dirt(q + A([0, .365, 0]), .2, .4)); return rgb, h * (1 - w) + (b - .002 * ln) * w, dye(1 - w, 0) + dye(w, 2)
    T.put(name, mesh_of(f, (-.10, -.375, -.15), (.11, .09, .10), .0080), paint, 820, .9, key="skin"); T.put(name, join(*[tube([(x, -.345, -.125), (x, -.346, -.142), (x, -.360, -.154)], [.0075, .0055, .0015], 5) for x in (-.026, .010, .046)]), CLAW, gloss=.15)
    gear(name, block((.004, -.200, -.078), (.030, .046, .009), .006, turn(-.10, 0, 0), .8), bark_paint)
    if not scales: PLANT.append((name, "skin", 36, .050, 0, lambda q, m: np.tile(A([0, -1., 0]), (len(q), 1)), lambda v, m: (v[:, 1] > -.20) & (v[:, 1] < -.06), 34, 1.0))
@piece
def leg_fur(): fur_leg("leg_fur", False)
@piece
def leg_scaly(): fur_leg("leg_scaly", True)
@piece
def tail_thin():
    P, R = A([(0, .02, -.02), (.0, -.06, .06), (.02, -.17, .13), (.06, -.27, .20), (.12, -.32, .30), (.17, -.325, .40)]), (.060, .052, .040, .030, .018, .005); f = lambda q: chain(q, P, R, .03)
    def paint(q, n): u, w = (q[:, 2] - q[:, 1] * .6) / .014, np.arctan2(q[:, 0], q[:, 1] + .3) / .30; k = np.maximum(bell(u - np.round(u), .16), bell(w * 2 + .5 * (np.round(u) % 2) - np.round(w * 2 + .5 * (np.round(u) % 2)), .10)); b = step(np.sin((q[:, 2] - q[:, 1] * .6) * 2 * np.pi / .10) - .3, .2); return grey((.72 + .06 * noise3(q, .02, 195)) * (1 - .4 * k) * (1 - .45 * b)), -.0014 * k, dye(np.ones(len(q)), 0)
    T.put("tail_thin", mesh_of(f, (-.08, -.36, -.09), (.20, .09, .42), .0095), paint, 420, .8, key="skin")

# ================ WORN ON THE HEAD, made to fit the lynx's skull (its middle at y .150, .132 wide, .122 high, .138 deep)
SK = lambda k=0.: (lambda q: ell(q, (0, .150, .005), (.132 + k, .122 + k, .138 + k)))
@piece
def helmet():
    def f(q): o = SK(.022)(q); X = both(q); cut = -(q[:, 1] - (.178 - .045 * step(X[:, 0] - .085, .03) - .020 * step(q[:, 2] - .03, .04))); d = smax(o, cut, .008); rim = np.hypot(cut, o + .003) - .0065; return smax(np.minimum(d, rim), -SK(.010)(q), .003)
    def paint(q, n): v, h = weave(q, n, .8); s = np.clip(bell(q[:, 0], .0024) + bell(np.abs(q[:, 0]) - .080, .0024), 0, 1) * (q[:, 1] > .19); band = step(.010 - np.abs(q[:, 1] - .212), .002) * (np.linalg.norm(q * [1, 0, 1], axis=1) > .12); return grey(v * 1.08 * (1 - .4 * s) * (1 - .45 * band)), h - .002 * s + .003 * band, dye(np.ones(len(q)), 2)
    T.put("helmet", mesh_of(f, (-.18, .10, -.19), (.18, .32, .19), .0085), paint, 900, .95, key="cloth"); gear("helmet", block((0, .222, -.158), (.020, .018, .008), .003, turn(.35, 0, 0)), DARK, metal=1.); g = lambda q: SK(.016)(q)
    for s in (1, -1): T.put("helmet", tube(onto(lambda q: ell(q, (0, .13, -.01), (.142, .13, .135)), curve([(s * .12, .17, -.03), (s * .115, .08, -.045), (s * .05, .015, -.07), (0, .008, -.075)], 9), .003), .0055, 4), LEATHER)
@piece
def beret():
    def f(q): p = q - A([.028, .262, .018]); p = p @ turn(0, 0, .34); d = ell(p, (0, 0, 0), (.158, .036, .150)) - .006 * noise3(q, .06, 201); b = np.maximum(np.abs(SK(.008)(q)) - .005, np.abs(q[:, 1] - .226 + .06 * q[:, 2]) - .013); return smin(d, b, .010)
    def paint(q, n): v = .70 + .10 * noise3(q, .010, 202) + .10 * noise3(q, .05, 203); b = step(.234 - .06 * q[:, 2] - q[:, 1], .003); r, h, _ = BLACK(q, n); return grey(v) * (1 - b[:, None]) + r * b[:, None], .001 * noise3(q, .008, 204), dye(1 - b, 2)
    T.put("beret", mesh_of(f, (-.17, .19, -.17), (.21, .35, .19), .0088), paint, 620, .9, key="cloth"); p = front(lambda q: SK(.012)(q), -.045, .236); gear("beret", block(p + A([0, .012, -.004]), (.014, .018, .003), .003, turn(.2, .3, .785)), BRASS, metal=1.)
@piece
def cap_field():
    def f(q): o = SK(.012)(q); d = smax(o, .196 - q[:, 1], .006); d = smin(d, np.maximum(ell(q, (0, .262, .005), (.128, .024, .132)), -9), .012); pk = np.maximum(np.abs(q[:, 1] - .200 - .5 * (q[:, 2] + .13) + 2.2 * q[:, 0] ** 2) - .0045, np.maximum(np.hypot(q[:, 0] / 1.02, (q[:, 2] + .115) / .84) - .100, q[:, 2] + .105)); return smax(smin(d, pk, .006), -SK(.002)(q), .003)
    def paint(q, n): v, h = weave(q, n, .9); s = np.clip(bell(q[:, 1] - .226, .0022) * (q[:, 2] > -.145) + bell(q[:, 1] - .258, .003), 0, 1); return grey(v * 1.05 * (1 - .45 * s)), h - .0016 * s, dye(np.ones(len(q)), 2)
    T.put("cap_field", mesh_of(f, (-.17, .14, -.23), (.17, .32, .17), .0085), paint, 760, .95, key="cloth")
@piece
def tophat():
    P = [(0, .230), (.0, .232), (.118, .232), (.119, .196), (.170, .203), (.186, .211), (.190, .216), (.186, .219), (.166, .211), (.125, .208), (.121, .216), (.118, .260), (.117, .330), (.124, .392), (.121, .399), (.108, .403), (0, .400)]
    def silk(q, n): a = np.arctan2(q[:, 0], q[:, 2]); s = noise3(np.stack([np.cos(a) * .1, q[:, 1] * .3, np.sin(a) * .1], 1), .009, 211); d = np.clip(noise3(q, .05, 212) - .2, 0, 1); return grey(.34 + .10 * s + .22 * d), .0010 * s, dye(np.ones(len(q)), 2)
    T.put("tophat", turned(P, 24, (1, 1.05)), silk, big=.8, gloss=.10, key="silk"); T.put("tophat", turned([(.1215, .212), (.1235, .214), (.1225, .250), (.1205, .252)], 24, (1, 1.05)), lambda q, n: (grey(.55 + .10 * np.sin(q[:, 1] * 2 * np.pi / .006) + .10 * noise3(q, .02, 213)), 0 * q[:, 0], np.zeros((len(q), 3))), big=.8, glow=.42)
@piece
def glasses():
    g0 = lambda q: ell(q, (0, .135, -.02), (.112, .10, .148)); o = A([(-.036, .020), (0, .025), (.036, .020), (.042, .002), (.030, -.026), (0, -.034), (-.024, -.022), (-.036, 0)]); o = curve(np.vstack([o, o[:1]]), 17)[:-1]
    R = turn(-.10, -.30, 0); c = A([.055, .155, -.163]); L = lambda k, z: A([c + R @ A([x * k, y * k, z + .10 * x * x * 18]) for x, y in o]); mid = lambda z: (c + R @ A([0, 0, z]))[None]; n = len(o); i = np.arange(n); j = (i + 1) % n; v = np.vstack([L(1, 0), mid(-.004)]); f = np.stack([i, j, np.full(n, n)], 1); f = f if (cross(v, f)[:, 2].sum() < 0) else f[:, ::-1]
    T.put("glasses", pair((np.vstack([v, v + A([0, 0, .003])]), np.concatenate([f, f[:, ::-1] + n + 1]))), lambda q, n: (A([.016, .017, .020]) * (1 + 1.5 * np.clip((.16 - q[:, 1]) * 20, 0, 1))[:, None], 0 * q[:, 0], np.zeros((len(q), 3))), big=1., gloss=1.); ringp = np.vstack([L(1.03, -.001), L(1.03, -.001)[:2]]); T.put("glasses", pair(tube(ringp, .0030, 5)), DARK, metal=1.)
    T.put("glasses", tube([(-.020, .166, -.176), (0, .170, -.180), (.020, .166, -.176)], .0032, 5), DARK, metal=1.); T.put("glasses", pair(tube([(.092, .166, -.150), (.128, .170, -.118), (.140, .172, -.02), (.136, .165, .04)], .0032, 5)), DARK, metal=1.)
@piece
def crown():
    """A real one: a heavy band, eight points, red velvet inside, green powder crystals for stones."""
    gold = iron((.52, .38, .15), .7, 215, .35); a = np.linspace(0, 2 * np.pi, 33)[:-1]; pt = np.abs(((a * 8 / (2 * np.pi)) % 1) - .5) * 2; r = 1.06
    ring = lambda R, y: np.stack([np.sin(a) * R, np.broadcast_to(y, a.shape), -np.cos(a) * R * r], 1); P = np.stack([ring(.128, .214), ring(.132, .218), ring(.130, .252), ring(.140, .268 + .062 * pt ** 1.6), ring(.134, .268 + .060 * pt ** 1.6), ring(.124, .252), ring(.122, .214)], 1)
    T.put("crown", grid(P, True, lambda q: (q - A([0, .24, 0])) * [1, .3, 1]), gold, big=1.1, metal=1.); T.put("crown", turned([(.123, .222), (.118, .262), (.080, .296), (0, .304)][::-1][::-1], 20, (1, r)), lambda q, n: (A([.20, .035, .045]) * (.8 + .35 * noise3(q, .01, 216) + .3 * noise3(q, .05, 217))[:, None], .001 * noise3(q, .01, 216), np.zeros((len(q), 3))), big=.8)
    for k in range(8): t = k * np.pi / 4; c = A([np.sin(t) * .133, .235, -np.cos(t) * .133 * r]); gear("crown", block(c, (.010, .012, .007), .004, turn(0, -t, 0), .8), flat((.55, .55, .55)), glow=.6, gloss=.7)
@piece
def goggles():
    g = SK(.020); T.put("goggles", plate(g, np.stack([[(np.sin(t) * .15, .232 + k * .011 + .010 * np.cos(t), -np.cos(t) * .15) for t in np.linspace(0, 2 * np.pi, 24)] for k in (-1, 1)]), .004, .005), STRAPS)
    for s in (1, -1): p = onto(g, [(s * .046, .246, -.2)], .010)[0]; d = grad(g, p[None])[0]; d /= np.linalg.norm(d); sx = np.cross(A([0, 1., 0]), d); sx /= np.linalg.norm(sx); R = np.stack([sx, d, np.cross(sx, d)], 1); T.put("goggles", move(turned([(.036, -.012), (.040, -.010), (.040, .010), (.034, .014), (.032, .010)], 14, (1, .85)), p, R), DARK, metal=1.); T.put("goggles", move(turned([(.034, .010), (.018, .013), (0, .014)], 14, (1, .85)), p, R), flat((.10, .085, .045), .1), gloss=1.)
@piece
def bandage():
    g = SK(.008)
    T.put("bandage", plate(g, np.stack([[(np.sin(t) * .15, .185 + k * .030 + .050 * np.sin(t), -np.cos(t) * .15) for t in np.linspace(0, 2 * np.pi, 24)] for k in (-1, -.3, .4, 1)]), .005, .005), lambda q, n: ((A([.66, .61, .52]) * (.85 + .12 * noise3(q, .02, 221) + .10 * np.sin((q[:, 1] - .33 * q[:, 0]) * 2 * np.pi / .018))[:, None]) * (1 - .45 * step(noise3(q, .05, 222) - .6, .3))[:, None], .0012 * np.sin((q[:, 1] - .33 * q[:, 0]) * 2 * np.pi / .018), np.zeros((len(q), 3))), big=.9)
@piece
def sallet():
    def f(q): o = ell(q, (0, .150, .012), (.158, .150, .170)); X = both(q); cut = .150 + .035 * step(-q[:, 2] - .06, .04) - .055 * step(q[:, 2] - .05, .05) - q[:, 1]; flare = .014 * np.clip((.17 - q[:, 1]) / .05, 0, 1) ** 2; o = o - flare; comb_ = np.maximum(np.abs(q[:, 0]) - .006, ell(q, (0, .150, .020), (1, .172, .182))); d = smax(smin(o, np.maximum(comb_, .22 - q[:, 1]), .012), cut, .005); rim = np.hypot(cut, o + .004) - .0065; return smax(np.minimum(d, rim), -(o + .012), .003)
    def paint(q, n): r, h, m = STEEL(q, n); X = np.abs(q[:, 0]); a = np.arctan2(q[:, 0], -q[:, 2]) / .26; rv = bell(np.hypot((a - np.round(a)) * .04, q[:, 1] - .197), .0048); s = bell(q[:, 1] - .186, .0022); return r * (1 - .5 * s[:, None]) * (1 + .5 * rv[:, None]), h + .004 * rv - .0015 * s, m
    T.put("sallet", mesh_of(f, (-.20, .07, -.20), (.20, .34, .23), .0088), paint, 950, .9, key="plate", metal=1.)
@piece
def kettle():
    P = [(0, .312), (.045, .304), (.092, .278), (.126, .238), (.138, .206), (.140, .196), (.200, .172), (.206, .166), (.200, .164), (.142, .184), (.130, .190), (.118, .230), (.0, .290)]
    def paint(q, n): r, h, m = STEEL(q, n); a = np.arctan2(q[:, 0], -q[:, 2]) / .262; rv = bell(np.hypot((a - np.round(a)) * .037, q[:, 1] - .211), .0048); s = np.clip(bell(q[:, 0], .0030) * (q[:, 1] > .2) + bell(q[:, 2], .0030) * (q[:, 1] > .2), 0, 1); return r * (1 - .5 * s[:, None]) * (1 + .5 * rv[:, None]), h + .004 * rv - .002 * s, m
    T.put("kettle", turned(P[::-1], 24, (1, 1.06)), paint, big=.8, metal=1., key="plate")
@piece
def hood():
    def f(q):
        o = smin(ell(q, (0, .146, .012), (.150, .152, .160)), cap(q, (0, .245, .080), (0, .235, .185), .055, .012), .05); o = smin(o, cap(q * [.86, 1, 1], (0, .060, .022), (0, -.030, .022), .118, .148), .05) - .0045 * noise3(q * [1, .35, 1], .035, 231)
        k = q[:, 1]; cut = -.052 - .42 * np.clip(k - .15, 0, 1) - .9 * np.clip(.045 - k, 0, .07) - q[:, 2]; d = smax(o, cut, .010); return smax(smax(d, -(o + .010), .004), -.055 - k, .008)
    def paint(q, n): v = .60 + .13 * noise3(q * [1, .3, 1], .012, 232) + .12 * noise3(q, .05, 233); a, b = weave(q, n, 1.3); g = step(noise3(q, .045, 234) - .35, .3) * .45; ed = step(.010 - np.abs(q[:, 2] + .048 + .42 * np.clip(q[:, 1] - .15, 0, 1)), .004) * .3; return grey(v * a * 1.35 * (1 - ed)) * (1 - g[:, None]) + A([.17, .21, .09]) * (.8 + .4 * noise3(q, .006, 235))[:, None] * g[:, None], b, dye(1 - g, 2)
    T.put("hood", mesh_of(f, (-.21, -.09, -.19), (.21, .34, .23), .0095), paint, 1050, .8, key="cloth")
@piece
def thorns():
    r = np.random.default_rng(6); g = SK(.012); a = np.linspace(0, 2 * np.pi, 22); T.put("thorns", tube(onto(g, [(np.sin(t) * .15, .222 + .012 * np.sin(4 * t), -np.cos(t) * .15) for t in a], .006), .009, 5), bark_paint); sp = []
    for t in np.linspace(0, 2 * np.pi, 15)[:-1]: b = onto(g, [(np.sin(t) * .15, .224, -np.cos(t) * .15)], .006)[0]; d = A([np.sin(t), r.uniform(.6, 1.6), -np.cos(t)]); sp.append(tube([b, b + d * .022, b + d * .046], [.0075, .005, .001], 5))
    T.put("thorns", join(*sp), bark_paint)

# ================ CARRIED ON THE BODY
@piece
def pack():
    def f(q): d = rbox(q, (0, .585, .205), (.105, .105, .058), .030) - .005 * noise3(q, .06, 241); d = smin(d, rbox(q, (0, .650, .210), (.110, .048, .064), .028), .005); d = smin(d, rbox(both(q), (.108, .545, .200), (.026, .046, .036), .014), .006); return smin(d, rbox(q, (0, .545, .264), (.062, .042, .020), .014), .006)
    def paint(q, n): v, h = weave(q, n, .8); s = np.clip(bell(np.abs(q[:, 0]) - .058, .0085) * (q[:, 2] > .15), 0, 1); return grey(v * (1 - .35 * s)), h + .002 * s, dye(np.ones(len(q)), 2)
    T.put("pack", mesh_of(f, (-.15, .45, .12), (.15, .73, .30), .0095), paint, 620, .75, key="cloth"); m = turned([(0, -.150), (.030, -.150), (.044, -.146), (.047, 0), (.044, .146), (.030, .150), (0, .150)], 12)
    def roll(q, n): v, h = weave(q, n, .8); w = np.hypot(q[:, 1] - .742, q[:, 2] - .200); a = np.arctan2(q[:, 1] - .742, q[:, 2] - .2); s = np.clip(bell((w - a * .0018) % .011 - .0055, .0022) * (np.abs(n[:, 0]) > .7) + bell(np.abs(q[:, 0]) - .075, .008) * (np.abs(n[:, 0]) < .7), 0, 1); return A([.40, .36, .27]) * (v * 1.25 * (1 - .5 * s))[:, None], h, np.zeros((len(q), 3))
    T.put("pack", move(m, (0, .742, .200), turn(0, 0, np.pi / 2)), roll, big=.7)
    for s in (1, -1): T.put("pack", tube(curve([(s * .085, .700, .150), (s * .105, .735, .02), (s * .112, .690, -.110), (s * .118, .60, -.175)], 9), .010, 4), STRAPS)
@piece
def radio():
    gear("radio", block((0, .590, .205), (.082, .105, .044), .010), DARK, big=.8); gear("radio", block((0, .702, .205), (.076, .010, .038), .004), flat((.09, .10, .09))); T.put("radio", tube([(.062, .70, .215), (.064, .90, .225), (.070, 1.10, .260)], [.005, .0035, .0016], 5), flat((.045, .045, .05)))
    for x in (-.045, -.015): T.put("radio", move(turned([(0, 0), (.010, 0), (.010, .012), (0, .014)], 8), (x, .710, .205)), BLACK)
    gear("radio", block((.030, .716, .205), (.014, .008, .010), .003), flat((.5, .5, .5)), glow=.7); gear("radio", block((-.092, .600, .205), (.016, .050, .022), .008), BLACK); T.put("radio", tube(curve([(-.092, .55, .21), (-.12, .50, .20), (-.07, .47, .21), (-.04, .50, .245)], 12), .0045, 4), BLACK)
    for s in (1, -1): T.put("radio", tube(curve([(s * .070, .690, .165), (s * .100, .735, .02), (s * .112, .690, -.110), (s * .118, .60, -.175)], 9), .010, 4), STRAPS)
@piece
def crystals():
    r = np.random.default_rng(12)
    def cr(q, n): return grey(.42 + .25 * noise3(q, .02, 251) + .30 * np.clip(n[:, 1], 0, 1)), 0 * q[:, 0], np.zeros((len(q), 3))
    for b, d, L, w in (((.150, .690, .060), (.55, 1, .45), .115, .021), ((.125, .690, .085), (.10, 1, .75), .080, .017), ((.175, .670, .040), (1.1, .9, .1), .075, .015), ((.095, .660, .125), (.05, .6, 1.), .090, .018), ((.060, .600, .140), (-.1, .45, 1), .065, .014), ((.165, .655, .085), (.9, .5, .9), .060, .013)):
        d = A(d) / np.linalg.norm(d); s = np.cross(d, A([.3, .1, 1.])); s /= np.linalg.norm(s); t = np.cross(d, s); a = np.arange(6) * np.pi / 3 + r.uniform(0, 1); o = np.cos(a)[:, None] * s + np.sin(a)[:, None] * t; gear("crystals", hull(np.vstack([A(b) - d * .02 + o * w * .9, A(b) + d * L * .68 + o * w, [A(b) + d * L + s * w * .3]])), cr, 20, glow=.85, big=.6)
@piece
def flasks():  # a bandolier of powder, and a satchel of it
    g = lambda q: barrel(JACKET)(q) - .022; T.put("flasks", strap(g, [(.120, .690, -.10), (.02, .57, -.2), (-.120, .440, -.18)], .036, .004, .007, 14), LEATHER); T.put("flasks", strap(g, [(.120, .690, .12), (.02, .57, .2), (-.120, .440, .18)], .036, .004, .007, 14), LEATHER)
    for t in np.linspace(.12, .84, 5):
        p = onto(g, [(.120 - .24 * t, .690 - .25 * t, -.2)], .018)[0]; R = turn(0, 0, -.76) @ turn(-.15, 0, 0); T.put("flasks", move(turned([(0, -.028), (.011, -.026), (.012, .014), (.006, .020)], 8), p, R), flat((.55, .55, .55)), glow=.75, gloss=.6); T.put("flasks", move(turned([(.0065, .018), (.0085, .019), (.0085, .030), (0, .031)], 8), p, R), BRASS, metal=1.)
    gear("flasks", block((-.205, .400, .010), (.030, .062, .066), .012, turn(0, 0, .08), .95), LEATHER); gear("flasks", block((-.216, .432, .010), (.026, .034, .070), .008, turn(0, 0, .08)), LEATHER)
@piece
def cape():
    t = np.linspace(-1, 1, 15); y = np.linspace(0, 1, 9); P = A([[(np.sin(a * 1.75) * (.150 + .085 * k + .012 * np.sin(a * 11) * k), .728 - .545 * k - .012 * np.cos(a * 1.75), .030 + np.cos(a * 1.75) * (.120 + .110 * k) + .016 * np.sin(a * 11 + 1) * k) for k in y] for a in t])
    def paint(q, n): v, h = weave(q, n, 1.1); e = step(.200 - q[:, 1] + .010 * noise3(q, .03, 261), .006); ins = step(-(n * A([0, 0, 1.]) * 1.).sum(1) - (n[:, 0] * np.sign(q[:, 0]) * .6), .4); k = np.clip(e * .5, 0, 1); return grey(v * (1 - k)), h, dye(np.ones(len(q)), 2)
    m = shell(P, .007, out=lambda q: q - A([0, 0, -.05]) - q * [0, 1, 0]); T.put("cape", m, paint, big=.7, inside=.4, key="cloth"); T.put("cape", tube(curve([(-.125, .715, -.05), (-.06, .690, -.150), (.06, .690, -.150), (.125, .715, -.05)], 11), .006, 5), BRASS, metal=1.)
@piece
def medals():
    g = lambda q: barrel(JACKET)(q) - .014
    for i in range(3): p = onto(g, [(.070 + i * .024, .632 - .004 * i, -.25)], .006)[0]; gear("medals", block(p, (.010, .014, .003), .0015, turn(-.2, -.25, 0)), flat([(.36, .09, .08), (.12, .16, .32), (.42, .36, .12)][i], .2)); T.put("medals", move(turned([(0, -.002), (.0115, -.002), (.0115, .002), (0, .004)], 8), p + A([0, -.027, -.002]), turn(-np.pi / 2 - .2, 0, 0)), BRASS, metal=1.)
    p = onto(g, [(0, .655, -.25)], .008)[0]; s = [hull([p + turn(0, 0, a) @ A(v) for v in ((-.006, .006, 0), (.006, .006, 0), (.011, .026, 0), (-.011, .026, 0), (0, .015, -.006), (0, .012, .004))]) for a in np.arange(4) * np.pi / 2]; gear("medals", join(*s), BRASS, metal=1.)
@piece
def fangs():  # a collar of teeth, for the Beasts
    a = np.linspace(-2.1, 2.1, 15); g = lambda q: barrel(JACKET)(q) - .030; T.put("fangs", tube(onto(g, [(np.sin(t) * .15, .690 - .045 * np.cos(t), -np.cos(t) * .13) for t in a], .004), .008, 5), LEATHER); f_ = []
    for t in a[1:-1]: b = onto(g, [(np.sin(t) * .15, .690 - .045 * np.cos(t), -np.cos(t) * .13)], .008)[0]; d = A([np.sin(t) * .35, -1, -np.cos(t) * .35]); L = .050 - .010 * abs(t); f_.append(tube([b, b + d * L * .5 - A([0, 0, .004]), b + d * L], [.0085, .0062, .001], 5))
    T.put("fangs", join(*f_), lambda q, n: (A([.70, .62, .46]) * (.9 + .15 * noise3(q, .012, 271))[:, None], 0 * q[:, 0], np.zeros((len(q), 3))), gloss=.12)

# ================ IN THE PAWS. The fist closes round FIST; ahead is -z
def held(part, m, paint, **k): T.put(part, (m[0] + FIST, m[1]), paint, **k)
def ahead(m): return move(m, rot=A([[1, 0, 0], [0, 0, 1], [0, -1, 0]]))  # what stood up now points ahead
def haft(part, a, b, r, paint, n=8): held(part, ahead(turned([(0, a), (r, a + .002), (r * 1.05, (a + b) / 2), (r, b - .002), (0, b)], n)), paint)
WOOD = plain(lambda q, n: (A([.34, .235, .145]) * (1 + .30 * noise3(q * [1, 1, .15], .008, 281) + .15 * noise3(q, .04, 282))[:, None], .0010 * noise3(q * [1, 1, .15], .008, 281), np.zeros((len(q), 3))))
def edge(part, out, thick, paint=STEEL, z=0., **k):
    """A blade cut from an outline of (ahead, up), thickest down the middle."""
    o = A(out, float); c = o.mean(0); side = np.stack([np.zeros(len(o)), o[:, 1], -o[:, 0]], 1); inn = c + (o - c) * .80; I = np.stack([np.zeros(len(o)), inn[:, 1], -inn[:, 0]], 1); n = len(o); i = np.arange(n); j = (i + 1) % n; import armkit; e = armkit.ears(inn)
    v = np.vstack([side, I + A([thick / 2, 0, 0]), I - A([thick / 2, 0, 0])]); f = np.concatenate([np.stack([i, j, i + n], 1), np.stack([j, j + n, i + n], 1), np.stack([j, i, i + 2 * n], 1), np.stack([j, i + 2 * n, j + 2 * n], 1), e + n, e[:, ::-1] + 2 * n]); t = v[f]
    if np.einsum("ij,ij->i", t[:, 0] - v.mean(0), np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])).sum() < 0: f = f[:, ::-1]
    gear(part, (v + FIST + A([z, 0, 0]), f), paint, 25, metal=1., **k)
@piece
def baton():
    haft("baton", -.055, .070, .0135, BLACK); held("baton", ahead(turned([(.013, .066), (.018, .068), (.018, .076), (.0095, .080), (.0095, .190), (.0080, .192), (.0080, .300), (.0125, .303), (.0125, .322), (0, .328)], 9)), DARK, metal=1.); held("baton", ahead(turned([(.0090, .215), (.0108, .217), (.0108, .285), (.0090, .287)], 9)), flat((.5, .5, .5)), glow=.8)
@piece
def machete(): haft("machete", -.060, .052, .0135, WOOD); edge("machete", [(.045, -.016), (.050, .016), (.16, .022), (.29, .028), (.345, .020), (.355, -.004), (.31, -.030), (.22, -.030), (.10, -.020)], .008); gear("machete", (block((0, 0, -.052), (.012, .022, .005), .003)[0] + FIST, block((0, 0, -.052), (.012, .022, .005), .003)[1]), DARK, metal=1.)
@piece
def spade(): haft("spade", -.090, .235, .0120, WOOD); edge("spade", [(.215, -.046), (.215, .046), (.300, .052), (.365, .030), (.390, 0), (.365, -.030), (.300, -.052)], .009, DARK); held("spade", ahead(turned([(.0125, .180), (.0165, .182), (.0165, .225), (.0125, .240)], 8)), DARK, metal=1.); held("spade", tube([(0, -.030, .092), (0, .030, .092)], .010, 6), WOOD)
@piece
def mace():
    haft("mace", -.070, .230, .0115, LEATHER); held("mace", ahead(turned([(0, .215), (.018, .218), (.022, .250), (.018, .305), (.006, .318), (0, .335)], 10)), STEEL, metal=1.)
    for a in np.arange(6) * np.pi / 3: h = hull([turn(0, 0, a) @ A(p) for p in ((.012, .003, -.225), (.012, -.003, -.225), (.046, .0025, -.250), (.046, -.0025, -.250), (.050, .002, -.275), (.050, -.002, -.275), (.014, .003, -.310), (.014, -.003, -.310))]); gear("mace", (h[0] + FIST, h[1]), STEEL, 25, metal=1.)
@piece
def sword(): haft("sword", -.070, .048, .0125, LEATHER); held("sword", ahead(turned([(0, -.094), (.015, -.090), (.018, -.080), (.012, -.070), (0, -.068)], 9)), BRASS, metal=1.); edge("sword", [(.045, -.017), (.045, .017), (.20, .015), (.35, .012), (.410, 0), (.35, -.012), (.20, -.015)], .009); gear("sword", (block((0, 0, -.048), (.009, .062, .008), .003)[0] + FIST, block((0, 0, -.048), (.009, .062, .008), .003)[1]), STEEL, metal=1.)
@piece
def club():
    pr = [(0, -.080), (.013, -.078), (.0125, .05), (.017, .13), (.030, .21), (.038, .27), (.034, .33), (.018, .352), (0, .355)]; m = ahead(turned(pr, 9)); m = (m[0] + .005 * noise3(m[0], .06, 291)[:, None] * [1, 1, 0], m[1]); held("club", m, bark_paint); r = np.random.default_rng(2); s = []
    for i in range(12): a, z = i * 2.4, .185 + .013 * i; d = A([np.cos(a), np.sin(a), -.25]); R = np.interp(z, [.13, .21, .27, .34], [.015, .027, .035, .026]); s.append(tube([d * [R, R, 0] + A([0, 0, -z]), d * [R + .016, R + .016, 1] * [1, 1, .016] + A([0, 0, -z]), d * [R + .036, R + .036, 1] * [1, 1, .03] + A([0, 0, -z - .006])], [.0085, .005, .001], 5))
    held("club", join(*s), flat((.20, .15, .10), .4))
@piece
def sickle(): haft("sickle", -.070, .115, .0130, bark_paint); a = np.linspace(np.radians(200), np.radians(20), 12); o = np.stack([.205 + .105 * np.cos(a), .035 + .100 * np.sin(a)], 1); i = np.stack([.205 + .105 * np.cos(a[::-1]) * .80, .020 + .100 * np.sin(a[::-1]) * .72], 1); edge("sickle", np.vstack([o, i]), .009, iron((.27, .28, .27), .9, 292, .5)); held("sickle", ahead(turned([(.013, .085), (.0175, .087), (.0175, .112), (.013, .114)], 7)), flat((.30, .25, .15), .3))
@piece
def flask(): held("flask", move(turned([(0, -.052), (.026, -.050), (.033, -.030), (.033, -.010), (.014, .018), (.012, .040)], 10), (-.004, .012, -.030)), flat((.55, .55, .55)), glow=.95, gloss=.8); held("flask", move(turned([(.012, .036), (.016, .038), (.016, .052), (0, .054)], 8), (-.004, .012, -.030)), BRASS, metal=1.)

# ================ SHIELDS, held across the body: stood where the body's feet are
def board(part, cx, cy, w, h, curve_, z, paint, shape, thick=.012, **k):
    u, t = np.linspace(-1, 1, 9), np.linspace(0, 1, 11); P = A([[(cx + a * w * shape(b), cy + h * (1 - 2 * b), z + curve_ * (a * shape(b)) ** 2) for b in t] for a in u]); T.put(part, shell(P, thick, out=lambda q: np.tile(A([0, 0, -1.]), (len(q), 1))), paint, big=.8, inside=.5, **k)
@piece
def shield_riot():
    def paint(q, n): r, h, m = iron((.095, .10, .105), 1.4, 301)(q, n); X = np.abs(q[:, 0] + .085); e = step(np.maximum(X - .140, np.abs(q[:, 1] - .460) - .262), .003); hz = step(.022 - np.abs(q[:, 1] - .335), .002) * (n[:, 2] < 0) * step(np.sin((q[:, 0] + q[:, 1]) * 2 * np.pi / .055), .1); r = r * (1 + .8 * e[:, None]); return r * (1 - .75 * hz[:, None]) + A([.42, .33, .10]) * .75 * hz[:, None], h + .003 * e, m
    board("shield_riot", -.085, .460, .150, .275, .060, -.262, paint, lambda b: np.interp(b, [0, .06, .94, 1], [.90, 1, 1, .90]), metal=1.); gear("shield_riot", block((-.085, .625, -.262), (.078, .026, .006), .003), flat((.05, .065, .07)), gloss=1.)
@piece
def shield_steel():
    def paint(q, n): r, h, m = iron((.32, .335, .355), .8, 311, .4)(q, n); w = .160 * np.interp((.735 - q[:, 1]) / .55, [0, .08, .45, .8, 1], [.94, 1, .92, .52, .03]); e = step(np.abs(q[:, 0] + .080) - w + .016, .003); rib = bell(q[:, 0] + .080, .006) + bell(q[:, 1] - .56, .006); fr = n[:, 2] < 0; fld = ((q[:, 0] + .080) * (q[:, 1] - .56) > 0) * fr * (1 - e) * .8; r = r * (1 - fld[:, None]) + grey(.42 + .12 * noise3(q, .03, 312)) * fld[:, None]; return r * (1 + .3 * e[:, None]) * (1 - .3 * np.clip(rib, 0, 1)[:, None]), h + .003 * e + .003 * rib, dye(fld, 2)
    board("shield_steel", -.080, .460, .160, .275, .070, -.268, paint, lambda b: np.interp(b, [0, .08, .45, .8, 1], [.94, 1, .92, .52, .03]), .013, metal=.8); T.put("shield_steel", move(turned([(.044, 0), (.038, .012), (.020, .026), (0, .030)], 12), (-.080, .560, -.268), A([[1, 0, 0], [0, 0, 1], [0, -1, 0]])), STEEL, metal=1.)
@piece
def shield_bark():
    r = np.random.default_rng(21)
    for i, x in enumerate(np.linspace(-.205, .045, 5)): h = .245 + r.uniform(-.03, .03) - .05 * abs(i - 2); gear("shield_bark", block((x, .455 + r.uniform(-.015, .015), -.268 + .018 * abs(i - 2)), (.0345, h, .013), .009, turn(0, (i - 2) * -.16, r.uniform(-.03, .03)), r.uniform(.8, .95)), bark_paint, big=.8)
    for y in (.570, .340): T.put("shield_bark", tube([(-.245, y, -.245), (-.16, y + .012, -.283), (-.08, y, -.290), (0, y - .010, -.283), (.085, y, -.245)], .0095, 5), flat((.32, .26, .15), .35))

for m in MAKE:
    if not ONLY or m.__name__ in ONLY: print(m.__name__); m()
T.slim(); print("painting"); T.paint()
N1 = ((.10, .10, .10), (.60, .60, .60), (1., 1., 1.))
T.bunches(0, [N1], length=(60, 100), width=(2.6, 3.9), curl=.08); T.bunches(1, [N1], length=(54, 92), width=(2.6, 3.9), curl=.08, seed=8)
CELLS = [[(4 + i * 120, FULL + 6 + s * 124) for i in range(17)] for s in (0, 1)]
for part, key, n, size, slot, flow, where, seed, flat_, *crown in PLANT:
    if part not in T.at: continue
    T.plant(part, key, n, size, CELLS[slot], flow, where, seed=seed, flat=flat_ * .62, aspect=.50)
    if crown: T.tufts[-1] = (part + "_crown",) + T.tufts[-1][1:]
T.write()
