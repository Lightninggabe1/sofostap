"""Draws the leaf and wheat textures for nature.gd (our own art: nothing downloaded).
R = brightness, G/B = which way the surface leans (a cheap normal), all tileable.
Run from anywhere: python3 make_nature_tex.py"""
import math, os, random
import numpy as np
from PIL import Image, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "mat")
S = 512

def stamp(lum, nx, ny, cx, cy, l, w, ang, base):
    """One leaf: a pointed ellipse, lit along its spine, folded down the middle."""
    r = int(l) + 2
    ys, xs = np.mgrid[-r:r + 1, -r:r + 1]
    ca, sa = math.cos(ang), math.sin(ang)
    u = (xs * ca + ys * sa) / l          # along
    v = (-xs * sa + ys * ca) / w         # across
    width = np.clip(1 - np.abs(u) ** 1.6, 0, 1)
    inside = np.abs(v) < width
    shade = base * (0.82 + 0.18 * (1 - np.abs(v)) + 0.12 * u) - 0.16 * (np.abs(v) < 0.09)
    side = np.sign(v) * 0.55
    iy, ix = (cy + ys) % S, (cx + xs) % S
    lum[iy[inside], ix[inside]] = shade[inside]
    nx[iy[inside], ix[inside]] = (-sa * side + ca * 0.25)[inside]
    ny[iy[inside], ix[inside]] = (ca * side + sa * 0.25)[inside]

def sheet(name, n, length, width, seed, angle=None, dark=0.22):
    rng = random.Random(seed)
    lum, nx, ny = np.full((S, S), dark), np.zeros((S, S)), np.zeros((S, S))
    for i in range(n):
        depth = i / n                    # later leaves lie on top and catch more light
        a = rng.uniform(0, math.tau) if angle is None else angle + rng.gauss(0, 0.16)
        stamp(lum, nx, ny, rng.randrange(S), rng.randrange(S), length * rng.uniform(0.75, 1.2), width * rng.uniform(0.8, 1.15), a, (0.3 + 0.55 * depth) * rng.uniform(0.86, 1.12))
    px = np.stack([lum, nx * 0.5 + 0.5, ny * 0.5 + 0.5], -1)
    im = Image.fromarray((np.clip(px, 0, 1) * 255).astype("uint8"))
    im.save(os.path.join(OUT, name + ".jpg"), quality=86)
    print(name, os.path.getsize(os.path.join(OUT, name + ".jpg")) // 1024, "KB")

sheet("leaves", 1900, 21, 9, 3)
sheet("ears", 2600, 26, 4.2, 5, angle=math.pi / 2, dark=0.3)
