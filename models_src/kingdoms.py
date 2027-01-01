"""Tinselnee, the tropical kingdom of tin, and the Sary State, winter warriors whose dark magic moves them. Heads first, then
what they wear. Same rules as foes.py."""
from creatures import *
TIN = iron((.265, .275, .275), .9, 601, .5)
WHITE = A([.80, .78, .72])

# ================ TINSELNEE
@piece
def tapir():
    """Malayan tapir: a long sleek black head, a short drooping trunk, round ears tipped with white."""
    def f(q):
        X = both(q); d = ell(q, (0, .156, .012), (.112, .112, .130)); d = smin(d, neck(q, .092), .06); d = smin(d, ell(X, (.056, .112, -.045), (.052, .054, .070)), .035); d = smin(d, cap(q, (0, .150, -.080), (0, .100, -.185), .060, .042), .035); d = smin(d, cap(q, (0, .074, -.050), (0, .054, -.160), .040, .026), .012)
        d = smin(d, chain(q, [(0, .108, -.180), (0, .092, -.232), (0, .056, -.262), (0, .030, -.262)], [.040, .032, .025, .022], .015), .015); d = smin(d, cap(q, (0, .245, -.060), (0, .255, .070), .030, .034), .03); d = smin(d, cap(X, (.022, .188, -.106), (.086, .198, -.070), .015, .019), .020)
        return d - .002 * noise3(q, .06, 603) - .0022 * np.sin(q[:, 1] * 2 * np.pi / .015 - q[:, 2] * 60) * step(-q[:, 2] - .205, .02)
    N = A([0, .08, -.26])
    def paint(q, X, v, h, c):
        w, hh = wrinkled(q); bare = step(-q[:, 2] - .195, .02); v, h = v * (1 - bare) + w * bare, h * (1 - bare) + hh * bare; ly = .066 + .08 * np.clip(q[:, 2] + .18, 0, 1); mouth = bell(q[:, 1] - ly, .0032) * step(-q[:, 2] - .085, .01) * step(q[:, 2] + .205, .01)
        rim = step(.026 - np.linalg.norm((X - c) * [1, 1.15, .6], axis=1), .010); hole = step(.0085 - np.linalg.norm((X - A([.0105, .026, -.280])) * [1, 1, .4], axis=1), .003); return finish(v, h, .55 * bare + .3 * step(.07 - q[:, 1], .02), .6 * rim, 0 * v, mouth, hole, q, (0, 0, 0))
    head("tapir", f, N, (.064, .160, .0185, (.34, .19, .08), "round", dict(tilt=.20, open_=(14, 30), out=.5)), paint, L=.012, size=.0020, lo=(-.19, -.13, -.30), faces=1700); e = ear_paint(0, .9, .22, .31)
    def tip(q, n): r, h, m = e(q, n); return over(r, h, m, WHITE, step(q[:, 1] - .268 - .004 * noise3(q, .01, 604), .004))
    T.put("tapir", pair(ear((.088, .222, .020), (.124, .306, .022), .036, .55, (.40, .0, -1), blunt=True, thick=.012, n=(7, 9))), tip, inside=.9, key="ears"); tufts_head("tapir", "skin", 40, .034, N, lambda v, m: (np.abs(v[:, 0]) < .028) & (v[:, 1] > .20), down=-.5, flat=2.4, crown=True)

def batik(q, s=.056):
    """Our own wax-resist pattern: five-petalled flowers, a vine between them, dots. 1 where the wax kept the cloth pale."""
    a = np.arctan2(q[:, 0], -q[:, 2]) * .17; u, w = a / s, q[:, 1] / s; w = w + .5 * (np.round(u) % 2); cu, cw = (u - np.round(u)) * s, (w - np.round(w)) * s; r = np.hypot(cu, cw); t = np.arctan2(cw, cu); pet = .0135 + .0055 * np.cos(5 * t)
    return np.clip(step(.0016 - np.abs(r - pet), .0008) + step(.0036 - r, .001) + step(.0011 - np.abs(cw - .0095 * np.sin(cu * 2 * np.pi / s)) , .0007) * (r > .022) + bell(np.abs(r - .0235), .0011) * (np.cos(12 * t) > .5), 0, 1)
