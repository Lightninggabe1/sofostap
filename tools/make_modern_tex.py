"""Modern wall textures for the Tonkinese palace (Chapter 5), which is present-day, not
medieval. Writes greyscale albedo + OpenGL normal maps, 512 px and seamless, into
game/assets/arch/:
  ashlar   smooth cut limestone cladding in a stack bond (the palace walls)
  granite  dark speckled stone (bases and plinths)
  metal    standing-seam metal roofing
  glass    curtain-wall glazing: big panes and thin mullions
Run: python3 tools/make_modern_tex.py
"""
import os
import numpy as np
from PIL import Image

S = 512
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "arch")
rng = np.random.default_rng(7)


def noise(scale, octaves=4):
    """Seamless value noise: sums of periodic random grids, upsampled smoothly."""
    acc = np.zeros((S, S))
    amp = 1.0
    total = 0.0
    for o in range(octaves):
        n = max(2, int(scale * (2 ** o)))
        g = rng.random((n, n))
        # wrap, then bicubic-ish upsample by PIL on a tiled 3x3 to stay seamless
        tile = np.tile(g, (3, 3))
        im = Image.fromarray((tile * 255).astype(np.uint8)).resize((S * 3, S * 3), Image.BICUBIC)
        a = np.asarray(im, dtype=np.float64)[S:2 * S, S:2 * S] / 255.0
        acc += a * amp
        total += amp
        amp *= 0.5
    return acc / total


def save(name, albedo, height, strength):
    a = np.clip(albedo, 0, 1)
    Image.fromarray((a * 255).astype(np.uint8)).convert("RGB").save(os.path.join(OUT, name + ".png"))
    h = height
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    nz = np.ones_like(h)
    l = np.sqrt(dx * dx + dy * dy + nz * nz)
    n = np.stack([-dx / l, dy / l, nz / l], axis=-1)  # OpenGL: green is up
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(OUT, name + "_n.png"))


yy, xx = np.mgrid[0:S, 0:S]

# ashlar: 2 x 4 panels per tile, 3 px joints, a slightly different tone per panel
pw, ph = S // 2, S // 4
tone = rng.uniform(0.9, 1.0, (4, 2))
alb = tone[yy // ph, xx // pw] - noise(6) * 0.08 - noise(40, 2) * 0.05
joint = ((xx % pw) < 3) | ((yy % ph) < 3)
alb = np.where(joint, 0.55, alb)
hgt = np.where(joint, 0.0, 1.0) - noise(40, 2) * 0.05
save("ashlar", alb, hgt, 1.6)

# granite: dark and speckled, big panels
speck = rng.random((S, S))
alb = 0.5 + noise(10) * 0.2 - (speck > 0.93) * 0.25 + (speck < 0.04) * 0.25
joint = ((xx % (S // 2)) < 2) | ((yy % (S // 2)) < 2)
alb = np.where(joint, 0.25, alb)
hgt = np.where(joint, 0.0, 1.0)
save("granite", alb, hgt, 1.2)

# metal: vertical standing seams every 64 px, faint streaks
seam = (xx % 64)
ridge = np.exp(-((seam - 32) ** 2) / 6.0)
alb = 0.8 + noise(3, 3) * 0.1 - np.abs(np.sin(xx * 0.05)) * 0.02 + ridge * 0.1
hgt = ridge
save("metal", alb, hgt, 3.0)

# glass: panes 2 x 2 per tile with thin dark mullions; reflections as soft vertical bands
mull = ((xx % (S // 2)) < 6) | ((yy % (S // 2)) < 6)
alb = 0.75 + noise(2, 2) * 0.25
alb = np.where(mull, 0.15, alb)
hgt = np.where(mull, 1.0, 0.0)
save("glass", alb, hgt, 1.5)
print("written to", os.path.abspath(OUT))
