#!/usr/bin/env python3
"""Makes Paddington from the photos of the real toy (photos/paddington, and the tag off photos/waddle/back.jpg).
    python3 models_src/paddington_finish.py    -> game/models/parts/paddington_toy.glb, paddington_skin.webp, paddington_bump.webp
bruin.gd moves him, and holds the numbers for where his parts join."""
from toykit import *
C = consts("bruin.gd")
AT = {"body": np.zeros(3), "head": C("HEAD_AT"), "hat": C("HEAD_AT"), "arm": C("ARM_AT"), "leg": C("LEG_AT"), "tag": C("TAG")}
T = Toy("paddington", AT, {"arm": turn(0, 0, .35)}, split=("arm", "leg"), loose={"body": "arm", "arm": "body"})

# ---------- cloth, off the pictures
F, B, SA, WB = photo("paddington/front.jpg"), photo("paddington/back.jpg"), photo("paddington/side_a.jpg"), photo("waddle/back.jpg")
dF, dB, dA, dW = (detail(i, 24) for i in (F, B, SA, WB))
fF, fB, fA, fW = (detail(i, 7) for i in (F, B, SA, WB))  # finer still, for cloth that is all one colour
S = 1370.0
FUR = tile([(dW, (1240, 1150, 1420, 1330), 1), (dW, (1330, 1160, 1450, 1360), 1), (dA, (640, 1240, 800, 1420), 1.05), (dF, (610, 1420, 750, 1540), 1.35), (dF, (820, 1420, 960, 1530), 1.35)], patch=42, seed=1, hard=.6)
BLUE = tile([(fB, (470, 1240, 900, 1520), 1.3), (fF, (560, 1180, 760, 1310), 1.35), (fW, (1210, 890, 1440, 1060), 1)], patch=44, seed=2, hard=.3)
RED = tile([(fB, (480, 700, 660, 830), 1.3), (fB, (460, 880, 660, 990), 1.3), (fA, (520, 680, 680, 800), 1.05)], patch=44, seed=3, hard=.3)
CFUR = ((.50, .340, .215), (.770, .600, .435), (.895, .755, .600))
CBLUE = ((.020, .150, .330), (.060, .300, .560), (.165, .420, .690))
CRED = ((.34, .008, .035), (.560, .040, .085), (.70, .140, .175))
CTAN = ((.42, .345, .25), (.60, .505, .375), (.70, .605, .47))

# where things are in the front photo, and the way from there to him
def from_front(px, py): return -(A(px, float) - 757) / 1050, .742 - (A(py, float) - 682) / 1290
MOUTH = curve(np.stack(from_front([682, 700, 725, 757, 790, 812, 826], [780, 793, 806, 812, 806, 795, 783]), 1))
CHIN = curve(np.stack(from_front([748, 746, 744, 744], [812, 830, 850, 868]), 1))
BROW = [curve(np.stack(from_front(*p), 1)) for p in (([664, 676, 682, 680], [686, 665, 635, 600]), ([843, 838, 836, 838], [692, 668, 640, 612]))]
SEW, SEAM = cKDTree(dense(MOUTH)), cKDTree(np.concatenate([dense(CHIN)] + [dense(b) for b in BROW]))

# ---------- soft shapes, in fleece
def plump(q, c, r, p):  # an oval that's a little boxier, like a stuffed cushion
    a = np.abs((q - A(c)) / A(r)); return ((a ** p).sum(1) ** (1 / p) - 1) * min(r)
EYES = A([(-.0830, .736), (.0885, .743)])  # his right one sits a touch lower, as sewn
def eyed(q): return np.min([np.hypot(q[:, 0] - x, q[:, 1] - y) for x, y in EYES], 0)
def skull(q):
    q = q + AT["head"]
    f = smin(plump(q, (0, .722, -.016), (.180, .131, .134), 2.0), ell(q, (0, .800, -.004), (.150, .084, .112)), .05)
    for s in (1, -1): f = smin(f, ell(q, (s * .098, .866, .034), (.030, .034, .018)), .012)  # ears, under the hat
    return f - lumps(q, 21, .9)
def head(q):
    w = q + AT["head"]
    f = smin(skull(q), plump(w, (0, .722, -.128), (.100, .070, .084), 2.15), .034)  # muzzle: one big soft ball
    f = smin(f, ell(w, (0, .652, -.108), (.112, .062, .084)), .040)  # and his chin under it
    front = w[:, 2] < -.06
    d, e, i = SEW.query(w[:, :2])[0], SEAM.query(w[:, :2])[0], eyed(w)
    n = np.hypot(w[:, 0] / .030, (w[:, 1] - .7415) / .019)
    return f + np.where(front, .0085 * np.exp(-(d / .010) ** 2) + .0058 * np.exp(-(e / .010) ** 2) + .0065 * np.exp(-(i / .0170) ** 2) + .0055 * np.exp(-n ** 4), 0)