def waxed(v, h, m, k, col=(.66, .58, .42)): rgb = grey(v) * (1 - k[:, None]) + A(col) * k[:, None]; return rgb, h, m * (1 - k)[:, None]
TUNIC = [(.205, .188, -.166, .172), (.27, .178, -.158, .162), (.35, .164, -.144, .144), (.43, .148, -.128, .126), (.50, .164, -.143, .138), (.58, .190, -.157, .146), (.64, .198, -.150, .147), (.69, .168, -.118, .133), (.73, .106, -.084, .106), (.765, .080, -.072, .088)]
@piece
def tin():
    """A light tin breastplate pitted by salt air, over a sleeveless shirt and a wrapped, waxed cloth."""
    body = barrel(TUNIC)
    def f(q):
        X = both(q); sk = np.clip((.42 - q[:, 1]) / .2, 0, 1); d = body(q) - .6 * rucks(q) - .006 * sk * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 7 + q[:, 1] * 16); d = smin(d, cap(X, (.10, .670, .008), (.172, .652, .006), .056, .060), .04); d = smin(d, collar(q, .728, .086, .088, .008, .018, .010), .01)
        d = d - .007 * step(q[:, 0] - .030 + .35 * (q[:, 1] - .43), .006) * (q[:, 2] < 0) * (q[:, 1] < .43); hem = .215 + .035 * step(q[:, 0] - .02, .05) * (q[:, 2] < 0); return np.maximum(np.maximum(d, -(body(q) + .028) * (q[:, 1] < .30) - 9 * (q[:, 1] >= .30)), hem - q[:, 1])
    def paint(q, n):
        v, h = weave(q, n); low = q[:, 1] < .425; k = batik(q) * low; e = .215 + .035 * step(q[:, 0] - .02, .05) * (q[:, 2] < 0); bd = np.clip(step(.0022 - np.abs(q[:, 1] - e - .020), .001) + step(.0016 - np.abs(q[:, 1] - e - .027), .001), 0, 1); k = np.where(q[:, 1] < e + .024, 0, k); k = np.clip(k + bd * low, 0, 1); fold = bell(q[:, 0] - .030 + .35 * (q[:, 1] - .43), .004) * (q[:, 2] < 0) * low
        rgb, hh, m = waxed(v * (1 - .5 * fold) * np.where(q[:, 1] < e + .018, .55, 1), h + .0006 * k, dye(1. * low, 2), k); up = A([.060, .085, .090]) * (v * 1.5)[:, None]; rgb = np.where(low[:, None], rgb, up); rgb, m = muddy(rgb, m, dirt(q, .30, .25)); return rgb, hh, m
    T.put("tin", mesh_of(f, (-.28, .17, -.22), (.28, .80, .22), .0105), paint, 1700, .9, key="cloth")
    def cuir(q):
        X = both(q); o = body(q) - .016 - .007 * bell(X[:, 0], .020) * (q[:, 2] < 0); hole = np.linalg.norm((X - A([.222, .662, 0])) * [1, 1, .85], axis=1) - .112; nk = np.linalg.norm(q - A([0, .770, -.03]), axis=1) - .112; low = .475 + .040 * np.clip(1 - X[:, 0] / .16, 0, 1) * (q[:, 2] < 0) * -1
        band = np.maximum(q[:, 1] - .70, low - q[:, 1]); d = smax(o, band, .006); d = smax(smax(d, -hole, .006), -nk, .006); roll = lambda e: np.hypot(e, o + .002) - .0060; d = np.minimum(d, np.maximum(roll(nk), band)); d = np.minimum(d, np.maximum(roll(hole), band)); return np.maximum(d, -(body(q) + .002))
    def pl(q, n):
        r, h, m = TIN(q, n); X = np.abs(q[:, 0]); R = np.hypot(X, q[:, 1] - .600); t = np.arctan2(q[:, 1] - .600, q[:, 0]); sp = np.clip(step(.0016 - np.abs(R - .020), .001) + step(.0016 - np.abs(R - .052 - .009 * np.cos(12 * t)), .001) + step(.0016 - np.abs(R - .070), .001) + bell(np.sin(6 * t) * R, .0022) * (R > .022) * (R < .044), 0, 1) * (q[:, 2] < 0); rib = bell((q[:, 1] - .44) % .016 - .008, .002) * (q[:, 1] < .535) * (R > .076); pit = np.clip(noise3(q, .007, 611) - .75, 0, 1); gr = step(noise3(q, .035, 612) - .7, .4) * .45
        r = r * (1 - .45 * sp - .35 * rib - .5 * pit)[:, None]; return r * (1 - gr[:, None]) + A([.16, .26, .22]) * gr[:, None], h - .0022 * sp - .0018 * rib - .002 * pit, m
    T.put("tin", mesh_of(cuir, (-.24, .40, -.22), (.24, .74, .21), .0090), pl, 1200, .95, key="plate", metal=1.)
    g0 = lambda q: body(q) - .012; sash = lambda q, n: (A([.030, .17, .165]) * (weave(q, n)[0] * 1.5 * (1 - .3 * bell((q[:, 1] + .1 * q[:, 0]) % .013 - .0065, .003)))[:, None], weave(q, n)[1], np.zeros((len(q), 3)))
    T.put("tin", plate(g0, np.stack([[(np.sin(t) * .16, .428 + k * .026 + .008 * np.sin(t), -np.cos(t) * .14) for t in np.linspace(0, 2 * np.pi, 26)] for k in (-1, 0, 1)]), .005, .009), sash); T.put("tin", strap(lambda q: body(q) - .018, [(-.085, .435, -.2), (-.095, .36, -.2), (-.088, .27, -.2)], .046, .010, .005, 8), sash); p = front(g0, -.085, .430); gear("tin", block(p + A([0, 0, -.014]), (.022, .024, .012), .009, turn(0, 0, .3)), sash)
    for s in (1, -1): T.put("tin", strap(g0, [(s * .098, .668, -.2), (s * .108, .712, -.05), (s * .110, .712, .05), (s * .098, .668, .2)], .032, .006, .007, 10), LEATHER)

def bare_arm(name, skin, hair=True):
    f = lambda q: smin(limb(q, (.066, .066, .054, .047, .038)) - .003 * noise3(q, .05, 182), fist(q), .012); m = mesh_of(f, (-.09, -.41, -.13), (.10, .09, .09), .0074); sk = skin(m)
    def paint(q, n): v, h = sk(q, n); kn = np.clip(-np.sin((q[:, 2] + .001) * 2 * np.pi / .021) - .6, 0, 1) * step(-(q[:, 1] + .31), .02); return grey(v * (1 - .7 * kn)), h, dye(np.ones(len(q)), 0)
    T.put(name, m, paint, 700, .9, key="skin"); claws(name)
    T.put(name, grid(A([[(.008 + np.cos(w) * r_, y, z + np.sin(w) * r_) for y, z, r_ in ((-.212, -.002, .060), (-.220, -.005, .056), (-.262, -.024, .054), (-.284, -.036, .055), (-.291, -.040, .061))] for w in np.arange(12) * 2 * np.pi / 12]), True, lambda q: q - A([.008, 0, -.015]) - q * [0, 1, 0]), TIN, big=.9, metal=1.)
    def band(q, n): v, h = weave(q, n); return waxed(v, h, dye(np.ones(len(q)), 2), step(.0024 - np.abs(np.abs(q[:, 1] + .088 - .1 * q[:, 0]) - .010), .001))
    T.put(name, tube(np.stack([.006 + np.cos(w) * .067, -.088 + 0 * w, .006 + np.sin(w) * .066], 1), .012, 5) if (w := np.linspace(0, 2 * np.pi, 16)) is not None else None, band)
    c = A([-.002, .004, .002]); T.put(name, grid(A([[c + turn(0, 0, -.12) @ (A([np.cos(a) * np.cos(p), np.sin(p), np.sin(a) * np.cos(p)]) * A([.092, .086, .090])) for p in np.linspace(-.25, 1.4, 5)] for a in np.linspace(-1.7, 1.7, 10)]), False, lambda q: q - c), TIN, big=.9, metal=1.)
    if hair: PLANT.append((name, "skin", 30, .036, 0, lambda q, m: np.tile(A([0, -1., 0]), (len(q), 1)), lambda v, m: (v[:, 1] < -.10) & (v[:, 1] > -.20), 33, 1.0))
@piece
def arm_bare(): bare_arm("arm_bare", lambda m: lambda q, n: fur(q, n, np.tile(A([0, -1., -.15]), (len(q), 1)), L=.016))
@piece
def arm_bare_scale(): bare_arm("arm_bare_scale", lambda m: lambda q, n: scaly(q, n, .0105), False)
@piece
def arm_bare_plume(): bare_arm("arm_bare_plume", lambda m: (lambda p: lambda q, n: p(q))(plumage(m, lambda q: np.tile(A([0, -1., -.1]), (len(q), 1)), .018, long=1.2)), False)
@piece
def leg_tin():
    """Loose dark trousers gathered at the knee, tin greaves, low wrapped boots."""
    def f(q): d = chain(q, A([(0, .0, 0), (.004, -.090, -.010), (.004, -.170, -.012), (.004, -.300, .010)]), (.084, .078, .066, .044), .03); d = d - .0055 * np.sin((q[:, 1] + q[:, 2] * .4) * 2 * np.pi / .034 + 1.8 * noise3(q, .07, 621)) * bell(q[:, 1] + .150, .045); return smin(d, boot(q, -.275), .004)
    def paint(q, n):
        v, h = weave(q, n); g = step(-(q[:, 1] + .262), .003); a, b, _ = LEATHER(q, n); ln = np.clip(np.sin((q[:, 1] + .3 * q[:, 2]) * 2 * np.pi / .017) - .2, 0, 1); rgb = A([.045, .062, .078]) * (v * 1.6)[:, None] * (1 - g[:, None]) + a * (1 - .45 * ln[:, None]) * g[:, None]; rgb, m = muddy(rgb, np.zeros((len(q), 3)), dirt(q + A([0, .365, 0]), .2, .4)); return rgb, h * (1 - g) + (b - .0016 * ln) * g, m
    T.put("leg_tin", mesh_of(f, (-.10, -.375, -.15), (.11, .09, .10), .0080), paint, 760, .9, key="leg")
    sh = lambda rows, w0, w1, n=10: grid(A([[(.004 + np.sin(w) * r_, y, z - np.cos(w) * r_) for y, z, r_ in rows] for w in np.linspace(w0, w1, n)]), False, lambda q: q - q * [0, 1, 0] - A([.004, 0, 0]))
    T.put("leg_tin", sh(((-.212, -.004, .072), (-.232, .0, .064), (-.275, .006, .059), (-.306, .010, .056), (-.313, .010, .061)), -1.5, 1.5), TIN, big=.9, metal=1.)
