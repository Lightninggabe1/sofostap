"""Generates every SOFOSTAP sound effect and music loop from code (no samples, no downloads).

Run:  python3 game/tools/make_sounds.py    -> writes game/audio/*.wav
Everything is synthesised: filtered noise, sine/saw voices, envelopes, simple reverb.
Soft toys should sound soft: hits are padded thumps, not gore.
"""
import os
import wave

import numpy as np
from scipy.signal import butter, lfilter

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")
rng = np.random.default_rng(7)


# ---------- building blocks ----------

def t(secs):
    return np.arange(int(SR * secs)) / SR


def noise(secs):
    return rng.uniform(-1, 1, int(SR * secs))


def env(secs, attack=0.005, decay=None, curve=4.0):
    """Fast attack, exponential-ish decay over the whole length."""
    n = int(SR * secs)
    a = max(1, int(SR * attack))
    e = np.ones(n)
    e[:a] = np.linspace(0, 1, a)
    d = np.linspace(0, 1, n - a)
    e[a:] = (1 - d) ** curve
    return e


def lp(x, hz, order=2):
    b, a = butter(order, min(hz, SR * 0.45) / (SR / 2), "low")
    return lfilter(b, a, x)


def hp(x, hz, order=2):
    b, a = butter(order, hz / (SR / 2), "high")
    return lfilter(b, a, x)


def bp(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR / 2), min(hi, SR * 0.45) / (SR / 2)], "band")
    return lfilter(b, a, x)


def sweep_lp(x, f0, f1):
    """Low-pass whose cutoff glides f0 -> f1 (blockwise), for whooshes and risers."""
    out = np.zeros_like(x)
    blocks = 64
    size = len(x) // blocks + 1
    zi = None
    for i in range(blocks):
        seg = x[i * size:(i + 1) * size]
        if len(seg) == 0:
            break
        f = f0 + (f1 - f0) * (i / blocks)
        b, a = butter(2, max(40, min(f, SR * 0.45)) / (SR / 2), "low")
        if zi is None:
            zi = np.zeros(max(len(a), len(b)) - 1)
        y, zi = lfilter(b, a, seg, zi=zi)
        out[i * size:i * size + len(seg)] = y
    return out


def sine(freq, secs, phase=0.0):
    f = np.broadcast_to(freq, int(SR * secs)) if np.ndim(freq) else np.full(int(SR * secs), freq)
    return np.sin(2 * np.pi * np.cumsum(f) / SR + phase)


def saw(freq, secs):
    f = np.full(int(SR * secs), freq) if not np.ndim(freq) else freq
    ph = np.cumsum(f) / SR
    return 2 * (ph % 1.0) - 1


def tri(freq, secs):
    return 2 * np.abs(saw(freq, secs)) - 1


def glide(f0, f1, secs, curve=1.0):
    return f0 + (f1 - f0) * np.linspace(0, 1, int(SR * secs)) ** curve


def pad(x, secs):
    n = int(SR * secs)
    return np.concatenate([x, np.zeros(max(0, n - len(x)))])[:n] if n > len(x) else x


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def at(x, secs, total):
    out = np.zeros(int(SR * total))
    s = int(SR * secs)
    seg = x[:max(0, len(out) - s)]
    out[s:s + len(seg)] += seg
    return out


def reverb(x, amount=0.25, room=0.06):
    """Cheap feedback-comb room so things don't sound bone-dry."""
    out = np.concatenate([x, np.zeros(int(SR * 0.6))])
    wet = np.zeros_like(out)
    for delay, fb in ((room, 0.5), (room * 1.37, 0.45), (room * 1.83, 0.4)):
        d = int(SR * delay)
        buf = out.copy()
        for i in range(d, len(buf), d):
            buf[i:i + d] += buf[i - d:i][:len(buf[i:i + d])] * fb
        wet += lp(buf - out, 3000)
    return out + wet * amount / 3


def norm(x, peak=0.9):
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak


def fade_out(x, secs=0.02):
    n = min(len(x), int(SR * secs))
    x = x.copy()
    x[-n:] *= np.linspace(1, 0, n)
    return x


def save(name, x, peak=0.9, loop=False):
    x = norm(x, peak)
    if not loop:
        x = fade_out(x)
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


# ---------- combat ----------

def whoosh(secs, f0, f1, body=0.0):
    n = noise(secs)
    e = np.sin(np.linspace(0, np.pi, len(n))) ** 2
    x = bp(sweep_lp(n, f0, f1), 200, 6000) * e
    if body:
        x += sine(glide(180, 90, secs), secs) * e * body
    return x


def thump(secs=0.18, f0=150, f1=55, soft=1.0):
    """Stuffing thump: a pitched-down sine body plus a puff of dull noise."""
    b = sine(glide(f0, f1, secs, 0.5), secs) * env(secs, 0.002, curve=3)
    p = lp(noise(secs), 900 * soft) * env(secs, 0.001, curve=6) * 0.8
    return b + p


def crunch(secs=0.12, hz=2500):
    return bp(noise(secs), 600, hz) * env(secs, 0.001, curve=2) * (rng.uniform(0.3, 1, int(SR * secs)) > 0.6)


def bell(freq, secs, bright=1.0):
    x = np.zeros(int(SR * secs))
    for k, amp, dec in ((1, 1.0, 3), (2.76, 0.5 * bright, 5), (5.4, 0.25 * bright, 7), (8.9, 0.12 * bright, 9)):
        x += sine(freq * k, secs) * amp * env(secs, 0.002, curve=dec)
    return x


def explosion(secs=1.2, low=1.0):
    n = noise(secs)
    body = sweep_lp(n, 2500, 120) * env(secs, 0.003, curve=2.2)
    boom = sine(glide(90, 35, secs, 0.4), secs) * env(secs, 0.004, curve=3) * low
    crack = hp(noise(0.05), 1500) * env(0.05, 0.001, curve=2)
    return reverb(mix(body * 1.2, boom * 1.4, crack * 0.8), 0.35, 0.08)