def paw(q):
    f = smin(cap(q, (0, -.10, 0), (0, -.170, -.004), .058, .066), ell(q, (0, -.212, -.006), (.074, .082, .080)), .03)
    return f + .004 * np.exp(-(q[:, 0] / .007) ** 2) * (q[:, 1] < -.24) - lumps(q, 51, .8)
def leg(q):
    f = smin(cap(q, (-.006, .06, .008), (0, -.09, .006), .076, .074), ell(q, (.004, -.150, -.036), (.084, .076, .108)), .035)
    crease = np.exp(-((q[:, 1] + .098 + .5 * (q[:, 2] + .03)) / .010) ** 2) * (q[:, 2] < .05)  # the seam over his foot
    return np.maximum(f + .006 * crease, -(q[:, 1] + .2165 - .10 * np.clip(-q[:, 2] - .06, 0, 1)) * .95) - lumps(q, 61, .7)
def torso(q):
    y = q[:, 1]
    w = np.interp(y, [.17, .26, .40, .52, .60, .67], [.17, .200, .196, .165, .118, .09])
    d = np.interp(y, [.17, .26, .40, .52, .60, .67], [.12, .140, .138, .118, .095, .08])
    s = np.hypot(q[:, 0] / w, q[:, 2] / d)
    return np.maximum((s - 1) * d * .9, np.maximum(.185 - y, y - .665)) - lumps(q, 11, .7)

def fur(key, sole=False):
    def paint(v, n):
        q = v + AT[key]
        t = wrap(FUR, q, n, S * 1.12) * .40
        col = ramp(t, *CFUR) * (1 + .05 * noise3(q, .10, 94) + .03 * noise3(q, .04, 95))[:, None]
        h = t * .0052
        if key == "head":
            front = q[:, 2] < -.06
            d, e = SEW.query(q[:, :2])[0], SEAM.query(q[:, :2])[0]
            x, y = 757 - q[:, 0] * 1050, 682 + (.742 - q[:, 1]) * 1290  # his real face, where the picture shows it
            w = np.clip((-n[:, 2] - .62) / .2, 0, 1) * np.clip((q[:, 1] - .612) / .01, 0, 1) * np.clip((.80 - q[:, 1]) / .02, 0, 1) * np.clip((.165 - np.abs(q[:, 0])) / .02, 0, 1)
            w = np.where(np.minimum(d, .02) < .006, 0, w)
            for ex, ey, r in ((0, .742, .034), (*EYES[1], .015), (*EYES[0], .015)): w = w * np.clip((np.hypot(q[:, 0] - ex, q[:, 1] - ey) - r) / .01, 0, 1)
            t2 = np.clip(look(dF, x, y) / .16 * .52, -1.2, 1.2)
            col = col * (1 - w[:, None]) + ramp(t2, *CFUR) * w[:, None]; h = h * (1 - w) + t2 * .0045 * w
            seen = np.clip(1.30 - np.abs(q[:, 0] + .004) / .068 + .5 * noise3(q, .006, 47), 0, 1)  # the thread sinks in among the loops
            thread = np.clip(1.5 - d / .0015, 0, 1) * front * seen
            twist = .5 + .5 * np.sin(q[:, 0] * 1500); i = eyed(q)
            dark = 1 - (.40 * np.exp(-(d / .0060) ** 2) + .26 * np.exp(-(e / .0055) ** 2) + .30 * np.exp(-(i / .0125) ** 2)) * front
            col = col * dark[:, None] * (1 - thread[:, None]) + (A([.06, .04, .03]) + A([.09, .065, .05]) * twist[:, None]) * thread[:, None]
            h = h - .0022 * np.exp(-(d / .004) ** 2) * front
        if sole:  # suede underneath, with his paw print sewn on
            oval = (np.hypot(v[:, 0] / .063, (v[:, 2] + .036) / .080) - 1) * .068
            on = np.clip((-oval + t * .003) / .002 + .5, 0, 1) * (n[:, 1] < -.2) * (v[:, 1] < -.17)
            g = noise3(q, .004, 96) * .30 + noise3(q, .012, 98) * .16 + noise3(q, .05, 97) * .22
            suede = ramp(g, (.50, .39, .22), (.680, .555, .345), (.80, .69, .47))
            suede = suede * (1 - .45 * np.exp(-(oval / .0035) ** 2))[:, None]
            pad = 9 * np.ones(len(v))
            for cx, cz, rx, rz in ((.027, -.025, .0110, .0160), (-.013, -.040, .0135, .0155), (-.042, -.014, .0118, .0170), (.032, .023, .0128, .0165), (-.022, .033, .0140, .0155)):
                pad = np.minimum(pad, (np.hypot((v[:, 0] - cx) / rx, (v[:, 2] + .036 - cz) / rz) - 1) * min(rx, rz))
            k = np.clip(-pad / .0012 + .5, 0, 1)[:, None]
            suede = suede * (1 - k) + (A([.135, .075, .06]) * (1 + .25 * np.sin(v[:, 0] * 2600))[:, None]) * k
            col = col * (1 - on[:, None]) + suede * on[:, None]; h = h * (1 - on) + (g * .0002 + .0006 * k[:, 0]) * on
        return col, h
    return paint
