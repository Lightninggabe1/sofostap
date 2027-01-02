"""The square above the bank, the old tunnel down to it, and the soldiers' gym. Part of bank.py."""
from bank import *
RNG = np.random.default_rng(21)
GRANITE = mat("77746e", .5, .7); GRANITE2 = mat("5b5955", .5, .7); SAND = mat("94866f", .5, .8); SAND2 = mat("7c6f5b", .5, .8); CONC = mat("8a8984", .5, .9); CLOTH1 = mat("1f4a38", .7, .85); CLOTH2 = mat("c8bda0", .7, .85); WARMWIN = glow("ffc27a", .62); DARKWIN = mat("0e1420", 0, .08)

def fountain():
    """Three tiers of granite. Water levels: .66 in the basin, 1.86 in the bowl (the water itself is drawn by the game)."""
    M = Mesh("fountain"); T(M, [(4.75, 0), (4.75, .14), (4.62, .17), (4.40, .17)], GRANITE2, n=40); T(M, [(4.40, .17), (4.28, .24), (4.20, .34), (4.20, .52), (4.28, .60), (4.42, .66), (4.46, .74), (4.42, .82), (4.05, .83), (3.96, .79), (3.94, .30)], lambda i: GRANITE2 if i in (4, 5) else GRANITE, n=40); T(M, [(3.96, .30), (.001, .30)], mat("1c2a2a", .5, .6), n=40)
    for k in range(20): a = k * pi / 10; M.box((4.24 * np.cos(a), .43, 4.24 * np.sin(a)), (.10, .26, .34), GRANITE2, .02, roty(-a))
    T(M, [(1.15, .30), (1.15, .78), (1.02, .86), (.62, .92), (.50, 1.02), (.40, 1.20), (.40, 1.34), (.52, 1.44)], GRANITE, n=20); T(M, [(.52, 1.44), (.80, 1.50), (1.30, 1.64), (1.58, 1.82), (1.66, 1.90), (1.66, 1.98), (1.58, 1.98), (1.50, 1.90), (1.44, 1.80)], lambda i: GRANITE2 if i in (4, 5, 6) else GRANITE, n=28); T(M, [(1.46, 1.80), (.001, 1.80)], mat("1c2a2a", .5, .6), n=28)
    T(M, [(.50, 1.80), (.50, 2.02), (.42, 2.10), (.36, 2.30), (.40, 2.44), (.50, 2.50), (.50, 2.58), (.001, 2.58)], lambda i: GOLD if i == 5 else GRANITE, n=18)
    for k in range(8): a = k * pi / 4 + pi / 8; d = A([np.cos(a), 0, np.sin(a)]); M.box(d * 1.68 + [0, 1.93, 0], (.16, .10, .16), GOLD, .03, roty(-a)); M.box(d * 1.77 + [0, 1.915, 0], (.10, .03, .07), GOLD, .01, roty(-a))
    for k in range(8): a = k * pi / 4; d = A([np.cos(a), 0, np.sin(a)]); T(M, [(.07, .30), (.07, .36), (.05, .37), (.001, .37)], LIGHT, d * 2.9, 10)
    return [M]
def parkbench():
    M = Mesh("parkbench")
    for i in range(5): M.box((0, .49, -.27 + i * .125), (2.40, .035, .105), OLDWOOD, .010)
    for i in range(3): M.box((0, .62 + i * .14, .315 + i * .035), (2.40, .11, .03), OLDWOOD, .010, rotx(.22))
    for x in (-1.0, 1.0): M.tube([(x, .0, -.30), (x, .20, -.24), (x, .46, -.28)], .024, DSTEEL, 8); M.tube([(x, .0, .40), (x, .25, .30), (x, .50, .30), (x, .78, .37), (x, .98, .43)], .024, DSTEEL, 8); rod(M, (x, .455, -.30), (x, .455, .30), .02, DSTEEL); M.tube([(x, .47, -.27), (x, .70, -.27), (x, .73, -.18), (x, .72, .33)], .018, DSTEEL, 8)
    return [M]
def barrier():
    """A road block: a concrete wall on feet, warning stripes, a lamp each end. 3 x 1 m."""
    M = Mesh("barrier"); p = [(-.34, 0), (-.34, .12), (-.20, .34), (-.13, .95), (-.11, 1.0), (.11, 1.0), (.13, .95), (.20, .34), (.34, .12), (.34, 0)]; M.grid([[(x, y, z) for z, y in p] for x in (-1.5, 1.5)], CONC, True, 20)
    for x, f in ((-1.5, 1), (1.5, -1)): M.tri([(x, y, z) for z, y in p], [q[::f] for i in range(4) for q in ([i, i + 1, 8 - i], [i, 8 - i, 9 - i])], CONC, 10)
    tl = np.arctan2(.07, .61)
    for sd in (-1, 1):
        for i in range(9):
            x = -1.5 + (i + .5) / 3; z = lambda y: sd * (.20 - .07 * (y - .34) / .61 + .004); a, b = x - .1667, x + .1667; sh = .10; q = [(a - sh, .58, z(.58)), (b - sh, .58, z(.58)), (b + sh, .80, z(.80)), (a + sh, .80, z(.80))]; q = [(np.clip(u, -1.5, 1.5), v, w) for u, v, w in q]; quad(M, *(q if sd > 0 else q[::-1]), RED if i % 2 else WHITE)
    for x in (-1.32, 1.32): M.box((x, 1.03, 0), (.14, .06, .14), DSTEEL, .01); T(M, [(.055, 1.06), (.06, 1.15), (.045, 1.19), (.001, 1.20)], glow("ffae3a", 1.3), (x, 0, 0), 12)
    for x in (-.8, .8): T(M, [(.03, .99), (.03, 1.02), (.001, 1.02)], DSTEEL, (x, 0, 0), 8)
    return [M]
