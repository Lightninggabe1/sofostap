#!/usr/bin/env python3
"""Snorlax's body, sewn: the shape he had (Brumbo's, models_src/brumbo.py) cut in woven plush, with a back seam, a tummy
panel stitched in, and his stuffing settled low.
    python3 models_src/snorlax.py    -> game/models/parts/snorlax_toy.glb, snorlax_skin.webp, snorlax_bump.webp
snorlax.gd moves him, and holds the numbers for where his parts join.
To change him: TEAL, CREAM, BONE and SUEDE are his colours (dark, middle, light). Each shape below is one piece of him:
ell is a ball (centre, size), cap a rounded stick (from, to, thickness there), smin melts two together. -z is his front."""
from toykit import *
C = consts("snorlax.gd")
AT = {"body": np.zeros(3), "head": C("HEAD_AT"), "arm": C("ARM_AT"), "leg": C("LEG_AT")}
T = Toy("snorlax", AT, split=("arm", "leg"), loose={"body": "arm", "arm": "body"})
S = 1500.0  # how fine the cloth is
def cloth(seed, along, across, size=640):  # brushed threads: long one way, fine the other
    r = np.random.default_rng(seed); a = ndi.gaussian_filter(r.normal(size=(size, size)), (along, across), mode="wrap"); b = ndi.gaussian_filter(r.normal(size=(size, size)), 1.1, mode="wrap")
    t = a / a.std() + .40 * b / b.std(); return ((t - t.mean()) / t.std()).astype(np.float32)
NAP, FELT = cloth(31, 3.6, 1.0), cloth(32, 1.4, 1.4)
TEAL = ((.040, .150, .160), (.110, .330, .345), (.250, .510, .515))
CREAM = ((.60, .53, .40), (.850, .785, .640), (.95, .90, .78))
BONE = ((.80, .78, .72), (.965, .955, .920), (1.0, .995, .97))
SUEDE = ((.20, .125, .080), (.360, .235, .155), (.49, .345, .240))
THREAD = A([.040, .034, .036])
def sym(q): return np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1)
def panel(x, y, wide, tall):  # how far outside a round-cornered panel a spot is
    a, b = np.abs(x) - wide + .07, np.abs(y) - tall + .07
    return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - .07

def torso(q):  # the weight sits low: a wide bottom, with the belly hanging forward over it
    f = smin(ell(q, (0, .268, .010), (.322, .246, .268)), ell(q, (0, .262, -.072), (.266, .206, .226)), .07)
    f = smin(f, ell(q, (0, .470, -.008), (.226, .160, .186)), .14)
    return np.maximum(f, .034 - q[:, 1])
def bib(q): return np.where(q[:, 2] < .0, panel(q[:, 0], q[:, 1] - .330, .212, .196), 9.0)
def body(q):
    groove = .0060 * np.exp(-(bib(q) / .006) ** 2)
    spine = .0055 * np.exp(-(q[:, 0] / .006) ** 2) * (q[:, 2] > .02)
    fold = .0065 * np.exp(-((q[:, 1] - .125 - .4 * q[:, 0] ** 2) / .016) ** 2) * np.clip(np.abs(q[:, 0]) / .2, 0, 1)
    return torso(q) + groove + spine + fold - lumps(q, 11, 1.4) - .0042 * noise3(q, .15, 13)
def skull(q):
    f = smin(ell(q, (0, .050, -.006), (.232, .196, .216)), ell(q, (0, -.010, -.016), (.240, .124, .208)), .07)  # heavy jowls
    return smin(f, ell(q, (0, -.006, -.160), (.140, .066, .068)), .06)
def mask(q): return np.where(q[:, 2] < -.03, panel(q[:, 0], q[:, 1] - .018, .188, .122), 9.0)
def eyes(q):  # shut: the lids hang in a shallow, level curve, and the ends turn up, not down
    x = np.abs(q[:, 0]) - .092; y = q[:, 1] - .066 - 7.0 * x ** 2
    return np.hypot(np.maximum(np.abs(x) - .036, 0), y) + 9.0 * (q[:, 2] > -.05)
def mouth(q): return np.hypot(np.maximum(np.abs(q[:, 0]) - .125, 0), q[:, 1] + .030 - .30 * q[:, 0] ** 2) + 9.0 * (q[:, 2] > -.05)
def head(q):
    f = skull(q) + .0052 * np.exp(-(mask(q) / .0055) ** 2) + .0060 * np.exp(-(mouth(q) / .006) ** 2) + .0040 * np.exp(-(eyes(q) / .006) ** 2)
    return f + .0045 * np.exp(-(q[:, 0] / .006) ** 2) * (q[:, 2] > .03) - lumps(q, 21, .9)
def ear(q):  # a cone that narrows all the way to a small soft tip
    p = sym(q); t = np.clip((p[:, 1] - .170) / .135, 0, 1)
    return np.maximum(cap(p, (.128, .175, .004), (.173, .296, .010), .066, .0135), -ell(p, (.158, .225, -.052), (.030, .058, .030))) * .85 - lumps(q, 41, .4) * (1 - t)
def arm(q):
    f = smin(cap(q, (-.010, .006, .005), (.034, -.105, -.100), .084, .068), ell(q, (.040, -.140, -.140), (.082, .068, .080)), .045)
    return f + .0035 * np.exp(-((q[:, 0] - .055) / .0055) ** 2) * (q[:, 2] > -.09) - lumps(q, 51, .8)
