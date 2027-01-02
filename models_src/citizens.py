"""The people of Hallow Harbour: creatures of our own design in plain modern clothes, never soldiers and never human. Same rules
as foes.py (neck joint at 0, skull's middle .15 above it). build_foes.py makes two files: harbour_named and harbour_crowd."""
from kingdoms import *
ONES = lambda q: np.ones(len(q))
NONE = lambda q: np.zeros((len(q), 3))
along = lambda d: (lambda q: np.tile(A(d, float), (len(q), 1)))
def plumes(s, down=.45, **k): return lambda m, fl: (lambda p: lambda q, n: p(q))(plumage(m, fl, s, **k))
def ball(c, r, sub=2): b = trimesh.creation.icosphere(subdivisions=sub); return A(b.vertices) * r + A(c), A(b.faces)
@plain
def GRANITE(q, n):
    a, b, c = noise3(q, .012, 901), noise3(q, .0035, 902), noise3(q, .05, 903); return A([.30, .305, .315]) * (1 + .20 * c + .16 * a + .22 * np.clip(b, -1, 1.5))[:, None], .0012 * a + .0005 * b, NONE(q)
@plain
def CANVAS(q, n): v, h = weave(q, n, .8); return A([.30, .26, .18]) * (v * 1.35)[:, None], h, NONE(q)
KELP = lambda q, n: (A([.115, .135, .050]) * (1 + .30 * noise3(q * [1, .25, 1], .010, 911) + .2 * noise3(q, .03, 912))[:, None], .001 * noise3(q * [1, .25, 1], .010, 911), NONE(q))
def dyed(slot, v0=.64, size=.010, bump=.0008):
    def f(q, n): a = noise3(q, size, 921); return grey(v0 + .11 * a + .10 * noise3(q, .05, 922)), bump * a, dye(ONES(q), slot)
    return f

# ================ THOSE WITH NAMES
@piece
def marrow():
    """The ferryman: an old walrus with a moustache of kelp, barnacles on his brow, and one tusk broken long ago."""
    def f(q):
        X = both(q); d = ell(q, (0, .152, .012), (.136, .116, .132)); d = smin(d, neck(q, .110, .012) - .007 * np.sin(q[:, 1] * 2 * np.pi / .040 + 2 * noise3(q, .09, 931)), .05); d = smin(d, ell(X, (.074, .100, -.040), (.066, .062, .072)), .035); d = smin(d, ell(q, (0, .112, -.112), (.088, .062, .070)), .03)
        d = smin(d, ell(X, (.042, .096, -.164), (.056, .045, .046)), .010); d = smin(d, ell(q, (0, .136, -.180), (.035, .024, .030)), .010); d = smin(d, cap(X, (.030, .192, -.104), (.094, .186, -.066), .021, .024), .022); return d - .0035 * noise3(q, .045, 933)
    N = A([0, .11, -.21])
    def paint(q, X, v, h, c):
        pad = step(1.02 - np.linalg.norm((X - A([.042, .096, -.168])) / [.058, .048, .054], axis=1), .10); bag = bell(np.linalg.norm((X - c - A([.004, -.030, .004])) * [1, 2.2, .6], axis=1) - .024, .004); rim = step(.029 - np.linalg.norm((X - c) * [1, 1.1, .6], axis=1), .012); age = step(noise3(q, .030, 934) - .75, .4) * .35
        hole = step(.0090 - np.linalg.norm((X - A([.015, .144, -.207])) @ A([[.8, .6, 0], [-.8, 1.2, 0], [0, 0, .3]]).T, axis=1), .003); return finish(v * (1 - .35 * bag), h - .0015 * bag, np.clip(.75 * pad + age, 0, 1), .7 * rim, 0 * v, 0 * v, hole, q, (0, 0, 0))
    head("marrow", f, N, (.076, .158, .0165, (.28, .17, .09), "round", dict(tilt=-.10, open_=(20, 30), sink=.6)), paint, skin=lambda m, fl: lambda q, n: (lambda v, h: (.33 + .5 * v, h))(*wrinkled(q, along=(1, .55, 1))), lo=(-.21, -.13, -.25), faces=1900)
    P = curve([(.036, .078, -.172), (.043, .020, -.194), (.046, -.045, -.196), (.040, -.100, -.180)], 9); T.put("marrow", tube(P, np.interp(np.linspace(0, 1, 9), [0, .7, 1], [.0175, .0130, .0030]), 8), ivory, big=1.3, gloss=.12); S = P[:4] * [-1, 1, 1]; T.put("marrow", join(tube(S, [.0175, .0165, .0155, .0135], 8), ball(S[-1], A([.0125, .006, .0125]), 1)), ivory, big=1.3, gloss=.12)
    r = np.random.default_rng(5); K = []
    for i in range(15):
        x = .006 + .092 * (i + .5 * r.random()) / 15; b = A([x, .088 + .012 * r.random(), -.212 + 9 * (x - .035) ** 2]); L = .105 + .055 * r.random() - .5 * abs(x - .05)
        K.append(leaf(b, (x * 3.2 + .1 * r.normal(), -1, -.10), L, .0115 + .003 * r.random(), (.3 * r.normal(), .1, -1), .012 * r.normal(), n=(3, 6), thick=.0025, tip=(.5, 1, .85, .10)))
    T.put("marrow", pair(join(*K)), KELP, big=.9, gloss=.12)
    for p_, s in (((.126, .150, .012), .019), ((.118, .168, -.022), .014), ((.122, .126, -.014), .012), ((-.126, .160, .006), .017), ((-.122, .136, .034), .012), ((.116, .158, .048), .012)):
        p = onto(f, p_)[0]; g = grad(f, p[None])[0]; g /= np.linalg.norm(g); s_ = np.cross(A([.1, 1., .2]), g); s_ /= np.linalg.norm(s_); gear("marrow", move(turned([(1, -.3), (.95, 0), (.52, .85), (.40, .80), (.30, .35), (0, .30)], 9), p, np.stack([s_, g, np.cross(s_, g)], 1), s), flat((.52, .51, .46), .5))

def songbird(name, L, ey, pale=1., heavy=1., skull=(.132, .128, .128), crest=5, seed=941):
    """A round feathered head, a short beak, and a pale brow."""
    def f(q):
        X = both(q); d = ell(q, (0, .162, .004), skull); d = smin(d, neck(q, .096, .010), .06); d = smin(d, ell(X, (.052, .118, -.050), (.056, .052, .058)), .035); return smin(d, cap(X, (.030, .222, -.088), (.090, .202, -.060), .012, .012), .020) - .0018 * noise3(q, .05, seed)
    N = A([0, .14, -.16])
    def paint(q, X, v, h, c):
        brow = line(X, [(.026, .222, -.100), (.060, .220, -.088), (.104, .194, -.036), (.122, .160, .028)], [.009, .014, .015, .007], .006) * pale; th = np.clip(step(.110 - q[:, 1] + .010 * noise3(q, .03, seed + 1), .03) * step(-q[:, 2] + .01, .04), 0, 1) * pale
        eyeline = line(X, [(.030, .158, -.118), (.064, .168, -.098), (.112, .158, -.030)], [.006, .010, .006], .005); fleck = step(np.sin(q[:, 1] * 2 * np.pi / .020 + 2.5 * noise3(q, .03, seed + 2)) - .45, .25) * step(q[:, 2] + .01, .05) * .45
        rim = step(.030 - np.linalg.norm((X - c) * [1, 1.1, .6], axis=1), .006); return finish(v, h, np.clip(brow + th, 0, 1), .85 * rim, 0 * v, 0 * v, 0 * v, q, (0, 0, 0), .55 * eyeline * (1 - brow) + fleck * (1 - brow) * pale)
    head(name, f, N, (.060, .168, .0260, ey, "round", dict(tilt=-.10, open_=(46, 42), out=.45)), paint, down=.75, lo=(-.18, -.13, -.17), hi=(.18, .33, .18), faces=1500, skin=plumes(.0155, long=1.15))
    S = A([1.25, 1 / heavy, 1]); z = -.108
    up = lambda q: chain((q - A([0, .140, 0])) * S, [(0, .008, z), (0, .004, z - L * .45), (0, -.010, z - L * .85), (0, -.020, z - L)], [.036, .026, .012, .003], .01); low = lambda q: chain((q - A([0, .140, 0])) * S, [(0, -.016, z), (0, -.018, z - L * .45), (0, -.022, z - L * .88)], [.027, .017, .003], .01)
    def bill(q, n): g = noise3(q * [1, 1, .25], .008, seed + 3); t = np.clip((z - q[:, 2]) / L, 0, 1); hole = nostrils(both(q), (.013, .152, z - L * .26), .0042); return (A([.62, .45, .20]) * (1 - t)[:, None] + A([.34, .25, .15]) * t[:, None] if pale else A([.055, .055, .062]) * ONES(q)[:, None]) * (1 + .18 * g - .75 * hole)[:, None], .0006 * g - .0015 * hole, NONE(q)
    box = ((-.05, .08, z - L - .02), (.05, .20, -.06)); T.put(name, mesh_of(up, *box, .0060), bill, 380, 1.3, key="bill", gloss=.12); T.put(name, mesh_of(low, *box, .0060), bill, 220, 1.1, key="bill2", gloss=.12)
    if crest: T.put(name, join(*[leaf((.010 * ((i % 2) * 2 - 1), .262 - .010 * i, -.030 + .026 * i), (.10 * ((i % 2) * 2 - 1), 1 - .12 * i, .70 + .12 * i), .088 - .006 * i, .017, (0, .5, -1), .012, n=(3, 5)) for i in range(crest)]), dyed(0, .46, .006), big=.9)