def stall():
    """A market stall: counter top at .9, striped awning on poles. Customers stand on the -Z side."""
    M = Mesh("stall"); M.box((0, .87, 0), (3.3, .06, 1.7), OLDWOOD, .012); [M.box((x, .43, z), (.09, .86, .09), OLDWOOD, .01) for x in (-1.5, 0, 1.5) for z in (-.70, .70)]
    for z in (-.76, .76): [M.box((-1.5 + .15 + i * .3, .46, z), (.285, .66, .025), shade(OLDWOOD, .8 + .07 * (i * 7 % 5)), .004) for i in range(10)]
    for x in (-1.58, 1.58): [M.box((x, .46, -.6 + i * .3), (.025, .66, .285), shade(OLDWOOD, .85), .004) for i in range(5)]
    for x in (-1.72, 1.72): rod(M, (x, 0, -.95), (x, 2.25, -.95), .03, DSTEEL); rod(M, (x, 0, .95), (x, 2.62, .95), .03, DSTEEL); rod(M, (x, 2.25, -.95), (x, 2.62, .95), .022, DSTEEL)
    n = 14; u = np.linspace(-1.95, 1.95, n + 1); dip = lambda t: -.10 * np.sin(pi * t)
    for i in range(n):
        m = CLOTH1 if i % 2 else CLOTH2; rows = [(1.20, 2.70), (.95, 2.66), (.40, 2.50), (-.20, 2.36), (-.80, 2.27), (-1.20, 2.20)]; g = [[(x, y, z) for x in (u[i], u[i + 1])] for z, y in rows]; M.grid(g, m, False, 50); M.grid([[(x, y - .012, z) for x in (u[i], u[i + 1])] for z, y in rows], shade(m, .6), True, 50)
        c = (u[i] + u[i + 1]) / 2; v = [(u[i], 2.20, -1.20), (u[i + 1], 2.20, -1.20), (u[i + 1], 2.02, -1.215), (c, 1.95, -1.22), (u[i], 2.02, -1.215)]; M.tri(v, [[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 2, 1], [0, 3, 2], [0, 4, 3]], m, 10)
    rod(M, (-1.72, 2.12, 0), (1.72, 2.12, 0), .012, DSTEEL, 6)
    for x in (-.95, 0, .95): rod(M, (x, 1.98, 0), (x, 2.42, 0), .006, BLACK, 4); T(M, [(.001, -.05), (.05, -.02), (.055, .03), (.02, .07)], WARM, (x, 1.93, 0), 10)
    for x, z in ((-1.95, .55), (1.98, .4)): M.box((x, .2, z), (.5, .40, .55), PINE, .012); [M.box((x, .09 + k * .13, z), (.515, .09, .565), shade(PINE, .85), .006) for k in range(3)]
    return [M]
def treepit():
    M = Mesh("treepit")
    for a, b, c, d in ((0, .78, 1.72, .16), (0, -.78, 1.72, .16), (.78, 0, .16, 1.4), (-.78, 0, .16, 1.4)): M.box((a, .17, b), (c, .34, d), GRANITE, .025)
    M.box((0, .24, 0), (1.42, .04, 1.42), SOIL)
    for k in range(4): R_ = roty(k * pi / 2); [M.box(R_ @ A([0, .275, .24 + i * .10]), (.44 + i * .20, .02, .045), DSTEEL, .0, R_) for i in range(5)]
    return [M]