def slab(col, amp=.15, size=.01, gloss=0):
    c = A(col)
    def paint(v, n): return np.clip(c * (1 + amp * noise3(v, size, 77))[:, None], 0, 1), 0 * v[:, 0]
    return paint

T.add("body", mesh_of(torso, (-.25, .15, -.19), (.25, .71, .19), .024), fur("body"), key="fur", big=.7)
T.add("head", mesh_of(head, (-.23, -.05, -.25), (.23, .33, .19), .0135), fur("head"), key="fur", big=lambda a: 1.45 if a == 5 else 1.0)
T.add("arm", mesh_of(paw, (-.12, -.33, -.12), (.12, -.02, .12), .0165), fur("arm"), key="fur")
T.add("leg", mesh_of(leg, (-.13, -.25, -.19), (.13, .17, .13), .0165), fur("leg", True), key="fur")

# ---------- the duffle coat
GAP = -.21  # where round him it opens: just to his left of the middle
YS = A([.170, .25, .35, .45, .52, .57, .605])
def coat_at(phi, y, folds=True):
    w = np.interp(y, YS, [.246, .232, .221, .212, .198, .166, .124]); d = np.interp(y, YS, [.182, .183, .180, .165, .146, .122, .100])
    low = np.clip((.50 - y) / .32, 0, 1)
    r = 1 + (.034 * np.sin(5 * phi + .8 + y * 2) + .030 * np.sin(8 * phi + 2.1 + y * 5) + .014 * np.sin(13 * phi + y * 9)) * low ** 1.1 if folds else 1
    p = 2.25  # a little boxier than an oval
    k = (np.abs(np.sin(phi)) ** p + np.abs(np.cos(phi)) ** p) ** (-1 / p)
    pull = .010 * np.exp(-((y - .505) / .03) ** 2) + .010 * np.exp(-((y - .365) / .03) ** 2)  # where the toggles tug
    r = r - pull * np.clip(np.cos(phi), 0, 1) * 2
    return np.stack([np.sin(phi) * k * w * r, y, -np.cos(phi) * k * d * r + np.interp(y, YS, [.006, -.002, -.006, -.002, 0, 0, 0])], -1)
def front_z(x, y):
    ph = np.linspace(-1.2, 1.2, 241); p = coat_at(ph, np.full(241, y)); o = np.argsort(p[:, 0])
    return float(np.interp(x, p[o, 0], p[o, 2]))
n_, m_ = 84, 19
P = np.zeros((n_, m_, 3))
for i in range(n_):
    for j in range(m_):
        s = j / (m_ - 1); ph0 = GAP + 2 * np.pi * i / (n_ - 1)
        hem = .172 + .026 * abs(np.sin(ph0)) - .010 * np.exp(-((ph0 - GAP - .35) / .3) ** 2)
        y = .605 + (hem - .605) * s ** .92
        g = .012 + .10 * np.clip((y - .50) / .105, 0, 1) + .045 * np.clip((.36 - y) / .19, 0, 1)  # the gap down his front
        P[i, j] = coat_at(GAP + g + (2 * np.pi - 2 * g) * i / (n_ - 1), y)
