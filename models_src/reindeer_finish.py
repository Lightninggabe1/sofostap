#!/usr/bin/env python3
"""Makes the squad's bomb expert, from photos of the real toy: an egg-round caramel reindeer, big cream muzzle, closed happy eyes, blue nose, red scarf.
    python3 models_src/reindeer_finish.py    -> game/models/parts/reindeer_toy.glb, reindeer_skin.webp, reindeer_bump.webp
reindeer.gd moves him, and holds the numbers for where his parts join. His cloth is woven here, not taken from a photo."""
from toykit import *
C = consts("reindeer.gd")
AT = {"body": np.zeros(3), "head": C("HEAD_AT"), "arm": C("ARM_AT"), "leg": C("LEG_AT"), "tail": C("TAIL_AT")}
T = Toy("reindeer", AT, {"arm": turn(0, 0, .45)}, split=("arm", "leg"), loose={"body": "arm", "arm": "body"})
S = 1800.0
def cloth(seed, along, across, size=640):  # brushed threads: long one way, fine the other
    r = np.random.default_rng(seed); a = ndi.gaussian_filter(r.normal(size=(size, size)), (along, across), mode="wrap"); b = ndi.gaussian_filter(r.normal(size=(size, size)), 1.2, mode="wrap")
    t = a / a.std() + .45 * b / b.std(); return ((t - t.mean()) / t.std()).astype(np.float32)
NAP, FELT = cloth(21, 2.4, .9), cloth(22, 1.4, 1.4)
yy, xx = np.mgrid[0:640, 0:640]
CANVAS = (np.sin(xx * 2 * np.pi / 8) * np.sin(yy * 2 * np.pi / 8) + .5 * cloth(23, 2, 2)).astype(np.float32)
CHESTNUT = ((.44, .30, .16), (.690, .500, .290), (.82, .64, .42))
OAT = ((.72, .68, .60), (.935, .900, .820), (.99, .97, .92))
BARK = ((.165, .095, .060), (.320, .200, .130), (.460, .310, .215))
NOSE_HEX = "#4A7FB5"  # <- his nose colour. Change it with: sh models_src/nose.sh 4A7FB5
_nose = A([int(NOSE_HEX.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4)])
NOSE = (_nose * .55, _nose, np.minimum(_nose * 1.25 + .06, 1))  # the shade between the threads, the colour itself, and the light on top
RED = ((.55, .060, .035), (.870, .150, .075), (.97, .300, .180))
def torso(q):  # one soft egg, widest low down
    f = smin(ell(q, (0, .268, .000), (.282, .235, .245)), ell(q, (0, .470, .002), (.202, .175, .170)), .14)
    seam = np.exp(-(q[:, 0] / .006) ** 2) * (q[:, 2] > .02)
    return np.maximum(f + .0045 * seam, .060 - q[:, 1]) - lumps(q, 11, .7)
def skull(q): return smin(ell(q, (0, .125, .012), (.150, .140, .135)), ell(q, (0, .055, .000), (.150, .095, .125)), .05)
def muzzle(q): return smin(ell(q, (0, .058, -.092), (.158, .100, .118)), ell(q, (0, .108, -.088), (.105, .082, .098)), .03)
def arcs(q):  # his eyes, shut and happy
    x = np.abs(q[:, 0]) - .058; y = q[:, 1] - .216 + 9.0 * x ** 2
    return np.where((np.abs(x) < .030) & (q[:, 2] < -.06), np.abs(y), 9.0)
def seamline(q): return np.where((q[:, 1] < .085) & (q[:, 2] < -.14), np.abs(q[:, 0]), 9.0)
def head(q): return smin(skull(q), muzzle(q), .018) + .004 * np.exp(-(seamline(q) / .005) ** 2) - lumps(q, 21, .5)
def nose(q): return ell(q, (0, .112, -.207), (.064, .042, .030))
def ear(q):
    p = np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1); a, b = A([.122, .165, .030]), A([.252, .128, .018]); L = np.linalg.norm(b - a); d = (b - a) / L
    u = (p - a) @ d; t = np.clip(u / L, 0, 1); r = p - a - u[:, None] * d; w = .012 + .036 * np.sin(np.pi * np.clip(t * .85 + .12, 0, 1))
    f = (np.hypot(r[:, 1] / w, r[:, 2] / .014) - 1) * .014; over = np.maximum(np.maximum(-u, u - L), 0); return np.where(over > 0, np.hypot(np.maximum(f, 0), over), f)
BEAM = [((.065, .230, .018), (.125, .310, .026), .038, .040), ((.125, .310, .026), (.205, .365, .030), .040, .040), ((.205, .365, .030), (.222, .440, .026), .040, .027),
        ((.130, .320, .020), (.105, .400, .010), .032, .027), ((.175, .352, .030), (.165, .420, .024), .028, .024)]
def antlers(q):
    m = np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1); f = np.full(len(q), 9.0)
    for a, b, ra, rb in BEAM: f = smin(f, cap(m, a, b, ra, rb), .016)
    return f + .003 * np.exp(-((m[:, 2] - .026) / .0045) ** 2) - lumps(q, 41, .5)