def make_combat():
    save("swing", whoosh(0.2, 700, 4500), 0.55)
    save("swing_heavy", whoosh(0.34, 400, 2800, body=0.6), 0.7)
    save("dodge", whoosh(0.28, 3000, 900), 0.5)
    save("hit", mix(thump(0.16, 170, 70), crunch(0.04, 1800) * 0.25), 0.8)
    save("hit_heavy", reverb(mix(thump(0.3, 140, 40, 0.8) * 1.3, crunch(0.1, 2600) * 0.5), 0.2), 0.95)
    # toy gets hurt: a squeaky-toy squeak, which is what a soft toy would say
    sq = sine(glide(900, 1400, 0.09) + 30 * sine(28, 0.09), 0.09) * env(0.09, 0.01, curve=1.5)
    sq2 = sine(glide(1300, 800, 0.11), 0.11) * env(0.11, 0.005, curve=2)
    save("hurt", mix(np.concatenate([sq, sq2]), lp(noise(0.2), 600) * env(0.2, 0.001, curve=6) * 0.3), 0.6)
    save("block", mix(thump(0.12, 300, 200, 0.5), bp(noise(0.06), 800, 2000) * env(0.06, 0.001, curve=3) * 0.5), 0.7)
    # parry: bright clash of blades
    cl = mix(*(sine(f, 0.6) * env(0.6, 0.001, curve=5) * a for f, a in ((1870, 1), (2630, 0.7), (3410, 0.5), (4980, 0.3))))
    save("parry", reverb(mix(cl, hp(noise(0.03), 2000) * env(0.03, 0.001) * 1.5), 0.3), 0.75)
    # perfect dodge: a big slow whoom, then a shimmering chime
    whoom = sweep_lp(noise(0.9), 2000, 200) * env(0.9, 0.05, curve=2) * 0.6
    save("perfect", reverb(mix(whoom, at(bell(1318, 1.0) + bell(1976, 1.0) * 0.5, 0.05, 1.1)), 0.4, 0.1), 0.7)
    # ultimate ready: a rising three-note chime
    ready = mix(*(at(bell(f, 0.9, 0.7), i * 0.09, 1.2) for i, f in enumerate((784, 1047, 1568))))
    save("ult_ready", reverb(ready, 0.4, 0.09), 0.6)
    # ultimate: riser into a huge boom
    riser = sweep_lp(noise(0.5), 300, 6000) * np.linspace(0, 1, int(SR * 0.5)) ** 2
    save("ult", np.concatenate([riser * 0.6, explosion(1.6)]), 0.95)
    # knocked out: sad descending boing
    boing = sine(glide(520, 140, 0.7, 0.7) * (1 + 0.04 * sine(14, 0.7)), 0.7) * env(0.7, 0.01, curve=1.5)
    save("ko", reverb(boing, 0.2), 0.6)
    save("revive", reverb(mix(*(at(bell(f, 0.7, 0.4), i * 0.07, 1.0) for i, f in enumerate((523, 659, 784, 1047)))), 0.4), 0.55)
    # enemy defeated: poof of stuffing
    poof = lp(noise(0.4), 1600) * env(0.4, 0.01, curve=3)
    save("poof", mix(poof, sine(glide(400, 900, 0.15), 0.15) * env(0.15, 0.005, curve=2) * 0.3), 0.6)
    # enemy shot / toy bullet
    save("shoot", mix(hp(noise(0.12), 900) * env(0.12, 0.001, curve=5), sine(glide(300, 80, 0.1), 0.1) * env(0.1, 0.001, curve=3)), 0.7)
    save("throw", whoosh(0.25, 1200, 3500), 0.5)
    save("freeze", reverb(mix(crunch(0.25, 7000) * 0.7, bell(2400, 0.6, 1.5) * 0.4), 0.3), 0.65)
    save("alarm", mix(*(at(sine(f, 0.18) * env(0.18, 0.01, curve=0.5), i * 0.2, 0.8) for i, f in enumerate((880, 660, 880, 660)))), 0.45)


# ---------- elements (one signature sound each) ----------

def make_elements():
    # karate: sharp cloth snap + slap
    snap = hp(noise(0.08), 1500) * env(0.08, 0.0005, curve=8)
    save("el_karate", mix(snap * 1.2, thump(0.12, 260, 120) * 0.7), 0.8)
    # dark: low growl and crackling shards
    growl = lp(saw(glide(70, 45, 0.7) * (1 + 0.05 * sine(9, 0.7)), 0.7), 500) * env(0.7, 0.02, curve=1.5)
    crackle = hp(noise(0.7), 2500) * (rng.uniform(0, 1, int(SR * 0.7)) > 0.97) * env(0.7, 0.01, curve=1)
    save("el_dark", reverb(mix(growl, crackle * 2.5), 0.4, 0.1), 0.8)
    save("el_fire", explosion(1.0), 0.95)
    # ice: crack and a glassy shimmer
    save("el_ice", reverb(mix(crunch(0.15, 7500) * 1.2, at(bell(2200, 0.7, 1.4) * 0.5, 0.03, 0.8), at(bell(3100, 0.6) * 0.3, 0.07, 0.8)), 0.35), 0.75)
    # stink: a comic low brassy raspberry
    f = glide(110, 75, 0.55) * (1 + 0.08 * np.sign(sine(32, 0.55)))
    rasp = lp(saw(f, 0.55), 900) * env(0.55, 0.02, curve=1.2)
    save("el_stink", mix(rasp, lp(noise(0.55), 400) * env(0.55, 0.05, curve=1) * 0.3), 0.7)
    # carrot: a juicy crunch
    save("el_carrot", mix(crunch(0.14, 4000) * 1.5, at(crunch(0.1, 3000), 0.05, 0.2), thump(0.1, 220, 150) * 0.4), 0.8)
    # dust: a heavy earthy thud
    save("el_dust", reverb(mix(thump(0.35, 110, 40, 0.6) * 1.4, lp(noise(0.5), 700) * env(0.5, 0.01, curve=2) * 0.8), 0.25), 0.9)
    # gun: crack with a short tail
    save("el_gun", reverb(mix(hp(noise(0.06), 1200) * env(0.06, 0.0005, curve=3) * 1.5, sine(glide(180, 60, 0.15), 0.15) * env(0.15, 0.001, curve=3)), 0.3, 0.12), 0.85)
    # magic: sparkling arpeggio
    notes = (1568, 1976, 2349, 3136)
    save("el_magic", reverb(mix(*(at(bell(f, 0.5, 0.5) * 0.6, i * 0.04, 0.8) for i, f in enumerate(notes))), 0.45, 0.07), 0.6)
    # powder: electric fizz
    fizz = bp(noise(0.4), 2000, 6000) * (0.5 + 0.5 * np.sign(sine(60, 0.4))) * env(0.4, 0.01, curve=1.5)
    save("el_powder", mix(fizz, sine(glide(600, 1200, 0.4), 0.4) * env(0.4, 0.01, curve=2) * 0.3), 0.65)