@piece
def wren(): songbird("wren", .118, (.20, .105, .045))
@piece
def inkcrow(): songbird("inkcrow", .165, (.34, .33, .36), pale=0., heavy=1.35, skull=(.120, .122, .130), crest=3, seed=951)

@piece
def stoneox():
    """Osk: an ox with granite grown over his brow and cheeks. One horn is chipped short."""
    def f(q):
        X = both(q); d = ell(q, (0, .154, .014), (.132, .118, .132)); d = smin(d, neck(q, .112), .06); d = smin(d, ell(X, (.066, .104, -.045), (.058, .060, .070)), .035); d = smin(d, cap(q, (0, .146, -.080), (0, .090, -.182), .072, .056), .035); d = smin(d, cap(q, (0, .072, -.050), (0, .048, -.160), .050, .036), .015); d = smin(d, ell(q, (0, .090, -.204), (.060, .044, .034)), .018); return smin(d, cap(X, (.030, .186, -.108), (.096, .184, -.066), .019, .022), .022) - .003 * noise3(q, .06, 961)
    N = A([0, .09, -.23])
    def paint(q, X, v, h, c):
        pale = step(-(q[:, 2] + .165), .025); ly = .060 + .12 * np.clip(q[:, 2] + .18, 0, 1); mouth = bell(q[:, 1] - ly, .0036) * step(-q[:, 2] - .10, .01); rim = step(.029 - np.linalg.norm((X - c) * [1, 1.15, .6], axis=1), .010); hole = step(.0125 - np.linalg.norm((X - A([.028, .098, -.236])) @ A([[.85, .5, 0], [-.55, 1.25, 0], [0, 0, .3]]).T, axis=1), .004); return finish(v, h, pale, .7 * rim, 0 * v, mouth, hole, q, (0, 0, 0))
    head("stoneox", f, N, (.072, .158, .0190, (.26, .15, .07), "round", dict(tilt=.18, open_=(12, 30), out=.5)), paint, L=.026, size=.0030, lo=(-.20, -.14, -.27), faces=1700)
    slabs = [((0, .226, -.096), (.052, .024, .016), .0), ((.056, .212, -.088), (.034, .020, .014), -.35), ((.030, .254, -.058), (.036, .022, .014), -.2), ((.106, .118, -.060), (.022, .030, .013), .3), ((.120, .158, -.030), (.018, .022, .012), .1), ((.098, .078, -.070), (.018, .018, .011), .5)]
    for at, hs, tw in slabs:
        for s in ((1, -1) if at[0] else (1,)):
            p = onto(f, A(at) * [s, 1, 1])[0]; g = grad(f, p[None])[0]; g /= np.linalg.norm(g); up = A([np.sin(tw * s), np.cos(tw), 0.]); up -= g * (up @ g); up /= np.linalg.norm(up); gear("stoneox", block(p + g * .003, hs, .007, np.stack([np.cross(up, g), up, g], 1), .86), GRANITE, 30)
    path = curve([(.070, .226, .004), (.128, .236, .004), (.190, .246, -.014), (.232, .292, -.050), (.236, .352, -.080)], 20); rr = np.interp(np.linspace(0, 1, 20), [0, .3, 1], [.036, .032, .004])
    def horn(q, n): g = noise3(q * [1, .3, 1], .008, 963); k = np.clip((np.abs(q[:, 0]) - .17) / .06, 0, 1); return A([.42, .35, .25])[None] * (.90 + .22 * g + .12 * noise3(q, .03, 964) - .55 * k)[:, None], .0016 * g, NONE(q)
    T.put("stoneox", tube(path, rr, 9), horn, big=1.1, key="horn"); q_ = path[:11] * [-1, 1, 1]; T.put("stoneox", join(tube(q_, rr[:11], 9), ball(q_[-1], A([.008, .024, .024]), 1)), horn, big=1.1, key="horn")
    T.put("stoneox", pair(ear((.108, .142, .012), (.226, .092, .010), .034, .7, (.2, .35, -1), n=(5, 7))), ear_paint(.1, .9, .08, .16), inside=.9); tufts_head("stoneox", "skin", 90, .052, N, lambda v, m: (v[:, 2] > -.03) & (v[:, 1] < .15) & (v[:, 1] > -.03), down=1.1); tufts_head("stoneox", "skin", 30, .050, N, lambda v, m: (v[:, 2] > -.06) & (v[:, 1] > .20) & (np.abs(v[:, 0]) < .07), seed=12, down=-.2, flat=1.4, crown=True)

@piece
def moth():
    """One of the sisters: a soft pale head, great dark eyes, and antennae like feathers."""
    f = lambda q: smin(smin(ell(q, (0, .150, .002), (.112, .112, .106)), neck(q, .078), .05), ell(q, (0, .104, -.062), (.050, .040, .044)), .03) - .003 * noise3(q, .05, 971)
    N = A([0, .11, -.14]); fl = from_(N, .3); C, R = A([.070, .158, -.058]), A([.046, .056, .046])
    def coat(q, n):
        X = both(q); v, h = fur(q, n, fl(q), L=.026, size=.0030); sock = step(1.22 - np.linalg.norm((X - C) / R, axis=1), .10); brow = line(X, [(.016, .206, -.080), (.060, .232, -.056), (.100, .222, -.020)], [.010, .014, .008], .008); return grey(v * (1 - .55 * sock) + .18 * brow), h, dye(ONES(q), 0)
    T.put("moth", mesh_of(f, (-.16, -.13, -.15), (.16, .30, .15), .0090), coat, 1300, 1.35, key="skin")
    def eye_(q, n):
        X = both(q); d = (X - C) / R; a, b = np.arctan2(d[:, 0], -d[:, 2]) * 24, d[:, 1] * 22; hx = np.cos(a * 2) + np.cos(a + b * 1.732) + np.cos(a - b * 1.732); return A([.022, .016, .026]) * (1.5 + .22 * hx)[:, None] + A([.055, .030, .060]) * np.clip(-d[:, 1] + .1, 0, 1)[:, None] + A([.02, .045, .035]) * np.clip(d[:, 1] - .2, 0, 1)[:, None], .0003 * hx, NONE(q)
    T.put("moth", pair(ball(C, R, 3)), eye_, 560, 1.6, gloss=.85)
    t = np.linspace(0, 1, 16); T.put("moth", tube(np.stack([0 * t, .092 - .034 * np.sin(t * 8.5) * (1 - .55 * t) - .018 * t, -.104 - .020 * t - .018 * (1 - np.cos(t * 8.5)) * (1 - .5 * t)], 1), np.linspace(.0062, .0030, 16), 6), flat((.16, .11, .085), .2))
    P = curve([(.030, .236, -.040), (.058, .318, -.066), (.110, .378, -.072), (.176, .398, -.052)], 15); B = [tube(P, np.linspace(.0066, .0024, 15), 5)]; d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]
    for i in range(2, 15):
        side = np.cross(d[i], A([0, .2, -1.])); side /= np.linalg.norm(side); L = .052 * np.sin(.45 + 2.5 * i / 15)
        for s in (1, -1): B.append(tube([P[i], P[i] + side * s * L * .6 + d[i] * L * .35, P[i] + side * s * L + d[i] * L * .75], [.0030, .0024, .0009], 3))
    T.put("moth", pair(join(*B)), dyed(0, .50, .006), big=.8, inside=.8)
    tufts_head("moth", "skin", 80, .050, N, lambda v, m: (v[:, 2] > -.05) & (v[:, 1] < .16) & (v[:, 1] > -.02), down=.8, flat=1.2); tufts_head("moth", "skin", 40, .050, N, lambda v, m: (v[:, 2] > -.07) & (v[:, 1] > .20), seed=12, down=-.3, flat=2.0, crown=True)