@piece
def terendak():
    """A wide conical rain hat beaten out of tin."""
    P = [(0, .338), (.018, .334), (.070, .298), (.135, .254), (.214, .200), (.221, .193), (.214, .190), (.130, .236), (.060, .278), (0, .300)]
    def paint(q, n): r, h, m = TIN(q, n); a = np.arctan2(q[:, 0], -q[:, 2]) / (np.pi / 8); R = np.hypot(q[:, 0], q[:, 2]); rib = bell((a - np.round(a)) * R * .39, .0026); ring = step(.0016 - np.abs((R + .002) % .036 - .018), .001); rs = step(noise3(q, .028, 622) - .75, .4) * .4; r = r * (1 - .4 * ring)[:, None] * (1 + .25 * rib)[:, None]; return r * (1 - rs[:, None]) + A([.24, .15, .085]) * rs[:, None], h + .0028 * rib - .0014 * ring, m
    T.put("terendak", turned(P[::-1], 28, (1, 1.02)), paint, big=.9, metal=1., key="plate"); T.put("terendak", turned([(.128, .196), (.134, .200), (.130, .236), (.124, .238)], 20, (1, 1.05)), lambda q, n: waxed(*weave(q, n), dye(np.ones(len(q)), 2), step(.0022 - np.abs(np.abs(q[:, 1] - .214) - .008), .001)), big=.8)
@piece
def headcloth():
    """A folded, waxed cloth tied round the brow with its corner standing up."""
    def f(q): b = np.maximum(np.abs(SK(.010)(q)) - .009 - .003 * np.sin((q[:, 1] + .3 * q[:, 0]) * 2 * np.pi / .018), np.abs(q[:, 1] - .226 + .10 * q[:, 2] - .10 * q[:, 0]) - .030); d = smin(b, ell(q, (.085, .262, -.066), (.020, .052, .030)), .02); return smin(d, ell(q, (-.02, .215, .150), (.034, .022, .020)), .012)
    def paint(q, n): v, h = weave(q, n, .9); return waxed(v, h, dye(np.ones(len(q)), 2), batik(q, .042))
    T.put("headcloth", mesh_of(f, (-.17, .15, -.18), (.17, .35, .19), .0085), paint, 560, 1., key="cloth")
@piece
def kris():
    haft("kris", -.072, .040, .0120, WOOD); held("kris", ahead(turned([(0, -.090), (.012, -.088), (.019, -.076), (.012, -.064), (0, -.062)], 8)), BRASS, metal=1.); x = np.linspace(.040, .395, 22); t = (x - .04) / .355; mid = .0125 * np.sin(t * 2 * np.pi * 3.2) * (1 - .35 * t); w = np.interp(t, [0, .06, .2, .85, 1], [.040, .026, .0165, .0125, .0008])
    edge("kris", list(zip(x, mid + w)) + list(zip(x[::-1], (mid - w)[::-1])), .008, iron((.34, .355, .36), 1.3, 631, .6))
@piece
def shield_tin():
    c = A([-.080, .470, -.262]); R = A([[1, 0, 0], [0, 0, 1], [0, -1, 0]])
    def paint(q, n):
        r, h, m = TIN(q, n); d = np.hypot(q[:, 0] - c[0], q[:, 1] - c[1]); t = np.arctan2(q[:, 1] - c[1], q[:, 0] - c[0]); ring = step(.0020 - np.abs(d - .150), .001) + step(.0020 - np.abs(d - .095), .001); pet = step(.0020 - np.abs(d - .070 - .020 * np.cos(8 * t)), .001); fld = step(d - .099, .002) * step(.146 - d, .002) * (n[:, 2] < 0); k = np.clip(ring + pet, 0, 1); r = r * (1 - .5 * k)[:, None]; return r * (1 - .85 * fld[:, None]) + grey(.62 + .1 * noise3(q, .02, 632)) * .85 * fld[:, None], h - .0024 * k, dye(.85 * fld, 2)
    T.put("shield_tin", move(turned([(0, -.012), (.120, -.016), (.168, -.006), (.176, .002), (.168, .008), (.110, .018), (.046, .026), (.040, .040), (.018, .050), (0, .052)], 26), c, R), paint, big=1., metal=.9, inside=.5)
@piece
def scale_mantle():
    """The pangolin's own armour, coming over its shoulders and down its back."""
    body = barrel(TUNIC); f = lambda q: body(q) - .022; rows = []
    for i, y in enumerate((.345, .395, .445, .495, .545, .595, .640, .680)):
        k = 7 if i % 2 else 6
        for j in range(k): a = (j - (k - 1) / 2) * .34; rows.append(((np.sin(a) * .2, y, .02 + np.cos(a) * .17), (0, -1, .1)))
    T.put("scale_mantle", join(*tile(None, f, rows, .040, .078, thick=.008)), horn_scale, big=1., inside=.3, key="scales")
@piece
def tail_scaled():
    P = [(0, .02, -.02), (0, -.07, .05), (.01, -.17, .11), (.02, -.25, .19), (.03, -.28, .28)]; f = lambda q: chain(q * [.72, 1, 1], A(P) * [.72, 1, 1], [.060, .056, .046, .034, .014], .03); rows = []; C = curve(P, 11)[::-1]
    T.put("tail_scaled", mesh_of(f, (-.11, -.34, -.10), (.13, .09, .32), .0110), lambda q, n: (grey(.5 + .1 * noise3(q, .02, 641)), 0 * q[:, 0], dye(np.ones(len(q)), 0)), 260, .7, key="skin")
    for i in range(1, 10):
        d = C[i - 1] - C[i + 1] if i else C[0] - C[1]; d /= np.linalg.norm(d); up = A([0, d[2], -d[1]]); up = up if up[1] > 0 or up[2] > 0 else -up
        for a in ((-1.0, 0., 1.0) if i % 2 else (-.5, .5)): rows.append((C[i] + up * .05 * np.cos(a) + A([np.sin(a) * .07, 0, 0]), d))
    T.put("tail_scaled", join(*tile(None, f, rows, .030, .062, thick=.007)), horn_scale, big=1., inside=.3, key="scales")