# ---------- UI ----------

def make_ui():
    def blip(f, secs=0.06, vol=1.0):
        return tri(f, secs) * env(secs, 0.002, curve=3) * vol
    save("ui_tap", mix(blip(1200, 0.04), hp(noise(0.01), 3000) * 0.3), 0.4)
    save("ui_select", mix(blip(880, 0.07), at(blip(1320, 0.08), 0.05, 0.14)), 0.4)
    save("ui_order", mix(blip(660, 0.08), at(blip(990, 0.12), 0.07, 0.2)), 0.45)
    save("ui_attack", mix(blip(440, 0.08), at(blip(330, 0.14), 0.07, 0.22), at(hp(noise(0.05), 2000) * env(0.05) * 0.4, 0.07, 0.22)), 0.5)
    save("ui_back", mix(blip(990, 0.06), at(blip(660, 0.08), 0.05, 0.14)), 0.4)
    save("ui_open", mix(whoosh(0.18, 1500, 4000) * 0.6, blip(1100, 0.05) * 0.5), 0.4)


# ---------- the big battle ----------

def make_battle():
    # a volley: thirty muskets firing raggedly over half a second
    total = 1.6
    v = np.zeros(int(SR * total))
    for _ in range(26):
        s = rng.uniform(0, 0.45)
        shot = mix(hp(noise(0.05), 700) * env(0.05, 0.0005, curve=3), lp(noise(0.4), 500) * env(0.4, 0.002, curve=3) * 0.6)
        v += at(shot * rng.uniform(0.4, 1.0), s, total)
    save("volley", reverb(v, 0.3, 0.12), 0.85)
    save("cannon", explosion(1.8, low=1.6), 0.95)
    # melee scrum: clatter of many hits
    total = 1.2
    m = np.zeros(int(SR * total))
    for _ in range(14):
        s = rng.uniform(0, 1.0)
        hit = mix(thump(0.1, rng.uniform(140, 260), 80) * 0.7, bp(noise(0.05), 1200, 4000) * env(0.05, 0.001, curve=4) * 0.6)
        m += at(hit * rng.uniform(0.3, 1), s, total)
    save("melee", m, 0.7)
    # gallop: cavalry hooves
    total = 1.0
    g = np.zeros(int(SR * total))
    for beat in np.arange(0, 1.0, 0.25):
        for off in (0, 0.07, 0.13):
            g += at(thump(0.07, 180, 90, 0.5) * rng.uniform(0.6, 1), beat + off + rng.uniform(0, 0.02), total)
    save("gallop", g, 0.6, loop=True)
    # horns
    def horn(notes, step=0.28, hold=0.6):
        total = step * len(notes) + hold + 0.3
        x = np.zeros(int(SR * total))
        for i, f in enumerate(notes):
            d = hold if i == len(notes) - 1 else step
            vib = 1 + 0.006 * sine(5.5, d)
            tone = lp(saw(f * vib, d) + saw(f * 1.005 * vib, d) * 0.6, 1800) * env(d, 0.04, curve=0.8)
            x += at(tone, i * step, total)
        return reverb(x, 0.45, 0.1)
    save("horn_charge", horn([392, 523, 659, 784], 0.16, 0.7), 0.7)
    save("horn_rout", horn([392, 330, 262], 0.35, 0.9), 0.65)
    save("victory", horn([523, 523, 523, 659, 784, 659, 784, 1047], 0.15, 1.2), 0.75)
    save("defeat", horn([392, 370, 349, 262], 0.45, 1.3), 0.65)


# ---------- ambience and music ----------

def make_loops():
    secs = 12.0
    # beach waves: slow swells of filtered noise
    n = noise(secs)
    swell = 0.35 + 0.65 * (0.5 + 0.5 * np.sin(2 * np.pi * t(secs) / 6.0 - 1.5)) ** 2
    waves = lp(n, 900) * swell + hp(lp(n, 5000), 2500) * swell ** 3 * 0.25
    save("amb_shore", crossfade_loop(waves), 0.35, loop=True)
    # open field: wind
    gust = 0.5 + 0.5 * np.sin(2 * np.pi * t(secs) / 4.0) * np.sin(2 * np.pi * t(secs) / 12.0)
    wind = bp(n, 250, 900) * (0.4 + 0.6 * gust)
    save("amb_field", crossfade_loop(wind), 0.3, loop=True)
    save("music_fight", fight_music(), 0.75, loop=True)
    save("music_battle", battle_music(), 0.7, loop=True)