# ================ THE CROWD
@piece
def newt():
    """A fire-bellied newt; the toadstool it wears is its own, the colour of its belly."""
    def f(q):
        X = both(q); d = ell(q, (0, .124, .000), (.152, .092, .126)); d = smin(d, neck(q, .088), .05); d = smin(d, ell(q, (0, .104, -.088), (.122, .056, .076)), .03); return smin(d, ell(X, (.096, .182, -.052), (.040, .040, .042)), .018)
    N = A([0, .10, -.17])
    def paint(q, X, v, h, c):
        ly = .094 + .05 * np.clip(X[:, 0] - .02, 0, 1); belly = step(ly - .012 + .010 * noise3(q, .022, 981) - q[:, 1], .008); mouth = bell(q[:, 1] - ly, .0034) * step(-q[:, 2] - .03, .02); spot = step(noise3(q, .026, 982) - .8, .15) * (1 - belly) * .6; rim = step(.040 - np.linalg.norm((X - c) * [1, 1, .7], axis=1), .006) * .35
        hole = nostrils(X, (.026, .126, -.160), .0050); return finish(v, h * .45, belly, rim, 0 * v, mouth, hole, q, (0, 0, 0), spot)
    head("newt", f, N, (.098, .186, .0270, (.66, .44, .10), "bar", dict(tilt=.0, open_=(24, 34), out=.55)), paint, skin=lambda m, fl: lambda q, n: warty(q), lo=(-.20, -.13, -.20), hi=(.20, .27, .17), faces=1700)
@piece
def toadcap():
    m = turned([(0, .392), (.070, .388), (.140, .366), (.204, .326), (.250, .274), (.262, .244), (.252, .232), (.170, .242), (.080, .236), (.064, .220), (.064, .180), (0, .178)], 30, (1, 1.02)); P, S = sow(m, .062, 5000, 991, lambda p: p[:, 1] > .262); tr = cKDTree(P); big = np.random.default_rng(3).uniform(.012, .026, len(P))
    def paint(q, n):
        d, i = tr.query(q); w = step(big[i] - d + .004 * noise3(q, .010, 992), .004) * (q[:, 1] > .256); a = np.arctan2(q[:, 0], q[:, 2]); under = step(-n[:, 1] - .2, .2) * step(.262 - q[:, 1], .006); gill = np.sin(a * 64) * under; v = .68 + .09 * noise3(q, .05, 993) + .05 * noise3(q * [1, .4, 1], .010, 994) - .18 * bell(q[:, 1] - .262, .012); own = np.clip(w + under, 0, 1)[:, None]
        return grey(v) * (1 - own) + A([.66, .60, .48]) * (.85 + .22 * gill + .10 * noise3(q, .012, 995))[:, None] * own, .0040 * w + .002 * gill, dye(ONES(q), 1) * (1 - own)
    T.put("toadcap", m, paint, big=.9, gloss=.16)
@piece
def seedlion():
    """A lion whose mane is a dandelion clock."""
    def f(q):
        X = both(q); d = ell(q, (0, .152, .004), (.124, .120, .128)); d = smin(d, neck(q, .086), .05); d = smin(d, ell(X, (.066, .102, -.046), (.058, .052, .064)), .035); d = smin(d, cap(q, (0, .134, -.090), (0, .104, -.168), .054, .046), .028); d = smin(d, ell(X, (.025, .088, -.178), (.031, .028, .030)), .012); d = smin(d, ell(q, (0, .056, -.148), (.034, .022, .034)), .014); d = smin(d, cap(X, (.018, .180, -.124), (.088, .200, -.084), .018, .022), .020); return smin(d, ell(q, (0, .128, -.204), (.028, .016, .013)), .006) - .0025 * noise3(q, .06, 1001)
    N = A([0, .12, -.21])
    def paint(q, X, v, h, c):
        under = np.clip(bell(np.linalg.norm((X - A([.022, .085, -.18])) / [.048, .042, .055], axis=1), 1.) + step(.058 - q[:, 1], .03) * (q[:, 2] < 0), 0, 1); ly = .074 + .18 * np.abs(X[:, 0] - .022); mouth = bell(q[:, 1] - ly, .0032) * (X[:, 0] < .056) * (q[:, 2] < -.11) + bell(q[:, 0], .003) * (q[:, 1] < .114) * (q[:, 1] > .074) * (q[:, 2] < -.15); rim, nose, mouth, hole = face(q, X, N, c, .029, mouth, (0, .128, -.205), (.030, .0175, .017), 0, (.014, .126, -.216)); return finish(v, h, under, rim, nose, mouth, hole, q, (.16, .085, .075))
    head("seedlion", f, N, (.060, .158, .0210, (.50, .33, .10), "round", dict(tilt=.28, open_=(14, 30))), paint, L=.018, lo=(-.20, -.13, -.25), faces=1700)
    k = np.arange(84) + .5; y = 1 - 2 * k / 84; a = k * 2.399963; D = np.stack([np.cos(a) * np.sqrt(1 - y * y), y, np.sin(a) * np.sqrt(1 - y * y)], 1); D = D[(D[:, 2] > -.34) & ~((D[:, 1] < -.55))]; C = A([0, .140, .030]); r = np.random.default_rng(9).uniform(.205, .245, len(D))
    T.put("seedlion", join(*[tube([C + d * .10, C + d * l], [.0030, .0022], 3) for d, l in zip(D, r)]), flat((.36, .38, .20), .2), inside=.5); T.put("seedlion", join(*[ball(C + d * l, .0085, 0) for d, l in zip(D, r)]), flat((.34, .25, .15), .2)); rays = []; g = np.random.default_rng(10)
    for d, l in zip(D, r):  # every seed has its own parasol of hairs
        e1 = np.cross(d, A([.3, 1., .2])); e1 /= np.linalg.norm(e1); e2 = np.cross(d, e1); b = C + d * (l + .004)
        for k_ in range(11): w = k_ * 2 * np.pi / 7 + g.uniform(-.2, .2) if k_ < 7 else k_ * 2 * np.pi / 4; o = 1.0 if k_ < 7 else .45; u = d * (.55 if k_ < 7 else 1.) + (e1 * np.cos(w) + e2 * np.sin(w)) * o; u /= np.linalg.norm(u); rays.append(tube([b, b + u * g.uniform(.030, .040)], [.0024, .0013], 3))
    T.put("seedlion", join(*rays), flat((.80, .80, .76), .08), inside=1.)
@piece
def mole():
    """A star-nosed mole in grey velvet."""
    def f(q):
        X = both(q); d = ell(q, (0, .146, .006), (.120, .112, .126)); d = smin(d, neck(q, .096), .06); d = smin(d, chain(q, [(0, .136, -.070), (0, .116, -.140), (0, .104, -.205)], [.072, .048, .026], .02), .04); return smin(d, cap(q, (0, .078, -.060), (0, .078, -.150), .036, .020), .015) - .002 * noise3(q, .05, 1011)
    N = A([0, .11, -.23])
    def paint(q, X, v, h, c): mouth = bell(q[:, 1] - .088, .003) * step(-q[:, 2] - .09, .02) * (q[:, 2] > -.19); rim = step(.022 - np.linalg.norm((X - c) * [1, 1, .6], axis=1), .008); pink = step(-(q[:, 2] + .192), .008); r, h, m = finish(v, h, .7 * step(.08 - q[:, 1], .03), .6 * rim, 0 * v, mouth, 0 * v, q, (0, 0, 0)); return over(r, h, m, A([.50, .27, .25]), pink)
    head("mole", f, N, (.060, .166, .0125, (.10, .07, .05), "round", dict(tilt=.1, open_=(24, 34))), paint, L=.010, size=.0018, lo=(-.18, -.13, -.25), faces=1400); B = []
    for i in range(18): a = (i + .5) * 2 * np.pi / 18; c, s = np.cos(a), np.sin(a); L = .034 + .006 * np.sin(i * 2.3); B.append(tube([(c * .012, .104 + s * .012, -.222), (c * .026, .104 + s * .026, -.236), (c * L, .104 + s * L, -.238)], [.0058, .0054, .0030], 5))
    T.put("mole", join(*B), flat((.56, .29, .27), .2), big=.9, gloss=.15)