# ================ THE SARY STATE
@piece
def wolf():
    """Arctic wolf: a broad skull in a heavy mane, a pale mask, a long straight muzzle and small thick ears."""
    def f(q):
        X = both(q); d = ell(q, (0, .156, .012), (.124, .112, .132)); d = smin(d, neck(q, .092), .06); d = smin(d, ell(X, (.070, .112, -.045), (.056, .056, .068)), .035); d = smin(d, cap(q, (0, .130, -.085), (0, .106, -.212), .056, .034), .030); d = smin(d, cap(q, (0, .078, -.055), (0, .064, -.182), .040, .021), .012)
        d = smin(d, ell(X, (.018, .096, -.212), (.023, .021, .030)), .010); d = smin(d, cap(X, (.018, .178, -.116), (.090, .204, -.080), .018, .021), .020); d = smin(d, ell(q, (0, .120, -.244), (.021, .015, .014)), .006); return d - .0028 * noise3(q, .06, 703)
    N = A([0, .11, -.25])
    def paint(q, X, v, h, c):
        w = noise3(q, .03, 705); under = np.clip(step(.112 - q[:, 1] + .012 * w, .022) * step(-q[:, 2] + .02, .05) + bell(np.linalg.norm((X - A([.050, .190, -.112])) / [.024, .012, .05], axis=1), 1.) + bell(np.linalg.norm((X - A([.070, .125, -.090])) / [.03, .03, .05], axis=1), 1.) * .8, 0, 1); ly = .0835 - .30 * np.clip(q[:, 2] + .165, 0, 1)
        mouth = bell(q[:, 1] - ly, .0032) * step(-q[:, 2] - .120, .01) + bell(q[:, 0], .0028) * (q[:, 1] < .110) * (q[:, 1] > .082) * (q[:, 2] < -.2); rim, nose, mouth, hole = face(q, X, N, c, .027, mouth, (0, .120, -.244), (.023, .0165, .018), 0, (.011, .118, -.258)); ridge = bell(q[:, 0], .018) * step(-q[:, 2] - .06, .03) * (q[:, 1] > .12) * .45
        sc = step(.0032 - np.abs(q[:, 0] + .040 + .5 * (q[:, 1] - .12)), .002) * step(.030 - np.abs(q[:, 1] - .125), .006) * (q[:, 2] < -.07); r, h, m = finish(v, h, under, rim, nose, mouth, hole, q, (.07, .06, .065), ridge); return over(r, h - .002 * sc, m, A([.40, .22, .20]), sc)
    head("wolf", f, N, (.057, .160, .0205, (.78, .80, .62), "round", dict(tilt=.46, open_=(10, 28))), paint, L=.024, size=.0028, faces=1800); T.put("wolf", pair(ear((.080, .232, .014), (.112, .342, .018), .043, .62, (.35, .02, -1), thick=.014, n=(7, 10))), ear_paint(.55, .75, .23, .34), inside=.9, key="ears")
    tufts_head("wolf", "skin", 150, .074, N, lambda v, m: (v[:, 2] > -.06) & (v[:, 1] < .15) & (v[:, 1] > -.03) & (np.abs(v[:, 0]) > .03), down=.8, flat=1.1); tufts_head("wolf", "skin", 44, .046, N, lambda v, m: (v[:, 2] > -.02) & (v[:, 1] > .17), seed=12, crown=True)
@piece
def walrus():
    """Walrus: two great whiskered pads, long tusks, small sunken eyes, a neck in creases."""
    def f(q):
        X = both(q); d = ell(q, (0, .150, .012), (.128, .112, .130)); nk = neck(q, .102, .012) - .006 * np.sin(q[:, 1] * 2 * np.pi / .038 + 2 * noise3(q, .09, 711)); d = smin(d, nk, .05); d = smin(d, ell(X, (.070, .105, -.040), (.060, .058, .070)), .035); d = smin(d, ell(q, (0, .115, -.115), (.082, .060, .070)), .03)
        d = smin(d, ell(X, (.039, .096, -.166), (.050, .043, .048)), .010); d = smin(d, ell(q, (0, .134, -.176), (.032, .022, .030)), .010); d = smin(d, ell(q, (0, .050, -.120), (.050, .026, .050)), .015); d = smin(d, cap(X, (.030, .186, -.104), (.086, .190, -.070), .019, .022), .022); return d - .003 * noise3(q, .05, 713)
    N = A([0, .11, -.21])
    def paint(q, X, v, h, c):
        pad = step(1.02 - np.linalg.norm((X - A([.039, .096, -.170])) / [.052, .046, .056], axis=1), .10); dots = step(.28 - np.hypot(((X[:, 0]) % .013) / .013 - .5, ((q[:, 1]) % .012) / .012 - .5), .12) * pad; mouth = bell(q[:, 0], .0036) * (q[:, 1] < .122) * (q[:, 1] > .060) * (q[:, 2] < -.17) + bell(q[:, 1] - .060 - .2 * np.abs(X[:, 0] - .04), .004) * (q[:, 2] < -.10) * (X[:, 0] < .09)
        rim = step(.030 - np.linalg.norm((X - c) * [1, 1.1, .6], axis=1), .012); hole = step(.0090 - np.linalg.norm((X - A([.014, .142, -.203])) @ A([[.8, .6, 0], [-.8, 1.2, 0], [0, 0, .3]]).T, axis=1), .003); return finish(v * (1 - .5 * dots), h - .0012 * dots, .8 * pad, .8 * rim, 0 * v, np.clip(mouth, 0, 1), hole, q, (0, 0, 0))
    head("walrus", f, N, (.074, .160, .0155, (.30, .12, .07), "round", dict(tilt=.10, open_=(12, 28), sink=.6)), paint, skin=lambda m, fl: lambda q, n: wrinkled(q, along=(1, .55, 1)), lo=(-.20, -.13, -.25), faces=1700)
    T.put("walrus", pair(tube(curve([(.034, .078, -.176), (.041, .020, -.196), (.042, -.050, -.198), (.034, -.112, -.180)], 9), np.interp(np.linspace(0, 1, 9), [0, .7, 1], [.0165, .0125, .0025]), 8)), ivory, big=1.3, gloss=.12); r = np.random.default_rng(7); W = []
    for i in range(16): x, y = .016 + .060 * r.random(), .072 + .050 * r.random(); b = A([x, y, -.205 + .5 * (x - .039) ** 2 * 20]); W.append([b, b + A([(x - .02) * .5, -.020, -.014]), b + A([(x - .02) * .9, -.056, -.010])])
    T.put("walrus", pair(join(*[tube(p, [.0019, .0017, .0006], 3) for p in W])), flat((.62, .55, .40), .1), inside=.7)