def leg(q):
    f = smin(ell(q, (.010, -.052, -.062), (.114, .062, .148)), cap(q, (0, .050, .012), (0, -.030, .005), .110, .100), .05)
    return np.maximum(f, -(q[:, 1] + .108)) - lumps(q, 61, .7)
def on_skin(fn, x, y):  # how far forward he comes at a spot, to sew something there
    z = np.linspace(-.5, 0, 2000); return z[np.argmax(fn(np.stack([np.full(2000, x), np.full(2000, y), z], 1)) < 0)]
GUM, LIP = on_skin(head, .062, -.034), on_skin(head, .064, .018)
def fangs(q): return cap(sym(q), (.062, -.034, GUM - .004), (.064, .022, min(LIP, GUM) - .007), .0150, .0045)
def tooth(q): return np.where(q[:, 2] < -.05, cap(np.stack([np.abs(q[:, 0]), q[:, 1], np.zeros(len(q))], 1), (.062, -.034, 0), (.064, .022, 0), .0150, .0045), 9.0)
def claws(tips, r0, r1):
    def f(q):
        d = np.full(len(q), 9.0)
        for a, b in tips: d = np.minimum(d, cap(q, a, b, r0, r1))
        return d
    return f
HAND = [((.040 + x, -.158 - .010 * (1 - abs(x) / .05), -.200 + 7.0 * x * x), (.040 + x * 1.22, -.184, -.240 + 7.5 * x * x)) for x in (-.052, -.026, 0, .026, .052)]
TOES = [((.010 + x, -.078, -.186 + 3.0 * x * x), (.010 + x * 1.12, -.092, -.234 + 3.2 * x * x)) for x in (-.052, 0, .052)]

def plush(part):
    def paint(v, n):
        q = v + AT[part]; k = wrap(NAP, q, n, S) * .30 + .16 * noise3(q, .055, 95); shade = (1 + .13 * noise3(q, .20, 94))[:, None]
        col = ramp(k, *TEAL) * shade; on = np.full(len(v), -9.0); ink = np.zeros(len(v)); seam = np.zeros(len(v))  # -9: no cream at all
        if part == "body": on, seam = -bib(v), np.maximum(np.exp(-(bib(v) / .0030) ** 2), .8 * np.exp(-(v[:, 0] / .0026) ** 2) * (n[:, 2] > .1))
        if part == "head":
            on, seam = -mask(v), np.maximum(np.exp(-(mask(v) / .0028) ** 2), .8 * np.exp(-(v[:, 0] / .0026) ** 2) * (n[:, 2] > .1))
            near = np.exp(-(np.maximum(tooth(v), 0) / .0050) ** 2)
            ink = np.clip((np.minimum(eyes(v) - .0062, mouth(v) - .0042)) / -.0012, 0, 1)
        if part != "head": near = np.zeros(len(v))
        if part == "arm": seam = .8 * np.exp(-((v[:, 0] - .055) / .0026) ** 2) * (v[:, 2] > -.09) * (n[:, 0] > .1)
        on = np.clip((on + k * .0030) / .0022, 0, 1)[:, None]
        col = col * (1 - on) + ramp(k * .8, *CREAM) * (1 + .05 * noise3(q, .12, 96))[:, None] * on
        if part == "leg":  # the sole
            pad = np.clip((.000 - (np.hypot((v[:, 0] - .010) / .078, (v[:, 2] + .060) / .112) - 1) * .08) / .002, 0, 1)[:, None] * (n[:, 1] < -.5)[:, None]
            col = col * (1 - pad) + ramp(wrap(FELT, v, n, S) * .3, *SUEDE) * pad
        st = .5 + .5 * np.sin((v[:, 0] + v[:, 1]) * 900); col = col * (1 - .62 * near[:, None])
        col = col * (1 - (.45 + .25 * st) [:, None] * seam[:, None])
        return col * (1 - ink[:, None]) + THREAD * (1 + .9 * st[:, None]) * ink[:, None], k * .0044 - .0018 * seam + .0018 * ink * st
    return paint
def felted(r, amp=.26, h=.0008, t=FELT):
    def paint(v, n): k = wrap(t, v, n, S) * amp; return ramp(k, *r), k * h
    return paint

T.add("body", mesh_of(body, (-.37, .01, -.35), (.37, .67, .32), .0225), plush("body"), key="fur")
T.add("head", mesh_of(head, (-.29, -.18, -.28), (.29, .30, .26), .0172), plush("head"), key="fur", big=1.45)
T.add("head", mesh_of(ear, (-.25, .09, -.09), (.25, .33, .09), .0105), felted(TEAL, .30, .0036, NAP), key="ears")
T.add("head", mesh_of(fangs, (-.10, -.07, -.32), (.10, .05, -.10), .0060), felted(BONE), key="fangs", big=1.2)
T.add("arm", mesh_of(arm, (-.12, -.25, -.25), (.15, .12, .12), .0165), plush("arm"), key="fur")
T.add("arm", mesh_of(claws(HAND, .0125, .0040), (-.07, -.22, -.28), (.15, -.12, -.12), .0070), felted(BONE), key="claws")
T.add("leg", mesh_of(leg, (-.14, -.13, -.24), (.15, .18, .14), .0190), plush("leg"), key="fur")
T.add("leg", mesh_of(claws(TOES, .0165, .0055), (-.09, -.12, -.27), (.11, -.05, -.14), .0085), felted(BONE), key="claws")
print("painting"); T.paint(); T.write()