def house():
    """The Tonkinese trading house: 30 m of stone, 18 m high, giant columns over a bronze door. Front at z = -.9 and out, back at z = 0."""
    M = Mesh("house"); W, H = 30., 18.; M.slab((0, H / 2, -.25), (W, H, .5), SAND)
    M.slab((0, .45, -.75), (W + .4, .9, 1.5), SAND2, .04)
    for r in range(6):  # heavy cut blocks round the ground floor
        y = .9 + .36 + r * .72
        for i in range(13):
            x = -14.0 + (i + (.5 if r % 2 else 0)) * 2.33
            if abs(x) < 3.3 or x > 14.4 or any(abs(x - c) < 1.45 and 1.9 < y < 4.5 for c in (-10.6, -6.4, 6.4, 10.6)): continue
            M.slab((x, y, -.60), (2.28, .68, .22), shade(SAND, .9 + .2 * RNG.random()), .035)
    M.slab((0, 5.35, -.85), (W + .3, .34, .8), SAND2, .05); M.slab((0, 5.62, -.95), (W + .6, .20, 1.0), SAND, .05); M.slab((0, 6.35, -.60), (W, 1.15, .3), mat("20352a", .5, .6), .02); M.slab((0, 7.02, -.80), (W + .3, .22, .7), SAND2, .05)
    for x in (-10.6, -6.4, 6.4, 10.6):  # ground-floor windows behind bars
        face(M, x, 3.1, -.52, 1.7, 2.4, WARMWIN if x < 0 else DARKWIN); [M.slab((x + a, 3.1 + b, -.66), (c, d, .26), SAND2, .03) for a, b, c, d in ((-.98, 0, .24, 2.7), (.98, 0, .24, 2.7), (0, -1.32, 2.3, .22), (0, 1.36, 2.3, .30))]; [rod(M, (x + k * .28, 1.9, -.64), (x + k * .28, 4.3, -.64), .025, BLACK, 5) for k in range(-3, 4)]; [M.box((x, yy, -.64), (1.7, .05, .05), BLACK) for yy in (2.4, 3.1, 3.8)]; M.slab((x, 4.62, -.72), (.36, .5, .34), SAND, .04)
    cx = [-13.2, -8.8, -4.4, 4.4, 8.8, 13.2]
    for x in cx:  # giant half-columns from the first floor to the roof
        M.slab((x, 7.45, -.85), (1.5, .62, 1.0), SAND2, .05); n = 12; g = []
        for y, r in ((7.76, .62), (7.90, .62), (7.98, .53), (8.1, .52), (11.5, .51), (14.5, .46)):
            g.append([(x + (r - (.035 if k % 2 and y > 8.0 else 0)) * np.cos(a), y, -.55 - (r - (.035 if k % 2 and y > 8.0 else 0)) * np.sin(a)) for k, a in enumerate(np.linspace(0, pi, 25))])
        M.grid(g, SAND, False, 24); M.slab((x, 14.58, -.80), (1.12, .14, .95), GOLD, .03); M.slab((x, 14.84, -.82), (1.30, .36, 1.05), SAND2, .08)
    for i, x in enumerate([-11, -6.6, -2.2, 2.2, 6.6, 11]):
        for j, (y, h) in enumerate(((9.2, 2.3), (12.6, 2.1))):
            lit = (i * 3 + j * 5) % 4 == 0; w = 1.5; face(M, x, y, -.505, w, h, WARMWIN if lit else DARKWIN); [M.slab((x + a, y + b, -.60), (c, d, .22), SAND2, .025) for a, b, c, d in ((-w / 2 - .10, 0, .22, h + .2), (w / 2 + .10, 0, .22, h + .2), (0, -h / 2 - .10, w + .7, .20), (0, h / 2 + .14, w + .7, .28))]; M.box((x, y, -.53), (.06, h, .05), BLACK); M.box((x, y + .25, -.53), (w, .06, .05), BLACK)
            if j == 0: M.tri([(x - w / 2 - .4, y + h / 2 + .28, -.5), (x + w / 2 + .4, y + h / 2 + .28, -.5), (x, y + h / 2 + .78, -.5), (x - w / 2 - .4, y + h / 2 + .28, -.78), (x + w / 2 + .4, y + h / 2 + .28, -.78), (x, y + h / 2 + .78, -.78)], [[3, 5, 4], [0, 2, 5], [0, 5, 3], [1, 4, 5], [1, 5, 2], [0, 3, 4], [0, 4, 1]], SAND, 10)
    M.slab((0, 15.35, -.85), (W + .3, .66, .8), SAND, .03); M.slab((0, 15.85, -1.05), (W + .8, .34, 1.2), SAND2, .10); [M.slab((-14.7 + i * .7, 15.60, -1.10), (.32, .18, .6), SAND, .02) for i in range(43)]; M.slab((0, 16.9, -.55), (W, 1.9, .6), SAND, .04); [M.slab((x, 16.95, -.70), (1.5, 2.0, .7), SAND2, .05) for x in cx]; M.slab((0, 17.95, -.70), (W + .3, .24, .9), SAND2, .05)
    # the way in
    for k in range(4): M.slab((0, .1125 + k * .225, -2.25 + k * .22), (7.4 - k * .2, .225, 2.2), GRANITE, .02)
    for sd in (-1, 1): M.slab((sd * 2.75, 3.1, -.95), (.9, 4.4, .9), GRANITE2, .05); M.slab((sd * 2.75, 1.15, -1.0), (1.1, .5, 1.05), GRANITE, .04); M.slab((sd * 2.75, 5.05, -1.0), (1.1, .34, 1.05), GOLD, .04); M.box((sd * 2.75, 3.3, -1.52), (.06, .06, .22), GOLD); M.box((sd * 2.75, 3.05, -1.66), (.30, .56, .30), WARM, .03); M.box((sd * 2.75, 3.37, -1.66), (.38, .07, .38), GOLD, .02); M.box((sd * 2.75, 2.74, -1.66), (.34, .06, .34), GOLD, .02); [M.box((sd * 2.75 + a * .15, 3.05, -1.66 + b * .15), (.03, .6, .03), GOLD) for a in (-1, 1) for b in (-1, 1)]
    M.slab((0, 4.55, -.80), (4.6, .9, .6), GRANITE2, .04); face(M, 0, 2.5, -.52, 4.6, 3.3, mat("120d08", 0, .6))
    for sd in (-1, 1):
        x = sd * 1.13; M.slab((x, 2.5, -.66), (2.16, 3.2, .16), BRONZE, .03)
        for j in range(3): M.slab((x, 1.45 + j * 1.05, -.755), (1.72, .84, .05), mat("553a20", 0, .34, .85), .025); M.slab((x, 1.45 + j * 1.05, -.785), (1.30, .48, .04), GOLD if j == 1 else BRONZE, .03)
        rod(M, (sd * .20, 2.0, -.90), (sd * .20, 3.0, -.90), .035, GOLD, 10); [M.box((sd * .20, y, -.82), (.05, .05, .14), GOLD) for y in (2.05, 2.95)]
    return [M]