away = lambda q: q * [1, 0, 1]
CREASE = [([(-.10, .50), (-.16, .43), (-.20, .33), (-.21, .20)], .013, 1.0), ([(.05, .49), (.10, .42), (.15, .30), (.16, .19)], .012, .9), ([(-.03, .35), (-.07, .27), (-.09, .18)], .010, .9), ([(.02, .345), (.05, .27), (.055, .18)], .010, .8),
          ([(.28, .47), (.33, .38), (.34, .20)], .014, 1.0), ([(-.28, .47), (-.33, .37), (-.32, .20)], .014, 1.0), ([(-.14, .36), (-.19, .31), (-.26, .29)], .009, .7), ([(.10, .36), (.16, .33), (.24, .34)], .009, .7),
          ([(.42, .44), (.44, .32), (.41, .19)], .016, .9), ([(-.43, .45), (-.41, .33), (-.45, .19)], .016, .9), ([(.52, .40), (.55, .28), (.53, .18)], .014, .8), ([(-.54, .42), (-.52, .30), (-.55, .18)], .014, .8), ([(.24, .52), (.30, .49), (.38, .50)], .010, .8), ([(-.24, .52), (-.30, .49), (-.38, .50)], .010, .8)]
CREASE = [(cKDTree(dense(curve(p, 30))), w, k) for p, w, k in CREASE]
def creases(v):  # 0 on the flat .. 1 at the bottom of a valley, and a lit shoulder either side
    q = np.stack([np.arctan2(v[:, 0], -v[:, 2]) * .19, v[:, 1]], 1); low, high = 0 * v[:, 0], 0 * v[:, 0]
    for tree, w, k in CREASE:
        d = tree.query(q)[0]; low = np.maximum(low, k * np.exp(-(d / w) ** 2)); high = np.maximum(high, k * np.exp(-((d - 2.1 * w) / (1.1 * w)) ** 2))
    n = noise3(np.stack([q[:, 0] * 2.2, q[:, 1] * .55, 0 * low], 1), .07, 41); return low + .22 * np.clip(n, 0, 2), high * (1 - low) + .22 * np.clip(-n, 0, 2)
PATCH = [(-.146, .508), (-.152, .372), (.096, .366)]
def coat(v, n):
    q, y = v, v[:, 1]
    t = wrap(BLUE, q, n, S * 1.25) * .26
    col = ramp(t, *CBLUE) * (1 + .05 * noise3(q, .08, 94))[:, None]
    lo_, hi_ = creases(v); col = col * (1 - .40 * lo_ + .10 * hi_)[:, None]
    h = t * .0016 - .0060 * lo_ + .0022 * hi_
    ph = np.arctan2(v[:, 0], -v[:, 2]); hem = .172 + .026 * np.abs(np.sin(ph))
    stitch = np.exp(-((y - hem - .016) / .0016) ** 2) * (.55 + .45 * np.sign(np.sin(ph * 95)))
    dark = 1 - .32 * stitch - .22 * np.exp(-((np.abs(np.abs(ph) - 1.62) - 0) / .012) ** 2)  # hem and side seams
    h = h - .0010 * stitch - .0008 * np.exp(-((np.abs(ph) - 1.62) / .012) ** 2)
    col = col * dark[:, None]
    for i, (px, py) in enumerate(PATCH):  # grey suede kites, oversewn in brown
        s = -1 if i < 2 else 1
        a, b = (v[:, 0] - px) * s, v[:, 1] - py
        d = np.logaddexp((np.abs(b) * .74 + a * .67) * 260, (-a - .004) * 260) / 260 - .0200
        d = np.where(v[:, 2] < 0, d, 9)
        g = noise3(q, .0045, 98)
        grey = A([.47, .47, .475]) * (1 + .22 * g + .10 * noise3(q, .015, 99))[:, None]
        zig = .5 + .5 * np.sin(np.arctan2(b, a) * 44)
        brown = A([.36, .215, .125]) * (.72 + .5 * zig)[:, None]
        inside = np.clip(-d / .0010 + .5, 0, 1)[:, None]; rim = np.clip((d + .0075) / .0010 + .5, 0, 1)[:, None]
        col = col * (1 - .35 * np.exp(-(np.clip(d, 0, 1) / .004) ** 2) * (d > 0))[:, None]
        col = col * (1 - inside) + (grey * (1 - rim) + brown * rim) * inside
        h = h * (1 - inside[:, 0]) + (.0012 + .0004 * g + .0006 * rim[:, 0] * zig) * inside[:, 0]
    return col, h
T.add("body", shell(P, .011, False, away), coat, key="coat")