def crossfade_loop(x, fade=1.0):
    n = int(SR * fade)
    body = x[:-n].copy()
    ramp = np.linspace(0, 1, n)
    body[:n] = body[:n] * ramp + x[-n:] * (1 - ramp)
    return body


def drum_kick(secs=0.35):
    return sine(glide(120, 42, secs, 0.3), secs) * env(secs, 0.002, curve=3)


def drum_taiko(secs=0.6):
    return reverb(mix(sine(glide(90, 60, secs, 0.5), secs) * env(secs, 0.003, curve=2.5) * 1.2,
                      lp(noise(secs), 500) * env(secs, 0.002, curve=6) * 0.6), 0.3, 0.09)[:int(SR * secs)]


def drum_snare(secs=0.18):
    return mix(bp(noise(secs), 1500, 7000) * env(secs, 0.001, curve=4), sine(200, secs) * env(secs, 0.001, curve=8) * 0.5)


def drum_hat(secs=0.05):
    return hp(noise(secs), 7000) * env(secs, 0.001, curve=5)


def pluck(freq, secs=0.35):
    """Karplus-Strong style plucked string, warm and toy-like."""
    n = int(SR * secs)
    period = int(SR / freq)
    buf = rng.uniform(-1, 1, period)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % period]
        buf[i % period] = 0.5 * (buf[i % period] + buf[(i + 1) % period]) * 0.996
    return out * env(secs, 0.001, curve=1.5)


NOTE = {"A2": 110.0, "C3": 130.8, "D3": 146.8, "E3": 164.8, "F3": 174.6, "G3": 196.0, "A3": 220.0,
        "C4": 261.6, "D4": 293.7, "E4": 329.6, "F4": 349.2, "G4": 392.0, "A4": 440.0, "C5": 523.3, "D5": 587.3, "E5": 659.3}


def fight_music():
    """Driving 132 bpm loop in A minor: taiko + kick, bass ostinato, plucked hook."""
    bpm = 132
    beat = 60 / bpm
    bars = 8
    total = bars * 4 * beat
    x = np.zeros(int(SR * total))
    kick, taiko, snare, hat = drum_kick(), drum_taiko(), drum_snare(), drum_hat()
    bass_roots = ["A2", "A2", "F3", "G3", "A2", "A2", "F3", "E3"]
    hook = ["A4", "C5", "E5", "D5", "C5", "A4", "G4", "A4"]
    for bar in range(bars):
        b0 = bar * 4 * beat
        for q in range(4):
            tq = b0 + q * beat
            x += at(kick * 0.8, tq, total) if q in (0, 2) else 0
            x += at(snare * 0.35, tq, total) if q in (1, 3) else 0
            for e in range(2):
                x += at(hat * 0.15, tq + e * beat / 2, total)
        x += at(taiko * 0.9, b0, total)
        if bar % 2 == 1:
            x += at(taiko * 0.6, b0 + 3.5 * beat, total)
        root = NOTE[bass_roots[bar]]
        for e in range(8):
            f = root * (2 if e in (3, 6) else 1)
            note = lp(saw(f, beat / 2 * 0.9), 600) * env(beat / 2 * 0.9, 0.005, curve=1.2)
            x += at(note * 0.5, b0 + e * beat / 2, total)
        if bar >= 4 or bar in (1, 3):
            for e in range(8):
                if (e + bar) % 3 == 0 or e in (0, 4):
                    x += at(pluck(NOTE[hook[(e + bar) % len(hook)]], beat) * 0.35, b0 + e * beat / 2, total)
    return reverb(x, 0.15, 0.07)[:int(SR * total)]


def battle_music():
    """Martial march at 100 bpm: snare rolls, low drums, a horn line in D minor."""
    bpm = 100
    beat = 60 / bpm
    bars = 8
    total = bars * 4 * beat
    x = np.zeros(int(SR * total))
    snare, taiko = drum_snare(0.12), drum_taiko(0.7)
    melody = [("D4", 2), ("F4", 1), ("A4", 1), ("G4", 2), ("F4", 1), ("E4", 1),
              ("D4", 2), ("A3", 2), ("D4", 2), ("F4", 1), ("G4", 1), ("A4", 3), ("D5", 1),
              ("C5", 2), ("A4", 2), ("G4", 2), ("F4", 1), ("E4", 1), ("D4", 4)]
    for bar in range(bars):
        b0 = bar * 4 * beat
        x += at(taiko, b0, total)
        x += at(taiko * 0.6, b0 + 2 * beat, total)
        for s in range(8):
            v = 0.35 if s % 2 == 0 else 0.18
            x += at(snare * v, b0 + s * beat / 2, total)
        if bar % 2 == 1:
            for s in range(4):
                x += at(snare * 0.15, b0 + 3 * beat + s * beat / 4, total)
        # low drone on the root
        drone = lp(saw(NOTE["D3"] / 2, 4 * beat) + saw(NOTE["A2"], 4 * beat) * 0.5, 300) * 0.25
        x += at(drone * np.sin(np.linspace(0, np.pi, len(drone))) ** 0.5, b0, total)
    tpos = 0.0
    for name, beats in melody:
        d = beats * beat
        f = NOTE[name]
        vib = 1 + 0.005 * sine(5, d)
        tone = lp(saw(f * vib, d) + saw(f * 1.004 * vib, d) * 0.6, 1600) * env(d, 0.05, curve=0.7)
        x += at(tone * 0.3, tpos, total)
        tpos += d
    return reverb(x, 0.3, 0.1)[:int(SR * total)]