# ---------- the old tunnel ----------
def track():
    """4 m of old rails on sleepers."""
    M = Mesh("track")
    for i in range(6): z = -2 + .333 + i * .667; M.box((RNG.uniform(-.03, .03), .035, z), (1.75, .07, .20), shade(OLDWOOD, RNG.uniform(.6, 1.)), .012, roty(RNG.uniform(-.04, .04))); [M.box((x, .085, z), (.20, .03, .12), RUST) for x in (-.6, .6)]
    for x in (-.6, .6): M.box((x, .085, 0), (.10, .018, 4.0), RUST); M.box((x, .125, 0), (.022, .08, 4.0), RUST); M.box((x, .172, 0), (.055, .026, 4.0), STEEL)
    return [M]
def frame(name, w, h):
    """Pit props: two posts, a beam, braces and iron straps."""
    M = Mesh(name); p = .24
    for sd in (-1, 1): x = sd * (w / 2 - p / 2); M.box((x, h / 2 - .12, 0), (p, h - .24, p), OLDWOOD, .018, rotz(-sd * .02)); M.box((x, .05, 0), (.38, .10, .38), GRANITE2, .02); a = A([x - sd * .05, h - .95, 0]); b = A([x - sd * .80, h - .20, 0]); d = b - a; M.box((a + b) / 2, (np.hypot(*d[:2]), .15, .15), OLDWOOD, .012, rotz(np.arctan2(d[1], d[0]))); M.box((x - sd * .02, h - .32, 0), (p + .05, .10, p + .05), RUST, .004); [T(M, [(.001, -.02), (.025, -.015), (.03, 0)], STEEL, (x, h - .14 + .0 * q, q), 6, "z") for q in (-.125,)]
    M.box((0, h - .12, 0), (w, .24, .26), OLDWOOD, .02); M.box((0, h - .12, 0), (.10, .26, .28), RUST, .004); return [M]
def cart():
    """A steel tipper on rails, loaded with sacks and a couple of powder glasses. 1.5 x 2.2 m."""
    M = Mesh("cart"); p = [(-.50, .46), (-.72, 1.18)]
    top, bot = [(-.74, 1.20, -1.08), (.74, 1.20, -1.08), (.74, 1.20, 1.08), (-.74, 1.20, 1.08)], [(-.46, .46, -.86), (.46, .46, -.86), (.46, .46, .86), (-.46, .46, .86)]; inn = lambda P, y: [(x * .95, y, z * .96) for x, _, z in P]; V = top + bot + inn(top, 1.20) + inn(bot, .52); f = []
    for i in range(4): j = (i + 1) % 4; f += [[i, j, 4 + j], [i, 4 + j, 4 + i], [8 + j, 8 + i, 12 + i], [8 + j, 12 + i, 12 + j], [i, 8 + i, 8 + j], [i, 8 + j, j]]
    M.tri(V, f + [[12, 14, 13], [12, 15, 14], [4, 5, 6], [4, 6, 7]], mat("4a4f50", 0, .55, .6), 10)
    for x, z, l, r in ((0, -1.09, 1.56, 0), (0, 1.09, 1.56, 0), (-.75, 0, 2.2, 1), (.75, 0, 2.2, 1)): M.box((x, 1.20, z), (l if not r else .07, .07, .07 if not r else l), STEEL, .01)
    for z in (-.5, .5): [M.box((sd * .625, .83, z), (.03, .78, .09), RUST, .004, rotz(sd * -.36)) for sd in (-1, 1)]
    M.box((0, .36, 0), (.78, .12, 2.1), DSTEEL, .01); [M.box((0, .36, z), (.24, .16, .16), RUST, .02) for z in (-1.12, 1.12)]
    for z in (-.62, .62):
        rod(M, (-.66, .30, z), (.66, .30, z), .035, STEEL)
        for sd in (-1, 1): T(M, [(.001, -.05), (.05, -.05), (.06, -.03), (.16, -.02), (.19, -.035), (.20, .03), (.235, .035), (.235, .06), (.001, .06)][::1] if sd < 0 else [(.001, -.06), (.235, -.06), (.235, -.035), (.20, -.03), (.19, .035), (.16, .02), (.06, .03), (.05, .05), (.001, .05)], RUST, (sd * .60, .30, z), 18, "x")
    for x, z, a in ((-.28, -.55, .3), (.30, -.50, -.2), (-.05, .05, 1.4), (.28, .55, .5)): M.box((x, 1.02, z), (.52, .30, .70), mat("7a6a4c", .7, .9), .12, roty(a))
    hour(M, None, (-.34, .98, .62), .75, 12, False); return [M]
