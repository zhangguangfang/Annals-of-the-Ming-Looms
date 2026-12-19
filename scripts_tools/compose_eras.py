"""Original Ming Looms r1 scores. No samples, SoundFonts or external music.

Run python scripts_tools/compose_eras.py [yongle hongzhi wanli]
Requirements: Python 3.11+, numpy, scipy, imageio-ffmpeg with libvorbis.
The pitch strings contain one character per subdivision. Digits denote scale
degrees, lower/upper case a..g transpose down/up one octave. - ties, . rests.
The instruments are synthetic evocations of ensembles, not historical facsimiles.
"""
from pathlib import Path
import re
import subprocess
import sys

import imageio_ffmpeg
import numpy as np
from scipy import signal

OUT = Path(__file__).resolve().parents[1] / "game_project/assets/audio/eras"
FF = imageio_ffmpeg.get_ffmpeg_exe()
SR = 32000
PI2 = 2 * np.pi
SCALE = (0, 2, 4, 5, 7, 9, 11)
# Five-note voicings, from low root upwards. The outer octaves leave
# headroom for the solo wind and thumb strokes on the low strings.
CHORDS = {
    "1": (-24, -17, -12, -8, -5),
    "2": (-22, -15, -10, -5, -3),
    "3": (-20, -15, -8, -5, 2),
    "4": (-19, -12, -3, 0, 5),
    "5": (-29, -17, -10, -5, 2),
    "6": (-27, -15, -8, -3, 0),
}


def pitch(char):
    if char.isdigit():
        return SCALE[int(char) - 1]
    return SCALE[ord(char.lower()) - ord("a")] + (12 if char.isupper() else -12)


def hz(key):
    return 440 * 2 ** ((key - 69) / 12)


def time(seconds):
    return np.arange(round(seconds * SR)) / SR


def noise(rng, n, lo, hi):
    sos = signal.butter(2, [lo, hi], fs=SR, btype="bandpass", output="sos")
    y = signal.sosfilt(sos, rng.normal(size=n))
    return y / max(1e-6, np.std(y))


def strings(rng, freq, instrument):
    # Coupled string/bridge modes. Changing the plucking point moves
    # the spectral notches. Higher partials damp faster than the fundamental.
    length, stiffness, point, decay = {
        "qin": (3.8, 0.000045, .19, 1.16),
        "zheng": (3.2, 0.000032, .13, .83),
        "pipa": (1.65, 0.000082, .10, .37),
    }[instrument]
    t = time(length)
    point *= rng.uniform(.89, 1.1)
    phase = PI2 * freq * (t + .00035 * (1 - np.exp(-38 * t)))
    y = np.zeros_like(t)
    for n in range(1, min(23, int(11500 / freq))):
        f = n * freq
        body = .75 + .48 * np.exp(-((f - 490) / 150) ** 2)
        if instrument == "pipa":
            body += .9 * np.exp(-((f - 1700) / 850) ** 2)
        amp = body * np.sin(np.pi * point * n) / n ** 1.28
        stop = int(min(len(t), 5 * decay * SR / (1 + .19 * n)))
        mode = phase[:stop] * n * (1 + stiffness * n * n) ** .5
        y[:stop] += amp * np.sin(mode) * np.exp(-t[:stop] * (1 + .19 * n) / decay)
    y /= np.max(abs(y))
    y += noise(rng, len(t), 980, 6400) * .071 * np.exp(-97 * t)
    if instrument == "qin":
        y += noise(rng, len(t), 230, 1400) * .026 * np.exp(-16 * t)
    return y * np.minimum(1, t / .0018) * np.clip((length - t) / .08, 0, 1)