@piece
def muskox():
    """Musk ox: a plate of horn across the whole skull that sweeps down and hooks up, and hair to the chest."""
    def f(q):
        X = both(q); d = ell(q, (0, .154, .014), (.124, .112, .130)); d = smin(d, neck(q, .102), .06); d = smin(d, ell(X, (.062, .108, -.045), (.054, .058, .070)), .035); d = smin(d, cap(q, (0, .148, -.080), (0, .088, -.190), .068, .050), .035); d = smin(d, cap(q, (0, .074, -.050), (0, .052, -.160), .048, .032), .015); d = smin(d, ell(q, (0, .088, -.206), (.050, .038, .032)), .018); return smin(d, cap(X, (.030, .190, -.106), (.092, .190, -.066), .018, .021), .022) - .003 * noise3(q, .06, 723)
    N = A([0, .09, -.23])
    def paint(q, X, v, h, c):
        pale = step(-(q[:, 2] + .178), .020) * step(q[:, 1] - .05, .02); ly = .062 + .12 * np.clip(q[:, 2] + .18, 0, 1); mouth = bell(q[:, 1] - ly, .0034) * step(-q[:, 2] - .10, .01); rim = step(.030 - np.linalg.norm((X - c) * [1, 1.15, .6], axis=1), .010); hole = step(.010 - np.linalg.norm((X - A([.022, .096, -.236])) @ A([[.85, .5, 0], [-.55, 1.25, 0], [0, 0, .3]]).T, axis=1), .004); return finish(v, h, pale, .7 * rim, 0 * v, mouth, hole, q, (0, 0, 0))
    head("muskox", f, N, (.070, .160, .0195, (.30, .16, .07), "bar", dict(tilt=.24, open_=(16, 30), out=.5)), paint, L=.034, size=.0036, lo=(-.20, -.14, -.27), faces=1600); path = curve([(.060, .236, -.018), (.118, .214, -.008), (.152, .150, -.008), (.164, .092, -.040), (.182, .082, -.092), (.204, .116, -.130)], 22); t = np.linspace(0, 1, 22)
    def horn(q, n): g = noise3(q * [1, .25, 1], .008, 725); X = both(q); k = np.clip((.20 - q[:, 1]) / .08, 0, 1); return A([.44, .36, .25])[None] * (.85 + .20 * g + .12 * noise3(q, .03, 726) - .55 * k * (1 - .4 * k))[:, None], .0016 * g, np.zeros((len(q), 3))
    boss = lambda q: smin(smax(ell(both(q), (.050, .232, -.012), (.056, .040, .076)), .208 - q[:, 1], .01), cap(both(q), (.060, .236, -.018), (.104, .222, -.010), .038, .034), .015) - .002 * noise3(q * [1, .4, 1], .012, 727)
    T.put("muskox", mesh_of(boss, (-.16, .17, -.11), (.16, .30, .09), .0085), horn, 460, 1.2, key="horn", gloss=.08); T.put("muskox", pair(tube(path, np.interp(t, [0, .2, .6, .85, 1], [.036, .034, .023, .012, .0025]), 9)), horn, big=1.1, key="horn2", gloss=.1)
    tufts_head("muskox", "skin", 170, .110, N, lambda v, m: (v[:, 2] > -.10) & (v[:, 1] < .15) & (v[:, 1] > -.02) & (np.abs(v[:, 0]) > .03), down=1.2, flat=.8); tufts_head("muskox", "skin", 40, .060, N, lambda v, m: (v[:, 2] > .02) & (v[:, 1] > .16), seed=12, down=.9)
@piece
def owl():
    """Snowy owl: a round head of white feathers flecked dark, two shallow dishes for a face, and a yellow stare."""
    def f(q):
        X = both(q); d = ell(q, (0, .166, .002), (.138, .130, .124)); d = smin(d, neck(q, .096), .07); dish = ell(X, (.050, .164, -.140), (.060, .064, .030)); d = smax(d, -dish, .016); d = smin(d, cap(X, (.016, .190, -.116), (.082, .224, -.086), .014, .018), .018); return smin(d, cap(q, (0, .190, -.116), (0, .140, -.126), .016, .014), .012) - .0016 * noise3(q, .05, 733)
    N = A([0, .15, -.15])
    def paint(q, X, v, h, c):
        R = np.hypot(X[:, 0] - .050, q[:, 1] - .164); fr = step(-q[:, 2] - .05, .03); disc = step(.064 - R, .006) * fr; ray = np.sin(np.arctan2(q[:, 1] - .164, X[:, 0] - .05) * 34) * disc; fleck = step(np.sin(q[:, 1] * 2 * np.pi / .026 + 2.4 * noise3(q, .03, 735)) - .62, .2) * step(noise3(q, .016, 736) - .05, .3) * (1 - disc) * step(q[:, 1] - .05, .03); edge_ = bell(R - .066, .0042) * fr
        rim = step(.032 - np.linalg.norm((X - c) * [1, 1.1, .6], axis=1), .006); return finish(v * (1 - disc) + (.80 + .07 * ray) * disc, h * (1 - .7 * disc) + .0005 * ray, disc, .95 * rim, 0 * v, 0 * v, 0 * v, q, (0, 0, 0), .75 * fleck + .5 * edge_)
    head("owl", f, N, (.050, .166, .0265, (.86, .62, .06), "round", dict(tilt=.30, open_=(16, 40), out=.35)), paint, down=.7, lo=(-.19, -.13, -.18), hi=(.19, .33, .18), faces=1500, skin=lambda m, fl: (lambda p: lambda q, n: p(q))(plumage(m, fl, .015, long=1.1)))
    T.put("owl", mesh_of(lambda q: chain(q * [1.25, 1, 1], [(0, .156, -.118), (0, .140, -.146), (0, .112, -.152), (0, .096, -.142)], [.018, .016, .009, .002], .01), (-.03, .085, -.18), (.03, .18, -.09), .0060), horny((.03, .03, .032), (.10, .095, .09), .15, .10), 200, 1.3, key="bill", gloss=.18); tufts_head("owl", "skin", 50, .046, N, lambda v, m: (v[:, 2] > -.04) & (v[:, 1] < .10) & (v[:, 1] > -.02), down=1., flat=1.)

