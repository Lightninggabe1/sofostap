#!/usr/bin/env python3
"""Brumbo: a colossal, sleepy forest giant with teal fur and a cream face and belly. An original creature.
    python3 models_src/brumbo.py   -> game/models/brumbo.glb and models_src/out/brumbo_preview.png
Axes are Godot's: +y up, -z is his front. He is about 2.8 tall to the tips of his ears, in metres as drawn here.
Shapes come from toykit's distance helpers; colour is set per vertex (fur teal, cream face and belly patch,
ivory fangs and claws, brown foot pads, dark closed-eye lines and mouth)."""
import pathlib, sys
import numpy as np, trimesh
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from toykit import ell, cap, smin, noise3, mesh_of, ROOT
A = np.array

def legs_and_feet(q):
    d = 1e9
    for s in (-1, 1):
        fx = s * 0.52
        d = np.minimum(d, smin(cap(q, (fx, 0.55, 0.05), (fx, 0.14, -0.05), 0.30, 0.25), ell(q, (fx, 0.12, -0.12), (0.34, 0.13, 0.44)), 0.05))
    return d

def body_shape(q):
    body = ell(q, (0, 1.0, 0), (0.98, 0.98, 0.84))
    belly = ell(q, (0, 1.05, -0.22), (0.80, 0.80, 0.66))         # the round stomach, pushed forward
    body = smin(body, belly, 0.20)
    head = ell(q, (0, 2.02, -0.12), (0.78, 0.70, 0.74))
    d = smin(body, head, 0.30)
    d = smin(d, legs_and_feet(q), 0.08)
    for s in (-1, 1):                                              # short stubby arms resting on the stomach
        d = smin(d, cap(q, (s * 0.80, 1.55, -0.15), (s * 0.90, 1.20, -0.50), 0.22, 0.19), 0.10)
        d = smin(d, ell(q, (s * 0.92, 1.08, -0.62), (0.26, 0.20, 0.24)), 0.06)
        d = smin(d, cap(q, (s * 0.42, 2.50, 0.00), (s * 0.55, 2.84, 0.05), 0.20, 0.03), 0.08)   # short pointed ears
    return d

def fur_surface(q):
    return body_shape(q) - 0.008 * noise3(q, 0.06, 4) - 0.004 * noise3(q, 0.02, 5)

def fangs_claws(q):
    d = 1e9
    for s in (-1, 1):                                              # two lower canines pointing up past the lip
        d = np.minimum(d, cap(q, (s * 0.20, 1.70, -0.80), (s * 0.20, 1.92, -0.84), 0.05, 0.01))
        px = s * 0.92
        for i in range(5):                                         # five small claws on each paw
            x = px + (i - 2) * 0.075
            d = np.minimum(d, cap(q, (x, 1.00, -0.84), (x + (i - 2) * 0.01, 0.95, -0.98), 0.025, 0.008))
        fx = s * 0.52
        for j in range(3):                                         # three clawed toes on each foot
            x = fx + (j - 1) * 0.12
            d = np.minimum(d, cap(q, (x, 0.06, -0.56), (x, 0.02, -0.68), 0.03, 0.010))
    return d

def full(q):
    return smin(fur_surface(q), fangs_claws(q), 0.006)