def winds(rng, freq, duration, kind, slide):
    # A narrow jet with breath noise, intermittent overblowing, onset scoops,
    # restrained vibrato and short finger ornaments.
    attack, release, breath, spectrum = {
        "xiao": (.107, .19, .052, [1, .29, .12, .05, .019]),
        "dizi": (.046, .105, .036, [1, .41, .18, .127, .069, .04, .027, .012]),
        "sheng": (.23, .27, .012, [1, .37, .135, .14, .061, .038]),
        "huqin": (.095, .15, .02, [1, .55, .24, .3, .15, .13, .075, .05, .045]),
    }[kind]
    t = time(duration + release)
    attack = min(.5 * duration, attack)
    a = np.minimum(1, t / attack)
    env = np.sin(a * np.pi / 2) * np.cos(np.maximum(0, t - duration) / release * np.pi / 2) ** 2
    control = np.arange(0, t[-1] + .05, .05)
    air = np.interp(t, control, rng.uniform(.94, 1.06, len(control)))
    vib = np.sin(PI2 * rng.uniform(4.5, 5.7) * t + rng.uniform(0, PI2))
    depth = {"huqin": .012, "sheng": .0008, "xiao": .0045, "dizi": .0049}[kind]
    bend = slide * (1 - np.minimum(1, t / min(.12, .4 * duration))) ** 2
    if kind == "dizi" and duration > .52 and rng.random() < .4:
        bend += 1.95 * np.exp(-((t - .115) / .018) ** 4)
    phase = PI2 * freq / SR * np.cumsum(2 ** (bend / 12) * (1 + depth * vib * np.clip(t / .38, 0, 1) + .009 * (air - 1)))
    y = np.zeros_like(t)
    for n, vol in enumerate(spectrum, 1):
        y += vol * np.sin(n * phase + rng.uniform(0, PI2)) * (1 if n == 1 else (.53 + .45*a))
    y += breath * noise(rng, len(t), 1100, 6100) * (2.3 - 1.3*a)
    return env * air * y * (.88 + .053 * vib + .10 * np.sin(t * 4))


def percussion(rng, kind, freq):
    # Inharmonic bronze bells, double-skin drum, small wooden clappers.
    if kind == "gu":
        t = time(1.4)
        base = PI2 * freq * (t + .018 * (1 - np.exp(-49*t)))
        y = sum(v * np.sin(base * r) * np.exp(-d*t)
                for r, v, d in [(1, 1, 5), (1.56, .45, 8), (2.11, .32, 11), (3.26, .2, 13)])
        y += .23 * noise(rng, len(t), 150, 450) * np.exp(-49*t)
        y += .16 * noise(rng, len(t), 650, 3600) * np.exp(-92*t)
    elif kind == "ban":
        t = time(.24)
        y = (.95*np.sin(PI2*freq*t) + .53*np.sin(PI2*freq*1.47*t)) * np.exp(-45*t)
        y += .65 * noise(rng, len(t), 700, 5900) * np.exp(-118*t)
    elif kind == "cha":
        t = time(1.15)
        y = noise(rng, len(t), 4000, 11500) * np.exp(-6*t) * .36
    else:
        t = time(4.3)
        y = sum(v*np.sin(PI2*freq*r*t)*np.exp(-d*t)
                for r, v, d in [(1, 1, 1.36), (1.004,.24,1.57), (2.006,.47,1.96),
                                 (2.72,.24,2.55), (4.12,.19,3.2), (5.87,.13,5)])
    return y * np.minimum(1, 580*t) * np.clip((t[-1]-t)/.027, 0, 1)