WINTER = [(.150, .212, -.188, .196), (.24, .202, -.180, .186), (.33, .188, -.168, .168), (.43, .168, -.150, .148), (.50, .188, -.164, .156), (.58, .212, -.176, .162), (.64, .216, -.168, .162), (.69, .184, -.134, .148), (.73, .120, -.096, .118), (.765, .092, -.084, .100)]
puffs = lambda y, s=.052: np.abs(np.sin(y * np.pi / s))
RED_RAG = lambda q, n: (A([.200, .042, .040]) * (weave(q, n)[0] * 1.45 * (1 - .4 * np.clip(noise3(q, .02, 741), 0, 1)))[:, None], weave(q, n)[1], np.zeros((len(q), 3)))
ICE = lambda q, n: (A([.58, .66, .70]) * (.9 + .2 * noise3(q, .012, 742))[:, None], .0016 * noise3(q, .008, 743), np.zeros((len(q), 3)))
@piece
def parka():
    """A padded coat in quilted rolls, torn at the hem and crusted with ice, patched with cloth taken from other Sary."""
    body = barrel(WINTER); hem = lambda q: .172 + .022 * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 7 + 1.3) * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 3) + .010 * noise3(q * [1, .1, 1], .016, 744)
    def f(q): X = both(q); d = body(q) - .010 * puffs(q[:, 1] + .006 * noise3(q, .08, 745)) - .5 * rucks(q); d = smin(d, cap(X, (.10, .676, .008), (.190, .655, .006), .066, .070), .045); return np.maximum(np.maximum(d, -(body(q) + .030) * (q[:, 1] < .30) - 9 * (q[:, 1] >= .30)), hem(q) - q[:, 1])
    def paint(q, n):
        v, h = weave(q, n, .9); p = puffs(q[:, 1] + .006 * noise3(q, .08, 745)); v = v * (.62 + .42 * p); fr = q[:, 2] < 0; a = np.arctan2(q[:, 0], q[:, 2]); pc = step(.5 - np.maximum(np.abs(q[:, 0] - .095) / .085, np.abs(q[:, 1] - .345) / .10), .01) * fr + step(.5 - np.maximum(np.abs(q[:, 0] + .06) / .10, np.abs(q[:, 1] - .55) / .12), .01) * (~fr); st = step(.5 - np.maximum(np.abs(q[:, 0] - .095) / .098, np.abs(q[:, 1] - .345) / .113), .01) * fr * (1 - pc) * (np.sin((q[:, 0] + q[:, 1]) * 2 * np.pi / .011) > 0); op = bell(q[:, 0] - .012, .0034) * fr
        rgb, m = muddy(grey(v * (1 - .55 * op) * (1 - .6 * st)), dye(np.ones(len(q)), 2), dirt(q, .34, .3)); rgb, h, m = over(rgb, h, m, A([.155, .120, .090]) * (weave(q, n, 1.4)[0] * 1.5)[:, None], pc); ice = np.clip(step(hem(q) + .030 - q[:, 1] + .012 * noise3(q, .02, 746), .018) * .85 + step(noise3(q, .03, 747) - .9, .4) * .35 * (q[:, 1] > .6), 0, 1); return over(rgb, h + .001 * ice, m, A([.60, .67, .71]) * (.9 + .15 * noise3(q, .008, 748))[:, None], ice)
    T.put("parka", mesh_of(f, (-.31, .13, -.25), (.31, .80, .25), .0112), paint, 2000, .85, key="cloth"); g0 = lambda q: body(q) - .016
    T.put("parka", plate(g0, np.stack([[(np.sin(t) * .17, .425 + k * .022 + .012 * np.sin(t + 1), -np.cos(t) * .15) for t in np.linspace(0, 2 * np.pi, 26)] for k in (-1, 0, 1)]), .004, .009), RED_RAG); p = front(g0, .075, .425); gear("parka", block(p + A([0, 0, -.012]), (.024, .022, .012), .009, turn(0, 0, .4)), RED_RAG); T.put("parka", strap(g0, [(.080, .42, -.2), (.095, .34, -.2), (.080, .26, -.2)], .034, .008, .005, 8), RED_RAG)
    for y in (.635, .565, .495): p = front(f, .012, y); T.put("parka", tube([p + A([-.030, .003, -.006]), p + A([0, 0, -.011]), p + A([.030, -.003, -.006])], [.005, .0085, .005], 6), ivory)
def furry(q, n): return fur(q, n, (q - A([0, .74, 0])) * [1, .2, 1] + A([0, -.06, 0]), L=.034, size=.0036)
@piece
def ruff():
    """A thick collar of pale winter fur."""
    w = np.linspace(0, 2 * np.pi, 25); P = np.stack([np.sin(w) * .128, .722 - .030 * np.cos(w), .010 - np.cos(w) * .122], 1); R = .047 + .006 * np.sin(w * 5); f = lambda q: chain(q, P, R, .03) - .005 * noise3(q, .03, 751)
    T.put("ruff", mesh_of(f, (-.20, .62, -.20), (.20, .82, .21), .0105), lambda q, n: (A([.60, .575, .53]) * (furry(q, n)[0] * 1.25)[:, None], furry(q, n)[1], np.zeros((len(q), 3))), 640, .8, key="ruff"); PLANT.append(("ruff", "ruff", 110, .062, 1, lambda q, m: (q - A([0, .74, 0])) * [1, .2, 1] + A([0, -.05, 0]), lambda v, m: np.hypot(v[:, 0], v[:, 2]) > .13, 36, 1.2))
def quilt_arm(q, k=1.): return limb(q, (.074, .072, .064, .056, .050)) - .007 * puffs(q[:, 1] + .01, .040) * k - .4 * sleeve_folds(q)
def fur_cuff(part, c, r, t=.021): w = np.linspace(0, 2 * np.pi, 13); m = tube(np.stack([c[0] + np.cos(w) * r, c[1] + .012 * np.sin(w), c[2] + np.sin(w) * r], 1), t, 7); T.put(part, m, lambda q, n: (A([.58, .555, .51]) * (fur(q, n, np.tile(A([0, -1., 0]), (len(q), 1)), L=.026, size=.0034)[0] * 1.25)[:, None], fur(q, n, np.tile(A([0, -1., 0]), (len(q), 1)), L=.026)[1], np.zeros((len(q), 3))), big=.9)
@piece
def arm_parka():
    def paint(q, n): v, h = weave(q, n, .9); g = step(-(q[:, 1] + .290), .004); a, b, _ = LEATHER(q, n); p = puffs(q[:, 1] + .01, .040); return grey(v * (.64 + .40 * p)) * (1 - g[:, None]) + a * g[:, None], h * (1 - g) + b * g, dye(1 - g, 2)
    T.put("arm_parka", mesh_of(lambda q: smin(quilt_arm(q), fist(q, 1.) - .004, .012), (-.11, -.42, -.14), (.12, .10, .10), .0080), paint, 720, .85, key="arm"); fur_cuff("arm_parka", (.004, -.272, -.030), .050)
def cracks(part, f, seed, runs, r0=.0029, branch=True):
    """Light splitting the skin: jagged veins that follow the surface."""
    r = np.random.default_rng(seed); out = []
    for a, y0, y1, n in runs:
        P = []
        for i, y in enumerate(np.linspace(y0, y1, n)): a += r.uniform(-.62, .62); z = np.interp(-y, [0, .085, .17, .24, .292, .34], [0, .010, .016, -.012, -.040, -.062]); P.append((np.cos(a) * .12 + .006, y + r.uniform(-.006, .006), z + np.sin(a) * .12))
        S = onto(f, P, -.0004); out.append(tube(S, r0 * np.interp(np.linspace(0, 1, n), [0, .6, 1], [.35, 1, 1.25]), 4))
        if branch:
            for i in range(2, n - 2, 2): b = onto(f, [S[i], S[i] + A([r.uniform(-.022, .022), -.016, r.uniform(-.022, .022)]), S[i] + A([r.uniform(-.04, .04), -.026, r.uniform(-.04, .04)])], .001); out.append(tube(b, [r0 * .8, r0 * .5, r0 * .15], 3))
    T.put(part, join(*out), flat((.50, .50, .50)), glow=.90, inside=.8)