@piece
def spiral():
    """The mole's own shell: one wide coil, carried on the back."""
    t = np.linspace(0, 1, 62); a = -2.3 + t * 4.3 * np.pi; R = .150 * np.exp(-1.55 * t); P = np.stack([np.cos(a) * R, .490 + np.sin(a) * R, .215 + .075 * t], 1); r = .088 * np.exp(-1.50 * t); f = join(tube(P, r, 12), ball(P[0], r[0] * .995, 2)); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; tr = cKDTree(P); v = f[0]
    def paint(q, n): i = tr.query(q)[1]; l = L[i] + .006 * noise3(q, .03, 1021); rib = np.sin(l * 2 * np.pi / .0135); o = (np.hypot(q[:, 0], q[:, 1] - .490) - R[i]) / r[i]; band = bell(o - .25, .22); g = noise3(q, .05, 1022); return (A([.36, .25, .145]) * (1 - band)[:, None] + A([.62, .51, .35]) * band[:, None]) * (.92 + .10 * rib + .14 * g)[:, None], .0016 * rib, NONE(q)
    T.put("spiral", (v, f[1]), paint, big=.85, gloss=.22)
@piece
def hare():
    def f(q):
        X = both(q); d = ell(q, (0, .156, .006), (.106, .110, .122)); d = smin(d, neck(q, .074), .05); d = smin(d, ell(X, (.050, .116, -.050), (.048, .050, .062)), .035); d = smin(d, cap(q, (0, .140, -.080), (0, .108, -.160), .050, .034), .030); d = smin(d, ell(X, (.018, .098, -.172), (.022, .022, .022)), .010); d = smin(d, ell(q, (0, .072, -.140), (.026, .018, .032)), .012); return d - .002 * noise3(q, .06, 1031)
    N = A([0, .12, -.20])
    def paint(q, X, v, h, c): under = np.clip(step(.082 - q[:, 1] + .010 * noise3(q, .03, 1032), .03) * step(-q[:, 2], .05) + step(.046 - np.linalg.norm((X - c) * [1, 1.15, .6], axis=1), .010) * .8, 0, 1); mouth = bell(q[:, 0], .0028) * (q[:, 1] < .112) * (q[:, 1] > .078) * (q[:, 2] < -.15) + bell(q[:, 1] - .078 - .3 * np.abs(X[:, 0] - .012), .003) * (X[:, 0] < .035) * (q[:, 2] < -.13); rim, nose, mouth, hole = face(q, X, N, c, .030, mouth, (0, .118, -.192), (.016, .011, .012), 0, (.008, .117, -.20)); return finish(v, h, under, rim, nose, mouth, hole, q, (.22, .13, .12))
    head("hare", f, N, (.070, .164, .0235, (.46, .27, .09), "round", dict(tilt=.15, open_=(20, 34), out=.55)), paint, L=.016, lo=(-.17, -.13, -.22), faces=1500); T.put("hare", pair(ear((.040, .244, .022), (.092, .560, .085), .046, .7, (.45, .1, -1), thick=.011, n=(7, 13), blunt=True)), ear_paint(.75, .80, .26, .56), inside=.9, key="ears"); tufts_head("hare", "skin", 60, .044, N, lambda v, m: (v[:, 2] > -.05) & (v[:, 1] < .12) & (v[:, 1] > -.02), down=1.)
def frond(part, P, L0, r0, seed, n=13, **k):
    """A fern turning in autumn: a stem with leaves getting smaller to the tip."""
    P = curve(P, 24); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; out = []; stem = tube(P, np.linspace(r0, r0 * .25, 24), 5)
    for i in range(n):
        j = 2 + int(21 * i / n); s_ = np.cross(d[j], A(k.get("face", (0, .15, -1.)), float)); s_ /= np.linalg.norm(s_); fc = np.cross(s_, d[j]); L = L0 * np.sin(.55 + 2.45 * i / n)
        for s in (1, -1): out.append(leaf(P[j], s_ * s + d[j] * .55, L, L * .19, fc, .010 * s, n=(3, 4), thick=.0028, tip=(.5, 1, .7, .06)))
    lo, hi = P[0], P[-1]; ax = (hi - lo) / np.linalg.norm(hi - lo) ** 2
    def paint(q, nn): Y = both(q) if k.get("two") else q; t = np.clip((Y - lo) @ ax, 0, 1); g = noise3(q, .012, seed); return (A([.36, .145, .045]) * (1 - t)[:, None] + A([.56, .36, .09]) * t[:, None]) * (.95 + .22 * g + .15 * noise3(q, .04, seed + 1))[:, None], .0008 * g, NONE(q)
    for m in (join(*out), stem): T.put(part, pair(m) if k.get("two") else m, paint, big=.7, key="fern", inside=.9)
@piece
def fernfox():
    """A fox with ferns for ears and a fern for a brush, the colour of October."""
    def f(q):
        X = both(q); d = ell(q, (0, .150, .005), (.116, .110, .122)); d = smin(d, neck(q, .072), .05); d = smin(d, ell(X, (.068, .104, -.040), (.052, .046, .060)), .035); d = smin(d, cap(q, (0, .124, -.085), (0, .096, -.196), .046, .020), .030); d = smin(d, cap(q, (0, .076, -.060), (0, .076, -.170), .024, .012), .010); d = smin(d, cap(X, (.018, .172, -.112), (.080, .194, -.074), .015, .018), .018); return smin(d, ell(q, (0, .102, -.212), (.015, .012, .010)), .005) - .002 * noise3(q, .06, 1041)
    N = A([0, .105, -.215])
    def paint(q, X, v, h, c): under = np.clip(step(.104 + .24 * np.clip(X[:, 0] - .05, 0, 1) + .25 * np.clip(-q[:, 2] - .10, 0, 1) * 0 - q[:, 1] + .008 * noise3(q, .03, 1042), .016) * step(-q[:, 2] + .03, .04), 0, 1); mouth = bell(q[:, 1] - .083 - .10 * np.clip(q[:, 2] + .16, 0, 1), .0028) * step(-q[:, 2] - .10, .01); tear = line(X, [(.046, .140, -.112), (.026, .112, -.160)], [.006, .003], .004) * .7; rim, nose, mouth, hole = face(q, X, N, c, .028, mouth, (0, .103, -.213), (.0175, .0135, .013), 0, (.008, .102, -.222)); return finish(v, h, under, np.clip(rim + tear, 0, 1), nose, mouth, hole, q, (.06, .05, .05))
    head("fernfox", f, N, (.056, .150, .0200, (.62, .40, .10), "slit", dict(tilt=.42, open_=(13, 28))), paint, L=.018, lo=(-.18, -.13, -.25), faces=1700); frond("fernfox", [(.066, .225, .010), (.094, .300, .010), (.130, .372, .030), (.176, .420, .066)], .078, .0085, 1043, two=True); tufts_head("fernfox", "skin", 80, .048, N, lambda v, m: (v[:, 2] > -.06) & (v[:, 1] < .13) & (v[:, 1] > -.01) & (np.abs(v[:, 0]) > .05), down=.9)