class Score:
    def __init__(self, root, bpm, beats, subdivisions, bars, seed):
        self.root = root
        self.rng = np.random.default_rng(seed)
        self.bar = 60 * beats / bpm
        self.step = self.bar / subdivisions
        self.subdivisions = subdivisions
        self.mix = np.zeros((2, round(SR*self.bar*bars)), dtype=np.float32)
        self.bank = {}

    def note(self, bar, step, kind, pitch_offset, vol, pan, duration=1, slide=0):
        freq = hz(self.root + pitch_offset)
        if kind in ("gu","ban","cha"):
            freq = pitch_offset
        if kind in ("xiao","dizi","huqin","sheng"):
            y = winds(self.rng, freq * self.rng.uniform(.999,1.001), duration*self.step, kind, slide)
        else:
            key = (kind, freq, int(self.rng.integers(2)))
            if key not in self.bank:
                if kind in ("qin", "zheng", "pipa"):
                    take = strings(self.rng, freq, kind)
                else:
                    take = percussion(self.rng, kind, freq)
                self.bank[key] = take.astype(np.float32)
            y = self.bank[key]
        start = round((bar*self.bar + step*self.step + self.rng.normal(0,.006))*SR)
        level = vol * self.rng.uniform(.89,1.08)
        # Wrap tails across bar zero so loop boundaries have identical ambience.
        for ch, side in enumerate((-1,1)):
            pos = (start + round(SR*.00028*side*-pan)) % self.mix.shape[1]
            n = min(self.mix.shape[1]-pos,len(y))
            gain = level * np.sqrt(1 + side*pan)
            self.mix[ch,pos:pos+n] += gain*y[:n]
            if n < len(y):
                self.mix[ch,:len(y)-n] += gain*y[n:]

    def melody(self, bar, line, voice, volume, pan, transpose=0, delay=0):
        assert len(line) == self.subdivisions, (bar,line)
        prev = None
        for match in re.finditer("[1-7a-gA-G]-*",line):
            s, end = match.span()
            p = pitch(line[s]) + transpose
            slide = self.rng.uniform(-.5,-.11)
            if voice == "huqin" and prev is not None:
                slide = np.clip(prev - p,-3,3)
            elif voice == "xiao" and s == 0 and bar % 2 == 0:
                slide = -1.1
            prev = p
            duration = (end-s)*.88
            accent = 1 if end-s > 1 else .84
            self.note(bar,s+delay,voice,p,volume*accent,pan,duration,slide)

    def chord(self, bar, chord, strength, beats):
        for i in (1,2,3):
            self.note(bar,i*.04,"sheng",chord[i],strength*(1 if i == 2 else .74),(-.44,.16,.55)[i-1], beats-.27, -.04)


