#!/usr/bin/env python3
"""Makes Waddle, a little penguin from Phillip Island, from the photos of the real toy (photos/waddle/front, side, back).
    python3 models_src/waddle_finish.py    -> game/models/parts/waddle_toy.glb, waddle_skin.webp, waddle_bump.webp
pip.gd moves him, and holds the numbers for where his parts join."""
from toykit import *
C = consts("pip.gd")
AT = {"body": np.zeros(3), "beak": np.zeros(3), "arm": C("ARM_AT"), "leg": C("LEG_AT")}
REST = {"arm": turn(0, 0, .35)}
T = Toy("waddle", AT, REST, split=("arm", "leg"), loose={"body": "arm", "arm": "body"})
F, D, B = photo("waddle/front.jpg"), photo("waddle/side.jpg"), photo("waddle/back.jpg")
dF, dD, dB = (detail(i, 18) for i in (F, D, B))
fF, fD = detail(F, 7), detail(D, 7)
S = 1000.0
CREAM = tile([(dF, (540, 1250, 920, 1500), 1.1), (dF, (590, 880, 830, 1090), 1.1)], patch=44, seed=1, hard=.55, mirror=False)
NAVY = tile([(dB, (600, 1130, 880, 1500), 1.15), (dD, (500, 1100, 620, 1420), 1.15), (dD, (590, 860, 730, 1010), 1.15)], patch=42, seed=2, hard=.6)
FELT = tile([(fF, (850, 1580, 950, 1680), 1.0), (fF, (655, 775, 735, 845), 1.1)], patch=30, count=1400, seed=3, hard=.2)
C_CREAM = ((.60, .555, .480), (.880, .860, .810), (.985, .970, .935))
C_NAVY = ((.010, .014, .032), (.050, .067, .125), (.160, .190, .280))
C_TAN = ((.52, .425, .315), (.715, .610, .475), (.82, .725, .59))

# his outline, measured off the front and side pictures: height, half his width, front, back
OUT_ = A([(.016, .120, -.150, .170), (.035, .182, -.196, .215), (.08, .222, -.222, .244), (.16, .246, -.238, .262), (.26, .262, -.250, .264), (.36, .262, -.254, .254), (.46, .246, -.248, .232),
          (.55, .218, -.238, .204), (.63, .186, -.232, .170), (.70, .166, -.238, .140), (.76, .154, -.248, .122), (.80, .146, -.250, .110), (.84, .136, -.232, .100), (.87, .127, -.212, .090), (.92, .108, -.196, .060), (.955, .084, -.168, .022), (.982, .046, -.122, -.026)])
from scipy.interpolate import PchipInterpolator
WIDE, FRONT, BACK = (PchipInterpolator(OUT_[:, 0], OUT_[:, i], extrapolate=True) for i in (1, 2, 3))
def body(q):
    x, y, z = q.T; yy = np.clip(y, .016, .982)
    w, a, b = WIDE(yy), FRONT(yy), BACK(yy)
    d, c = (b - a) / 2, (a + b) / 2
    p = 2.15
    s = (np.abs(x / w) ** p + np.abs((z - c) / d) ** p) ** (1 / p)
    f = (s - 1) * np.minimum(w, d) * .8
    out = np.maximum(np.maximum(.016 - y, y - .982), 0)
    f = np.where(out > 0, np.hypot(np.maximum(f, 0), out), f)
    for h in (1, -1): f = smin(f, ell(q, (h * .125, .058, -.150), (.088, .056, .078)), .022)  # his haunches, over each foot
    # the seam where navy meets cream pulls in a little
    return f + .0050 * np.exp(-(seam(q) / .010) ** 2) - lumps(q, 11, .9)
SY = A([-.02, .005, .025, .06, .10, .16, .28, .40, .53, .574, .631, .677, .723, .758, .786, .832, .86])
SZ = A([-.10, -.10, -.10, -.10, -.108, -.120, -.132, -.138, -.142, -.150, -.134, -.108, -.106, -.123, -.152, -.215, -.32])
def seam(q):  # underneath, the cream runs back to a blunt point between two wings of navy
    side = np.interp(q[:, 1], SY, SZ); under = np.interp(np.abs(q[:, 0]), [0, .037, .141, .229, .28], [.156, .148, .035, -.100, -.17]); k = np.clip((.085 - q[:, 1]) / .05, 0, 1)
    return side * (1 - k) + under * k - q[:, 2]  # > 0 on the cream
def flipper(q):
    """A paddle: broad front to back, thin side to side, curving in towards the tip."""
    x, y, z = q.T; t = np.clip(-y / .385, 0, 1)
    wide = np.interp(t, [0, .12, .35, .6, .8, .92, 1], [.050, .066, .088, .100, .092, .066, .03])
    mid = np.interp(t, [0, .3, .7, 1], [0, -.004, -.004, .016]); bow = .030 * np.sin(np.pi * np.clip(t * .8 + .05, 0, 1)) - .035 * t ** 3
    thick = np.interp(t, [0, .3, .8, 1], [.036, .026, .021, .014])
    a, b = (x - bow) / thick, (z - mid) / wide
    r = (np.abs(a) ** 2.2 + np.abs(b) ** 2.6) ** (1 / 2.3)
    f = (r - 1) * thick * .8
    out = np.maximum(np.maximum(-.385 - y, y - .03), 0)
    return np.where(out > 0, np.hypot(np.maximum(f, 0), out), f) - lumps(q + AT["arm"], 51, .5)
