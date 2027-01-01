#!/usr/bin/env python3
"""Everything inside (and on top of) the Tonkinese powder bank in Chapter 1: hourglasses, offices, laboratory, vault, lift, old tunnel, gym and the square above.
    python3 models_src/bank.py   -> game/models/parts/bank.glb
Modern money on old foundations: walnut, brass, green leather, dark steel. One mesh each, all sharing one material (bank.gd). Anything see-through is a second mesh
ending in _g. COLOR a says what a corner is made of: .85 wood, .7 leather, .5 stone, .35 marble, .15 powder, 0 plain. Metres, Y up, -Z is the side you look at."""
import street
from street import *
street.OUT = street.OUT.parent / "bank.glb"; RNG = np.random.default_rng(7); pi = np.pi
def mat(h, kind=0., rough=.5, metal=0.): return (lin(h), kind, rough, metal)
WALNUT = mat("5a3a25", .85, .38); WALNUT2 = mat("432a1b", .85, .45); OAK = mat("8a6a45", .85, .6); PINE = mat("8d7048", .85, .8); OLDWOOD = mat("54402c", .85, .85)
GOLD = mat("b58a3c", 0, .24, .9); BRONZE = mat("6b4d2a", 0, .36, .85); STEEL = mat("6d7278", 0, .34, .85); DSTEEL = mat("2e3236", 0, .42, .7); BLACK = mat("111214", 0, .5); RUB = mat("161617", 0, .85); RUST = mat("5d3a27", 0, .8, .35)
GREENL = mat("1d3a2b", .7, .42); BROWNL = mat("3c2519", .7, .45); BLACKL = mat("17181a", .7, .42); WHITE = mat("c9cdcc", 0, .35); CREAM = mat("cfc6b0", 0, .6); PAPER = mat("d9d4c4", 0, .8); EPOXY = mat("16181a", 0, .16)
MARBLE = mat("c8c2b6", .35, .30); DMARBLE = mat("33483f", .35, .22); ROCKS = mat("8b8377", .5, .85); DROCK = mat("57524c", .5, .88); RED = mat("7d1f1a", 0, .5); REDL = mat("6a1c18", .7, .5); LEAF = mat("2f5a2c", 0, .55); LEAF2 = mat("3f6f35", 0, .55); SOIL = mat("21180f", 0, .95)
POWDER = (lin("0fa04a"), .15, .5, 2.75); STREAM = glow("58e890", 1.1); SCREEN = glow("0d3038", .5); UI = glow("6fe6d0", .9); UI2 = glow("e0b060", .9); LIGHT = glow("fff2d8", 1.5); WARM = glow("ffcf8e", 1.5); LED = glow("45ff8c", 1.4); LEDR = glow("ff3a22", 1.4); LIQ = glow("2ee070", .75); LIQ2 = glow("c8e050", .55); FLAME = glow("5aa8ff", 1.8)
GL = mat("dff4ea", 0, .05)
def T(M, prof, m, at=(0, 0, 0), n=16, axis="y", crease=34):
    """Turned on a lathe: prof = (radius, height) from the bottom to the top, outside facing out. m may be a function of the step."""
    N = len(prof); M.lathe(prof[::-1], (lambda r, k: m(N - 2 - r)) if callable(m) else m, at, n, axis, crease)
