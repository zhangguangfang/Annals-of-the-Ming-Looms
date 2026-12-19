"""Original Songting foley. Run with Python 3, numpy and scipy. No sampled assets."""

from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile

OUT = Path(__file__).resolve().parents[1] / "game_project/assets/audio/foley"
RATE = 44100
OUT.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(1449)
audio = np.zeros(RATE * 2)


def mix(at, samples):
    i = round(at * RATE)
    audio[i:i + len(samples)] += samples


def partial(at, freq, level, decay, bend=0, attack=.001, tremolo=0):
    """An exponentially decaying resonator with a short pitch transient."""
    t = np.arange(round(decay * RATE * 6)) / RATE
    pitch = freq + bend * np.exp(-t / (.4 * decay)) + tremolo * np.sin(t * 47)
    env = np.minimum(t / attack, 1) * np.exp(-t / decay)
    mix(at, level * env * np.sin(np.cumsum(pitch) * (2 * np.pi / RATE)))


def rasp(at, length, low, high, level, rise=.3, grit=0):
    """Filtered friction with grain-to-grain changes in pressure."""
    count = round(length * RATE)
    noise = rng.normal(size=count)
    sos = signal.butter(2, [low, high], fs=RATE, btype="bandpass", output="sos")
    y = signal.sosfilt(sos, noise)
    env = signal.windows.tukey(count, .12) * np.interp(np.arange(count) / count,
        [0, rise, 1], [0, 1, 0])
    if grit:
        steps = max(5, round(length * grit))
        env *= np.interp(np.arange(count), np.linspace(0, count, steps),
                         rng.uniform(.08, 1.9, steps))
    mix(at, y / np.std(y) * level * env)


def wood(at, f, level=1, decay=.042):
    for ratio, amp in [(1, 1), (1.42, .43), (2.83, .44), (4.3, .3), (6.85, .13)]:
        partial(at, ratio * f, amp * level, decay / np.sqrt(ratio), f * .08)
    rasp(at, .024, 660, 7600, .33 * level, .05)


def chime(at, f, level=1, decay=.126):
    for ratio, amp in [(1, .95), (1.007, .26), (2.69, .26), (3.94, .2), (5.5, .17)]:
        partial(at, f * ratio, amp * level, decay / ratio ** .47, attack=.002)
    rasp(at, .019, 1300, 9600, .26 * level, .09)


def water(at, length, level):
    rasp(at, length, 250, 2700, .45 * level, .35, 54)
    rasp(at, length, 2100, 9700, .19 * level, .4, 68)
    for i in range(round(length * 155)):
        offset = rng.uniform(0, length)
        amp = level * np.sin(np.pi * offset / length)
        f = rng.uniform(580, 2520)
        partial(at + offset, f, amp * rng.uniform(.07, .36), .013, -f * .28)


def chirp(at, f, level):
    t = np.arange(round(.119 * RATE)) / RATE
    pitch = f * (.94 + .22 * np.sin(t * 32) - .085 * np.sin(t * 81))
    env = np.sin(np.pi * t / t[-1]) ** 1.7
    tone = np.cumsum(pitch) * (2 * np.pi / RATE)
    mix(at, level * env * (np.sin(tone) + .09 * np.sin(tone * 2)))


def save(name, level=.113):
    # Very early reflections place the dry impacts in a small wooden courtyard.
    end = np.nonzero(audio)[0][-1] + 1
    y = audio[:end].copy()
    audio.fill(0)
    mix(0, y)
    for dt, gain in [(.009, .089), (.0176, -.07), (.029, .056), (.042, -.047)]:
        mix(dt, gain * y)
    y = audio[:end + round(.044 * RATE)]
    y = signal.sosfilt(signal.butter(2, 55, fs=RATE, btype="highpass", output="sos"), y)
    energy = np.sqrt(np.mean(y * y))
    y = .84 * np.tanh(y * level / (.84 * energy))
    y[-512:] *= np.linspace(1, 0, 512)
    print(f"{name:16s} {len(y)/RATE:.2f}s   {20*np.log10(np.std(y)):5.1f} dB RMS")
    wavfile.write(OUT / (name + ".wav"), RATE, np.rint(y * 32767).astype("<i2"))
    audio.fill(0)


# UI: bamboo tabs, turning pages, seals, bronze catches and ink stones.
wood(0, 781, .66, .016)
save("tap", .071)
wood(0, 524, .75, .017)
wood(.037, 790, .52, .021)
save("tab", .075)
rasp(0, .159, 470, 3900, .35, .56, 75)
rasp(.043, .153, 2200, 9700, .14, .43, 161)
wood(.131, 207, .41, .018)
save("page", .086)
rasp(0, .22, 160, 1600, .14, .6, 74)
wood(.07, 298, .58, .023)
wood(.146, 445, .73, .038)
save("open", .092)
wood(0, 391, .49, .018)
wood(.063, 181, 1, .048)
save("close", .079)
wood(0, 160)
chime(.035, 1046.5, .22, .071)
save("confirm", .088)
wood(0, 233, .83)
wood(.111, 169, .73)
save("reject", .083)
wood(0, 460, .83, .021)
chime(.057, 784, .26, .066)
save("time", .08)
wood(0, 210, .87)
rasp(.024, .19, 790, 5700, .13, .22, 62)
chime(.11, 659, .36)
save("decree", .094)
rasp(0, .105, 830, 6200, .25, .27, 80)
wood(.08, 517, .7, .024)
save("cloth", .078)

# Ground and street: crop rustle, small birds, soft shoes and jade waist pendant.
for name, f in [("field", 2350), ("leaves", 3130)]:
    rasp(0, .63, 360, 2700, .35, .2, 53)
    rasp(.12, .55, 2300, 8900, .25, .55, 93)
    chirp(.074, f, .32)
    chirp(.221, f * 1.09, .23)
    if name == "leaves":
        chirp(.452, f * .93, .19)
    save(name, .085)