TOES = A([(-.030, .045), (-.052, -.040), (-.066, -.098), (-.018, -.150), (.030, -.142), (.068, -.086), (.046, -.030), (.030, .045)])  # cut from felt: five-sided, its point ahead
def toes(v): a = .42; return v[:, 0] * np.cos(a) + v[:, 2] * np.sin(a), -v[:, 0] * np.sin(a) + v[:, 2] * np.cos(a)
def grooves(x, z): return sum(np.exp(-((x - s * (.012 + .16 * np.clip(-z, 0, 1))) / w) ** 2) for s, w in ((-1, .0040), (1, .0040))) * (z < -.020)
def foot(q):
    x, z = toes(q); p = np.stack([x, z], 1); d = np.full(len(q), 1e9); inside = np.zeros(len(q), bool)
    for i in range(len(TOES)):
        a, b = TOES[i], TOES[(i + 1) % len(TOES)]; e = b - a; w = p - a; t = np.clip(w @ e / (e @ e), 0, 1); d = np.minimum(d, np.hypot(*(w - t[:, None] * e).T))
        c = ((a[1] <= z) != (b[1] <= z)) & (x < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1] + 1e-12) + a[0]); inside ^= c
    d = np.where(inside, -d, d) + .012; puff = .0115 + .0045 * np.clip(-d / .03, 0, 1) - .0050 * grooves(x, z)
    y = np.abs(q[:, 1] + .004 - .06 * np.clip(-z - .06, 0, 1) ** 1.3) - puff + .009
    return np.hypot(np.maximum(d, 0), np.maximum(y, 0)) + np.minimum(np.maximum(d, y), 0) - .010 - .0010 * noise3(q, .03, 61)
def beak(q):  # short, blunt and stuffed: its tip is all tan
    t = np.clip((-.185 - q[:, 2]) / .145, 0, 1)
    cy = np.interp(t, [0, .3, .7, 1], [.859, .861, .866, .869]); h = np.interp(t, [0, .3, .6, .8, .92, 1], [.060, .057, .047, .037, .028, .016]); w = np.interp(t, [0, .3, .6, .8, .92, 1], [.084, .073, .053, .039, .029, .016])
    s = np.sqrt(((q[:, 0] + .010 * t ** 2) / w) ** 2 + ((q[:, 1] - cy) / h) ** 2); f = (s - 1) * np.minimum(w, h) * .8
    out = np.maximum(np.maximum(-.328 - q[:, 2], q[:, 2] + .165), 0)
    d = q[:, 1] - lip(q)
    return np.where(out > 0, np.hypot(np.maximum(f, 0), out), f) + .0022 * np.exp(-(d / .004) ** 2) - .0016 * noise3(q, .04, 71)
def lip(q):
    t = np.clip((-.185 - q[:, 2]) / .145, 0, 1); return .834 + .050 * t
WORDS = (560, 1118, 880, 1250)
lum = cv2.cvtColor(F, cv2.COLOR_BGR2GRAY).astype(np.float32) / 255
def cloth(key):
    def paint(v, n):
        q = v + AT[key]
        tn, tc = wrap(NAVY, q, n, S) * .50, wrap(CREAM, q, n, S * 1.15) * .46
        navy = ramp(tn, *C_NAVY) * (1 + .10 * noise3(q, .10, 94))[:, None]
        if key == "arm":  # tan lining on the inside, set in from the edge
            t = np.clip(-v[:, 1] / .385, 0, 1); wide = np.interp(t, [0, .12, .35, .6, .8, .92, 1], [.050, .066, .088, .100, .092, .066, .03])
            mid = np.interp(t, [0, .3, .7, 1], [0, -.004, -.004, .016])
            d = np.minimum((1 - np.abs((v[:, 2] - mid) / wide)) * wide - .022, np.minimum(-v[:, 1] - .03, v[:, 1] + .362))
            on = np.clip((d + tn * .004) / .003 + .5, 0, 1) * np.clip((-n[:, 0] - .1) / .2, 0, 1)
            k = wrap(FELT, q, n, S) * .26; tan = ramp(k, *C_TAN) * .95
            edge = 1 - .35 * np.exp(-((d + .002) / .004) ** 2) * (n[:, 0] < 0)
            return (navy * (1 - on[:, None]) + tan * on[:, None]) * edge[:, None], tn * .0062 * (1 - on) + k * .0004
        s = seam(q)
        on = np.clip((s + tn * .006) / .0020 + .5, 0, 1)
        cream = ramp(tc, *C_CREAM) * (1 + .04 * noise3(q, .10, 95))[:, None]
        x, y = 716 - q[:, 0] * 900, 1595 - q[:, 1] * 900  # his front, as the picture shows it
        w = np.clip((-n[:, 2] - .55) / .25, 0, 1) * np.clip((q[:, 1] - .12) / .05, 0, 1) * np.clip((.78 - q[:, 1]) / .03, 0, 1) * np.clip((s - .02) / .03, 0, 1)
        box = np.clip((x - WORDS[0]) / 12, 0, 1) * np.clip((WORDS[2] - x) / 12, 0, 1) * np.clip((y - WORDS[1]) / 8, 0, 1) * np.clip((WORDS[3] - y) / 8, 0, 1)
        ink = np.clip((.50 - look(lum, x, y)) / .20, 0, 1) * box * np.clip((-n[:, 2] - .3) / .2, 0, 1)
        t2 = np.clip(look(dF, x, y) / .13 * .44, -1.2, 1.2) * (1 - box) + tc * box
        cream = cream * (1 - w[:, None]) + ramp(t2, *C_CREAM) * w[:, None]
        cream = cream * (1 - ink[:, None]) + A([.055, .055, .075]) * ink[:, None]
        dark = 1 - .30 * np.exp(-((s - .002) / .005) ** 2) * on
        return (navy + (cream * dark[:, None] - navy) * on[:, None]), (tn * (1 - on) + (tc * (1 - w) + t2 * w) * on) * .0062 - .002 * ink
    return paint
