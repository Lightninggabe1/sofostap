#!/usr/bin/env python3
"""Snorlax's new body: Brumbo's shape (models_src/brumbo.py) in three pieces, so the arms can swing.
    python3 models_src/snorlax.py   -> game/models/parts/snorlax_toy.glb
The name stays SNORLAX everywhere in the game; this only changes how he looks.
Nodes: "body" (everything but the arms), "arm_l" and "arm_r" (each arm's own shape, origin at its shoulder).
Axes are Godot's: +y up, -z his front. Model units as in brumbo.py; the game scales them by 0.316."""
import pathlib, sys
import numpy as np, trimesh
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from toykit import ell, cap, smin, noise3, mesh_of, tube, ROOT
from brumbo import legs_and_feet, colour
A = np.array

SHOULDER = {-1: A([-0.80, 1.55, -0.15]), 1: A([0.80, 1.55, -0.15])}
TEAL = A([0.13, 0.44, 0.46])
IVORY = A([0.96, 0.95, 0.90])
DARK = A([0.06, 0.05, 0.05])
LIFT = 0.042  # the feet sit at -0.042; the game lifts him by this (in model units)


def body_noarm(q):
    """Brumbo's body_shape without the two arm lines."""
    body = ell(q, (0, 1.0, 0), (0.98, 0.98, 0.84))
    belly = ell(q, (0, 1.05, -0.22), (0.80, 0.80, 0.66))
    body = smin(body, belly, 0.20)
    head = ell(q, (0, 2.02, -0.12), (0.78, 0.70, 0.74))
    d = smin(body, head, 0.30)
    d = smin(d, legs_and_feet(q), 0.08)
    for s in (-1, 1):
        d = smin(d, cap(q, (s * 0.42, 2.50, 0.00), (s * 0.55, 2.84, 0.05), 0.20, 0.03), 0.08)   # short pointed ears
    return d


def fur(d, q):
    return d - 0.008 * noise3(q, 0.06, 4) - 0.004 * noise3(q, 0.02, 5)


def body_fur(q):
    return fur(body_noarm(q), q)


def arm_fur(q, s):
    """The arm's cap and hand, smoothed together, with Brumbo's fur noise."""
    d = smin(cap(q, (s * 0.80, 1.55, -0.15), (s * 0.90, 1.20, -0.50), 0.22, 0.19),
             ell(q, (s * 0.92, 1.08, -0.62), (0.26, 0.20, 0.24)), 0.06)
    return fur(d, q)


def body_claws(q):
    """The two fangs and the toe claws (the non-arm half of brumbo's fangs_claws)."""
    d = 1e9
    for s in (-1, 1):
        d = np.minimum(d, cap(q, (s * 0.20, 1.70, -0.80), (s * 0.20, 1.92, -0.84), 0.05, 0.01))
        fx = s * 0.52
        for j in range(3):
            x = fx + (j - 1) * 0.12
            d = np.minimum(d, cap(q, (x, 0.06, -0.56), (x, 0.02, -0.68), 0.03, 0.010))
    return d


def arm_claws(q, s):
    """The five claws on one paw (the arm half of brumbo's fangs_claws)."""
    d = 1e9
    px = s * 0.92
    for i in range(5):
        x = px + (i - 2) * 0.075
        d = np.minimum(d, cap(q, (x, 1.00, -0.84), (x + (i - 2) * 0.01, 0.95, -0.98), 0.025, 0.008))
    return d


def dark_line_tubes(surface_z):
    """Eyes and mouth as thin dark tubes that follow the face. surface_z(x, y) gives the face's z there;
    the tube's centre line sits 0.01 in front of it (toward -z)."""
    parts = []
    for s in (-1, 1):
        xs = np.linspace(0.20, 0.42, 24)
        ys = 2.10 + 0.02 * (xs - 0.20) / 0.22                     # the same slant as colour() uses
        pts = np.stack([s * xs, ys, [surface_z(s * x, y) - 0.01 for x, y in zip(xs, ys)]], 1)
        parts.append(tube(pts, 0.025, n=6))
    xs = np.linspace(-0.50, 0.50, 40)
    pts = np.stack([xs, np.full_like(xs, 1.72), [surface_z(x, 1.72) - 0.01 for x in xs]], 1)
    parts.append(tube(pts, 0.018, n=6))
    return parts


def surface_z(x, y):
    """March the body's surface from in front (z = -1.5) towards +z and return where it is crossed."""
    zs = np.arange(-1.5, 0.6, 0.001)
    P = np.stack([np.full_like(zs, x), np.full_like(zs, y), zs], 1)
    d = body_fur(P)
    i = int(np.argmax(d < 0))
    t = d[i - 1] / (d[i - 1] - d[i] + 1e-12)
    return float(zs[i - 1] + t * 0.001)