def make_storm():
    """Chapter 6: thunder, Wilden war drums, fire crackle and the storm-wind bed."""
    # thunder: a sharp crack, then a long low roll
    secs = 4.5
    crack = hp(noise(secs), 1800) * env(secs, 0.002, curve=40) * 0.6
    roll = lp(noise(secs), 160) * (env(secs, 0.25, curve=2.2) * (0.6 + 0.4 * np.sin(2 * np.pi * t(secs) * 1.3) ** 2))
    save("thunder", reverb(mix(crack, roll * 1.4), 0.35, 0.12)[:int(SR * secs)], 0.95)
    # a Wilden war drum: a big hollow log drum
    d = 0.9
    drum = mix(sine(glide(70, 48, d, 0.4), d) * env(d, 0.004, curve=2.2) * 1.3,
               bp(noise(d), 120, 700) * env(d, 0.002, curve=7) * 0.5)
    save("war_drum", reverb(drum, 0.3, 0.1)[:int(SR * d)], 0.9)
    # fire: crackling pops over a soft roar (loops)
    secs = 6.0
    roar = lp(noise(secs), 400) * 0.5
    pops = np.zeros(int(SR * secs))
    for k in range(70):
        p0 = rng.uniform(0, secs - 0.05)
        pop = hp(noise(0.03), 2000) * env(0.03, 0.0005, curve=12) * rng.uniform(0.3, 1.0)
        pops += at(pop, p0, secs)
    save("amb_fire", crossfade_loop(mix(roar, pops)), 0.4, loop=True)
    # storm wind: deeper and gustier than the field wind
    secs = 12.0
    n = noise(secs)
    gust = 0.45 + 0.55 * (0.5 + 0.5 * np.sin(2 * np.pi * t(secs) / 3.0) * np.sin(2 * np.pi * t(secs) / 12.0))
    wind = bp(n, 120, 650) * gust + bp(n, 900, 2200) * gust ** 3 * 0.25
    save("amb_storm", crossfade_loop(wind), 0.36, loop=True)


def box(freq, secs=1.6, bright=0.35):
    """One note of a music box: a pure tone with a glassy, quickly fading overtone."""
    x = sine(freq, secs) * env(secs, 0.002, curve=3.2)
    x += sine(freq * 2.0, secs) * env(secs, 0.002, curve=5) * bright
    x += sine(freq * 5.4, secs) * env(secs, 0.001, curve=16) * bright * 0.35
    return x


def soft_pad(freqs, secs):
    x = np.zeros(int(SR * secs))
    for f in freqs:
        for det in (0.997, 1.0, 1.003):
            x += tri(f * det, secs)
    shape = np.sin(np.linspace(0, np.pi, len(x))) ** 0.6
    return lp(x, 900) * shape / (3 * len(freqs))


def roam_music():
    """Free roam and the title: a slow 3/4 music-box lullaby in C, 16 bars, plucked bass, warm pads."""
    beat = 60 / 92
    total = 16 * 3 * beat
    x = np.zeros(int(SR * total))
    n = lambda name: NOTE[name]
    chords = [("C3", ["C4", "E4", "G4"]), ("A2", ["A3", "C4", "E4"]), ("F3", ["A3", "C4", "F4"]), ("G3", ["G3", "D4", "G4"]),
              ("C3", ["C4", "E4", "G4"]), ("E3", ["G3", "E4", "G4"]), ("F3", ["A3", "C4", "F4"]), ("G3", ["G3", "D4", "F4"]),
              ("A2", ["A3", "C4", "E4"]), ("F3", ["A3", "C4", "F4"]), ("C3", ["G3", "C4", "E4"]), ("G3", ["G3", "D4", "G4"]),
              ("A2", ["A3", "C4", "E4"]), ("D3", ["A3", "D4", "F4"]), ("G3", ["G3", "D4", "F4"]), ("C3", ["C4", "E4", "G4"])]
    tune = [("E5", 2), ("G4", 1), ("C5", 2), ("E5", 1), ("D5", 1), ("C5", 1), ("A4", 1), ("G4", 3),
            ("E5", 2), ("G4", 1), ("E5", 1), ("D5", 1), ("C5", 1), ("A4", 1), ("C5", 1), ("D5", 1), ("D5", 3),
            ("C5", 2), ("E5", 1), ("A4", 2), ("C5", 1), ("G4", 1), ("C5", 1), ("E5", 1), ("D5", 3),
            ("C5", 1), ("E5", 1), ("C5", 1), ("A4", 2), ("F4", 1), ("G4", 1), ("A4", 1), ("D5", 1), ("C5", 3)]
    for bar, (root, chord) in enumerate(chords):
        b0 = bar * 3 * beat
        x += at(pluck(n(root), beat * 2.6) * 0.42, b0, total)
        x += at(soft_pad([n(c) for c in chord], 3 * beat) * 0.55, b0, total)
        for k in (1, 2):
            for c in chord[1:]:
                x += at(box(n(c), 0.9, 0.15) * 0.07, b0 + k * beat, total)
    pos = 0.0
    for name, beats in tune:
        x += at(box(n(name) * 2, 1.9) * 0.26, pos * beat, total)
        pos += beats
    # the reverb's tail wraps round to the start, so the loop has no seam
    wet = reverb(np.concatenate([x, x]), 0.32, 0.11)
    return wet[len(x):2 * len(x)]