def feet(v, n):
    q = v + AT["leg"]; k = wrap(FELT, q, n, S) * .30
    x, z = toes(v); g = np.clip(grooves(x, z), 0, 1) ** 3
    return ramp(k, *C_TAN) * (1 - .42 * g)[:, None], k * .0005 - .0015 * g
def bill(v, n):
    k = wrap(FELT, v, n, S) * .30; d = v[:, 1] - lip(v)
    top = np.clip(d / .0016 + .5, 0, 1)[:, None]; rib = np.sin((v[:, 1] * .9 - v[:, 2] * .45) * 2 * np.pi / .0052 + noise3(v, .02, 72) * .5) * (1 - top[:, 0]) * np.clip(1.2 - np.abs(n[:, 2]) * .3, 0, 1); k = k * .7 + rib * .16  # a fine knit
    black = ramp(k, (.012, .012, .016), (.050, .050, .060), (.11, .11, .125))
    return (ramp(k, *C_TAN) * (1 - top) + black * top) * (1 - .3 * np.exp(-(d / .003) ** 2))[:, None], k * .0004 + rib * .0004 - .0012 * np.exp(-(d / .002) ** 2)

T.add("body", mesh_of(body, (-.30, -.03, -.30), (.30, 1.03, .31), .0215), cloth("body"), key="cloth", big=lambda a: 1.15 if a == 5 else 1.0)
T.add("beak", mesh_of(beak, (-.11, .77, -.36), (.11, .96, -.13), .0105), bill, big=1.3)
T.add("arm", mesh_of(flipper, (-.08, -.42, -.13), (.09, .06, .13), .0145), cloth("arm"), key="cloth")
T.add("leg", mesh_of(foot, (-.14, -.05, -.19), (.16, .05, .10), .0092), feet)
print("painting"); T.paint()
navy = T.bunches(0, [C_NAVY], length=(24, 42), width=(9.0, 12.0), curl=1.0)
cream = T.bunches(1, [C_CREAM], length=(28, 48), width=(8.5, 11.5), curl=.9, seed=8)
flow = lambda q, n: A([0, -1., 0]) + (q - A([0, .9, -.30])) * np.clip((q[:, 1:2] - .72) / .1, 0, 1) * 7
words = lambda v: (np.abs(v[:, 0]) < .185) & (v[:, 1] > .375) & (v[:, 1] < .535) & (v[:, 2] < -.1)
T.plant("body", "cloth", 1250, .027, navy, flow, lambda v, m: (seam(v) < -.004) & (np.linalg.norm(np.abs(v) * [1, 1, 0] + v * [0, 0, 1] - A([.130, .858, -.062]), axis=1) > .0365), flat=.8, aspect=.55)
T.plant("body", "cloth", 760, .027, cream, flow, lambda v, m: (seam(v) > .004) & ~words(v) & (v[:, 1] > .008), flat=.7, aspect=.55, seed=12)
clear = lambda v: look(cv2.erode(cv2.GaussianBlur(lum, (0, 0), 1.5), np.ones((13, 13))), 716 - v[:, 0] * 900, 1595 - v[:, 1] * 900) > .47
T.plant("body", "cloth", 150, .022, cream, flow, lambda v, m: words(v) & clear(v), flat=.6, aspect=.55, seed=13)
T.plant("arm", "cloth", 230, .025, navy, lambda q, n: np.tile(A([0, -1., 0]), (len(q), 1)), lambda v, m: m[:, 0] > -.15, flat=.8, aspect=.55)
T.write()