# the hood, lying round his neck and down his back, tartan inside
n_, m_ = 50, 14
P = np.zeros((n_, m_, 3))
for i in range(n_):
    phi = GAP + .30 + (2 * np.pi - .60) * i / (n_ - 1)
    k = A([np.sin(phi), 0, -np.cos(phi)]); back = (1 - np.cos(phi)) / 2; end = min(i, n_ - 1 - i) / 6.0; end = min(end, 1.0) ** .5
    rim = A([.205, 1, .158 + .012 * back]); neck = A([.135, 1, .108]); drop = .035 + .035 * back + .105 * back ** 3
    yr = .618 + .012 * back - .012 * (1 - end)
    pts = [neck * k + A([0, .575, 0]), (neck * .45 + rim * .55) * k * .97 + A([0, .588, 0]), rim * k * .97 + A([0, yr - .008, 0]), rim * k * 1.03 + A([0, yr, 0]),
           rim * k * (1.10 + .02 * back) + A([0, yr - .014, 0]), rim * k * (1.13 + .10 * back) + A([0, yr - drop * .55, 0]), rim * k * (1.06 + .17 * back ** 2) + A([0, yr - drop, 0])]
    sag = .004 * np.sin(phi * 7) + .003 * np.sin(phi * 11 + 1)
    P[i] = curve(pts, m_) + k * sag * np.linspace(0, 1, m_)[:, None]
def tartan(q, ph):
    a, b = ph * .19 * 1000, (q[:, 1] + np.hypot(q[:, 0], q[:, 2])) * 1000  # millimetres
    c = np.tile(A([.80, .77, .72]), (len(q), 1))
    twill = .5 + .5 * np.sin((a + b) * 2.4)
    for s, per, wide, col in ((a, 52, 17, (.035, .055, .15)), (b, 52, 17, (.035, .055, .15)), (a + 26, 52, 9, (.72, .10, .13)), (b + 26, 52, 9, (.72, .10, .13)), (a + 13, 52, 2, (.05, .05, .06)), (b + 13, 52, 2, (.05, .05, .06))):
        on = (np.abs((s % per) - per / 2) < wide / 2).astype(float) * (.45 + .5 * (twill if s is a else 1 - twill))
        c = c * (1 - on[:, None]) + A(col) * on[:, None]
    return c * (1 + .12 * noise3(q, .005, 93))[:, None]
HP = P.copy(); fine = np.stack([[np.interp(np.linspace(0, m_ - 1, 90), np.arange(m_), P[i, :, k]) for k in range(3)] for i in range(n_)]).transpose(0, 2, 1)
fine = np.stack([np.interp(np.linspace(0, n_ - 1, 420), np.arange(n_), fine[:, j, k]) for j in range(90) for k in range(3)], 1).reshape(420, 90, 3)
HT = cKDTree(fine.reshape(-1, 3))
def hood(v, n):
    ph, r = np.arctan2(v[:, 0], -v[:, 2]), np.hypot(v[:, 0], v[:, 2])
    hd, hi = HT.query(v)
    lining = (hi % 90 < 43) & (hd < .005)
    t = wrap(BLUE, v, n, S * 1.25) * .26
    col = ramp(t, *CBLUE) * (1 + .05 * noise3(v, .08, 94))[:, None]
    mid = np.exp(-(v[:, 0] / .0022) ** 2) * (v[:, 2] > 0); seam = np.exp(-((v[:, 1] - .618) / .0015) ** 2) * (r > .19)
    col = col * (1 - .30 * mid - .12 * seam)[:, None]
    return np.where(lining[:, None], tartan(v, ph), col), np.where(lining, 0, t * .0024 - .001 * mid)
T.add("body", shell(P, .012, False, None if False else (lambda q: np.stack([q[:, 0], (q[:, 1] - .59) * 2, q[:, 2]], 1))), hood, key="hood", inside=.8)

# sleeves
n_, m_ = 30, 11
P = np.zeros((n_, m_, 3))
for i in range(n_):
    a = 2 * np.pi * i / n_
    for j in range(m_):
        s = j / (m_ - 1); y = .062 - .247 * s
        r = np.interp(s, [0, .08, .22, .5, 1], [.004, .046, .070, .079, .084])
        r = r * (1 + .035 * np.sin(3 * a + 5 * s) * s + .03 * np.sin(2 * a + 14 * s))
        P[i, j] = (np.sin(a) * r * .94, y + .010 * np.cos(a) * s, -np.cos(a) * r * 1.06)
def sleeve(v, n):
    q = v + AT["arm"]; t = wrap(BLUE, q, n, S * 1.25) * .26
    st = np.exp(-((v[:, 1] + .170) / .0016) ** 2)
    a = np.arctan2(v[:, 0], -v[:, 2]) * .075; lo_ = np.clip(noise3(np.stack([a * .8 + v[:, 1] * .5, v[:, 1] * 1.6, 0 * a], 1), .035, 43), 0, 2) * np.clip(-v[:, 1] / .05, 0, 1)
    return ramp(t, *CBLUE) * ((1 + .05 * noise3(q, .08, 94)) * (1 - .3 * st) * (1 - .20 * lo_))[:, None], t * .0016 - .001 * st - .0034 * lo_