def teal_fur(V):
    """Brumbo's fur colour, without the cream face patch (the arms are teal all over)."""
    rng = 0.12 * noise3(V, 0.05, 9)
    return TEAL[None] * (1 + rng)[:, None]


def body_colour(V):
    """Brumbo's colour(): fur, cream face and belly patch, brown soles, ivory fangs and toe claws.
    The eye and mouth lines are left out here, they are their own tubes."""
    rgb = teal_fur(V)
    patch = np.clip((-V[:, 2] - 0.35) / 0.12, 0, 1) * (V[:, 1] > 0.75) * (V[:, 1] < 2.35) * (np.abs(V[:, 0]) < 0.75)
    rgb = rgb * (1 - patch[:, None]) + A([0.93, 0.87, 0.72])[None] * patch[:, None]
    for s in (-1, 1):
        c = A([s * 0.52, 0.0, -0.05])
        pad = (V[:, 1] < 0.04) * (np.linalg.norm((V - c) / A([0.22, 1, 0.30]), axis=1) < 1)
        rgb = rgb * (1 - pad[:, None]) + A([0.36, 0.22, 0.12])[None] * pad[:, None]
    f = body_claws(V)
    ivory = (f < 0.012) * 1.0
    rgb = rgb * (1 - ivory[:, None]) + IVORY[None] * ivory[:, None]
    return np.clip(rgb, 0, 1)


def paint(v, f, c):
    m = trimesh.Trimesh(v, f, process=False)
    m.visual.vertex_colors = np.concatenate([(np.clip(c, 0, 1) * 255).astype(np.uint8), np.full((len(c), 1), 255, np.uint8)], 1)
    return m


def main():
    # body: fur on a coarser grid, the small fangs and toe claws on a finer one
    bv, bf = mesh_of(body_fur, (-1.35, -0.05, -1.25), (1.35, 2.95, 1.10), 0.05)
    body_fur_m = paint(bv, bf, body_colour(bv))
    cv, cf = mesh_of(body_claws, (-0.72, -0.07, -0.95), (0.72, 2.00, -0.45), 0.014)
    claws_m = paint(cv, cf, np.tile(IVORY, (len(cv), 1)))
    # the eyes and the mouth: thin dark tubes on the face
    tubes = dark_line_tubes(surface_z)
    line_m = [paint(v, f, np.tile(DARK, (len(v), 1))) for v, f in tubes]
    body = trimesh.util.concatenate([body_fur_m, claws_m] + line_m)

    arms = {}
    for s, name in ((-1, "arm_l"), (1, "arm_r")):
        xc = s * 0.86
        av, af = mesh_of(lambda q, s=s: arm_fur(q, s), (xc - 0.5, 0.70, -1.05), (xc + 0.5, 1.95, 0.25), 0.05)
        fur_m = paint(av, af, teal_fur(av))
        kv, kf = mesh_of(lambda q, s=s: arm_claws(q, s), (s * 0.92 - 0.20, 0.85, -1.05), (s * 0.92 + 0.20, 1.15, -0.70), 0.014)
        claw_m = paint(kv, kf, np.tile(IVORY, (len(kv), 1)))
        arm = trimesh.util.concatenate([fur_m, claw_m])
        arm.vertices = arm.vertices - SHOULDER[s]            # origin at the shoulder
        arms[name] = arm

    scene = trimesh.Scene()
    scene.add_geometry(body, node_name="body", geom_name="body")
    scene.add_geometry(arms["arm_l"], node_name="arm_l", geom_name="arm_l")
    scene.add_geometry(arms["arm_r"], node_name="arm_r", geom_name="arm_r")
    out = ROOT / "game/models/parts/snorlax_toy.glb"
    out.parent.mkdir(parents=True, exist_ok=True)
    from trimesh.exchange.gltf import export_glb
    out.write_bytes(export_glb(scene, include_normals=True))

    total = 0
    for name, m in [("body", body), ("arm_l", arms["arm_l"]), ("arm_r", arms["arm_r"])]:
        total += len(m.faces)
        print("%-6s %6d triangles, %6d vertices" % (name, len(m.faces), len(m.vertices)))
    print("total triangles:", total, "(limit 30000)")
    print("wrote", out)
    print("body height (model units):", round(body.vertices[:, 1].min(), 3), "to", round(body.vertices[:, 1].max(), 3))


if __name__ == "__main__":
    main()