def make_roam():
    """Free roam: the lullaby, night crickets, and the little rewards."""
    save("music_roam", roam_music(), 0.6, loop=True)
    secs = 8.0
    chirps = np.zeros(int(SR * secs))
    for k in range(3):  # three crickets, each with its own pitch and rhythm
        f, gap = 3900 + 370 * k, 0.62 + 0.17 * k
        p = 0.1 * k
        while p < secs - 0.3:
            for j in range(3):
                chirps += at(sine(f, 0.035) * np.hanning(int(SR * 0.035)) * (0.5 - 0.12 * k), p + j * 0.055, secs)
            p += gap * (1.0 + 0.25 * rng.uniform())
    bed = bp(noise(secs), 200, 700) * 0.10
    save("amb_night", crossfade_loop(chirps * 0.4 + bed), 0.22, loop=True)
    birds = bp(noise(secs), 250, 900) * 0.16
    for k in range(9):
        p, f = rng.uniform(0.2, secs - 1.4), rng.uniform(2200, 3400)
        for j in range(int(rng.integers(2, 5))):
            d = 0.09
            birds += at(sine(glide(f, f * rng.uniform(1.1, 1.35), d), d) * np.hanning(int(SR * d)) * rng.uniform(0.2, 0.5), p + j * 0.13, secs)
    save("amb_day", crossfade_loop(birds), 0.26, loop=True)
    save("coin", mix(bell(1568, 0.5), at(bell(2093, 0.45), 0.07, 0.55)), 0.5)
    save("pick", mix(at(box(784, 0.35), 0.0, 0.5), at(box(1175, 0.4), 0.06, 0.5), hp(noise(0.08), 3000) * env(0.08, 0.002, curve=5) * 0.25), 0.55)
    bub = np.zeros(int(SR * 1.3))
    for k in range(12):
        d = 0.09
        f = rng.uniform(220, 520)
        bub += at(sine(glide(f, f * 1.9, d), d) * np.hanning(int(SR * d)) * rng.uniform(0.4, 1.0), rng.uniform(0, 0.9), 1.3)
    save("brew", mix(bub, at(box(1047, 0.5), 0.75, 1.3) * 0.7), 0.6)
    save("drink", mix(at(sine(glide(300, 480, 0.12), 0.12) * np.hanning(int(SR * 0.12)), 0.0, 0.7),
                      at(sine(glide(320, 540, 0.12), 0.12) * np.hanning(int(SR * 0.12)), 0.16, 0.7),
                      at(box(1319, 0.35), 0.34, 0.7) * 0.5), 0.6)
    lv = np.zeros(int(SR * 1.8))
    for k, f in enumerate([523.3, 659.3, 784.0, 1046.5]):
        lv += at(box(f, 1.2) * 0.7, k * 0.11, 1.8)
    save("levelup", reverb(lv, 0.3, 0.09)[:int(SR * 1.8)], 0.7)
    save("place", mix(thump(0.16, 170, 80), at(box(392, 0.25), 0.03, 0.3) * 0.25), 0.55)


def make_dragon():
    """Dragon: the roar of his flame (loops) and his claws sliding out."""
    secs = 2.4
    n = int(SR * secs)
    flutter = 0.75 + 0.25 * lp(noise(secs), 14) / 0.12
    body = lp(noise(secs), 520) * 2.2 + bp(noise(secs), 700, 2600) * 0.5
    save("flame", crossfade_loop((body * np.clip(flutter, 0.3, 1.4))[:n], 0.5), 0.6, loop=True)
    d = 0.5
    ring = mix(sine(glide(1500, 2700, d), d) * env(d, 0.01, curve=6) * 0.25, hp(noise(d), 3500) * env(d, 0.03, curve=7) * 0.6,
               lp(noise(d), 300) * env(d, 0.005, curve=5) * 0.8)
    save("claws_out", ring, 0.6)


def make_arsenal():
    """Sheepy's four weapons: steel and moonlight cutting air, the big blade landing, a cannon and a pulse rifle."""
    def rush(secs, lo, hi, peak, sharp=2.0):  # air torn by an edge: swells to its peak and drops away
        x = np.linspace(0, 1, int(SR * secs))
        shape = np.where(x < peak, (x / peak) ** sharp, ((1 - x) / (1 - peak)) ** sharp)
        return bp(noise(secs), lo, hi) * shape

    def steel(secs, f, k=6):
        return sum(sine(f * r, secs) * env(secs, 0.002, curve=k + i * 2) * a for i, (r, a) in enumerate(((1, 1), (2.76, .5), (5.4, .3), (8.9, .15))))

    hum = lambda secs, f0, f1: (tri(glide(f0, f1, secs), secs) + 0.6 * tri(glide(f0 * 1.51, f1 * 1.5, secs), secs))
    d = 0.26
    save("blade_light", mix(rush(d, 1800, 7500, 0.35), hum(d, 240, 520) * env(d, 0.05, curve=3) * 0.16, at(steel(0.2, 2300, 8), 0.05, d) * 0.05), 0.55)
    d = 0.75
    save("blade_spin", mix(rush(d, 1200, 6000, 0.36, 3), at(rush(0.4, 2000, 8000, 0.4, 2), 0.33, d) * 1.1, hum(d, 180, 620) * env(d, 0.3, curve=2) * 0.16), 0.6)
    d = 0.7
    save("blade_heavy", reverb(mix(rush(d, 260, 2600, 0.36, 2.6) * 1.2, rush(d, 2600, 8000, 0.38, 5) * 0.5, at(steel(0.4, 640), 0.22, d) * 0.07, lp(noise(d), 160) * env(d, 0.2, curve=2) * 1.4), 0.12), 0.72)
    d = 0.8
    save("blade_corkscrew", reverb(mix(rush(0.4, 300, 2600, 0.6, 2), at(rush(0.5, 380, 3600, 0.5, 2.6), 0.22, d) * 1.3, at(rush(0.3, 2600, 8500, 0.6, 3), 0.28, d) * 0.6, hum(d, 95, 330) * env(d, 0.4, curve=2) * 0.22), 0.12), 0.72)
    d = 0.7
    save("blade_draw", mix(hum(d, 70, 420) * np.linspace(0, 1, int(SR * d)) ** 1.6 * 0.4, bp(noise(d), 2500, 8000) * np.linspace(0, 1, int(SR * d)) ** 3 * 0.35, steel(d, 1250, 5) * 0.10), 0.42)
    d = 0.9
    save("blade_crash", reverb(mix(sine(glide(150, 34, d, 0.45), d) * env(d, 0.002, curve=3.5) * 1.3, lp(noise(d), 900) * env(d, 0.001, curve=7) * 1.3, hp(noise(d), 2500) * env(d, 0.001, curve=14) * 0.7, steel(d, 410, 5) * 0.20, at(lp(noise(0.5), 1500) * env(0.5, 0.04, curve=3), 0.10, d) * 0.35), 0.3), 0.92)
    d = 0.6
    save("handcannon", reverb(mix(sine(glide(210, 38, d, 0.4), d) * env(d, 0.001, curve=4) * 1.3, noise(d) * env(d, 0.001, curve=20) * 1.0, hum(d, 900, 130) * env(d, 0.001, curve=6) * 0.30, bp(noise(d), 300, 1800) * env(d, 0.002, curve=7) * 0.7, at(steel(0.2, 1500, 8), 0.10, d) * 0.12), 0.28), 0.88)
    d = 0.2
    save("pulse", mix(hum(d, 1500, 260) * env(d, 0.001, curve=6) * 0.45, hp(noise(d), 1800) * env(d, 0.001, curve=14) * 0.8, sine(glide(260, 70, d), d) * env(d, 0.001, curve=5) * 0.8), 0.6)