def crate(name, w, h, d, seed=0):
    r = np.random.default_rng(seed); M = Mesh(name); M.box((0, h / 2, 0), (w - .06, h - .04, d - .06), shade(PINE, .55)); k = max(3, round(h / .15))
    for i in range(k): [M.box((0, h * (i + .5) / k, sd * (d / 2 - .02)), (w - .02, h / k - .010, .024), shade(PINE, r.uniform(.72, 1.02)), .004) for sd in (-1, 1)]; [M.box((sd * (w / 2 - .02), h * (i + .5) / k, 0), (.024, h / k - .010, d - .02), shade(PINE, r.uniform(.72, 1.02)), .004) for sd in (-1, 1)]
    for sx in (-1, 1):
        for sz in (-1, 1): M.box((sx * (w / 2 - .05), h / 2, sz * d / 2), (.10, h, .024), shade(PINE, .85), .004); M.box((sx * w / 2, h / 2, sz * (d / 2 - .05)), (.024, h, .10), shade(PINE, .85), .004); [M.box((sx * (w / 2 - .01), y, sz * (d / 2 - .01)), (.11, .09, .11), DSTEEL, .006) for y in (.045, h - .045)]
    for i in range(5): M.box((-w / 2 + w * (i + .5) / 5, h, 0), (w / 5 - .010, .026, d), shade(PINE, r.uniform(.75, 1.02)), .004)
    M.slab((0, h * .52, -d / 2 - .010), (w * .46, h * .30, .006), mat("1e3a2b", .7, .8)); hw = w * .05; M.tri([(hw, h * .62, -d / 2 - .016), (-hw, h * .62, -d / 2 - .016), (0, h * .52, -d / 2 - .016), (hw, h * .42, -d / 2 - .016), (-hw, h * .42, -d / 2 - .016)], [[0, 2, 1], [3, 4, 2]], GOLD, 5); return [M]
def drum():
    M = Mesh("drum"); g = mat("2f4a3a", 0, .5, .35); T(M, [(.001, 0), (.285, 0), (.30, .01), (.30, .04), (.285, .05), (.285, .28), (.302, .295), (.285, .31), (.285, .58), (.302, .595), (.285, .61), (.285, .85), (.30, .86), (.30, .89), (.285, .90), (.27, .875), (.001, .87)], lambda i: STEEL if i in (1, 2, 12, 13) else g, n=20); T(M, [(.001, .89), (.03, .89), (.03, .87)][::-1], DSTEEL, (.16, 0, .05), 8); M.box((0, .44, -.283), (.26, .14, .02), glow("caa53a", .12), .004); return [M]
def cagelamp():
    """A pit lamp on the wall: wall at z = 0."""
    M = Mesh("cagelamp"); M.slab((0, .10, -.03), (.16, .34, .06), DSTEEL, .012); M.tube([(0, .20, -.05), (0, .24, -.16), (0, .17, -.20)], .014, DSTEEL, 6); T(M, [(.09, .10), (.05, .17), (.02, .18)], DSTEEL, (0, 0, -.20), 12); T(M, [(.001, -.10), (.045, -.07), (.055, .0), (.05, .10)], WARM, (0, 0, -.20), 12)
    for k in range(6): a = k * pi / 3; d = A([np.cos(a), 0, np.sin(a)]); M.tube([d * .085 + [0, .10, -.20], d * .085 + [0, -.05, -.20], A([0, -.13, -.20])], .006, STEEL, 4)
    return [M]
def pipes():
    """4 m of cable and pipe to run along a wall (wall at z = 0, runs along x)."""
    M = Mesh("pipes"); rod(M, (-2, 0, -.08), (2, 0, -.08), .05, mat("4b5250", 0, .5, .5), 10); rod(M, (-2, -.13, -.05), (2, -.13, -.05), .02, BLACK, 6); rod(M, (-2, -.19, -.05), (2, -.19, -.05), .02, mat("6a2a1c", 0, .6), 6); [M.box((x, -.07, -.05), (.06, .34, .10), DSTEEL, .008) for x in (-1.5, .5)]; T(M, [(.075, -.06), (.075, .06)], STEEL, (-.7, 0, -.08), 12, "x"); return [M]