def arm(q): return smin(cap(q, (0, .005, 0), (0, -.100, 0), .056, .062), ell(q, (0, -.125, -.004), (.066, .060, .058)), .03) - lumps(q, 51, .5)
def leg(q):
    f = ell(q, (0, -.058, -.050), (.078, .060, .105))
    return np.maximum(smin(f, cap(q, (0, .03, .0), (0, -.045, -.02), .070, .068), .03), -(q[:, 1] + .120)) - lumps(q, 61, .4)
def tail(q): return smin(cap(q, (0, 0, 0), (0, .030, .050), .032, .030), ell(q, (0, .055, .066), (.030, .036, .026)), .02)

def scarf(q):  # the band round his neck, the knot, and the two ends hanging
    r = np.hypot(q[:, 0], q[:, 2] * 1.12); a = np.arctan2(q[:, 0], -q[:, 2]); y = q[:, 1] - .592 + .020 * np.cos(a)
    band = np.hypot(r - .158, y * .62) - .026
    knot = ell(q, (.045, .545, -.190), (.062, .042, .040))
    def tie(a_, b_, w0, w1):
        a_, b_ = A(a_), A(b_); d = b_ - a_; t = np.clip((q - a_) @ d / (d @ d), 0, 1); p = q - a_ - t[:, None] * d; side = A([-d[1], d[0], 0]); side /= np.linalg.norm(side); w = w0 + (w1 - w0) * t
        front = np.maximum(torso(q) - .034, .006 - torso(q)); return np.maximum(front, np.maximum(np.abs(p @ side) - w, np.maximum(np.abs((q - a_) @ d / np.linalg.norm(d) - np.linalg.norm(d) / 2) - np.linalg.norm(d) / 2, q[:, 2] + .02)))
    ends = np.minimum(tie((.030, .545, -.2), (-.150, .375, -.2), .040, .066), tie((.050, .545, -.2), (.185, .470, -.2), .040, .066))
    return smin(smin(band, knot, .02), ends, .012) - lumps(q, 71, .3)
def fur(part):
    def paint(v, n):
        q = v + AT[part]; k = wrap(NAP, q, n, S) * .25; col = ramp(k, *CHESTNUT) * (1 + .10 * noise3(q, .18, 94))[:, None]; on = np.zeros(len(v)); dark = on
        if part == "head": on = (skull(v) - muzzle(v) + k * .002) / .0025
        ink = np.zeros(len(v))
        if part == "head": ink = np.maximum(np.clip((.0045 - arcs(v)) / .0012, 0, 1), .35 * np.clip((.0022 - seamline(v)) / .001, 0, 1))
        if part == "body": ink = .35 * np.exp(-(q[:, 0] / .0022) ** 2) * (n[:, 2] > .1)  # the seam up his back
        on, dark = np.clip(on, 0, 1)[:, None], np.clip(dark, 0, 1)[:, None]
        col = col * (1 - on) + ramp(k, *OAT) * on; col = col * (1 - dark) + ramp(k, *BARK) * dark; return col * (1 - ink[:, None]) + A([.045, .030, .026]) * ink[:, None], k * .0032 - .0012 * ink
    return paint
def felted(r, amp=.30, h=.0009, t=None):
    t = FELT if t is None else t
    def paint(v, n): k = wrap(t, v, n, S) * amp; return ramp(k, *r), k * h
    return paint
def lined(v, n):
    k = wrap(FELT, v, n, S) * .18; on = np.clip(-n[:, 2] * 5 - 1, 0, 1)[:, None]; return ramp(k, *CHESTNUT) * (1 - on) + ramp(k, *OAT) * on, k * .0010
def iron(v, n): k = noise3(v, .02, 91); return ramp(k * .7, *IRON), k * .0003

T.add("body", mesh_of(torso, (-.32, .03, -.28), (.32, .70, .28), .0250), fur("body"), key="fur")
T.add("body", mesh_of(scarf, (-.24, .34, -.30), (.24, .66, .22), .0105), felted(RED), key="scarf")
T.add("head", mesh_of(head, (-.20, -.07, -.24), (.20, .30, .18), .0160), fur("head"), key="fur", big=1.25)
T.add("head", mesh_of(nose, (-.08, .06, -.25), (.08, .17, -.16), .0078), felted(NOSE), key="nose", big=1.3)
T.add("head", mesh_of(ear, (-.28, .07, -.01), (.28, .22, .07), .0105), lined)
T.add("head", mesh_of(antlers, (-.30, .18, -.04), (.30, .51, .10), .0135), felted(BARK, .34, .0014), key="antlers")
T.add("arm", mesh_of(arm, (-.10, -.26, -.10), (.10, .09, .10), .0145), fur("arm"), key="fur")
T.add("leg", mesh_of(leg, (-.12, -.14, -.17), (.12, .14, .12), .0165), fur("leg"), key="fur")
T.add("tail", mesh_of(tail, (-.05, -.05, -.05), (.05, .11, .11), .0110), fur("tail"), key="fur")
print("painting"); T.paint(); T.write()
