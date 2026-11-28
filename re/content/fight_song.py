#!/usr/bin/env python3
"""The second fight tune (user 2026-11-13: industrial, in the spirit of late-1980s Ministry and Head of David;
the fights' beat, so it keeps the starter's call; composed and tracked here, an original). A 15-sample
Soundtracker module as the game's replayer plays it (content/music_lab.py renders it), at the fights'
tempo: rows of 3 and 4 ticks in turn (F effects on channel 0, as music_lab.py's swing: a 16th 2 rows, 7
ticks, a beat 28: starter.i ST_BEAT), 64 rows two bars.

Its own samples, made here (8-bit, after the 4 bytes music_start clears; to fit where song 1's popsnare2 and
bassdrum1 lie, 5,100 bytes, swapped in for the fights that play it): a drum machine's kick and gated snare,
a palm-muted chug and a sustained power chord (two strings a fifth apart, a distortion pedal, an amp's clip,
a 4 x 12 cabinet; the chord a seamless loop: built periodic), a struck metal clank (a bar's inharmonic modes),
a synth bass (one cycle). Borrowed, resident in a fight already: the game's hi-hat (hihat2), strings6's loop
(a drone), song 1's fights' lead (korgstring an octave up).

Channels: 0 the drum machine (kick, snare; the swing's F effects), 1 the guitar, 2 hi-hat and metal, 3 bass,
drone or lead.

usage: fight_song.py OUT.ust [--mod OUT.mod] [--wav OUT.wav] [--seconds N] [--solo chN]"""
import os
import struct
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import music_lab as ml                                    # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
ORIG = os.path.join(HERE, '..', 'orig_game_0800.bin')
CLOCK = 3546895
NATIVE = CLOCK / 428                                      # (a sample's rate played at C-2: 8,287 Hz)
OS = 8
RNG = np.random.default_rng(1988)


# ---- tools -----------------------------------------------------------------------------------------------
def spectral(x, fs, gain):
    """x filtered by a gain curve (a function of Hz), circularly (a loop stays a loop)."""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / fs)
    return np.fft.irfft(X * gain(f), len(x))


def hp(fc, order=2):
    return lambda f: 1 / np.sqrt(1 + (fc / np.maximum(f, 1e-3)) ** (2 * order))


def lp(fc, order=2):
    return lambda f: 1 / np.sqrt(1 + (f / fc) ** (2 * order))


def peak(fc, db, width):
    return lambda f: 10 ** (db / 20 * np.exp(-0.5 * (np.log2(np.maximum(f, 1) / fc) / width) ** 2))


def chain(*gs):
    return lambda f: np.prod([g(f) for g in gs], axis=0)


CAB = chain(hp(85, 2), peak(120, 3, 0.4), peak(480, -5, 0.6), peak(1800, 6, 0.5), peak(3000, 2, 0.4),
            lp(3600, 4))                                  # (a closed 4 x 12: its thump, scoop, presence)


def pedal(x, gain, bias=0.12):
    """A distortion pedal into an amp: hard-kneed, a little asymmetric (even harmonics)."""
    x = gain * x / (np.abs(x).max() + 1e-9)
    y = x / (1 + np.abs(x) ** 3) ** (1 / 3)
    y = np.tanh(2.5 * (y + bias)) - np.tanh(2.5 * bias)
    return y