# ================ CLOTHES. Below the hem there's the creature itself
ROUND = [(.190, .070, -.050, .060), (.225, .130, -.104, .112), (.280, .172, -.146, .148), (.34, .186, -.162, .160), (.43, .184, -.164, .156), (.50, .182, -.160, .152), (.58, .192, -.156, .150), (.64, .190, -.146, .146), (.69, .162, -.120, .134), (.73, .112, -.090, .110), (.765, .088, -.080, .096)]
def dressed(name, cloth, hem=.30, tab=ROUND, extra=None, fold=.8, under="fur", faces=1700, lip=.007, neckline=.030, res=.0100, shoulder=.062, pale=1.):
    body = barrel(tab, 2.15)
    def f(q):
        X = both(q); d = body(q) - fold * rucks(q) * step(q[:, 1] - hem, .02); d = smin(d, cap(X, (.10, .668, .008), (.184, .648, .006), shoulder, shoulder + .004), .045); d = d - lip * step(q[:, 1] - hem, .006)
        if neckline: d = smin(d, collar(q, .742, .096, .096, .010, neckline, .012), .012)
        return smin(d, extra(q, X, body), .006) if extra else d
    def paint(q, n):
        k = step(q[:, 1] - hem, .004); a, b, m = cloth(q, n); s, h = (plumage_[name](q) if under == "feather" else fur(q, n, np.tile(A([0, -1., .1]), (len(q), 1)), L=.024)); belly = step(-q[:, 2] - .07, .05) * step(.10 - np.abs(q[:, 0]), .05) * pale; s = s * (1 - .35 * step(q[:, 1] - hem + .03, .03)); r = grey(s) * (1 - k[:, None]) + a * k[:, None]; return r, h * (1 - k) + b * k, (dye(1 - belly, 0) + dye(belly, 1)) * (1 - k[:, None]) + m * k[:, None]
    mesh = mesh_of(f, (-.30, .17, -.24), (.30, .81, .24), res)
    if under == "feather": plumage_[name] = plumage(mesh, along([0, -1., .15]), .020, long=1.2)
    T.put(name, mesh, paint, faces, .85, key="cloth"); return f
plumage_ = {}
def knitted(q, n, hem=.30):
    """Stocking stitch, with ribs at the hem and the neck."""
    a = np.arctan2(q[:, 0], -q[:, 2]) * .165 / .0125; y = q[:, 1] / .0105; st = np.abs(a % 1 - .5) * 2; v_ = np.cos((y + st * .55) * 2 * np.pi) * .5 + .5; rib = step(hem + .040 - q[:, 1], .003) + step(q[:, 1] - .722, .004); w = np.sin(np.arctan2(q[:, 0], q[:, 2]) * 64) * .5 + .5; p = v_ * (.5 + .5 * np.sin(st * np.pi)) * (1 - rib) + w * rib
    return grey(.55 + .24 * p + .09 * noise3(q, .05, 1051) + .05 * noise3(q, .004, 1052)), .0019 * p, dye(ONES(q), 2)
@piece
def jumper(): dressed("jumper", lambda q, n: knitted(q, n), fold=.5)
@piece
def jumper_bird(): dressed("jumper_bird", lambda q, n: knitted(q, n, .33), hem=.33, fold=.5, under="feather")
SMOCK = [(.190, .150, -.130, .134), (.215, .204, -.184, .182), (.280, .204, -.184, .180), (.34, .200, -.178, .172), (.43, .190, -.168, .160), (.50, .184, -.162, .154), (.58, .194, -.158, .152), (.64, .192, -.148, .148), (.69, .164, -.122, .136), (.73, .114, -.092, .112), (.765, .090, -.082, .098)]
def rain_paint(tone=1., shine=True):
    def f(q, n):
        v, h = weave(q, n, 1.2); fr = q[:, 2] < 0; k = np.clip(bell(q[:, 0] - .024, .0026) * fr + bell(q[:, 1] - .236, .0024) + bell(q[:, 1] - (.628 + .05 * np.abs(q[:, 0])), .0024) + .8 * bell(np.maximum(np.abs(np.abs(q[:, 0]) - .100) - .040, np.abs(q[:, 1] - .400) - .004), .003) * fr, 0, 1); run = step(noise3(q * [1, .16, 1], .010, 1061) - .55, .3) * .14; return grey((.50 + .34 * (v - .5) * 1.2 + .13) * tone * (1 - .45 * k) * (1 + run)), .6 * h - .0016 * k, dye(ONES(q), 2)
    return f
@piece
def raincoat():
    """A plain buttoned raincoat, its hood down."""
    def more(q, X, body): w = np.linspace(-2.5, 2.5, 13); return smin(chain(q, np.stack([np.sin(w) * .112, .728 + .010 * np.cos(w + np.pi), .016 + np.cos(w) * .114], 1), np.full(13, .024), .02), ell(q, (0, .672, .146), (.096, .080, .046)), .02)
    f = dressed("raincoat", rain_paint(), hem=.20, tab=SMOCK, extra=more, neckline=0)
    for y in (.625, .545, .465, .385, .305): p = front(f, .008, y); gear("raincoat", move(turned([(0, 0), (.0115, 0), (.0115, .003), (.008, .005), (0, .004)], 9), p + A([0, 0, .001]), turn(-np.pi / 2, 0, 0)), flat((.17, .13, .10), .2), gloss=.2)
@piece
def peacoat():
    """Marrow's: heavy navy wool, two rows of brass buttons, the collar up."""
    def more(q, X, body): e = np.sqrt((q[:, 0] / .118) ** 2 + ((q[:, 2] - .014) / .116) ** 2); op = np.maximum(np.abs(q[:, 1] - .752 - .10 * (q[:, 2] - .01)) - .040, 0); return np.maximum(np.hypot((e - 1) * .117, op) - .012, .020 - np.hypot(q[:, 0] * .8, np.minimum(q[:, 2] + .15, 0)) - .9 * (q[:, 2] > -.05))
    def wool(q, n):
        a, b = noise3(q, .0042, 1071), noise3(q, .05, 1072); fr = q[:, 2] < 0; flap = bell(q[:, 0] - (.070 + .10 * np.clip(q[:, 1] - .60, 0, 1)), .0032) * fr * (q[:, 1] < .70); pk = bell(np.maximum(np.abs(np.abs(q[:, 0]) - .112) - .034, np.abs(q[:, 1] - .375) - .012), .003) * fr; lap = line(both(q), [(.016, .600, -.16), (.084, .668, -.14), (.060, .735, -.11)], [.0026] * 3, .002); k = np.clip(flap + pk + lap + bell(q[:, 1] - .225, .0026), 0, 1); return grey((.60 + .10 * a + .10 * b) * (1 - .5 * k)), .0006 * a + .002 * noise3(q, .06, 1073) - .0018 * k, dye(ONES(q), 2)
    f = dressed("peacoat", wool, hem=.205, tab=SMOCK, extra=more, neckline=0, shoulder=.072); brass_buttons("peacoat", f, [(s * .046, y) for y in (.585, .510, .435, .360) for s in (1, -1)], .0115)
@piece
def workvest():
    """Osk's harbour vest over a work shirt, and the slabs of granite that grow along his shoulders."""
    def cloth(q, n):
        v, h = weave(q, n); X = np.abs(q[:, 0]); vest = step(.168 - X + .10 * (q[:, 1] < .56), .004) * step(q[:, 1] - .345, .004) * step(.725 - q[:, 1], .01); tape = np.clip(step(.016 - np.abs(X - .100), .002) + step(.018 - np.abs(q[:, 1] - .425), .002), 0, 1) * vest; grime = np.clip(.5 + .6 * noise3(q, .04, 1081), 0, 1) * step(.56 - q[:, 1], .2) * .35
        zip_ = bell(q[:, 0], .003) * (q[:, 2] < 0) * vest; o = A([.66, .235, .030]) * (v * 1.30 * (1 - grime))[:, None]; t = A([.56, .575, .56]) * (.9 + .16 * (np.sin((q[:, 0] + q[:, 1]) * 2 * np.pi / .006) * np.sin((q[:, 0] - q[:, 1]) * 2 * np.pi / .006) > 0) - .3 * grime)[:, None]; r = grey(v) * (1 - vest[:, None]) + o * vest[:, None]; r = r * (1 - tape[:, None]) + t * tape[:, None]; return r * (1 - .6 * zip_)[:, None], h + .0028 * vest - .001 * zip_, dye(1 - vest, 2)
    f = dressed("workvest", cloth, hem=.27, tab=[(y, w * 1.03, a * 1.02, b * 1.02) for y, w, a, b in ROUND], shoulder=.076); r = np.random.default_rng(4)
    for s in (1, -1):
        for i, (x, y, z, w, h_, d) in enumerate([(.112, .742, .030, .040, .020, .060), (.176, .722, .018, .036, .021, .066), (.232, .682, .008, .030, .020, .058), (.262, .634, .002, .022, .019, .046), (.134, .716, .104, .040, .022, .028), (.200, .668, .088, .030, .020, .026)]): gear("workvest", block((s * x, y, z), (w, h_, d), .008, turn(.12 * r.normal() + (.5 if z > .08 else 0), .2 * r.normal(), -s * (.10 + .26 * i if i < 4 else .3)), .88), GRANITE, 30)
