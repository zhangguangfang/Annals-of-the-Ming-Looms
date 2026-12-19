"""Render a seamless stereo stream and cricket bed. Uses compose_eras.py dependencies."""

from pathlib import Path
import numpy as np
from compose_eras import SR, noise, loudness, run

OUT = Path(__file__).resolve().parents[1] / "game_project/assets/audio/foley/night.ogg"
OUT.parent.mkdir(exist_ok=True, parents=True)
rng = np.random.default_rng(20261219)
N = 24 * SR
t = np.arange(N) / SR
bed = np.zeros((N, 2))


def breeze(low, high):
    """Crossfade the extra second back over the beginning, retaining constant power."""
    a = noise(rng, N + SR, low, high)
    fade = np.linspace(0, np.pi / 2, SR)
    a[:SR] = np.cos(fade) * a[N:] + np.sin(fade) * a[:SR]
    return a[:N]


def place(y, start, pan):
    indexes = (round(start * SR) + np.arange(len(y))) % N
    bed[indexes] += y[:, None] * np.sqrt([1 - pan, pan])


# Common distant water, with independent high-frequency rustle at each bank.
stream = .53 * breeze(180, 1340) + .36 * breeze(1100, 4200)
for channel in range(2):
    wind = .56 + .19 * np.cos(t * np.pi / 4) + .17 * np.sin(t * np.pi / 6)
    bed[:, channel] = stream + wind * breeze(88, 415) + .36 * breeze(900, 6600)
for _ in range(730):
    f = rng.uniform(600, 1840)
    x = np.arange(round(.084 * SR)) / SR
    phase = 2 * np.pi * f * (x + .003 * np.exp(-x / .017))
    splash = np.sin(phase) * np.exp(-x / .015) * np.minimum(1, x / .003)
    place(splash * rng.uniform(.1, 1.25), rng.uniform(0, 24), rng.uniform(.1, .92))

# Three asynchronously answering insects. Each chirp is a short train of wing strokes.
for f, pan, amp, pause in [(3590, .2, .59, .83), (4370, .85, .38, .49), (2985, .63, .26, 1.2)]:
    start = rng.uniform(0, 1)
    while start < 24:
        period = rng.uniform(.022, .033)
        gain = amp * rng.uniform(.65, 1.2)
        freq = f + rng.uniform(-44, 44)
        for i in range(rng.integers(3, 7)):
            x = np.arange(round(period * .83 * SR)) / SR
            envelope = np.sin(x / x[-1] * np.pi) ** 1.6
            phase = 2 * np.pi * (freq * x - 1800 * x * x)
            song = envelope * (np.sin(phase) + .16 * noise(rng, len(x), f - 288, f + 288))
            place(song * gain, start + i * period, pan)
        start += pause * rng.uniform(.85, 1.1)
        if rng.random() < .24:
            start += rng.uniform(1.4, 3.7)

bed *= .05
bed *= 10 ** ((-30 - loudness(bed.astype("<f").tobytes())) / 20)
run(["-loglevel", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "pipe:0",
     "-c:a", "libvorbis", "-q:a", "4", str(OUT)], bed.astype("<f").tobytes())
raw = run(["-loglevel", "error", "-i", str(OUT), "-f", "f32le", "pipe:1"]).stdout
decoded = np.frombuffer(raw, dtype="<f").reshape(-1, 2)
seam = abs(decoded[0] - decoded[-1]).max()
print(f"{len(decoded)/SR:.2f}s  {loudness(raw):.1f} LUFS  peak {20*np.log10(abs(decoded).max()):.2f} dBFS  seam {seam:.5f}")
assert N == len(decoded) and seam < np.quantile(abs(np.diff(decoded, axis=0)), .999)