def down(x, factor):
    """To the native rate: its spectrum cut below the new Nyquist (x periodic or padded)."""
    n = len(x) // factor
    X = np.fft.rfft(x)[:n // 2 + 1]
    X[-1] = 0
    return np.fft.irfft(X, n) / factor


def to8(x, peak_=118, pad=True):
    x = x / (np.abs(x).max() + 1e-9) * peak_
    b = np.clip(np.round(x), -127, 127).astype(np.int8)
    if len(b) % 2:
        b = b[:-1]
    return (bytes(4) if pad else b'') + b.tobytes()


def saw_partials(n, cycles, kmax, phase_seed):
    """A saw's partials as bins: `cycles` periods in n samples, harmonics up to kmax."""
    X = np.zeros(n // 2 + 1, complex)
    r = np.random.default_rng(phase_seed)
    for k in range(1, kmax + 1):
        b = k * cycles
        if b >= len(X) - 1:
            break
        X[b] += (1 / k) * np.exp(1j * r.uniform(0, 2 * np.pi))
    return X


# ---- the samples (each: bytes, repeat start, repeat length in bytes; volume) ----------------------------
def power_chord_loop(length=256):
    """The held chord (the slow section, the dives): the open chord as guitar_hit's, one take (a loop cannot
    hold two takes beating), rendered long, its sustain's two root periods (256 bytes) taken a quarter second
    in and their seam cross-faded into the period before: a loop."""
    fs = NATIVE * OS
    n = int(0.4 * fs)
    rng = np.random.default_rng(1990)
    x = np.zeros(n)
    for ratio, amp in ((1, 1.0), (1.5, 0.85), (2, 0.5)):
        per = 128 * OS / ratio
        st = ks(per, n, np.exp(-1 / (0.8 * fs / per)), rng, 0.13)
        x += amp * st / (np.abs(st).max() + 1e-9)
    y = amp_chain(x, fs, n)
    y = spectral(np.concatenate([y, np.zeros(n)]), fs, lp(1700, 2))[:n]   # (darker: held, a static
    s = down(np.concatenate([y, np.zeros(-len(y) % OS)]), OS)             # spectrum buzzes, user)
    at, L, xf = 2048, 256, 64
    body = s[at:at + L].copy()
    tt = np.linspace(0, 1, xf)
    body[-xf:] = body[-xf:] * (1 - tt) + s[at - xf:at] * tt
    if length != L:                                      # (retuned: the loop resampled, periodic, to `length`
        X = np.fft.rfft(body)                            # bytes: 254 is 13.6 cents up)
        Y = np.zeros(length // 2 + 1, complex)
        m = min(len(X), len(Y)) - 1
        Y[:m] = X[:m]
        body = np.fft.irfft(Y, length) * length / L
    return to8(body, 112), 4, length


def ks(period, n, decay, rng, pick=0.15):
    """A plucked string (Karplus-Strong): the string pulled to a triangle at the pick's place, in a delay of
    `period` samples (fractional: interpolated; the loop's average's half sample taken off), losing `decay`
    a period, its highs a little faster (the average)."""
    P = period - 0.5
    Pi, fr = int(P), P - int(P)
    y = np.zeros(n)
    k = np.arange(Pi) / Pi                                # (the pick's shape: the string pulled to a
    tri = np.where(k < pick, k / pick, (1 - k) / (1 - pick))   # triangle at its place, tonal at once, a
    y[:Pi] = tri - tri.mean() + 0.08 * rng.uniform(-1, 1, Pi)  # little noise: the plectrum's scrape)
    g = decay * 0.5
    for i in range(Pi + 2, n):
        a = y[i - Pi] * (1 - fr) + y[i - Pi - 1] * fr
        b = y[i - Pi - 1] * (1 - fr) + y[i - Pi - 2] * fr
        y[i] = g * (a + b)
    return y


CAB2 = chain(hp(80, 2), peak(115, 6, 0.5), peak(430, -6, 0.7), peak(2100, 5, 0.6), lp(3700, 4))


def amp_chain(x, fs, n):
    """The rig: tight (the lows cut before the clip, a mid push), a high-gain stage, an amp's asymmetric
    stage, the 4 x 12 (CAB2)."""
    pad = lambda v: np.concatenate([v, np.zeros(len(v))])
    x = spectral(pad(x), fs, chain(hp(280, 1), peak(1000, 6, 1.0)))[:n]
    x = x / (np.abs(x[int(0.004 * fs):]).max() + 1e-9)
    y = np.tanh(22 * x)
    y = spectral(pad(y), fs, lp(5500, 1))[:n]
    y = np.tanh(2.5 * (y + 0.12)) - np.tanh(0.3)
    return spectral(pad(y), fs, CAB2)[:n]


def guitar_hit(open_, cents=0.0):
    """A power chord on C (C at C-2: the root's period 128 native samples; played at E-2 it is E5): root,
    fifth and octave, each a plucked string, two takes a few cents apart and 3 ms apart (a double-tracked
    wall); palm-muted (dark, short: a chug) or open (an accent); a tight two-stage high gain (the lows cut
    before the clip, a mid push), a 4 x 12's thump, scoop and presence. Muted 0.10 s, open 0.14 s."""
    fs = NATIVE * OS
    dur = 0.14 if open_ else 0.10
    n = int(dur * fs)
    tau = 0.45 if open_ else 0.055                        # (the string's decay: a palm on it, or free)
    x = np.zeros(n)
    rng = np.random.default_rng(1988 if open_ else 1989)
    for take, (det, lag) in enumerate(((1.0, 0), (1.0035, int(0.003 * fs)))):
        for ratio, amp in ((1, 1.0), (1.5, 0.85), (2, 0.5)):
            per = 128 * OS / ratio * det / 2 ** (cents / 1200)
            f0 = fs / per
            dec = np.exp(-1 / (tau * f0))
            st = ks(per, n - lag, dec, rng, 0.12 + 0.05 * take)
            x[lag:] += amp * st / (np.abs(st).max() + 1e-9)
    t = np.arange(n) / fs
    pad = lambda v: np.concatenate([v, np.zeros(len(v))])
    if not open_:
        x = spectral(pad(x), fs, lp(900, 2))[:n]          # (the palm: the highs damped)
    y = amp_chain(x, fs, n)
    y = y * np.clip((dur - t) / (0.02 if open_ else 0.012), 0, 1) * (1 - np.exp(-t / 0.0008))
    s = down(np.concatenate([y, np.zeros(-len(y) % OS)]), OS)
    return to8(s, 122), 0, 2


def chug(cents=0.0):
    return guitar_hit(False, cents)


def open_hit(cents=0.0):
    return guitar_hit(True, cents)


def kick():
    """A drum machine's kick, overdriven: a sine falling 160 -> 46 Hz, a click; 0.14 s."""
    fs = NATIVE * OS
    dur = 0.115
    t = np.arange(int(dur * fs)) / fs
    f = 46 + 114 * np.exp(-t / 0.025)
    ph = 2 * np.pi * np.cumsum(f) / fs
    x = np.sin(ph) * np.exp(-t / 0.075)
    x += RNG.uniform(-1, 1, len(t)) * np.exp(-t / 0.0015) * 0.5
    x = np.tanh(3.2 * x)
    x *= np.clip((dur - t) / 0.02, 0, 1)
    x = spectral(np.concatenate([x, np.zeros(len(x))]), fs, lp(3000, 2))[:len(t)]
    s = down(np.concatenate([x, np.zeros(-len(x) % OS)]), OS)
    return to8(s, 124), 0, 2


def snare():
    """A gated snare: the shell's two modes, the wires' noise, a room's tail cut dead (the gate); 0.125 s."""
    fs = NATIVE * OS
    dur = 0.11
    t = np.arange(int(dur * fs)) / fs
    body = (np.sin(2 * np.pi * 185 * t) + 0.6 * np.sin(2 * np.pi * 330 * t)) * np.exp(-t / 0.03)
    wires = RNG.uniform(-1, 1, len(t))
    wires = spectral(wires, fs, chain(hp(900, 2), lp(3800, 2))) * 3
    room = wires * 0.35 * np.exp(-t / 0.4)
    x = 0.9 * body + wires * np.exp(-t / 0.045) + room
    x = np.tanh(2.2 * x / np.abs(x).max())
    x *= np.clip((dur - t) / 0.006, 0, 1)                                          # (the gate)
    s = down(np.concatenate([x, np.zeros(-len(x) % OS)]), OS)
    return to8(s, 122), 0, 2


def metal():
    """A struck steel bar (free-free modes: 1, 2.756, 5.404, 8.933), ring-modulated a little (an anvil's
    clang), a strike's noise; C at C-2 (259 Hz); 0.15 s."""
    fs = NATIVE * OS
    dur = 0.10
    t = np.arange(int(dur * fs)) / fs
    f0 = NATIVE / 32
    x = np.zeros_like(t)
    for r, a, d in ((1, 1.0, 0.09), (2.756, 0.8, 0.06), (5.404, 0.55, 0.04), (8.933, 0.35, 0.025),
                    (13.34, 0.2, 0.015)):
        x += a * np.sin(2 * np.pi * f0 * r * t + RNG.uniform(0, 6.28)) * np.exp(-t / d)
    x *= 1 + 0.5 * np.sin(2 * np.pi * f0 * 1.41 * t)
    x += RNG.uniform(-1, 1, len(t)) * np.exp(-t / 0.004) * 0.7
    x = np.tanh(1.8 * x / np.abs(x).max())
    x *= np.clip((dur - t) / 0.03, 0, 1)
    x = spectral(np.concatenate([x, np.zeros(len(x))]), fs, lp(3600, 3))[:len(t)]
    s = down(np.concatenate([x, np.zeros(-len(x) % OS)]), OS)
    return to8(s, 120), 0, 2


def bass(length=128):
    """A synth bass, one cycle of 128 (C at C-2: 64.7 Hz; E-1 plays E1): a saw and a square, low-passed,
    driven a little."""
    n = 128 * OS
    X = saw_partials(n, 1, 120, 7)
    sq = np.zeros(n // 2 + 1, complex)
    for k in range(1, 120, 2):
        sq[k] = (1 / k) * -1j
    x = np.fft.irfft(X + 0.6 * sq, n)
    x = spectral(x, NATIVE * OS, lp(2000, 2))           # (bright enough for a TV's speaker: its growl)
    x = np.tanh(3.0 * x / np.abs(x).max())
    s = down(x, OS)
    if length != 128:                                    # (retuned: the cycle resampled, periodic: 126 is 27
        X = np.fft.rfft(s)                               # cents up, the guitar's retuning within 9)
        Y = np.zeros(length // 2 + 1, complex)
        m = min(len(X), len(Y)) - 1
        Y[:m] = X[:m]
        s = np.fft.irfft(Y, length) * length / 128
    return to8(s, 110), 4, length


def resident():
    """The game's own, resident in a fight: hihat2, strings6's loop, the fights' lead (song1.py)."""
    img = open(ORIG, 'rb').read()
    at = lambda a, n: img[a - 0x800:a - 0x800 + n]
    hihat = bytes(4) + at(0x135a8 + 6500, 2000)[4:]
    s6 = at(0x6254 + 1972 - 4, 4 + 3317 * 2)
    sys.path.insert(0, HERE)
    import song1
    korg = song1.lead(at(0xadb8, 4000))
    return {'hihat': (hihat, 0, 2), 'strings6': (bytes(4) + s6[4:], 4, 3317 * 2),
            'korg': (korg, 4, len(korg) - 4)}


# ---- the score -------------------------------------------------------------------------------------------
SLOTS = ['kick', 'snare', 'chug', 'open', 'chord', 'metal', 'bass', 'hihat', 'strings6', 'korg']
VOL = {'kick': 64, 'snare': 60, 'chug': 64, 'open': 64, 'chord': 26, 'metal': 44, 'bass': 50, 'hihat': 30,
       'strings6': 34, 'korg': 40}
S = {k: i + 1 for i, k in enumerate(SLOTS)}


def per(note):
    """'E-2' -> its period (the replayer's table, C-1 .. B-3)."""
    i = ml.NN.index(note[:2]) + 12 * (int(note[2]) - 1)
    return ml.PER[i]


class Track:
    """64 rows of one channel: (period, sample, effect, parameter)."""

    def __init__(self):
        self.rows = [[0, 0, 0, 0] for _ in range(64)]

    def at(self, row, note=None, smp=None, eff=0, prm=0):
        r = self.rows[row]
        if note:
            r[0] = per(note)
        if smp:
            r[1] = S[smp]
        if eff or prm:
            r[2], r[3] = eff, prm
        return self

    def key(self):
        return tuple(tuple(r) for r in self.rows)


def sixteenths(track, bar, pattern, fn):
    """A bar's 16 sixteenths from a string (one character each): fn(track, row, char)."""
    for i, c in enumerate(pattern.replace(' ', '')):
        if c != '.':
            fn(track, 32 * bar + 2 * i, c)


# drums (channel 0): k kick, K kick accented, s snare, t/T/f toms (the kick pitched up), r a snare roll's hit
def drums(bars, fill=None):
    t = Track()
    for b, pat in enumerate(bars):
        def hit(tr, row, c):
            if c in 'kK':
                tr.at(row, 'A-1', 'kick')
                if c == 'k':
                    t.rows[row][2:] = [0xC, 54]
            elif c == 's':
                tr.at(row, 'D-2', 'snare')
            elif c == 'S':
                tr.at(row, 'C-2', 'snare')
            elif c in 'tTf':
                tr.at(row, {'t': 'E-2', 'T': 'C-2', 'f': 'A-1'}[c], 'kick')
        sixteenths(t, b, pat, hit)
    return t


def roll(t, start, end, notes):
    """A snare roll from row start to end (every row), rising through notes, louder."""
    n = end - start
    for i in range(n):
        t.at(start + i, notes[min(len(notes) - 1, i * len(notes) // n)], 'snare', 0xC, 24 + 40 * i // n)
    return t


# guitar (channel 1): c a chug (palm-muted) on E, C one accented; O the open chord (an accent) on E; other
# letters the chord's root: lower case muted, upper case open (G, F, H F#, A A#1, B, D, E)
CH = {'E': 'E-2', 'F': 'F-2', 'G': 'G-2', 'A': 'A#1', 'B': 'B-1', 'D': 'D-2', 'H': 'F#2', 'J': 'C-2'}


def guitar(bars):
    t = Track()
    for b, pat in enumerate(bars):
        def hit(tr, row, c):
            if c in 'cC':
                tr.at(row, 'E-2', 'chug', 0xC, 56 if c == 'C' else 42)
            elif c == 'O':
                tr.at(row, 'E-2', 'open', 0xC, 54)
            elif c.upper() in CH and c.islower():
                tr.at(row, CH[c.upper()], 'chug', 0xC, 48)
            elif c in CH:
                tr.at(row, CH[c], 'open', 0xC, 52)
        sixteenths(t, b, pat, hit)
    return t


def sustain(t, row, note, fade=1, dive=0, vol=None):
    """A held power chord: its fade (D), or a dive (pitch down, effect 2)."""
    t.at(row, note, 'chord', 2 if dive else 0xD, dive if dive else fade)
    if vol:
        t.rows[row][2:] = [0xC, vol]
    return t


def held(t, row, note, rows, vol=52, fade=1, slide=None, slide_rows=4, slide_ticks=2.5):
    """A long chord with these samples (user 2026-11-13): the open hit (its attack), then on the next row
    (60-80 ms: the hit, played above C-2, ends before the next 16th) the held loop at the same root, at its
    sample's volume (the chord's VOL: about 0.8 of the hit's, the loop being the louder), fading (D on every
    row: a slide lasts its row), silenced after `rows`; or its last `slide_rows` a pitch slide to `slide` (user 2026-11-13)."""
    t.at(row, note, 'open', 0xC, vol)
    t.at(row + 1, note, 'chord', 0xD, fade)              # (at the chord sample's own volume: C sets Paula's only,
    end = min(64, row + rows)                            # the slides start from the sample's, hkm.s $47a0)
    s0 = end - slide_rows if slide else end
    for r in range(row + 2, s0):
        t.at(r, None, None, 0xD, fade)
    if slide:                                            # (its last rows a slide to `slide`, as a hand along the
        p0, p1 = per(note), per(slide)                   # neck: effect 1 up, 2 down; a slide's row has no fade;
        speed = int(-(-abs(p1 - p0) // (slide_ticks * slide_rows)))   # 2.5 ticks a row slide, rows of 3 and 4;
                                                         # slide_ticks 3 at speed 4)
        for r in range(s0, end):
            t.at(r, None, None, 1 if p1 < p0 else 2, min(0xFF, speed))
    if row + rows < 64:
        t.at(row + rows, None, None, 0xC, 0)
    return t


def bassline(bars, octave='1'):
    t = Track()
    for b, pat in enumerate(bars):
        def hit(tr, row, c):
            if c == '.':
                return
            if c == '-':
                tr.at(row, None, None, 0xC, 0)            # (cut)
            else:
                nm = {'E': 'E-', 'F': 'F-', 'G': 'G-', 'A': 'A#', 'B': 'B-', 'D': 'D-', 'C': 'C-', 'h': 'F#'}[c]
                tr.at(row, nm + (str(int(octave) - 1) if c == 'A' and octave == '2' else octave), 'bass')
                                                         # (A#: under the guitar's low A#, never above it)
        sixteenths(t, b, pat, hit)
    return t


def hats(bars, vol_hi=40, vol_lo=22):
    t = Track()
    for b, pat in enumerate(bars):
        def hit(tr, row, c):
            if c in 'xX':
                tr.at(row, 'C-3', 'hihat', 0xC, vol_hi if c == 'X' else vol_lo)
            elif c in 'mMn':
                tr.at(row, {'m': 'C-2', 'M': 'A#1', 'n': 'D#2'}[c], 'metal', 0xC, 50)
            elif c == 'o':
                tr.at(row, 'G-2', 'metal', 0xC, 36)
        sixteenths(t, b, pat, hit)
    return t


def score():
    """The patterns (each 4 tracks) and the order. It starts with the fight (user 2026-11-13: no intro).
    Riff A: relentless 16th chugs, accents open in 3-3-3-3-2-2 (the kick on them, the snare on 2 and 4)."""
    P = {}
    # the drum machine
    D_main = drums(['K..Ks.K..K..s.K.', 'K..Ks.K..K..s.Ks'])
    D_fill = drums(['K..Ks.K..K..s.K.', 'K..Ks.K..TtTtfTf'])
    D_half = drums(['K......kS.......', 'K..k...kS...TtTf'])
    D_build = drums(['K...K...K...K...', 'K...K...K.K.KKKK'])
    D_C = drums(['K..K..K.s.K.s.K.', 'K..K..K.s.K.sTtT'])
    # the guitar
    G_none = Track().at(0, None, None, 0xC, 0)          # (a held chord silenced)
    G_build = guitar(['c.c.c.c.c.c.c.c.', 'ccccccccccccCCCC'])
    G_A = guitar(['OccOccOccOccOcOc', 'OccOccOccOccGgFf'])
    G_A2 = guitar(['OccOccOccOccOcOc', 'OccOccOccHhGg...'])
    sustain(G_A2, 58, 'A#1', dive=5, vol=48)
    G_B = guitar(['O..cO..cF..fO...', 'J..jJ..jD..dA...'])   # (half time, stomped: hits that decay, no held
                                                                 # chord: its loop buzzed, user)
    G_C = guitar(['O..O..O.ccccF.cc', 'O..O..O.ccccG.hh'])
    G_Bheld = Track()                                    # (a trial: B's chords held two beats, user)
    for row, nt in ((0, 'E-2'), (16, 'F-2'), (32, 'C-2'), (48, 'D-2')):
        held(G_Bheld, row, nt, 16)
    # metal and the hi-hat
    H_main = hats(['XxxxXxxxXxxxXxxx', 'XxxxXxxxXxxxXxm.'])
    H_metal = hats(['XxmxXxxmXxxmXxxx', 'XxmxXxxmXxMxmxo.'])
    H_half = hats(['X...x...X...x...', 'X...x...X...m...'])
    H_break = hats(['m.....m.....n...', 'm.....m...M...n.'])
    H_build = roll(hats(['X.x.X.x.X.x.X.x.', 'X.x.X.x.']), 40, 64,   # (the roll on channel 2: channel 0's
                   ['C-2', 'D-2', 'E-2', 'F-2', 'G-2', 'A-2', 'B-2', 'C-3'])   # effects are the swing's)
    # bass, drone, lead
    B_build = Track().at(0, 'E-1', 'strings6', 0xC, 30).at(56, None, None, 0xC, 0)
    B_A = bassline(['E-.E-.E-.E-.E-E-', 'E-.E-.E-.E-.G-F-'], '2')
    B_A2 = bassline(['E-.E-.E-.E-.E-E-', 'E-.E-.E-.h-G-A...'], '2')
    B_B = bassline(['E.......F...E...', 'C.......D...A...'], '1')
    B_C = bassline(['E-.E-.E-EEEEF-EE', 'E-.E-.E-EEEEG-hh'], '2')
    G_break = Track()                                    # (the lead on the guitar's channel, the bass under
    for row, nt in ((0, 'E-2'), (12, 'G-2'), (16, 'F#2'), (28, 'E-2'), (32, 'D-2'), (40, 'E-2'),
                    (48, 'B-1'), (60, 'C-2')):               # it: not alone, user)
        G_break.at(row, nt, 'korg', 0xC, 40)
    G_break.at(58, None, None, 0xC, 0)
    B_break = bassline(['E.E.E.E.E.E.E.E.', 'D.D.E.E.B.B.B.C.'], '2')

    P['A'] = [D_main, G_A, H_main, B_A]
    P['A2'] = [D_fill, G_A2, H_metal, B_A2]
    P['B'] = [D_half, G_B, H_half, B_B]
    P['break'] = [D_main, G_break, H_break, B_break]
    P['build'] = [D_build, G_build, H_build, B_build]
    P['C'] = [D_C, G_C, H_metal, B_C]
    P['C2'] = [D_fill, G_C, H_main, B_C]
    P['Bheld'] = [D_half, G_Bheld, H_half, B_B]
    order = ['A', 'A', 'A2', 'A', 'B', 'B', 'break', 'build', 'A', 'A2', 'C', 'C2', 'A', 'A2']
    if os.environ.get('ORDER'):                          # (a preview's own order, e.g. ORDER=A,Bheld)
        order = os.environ['ORDER'].split(',')
    return P, order


def swing(t):
    """The fights' tempo on channel 0: rows of 3 and 4 ticks (its other effects lost: drums only)."""
    for r in range(64):
        t.rows[r][2:] = [0xF, 3 if r % 2 == 0 else 4]


def build():
    samples = {'chord': power_chord_loop(), 'chug': chug(), 'open': open_hit(), 'kick': kick(), 'snare': snare(),
               'metal': metal(), 'bass': bass()}
    samples.update(resident())
    P, order = score()
    names = list(dict.fromkeys(order))
    hdr = bytearray(600)
    hdr[:20] = b'hkm fight 2'.ljust(20, b'\0')
    data = []
    for i in range(15):
        h = 20 + 30 * i
        if i < len(SLOTS):
            nm = SLOTS[i]
            raw, rs, rl = samples[nm]
            hdr[h:h + 22] = nm.encode().ljust(22, b'\0')
            hdr[h + 22:h + 30] = struct.pack('>HBBHH', len(raw) // 2, 0, VOL[nm], rs, max(1, rl // 2))
            data.append(raw)
    hdr[470] = len(order)
    hdr[471] = 120
    for i, nm in enumerate(order):
        hdr[472 + i] = names.index(nm)
    pats = bytearray()
    distinct = {}
    for nm in names:
        tracks = [P[nm][c] for c in range(4)]
        t0 = Track()
        t0.rows = [list(r) for r in tracks[0].rows]
        swing(t0)
        tracks[0] = t0
        for c, t in enumerate(tracks):
            distinct.setdefault((c == 0, t.key()), len(distinct))
        for r in range(64):
            for c in range(4):
                p, s, e, q = tracks[c].rows[r]
                pats += bytes([(p >> 8) & 0xF, p & 0xFF, (s << 4) | e, q])
    own = sum(len(samples[k][0]) for k in ('chord', 'chug', 'open', 'kick', 'snare', 'metal', 'bass'))
    return bytes(hdr) + bytes(pats) + b''.join(data), len(distinct), own, len(order)


def to_protracker(mod):
    """The module as a ProTracker .mod (31 samples, M.K.) that plays as the game's replayer does, for a tracker
    (user 2026-11-13: touch-ups): looped samples cut to their loop (Soundtracker plays them from the loop's
    start); Soundtracker's volume slide D is ProTracker's A (D there breaks the pattern); 0, 1, 2, C, F as
    they are; the order's tail zeroed."""
    hdr, npat = mod[:600], max(mod[472:472 + mod[470]]) + 1
    pats = bytearray(mod[600:600 + 1024 * npat])
    for o in range(0, len(pats), 4):
        eff = pats[o + 2] & 0xF
        if eff == 0xD:
            pats[o + 2] = (pats[o + 2] & 0xF0) | 0xA
        elif eff == 0xE:
            sys.exit('to_protracker: effect E (a kept slide) has no ProTracker equal')
    pt, data, at = bytearray(hdr[:20]), b'', 600 + 1024 * npat
    for i in range(31):
        if i >= 15:
            pt += bytes(22) + struct.pack('>HBBHH', 0, 0, 0, 0, 1)
            continue
        h = hdr[20 + 30 * i:50 + 30 * i]
        ln, fine, vol, rs, rl = struct.unpack('>HBBHH', h[22:30])
        raw = mod[at:at + 2 * ln]
        at += 2 * ln
        if rs > 4 and 2 * ln == rs + 2 * rl:               # (a sample that is its start and its loop: the game plays
            rs //= 2                                      # it whole, then its loop, song1.i mt_loop: ProTracker's own
        elif rs:                                          # way, its repeat start in words)
            raw, ln, rs = raw[rs:rs + 2 * rl], rl, 0
        pt += h[:22] + struct.pack('>HBBHH', ln, 0, vol, rs, rl)
        data += raw
    order = bytearray(hdr[472:600])
    order[hdr[470]:] = bytes(128 - hdr[470])
    pt += bytes([hdr[470], hdr[471] if hdr[471] < hdr[470] else 0x7F]) + order + b'M.K.'   # (its restart)
    return bytes(pt) + bytes(pats) + data


def main():
    a = sys.argv[1:]
    mod, ntracks, own, npos = build()
    open(a[0], 'wb').write(mod)
    if '--mod' in a:
        out = a[a.index('--mod') + 1]
        open(out, 'wb').write(to_protracker(mod))
        print(f'{out}: ProTracker (M.K., 31 samples), for a tracker')
    print(f'{a[0]}: {npos} positions, {ntracks} distinct tracks ({ntracks * 256} bytes as tracks), '
          f'its own samples {own} bytes')
    if '--wav' in a:
        song = ml.Song(mod)
        recipe = [f'solo {a[a.index("--solo") + 1]}'] if '--solo' in a else []
        mute, _ = ml.apply(song, recipe)
        sec = float(a[a.index('--seconds') + 1]) if '--seconds' in a else None
        l, r = ml.render(song, mute, sec, ml.FIGHT_HZ)   # (at the game's fight tempo: ctl.i MT_FAST)
        import wave
        pk = max(1.0, np.abs(np.stack([l, r])).max())
        pcm = (np.stack([l, r], axis=1) / pk * 32000).astype('<i2')
        out = a[a.index('--wav') + 1]
        with wave.open(out, 'wb') as w:
            w.setnchannels(2), w.setsampwidth(2), w.setframerate(ml.RATE)
            w.writeframes(pcm.tobytes())
        print(f'{out}: {len(l) / ml.RATE:.1f} s')


if __name__ == '__main__':
    main()
