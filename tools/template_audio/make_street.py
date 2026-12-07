"""Streets Alive template sounds (synthesised, original):
  python3 make_street.py [assets/audio] [only]

street/accordion  an original musette waltz on a street accordion (C, G7, F, C ...), mono, looped
street/wings      a few pigeons taking off together: wing claps, a rush of air
street/squeak     a rat's squeak and a scrabble of claws
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_ambience import RATE, band, coloured, place, write_ogg  # noqa: E402


def _reed(freq, dur, rng):
    """One accordion note: two reeds a little apart (the musette's beat), the bellows' swell."""
    m = int(dur * RATE)
    tt = np.arange(m) / RATE
    tone = np.zeros(m)
    for detune in (0.0, 2.6):
        f = freq + detune
        phase = 2 * np.pi * f * tt + rng.uniform(0, 6.28)
        # a reed: bright, odd and even harmonics falling off
        tone += sum((0.9 / k) * np.sin(k * phase) for k in range(1, 9))
    env = np.minimum(tt / 0.03, 1.0) * np.minimum((dur - tt) / 0.05, 1.0).clip(0, 1) * (0.85 + 0.15 * np.sin(np.pi * tt / dur))
    return band(tone * env, lo=180, hi=3600, circular=False)


def accordion():
    bpm = 150.0  # a waltz: three beats a bar
    beat = 60.0 / bpm
    hz = lambda midi: 440.0 * 2 ** ((midi - 69) / 12.0)  # noqa: E731
    # an original tune over C, G7, G7, C / C7, F, G7, C, twice with a turn at the end
    changes = [(48, [60, 64, 67]), (43, [59, 62, 65]), (43, [59, 62, 65]), (48, [60, 64, 67]),
               (48, [58, 64, 67]), (41, [60, 65, 69]), (43, [59, 62, 65]), (48, [60, 64, 67])] * 2
    tune = [[76, 74, 72], [71, 74, 77], [76, 74, 71], [72, 0, 0],
            [79, 77, 76], [77, 72, 69], [74, 76, 74], [72, 0, 67],
            [76, 77, 79], [77, 74, 71], [74, 77, 79], [76, 72, 0],
            [70, 72, 76], [77, 81, 79], [77, 76, 74], [72, 0, 0]]
    bars = len(changes)
    n = int(bars * 3 * beat * RATE) + RATE
    out = np.zeros(n)
    rng = np.random.default_rng(1932101)
    for b, (root, chord) in enumerate(changes):
        t0 = b * 3 * beat
        # the left hand: the bass button on one, the chord on two and three
        place(out, _reed(hz(root), beat * 0.9, rng) * 0.32, t0 * RATE)
        for k in (1, 2):
            for c in chord:
                place(out, _reed(hz(c), beat * 0.5, rng) * 0.09, (t0 + k * beat) * RATE)
        # the right hand: the tune, a note a beat (held on through a rest)
        notes = tune[b]
        for k, note in enumerate(notes):
            if note == 0:
                continue
            held = 1
            while k + held < 3 and notes[k + held] == 0:
                held += 1
            dur = held * beat * 0.95
            swing = rng.uniform(-0.008, 0.008)
            place(out, _reed(hz(note), dur, rng) * 0.24, (t0 + k * beat + swing) * RATE)
    loop = int(bars * 3 * beat * RATE)
    out[:n - loop] += out[loop:]  # the last note's tail over the start: a seamless loop
    out = out[:loop]
    street = band(coloured(loop, 1.0), lo=150, hi=1800) * 0.01  # the open air round him
    return out + street


def wings():
    n = int(1.1 * RATE)
    out = np.zeros(n)
    rng = np.random.default_rng(1932102)
    for bird in range(5):
        start = rng.uniform(0.0, 0.25)
        rate = rng.uniform(9.0, 12.0)
        for k in range(int(rng.uniform(5, 9))):
            m = int(0.045 * RATE)
            tt = np.arange(m) / RATE
            clap = band(rng.standard_normal(m), lo=500, hi=5000, circular=False) * np.exp(-tt / 0.012)
            place(out, clap * rng.uniform(0.4, 0.8) * (1.0 - k * 0.07), (start + k / rate) * RATE)
    tt = np.arange(n) / RATE
    rush = band(rng.standard_normal(n), lo=300, hi=2500, circular=False) * np.sin(np.pi * np.minimum(tt / 1.1, 1.0)) * 0.12
    return out + rush


def squeak():
    n = int(0.6 * RATE)
    out = np.zeros(n)
    rng = np.random.default_rng(1932103)
    for at, f0 in ((0.02, 3600.0), (0.16, 4100.0)):
        m = int(0.07 * RATE)
        tt = np.arange(m) / RATE
        f = f0 + 900 * np.sin(np.pi * tt / 0.07)
        tone = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.sin(np.pi * tt / 0.07) ** 2
        place(out, tone * 0.35, at * RATE)
    for k in range(14):  # claws on the cobbles
        m = int(0.008 * RATE)
        tick = band(rng.standard_normal(m), lo=2000, hi=8000, circular=False)
        place(out, tick * rng.uniform(0.1, 0.3), (0.25 + k * 0.022 + rng.uniform(0, 0.006)) * RATE)
    return out


MAKERS = {
    "street/accordion": (accordion, 0.5),
    "street/wings": (wings, 0.6),
    "street/squeak": (squeak, 0.5),
}


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
    only = sys.argv[2] if len(sys.argv) > 2 else ""
    for logical, (fn, peak) in MAKERS.items():
        if only and logical != only:
            continue
        write_ogg(os.path.join(root, os.path.dirname(logical), "template_" + os.path.basename(logical) + ".ogg"), [fn()], peak)


if __name__ == "__main__":
    main()