def colour(V):
    n = len(V)
    rng = 0.12 * noise3(V, 0.05, 9)
    teal = np.array([0.13, 0.44, 0.46])[None] * (1 + rng)[:, None]
    rgb = teal.copy()
    # cream face and belly patch: the front of the torso and the round face
    patch = np.clip((-V[:, 2] - 0.35) / 0.12, 0, 1) * (V[:, 1] > 0.75) * (V[:, 1] < 2.35) * (np.abs(V[:, 0]) < 0.75)
    rgb = rgb * (1 - patch[:, None]) + np.array([0.93, 0.87, 0.72])[None] * patch[:, None]
    # brown circular pads on the soles
    for s in (-1, 1):
        c = np.array([s * 0.52, 0.0, -0.05])
        pad = (V[:, 1] < 0.04) * (np.linalg.norm((V - c) / np.array([0.22, 1, 0.30]), axis=1) < 1)
        rgb = rgb * (1 - pad[:, None]) + np.array([0.36, 0.22, 0.12])[None] * pad[:, None]
    # closed squinting eyes and the wide mouth: dark lines on the face
    eyes = np.minimum(cap(V, (-0.42, 2.12, -0.76), (-0.20, 2.10, -0.78), 0.03, 0.03), cap(V, (0.20, 2.10, -0.78), (0.42, 2.12, -0.76), 0.03, 0.03))
    mouth = cap(V, (-0.50, 1.72, -0.80), (0.50, 1.72, -0.80), 0.022, 0.022)
    dark = np.clip(np.maximum((eyes < 0.012) * 1.0, (mouth < 0.012) * 1.0), 0, 1)
    rgb = rgb * (1 - dark[:, None]) + np.array([0.06, 0.05, 0.05])[None] * dark[:, None]
    # ivory fangs and claws
    f = 1e9
    f = np.minimum(f, cap(V, (-0.20, 1.70, -0.80), (-0.20, 1.92, -0.84), 0.05, 0.01))
    f = np.minimum(f, cap(V, (0.20, 1.70, -0.80), (0.20, 1.92, -0.84), 0.05, 0.01))
    for s in (-1, 1):
        for i in range(5):
            x = s * 0.92 + (i - 2) * 0.075
            f = np.minimum(f, cap(V, (x, 1.00, -0.84), (x + (i - 2) * 0.01, 0.95, -0.98), 0.025, 0.008))
        for j in range(3):
            x = s * 0.52 + (j - 1) * 0.12
            f = np.minimum(f, cap(V, (x, 0.06, -0.56), (x, 0.02, -0.68), 0.03, 0.010))
    ivory = (f < 0.012) * 1.0
    rgb = rgb * (1 - ivory[:, None]) + np.array([0.96, 0.95, 0.90])[None] * ivory[:, None]
    return np.clip(rgb, 0, 1)

NAME = "Brumbo"  # his name in the game; change it here and rerun this script

def paint(v, f):
    c = colour(v)
    m = trimesh.Trimesh(v, f, process=True)
    m.visual.vertex_colors = np.concatenate([(c * 255).astype(np.uint8), np.full((len(c), 1), 255, np.uint8)], 1)
    return m

def main():
    # the body is meshed coarser (phone-sized); the small claws, toes and fangs get a finer pass of their own
    bv, bf = mesh_of(fur_surface, (-1.35, -0.05, -1.25), (1.35, 2.95, 1.10), 0.042)
    av, af = mesh_of(fangs_claws, (-1.2, -0.05, -1.05), (1.2, 2.0, -0.5), 0.009)
    body, acc = paint(bv, bf), paint(av, af)
    m = trimesh.util.concatenate([body, acc])
    out = ROOT / "game/models/brumbo.glb"
    trimesh.Scene({NAME: m}).export(out)
    f = m.faces
    v = m.vertices
    print("wrote", out, "faces", len(f), "height", round(v[:, 1].max() - v[:, 1].min(), 2))
    try:
        import matplotlib; matplotlib.use("Agg")
        import matplotlib.pyplot as plt
        from mpl_toolkits.mplot3d.art3d import Poly3DCollection
        keep = np.random.default_rng(1).choice(len(m.faces), min(len(m.faces), 30000), replace=False)
        sub = m.submesh([keep], append=True, repair=False)
        fc = np.array([sub.visual.vertex_colors[ff][:, :3].mean(0) for ff in sub.faces]) / 255
        fig = plt.figure(figsize=(6, 8), dpi=110)
        for k, (el, az) in enumerate([(12, -62), (8, 25)]):
            ax = fig.add_subplot(2, 1, k + 1, projection="3d")
            p = sub.vertices
            ax.add_collection3d(Poly3DCollection(p[sub.faces], facecolors=fc, linewidths=0))
            ax.set_xlim(-1.4, 1.4); ax.set_ylim(-1.4, 1.4); ax.set_zlim(0, 3)
            ax.view_init(elev=el, azim=az); ax.set_box_aspect((2.8, 2.8, 3.0))
            ax.set_xlabel("x"); ax.set_ylabel("z"); ax.set_zlabel("y")
        pv = ROOT / "models_src/out"; pv.mkdir(exist_ok=True)
        fig.savefig(pv / "brumbo_preview.png"); print("preview", pv / "brumbo_preview.png")
    except Exception as e:
        print("no preview:", e)

if __name__ == "__main__":
    main()