def make_casework():
    """Paddington's revolvers and scanner, Waddle's harpoon, and what Sheepy gets out of him."""
    def steel(secs, f, k=6):
        return sum(sine(f * r, secs) * env(secs, 0.001, curve=k + i * 2) * a for i, (r, a) in enumerate(((1, 1), (2.76, .5), (5.4, .3), (8.9, .15))))
    click = lambda f=2600, secs=0.05: mix(steel(secs, f, 10) * 0.5, hp(noise(secs), 2500) * env(secs, 0.0005, curve=22) * 0.6)

    d = 0.55  # a big service revolver: the crack, the chest, the street answering
    save("revolver", reverb(mix(noise(d) * env(d, 0.0005, curve=34) * 1.3, sine(glide(190, 46, d, 0.3), d) * env(d, 0.001, curve=7) * 1.2, bp(noise(d), 350, 2400) * env(d, 0.001, curve=12) * 0.9, lp(noise(d), 500) * env(d, 0.01, curve=5) * 0.5, at(click(1900), 0.10, d) * 0.10), 0.22), 0.8)
    d = 1.1
    save("long_rifle", reverb(mix(noise(d) * env(d, 0.0005, curve=30) * 1.4, sine(glide(150, 30, d, 0.35), d) * env(d, 0.001, curve=4) * 1.4, bp(noise(d), 200, 1700) * env(d, 0.001, curve=7) * 1.0, at(hp(noise(0.7), 900) * env(0.7, 0.08, curve=4), 0.12, d) * 0.22), 0.36), 0.92)
    d = 0.7  # catch, cylinder out, brass on the ground, wrist, shut
    brass = sum(at(steel(0.16, f, 7), p, d) * a for f, p, a in ((3900, .20, .30), (4600, .24, .25), (3500, .29, .28), (4200, .33, .2), (5000, .37, .16)))
    ratchet = sum(at(click(3200, 0.02), 0.40 + i * 0.016, d) * 0.35 for i in range(9))
    save("reload", mix(at(click(1700), 0.0, d), at(click(1200, 0.07), 0.07, d) * 0.8, brass, ratchet, at(mix(click(900, 0.09), lp(noise(0.09), 700) * env(0.09, 0.001, curve=9)), 0.57, d) * 1.2), 0.6)
    d = 0.3
    save("cylinder", mix(at(click(1500), 0, d), sum(at(click(2900, 0.02), 0.05 + i * 0.022, d) * 0.4 for i in range(9))), 0.42)
    d = 0.75  # the scanner: a tape motor winding up, a sweep, one tone when it's done
    save("study", mix(tri(glide(320, 1250, d), d) * env(d, 0.12, curve=3) * 0.16, bp(noise(d), 1800, 5200) * np.sin(np.linspace(0, np.pi, int(SR * d))) ** 2 * 0.30, at(sine(1760, 0.16) * env(0.16, 0.002, curve=5), 0.50, d) * 0.22, at(click(2100), 0.0, d) * 0.6), 0.42)
    d = 0.9
    save("study_up", mix(at(sine(880, 0.5) * env(0.5, 0.004, curve=5), 0, d) * 0.4, at(sine(1318.5, 0.6) * env(0.6, 0.004, curve=5), 0.12, d) * 0.4, at(click(1800), 0, d) * 0.4), 0.36)
    d = 1.0
    save("case_ring", mix(sine(glide(62, 118, d), d) * np.linspace(0, 1, int(SR * d)) ** 1.5 * 0.9, bp(noise(d), 500, 2200) * np.linspace(0, 1, int(SR * d)) ** 3 * 0.35, sum(at(click(1500, 0.03), 0.1 * i + 0.02 * i * (8 - i) / 8, d) * 0.35 for i in range(8))), 0.5)
    d = 0.4  # compressed air, the spear leaving its rails, line running out
    save("harpoon", mix(hp(noise(d), 1400) * env(d, 0.001, curve=11) * 0.9, sine(glide(240, 70, d, 0.3), d) * env(d, 0.001, curve=9) * 0.9, at(steel(0.25, 780, 7), 0.01, d) * 0.22, at(bp(noise(0.3), 2500, 7000) * env(0.3, 0.05, curve=4), 0.06, d) * 0.35), 0.62)
    d = 0.6
    save("reel", mix(sum(at(click(2300 + 40 * i, 0.02), i * 0.026, d) * 0.6 for i in range(20)), bp(noise(d), 300, 1100) * env(d, 0.05, curve=2) * 0.25), 0.42)

    def wet(secs, lo, hi, seed_n, depth=1.0):  # thick liquid under pressure: many small bubbles tearing in low noise
        out = lp(noise(secs), 420) * env(secs, 0.004, curve=5) * 0.9
        for _ in range(seed_n):
            p0 = rng.uniform(0, secs * 0.75)
            f = rng.uniform(lo, hi)
            q = rng.uniform(0.018, 0.045)
            out = out + at(sine(glide(f, f * rng.uniform(1.3, 2.2), q), q) * env(q, 0.002, curve=6), p0, secs) * rng.uniform(0.15, 0.5) * depth
        return out
    d = 0.16
    save("squeeze", mix(wet(d, 180, 620, 7), noise(d) * env(d, 0.001, curve=26) * 0.35, sine(glide(170, 62, d), d) * env(d, 0.001, curve=9) * 0.8), 0.6)
    d = 0.34
    fade = np.minimum(1, np.minimum(np.linspace(0, 8, int(SR * d)), np.linspace(8, 0, int(SR * d))))
    save("stream", mix(bp(noise(d), 250, 1500) * 0.7, hp(noise(d), 2500) * 0.12, wet(d, 160, 520, 16) * 0.8) * fade, 0.5)
    d = 0.8
    save("blast_wet", reverb(mix(wet(d, 90, 460, 26), noise(d) * env(d, 0.001, curve=16) * 0.8, sine(glide(130, 32, d, 0.4), d) * env(d, 0.001, curve=5) * 1.3, bp(noise(d), 200, 1300) * env(d, 0.004, curve=5) * 0.8), 0.2), 0.85)
    d = 0.26
    save("fish", mix(wet(d, 300, 900, 5) * 0.6, lp(noise(d), 900) * env(d, 0.002, curve=14) * 0.8), 0.4)