# ---------- the gym ----------
def bag():
    """Hangs from 3.6 m; the bag's middle is at 1.45."""
    M = Mesh("bag"); T(M, [(.001, .80), (.20, .81), (.30, .86), (.33, .95), (.34, 1.45), (.33, 1.95), (.29, 2.06), (.001, 2.07)], lambda i: BLACKL if i in (0, 1, 2, 5, 6) else REDL, n=20); [T(M, [(.342, y - .03), (.348, y), (.342, y + .03)], BLACKL, n=20) for y in (1.2, 1.7)]; T(M, [(.07, 3.50), (.09, 3.56), (.09, 3.60)], DSTEEL, n=10)
    for k in range(4): a = k * pi / 2 + .4; d = A([np.cos(a), 0, np.sin(a)]); rod(M, d * .27 + [0, 2.05, 0], A([0, 2.55, 0]), .010, STEEL, 5)
    for i in range(12): M.box((0, 2.59 + i * .078, 0), (.035, .075, .012), STEEL, .0, roty((i % 2) * pi / 2))
    return [M]
def press():
    """A bench press, 2.4 m wide bar along z."""
    M = Mesh("press"); M.box((.0, .46, 0), (1.25, .09, .32), BLACKL, .03); [M.box((x, .22, 0), (.07, .42, .07), DSTEEL, .006) for x in (-.5, .5)]; [M.box((x, .03, 0), (.08, .06, .62), DSTEEL, .008) for x in (-.5, .5)]; M.box((0, .36, 0), (1.1, .07, .07), DSTEEL)
    for z in (-.55, .55): M.box((.48, .58, z), (.07, 1.16, .07), mat("7d1f1a", 0, .4, .3), .008); M.box((.40, 1.02, z), (.16, .05, .07), STEEL, .01); M.box((.34, 1.07, z), (.03, .09, .07), STEEL); M.box((.48, .04, z), (.60, .08, .08), DSTEEL, .008)
    M.box((.48, .30, 0), (.06, .06, 1.1), DSTEEL); rod(M, (.40, 1.065, -1.1), (.40, 1.065, 1.1), .016, STEEL, 8)
    for sd in (-1, 1):
        for i, r in enumerate((.225, .225, .17)): z = sd * (.76 + i * .055); T(M, [(.05, -.022), (r * .8, -.016), (r * .86, -.024), (r, -.022), (r, .022), (r * .86, .024), (r * .8, .016), (.05, .022)], [BLACK, mat("7d1f1a", 0, .5), DSTEEL][i], (.40, 1.065, z), 22, "z")
        T(M, [(.03, -.03), (.03, .03)], STEEL, (.40, 1.065, sd * .92), 10, "z")
    return [M]
def hurdle(): M = Mesh("hurdle"); [M.box((0, .32, z), (.04, .64, .04), STEEL) for z in (-.56, .56)]; [M.box((.16, .02, z), (.42, .04, .05), DSTEEL, .008) for z in (-.56, .56)]; M.box((0, .62, 0), (.03, .09, 1.24), WHITE, .006); [M.box((0, .62, z), (.034, .094, .20), RED, .006) for z in (-.44, 0, .44)]; return [M]
def climb():
    """10 x 3.3 m of plywood climbing wall with bolted holds."""
    M = Mesh("climb"); [M.slab((-5 + .625 + i * 1.25, 1.65 + .0, -.06), (1.235, 3.28, .05), shade(OAK, RNG.uniform(.85, 1.05)), .006) for i in range(8)]; c = [mat("a83a26", 0, .7), mat("2c6a94", 0, .7), mat("c49a2c", 0, .7), mat("3c7a46", 0, .7)]
    for i in range(54): s = RNG.uniform(.07, .15); M.box((RNG.uniform(-4.8, 4.8), RNG.uniform(.35, 3.1), -.085 - s * .25), (s * RNG.uniform(1, 1.8), s, s * .9), c[i % 4], s * .32, rotz(RNG.uniform(-.8, .8)))
    return [M]

# ---------- bulk powder for the vault ----------
HEAP = (lin("12a552"), .15, .7, 2.34); HEAPG = (lin("12a552"), .15, .6, 2.5)
def silo():
    """A glass column of powder from floor to ceiling, in steel and brass. 1.9 wide, 3.5 high."""
    M, G = Mesh("silo"), Mesh("silo_g")
    T(M, [(.96, 0), (.96, .10), (.90, .14), (.90, .34), (.96, .38), (.96, .46), (.80, .46)], lambda i: GOLD if i in (1, 4) else DSTEEL, n=28)
    T(M, [(.80, 3.06), (.96, 3.06), (.96, 3.14), (.90, 3.18), (.90, 3.40), (.60, 3.50), (.001, 3.50)], lambda i: GOLD if i in (1, 2) else DSTEEL, n=28)
    T(G, [(.86, .46), (.86, 3.06)], GL, n=28); th = np.linspace(0, 2 * pi, 29)
    top = lambda a, r: 2.62 + .20 * (1 - r) + .05 * np.sin(3 * a + 1) * r
    M.grid([[(.83 * np.cos(a), y, -.83 * np.sin(a)) for a in th] for y in (.46, 1.2, 1.9)] + [[(.83 * np.cos(a), top(a, 1), -.83 * np.sin(a)) for a in th]], HEAPG, False, 50)
    M.grid([[(.83 * r * np.cos(a), top(a, r), -.83 * r * np.sin(a)) for a in th] for r in (1, .7, .4, .001)], HEAPG, False, 60)
    for y in (1.10, 1.76, 2.42): T(M, [(.865, y - .035), (.90, y - .025), (.90, y + .025), (.865, y + .035)], GOLD, n=28)
    for k in range(6): a = k * pi / 3 + pi / 6; M.box((.90 * np.cos(a), 1.76, .90 * np.sin(a)), (.05, 2.6, .05), STEEL, .008, roty(-a))
    M.box((0, .60, -.93), (.44, .30, .10), DSTEEL, .02); T(M, [(.001, -.07), (.10, -.06), (.11, 0), (.10, .03)], STEEL, (0, .60, -1.0), 14, "z"); rod(M, (-.15, .60, -1.09), (.15, .60, -1.09), .014, GOLD, 6); rod(M, (0, .45, -1.09), (0, .75, -1.09), .014, GOLD, 6)
    M.box((.0, 2.05, -.93), (.30, .22, .05), BLACK, .01); M.box((0, 2.05, -.957), (.24, .16, .01), UI, .0); return [M, G]
