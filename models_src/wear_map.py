#!/usr/bin/env python3
"""The wear on the old weapons, one tile that repeats: red = the grain of the metal, green = scratches, blue = where hands and holsters have rubbed.
    python3 models_src/wear_map.py    -> game/models/parts/arm_wear.png"""
import pathlib, cv2, numpy as np
N = 512; rng = np.random.default_rng(4)
fx, fy = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N); fr = np.hypot(fx, fy)
def noise(lo, hi, stretch=1.):
    r = np.hypot(fx, fy * stretch); f = np.exp(-(r / hi) ** 2) * (1 - np.exp(-(r / lo) ** 2)); a = np.fft.ifft2(np.fft.fft2(rng.normal(size=(N, N))) * f).real; return a / a.std()
grain = .5 + .13 * noise(30, 170) + .06 * noise(8, 40); pits = np.clip(noise(20, 70) - 2.1, 0, 1); grain -= pits * .45
s = np.zeros((N, N), np.float32)
for i in range(150):
    x, y = rng.uniform(0, N, 2); a = rng.normal(.12, .42) if i % 5 else rng.uniform(0, np.pi); L = rng.exponential(55) + 8; bend = rng.normal(0, .10); v = rng.uniform(.25, 1) ** 1.5; p = []
    for t in np.linspace(0, 1, 9): p.append((x + np.cos(a + bend * t) * L * t, y + np.sin(a + bend * t) * L * t))
    for ox in (-N, 0, N):
        for oy in (-N, 0, N):
            cv2.polylines(s, [np.round((np.array(p) + (ox, oy)) * 16).astype(np.int32)], False, float(v), 1, cv2.LINE_AA, 4)
rub = .5 + .20 * noise(1.5, 7) + .07 * noise(10, 40)
im = np.clip(np.stack([rub, s, grain], 2), 0, 1); cv2.imwrite(str(pathlib.Path(__file__).resolve().parent.parent / "game/models/parts/arm_wear.png"), (im * 255).astype(np.uint8))