def shards(part, n=6, seed=5):
    r = np.random.default_rng(seed); s = []
    for i in range(n): a = i * 2 * np.pi / n + r.uniform(-.3, .3); c = FIST + A([np.cos(a) * .060, np.sin(a) * .060, r.uniform(-.06, .03)]); d = A([np.cos(a) * .4, np.sin(a) * .4, -1.]); d /= np.linalg.norm(d); u = np.cross(d, A([0, 1., .2])); u /= np.linalg.norm(u); w = np.cross(d, u); L, k = r.uniform(.022, .045), r.uniform(.005, .009); s.append(hull([c + d * L, c - d * L * .6] + [c + (u * np.cos(t) + w * np.sin(t)) * k for t in np.arange(4) * np.pi / 2]))
    T.put(part, join(*s), flat((.70, .70, .70)), glow=.9)
@piece
def arm_curse():
    """The striking arm: the sleeve burst at the elbow, the flesh gone black, and green-gold light coming through it."""
    rag = lambda q: -.168 + .016 * np.sin(np.arctan2(q[:, 2], q[:, 0]) * 6) + .010 * noise3(q * [1, .1, 1], .014, 761); up = lambda q: np.maximum(quilt_arm(q), rag(q) - q[:, 1])
    def paint(q, n): v, h = weave(q, n, .9); p = puffs(q[:, 1] + .01, .040); b = step(rag(q) + .018 - q[:, 1], .012); return grey(v * (.64 + .40 * p) * (1 - .8 * b)), h, dye(1 - .4 * b, 2)
    T.put("arm_curse", mesh_of(up, (-.11, -.21, -.11), (.12, .10, .11), .0080), paint, 430, .85, key="arm"); low = lambda q: smin(limb(q, (.060, .060, .050, .050, .044)) - .004 * noise3(q * [1, .4, 1], .022, 762), fist(q) - .003, .014)
    def dead(q, n): w, h = wrinkled(q, along=(1, .35, 1)); return A([.055, .060, .058]) * (w * 1.5)[:, None], h * 1.4, np.zeros((len(q), 3))
    T.put("arm_curse", np_cut(mesh_of(low, (-.10, -.42, -.14), (.11, -.10, .10), .0078)), dead, 560, 1., key="skin", gloss=.12); T.put("arm_curse", join(*[tube([FIST + A([-.012, -.024, z]), FIST + A([-.030, -.022, z - .012]), FIST + A([-.036, .004, z - .034])], [.0075, .0055, .001], 5) for z in (-.032, -.011, .010, .031)]), flat((.030, .032, .030), .2), gloss=.2)
    whole = lambda q: np.minimum(low(q), up(q)); cracks("arm_curse", whole, 3, [(.2, -.060, -.345, 11), (1.7, -.11, -.340, 10), (3.1, -.13, -.330, 9), (4.6, -.09, -.345, 10)]); shards("arm_curse")
def np_cut(m): return m
@piece
def leg_bound():
    """Padded trousers bound crosswise with strips of hide, and boots stuffed with fur."""
    f = lambda q: smin(chain(q, A([(0, .0, 0), (.004, -.090, -.010), (.004, -.180, -.010), (.004, -.290, .010)]), (.088, .082, .070, .058), .03) - .004 * noise3(q, .045, 771), boot(q, -.262) - .003, .006)
    def paint(q, n): v, h = weave(q, n); g = step(-(q[:, 1] + .268), .003); a, b, _ = LEATHER(q, n); fr = step(noise3(q, .018, 772) - .2, .4) * step(-(q[:, 1] + .315), .02) * .6; rgb = A([.085, .088, .098]) * (v * 1.5)[:, None] * (1 - g[:, None]) + a * .8 * g[:, None]; return rgb * (1 - fr[:, None]) + A([.58, .65, .69]) * fr[:, None], h * (1 - g) + b * g, np.zeros((len(q), 3))
    T.put("leg_bound", mesh_of(f, (-.11, -.375, -.16), (.12, .10, .11), .0082), paint, 720, .85, key="leg"); fur_cuff("leg_bound", (.004, -.252, .004), .057, .022); hide = lambda q, n: (A([.34, .29, .22]) * (.9 + .2 * noise3(q, .01, 773))[:, None], .0008 * noise3(q, .006, 774), np.zeros((len(q), 3)))
    for s in (1, -1): w = np.linspace(0, 4 * np.pi, 22); T.put("leg_bound", strap(f, [(np.cos(s * t) * .09 + .004, -.085 - t / (4 * np.pi) * .150, np.sin(s * t) * .09) for t in w], .016, .003, .005, 26, 2), hide)
@piece
def hood_fur():
    """A padded hood rimmed with fur."""
    def f(q): o = smin(ell(q, (0, .150, .014), (.156, .158, .164)), cap(q * [.86, 1, 1], (0, .060, .022), (0, -.030, .022), .120, .148), .05) - .006 * puffs(q[:, 1], .046); cut = -.050 - .40 * np.clip(q[:, 1] - .15, 0, 1) - .9 * np.clip(.045 - q[:, 1], 0, .07) - q[:, 2]; return smax(smax(smax(o, cut, .010), -(o + .014), .004), -.040 - q[:, 1], .008)
    def paint(q, n): v, h = weave(q, n, .9); return grey(v * (.66 + .38 * puffs(q[:, 1], .046))), h, dye(np.ones(len(q)), 2)
    T.put("hood_fur", mesh_of(f, (-.21, -.07, -.19), (.21, .35, .22), .0098), paint, 820, .8, key="cloth"); w = np.linspace(-2.5, 2.5, 19); P = np.stack([np.sin(w) * .150, .150 + np.cos(w) * .158, -.052 - .40 * np.clip(np.cos(w) * .158, 0, 1)], 1); rim = lambda q: chain(q, P, .026 + .004 * np.sin(w * 6), .02) - .004 * noise3(q, .02, 781)
    flow = lambda q: q - A([0, .15, .10]); T.put("hood_fur", mesh_of(rim, (-.21, -.02, -.17), (.21, .36, .02), .0100), lambda q, n: (A([.60, .575, .53]) * (fur(q, n, flow(q), L=.03, size=.0036)[0] * 1.25)[:, None], fur(q, n, flow(q), L=.03)[1], np.zeros((len(q), 3))), 420, .8, key="ruff"); PLANT.append(("hood_fur", "ruff", 70, .050, 1, lambda q, m: flow(q), lambda v, m: v[:, 1] > .0, 37, 1.2))
@piece
def iceaxe():
    haft("iceaxe", -.085, .255, .0125, WOOD); edge("iceaxe", [(.200, .010), (.190, .060), (.170, .118), (.215, .128), (.262, .112), (.262, .050), (.258, .010)], .010, iron((.30, .33, .36), .9, 791, .4)); edge("iceaxe", [(.215, -.010), (.212, -.050), (.190, -.110), (.240, -.058), (.250, -.010)], .010, iron((.30, .33, .36), .9, 792, .4)); held("iceaxe", ahead(turned([(.0130, .195), (.0185, .198), (.0185, .262), (.0130, .266)], 8)), DARK, metal=1.); w = np.linspace(0, 8 * np.pi, 30); held("iceaxe", tube(np.stack([np.cos(w) * .0145, np.sin(w) * .0145, .070 - w / w[-1] * .110], 1), .0032, 3), flat((.30, .25, .16), .3))