def heap(name, w, d, h, seed, walls=True):
    """A bunker of loose powder piled against the wall behind (z = +d/2), steel sides, kick board in front."""
    r = np.random.default_rng(seed); M = Mesh(name); nx, nz = int(w / .22), 10; xs = np.linspace(-w / 2 + .05, w / 2 - .05, nx + 1); g = []
    bumps = [(r.uniform(-.42, .42) * w, r.uniform(.55, 1.0), r.uniform(.5, 1.1), r.uniform(.7, 1.0)) for _ in range(5)]
    for j in range(nz + 1):
        t = j / nz; row = []
        for x in xs: y = max(t ** .85 * hh * h * np.exp(-((x - bx) / (sx * 1.25)) ** 2) * (1 if t <= bz else 1 - .25 * (t - bz)) for bx, bz, sx, hh in bumps); y = max(y, t * h * .42) + .16 + .035 * np.sin(x * 7.3 + j * 1.9) * t + r.uniform(-.014, .014); row.append((x, y, -d / 2 + .06 + t * (d - .06)))
        g.append(row)
    M.grid(g, HEAP, True, 50)
    if walls:
        M.box((0, .17, -d / 2), (w, .34, .08), DSTEEL, .012); M.box((0, .35, -d / 2), (w, .035, .11), GOLD, .006)
        for sd in (-1, 1): V = [(sd * w / 2 - .035, 0, -d / 2), (sd * w / 2 + .035, 0, -d / 2), (sd * w / 2 - .035, .40, -d / 2), (sd * w / 2 + .035, .40, -d / 2), (sd * w / 2 - .035, h * 1.1, d / 2), (sd * w / 2 + .035, h * 1.1, d / 2), (sd * w / 2 - .035, 0, d / 2), (sd * w / 2 + .035, 0, d / 2)]; M.tri(V, [[0, 2, 3], [0, 3, 1], [2, 4, 5], [2, 5, 3], [0, 6, 4], [0, 4, 2], [1, 3, 5], [1, 5, 7]], DSTEEL, 10)
        for i in range(1, int(w / 1.3) + 1): x = -w / 2 + i * w / (int(w / 1.3) + 1); M.box((x, .17, -d / 2 - .05), (.07, .36, .05), STEEL, .008)
    return [M]
def powderdrum():
    """An open steel drum heaped with powder, a scoop stuck in it."""
    M = Mesh("powderdrum"); g = mat("2f4a3a", 0, .5, .35); T(M, [(.001, 0), (.285, 0), (.30, .01), (.30, .04), (.285, .05), (.285, .28), (.302, .295), (.285, .31), (.285, .58), (.302, .595), (.285, .61), (.285, .85), (.30, .86), (.30, .89), (.275, .89), (.27, .80)], lambda i: STEEL if i in (1, 2, 12, 13) else g, n=20); T(M, [(.272, .84), (.20, .93), (.10, 1.02), (.02, 1.06), (.001, 1.06)], HEAPG, n=20, crease=60); M.box((0, .44, -.283), (.26, .14, .02), glow("caa53a", .12), .004); rod(M, (.10, .96, .02), (.24, 1.22, .10), .014, STEEL, 6); return [M]
def pallet():
    """Powder pressed into glass ingots, strapped on a pallet. 1.2 x .9 x 1.15."""
    M = Mesh("pallet"); [M.box((-.5 + i * .25, .13, 0), (.16, .03, .9), PINE, .004) for i in range(5)]; [M.box((0, .07, z), (1.2, .09, .10), PINE, .004) for z in (-.38, 0, .38)]; n = 6
    for k in range(n):
        y = .145 + k * .155
        for i in range(4):
            for j in range(3):
                if k == n - 1 and (i + j) % 3 == 0: continue
                v = HEAPG if (i * 7 + j * 5 + k * 3) % 4 else HEAP; M.box((-.43 + i * .287, y + .072, -.285 + j * .285), (.268, .128, .266), v, .018)
        if k < n - 1: M.box((0, y + .147, 0), (1.17, .014, .87), DSTEEL)
    for x in (-.3, .3): M.box((x, .58, -.437), (.05, .9, .012), BLACK); M.box((x, .58, .437), (.05, .9, .012), BLACK)
    return [M]