def rotz(a): c, s = np.cos(a), np.sin(a); return A([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def rod(M, a, b, r, m, n=8): M.tube([a, (A(a, float) + A(b, float)) / 2, b], r, m, n)
def knob(M, p, r, m, n=10): T(M, [(.001, -r), (r * .7, -r * .7), (r, 0), (r * .7, r * .7), (.001, r)], m, p, n)
def quad(M, a, b, c, d, m): M.tri([a, b, c, d], [[0, 1, 2], [0, 2, 3]], m)  # anticlockwise as you look at it
def face(M, x, y, z, w, h, m): quad(M, (x + w / 2, y - h / 2, z), (x - w / 2, y - h / 2, z), (x - w / 2, y + h / 2, z), (x + w / 2, y + h / 2, z), m)  # a flat picture facing -Z

# ---------- hourglasses ----------
_b = A([(.021, 0), (.024, .018), (.046, .045), (.088, .082), (.122, .125), (.138, .170), (.136, .205), (.118, .232), (.098, .243)]); _u = np.linspace(0, 8, 17); BULB = [tuple(q) for q in np.stack([smooth(_u, range(9), _b[:, 0]), smooth(_u, range(9), _b[:, 1])], 1)]  # from the neck outwards
ROUGH_BULB = [tuple(q) for q in _b[[0, 2, 3, 5, 6, 8]]]
def hour(M, G, at=(0, 0, 0), s=1., n=24, full=True, left=.55):
    """.6 tall: turned walnut and brass plates, four brass columns, two blown bulbs, green powder running through."""
    o = A(at, float); q = lambda p: [(r * s, y * s) for r, y in p]; put = lambda y: o + [0, y * s, 0]
    if not full:
        pl = [(.001, 0), (.20, 0), (.20, .03), (.11, .05), (.001, .05)]; T(M, q(pl), lambda i: GOLD if i == 1 else WALNUT2, o, n); T(M, q([(r, .6 - y) for r, y in pl[::-1]]), lambda i: GOLD if i == 2 else WALNUT2, o, n)
    plate = [(.001, 0), (.196, 0), (.206, .006), (.206, .016), (.198, .022), (.198, .034), (.186, .040), (.172, .042), (.166, .050), (.112, .052), (.104, .060), (.096, .058), (.001, .058)]; pm = lambda i: GOLD if i in (1, 2, 3, 7, 9, 10) else WALNUT2
    if full: T(M, q(plate), pm, o, n); T(M, q([(r, .6 - y) for r, y in plate[::-1]]), lambda i: pm(len(plate) - 2 - i), o, n)
    if full: T(M, q([(.03, .6), (.05, .604), (.055, .612), (.03, .622), (.018, .632), (.028, .645), (.030, .655), (.018, .668), (.001, .672)]), GOLD, o, 14)
    col = [(.016, .04), (.019, .055), (.012, .065), (.0085, .10), (.010, .20), (.0155, .265), (.019, .285), (.019, .315), (.0155, .335), (.010, .40), (.0085, .50), (.012, .535), (.019, .545), (.016, .56)] if full else [(.012, .05), (.012, .55)]
    for k in range(4): a = pi / 4 + k * pi / 2; T(M, q(col), GOLD, o + A([.172 * np.cos(a), 0, .172 * np.sin(a)]) * s, 8 if full else 3)
    T(M, q([(.026, .284), (.034, .288), (.040, .296), (.040, .304), (.034, .312), (.026, .316)]), GOLD, o, max(6, n // 2))
    if G: T(G, q([(r, .3 - y) for r, y in BULB[::-1]]), GL, o, n); T(G, q([(r, .3 + y) for r, y in BULB]), GL, o, n)
    B_ = BULB if full else ROUGH_BULB; k_ = .955; top = [(r * k_, .3 + y) for r, y in B_ if y <= .13]; rt = top[-1][0]; T(M, q([(.006, .3)] + top + [(rt * .8, .408), (rt * .45, .372), (.001, .345)]), POWDER, o, n, "y", 50)
    lo = [(r * k_, .3 - y) for r, y in B_ if y >= .15][::-1]; T(M, q([(.001, .0575)] + lo + [(.116, .134), (.082, .150), (.046, .172), (.018, .188), (.001, .192)]), POWDER, o, n, "y", 50); T(M, q([(.0045, .17), (.0035, .31)]), STREAM, o, 6)
def hourglass(): M, G = Mesh("hourglass"), Mesh("hourglass_g"); hour(M, G); return [M, G]
def plinth():
    M = Mesh("plinth"); M.box((0, .04, 0), (.80, .08, .80), DSTEEL, .012); M.box((0, .40, 0), (.66, .66, .66), DMARBLE, .015); M.box((0, .76, 0), (.76, .07, .76), DMARBLE, .018); M.box((0, .085, 0), (.72, .03, .72), GOLD, .006); M.box((0, .72, 0), (.70, .02, .70), GOLD, .004)
    M.slab((0, .42, -.335), (.30, .16, .012), GOLD, .004); return [M]

# ---------- offices ----------
def drawers(M, x, z, w, h, d, k, m=WALNUT, hm=GOLD, y0=.08):
    M.box((x, y0 + h / 2, z), (w, h, d), shade(m, .8)); e = h / k
    for i in range(k): M.slab((x, y0 + e * (i + .5), z - d / 2 - .008), (w - .03, e - .02, .018), m, .005); M.box((x, y0 + e * (i + .62), z - d / 2 - .030), (w * .34, .012, .012), hm); [M.box((x + sd * w * .15, y0 + e * (i + .62), z - d / 2 - .022), (.012, .012, .022), hm) for sd in (-1, 1)]
def monitor(M, x, y, z, w=.72, h=.42, yaw=0., seed=0, stand=True):
    r = np.random.default_rng(seed); R_ = roty(yaw); c = A([x, y, z], float); P = lambda a, b, d: c + R_ @ A([a, b, d]); M.box(c, (w, h, .025), BLACK, .008, R_); M.box(P(0, 0, .022), (w * .55, h * .55, .03), BLACK, .01, R_)
    def scr(a, b, ww, hh, m, d=-.0135): quad(M, P(a + ww / 2, b - hh / 2, d), P(a - ww / 2, b - hh / 2, d), P(a - ww / 2, b + hh / 2, d), P(a + ww / 2, b + hh / 2, d), m)
    scr(0, 0, w - .03, h - .03, SCREEN); scr(0, h * .41, w - .05, .022, UI, -.0145)
    k = 7
    for i in range(k): bh = h * r.uniform(.12, .5); scr(w * (.40 - .055 * i), -h * .36 + bh / 2, w * .035, bh, UI2 if i == 3 else UI, -.0145)
    for i in range(7): ww = w * r.uniform(.14, .36); scr(-w * .44 + ww / 2, h * (.27 - .085 * i), ww, .010, UI, -.0145)
    if stand: M.box(P(0, -h * .5 - .03, .035), (.05, .20, .02), DSTEEL, .004, R_); M.box(P(0, -h * .5 - .125, .02), (.26, .014, .18), DSTEEL, .004, R_)
def lampshade(M, x, y, z):  # a banker's lamp
    T(M, [(.001, 0), (.085, 0), (.085, .012), (.05, .022), (.014, .03), (.010, .20), (.016, .21), (.001, .215)], GOLD, (x, y, z), 14); a = np.linspace(-.12, pi + .12, 9); g = [[(x + sx, y + .225 + .062 * np.sin(t), z - .078 * np.cos(t)) for t in a] for sx in (-.14, .14)]; M.grid(g, mat("0f4a2c", 0, .12), True); M.grid([[(p[0], p[1] - .004, z + (p[2] - z) * .94) for p in r] for r in g], LIGHT, False)
    for sx in (-.14, .14): M.tri([(x + sx, y + .225 + .062 * np.sin(t), z - .078 * np.cos(t)) for t in a], [[0, i, i + 1] if sx < 0 else [0, i + 1, i] for i in range(1, 8)], GOLD)
def desk():
    """Whoever works here sits on the -Z side; the panel faces everyone else."""
    M = Mesh("desk"); M.box((0, .838, 0), (2.30, .045, 1.05), WALNUT, .012); M.box((0, .808, 0), (2.24, .016, .99), GOLD); M.box((0, .8625, -.20), (.96, .006, .56), GREENL); [drawers(M, sd * .84, .02, .46, .70, .86, 3) for sd in (-1, 1)]
    M.box((0, .46, .40), (1.24, .66, .03), WALNUT2); [M.box((x, .46, .425), (.52, .50, .02), WALNUT, .008) for x in (-.30, .30)]
    for x in (-.84, .84): M.box((x, .46, .455), (.38, .54, .02), WALNUT, .008); [M.box((x + sx, .04, .02 + z), (.05, .08, .05), GOLD, .006) for sx in (-.19, .19) for z in (-.38, .38)]
    monitor(M, .30, 1.20, .12, seed=1); M.box((.30, .876, -.22), (.46, .018, .15), BLACK, .005); [M.box((.30, .887, -.27 + .034 * i), (.43, .008, .025), DSTEEL) for i in range(4)]; M.box((-.03, .876, -.22), (.06, .022, .10), BLACK, .008)
    lampshade(M, -.86, .86, .18); M.box((-.62, .872, -.20), (.22, .020, .30), PAPER, .0, roty(.15)); M.box((-.60, .886, -.19), (.21, .008, .29), mat("7a2a22", 0, .7), .0, roty(-.08)); M.box((.90, .880, -.12), (.20, .035, .22), BLACK, .008, roty(-.2)); M.box((.845, .912, -.12), (.055, .03, .22), BLACK, .012, roty(-.2))
    T(M, [(.001, 0), (.034, 0), (.038, .09), (.032, .09), (.030, .07), (.001, .07)], CREAM, (.86, .861, .25), 10); return [M]
def chair(name, back, leather):
    M = Mesh(name); T(M, [(.028, .10), (.028, .30), (.019, .30), (.019, .44)], STEEL, n=10)
    for k in range(5): a = k * 2 * pi / 5; e = A([.29 * np.cos(a), .075, .29 * np.sin(a)]); M.tube([(0, .135, 0), e * .6 + [0, .05, 0], e], [.030, .022, .016], STEEL, 6); T(M, [(.001, -.012), (.032, -.012), (.032, .012), (.001, .012)], RUB, e - [0, .042, 0], 8, "x")
    M.box((0, .455, 0), (.46, .03, .44), BLACK, .01); M.box((0, .505, -.01), (.52, .09, .50), leather, .035)
    lean = rotx(.16); h = back; M.box(A([0, .56, .235]) + lean @ A([0, h / 2, 0]), (.50, h, .075), leather, .03, lean); k = 3 if back < .6 else 4
    for i in range(k): M.box(A([0, .56, .235]) + lean @ A([0, h * (i + .5) / k, -.042]), (.42, h / k - .018, .035), leather, .016, lean)
    M.box(A([0, .56, .235]) + lean @ A([0, h * .35, .05]), (.09, h * .8, .02), STEEL, .005, lean)
    for sd in (-1, 1): M.tube([(sd * .24, .46, .06), (sd * .305, .48, .06), (sd * .305, .68, .04)], .013, STEEL, 6); M.box((sd * .305, .70, -.02), (.055, .035, .30), leather, .014)
    return [M]
def sidechair():
    M = Mesh("sidechair")
    for sd in (-1, 1): M.tube([(sd * .21, .0, -.20), (sd * .21, .42, -.19), (sd * .21, .44, .17), (sd * .21, .0, .24)], .013, STEEL, 6); M.tube([(sd * .21, .43, .17), (sd * .20, .70, .23), (sd * .19, .92, .28)], .013, STEEL, 6)
    M.box((0, .465, -.01), (.46, .055, .44), BROWNL, .022); M.box((0, .77, .245), (.42, .30, .045), BROWNL, .018, rotx(.2)); return [M]
def console():
    M = Mesh("console"); M.box((0, .05, .05), (3.1, .10, .62), BLACK); M.box((0, .42, .08), (3.2, .66, .66), DSTEEL, .012)
    for i in range(4): x = -1.18 + i * .787; M.slab((x, .42, -.262), (.74, .58, .02), shade(DSTEEL, 1.25), .006); [M.box((x, .24 + .045 * j, -.276), (.44, .012, .008), BLACK) for j in range(5)]; M.box((x + .26, .62, -.276), (.03, .10, .012), STEEL)
    R_ = rotx(-.20); M.box((0, .80, -.10), (3.2, .05, .56), DSTEEL, .012, R_); P = lambda x, d, h=.03: A([x, .80, -.10]) + R_ @ A([0, h, d])
    for x in (-.95, .0, .95): M.box(P(x, -.10), (.50, .016, .17), BLACK, .005, R_); [M.box(P(x, -.155 + .036 * i, .041), (.46, .008, .026), DSTEEL, .0, R_) for i in range(4)]
    for i in range(18): M.box(P(-1.45 + i * .17, .14, .034), (.035, .018, .035), [LED, UI2, LEDR, STEEL][int(RNG.integers(0, 4))], .0, R_)
    for i in range(5): T(M, [(.001, 0), (.020, 0), (.016, .03), (.001, .03)], STEEL, P(-.60 + i * .07, .08, .026), 8)
    M.box((0, 1.60, .30), (3.1, 1.30, .05), BLACK, .01); [M.box((x, 1.30, .36), (.07, 1.9, .07), DSTEEL) for x in (-1.3, 0, 1.3)]
    for i in range(3):
        for j in range(2): monitor(M, -1.02 + i * 1.02, 1.30 + j * .60, .22 - (.05 if i == 1 else 0), .96, .54, [.14, 0, -.14][i] * -1, 10 + i * 2 + j, False)
    T(M, [(.022, .84), (.018, .86), (.008, .88), (.008, 1.06)], DSTEEL, (.52, 0, -.06), 8); M.tube([(.52, 1.06, -.06), (.52, 1.12, -.10), (.52, 1.12, -.20)], [.008, .008, .016], BLACK, 8); return [M]
def safe():
    M = Mesh("safe"); M.box((0, .71, .02), (1.10, 1.22, .84), DSTEEL, .035); [M.box((x, .05, z), (.14, .10, .14), BLACK, .01) for x in (-.42, .42) for z in (-.28, .32)]
    M.slab((0, .71, -.405), (.98, 1.10, .03), BLACK, .008); M.slab((-.01, .71, -.43), (.88, 1.0, .06), mat("27352f", 0, .34, .55), .018); M.slab((-.01, .71, -.462), (.76, .88, .008), GOLD); M.slab((-.01, .71, -.465), (.74, .86, .01), mat("27352f", 0, .34, .55))
    for y in (.38, 1.04): T(M, [(.001, -.09), (.03, -.09), (.036, -.07), (.036, .07), (.03, .09), (.001, .09)], STEEL, (.47, y, -.445), 10)
    c = A([-.01, .60, -.50]); T(M, [(.10, 0), (.09, .03), (.05, .035), (.045, .07), (.001, .075)][::-1] and [(.001, -.075), (.045, -.07), (.05, -.035), (.09, -.03), (.10, 0)], STEEL, c + [0, 0, .03], 20, "z")
    for k in range(5): a = k * 2 * pi / 5 + pi / 2; d = A([np.cos(a), np.sin(a), 0]); rod(M, c + d * .03 + [0, 0, -.02], c + d * .20 + [0, 0, -.02], .012, GOLD); knob(M, c + d * .21 + [0, 0, -.02], .022, GOLD, 8)
    d0 = A([-.01, .93, -.47]); T(M, [(.001, -.05), (.035, -.05), (.040, -.03), (.075, -.025), (.082, 0)], STEEL, d0, 24, "z"); [M.box(d0 + [.066 * np.cos(t), .066 * np.sin(t), -.028], (.004, .014, .004), WHITE, .0, rotz(t - pi / 2)) for t in np.linspace(0, 2 * pi, 25)[:-1]]
    M.slab((-.01, 1.12, -.474), (.26, .07, .008), GOLD, .003); return [M]
def bookcase():
    M = Mesh("bookcase"); W, H, D = 1.96, 2.25, .42; M.box((0, H / 2, D / 2 - .02), (W, H, .03), WALNUT2); [M.box((x, H / 2, 0), (.05, H, D), WALNUT, .006) for x in (-W / 2, 0, W / 2)]; M.box((0, .05, 0), (W, .10, D), WALNUT2); M.box((0, H + .02, -.01), (W + .10, .06, D + .06), WALNUT, .015)
    rows = [.82, 1.18, 1.54, 1.90]; cols = ["4d1f1a", "1f3b2c", "22304a", "5a4526", "2b2b2e", "6b5a3a", "3a2330"]
    for y in rows: M.box((0, y, 0), (W - .04, .028, D - .03), WALNUT)
    for sd in (-.5, .5):
        M.slab((sd * W / 2, .45, -D / 2 - .004), (W / 2 - .05, .66, .022), WALNUT, .008); M.box((sd * W / 2 - np.sign(sd) * .36, .52, -D / 2 - .03), (.014, .12, .014), GOLD)
        for y in rows:
            x = sd * W / 2 - .44
            while x < sd * W / 2 + .40:
                if RNG.random() < .10: x += RNG.uniform(.05, .14); continue
                w = RNG.uniform(.03, .065); h = RNG.uniform(.20, .30); M.box((x + w / 2, y + .014 + h / 2, -.03 + RNG.uniform(-.02, .02)), (w - .003, h, .22), mat(cols[int(RNG.integers(0, 7))], .7, .6)); x += w
    return [M]
def filing(): M = Mesh("filing"); [drawers(M, x, .0, .48, 1.26, .58, 4, mat("3a4440", 0, .45, .4), STEEL, .03) for x in (-.245, .245)]; M.box((0, 1.30, 0), (1.0, .02, .62), DSTEEL); M.box((-.2, 1.36, .02), (.32, .10, .36), mat("8a7a58", 0, .8)); return [M]
def bin_(): M = Mesh("bin"); T(M, [(.001, .0), (.13, 0), (.16, .36), (.168, .37), (.155, .37), (.13, .05), (.001, .05)], DSTEEL, n=14); return [M]
def coatstand():
    M = Mesh("coatstand"); T(M, [(.001, 0), (.17, 0), (.17, .025), (.05, .05), (.022, .08), (.018, 1.0), (.024, 1.02), (.018, 1.04), (.016, 1.72), (.03, 1.74), (.001, 1.80)], WALNUT2, n=12)
    for k in range(4): a = k * pi / 2; d = A([np.cos(a), 0, np.sin(a)]); M.tube([d * .01 + [0, 1.58, 0], d * .12 + [0, 1.56, 0], d * .17 + [0, 1.66, 0]], .011, GOLD, 6); knob(M, d * .17 + A([0, 1.67, 0]), .018, GOLD, 8)
    return [M]
def sofa(name, w):
    M = Mesh(name); L = GREENL; M.box((0, .20, .02), (w - .1, .20, .78), L, .03); [T(M, [(.022, 0), (.034, .10)], WALNUT2, (x, 0, z), 8) for x in (-w / 2 + .12, w / 2 - .12) for z in (-.30, .34)]; k = max(1, round((w - .44) / .62)); cw = (w - .44) / k
    for i in range(k):
        x = -(w - .44) / 2 + cw * (i + .5); M.box((x, .375, -.04), (cw - .012, .17, .66), L, .05)
        for a in range(2):  # a buttoned back
            for b in range(2): M.box((x + cw * (a - .5) / 2, .53 + .15 * b, .245 + .03 * b), (cw / 2 - .006, .155, .10), L, .042, rotx(.16))
        [knob(M, (x + cw * (a - .5) / 2 * 0 + cw * a / 2 - cw / 4, .605, .200), .010, GOLD, 6) for a in range(2)]
    M.box((0, .48, .34), (w - .2, .48, .14), L, .03); M.tube([(-w / 2 + .10, .78, .33), (0, .78, .33), (w / 2 - .10, .78, .33)], .085, L, 12)
    for sd in (-1, 1): x = sd * (w / 2 - .11); M.box((x, .34, .0), (.18, .46, .78), L, .03); M.tube([(x, .60, -.40), (x, .60, 0), (x, .62, .36)], .105, L, 12); T(M, [(.001, -.012), (.07, -.010), (.10, .0)], GOLD, (x, .60, -.40), 14, "z")
    return [M]
def plant():
    M = Mesh("plant"); M.box((0, .03, 0), (.40, .06, .40), BLACK); p = [(.19, .05), (.25, .50), (.265, .52), (.265, .56), (.235, .56), (.23, .50)]; g = [[(r * sx * 1., y, r * sz) for sx, sz in ((-1, -1), (-1, 1), (1, 1), (1, -1), (-1, -1))] for r, y in p]; M.grid(g, lambda r, c: GOLD if r in (1, 2, 3) else BRONZE, False, 10); M.box((0, .49, 0), (.46, .02, .46), SOIL)
    for k in range(9):
        a = k * 2.4; ln = RNG.uniform(.55, .95); hi = RNG.uniform(.75, 1.25) * (1 - .25 * ln); d = A([np.cos(a), 0, np.sin(a)]); pts = [A([0, .5, 0]) + d * (ln * t ** 1.7) + A([0, hi * (1.35 * t - .55 * t ** 3), 0]) for t in np.linspace(0, 1, 8)]; M.tube(pts, np.linspace(.011, .003, 8), LEAF, 4); sdv = np.cross(d, [0, 1, 0]); m = LEAF if k % 2 else LEAF2
        for i in range(2, 8):
            for sd in (-1, 1):
                L = .30 * (1 - abs(i - 4.2) / 6.5); b = pts[i]; t = pts[i] - pts[i - 1]; t /= np.linalg.norm(t); e = b + sdv * sd * L * .75 + t * L * .6 - [0, L * .34, 0]; mid = b + sdv * sd * L * .42 + t * L * .28 - [0, L * .02, 0]; w = t * .022; M.tri([b - w, b + w, mid + w * 1.5, e, mid - w * 1.5], [[0, 1, 2], [0, 2, 4], [4, 2, 3], [0, 2, 1], [0, 4, 2], [4, 3, 2]], m, 5)
    return [M]
def crest():
    """The bank's seal: an hourglass in a ring, 1 m across."""
    M = Mesh("crest"); T(M, [(.40, -.03), (.42, -.055), (.47, -.06), (.50, -.03), (.50, 0)], GOLD, (0, .5, 0), 36, "z"); T(M, [(.001, -.018), (.41, -.018)], mat("16301f", 0, .35, .3), (0, .5, 0), 36, "z")
    for y in (.20, .80): M.slab((0, y, -.04), (.46, .05, .05), GOLD, .012)
    for sd in (-1, 1): [M.slab((sd * .19, .5, -.035), (.028, .56, .03), GOLD, .008)]
    def bulb(s):  # half a glass each way
        pr = [(.016, .0), (.05, .05), (.11, .11), (.135, .18), (.12, .25)]; f = [[(x * sd, .5 + s * y, -.055) for sd in (1, -1)] for x, y in pr]; M.grid(f, GOLD, s < 0, 10); M.grid([[(x * sd * .78, .5 + s * (y + .004) * .96, -.058) for sd in (1, -1)] for x, y in (pr[1:4] if s > 0 else pr[1:5])], LED, s < 0, 10)
    bulb(1); bulb(-1); return [M]
def sconce():
    M = Mesh("sconce"); M.slab((0, 0, -.01), (.13, .46, .03), GOLD, .01); M.slab((0, .0, -.028), (.07, .38, .01), BRONZE, .004)
    for y in (-.13, .13): M.box((0, y, -.07), (.03, .03, .09), GOLD)
    T(M, [(.001, -.19), (.050, -.19), (.050, -.165)], GOLD, (0, 0, -.13), 12); T(M, [(.043, -.165), (.043, .165)], WARM, (0, 0, -.13), 12); T(M, [(.050, .165), (.050, .19), (.03, .205), (.001, .21)], GOLD, (0, 0, -.13), 12); return [M]
def floorlamp():
    M = Mesh("floorlamp"); T(M, [(.001, 0), (.16, 0), (.16, .02), (.03, .035), (.012, .05), (.012, 1.42)], GOLD, n=14); T(M, [(.20, 1.36), (.13, 1.66)], glow("e8c48a", .55), n=18); T(M, [(.13, 1.655), (.195, 1.365)], WARM, n=18); return [M]
def painting(name, seed):
    r = np.random.default_rng(seed); M = Mesh(name); W, H = 1.5, 1.05
    for a, b, c, d in ((0, H / 2, W + .16, .10), (0, -H / 2, W + .16, .10), (-W / 2, 0, .10, H - .0), (W / 2, 0, .10, H - .0)): M.slab((a, b, -.03), (c, d, .06), GOLD, .02); M.slab((a * .955, b * .94, -.02), (c * .96, d * .8, .05), BRONZE, .01)
    pal = [["2a3550", "55607a", "8d7f78", "3b4a44", "24302a", "151d19"], ["a08a5e", "b59a70", "7e6a58", "54503a", "363a26", "1d2014"]][seed % 2]; w, h = W - .1, H - .1; base = [h / 2, .20 * h, .02 * h, -.14 * h, -.28 * h]
    face(M, 0, 0, -.008, w, h, mat(pal[0], 0, .55)); face(M, 0, h * .22, -.009, w, h * .30, mat(pal[1], 0, .55)); xs = np.linspace(-w / 2, w / 2, 15)
    for i in range(1, 5):
        ys = base[i] + np.convolve(r.normal(0, .11 / i ** .5, 17), [.25, .5, .25], "valid") * h; z = -.009 - .002 * i; M.grid([[(x, -h / 2, z) for x in xs], [(x, y, z) for x, y in zip(xs, ys)]], mat(pal[i + 1], 0, .55), True)
    T(M, [(.001, -.0125), (.05, -.0125)], mat("d8cda8", 0, .5), (r.uniform(-.4, .4), h * .26, 0), 16, "z"); M.slab((0, -H / 2 - .10, -.01), (.24, .05, .012), GOLD, .003); return [M]
def firedoor():
    M = Mesh("firedoor")
    for x, w, h, y in ((-1.06, .14, 2.72, 1.36), (1.06, .14, 2.72, 1.36), (0, 2.26, .14, 2.70)): M.slab((x, y, -.06), (w, h, .12), DSTEEL, .012)
    for sd in (-1, 1): x = sd * .495; M.slab((x, 1.31, -.03), (.97, 2.60, .06), mat("23402f", 0, .45, .3), .008); M.slab((x, .18, -.064), (.86, .28, .006), STEEL); M.slab((x, 1.02, -.085), (.80, .05, .03), STEEL, .01); [M.slab((x + k * .36, 1.02, -.07), (.05, .09, .03), DSTEEL) for k in (-1, 1)]; M.slab((x + sd * .0, 1.80, -.062), (.30, .62, .01), BLACK, .003); M.slab((x, 1.80, -.068), (.25, .57, .004), glow("8fa890", .35))
    return [M]
def troffer():
    M = Mesh("troffer"); M.box((0, .0, 0), (2.5, .05, .9), DSTEEL); [M.box((x, -.035, z), (w, .05, d), STEEL, .006) for x, z, w, d in ((0, -.43, 2.5, .05), (0, .43, 2.5, .05), (-1.225, 0, .05, .9), (1.225, 0, .05, .9), (0, 0, 2.5, .05))]
    for z in (-.215, .215): M.box((0, -.030, z), (2.38, .012, .36), LIGHT); [M.box((x, -.045, z), (.012, .03, .37), STEEL) for x in np.linspace(-1.1, 1.1, 12)]
    return [M]
def alarm(): M = Mesh("alarm"); M.slab((0, 0, -.03), (.34, .42, .06), RED, .015); M.slab((0, .0, -.064), (.25, .25, .01), WHITE, .003); T(M, [(.001, -.05), (.06, -.045), (.075, -.02), (.08, 0)], LEDR, (0, 0, -.068), 18, "z"); M.slab((0, .16, -.064), (.24, .035, .006), WHITE); M.box((0, .27, -.05), (.16, .08, .08), LEDR, .02); return [M]
def mapboard():
    M = Mesh("mapboard"); W, H = 7.6, 2.3; M.slab((0, 0, -.02), (W, H, .04), mat("1a2a2c", 0, .5)); [M.slab((a, b, -.05), (c, d, .07), WALNUT, .015) for a, b, c, d in ((0, H / 2, W + .16, .12), (0, -H / 2, W + .16, .12), (-W / 2, 0, .12, H), (W / 2, 0, .12, H))]
    for i in range(1, 12): face(M, -W / 2 + i * W / 12, 0, -.0415, .006, H - .1, mat("2c4446", 0, .5))
    for i in range(1, 4): face(M, 0, -H / 2 + i * H / 4, -.0415, W - .1, .006, mat("2c4446", 0, .5))
    isl = [(-2.3, .25, 1.05, .62, "6e6a48"), (.2, -.15, 1.25, .78, "5f6b47"), (2.45, .30, .85, .58, "75603f"), (1.45, -.80, .42, .22, "66684a"), (-.95, .82, .48, .20, "5a6650")]
    for k, (x, y, a, b, c) in enumerate(isl):
        t = np.linspace(0, 2 * pi, 29)[:-1]; r = 1 + .16 * np.sin(3 * t + k) + .10 * np.sin(5 * t + 2 * k) + .07 * np.sin(8 * t + 3 * k); e = np.stack([x - a * r * np.cos(t), y + b * r * np.sin(t)], 1); n = len(e); o = [(px, py, -.056) for px, py in e]; u = [(px + (px - x) * .02, py + (py - y) * .02, -.041) for px, py in e]
        M.tri(o + u + [(x, y, -.060)], [[i, (i + 1) % n, 2 * n] for i in range(n)] + [[n + i, n + (i + 1) % n, (i + 1) % n] for i in range(n)] + [[n + i, (i + 1) % n, i] for i in range(n)], mat(c, .5, .8), 30)
    pins = [(-2.7, .45), (-1.9, .0), (-.4, .15), (.5, -.35), (1.0, .1), (2.3, .5), (2.8, .1), (1.45, -.8)]
    for a, b in ((0, 1), (1, 2), (2, 3), (2, 4), (4, 5), (5, 6), (3, 7)): p, q = A([*pins[a], -.085]), A([*pins[b], -.085]); M.tube([p, (p + q) / 2 + [0, 0, -.03], q], .008, LED, 4)
    for i, p in enumerate(pins): T(M, [(.001, -.05), (.028, -.045), (.036, -.03), (.028, 0)], LEDR if i == 2 else GOLD, (*p, -.055), 10, "z")
    return [M]
def table():
    M = Mesh("table"); L, W = 7.0, 2.6; u = np.linspace(-1, 1, 15); hw = lambda t: W / 2 * (1 - .16 * t ** 2); rim = [(L / 2 * t, hw(t)) for t in u] + [(L / 2 * t, -hw(t)) for t in u[::-1]]; n = len(rim)
    def sheet(k, y0, y1, m, mt=None):
        o = [(x * k, y1, z * k) for x, z in rim]; b = [(x * k, y0, z * k) for x, z in rim]; M.tri(o + b + [(0, y1, 0)], [[i, (i + 1) % n, 2 * n] for i in range(n)] + [f for i in range(n) for f in ([n + i, n + (i + 1) % n, i], [n + (i + 1) % n, (i + 1) % n, i])], [mt or m] * n + [m] * (2 * n), 20)
    sheet(.985, .70, .735, GOLD); sheet(1., .735, .795, WALNUT); sheet(.90, .795, .7965, GOLD); sheet(.893, .7965, .7985, WALNUT2)
    for x in (-2.1, 2.1): M.box((x, .37, 0), (1.5, .68, .9), WALNUT2, .02); M.box((x, .04, 0), (1.7, .08, 1.1), GOLD, .01); [M.slab((x + k * .36, .39, -.46), (.62, .46, .02), WALNUT, .01) for k in (-1, 1)]
    M.box((0, .815, 0), (1.1, .035, .9), BLACK, .012); T(M, [(.36, .83), (.36, .84), (.33, .84)], LED, n=28)
    for x in (-2.7, -1.6, 1.6, 2.7):
        for sd in (-1, 1): z = sd * .78; M.box((x, .803, z), (.30, .010, .40), GREENL, .0, roty(.06 * sd * x)); M.box((x, .811, z), (.26, .006, .35), PAPER, .0, roty(.06 * sd * x)); T(M, [(.001, .80), (.026, .80), (.032, .90), (.028, .90), (.024, .81), (.001, .81)], mat("a9c2c4", 0, .08), (x + .28, 0, z + .05), 8); M.box((x - .22, .812, z), (.012, .012, .14), GOLD)
    return [M]
def seminar():
    M = Mesh("seminar"); M.box((0, .775, 0), (4.0, .045, 1.2), OAK, .012)
    for x in (-1.75, 1.75): [M.tube([(x, .75, z * .9), (x, .40, z), (x, .0, z * 1.1)], .022, DSTEEL, 8) for z in (-.45, .45)]; rod(M, (x, .72, -.42), (x, .72, .42), .018, DSTEEL)
    rod(M, (-1.75, .70, 0), (1.75, .70, 0), .018, DSTEEL); [M.box((x, .803, z), (.22, .010, .30), PAPER if k % 2 else mat("7a2a22", 0, .7), .0, roty(.2 * k)) for k, (x, z) in enumerate([(-1.4, -.2), (-.5, .25), (.4, -.22), (1.3, .18)])]; return [M]

# ---------- laboratory and vault ----------
def flask(M, G, x, y, z, r=.085, m=LIQ, lv=.5):  # round-bottomed
    a = np.linspace(-pi / 2, pi / 2 - .30, 9); p = [(max(.001, r * np.cos(t)), r * np.sin(t)) for t in a]; T(G, p + [(r * .28, r * 1.1), (r * .28, r * 2.0), (r * .36, r * 2.05)], GL, (x, y + r, z), 16); b = np.linspace(-pi / 2, np.arcsin(lv * 2 - 1), 6); T(M, [(max(.001, .93 * r * np.cos(t)), .93 * r * np.sin(t)) for t in b] + [(.001, .93 * r * (lv * 2 - 1) + .0005)], m, (x, y + r, z), 14)
def conical(M, G, x, y, z, s=1., m=LIQ):
    T(G, [(.001, 0), (.075 * s, 0), (.078 * s, .012 * s), (.022 * s, .14 * s), (.022 * s, .18 * s), (.028 * s, .185 * s)], GL, (x, y, z), 14); T(M, [(.001, .003), (.070 * s, .004), (.071 * s, .012 * s), (.045 * s, .07 * s), (.001, .0705 * s)], m, (x, y, z), 12)
def stand(M, x, y, z, h=.55): M.box((x, y + .01, z), (.16, .02, .22), DSTEEL, .004); rod(M, (x, y, z + .07), (x, y + h, z + .07), .006, STEEL, 6); rod(M, (x, y + h * .75, z + .07), (x, y + h * .75, z - .04), .005, STEEL, 5)
def bench(name, kit):
    M, G = Mesh(name), Mesh(name + "_g"); TOP = .98; M.box((0, .05, 0), (5.9, .10, .95), BLACK); M.box((0, .50, 0), (6.0, .80, 1.06), shade(WHITE, .75)); M.box((0, .955, 0), (6.2, .05, 1.25), EPOXY, .012)
    for sd in (-1, 1):
        for i in range(8):
            x = -2.625 + i * .75; z = sd * .535
            for y, h in (((.76, .22), (.40, .46)) if i % 3 else ((.80, .15), (.625, .15), (.39, .28), (.19, .09))): M.box((x, y, z), (.725, h, .022), WHITE, .005); M.box((x, y + h * .30, z + sd * .022), (.20, .014, .014), STEEL)
    for x in (-2.9, 0, 2.9): [M.box((x, 1.28, z), (.035, .62, .035), STEEL) for z in (-.14, .14)]
    for y in (1.26, 1.56): M.box((0, y, 0), (5.9, .025, .34), mat("aebcbc", 0, .2), .005); [M.box((0, y + .03, z), (5.9, .01, .01), STEEL) for z in (-.165, .165)]
    M.box((0, 1.535, 0), (5.6, .018, .10), LIGHT)
    cols = [LIQ, mat("5b3a1c", 0, .15), LIQ2, mat("c9d4d2", 0, .2), LIQ, mat("28445a", 0, .15)]
    for i in range(16):  # bottles on the shelves
        x = -2.7 + i * .36 + RNG.uniform(-.05, .05); y = 1.2725 if i % 2 else 1.5725; r = RNG.uniform(.035, .055); h = RNG.uniform(.11, .18); T(M, [(.001, 0), (r, 0), (r, h * .7), (r * .45, h * .85), (r * .45, h), (r * .55, h), (r * .55, h * 1.12), (.001, h * 1.12)], lambda i_, c=cols[i % 6]: c if i_ < 3 else BLACK, (x, y, RNG.uniform(-.06, .06)), 7); M.box((x, y + h * .35, -.0), (r * 1.5, h * .3, r * 2.02), PAPER)
    for x in (-2.0, 1.1): T(M, [(.02, 0), (.02, .03), (.009, .04), (.009, .12)], STEEL, (x, TOP, -.02), 8); [M.tube([(x, TOP + .11, 0), (x, TOP + .12, sd * .05), (x, TOP + .09, sd * .09)], .007, STEEL, 5) for sd in (-1, 1)]
    for sd in (-1, 1):
        z = sd * .42
        if kit == "a":  # distilling: burner, flask, condenser, receiver
            x = sd * -1.1; stand(M, x, TOP, z, .62); T(M, [(.05, 0), (.045, .015), (.012, .025), (.012, .13), (.016, .14)], GOLD, (x, TOP, z), 10); T(M, [(.008, .14), (.012, .165), (.001, .21)], FLAME, (x, TOP, z), 8); flask(M, G, x, TOP + .23, z, .095); M.tube([(x, TOP + .42, z), (x + .06, TOP + .47, z), (x + .14, TOP + .44, z)], .012, mat("bfd0cc", 0, .08), 6)
            a, b = A([x + .14, TOP + .44, z]), A([x + .56, TOP + .25, z]); G.tube([a, (a + b) / 2, b], .032, GL, 12); M.tube([a + (b - a) * t + A([0, .016 * np.sin(t * 40), .016 * np.cos(t * 40)]) for t in np.linspace(0, 1, 26)], .005, LIQ, 4); stand(M, x + .38, TOP, z, .50); conical(M, G, x + .60, TOP, z, 1.1)
            for i in range(3): conical(M, G, sd * 1.6 + i * .2, TOP, z + .04 * (i % 2), .8 + .15 * i, LIQ if i % 2 else LIQ2)
            M.box((sd * .45, TOP + .05, z), (.34, .02, .09), OAK); M.box((sd * .45, TOP + .12, z), (.34, .015, .09), OAK); [M.box((sd * .45 + k * .16, TOP + .065, z), (.015, .13, .09), OAK) for k in (-1, 1)]
            for i in range(6): T(M, [(.001, .03), (.011, .034), (.011, .11)], LIQ if i % 3 else LIQ2, (sd * .45 - .125 + i * .05, TOP, z), 7); T(G, [(.013, .03), (.013, .19)], GL, (sd * .45 - .125 + i * .05, TOP, z), 7)
        else:  # weighing and looking: microscope, balance, centrifuge, trays of powder
            x = sd * 1.9; M.box((x, TOP + .02, z), (.17, .04, .24), BLACK, .012); M.tube([(x, TOP + .03, z + sd * -.08), (x, TOP + .20, z + sd * -.10), (x, TOP + .32, z + sd * -.03)], .022, WHITE, 8); M.box((x, TOP + .13, z + sd * .02), (.13, .012, .13), BLACK); rod(M, (x, TOP + .18, z + sd * .02), (x, TOP + .33, z + sd * .02), .022, WHITE, 10); rod(M, (x, TOP + .145, z + sd * .02), (x, TOP + .18, z + sd * .02), .012, GOLD, 8); rod(M, (x, TOP + .32, z + sd * .02), (x, TOP + .43, z + sd * .10), .018, BLACK, 10)
            x = sd * .9; M.box((x, TOP + .09, z), (.34, .18, .34), WHITE, .03); T(M, [(.15, .18), (.14, .21), (.05, .235), (.001, .24)], DSTEEL, (x, TOP, z), 20); M.box((x, TOP + .07, z + sd * .172), (.16, .05, .008), SCREEN); M.box((x, TOP + .07, z + sd * .177), (.10, .012, .004), UI)
            x = sd * -.6; M.box((x, TOP + .035, z), (.26, .07, .30), WHITE, .012); T(M, [(.001, .07), (.085, .075), (.085, .082), (.001, .082)], STEEL, (x, TOP, z - sd * .03), 16); T(M, [(.05, .082), (.022, .105), (.001, .112)], POWDER, (x, TOP, z - sd * .03), 12); M.box((x, TOP + .05, z + sd * .153), (.12, .022, .004), UI)
            for i in range(3): x = sd * -1.5 - i * .30 + .3; M.box((x, TOP + .012, z), (.25, .024, .30), STEEL, .004); M.box((x, TOP + .026, z), (.21, .012, .26), POWDER if i != 1 else CREAM)
            monitor(M, sd * 2.55, TOP + .36, z * .8, .44, .28, 0 if sd < 0 else pi, 40 + sd)
    return [M, G]
def rack():
    """Steel shelving for the vault: twelve small hourglasses, locked boxes underneath. 2.5 x 2.4 m, backs on to a wall."""
    M = Mesh("rack"); W = 2.5
    for x in (-W / 2, 0, W / 2): [M.box((x, 1.2, z), (.05, 2.4, .05), DSTEEL) for z in (-.28, .28)]
    for y in (.12, .74, 1.36, 1.98): M.box((0, y, 0), (W + .04, .04, .62), DSTEEL); M.box((0, y, -.315), (W + .04, .055, .012), GOLD)
    for i in range(6): x = -W / 2 + .21 + i * .416; M.box((x, .36, .0), (.37, .42, .50), mat("3a4046", 0, .4, .6), .012); M.slab((x, .38, -.258), (.28, .28, .012), STEEL, .004); T(M, [(.001, -.03), (.03, -.028), (.035, 0)], GOLD, (x, .38, -.262), 10, "z")
    for j, y in enumerate((.76, 1.38)):
        for i in range(5): hour(M, None, (-1.0 + i * .5, y, -.03), .86, 8, False)
    for i in range(4): M.box((-.95 + i * .6, 2.11, 0), (.46, .20, .42), mat("4b3a26", .85, .7), .008); M.box((-.95 + i * .6, 2.11, -.0), (.05, .205, .425), STEEL)
    return [M]
def vaultdoor():
    M = Mesh("vaultdoor"); W, H = 2.9, 3.6; c = A([0, 1.62, 0]); RD = 1.28; PL = mat("596066", 0, .33, .85)
    M.box((0, H / 2, .02), (W, H, .34), DSTEEL)
    for sd in (-1, 1): M.slab((sd * (W / 2 - .09), H / 2, -.17), (.18, H, .06), PL, .012); [T(M, [(.001, -.022), (.022, -.016), (.03, 0)], STEEL, (sd * (W / 2 - .09), .18 + i * .29, -.20), 8, "z") for i in range(12)]
    M.slab((0, H - .09, -.17), (W - .36, .18, .06), PL, .012); M.slab((0, .09, -.17), (W - .36, .18, .06), PL, .012)
    for f in (1, -1):  # the round door, both sides; the wheel is only outside
        z = lambda k: k if f > 0 else -k; pr = [(.001, -.30), (.52, -.30), (.56, -.275), (.60, -.275), (.64, -.30), (.98, -.30), (1.02, -.27), (1.10, -.27), (1.13, -.24), (RD, -.24), (RD + .03, -.20), (RD + .03, -.15)]; mm = lambda i: GOLD if i in (1, 3, 6, 9) else DSTEEL if i == 2 else PL
        if f > 0: T(M, pr, mm, c, 48, "z")
        else: T(M, [(r, -y - .06) for r, y in pr[::-1]], lambda i: mm(len(pr) - 2 - i), c, 32, "z")
    for k in range(16): a = (k + .5) * pi / 8; T(M, [(.001, -.035), (.035, -.03), (.042, 0)], STEEL, c + [1.19 * np.cos(a), 1.19 * np.sin(a), -.24], 10, "z")
    for k in range(8): a = (k + .5) * pi / 4; R_ = rotz(a); d = R_ @ A([1, 0, 0]); M.box(c + d * .80 + [0, 0, -.32], (.30, .10, .05), STEEL, .015, R_); rod(M, c + d * .95 + [0, 0, -.33], c + d * 1.13 + [0, 0, -.33], .035, GOLD, 10)
    hub = c + [0, 0, -.44]; T(M, [(.001, -.10), (.07, -.09), (.11, -.05), (.12, .0), (.09, .02), (.08, .15)], GOLD, hub, 20, "z"); a = np.linspace(0, 2 * pi, 33); M.tube([hub + [.44 * np.cos(t), .44 * np.sin(t), -.02] for t in a], .030, STEEL, 8)
    for k in range(5): t = k * 2 * pi / 5 + pi / 2; d = A([np.cos(t), np.sin(t), 0]); rod(M, hub + d * .06, hub + d * .56 + [0, 0, -.02], .022, STEEL, 8); knob(M, hub + d * .58 + [0, 0, -.02], .038, GOLD, 10)
    for y in (.95, 2.29): M.box((1.25, y, -.25), (.30, .30, .16), PL, .03); T(M, [(.001, -.22), (.07, -.22), (.08, -.20), (.08, .20), (.07, .22), (.001, .22)], STEEL, (1.30, y, -.30), 14)
    M.box((-1.28, 1.40, -.22), (.20, .32, .07), BLACK, .012); M.slab((-1.28, 1.50, -.257), (.15, .07, .006), UI); [M.slab((-1.28 + (i % 3 - 1) * .048, 1.42 - (i // 3) * .045, -.257), (.034, .03, .008), STEEL) for i in range(9)]; return [M]

# ---------- the atrium ----------
def column():
    """A fluted marble column, 8.5 m, with brass bands."""
    M = Mesh("column"); H = 8.5; M.box((0, .14, 0), (1.24, .28, 1.24), DMARBLE, .02); T(M, [(.60, .28), (.62, .33), (.60, .38), (.52, .41), (.50, .46), (.53, .50), (.54, .54), (.50, .58), (.455, .60)], MARBLE, n=24); T(M, [(.455, .60), (.47, .615), (.47, .675), (.455, .69)], GOLD, n=24); n = 16; g = []
    for y, r in ((.69, .44), (.78, .44), (2.6, .435), (5.0, .415), (7.45, .385), (7.55, .385)):
        row = []
        for k in range(n * 3 + 1): a = k * 2 * pi / (n * 3); q = r - (.030 if y not in (.69, 7.55) else 0) * [0, 1, 1][k % 3]; row.append((q * np.cos(a), y, q * np.sin(a)))
        g.append(row)
    M.grid(g, MARBLE, True, 24); T(M, [(.385, 7.55), (.41, 7.565), (.41, 7.63), (.385, 7.645)], GOLD, n=24); T(M, [(.385, 7.645), (.40, 7.80), (.47, 7.92), (.56, 7.99), (.57, 8.04), (.55, 8.08)], MARBLE, n=24); M.box((0, 8.17, 0), (1.18, .18, 1.18), MARBLE, .03); M.box((0, 8.38, 0), (1.32, .24, 1.32), DMARBLE, .03)
    for k in range(16): a = k * pi / 8; M.box((.475 * np.cos(a), 7.86, .475 * np.sin(a)), (.03, .16, .07), GOLD, .01, roty(-a) @ rotz(-.55))
    return [M]
def shaft():
    """One storey (9 m) of the lift's tower."""
    M = Mesh("shaft"); H = 9.0
    for k in range(6):
        a = k * pi / 3 + pi / 6; d = A([np.cos(a), 0, np.sin(a)]); R_ = roty(-a); M.box(d * 1.86 + [0, H / 2, 0], (.16, H, .07), DSTEEL, .0, R_); M.box(d * 1.94 + [0, H / 2, 0], (.03, H, .15), DSTEEL, .0, R_); M.box(d * 1.775 + [0, H / 2, 0], (.03, H, .11), STEEL, .0, R_)
        for i in range(12): M.box(d * 1.86 + [0, .375 + i * .75, 0], (.10, .05, .12), GOLD, .0, R_)
    for y in (.0, 3.0, 6.0): T(M, [(1.78, y + .02), (1.80, y), (1.98, y), (2.0, y + .03), (2.0, y + .15), (1.98, y + .18), (1.80, y + .18), (1.78, y + .16)], lambda i: GOLD if i in (2, 3, 4) else DSTEEL, n=36); T(M, [(2.004, y + .07), (2.004, y + .11)], LED, n=36)
    return [M]
def liftcar():
    """The car: you stand on y = .08. Open to the north (-Z)."""
    M, G = Mesh("liftcar"), Mesh("liftcar_g"); T(M, [(.001, -.42), (.30, -.42), (.36, -.34), (1.1, -.22), (1.45, -.16), (1.60, -.10), (1.62, .03), (1.56, .08)], lambda i: GOLD if i in (1, 5) else DSTEEL, n=36); T(M, [(1.56, .08), (1.30, .081)], GOLD, n=36); T(M, [(1.30, .081), (.52, .082)], DMARBLE, n=36); T(M, [(.52, .082), (.46, .083)], GOLD, n=36); T(M, [(.46, .083), (.001, .084)], MARBLE, n=36)
    T(M, [(1.50, 2.44), (1.62, 2.46), (1.66, 2.54), (1.66, 2.66), (1.60, 2.72), (1.25, 2.80), (1.0, 2.96), (.55, 3.04), (.5, 3.12), (.20, 3.16), (.16, 3.30), (.001, 3.32)], lambda i: GOLD if i in (1, 2, 3, 7, 9) else DSTEEL, n=36); T(M, [(.001, 2.50), (1.50, 2.44)], WALNUT2, n=36); T(M, [(.55, 2.475), (1.0, 2.455), (1.0, 2.47)], WARM, n=32)
    for k in range(9): a = -pi / 2 + .42 + k * (2 * pi - .84) / 8; d = A([np.cos(a), 0, np.sin(a)]); rod(M, d * 1.53 + [0, .06, 0], d * 1.53 + [0, 2.48, 0], .022, GOLD, 8)
    arc = lambda r, y, n=25: [(r * np.cos(a), y, r * np.sin(a)) for a in np.linspace(-pi / 2 + .42, 3 * pi / 2 - .42, n)]
    M.tube(arc(1.44, 1.02), .024, GOLD, 8); M.tube(arc(1.50, .20), .016, GOLD, 6); G.grid([arc(1.53, .09), arc(1.53, 2.46)], GL, True); G.grid([arc(1.525, .09), arc(1.525, 2.46)], GL, False)
    M.box((.95, 1.20, -1.05), (.06, .44, .20), DSTEEL, .01, roty(-.8)); [M.box(A([.95, 1.06 + .07 * i, -1.05]) + roty(-.8) @ A([-.035, 0, 0]), (.01, .035, .035), LED if i == 2 else WARM, .0, roty(-.8)) for i in range(5)]; return [M, G]

ALL = [hourglass, plinth, desk, lambda: chair("chair", .52, BLACKL), lambda: chair("boardchair", .78, GREENL), sidechair, console, safe, bookcase, filing, bin_, coatstand, lambda: sofa("sofa", 2.2), lambda: sofa("armchair", 1.06), plant, crest, sconce, floorlamp, lambda: painting("painting_a", 2), lambda: painting("painting_b", 5), firedoor, troffer, alarm, mapboard, table, seminar,
    lambda: bench("bench_a", "a"), lambda: bench("bench_b", "b"), rack, vaultdoor, column, shaft, liftcar]
if __name__ == "__main__":
    try: from bank_outside import OUTSIDE
    except ImportError: OUTSIDE = []
    write([m for f in ALL + OUTSIDE for m in f() if m.F])