# ================ MODERN CLOTHES: the Peaceful State's own, and what the Sary put on over their winter gear to pass for them
@piece
def hoodie():
    HOOD = [(.285, .178, -.150, .152), (.34, .182, -.156, .158), (.43, .174, -.152, .150), (.50, .180, -.156, .150), (.58, .198, -.164, .154), (.64, .204, -.156, .153), (.69, .174, -.122, .140), (.73, .112, -.088, .112), (.765, .086, -.078, .096)]; body = barrel(HOOD)
    def f(q):
        X = both(q); d = body(q) - 1.1 * rucks(q); d = smin(d, cap(X, (.10, .672, .008), (.186, .650, .006), .062, .066), .045); d = d - .006 * step(.325 - q[:, 1], .004) * -1; d = smin(d, np.maximum(rbox(q, (0, .415, -.150), (.098, .052, .018), .014), (X[:, 0] - .098 + .55 * np.clip(q[:, 1] - .415, 0, 1))), .006)
        w = np.linspace(-2.6, 2.6, 15); d = smin(d, chain(q, np.stack([np.sin(w) * .108, .722 + .014 * np.cos(w + np.pi), .020 + np.cos(w) * .112], 1), np.full(15, .026), .02), .012); return smin(d, ell(q, (0, .665, .150), (.092, .078, .046)), .02)
    def paint(q, n):
        v, h = weave(q, n, .8); X = np.abs(q[:, 0]); fr = q[:, 2] < 0; rib = np.sin(np.arctan2(q[:, 0], q[:, 2]) * 70) * (q[:, 1] < .322); k = np.clip(bell(q[:, 1] - .324, .0022) + bell(np.maximum(X - .096 + .55 * np.clip(q[:, 1] - .415, 0, 1), np.abs(q[:, 1] - .415) - .052), .0024) * fr + .7 * bell(X - .176, .002) * (q[:, 1] > .6), 0, 1); rgb, m = muddy(grey(v * (1 - .45 * k) * (1 + .12 * rib)), dye(np.ones(len(q)), 2), dirt(q, .2, .2)); return rgb, h - .0014 * k + .0014 * rib, m
    T.put("hoodie", mesh_of(f, (-.30, .26, -.22), (.30, .80, .23), .0105), paint, 1700, .8, key="cloth")
    for s in (1, -1): p = front(f, s * .030, .690); T.put("hoodie", tube([p, p + A([s * .002, -.030, -.010]), front(f, s * .034, .610) + A([0, 0, -.005]), front(f, s * .033, .575) + A([0, 0, -.006])], [.0032, .0032, .0032, .0042], 5), flat((.66, .64, .58), .1))
def sleeve_arm(name, glow):
    f = lambda q: smin(smin(limb(q, (.070, .067, .060, .056, .050)) - 1.2 * sleeve_folds(q), cap(q, (.005, -.268, -.028), (.004, -.286, -.038), .045, .043), .006), fist(q), .010)
    def paint(q, n): v, h = weave(q, n, .8); g = step(-(q[:, 1] + .294 + (q[:, 2] + .036) * -.35), .003); rib = np.sin(np.arctan2(q[:, 2] + .03, q[:, 0]) * 26) * step(-(q[:, 1] + .258), .003) * (1 - g); a, b = fur(q, n, np.tile(A([0, -1., -.15]), (len(q), 1)), L=.016); kn = np.clip(-np.sin((q[:, 2] + .001) * 2 * np.pi / .021) - .6, 0, 1) * g; return grey(v * (1 + .12 * rib) * (1 - .4 * bell(q[:, 1] + .258, .002))) * (1 - g[:, None]) + grey(a * (1 - .7 * kn)) * g[:, None], h * (1 - g) + b * g + .0012 * rib, dye(1 - g, 2) + dye(g, 0)
    T.put(name, mesh_of(f, (-.10, -.41, -.13), (.11, .09, .10), .0076), paint, 740, .85, key="arm"); claws(name)
    if glow: cracks(name, f, 8, [(.4, -.10, -.35, 9), (3.3, -.20, -.345, 7)], .0030, False)
    if glow: w = np.linspace(0, 2 * np.pi, 13); T.put(name, tube(np.stack([.004 + np.cos(w) * .046, -.290 + .005 * np.sin(5 * w), -.040 + np.sin(w) * .045], 1), .0075, 4), ICE)
@piece
def arm_hoodie(): sleeve_arm("arm_hoodie", False)
@piece
def arm_hidden(): sleeve_arm("arm_hidden", True)
@piece
def leg_jeans():
    def f(q): d = chain(q, A([(0, .0, 0), (.004, -.090, -.010), (.004, -.190, -.010), (.004, -.305, .008)]), (.082, .074, .064, .060), .03) - .005 * np.sin((q[:, 1] + q[:, 2] * .4) * 2 * np.pi / .030 + 1.8 * noise3(q, .07, 801)) * (bell(q[:, 1] + .285, .030) + .6 * bell(q[:, 1] + .170, .03)); d = np.maximum(d, -.322 - q[:, 1]); s_ = smin(cap(q, (.004, -.318, .022), (.012, -.328, -.065), .042, .037), ell(q, (.013, -.332, -.088), (.045, .030, .040)), .018); return smin(smin(s_, rbox(q, (.010, -.351, -.030), (.049, .014, .100), .012), .003), d, .003)
    def paint(q, n):
        v, h = weave(q, n, 1.1); sh = step(-(q[:, 1] + .318), .003) * step(1, 1); sh = np.where((q[:, 2] < -.053) & (q[:, 1] < -.284), 1., sh); fade = step(.05 - np.abs(q[:, 1] + .12), .05) * (n[:, 2] < 0) * .35; sm = np.clip(bell(q[:, 2] - .002, .0022) * (np.abs(n[:, 0]) > .5) + bell(q[:, 1] + .311, .0018), 0, 1); jean = A([.070, .105, .170]) * (v * 1.5 * (1 - .4 * sm) * (1 + fade))[:, None]; sole = step(-(q[:, 1] + .341), .002); X = np.abs(q[:, 0] - .010); lace = np.clip(1.6 * np.sin(q[:, 2] * 2 * np.pi / .017) - .5, 0, 1) * (X < .018) * (q[:, 1] > -.318) * (q[:, 2] < -.045); st = step(.005 - np.abs(q[:, 1] + .328 - .3 * (q[:, 2] + .03)), .001) * (X > .03) * (q[:, 2] > -.07)
        shoe = A([.56, .55, .52]) * (.92 + .1 * noise3(q, .03, 802))[:, None] * (1 - .35 * st - .25 * lace + .15 * sole)[:, None]; rgb = jean * (1 - sh[:, None]) + shoe * sh[:, None]; rgb, m = muddy(rgb, np.zeros((len(q), 3)), dirt(q + A([0, .365, 0]), .12, .3)); return rgb, h * (1 - sh) + (.0016 * lace - .002 * bell(q[:, 1] + .341, .0016)) * sh, m
    T.put("leg_jeans", mesh_of(f, (-.10, -.375, -.15), (.11, .09, .10), .0078), paint, 820, .9, key="leg")
