"""Real surface materials from CC0 texture sets (Poly Haven, ambientCG).

For each set, writes two textures into game/assets/mat/1k/ and game/assets/mat/512/:
  <kind>_a.jpg  colour detail in linear light, divided by the set's average colour and
                halved, so 0.5 means "the tint exactly". The game multiplies it by each room's
                own colour, so the palette stays and only the grain, veins and grout come in.
  <kind>_n.jpg  R,G = the OpenGL normal's x,y; B = roughness divided by its average, halved.
The 1k folder is for desktop; the web and phone builds use 512 (see export_presets.cfg).

Run: python3 -I tools/make_pbr.py <downloads folder>   (asset_downloads/textures)
"""
import os
import sys

import numpy as np
from PIL import Image

SETS = {
    # palace surfaces (Perf.surface / chapter5 _arch kinds)
    "marble": "marble_01",
    "parquet": "herringbone_parquet",
    "planks": "wood_floor_worn",
    "tiles": "floor_tiles_02",
    "concrete": "concrete_floor",
    "plaster": "painted_plaster_wall",
    "panels": "wooden_panels",
    "ashlar": "large_sandstone_blocks",
    "rock": "rustic_stone_wall",
    "cobble": "cobblestone_floor_01",
    "sand": "gravel_floor",
    "dirt": "gravel",
    "grass": "leafy_grass",
    "rooftiles": "clay_roof_tiles",
    "bricks": "castle_brick_02_white",
    "carpet": "velour_velvet",
    # toy fabrics (toy.gd)
    "fleece": "polar_fleece",
    "knit": "knitted_fleece",
    "felt": "Fabric034",
    "fur": "Fabric084",
}

FABRICS = ("fleece", "knit", "felt", "fur")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "mat")


def find(folder, names):
    for f in sorted(os.listdir(folder)):
        low = f.lower()
        if any(n in low for n in names) and low.endswith((".jpg", ".png")):
            return os.path.join(folder, f)
    raise FileNotFoundError(folder + " " + str(names))


def to_lin(a):
    return np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)


def main(src):
    for kind, sid in SETS.items():
        d = os.path.join(src, sid)
        col = np.asarray(Image.open(find(d, ["diffuse", "_color"])).convert("RGB"), dtype=np.float64) / 255.0
        nor = np.asarray(Image.open(find(d, ["nor_gl", "normalgl"])).convert("RGB"), dtype=np.float64) / 255.0
        rou = np.asarray(Image.open(find(d, ["rough"])).convert("L"), dtype=np.float64) / 255.0
        lin = to_lin(col)
        a = np.clip(lin / np.maximum(lin.reshape(-1, 3).mean(0), 1e-3) * 0.5, 0.0, 1.0)
        r = np.clip(rou / max(rou.mean(), 1e-3) * 0.5, 0.0, 1.0)
        n = np.dstack([nor[..., 0], nor[..., 1], r])
        for res, folder in ((1024, "1k"), (512, "512")):
            os.makedirs(os.path.join(OUT, folder), exist_ok=True)
            for arr, suffix in ((a, "a"), (n, "n")):
                im = Image.fromarray((arr * 255.0 + 0.5).astype(np.uint8), "RGB")
                if im.size != (res, res):
                    im = im.resize((res, res), Image.LANCZOS)
                im.save(os.path.join(OUT, folder, "%s_%s.jpg" % (kind, suffix)), quality=93, subsampling=0)
        if kind in FABRICS:
            # toys: a bright grey weave to multiply over each toy's own colour (StandardMaterial detail)
            lum = col @ np.array([0.299, 0.587, 0.114])
            t = np.clip(0.86 + (lum / max(lum.mean(), 1e-3) - 1.0) * 0.4, 0.0, 1.0)
            for res, folder in ((1024, "1k"), (512, "512")):
                im = Image.fromarray((t * 255.0 + 0.5).astype(np.uint8), "L").convert("RGB")
                im.resize((res, res), Image.LANCZOS).save(os.path.join(OUT, folder, "%s_t.jpg" % kind), quality=93)
        print(kind, sid, "avg colour", np.round(col.reshape(-1, 3).mean(0), 2), "avg rough", round(rou.mean(), 2))


if __name__ == "__main__":
    main(sys.argv[1])