@piece
def mothdress():
    """Down to the waist, with a neat buttoned cardigan over it."""
    SLIM = [(.190, .060, -.045, .055), (.230, .112, -.090, .100), (.290, .142, -.118, .130), (.36, .146, -.122, .134), (.43, .136, -.116, .122), (.50, .134, -.114, .118), (.58, .146, -.118, .120), (.64, .150, -.112, .120), (.69, .138, -.098, .116), (.73, .100, -.080, .098), (.765, .080, -.072, .086)]
    f = dressed("mothdress", lambda q, n: knitted(q, n, .335), hem=.335, tab=SLIM, fold=.3, neckline=0, shoulder=.044, pale=0.); T.put("mothdress", tube([front(f, .004, y) + A([0, 0, -.001]) for y in np.linspace(.70, .345, 12)], .0050, 4), dyed(2, .42)); [gear("mothdress", move(turned([(0, 0), (.0085, 0), (.0085, .003), (0, .0045)], 8), front(f, .004, y) + A([0, 0, -.004]), turn(-np.pi / 2, 0, 0)), flat((.58, .54, .46), .1), gloss=.3) for y in (.66, .59, .52, .45, .38)]
@piece
def mane():
    """The deep soft collar a moth is born with."""
    w = np.linspace(0, 2 * np.pi, 25); P = np.stack([np.sin(w) * .104, .728 - .024 * np.cos(w), .008 - np.cos(w) * .100], 1); f = lambda q: chain(q, P, .046 + .006 * np.sin(w * 5), .03) - .006 * noise3(q, .03, 1095)
    T.put("mane", mesh_of(f, (-.18, .62, -.18), (.18, .82, .19), .0100), lambda q, n: (grey(furry(q, n)[0] * 1.05), furry(q, n)[1], dye(ONES(q), 0)), 640, .85, key="ruff"); PLANT.append(("mane", "ruff", 90, .056, 0, lambda q, m: (q - A([0, .74, 0])) * [1, .2, 1] + A([0, -.05, 0]), lambda v, m: np.hypot(v[:, 0], v[:, 2]) > .11, 36, 1.2))
@piece
def wings():
    """Folded round a moth like a shawl. An eye on each, a pale border, and dust in the veins."""
    u, v = np.meshgrid(np.linspace(0, 1, 15), np.linspace(0, 1, 15), indexing="ij"); th = .04 + u * (1.15 + .95 * v * (1 - .35 * v)); hem = .700 - v * (.455 - .060 * np.abs(np.sin(u * np.pi * 2.5)) * v - .10 * u ** 2); rad = .120 + .075 * np.sqrt(v) + .010 * np.sin(u * 9) * v; P = np.stack([np.sin(th) * rad * 1.10, hem, np.cos(th) * (rad + .012) + .008], 2); Q = P.reshape(-1, 3); tr = cKDTree(Q); UV = np.stack([u.ravel(), v.ravel()], 1)
    def paint(q, n):
        d, i = tr.query(both(q), 4); w = 1 / (d + 1e-5) ** 2; w /= w.sum(1)[:, None]; uv = (UV[i] * w[..., None]).sum(1); a, b = uv[:, 0], uv[:, 1]; e = np.hypot((a - .52) * .30, (b - .46) * .42); vein = bell(np.sin((a - .5) * (1.6 - .6 * b) * 17), .10) * .35; band = step(.045 - np.abs(b - .76 - .05 * np.sin(a * 11)), .02); rim_ = step(b - .925, .03) + step(a - .955, .02); dust = noise3(q, .005, 1091)
        r, m = grey((.64 + .10 * dust + .10 * noise3(q, .04, 1092)) * (1 - vein) * (1 - .42 * band)), dye(ONES(q), 1); r, h, m = over(r, .0006 * dust - .001 * vein, m, A([.66, .59, .46]) * (1 + .12 * dust)[:, None], np.clip(rim_, 0, 1) * .9)
        for R0, c in ((.064, (.68, .60, .45)), (.050, (.13, .075, .065)), (.030, (.50, .25, .10)), (.017, (.025, .02, .025))): r, h, m = over(r, h, m, A(c) * (1 + .15 * dust)[:, None], step(R0 - e, .004))
        g = step(.0065 - np.hypot((a - .50) * .30, (b - .435) * .42), .003); return over(r, h, m, A([.80, .76, .68]), g)
    m = shell(P, .005, out=lambda q: q * [1, 0, 1]); T.put("wings", pair(m[:2]), paint, big=.9, inside=1.)
@piece
def apron():
    """A fishmonger's: waxed, striped, tied at the back."""
    b = barrel([(y, w + .010, a - .010, c + .010) for y, w, a, c in ROUND], 2.15)
    def paint(q, n): v, h = weave(q, n, .7); s = step(np.sin(q[:, 0] * 2 * np.pi / .046) - .1, .15); wet = step(noise3(q, .05, 1101) - .3, .4) * .25; k = bell(np.maximum(np.abs(q[:, 0]) - .070, np.abs(q[:, 1] - .420) - .030), .003); return (A([.56, .57, .55]) * (1 - s)[:, None] + A([.10, .16, .25]) * s[:, None]) * (v * 1.35 * (1 - wet) * (1 - .4 * k))[:, None], h - .001 * k, NONE(q)
    W = lambda y: np.interp(y, [.225, .46, .52, .66], [.150, .150, .092, .078]); Y = np.linspace(.228, .665, 15); T.put("apron", plate(b, np.stack([[(x * W(y), y, -.25) for y in Y] for x in np.linspace(-1, 1, 11)]), .007, .005), paint, big=.9, gloss=.10)
    for s in (1, -1): T.put("apron", strap(b, [(s * .076, .655, -.2), (s * .086, .735, -.05), (s * .060, .755, .1)], .016, .010, .004, 9), flat((.10, .16, .25), .2)); T.put("apron", strap(b, [(s * .148, .470, -.14), (s * .20, .465, .0), (s * .12, .460, .2), (0, .455, .22)], .016, .010, .004, 12), flat((.10, .16, .25), .2))
@piece
def scarf():
    w = np.linspace(0, 2 * np.pi, 21); f = lambda q: np.minimum(chain(q, np.stack([np.sin(w) * .108, .738 - .012 * np.cos(w) + .006 * np.sin(w * 3), .008 - np.cos(w) * .108], 1), np.full(21, .031), .012), rbox((q - A([.062, .640, -.160])) @ turn(.10, 0, .12), (0, 0, 0), (.032, .088, .010), .008)) - .003 * noise3(q, .03, 1111)
    def paint(q, n): a, h, m = knitted(q, n, -1); s = step(np.sin(q[:, 1] * 2 * np.pi / .060 + np.arctan2(q[:, 0], q[:, 2]) * (q[:, 1] > .71) * 4) - .2, .15); return a * (1 - .45 * s)[:, None], h, m
    T.put("scarf", mesh_of(f, (-.17, .53, -.21), (.17, .80, .17), .0095), paint, 620, .8, key="scarf")
@piece
def four():
    """A body that goes on four legs."""
    f = lambda q: smin(smin(chain(q, [(0, .452, -.150), (0, .466, .010), (0, .462, .180)], [.126, .118, .116], .03), chain(q, [(0, .480, -.170), (0, .560, -.235), (0, .625, -.268)], [.108, .090, .080], .03), .05), smin(ell(both(q), (.066, .410, .190), (.070, .105, .095)), ell(both(q), (.070, .410, -.165), (.062, .100, .075)), .03), .04) - .003 * noise3(q, .06, 1121)
    def paint(q, n): v, h = fur(q, n, np.tile(A([0, -.5, 1.]), (len(q), 1)), L=.028); u = np.clip(step(.395 - q[:, 1] + .01 * noise3(q, .04, 1122), .03) + step(-(q[:, 2] + .215) + .25 * (.52 - np.maximum(q[:, 1], .36)), .03) * step(.075 - np.abs(q[:, 0]), .03), 0, 1); return grey(v), h, dye(1 - u, 0) + dye(u, 1)
    T.put("four", mesh_of(f, (-.17, .27, -.38), (.17, .74, .34), .0105), paint, 1500, .8, key="skin"); PLANT.append(("four", "skin", 110, .060, 0, along([0, -.6, 1.]) if False else (lambda q, m: np.tile(A([0, -.6, 1.]), (len(q), 1))), lambda v, m: (v[:, 1] > .50) & (v[:, 2] > -.12), 37, 1.0))