def yongle():
    # D gong, expansive four-beat march. Bells call, sheng answers in open fifths.
    s = Score(62,84,4,8,32,1409)
    tune = """
        1--2356- 5---3-2- 3-536-5- 2----.ef
        1-235-3- 2-36--53 2-12-3e- 1-----..
        5--6A--B A-65--3- 6-A6532- 5----.35
        6-ACB-A- 5-356--3 2-35-321 2---..ef
        3--2f-e- 1--2--3- 2-1f-123 5----.36
        A--BCA65 6-5-3-23 5--32-1f e---ef12
        1--2356- 5--356A- B-A65-32 5----.56
        A-65-321 2-356-53 2-12-3e- 1----...
    """.split()
    changes = "15251651166561556321562515251651"
    assert len(changes) == len(tune)
    for b,line in enumerate(tune):
        c = CHORDS[changes[b]]
        swell = (1,.95,.72,1.04)[b//8]
        s.chord(b,c,.10*swell,8)
        s.note(b,0,"qin",c[0],.78,-.07)
        s.note(b,4,"qin",c[1],.54,-.24)
        for j,i in enumerate(([2,3,4,3],[1,3,4,2],[2,4,3,4])[b%3]):
            s.note(b,.05+j*2,"zheng",c[i],.41*swell,.48)
        if b%2 == 0 or b >= 24:
            s.note(b,0,"bell",c[2]+12,.19,-.35)
        if b%4==3:
            for i in range(4):
                s.note(b,6+i*.43,"zheng",c[1+i],.42,.24)
        if not 16<=b<20:
            s.note(b,0,"gu",76,.34,0)
            s.note(b,4,"gu",98,.18,.18)
            if b%4==3:
                s.note(b,7,"gu",118,.24,-.14)
                s.note(b,7.5,"gu",95,.27,.15)
            if b%8==0:
                s.note(b,0,"cha",1,.10,.45)
        s.melody(b,line,"xiao" if b<8 or 16<=b<20 else "dizi",.29,-.08)
        if 8<=b<16 or b>=24:
            s.melody(b,line,"huqin",.13,.29,-12,.038)
        elif b%2 == 1:
            s.melody(b,line,"zheng",.36,.08,0,.17)
    return s


def hongzhi():
    # E yu over a G-gong scale. A slow boat rhythm and open rests in 6/8.
    s = Score(67,132,6,12,32,1490)
    tune = """
        f---1-2--1-- e-----...ef- 1-2-3---21f- f--------...
        ..e-f-1--2-1 3----21-e--- d--ef-1-2-1- f------...ef
        1---2-3-5--3 2--1--f---e- 1--2-1f-e-f- e-------..ef
        1-3-5---3-2- 6----53-2-1- 2--1f-e--d-e f-------....
        3----2-1f-e- f---1-23--5- 3---21f---1- 2-----...123
        5---6-5--32- 3----21---f- e--f1-2--1-e f-------..ef
        1-2-3---5-3- 2--1--f---e- 1---f-e-f-1- 2------...23
        5-3-2-1--f-- 3---2-1-ef1- 2--1f-e--1-e f-------....
    """.split()
    changes="65161256161516563612515616121656"
    assert len(changes) == len(tune)
    for b,line in enumerate(tune):
        c = CHORDS[changes[b]]
        s.note(b,0,"qin",c[0],.78,-.15)
        for offset,k,v in [(2,1,.54),(4,2,.51),(6,3,.58),(10,2,.33)]:
            if b%4==3 and offset>6: continue
            s.note(b,offset,"qin",c[k],v,-.4)
        if b%2==0:
            s.note(b,6.06,"zheng",c[4],.29,.36)
        if b%4==1:
            for i in range(4):
                s.note(b,8+i*.7,"zheng",c[4-i],.26,.49)
        if 8<=b<16 or 20<=b<28:
            s.chord(b,c,.056,12)
        if 16<=b<24:
            s.melody(b,line,"huqin",.194,.19,-12)
            if b%2==1:
                s.melody(b,line,"zheng",.33,-.21)
        elif b<4:
            s.melody(b,line,"zheng",.64,.16)
        else:
            s.melody(b,line,"xiao",.24,-.06,-12)
            if b>=24:
                s.melody(b,line,"zheng",.28,.36,0,.052)
    return s


def wanli():
    # C gong, ornamented pipa rolls and syncopated clappers in a lively 2/4.
    s=Score(60,112,4,8,40,1573)
    tune="""
        356A-653 5-321-23 6-532356 A--65--.
        3-56A-BC B-A65-32 3563-2e2 1-----..
        1-23-5-3 23-21-f- 1-356-53 2--3-5-.
        6-ACB-A6 5-326-53 2356-532 1----.12
        3--5-623 5-35A--6 3-21-f12 5----.56
        A-BC-A65 6-53-2-3 5321-f1e 2--3-5-6
        A-65-356 A--BC-BA 65-36-53 2---.123
        5--36-5- 3-2-1-f- 2356-532 1----.12
        356A-653 5-321-23 6-532356 A--65--.
        C-BA65-3 5-326-53 2356-532 1-----..
    """.split()
    changes="1521665116256156363516151625165115211651"
    assert len(changes) == len(tune)
    for b,line in enumerate(tune):
        c = CHORDS[changes[b]]
        s.note(b,0,"zheng",c[0],.87,-.18)
        s.note(b,4,"qin",c[1],.62,-.12)
        for x,i in enumerate(([1,3,4,2,1,2,3,4],[2,1,3,4,2,4,3,2])[b%2]):
            if b%4==3 and x>4: break
            if x%2==0 and 16<=b<24: continue
            s.note(b,x,"pipa",c[i],.47 if x%2 else .32,.49)
        if b%4==3:
            for i in range(8):
                s.note(b,5+i*.33,"pipa",c[3],.37-.021*i,.31)
        if b%8==0:
            s.note(b,0,"bell",c[3]+12,.097,-.49)
        if b<16 or b>=24:
            s.note(b,0,"gu",109,.18,0)
            s.note(b,3,"gu",138,.093,.15)
            s.note(b,4,"gu",97,.17,-.12)
            for i in ([2,6] if b%2==0 else [2,5,6.5]):
                s.note(b,i,"ban",875 if i==2 else 1100,.092,-.32)
        if b in (0,8,16,24,32,36):
            s.note(b,0,"cha",1,.094,.25)
        if 8<=b<16 or b>=24:
            s.chord(b,c,.067,8)
        if b<8 or 16<=b<24:
            s.melody(b,line,"pipa",.84,-.14)
            s.melody(b,line,"zheng",.55,-.25,0,.035)
        else:
            s.melody(b,line,"dizi",.224,-.05)
            if b>=32:
                s.melody(b,line,"pipa",.54,-.25)
    return s


def room(s, size):
    # Wrap the reverb tail for a periodic steady state at the loop seam.
    for ch in range(2):
        dry=s.mix[ch]
        t=time(size*1.45)
        ir=noise(s.rng,len(t),130,6200)*np.exp(-6.9*t/size)
        ir[:660]=0
        ir*=.32/np.linalg.norm(ir)
        wet=signal.oaconvolve(dry,ir.astype(np.float32))
        wet[:len(ir)-1]+=wet[len(dry):]
        s.mix[ch]+=wet[:len(dry)]
    y=s.mix.copy()
    for i,d in enumerate((.032,.067,.092)):
        y+=np.roll(s.mix[::-1],round(SR*d),axis=1)*(.106-.024*i)
    sos=signal.butter(2,[47,11000],fs=SR,btype="bandpass",output="sos")
    y=signal.sosfilt(sos,np.tile(y,(1,2)),axis=1)[:,len(y[0]):]
    return y.T


def run(ffargs, raw=None):
    return subprocess.run([FF,"-hide_banner","-nostdin",*ffargs],input=raw,capture_output=True,check=True)


def loudness(raw):
    res=run(["-f","f32le","-ar",str(SR),"-ac","2","-i","pipe:0","-af","ebur128","-f","null","-"],raw)
    return float(re.findall(r"I:\s+(-?\d+\.\d+) LUFS",res.stderr.decode())[-1])


def render(name, composer, title, size):
    print("Scoring", name, flush=True)
    y=room(composer(),size)
    y=np.tanh(.23*y/np.sqrt(np.mean(y*y)))
    y*=min(10**((-19-loudness(y.astype("<f").tobytes()))/20),.87/abs(y).max())
    path=OUT/(name+".ogg")
    run(["-loglevel","error","-y","-f","f32le","-ar",str(SR),"-ac","2","-i","pipe:0",
         "-c:a","libvorbis","-q:a","5","-metadata","title="+title,"-metadata","artist=Ming Looms",str(path)],
        y.astype("<f").tobytes())
    raw=run(["-loglevel","error","-i",str(path),"-f","f32le","pipe:1"]).stdout
    z=np.frombuffer(raw,dtype="<f").reshape(-1,2)
    jump=abs(z[0]-z[-1]).max()
    q=np.quantile(abs(np.diff(z,axis=0)),.999)
    print(f"{name} {len(z)/SR:.3f}s {loudness(raw):.1f} LUFS peak {20*np.log10(abs(z).max()):.2f}dBFS "
          f"seam delta {jump:.4f}, p99.9 delta {q:.4f}",flush=True)
    assert len(z)==len(y) and abs(z).max()<.97 and jump<q


if __name__=="__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    tracks={"yongle":(yongle,"永乐 · 朝阙鸣钟",2.9),
            "hongzhi":(hongzhi,"弘治 · 溪桥晚渡",2.55),
            "wanli":(wanli,"万历 · 灯市织金",1.77)}
    for name in sys.argv[1:] or tracks:
        render(name,*tracks[name])