T.add("arm", shell(P, .010, True, away), sleeve, key="sleeve")

# cords, toggles
cord_col = slab((.165, .085, .070), .35, .006)
def along(pts, off=.006):  # a line drawn on his front, laid on the coat
    p = curve(pts, 22); return np.stack([p[:, 0], p[:, 1], [front_z(a, b) - off for a, b in p]], 1)
cords = []
for dy in (-.0045, .0045):
    cords += [tube(along([(-.136, .508 + dy), (-.09, .505 + dy), (-.030, .503 + dy * .6)], .0055), .0042, 5), tube(along([(-.142, .372 + dy), (-.09, .366 + dy), (-.028, .355 + dy * .6)], .0055), .0042, 5),
              tube(along([(.086, .366 + dy), (.03, .361 + dy), (-.026, .353 + dy * .6)], .0055), .0042, 5)]
ring = np.linspace(-2.0, 2.0, 40)
def on_hood(phi, y):  # just outside the hood there
    row = HP[np.argmin(np.abs(np.angle(np.exp(1j * (np.arctan2(HP[:, 7, 0], -HP[:, 7, 2]) - phi)))))][7:]
    return np.interp(-y, -row[:, 1], np.hypot(row[:, 0], row[:, 2])) + .004
necklace = []
for a in ring:
    y = .600 - .012 * np.cos(a / 2) ** 4; r = on_hood(a, y); necklace.append((np.sin(a) * r, y, -np.cos(a) * r))
necklace = ndi.gaussian_filter1d(A(necklace), 1.2, axis=0)
cords.append(tube(necklace, .0040, 5))
cords.append(tube(curve([(.036, .586, -.216), (.010, .584, -.214), (-.030, .586, -.202), necklace[np.argmin(np.abs(necklace[:, 0] + .07))]], 10), .0040, 5))
togs = []
for cx, cy, a, L in ((-.026, .507, 1.08, .090), (-.026, .354, .50, .098)):
    d = A([-np.cos(a), -np.sin(a), 0]); c = A([cx, cy, front_z(cx, cy) - .0245])
    s = np.linspace(-1, 1, 12); r = .0168 * (1 - .22 * np.abs(s) ** 2.5) * np.where(np.abs(s) > .97, .90, 1)
    togs.append(tube(c + s[:, None] * d * L / 2, r, 12))
    w = np.linspace(0, 2 * np.pi, 15); e = np.cross(d, [0, 0, 1])
    cords.append(tube(c + np.cos(w)[:, None] * e * .0195 + np.sin(w)[:, None] * A([0, 0, 1]) * .0195 + d * .001, .0034, 5))
T.add("body", join(*cords), cord_col, key="cord")
def wood(v, n):
    d = np.where(v[:, 1] > .43, 0, 1); a = np.where(d == 0, 1.08, .50)
    across = -v[:, 0] * -np.sin(a) + v[:, 1] * -np.cos(a)
    g = np.sin(across * 900 + noise3(v, .03, 90) * 5) * .5 + noise3(v, .006, 91) * .5
    return ramp(g * .5, (.52, .31, .15), (.735, .505, .29), (.85, .64, .41)), g * .00012
T.add("body", join(*togs), wood, key="wood")

# ---------- nose
def surface(x, y):  # how far forward his face comes there
    z = np.linspace(-.26, -.02, 481); f = head(np.stack([0 * z + x, 0 * z + y, z], 1) - AT["head"]); return float(z[np.argmax(f < 0)])
NZ = surface(0, .7415)
def nose(q):
    q = q + AT["head"]; x, y = q[:, 0], q[:, 1] - .7415
    wide = .0245 * (1 + .16 * np.clip(y / .0145, -1, 1)); a = (np.abs(x / wide) ** 2.2 + np.abs(y / .0168) ** 2.2) ** (1 / 2.3)
    return np.maximum(np.hypot(a, (q[:, 2] - NZ + .0005) / .0088) - 1, -1) * .0088
def flock(v, n):
    g = noise3(v, .0028, 31) * .5 + noise3(v, .010, 32) * .35; return ramp(g, (.020, .018, .021), (.048, .045, .051), (.110, .104, .113)) * (.75 + 1.5 * np.clip(n[:, 1] * .8 - n[:, 2] * .25, 0, 1) ** 1.5)[:, None], g * .0005