def spill(): M = Mesh("spill"); T(M, [(.55, .004), (.38, .03), (.20, .10), (.06, .16), (.001, .165)], HEAP, n=16, crease=60); return [M]

# ---------- the old powder railway ----------
def gate():
    """An iron gate in an arched alcove, 2.6 wide, 2.75 high at the crown. Hangs at z = 0."""
    M = Mesh("gate"); arch = lambda x: 1.45 + 1.3 * np.sqrt(max(0, 1 - (x / 1.3) ** 2)); g = mat("23282a", 0, .6, .5)
    for i in range(13): x = -1.2 + i * .2; rod(M, (x, .05, 0), (x, arch(x) - .02, 0), .016, g, 5)
    for y in (.16, 1.05, 1.42): M.box((0, y, 0), (2.58, .05, .035), g, .006)
    th = np.linspace(0, pi, 13); M.tube([(1.28 * np.cos(a), 1.45 + 1.28 * np.sin(a), 0) for a in th], .028, g, 5); M.box((0, 1.4, 0), (.07, 2.7, .05), g, .008); M.box((.10, 1.05, -.05), (.20, .26, .06), BRONZE, .015); T(M, [(.001, -.02), (.05, -.018), (.05, .01)], GOLD, (.10, 1.05, -.085), 12, "z"); return [M]
def grate():
    """The street drain over the tunnel, seen from below. 1.5 square, hangs at y = 0."""
    M = Mesh("grate"); g = mat("1b1e20", 0, .6, .5); [M.box((a * .74 if b == 0 else 0, 0, b * .74), (.10, .16, 1.58) if b == 0 else (1.58, .16, .10), g, .01) for a, b in ((-1, 0), (1, 0), (0, -1), (0, 1))]; [M.box((-.6 + i * .2, .02, 0), (.05, .09, 1.4), g) for i in range(7)]; M.box((0, .02, 0), (1.4, .07, .05), g); M.box((0, .10, 0), (1.46, .01, 1.46), glow("8fb0ff", .9)); return [M]
def buffer():
    """The buffer stop at the blind end of the line."""
    M = Mesh("buffer"); [M.box((x, .55, .25), (.16, 1.1, .16), RUST, .01) for x in (-.62, .62)]; [M.box((x, .42, -.25), (.12, 1.15, .12), RUST, .01, rotx(.85)) for x in (-.62, .62)]; M.box((0, .92, .10), (1.9, .30, .20), OLDWOOD, .03); [M.box((-.85 + i * .34, .92, -.008), (.17, .30, .01), RED if i % 2 else WHITE) for i in range(6)]; [T(M, [(.001, -.20), (.15, -.19), (.16, -.16), (.06, -.13), (.06, .06)], DSTEEL, (x, .92, -.06), 14, "z") for x in (-.6, .6)]; T(M, [(.05, 1.07), (.06, 1.20), (.03, 1.26), (.001, 1.26)], LEDR, (0, 0, .1), 10); return [M]
def hoop():
    """One ring of the new passage: brass rib with a line of light in it. 4.7 wide inside, 3.3 high; stands on y = 0."""
    M = Mesh("hoop"); p = passage(0.); q = passage(.14); z = (-.16, .16)
    M.grid([[(x, y, -.16) for x, y in q], [(x, y, -.03) for x, y in q]], BRONZE, False, 30); M.grid([[(x, y, .03) for x, y in q], [(x, y, .16) for x, y in q]], BRONZE, False, 30); m = passage(.10); M.grid([[(x, y, -.03) for x, y in m], [(x, y, .03) for x, y in m]], glow("fff0cf", 1.25), False, 30)
    M.grid([[(x, y, -.16) for x, y in p], [(x, y, -.16) for x, y in q]], GOLD, False, 20); M.grid([[(x, y, .16) for x, y in q], [(x, y, .16) for x, y in p]], GOLD, False, 20); return [M]
def passage(i):  # the new passage's outline, i metres in from its walls, from the left foot over the top to the right foot
    w, s, h = 2.35 - i, 1.9, 3.34 - i; return [(-w, 0), (-w, s * .5)] + [(-w * np.cos(a), s + (h - s) * np.sin(a)) for a in np.linspace(0, pi, 17)] + [(w, s * .5), (w, 0)]
OUTSIDE = [silo, lambda: heap("bunker", 6.0, 2.0, 2.3, 4), lambda: heap("bunker_small", 3.0, 1.5, 1.7, 9), powderdrum, pallet, spill, gate, grate, buffer, hoop, fountain, parkbench, barrier, stall, treepit, house, track, lambda: frame("frame", 5.0, 3.4), lambda: frame("frame_wide", 13.7, 4.45), cart, lambda: crate("crate", .95, .80, .80, 1), lambda: crate("crate_long", 1.5, .55, .70, 2), drum, cagelamp, pipes, bag, press, hurdle, climb]