@piece
def panniers():
    """Two canvas bags and a rolled blanket: everything somebody could carry."""
    g = lambda q: chain(q, [(0, .452, -.150), (0, .466, .010), (0, .462, .180)], [.126, .122, .116], .03)
    for s in (1, -1):
        gear("panniers", block((s * .164, .420, .030), (.042, .088, .105), .014, turn(0, 0, s * .10), .92), CANVAS); gear("panniers", block((s * .170, .490, .030), (.047, .030, .110), .012, turn(0, 0, s * .10)), CANVAS)
        for z in (-.030, .090): gear("panniers", block((s * .212, .440, z), (.005, .062, .011), .003, turn(0, 0, s * .10)), LEATHER); gear("panniers", block((s * .219, .415, z), (.004, .010, .014), .002, turn(0, 0, s * .10)), BRASS, metal=1.)
    for z in (-.030, .090): T.put("panniers", strap(g, [(s * .15, .47, z) if s else (0, .62, z) for s in (1, 0, -1)], .024, .004, .006, 12), LEATHER); T.put("panniers", strap(g, [(.14, .42, z), (0, .30, z), (-.14, .42, z)], .024, .004, .006, 12), LEATHER)
    a = np.linspace(-.150, .150, 9); roll = tube(np.stack([a, .628 + 0 * a, .030 + .004 * np.sin(a * 30)], 1), .046, 12); T.put("panniers", roll, lambda q, n: (grey((.64 + .10 * noise3(q, .03, 1131)) * (1 - .4 * step(np.sin(q[:, 0] * 2 * np.pi / .075) - .5, .2)) * (1 - .35 * bell(np.sin(np.arctan2(q[:, 1] - .628, q[:, 2] - .03) * 2 + 20 * np.hypot(q[:, 1] - .628, q[:, 2] - .03)), .2) * (np.abs(n[:, 0]) > .7))), .002 * noise3(q, .008, 1132), dye(ONES(q), 2)), big=.9)
@piece
def scarf_four():
    w = np.linspace(0, 2 * np.pi, 19); ax = A([0, .55, -.25]); c = A([0, .575, -.238]); e1, e2 = A([1., 0, 0]), A([0, .42, .91]); P = c + np.cos(w)[:, None] * e1 * .100 + np.sin(w)[:, None] * e2 * .106
    def paint(q, n): a, h, m = knitted(q, n, -1); return a, h, m
    T.put("scarf_four", mesh_of(lambda q: np.minimum(chain(q, P, np.full(19, .027), .01), rbox((q - A([.050, .470, -.330])) @ turn(.30, 0, .10), (0, 0, 0), (.027, .075, .009), .007)) - .002 * noise3(q, .03, 1141), (-.15, .36, -.39), (.15, .67, -.10), .0095), paint, 560, .8, key="scarf")

# ================ ARMS AND LEGS
@piece
def arm_wing():
    """A wing that has learned to hold things: three long feathers for fingers."""
    f = lambda q: smin(chain(q * [1.45, 1, 1], A([(0, -.004, 0), (.008, -.090, .012), (.012, -.175, .010), (.006, -.265, -.022)]), (.066, .072, .066, .040), .03), chain(q * [1.6, 1, 1], A([(.008, -.120, .045), (.008, -.220, .035)]), (.036, .022), .02), .03); m = mesh_of(f, (-.09, -.33, -.11), (.10, .09, .13), .0085); p = plumage(m, along([0, -1., .12]), .023, long=1.25)
    def paint(q, n): v, h = p(q); bars = step(np.sin(q[:, 1] * 2 * np.pi / .052 + 1.2 * noise3(q, .04, 1151)) - .55, .2) * step(-q[:, 1] - .06, .03) * step(np.abs(n[:, 0]) - .3, .3); return grey(v), h, dye(1 - bars, 0) + dye(bars, 1)
    T.put("arm_wing", m, paint, 620, .9, key="arm"); g = FIST + A([0, .006, 0]); q_ = dyed(0, .48, .006); L = []
    for z, l, dz in ((-.034, .096, -.25), (-.010, .108, 0), (.014, .098, .25)): L.append(leaf(g + A([.018, .046, z]), (-.10, -1, dz - .05), l, .0165, (1, -.1, 0), .016, n=(3, 7), thick=.0045, tip=(.8, 1, .95, .35)))
    L.append(leaf(g + A([-.006, .050, -.020]), (-.55, -1, -.45), .062, .0130, (-1, -.1, .2), .008, n=(3, 5), thick=.0045, tip=(.8, 1, .9, .3))); T.put("arm_wing", join(*L), q_, big=1., inside=.9)
    sl = lambda q: smax(limb(q, (.072, .074, .070, .06, .05)) - .8 * sleeve_folds(q), -.150 - q[:, 1] + .010 * np.sin(q[:, 2] * 40), .006)
    def cloth(q, n): a, h, m = knitted(q, n, -1); v, h2 = weave(q, n); e = bell(q[:, 1] + .138, .003); return grey(v * .92 * (1 - .35 * e)), h2 - .001 * e, m
    T.put("arm_wing", mesh_of(sl, (-.10, -.17, -.10), (.11, .10, .11), .0085), cloth, 340, .8, key="sleeve")
    T.put("arm_wing", join(*[leaf((.020, -.100 - .040 * i, .050 + .004 * i), (0, -1, .42 - .08 * i), .135 - .008 * i, .020, (1, 0, .1), .01, n=(3, 6), thick=.004, tip=(.8, 1, .95, .3)) for i in range(4)]), q_, big=.8, inside=.9)
@piece
def arm_moth():
    f = lambda q: smin(chain(q, A([(0, -.004, 0), (.006, -.085, .010), (.010, -.170, .014), (.008, -.240, -.012), (.004, -.300, -.042)]), (.046, .042, .036, .030, .022), .02), chain(q, A([(.004, -.300, -.042), (.016, -.335, -.060), (-.002, -.362, -.066)]), (.018, .014, .007), .008), .008); g = lambda q: smin(f(q), chain(q, A([(.002, -.305, -.046), (-.016, -.334, -.070), (-.014, -.356, -.078)]), (.014, .011, .006), .008), .006)
    def paint(q, n): a, b, m = knitted(q, n, -1); k = step(-(q[:, 1] + .215), .004); v, h = fur(q, n, np.tile(A([0, -1., 0]), (len(q), 1)), L=.018); dark = step(-(q[:, 1] + .300), .02); return a * (1 - k[:, None]) + grey(v * (1 - .6 * dark)) * k[:, None], b * (1 - k) + h * k, m * (1 - k[:, None]) + dye(k, 0)
    T.put("arm_moth", mesh_of(g, (-.07, -.39, -.11), (.08, .07, .08), .0070), paint, 620, .9, key="arm"); fur_cuff("arm_moth", (.006, -.218, -.006), .034, .014)
def paw_leg(name, r, toe, skin, slot2=True):
    P = A([(0, 0, 0), (.003, -.100, -.018), (.003, -.180, -.012), (.003, -.265, .022), (.003, -.325, .010)])
    def f(q):
        d = smin(chain(q, P, r, .03), cap(q, (.003, -.332, .006), (.008, -.338, -.070), .042, .038), .02)
        for x in (-.028, .008, .044): d = smin(d, ell(q, (x, -.343, -.100), (.022, .022, .030)), .008)
        return np.maximum(d, -.365 - q[:, 1]) - .002 * noise3(q, .05, 1161)
    def paint(q, n): v, h = skin(q, n); gap = bell(np.abs(q[:, 0] - .008) - .018, .0036) * (q[:, 2] < -.070); u = step(-(q[:, 1] + .300), .03) * toe; rgb = grey(v * (1 - .55 * gap)); m = dye(1 - u, 0) + dye(u, 1); rgb, m = muddy(rgb, m, dirt(q + A([0, .365, 0]), .10, .30)); return rgb, h - .002 * gap, m
    T.put(name, mesh_of(f, (-.10, -.375, -.15), (.11, .10, .11), .0080), paint, 760, .85, key="skin")