T.add("head", mesh_of(nose, (-.05, .08, -.25), (.05, .17, -.14), .0050), flock, key="nose")
print("eyes at", [(x, round(y - AT["head"][1], 4), round(surface(x, y), 4)) for x, y in EYES])

# ---------- the hat: one sheet from the top of the crown, down, out along the brim, and back underneath
n_ = 96
def ring_at(phi, y, rx, zc, rz): return np.stack([np.sin(phi) * rx, y + 0 * phi, zc - np.cos(phi) * rz], -1)
ph = 2 * np.pi * np.arange(n_) / n_; cs = np.cos(ph); bk = np.exp(-((ph - np.pi) / .55) ** 2)
seam_y = .838 + .070 * cs
seam = np.stack([np.sin(ph) * .182, seam_y, .038 - cs * .100], -1)
edge_y = .755 + .155 * cs + .035 * cs ** 2 + .007 * np.sin(3 * ph + 1) + .004 * np.sin(5 * ph)
rag = .0016 * np.random.default_rng(3).normal(size=n_)
edge = np.stack([np.sin(ph) * (.250 + rag), edge_y, -.045 - cs * (.170 + rag)], -1)
rows = [np.tile(A([.004, .980, .052]), (n_, 1))]
for s, y, rx, zc, rz in ((0, .994, .044, .047, .030), (0, .999, .088, .046, .060), (0, .986, .122, .044, .076), (0, .960, .142, .042, .084), (0, .930, .152, .040, .087), (0, .898, .167, .039, .094)):
    rows.append(np.stack([np.sin(ph) * rx, y - .018 * cs * (y > .95) + .3 * (seam_y - .838) * (y < .95), zc - cs * rz], -1))
rows.append(seam * .5 + rows[-1] * .5); rows.append(seam)
rows = np.stack(rows, 1)
rows = np.stack([curve(rows[i], 13) for i in range(n_)]); seam = rows[:, -1]
prof = np.concatenate([rows, np.stack([seam + (edge - seam) * t + A([0, -.012, 0]) * np.sin(np.pi * t) * (.4 + .6 * cs[:, None]) for t in (.12, .3, .5, .7, .86, 1.0)], 1)], 1)
# the dents: pushed in at the front of the crown and folded behind
def dent(p, c, r, d): return p + A(d) * np.exp(-(((p - A(c)) / A(r)) ** 2).sum(-1))[..., None]
prof[:, :13] = dent(prof[:, :13], (-.02, .925, .135), (.085, .030, .06), (0, -.010, -.030))
prof[:, :13] = dent(prof[:, :13], (.02, .965, -.03), (.08, .035, .05), (0, -.012, .006))
prof[:, :13] = dent(prof[:, :13], (.09, .97, .06), (.03, .05, .06), (-.012, -.012, 0))
wav = A([noise3(prof[:, j], .13, 88) for j in range(prof.shape[1])]).T
prof = prof + away(prof.reshape(-1, 3)).reshape(prof.shape) * (wav * .035)[..., None]
def hug(phi, y, off=.002):  # the ring of felt that sits on his fleece
    r = np.linspace(.02, .24, 221); k = np.stack([np.sin(phi) * r, 0 * r + y, -np.cos(phi) * r + .0], 1); f = skull(k - AT["head"]); return k[len(r) - 1 - np.argmax(f[::-1] < 0)] + A([np.sin(phi), 0, -np.cos(phi)]) * off
band = np.stack([hug(p, .772 + .070 * np.cos(p)) for p in ph]); band = ndi.gaussian_filter1d(band, 1.5, axis=0, mode="wrap")
deep = np.stack([hug(p, .799 + .070 * np.cos(p), -.012) for p in ph])
lip_ = prof[:, -1] * A([.985, 1, .985]) + A([0, -.006, 0])
under = [lip_] + [lip_ + (band - lip_) * t + A([0, -.010, 0]) * np.sin(np.pi * t) for t in (.25, .5, .75)] + [band, deep]
hat_mesh = grid(np.concatenate([prof, np.stack(under, 1)], 1) - AT["hat"], True)
def hat(v, n):
    q = v + AT["hat"]; t = wrap(RED, q, n, S * 1.2) * .27
    under = n[:, 1] < -.05
    fz = noise3(q, .004, 71) * .25 + noise3(q, .05, 72) * .35
    col = ramp(t + fz * .3, *CRED) * (1 + .05 * noise3(q, .09, 94))[:, None]
    p = np.arctan2(q[:, 0], -(q[:, 2] - .04)); sy = .838 + .070 * np.cos(p)
    r = np.hypot(q[:, 0] / .182, (q[:, 2] - .038) / .100)
    s = np.exp(-((q[:, 1] - sy) / .0030) ** 2) * (np.abs(r - 1) < .14) * ~under
    b = np.exp(-(q[:, 0] / .0026) ** 2) * (q[:, 2] > .05) * ~under
    e = np.exp(-((q[:, 1] - .968) / .003) ** 2) * (r < .85)
    lint = np.clip(noise3(q, .011, 73) - 1.75, 0, .4) * 1.2
    dark = 1 - .42 * s - .36 * b - .15 * e
    col = np.where(under[:, None], col * A([.86, .7, .75]), col) * dark[:, None]
    col = col + (A([.85, .55, .55]) - col) * lint[:, None]
    return col, t * .0016 - .0012 * s - .0010 * b