def make_rain():
    """Free roam: a soft steady shower with single drops pattering in it (loops)."""
    secs = 7.0
    n = noise(secs)
    bed = bp(n, 700, 5200) * 0.4 + lp(n, 420) * 0.35
    drops = np.zeros(int(SR * secs))
    for k in range(260):
        p0 = rng.uniform(0, secs - 0.06)
        f = rng.uniform(900, 3200)
        drops += at(sine(glide(f, f * 0.7, 0.04, 0.5), 0.04) * env(0.04, 0.001, curve=9) * rng.uniform(0.1, 0.5), p0, secs)
    save("amb_rain", crossfade_loop(mix(bed, drops * 0.5)), 0.36, loop=True)


def make_ferry():
    """Chapter 10's Last Ferry, rough: the harbour bell, the engine, and the sounds people and a giant make on wet stone."""
    d = 4.5
    toll = sum(a * sine(f, d) * env(d, 0.002, curve=c) for f, a, c in
               [(196, .5, 3), (392, 1.0, 4), (470, .55, 5), (588, .4, 6), (784, .35, 7), (1180, .18, 10), (1645, .1, 14)])
    save("harbour_bell", reverb(mix(toll, at(hp(noise(.03), 1800) * env(.03, .0005, curve=8) * .5, 0, d)), .35, .12)[:int(SR * d)], .8)
    secs = 4.0
    beat = np.clip(sine(8.0, secs), 0, 1) ** 3
    hum = .6 * sine(41, secs) + .4 * sine(82, secs) + .25 * sine(123.25, secs)
    save("ferry_engine", crossfade_loop(mix(hum * (.45 + .55 * beat), lp(noise(secs), 260) * beat * .9)), .6, loop=True)
    save("giant_step", reverb(mix(thump(.45, 78, 30), lp(noise(.45), 300) * env(.45, .004, curve=7) * .6), .3, .09), .9)
    for name, hz, n in [("steps_crowd", 1500, 46)]:
        secs = 5.0
        x = np.zeros(int(SR * secs))
        for k in range(n):
            x += at(bp(noise(.07), 250, hz) * env(.07, .002, curve=7) * rng.uniform(.25, 1), rng.uniform(0, secs - .1), secs)
        save(name, crossfade_loop(reverb(x, .2, .07)[:int(SR * secs)]), .45, loop=True)
    creak = bp(noise(.55), 500, 1500) * (np.clip(sine(np.linspace(38, 22, int(SR * .55)), .55), 0, 1) ** 4) * env(.55, .05, curve=2)
    clank = sum(a * sine(f, .5) * env(.5, .001, curve=9) for f, a in [(612, 1), (987, .6), (1730, .35)])
    save("rope_iron", mix(creak * 1.3, at(clank * .5, .42, .95)), .7)
    save("shutter", mix(thump(.16, 210, 110) * .8, hp(noise(.05), 1200) * env(.05, .001, curve=8) * .5), .5)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    import sys
    if len(sys.argv) > 1 and sys.argv[1] == "storm":
        make_storm()  # only Chapter 6's new sounds; leaves every other file alone
        raise SystemExit
    if len(sys.argv) > 1 and sys.argv[1] == "ferry":
        make_ferry()
        raise SystemExit
    if len(sys.argv) > 1 and sys.argv[1] == "rain":
        make_rain()
        raise SystemExit
    if len(sys.argv) > 1 and sys.argv[1] == "dragon":
        make_dragon()
        raise SystemExit
    if len(sys.argv) > 1 and sys.argv[1] == "arsenal":
        make_arsenal()
        raise SystemExit
    if len(sys.argv) > 1 and sys.argv[1] == "casework":
        make_casework()
        raise SystemExit
    if len(sys.argv) > 1 and sys.argv[1] == "roam":
        make_roam()  # only free roam's sounds
        raise SystemExit
    make_combat()
    make_elements()
    make_ui()
    make_battle()
    make_loops()
    make_rain()
    make_dragon()
    make_arsenal()
    make_casework()
    make_ferry()
    print("wrote", len([f for f in os.listdir(OUT) if f.endswith(".wav")]), "sounds to", os.path.abspath(OUT))