@piece
def leg_paw(): paw_leg("leg_paw", (.088, .080, .058, .044, .044), .8, lambda q, n: fur(q, n, np.tile(A([0, -1., -.1]), (len(q), 1)), L=.024)); T.put("leg_paw", join(*[tube([(x, -.345, -.124), (x, -.350, -.138), (x, -.360, -.146)], [.0062, .0046, .0014], 5) for x in (-.028, .008, .044)]), flat((.10, .085, .075), .2), gloss=.15)
@piece
def leg_newt(): paw_leg("leg_newt", (.080, .070, .052, .042, .040), .0, lambda q, n: warty(q))
@piece
def leg_bird():
    """Feathered to the knee, then a thin scaled shank and four toes."""
    f = lambda q: chain(q, A([(0, 0, 0), (.002, -.085, -.010), (.002, -.155, .006), (.002, -.190, .014)]), (.090, .078, .046, .022), .03); m = mesh_of(f, (-.10, -.22, -.11), (.11, .10, .11), .0090); p = plumage(m, along([0, -1., .1]), .020, long=1.2); T.put("leg_bird", m, lambda q, n: (grey(p(q)[0]), p(q)[1], dye(ONES(q), 0)), 460, .85, key="skin")
    k = [tube([(.002, -.165, .010), (.002, -.255, .026), (.002, -.338, .004)], [.0165, .0135, .0145], 8)]; claw = []
    for a, L in ((-.42, .092), (0, .108), (.42, .092), (np.pi, .060)): d = A([np.sin(a), 0, -np.cos(a)]); b = A([.002, -.344, .002]); k.append(tube([b, b + d * L * .5 + A([0, .006, 0]), b + d * L + A([0, -.008, 0])], [.0140, .0120, .0095], 7)); claw.append(tube([b + d * L + A([0, -.006, 0]), b + d * (L + .016) + A([0, -.006, 0]), b + d * (L + .028) + A([0, -.017, 0])], [.0080, .0056, .0014], 5))
    def shank(q, n): s = np.sin((q[:, 1] * (q[:, 1] > -.33) + np.hypot(q[:, 0], q[:, 2]) * (q[:, 1] <= -.33)) * 2 * np.pi / .0125); g = noise3(q, .012, 1171); return A([.34, .24, .135]) * (.95 + .16 * s + .16 * g)[:, None], .0012 * s, NONE(q)
    T.put("leg_bird", join(*k), shank, big=.9); T.put("leg_bird", join(*claw), flat((.09, .075, .065), .2), gloss=.15)
@piece
def leg_moth():
    f = lambda q: smin(chain(q, A([(0, 0, 0), (.002, -.100, -.018), (.002, -.190, -.010), (.002, -.300, .006), (.002, -.345, .000)]), (.064, .054, .034, .026, .026), .02), cap(q, (.002, -.348, .000), (.004, -.352, -.060), .020, .014), .01)
    def paint(q, n): v, h = fur(q, n, np.tile(A([0, -1., 0]), (len(q), 1)), L=.026, size=.003); d = step(-(q[:, 1] + .235), .03); return grey(v * (1 - .55 * d)), h, dye(ONES(q), 0)
    T.put("leg_moth", mesh_of(lambda q: np.maximum(f(q), -.365 - q[:, 1]), (-.08, -.375, -.09), (.08, .08, .08), .0080), paint, 460, .8, key="skin")

# ================ TAILS AND HATS
@piece
def tail_fan():
    """A wren's tail, held straight up."""
    L = [leaf((.010 * i, .000, .020), (.20 * i, .80, .74), .215 - .016 * abs(i), .0215, (0, .74, -.80), .012, n=(3, 7), thick=.0045, tip=(.6, .95, 1, .45)) for i in range(-2, 3)]
    def paint(q, n): b = step(np.sin(q[:, 1] * 2 * np.pi / .034 + 1.2 * noise3(q, .03, 1181)) - .35, .25); return grey((.56 + .10 * noise3(q, .006, 1182)) * (1 - .45 * b)), .0008 * noise3(q * [1, .3, 1], .006, 1183), dye(ONES(q), 0)
    T.put("tail_fan", join(*L), paint, big=.9, inside=.9)
@piece
def tail_fern(): frond("tail_fern", [(0, 0, 0), (.01, -.04, .10), (.04, .00, .21), (.07, .11, .30), (.09, .21, .31)], .125, .0125, 1191, 15, face=(0, 1, .5))
@piece
def tail_newt():
    P, R = A([(0, .02, -.03), (0, -.07, .07), (.01, -.17, .16), (.04, -.235, .27), (.09, -.245, .37), (.14, -.235, .44)]), (.070, .060, .046, .034, .022, .006); f = lambda q: smin(chain(q * [1.25, 1, 1], P * [1.25, 1, 1], R, .03), 9 + 0 * q[:, 0], .01)
    def paint(q, n): v, h = warty(q); u = step(-n[:, 1] - .25, .25); s = step(noise3(q, .026, 1201) - .8, .15) * (1 - u); return grey(v * (1 - .5 * s)), .45 * h, dye(1 - u, 0) + dye(u, 1)
    T.put("tail_newt", mesh_of(f, (-.09, -.30, -.11), (.17, .10, .46), .0095), paint, 420, .8, key="skin")
@piece
def tail_bob(): T.put("tail_bob", mesh_of(lambda q: ell(q, (0, .010, .030), (.048, .052, .046)) - .004 * noise3(q, .02, 1211), (-.07, -.06, -.04), (.07, .08, .10), .0090), lambda q, n: (grey(fur(q, n, q * [1, 1, .5] + A([0, 0, .02]))[0]), fur(q, n, q * [1, 1, .5] + A([0, 0, .02]))[1], dye(ONES(q), 1)), 200, .8, key="skin"); PLANT.append(("tail_bob", "skin", 30, .046, 0, lambda q, m: m + A([0, .2, .3]), lambda v, m: v[:, 2] > .0, 31, 2.0))
@piece
def sailor():
    """Marrow's cap, to fit a walrus: soft navy crown, a band, a worn leather peak."""
    S_ = lambda k=0.: (lambda q: ell(q, (0, .158, .012), (.136 + k, .116 + k, .132 + k)))
    def f(q): q = (q - A([0, .016, .006])) @ turn(.10, 0, 0); b = np.maximum(np.abs(S_(.019)(q)) - .008, np.abs(q[:, 1] - .224 + .10 * q[:, 2]) - .022); c = ell((q - A([.004, .262, .020])) @ turn(.10, 0, .05), (0, 0, 0), (.166, .040, .162)) - .005 * noise3(q, .05, 1221); pk = np.maximum(np.abs(q[:, 1] - .206 - .55 * (q[:, 2] + .125) + 2.0 * q[:, 0] ** 2) - .0055, np.maximum(np.hypot(q[:, 0] / 1.04, (q[:, 2] + .100) / .86) - .102, q[:, 2] + .100)); return smin(smin(b, c, .008), pk, .004)
    def paint(q, n): v = .58 + .09 * noise3(q, .005, 1222) + .10 * noise3(q, .05, 1223); pk = step(-(q[:, 2] + .112), .004) * step(.222 - q[:, 1], .006); a, h, _ = BLACK(q, n); cord = bell(q[:, 1] - .207 + .10 * q[:, 2], .004) * (1 - pk); r, m = grey(v) * (1 - pk[:, None]) + a * pk[:, None], dye(1 - pk, 2); return over(r, .0005 * noise3(q, .005, 1222) * (1 - pk) + h * pk, m, A([.46, .36, .17]), cord, .0015)
    T.put("sailor", mesh_of(f, (-.19, .14, -.23), (.19, .34, .20), .0085), paint, 760, .95, key="cloth")
@piece
def hardhat():
    """Osk's: scratched cream plastic, worn between the horns."""
    f = lambda q: smin(smin(smax(ell(q, (0, .232, .008), (.112, .098, .122)), .240 - q[:, 1], .006), rbox(q, (0, .332, .012), (.013, .008, .084), .007), .010), np.maximum(np.hypot(q[:, 0] / .94, q[:, 2] + .012) - .150 + .04 * (q[:, 2] > .03), np.abs(q[:, 1] - .244) - .005), .008)
    def paint(q, n): s = np.clip(noise3(q * [.35, 2., .8], .010, 1231) - .7, 0, 1); g = np.clip(noise3(q, .04, 1232), 0, 1) * .25; return A([.62, .585, .46]) * (1 - .55 * s - g + .05 * noise3(q, .05, 1233))[:, None], -.0008 * s, NONE(q)
    T.put("hardhat", mesh_of(f, (-.16, .21, -.19), (.16, .36, .16), .0085), paint, 640, .9, key="hat", gloss=.25)