T.add("hat", hat_mesh, hat)

# ---------- the card tag, with its real handwriting
O, WX, LX = A([1221., 762.]), A([136., 92.]), A([180., -265.])
W_, L_ = .120, .234
xs, ts = np.linspace(-.5, .5, 9), np.linspace(0, 1, 13)
P = np.zeros((9, 13, 3))
for i, a in enumerate(xs):
    for j, t in enumerate(ts):
        top = 1 - .097 * np.clip((abs(a) - .33) / .17, 0, 1)
        y = (t * top - .88) * L_
        P[i, j] = (-a * W_, y, -.010 - .30 * np.clip(-y / L_, -.2, 1) ** 2 * L_ * .55)
def tag(v, n):
    a, t = -v[:, 0] / W_ + .5, v[:, 1] / L_ + .88
    g = noise3(v, .004, 61) * .4 + noise3(v, .03, 62) * .3
    card = ramp(g, (.50, .37, .22), (.665, .515, .325), (.76, .61, .41))
    front = n[:, 2] < -.2
    px = O + a[:, None] * WX + t[:, None] * LX
    c = np.stack([look(WB[..., 2 - k].astype(np.float32) / 255, np.clip(px[:, 0], 0, 1497), px[:, 1]) for k in range(3)], 1)
    lum = c.mean(1); ink = np.clip((.47 - lum) / .13, 0, 1) * ((a > .05) & (a < .97) & (t > .03) & (t < .93))
    col = card * (1 - ink[:, None]) + A([.20, .115, .11]) * ink[:, None]
    hole = np.hypot((a - .48) * W_, (t - .88) * L_)
    col = np.where((hole < .0062)[:, None], A([.03, .02, .02]), col)
    return np.where(front[:, None] | (hole < .0062)[:, None], col, card), g * .0001
T.add("tag", shell(P, .0035, False, lambda q: np.tile(A([0, .1, -1.]), (len(q), 1))), tag, big=lambda a: 1.5 if a == 5 else .7)

print("painting"); T.paint()
fl = T.bunches(0, [CFUR], length=(24, 40), width=(9.0, 11.5), curl=1.0)
rd = T.bunches(1, [CRED], length=(40, 95), width=(3.2, 5.0), curl=.4, seed=8)
down = lambda q, n: np.tile(A([0, -1., 0]), (len(q), 1))
face = lambda v, m: ~((v[:, 2] < -.10) & (np.abs(v[:, 0]) < .125) & (v[:, 1] < .17)) & (v[:, 1] < .25)
T.plant("head", "fur", 640, .0190, fl, lambda q, n: (q - A([0, .73, -.20])) * 5 + A([0, -.3, 0]), face, flat=.75, aspect=.6)
near = lambda v: np.minimum.reduce([np.hypot(v[:, 0], (v[:, 1] - .1265) * 1.4) - .033, eyed(v + AT["head"]) - .0125, SEW.query((v + AT["head"])[:, :2])[0] - .0095])
T.plant("head", "fur", 420, .0145, fl, lambda q, n: (q - A([0, .742, -.20])) * 5 + A([0, -.3, 0]), lambda v, m: ~face(v, m) & (near(v) > 0) & (v[:, 1] < .25), flat=.7, aspect=.62, seed=12)
T.plant("arm", "fur", 260, .0205, fl, down, lambda v, m: v[:, 1] < -.190, flat=.75, aspect=.6)
T.plant("leg", "fur", 380, .021, fl, down, lambda v, m: (v[:, 1] > -.195) & (v[:, 1] < .02), flat=.75, aspect=.6)
rim = cKDTree(edge - AT["hat"])
T.plant("hat", "hat", 330, .020, rd, lambda q, n: (q - A([0, .75, 0])) * 6, lambda v, m: rim.query(v)[0] < .013, flat=.5)
T.write()