rasp(0, .28, 380, 4100, .22, .24, 68)
for t in [0, .156]:
    wood(t, 126, .45, .03)
    rasp(t + .021, .114, 250, 1500, .15, .33, 154)
chime(.087, 1174, .146, .091)
chime(.159, 1568, .096, .067)
save("person", .096)
for t in [0, .137, .256]:
    wood(t, rng.uniform(160, 240), .52, .028)
    rasp(t, .093, 270, 3000, .25, .2, 160)
save("stone", .091)

# Waterwheel, wheel bearings, sluice, skiff and bridge planks.
for t in [0, .229, .468]:
    wood(t, 129, .97, .071)
    wood(t + .059, 289, .48)
    water(t + .024, .293, .62)
partial(.066, 458, .32, .163, -176, .049, 27)
partial(.314, 363, .31, .11, 148, .061, 32)
save("mill")
water(0, .578, .82)
partial(.065, 768, .54, .054, -230)
partial(.216, 1187, .56, .044, -380)
save("water")
wood(0, 225, 1, .064)
water(.036, .469, .58)
partial(.072, 350, .37, .145, 182, .036, 21)
save("dock")

# Bolt, timber door, sliding crate and falling grain.
wood(0, 355)
chime(.021, 1259, .27, .096)
rasp(.036, .247, 130, 1400, .27, .45, 68)
wood(.231, 91, 1.25, .075)
wood(.266, 221, .44, .041)
save("warehouse")
rasp(0, .482, 850, 6100, .2, .22, 233)
for t in sorted(rng.uniform(.024, .383, 65)):
    wood(t, rng.uniform(510, 1140), rng.uniform(.04, .17), .007)
wood(.378, 144, .92)
save("grain")
wood(0, 321)
wood(.109, 286, .67)
partial(.13, 456, .22, .123, -150, .037, 31)
wood(.267, 183, .5)
save("home")

# Weaving, dyeing, scissors, and market.
for t in [0, .218]:
    wood(t, 284, .69, .034)
    rasp(t + .016, .122, 480, 3900, .22, .63, 119)
    wood(t + .116, 437, .76, .033)
    wood(t + .153, 156, .95, .056)
save("loom")
for t in [0, .164]:
    rasp(t, .129, 1800, 9600, .24, .7, 131)
    wood(t + .09, 756, .47, .015)
    chime(t + .097, 1940, .39, .043)
save("snip", .088)
water(.03, .41, .84)
wood(0, 235, .7)
wood(.321, 212, 1)
partial(.411, 952, .55, .042, -472)
save("dye")
for t, f in [(0, 1221), (.039, 1835), (.104, 1613), (.211, 1214)]:
    chime(t, f, .41, .078)
    wood(t, 422, .31, .017)
save("coins", .088)
for t, f in [(0, 658), (.221, 886)]:
    chime(t, f, .87, .143)
    wood(t, 252, .77)
save("forge", .091)
chime(0, 294, .84, .282)
chime(0, 443, .5, .236)
wood(0, 137, .71)
save("bell", .078)

# Construction and roof-raising ceremony.
for t, f in [(0, 161), (.151, 175), (.353, 143)]:
    wood(t, f, 1.1, .048)
    wood(t + .017, 525, .46, .018)
    chime(t, 1230, .13, .054)
save("build")
wood(0, 186, 1.1)
chime(.032, 587, .48)
chime(.129, 880, .4)
chime(.252, 1174, .39, .157)
save("complete", .092)
rasp(0, .44, 120, 1950, .22, .3, 57)
for t in rng.uniform(.02, .393, 24):
    wood(t, rng.uniform(76, 441), rng.uniform(.13, .41), .024)
partial(0, 71, 1.3, .119, 90)
save("demolish")

# Four scenic buildings. Short foundation calls resolve into longer pentatonic cadences.
rng = np.random.default_rng(1409)
audio = np.zeros(RATE * 3)
for finished in (False, True):
    stage = "finish" if finished else "start"
    wood(0, 148, .76, .06)
    if finished:
        chime(.06, 294, .95, .38)
        for i, f in enumerate([880, 1175, 1320, 1760]):
            chime(.16 + .13*i, f, .28, .24)
    else:
        wood(.16, 221, .8)
        chime(.25, 587, .72, .24)
    save("pagoda_" + stage, .082)

    water(0, .55 if finished else .3, .32)
    notes = [587, 740, 880, 1175, 988, 880] if finished else [440, 587, 740]
    for i, f in enumerate(notes):
        t = .07 + .115*i
        partial(t, f, .77, .22, 8, .009)
        partial(t, 2*f, .28, .095)
        wood(t, f / 2, .29, .021)
    if finished:
        chirp(.88, 1940, .21)
        chirp(1.04, 2220, .16)
    save("garden_" + stage, .082)

    for i, f in enumerate([392, 494, 587, 784] if finished else [392, 294]):
        t = .22*i
        wood(t, f*.5, .78, .048)
        chime(t+.03, f, .79, .30 if finished else .14)
        partial(t+.03, f*1.5, .27, .19)
    save("temple_" + stage, .082)

    for t in ([0, .14, .28, .55, .78] if finished else [0, .24]):
        partial(t, 103, 1, .105, 84)
        wood(t, 242, .5)
        rasp(t, .077, 240, 3250, .14, .09)
    if finished:
        chime(.56, 440, .63, .31)
        chime(.8, 660, .56, .31)
    else:
        chime(.25, 330, .46)
    save("city_god_" + stage, .091)
