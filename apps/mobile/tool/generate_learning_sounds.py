"""Render LingoRoad's Soft Botanical earcons with the Python standard library."""
from math import exp, pi, sin
from pathlib import Path
from random import Random
import struct
import wave

RATE = 44100
OUT = Path(__file__).resolve().parents[1] / "assets/audio/feedback"
OUT.mkdir(parents=True, exist_ok=True)
# D major pentatonic. Each tuple is (start in ms, MIDI pitch, relative level).
SCORES = {
    "navigate": (105, .42, [(0, 69, 1)]),
    "select": (115, .45, [(0, 76, 1)]),
    "flip": (150, .38, [(0, 66, .63), (40, 69, .38)]),
    "advance": (158, .43, [(0, 69, .85), (48, 71, .8)]),
    "save": (222, .50, [(0, 71, .85), (73, 76, .8)]),
    "correct": (290, .55, [(0, 74, .86), (84, 78, .86)]),
    "retry": (195, .39, [(0, 66, .83), (65, 62, .75)]),
    "lesson": (440, .57, [(0, 69, .8), (87, 74, .85), (186, 78, 1)]),
    "promotion": (730, .59, [(0, 62, .7), (94, 69, .7), (188, 74, .8),
                               (287, 78, .79), (410, 81, .77), (410, 74, .45)]),
}


def render(name, ms, level, notes):
    rng = Random(29)
    leaf = 0
    samples = []
    for i in range(round(RATE * ms / 1000)):
        now = i / RATE
        sample = 0
        for start, pitch, strength in notes:
            t = now - start / 1000
            if t < 0:
                continue
            hz = 440 * 2 ** ((pitch - 69) / 12)
            # A brief upward glide for a water drop, woody mallet otherwise.
            glide = -.0022 if name == "select" else .00030
            phase = 2 * pi * hz * (t + glide * (1 - exp(-t / .011)))
            decay = min(.092, ms / 3200)
            tone = (sin(phase) + .23 * sin(phase * 2.01) * exp(-t / .034)
                    + .12 * sin(phase * 3.95) * exp(-t / .014))
            sample += strength * tone * (1 - exp(-t / .003)) * exp(-t / decay)
        if name == "flip":
            leaf = .77 * leaf + .23 * rng.uniform(-1, 1)
            sample += .72 * leaf * sin(pi * now / .150) ** 2
        samples.append(sample * min(1, (ms / 1000 - now) / .022))
    gain = 32767 * level / max(map(abs, samples))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as audio:
        audio.setparams((1, 2, RATE, 0, "NONE", ""))
        audio.writeframes(struct.pack(f"<{len(samples)}h", *(round(x * gain) for x in samples)))


if __name__ == "__main__":
    for cue, score in SCORES.items():
        render(cue, *score)
