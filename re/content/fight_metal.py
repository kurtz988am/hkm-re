#!/usr/bin/env python3
"""The fights' second tune from a multitrack source recording (user 2026-11-17: "in three or four tracks, and
then you adapt them to the samples we can use in the game"; "a Ministry/Head of David/Godflesh style"; 32 bars
at the fights' beat, its stems the drums and the riff, guitar and bass as one). A trial: a WAV through the lab's
replayer, not in the game yet.

The user's cut (the same day): "bar_01 and bar_02 go; bar_09 to bar_12 cannot stay like this as they are out of
tune with the previous riff - adjust them and we'll see; bar_13 to bar_24 are excellent; bar_25 to bar_32 are
worth a try". So bars 3-32, 30 bars; 32 here (score(): a tune is whole patterns of 4 bars). Bars 9-12 were 10 to 35 cents sharp in the recording and in C after a riff on E;
here every note is the same sample's, in tune; BKEY=c keeps their notes (C, G, G#, F), BKEY=e (the default)
moves them 4 semitones up onto the first riff's E (E, B, C, A).

Read off the stems row by row (a row a 16th; content/tune_structure.py and the probes of 2026-11-17: each row's
pitch class by its harmonics' sum, struck or held by the rise at its start; the drums' hits sorted by their
spectrum: kicks under 90 Hz, the snare on every bar's rows 4 and 12, no hi-hat), then written out as bars of
16 words, phrases that repeat written once (song 1's place holds about 32 half tracks):
- bars 3-8: 16ths muted on E, an F stab near each bar's end, a run down into the fill; kicks on the 16ths;
- bars 9-12: stabs held between rests;
- bars 13-24: held chords B, G#, D, D with an F at its end, struck on rows 0, 5, 9, 13: four bars, three times;
  a sparser kick and snare;
- bars 25-28: 16ths muted on D with A; bars 29-32 the same without drums, a last chord, a snare fill.
Channel 0 the riff, 3 the drums, 2 empty (the impacts'), 1 (the voices') the high stabs and hi-hats of bars
9-12 and 25-32 (metal_02).

Samples (user: "if you can fit the samples ending in _cut, that's pretty cool"; "we may want to use some of them
as replacements for existing tunes"): cut from the stems at their whole length (content/stem_samples.py's
_cut), in the fight tunes' own slots and at their notes (fight_variation.py NUM), so the remix and the rock
tune can play them too: the kick (bar 13 row 0, 280 ms, at A-1), the snare (bar 13 row 4, 350 ms, at D-2), the
muted guitar (bar 5 row 13, an E, a row long; at E-2 it is E, as fight_song.py's chug: the note names the
pitch), the open chord (bar 13 row 0, a B held 4 rows; at B-1 it is B). --revoice remix|rock: that tune with
the new guitar (and, DRUMS=1, the new kick and snare) in place of its own.

usage: fight_metal.py OUT.ust [--mod OUT.mod] [--wav OUT.wav] [--seconds N] [--solo chN]
       fight_metal.py --revoice remix|rock OUT.wav [--seconds N]
       fight_metal.py --samples   (the new samples' sizes against the slots')"""
import os
import struct
import sys
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fight_rock as fr                                   # noqa: E402
import fight_song as fs                                   # noqa: E402
import fight_variation as fv                              # noqa: E402
import music_lab as ml                                    # noqa: E402

T = fs.Track
LAYER = os.path.join(HERE, '..', 'assets', 'kit', 'music', 'layer')
BPM, SHIFT = 107, 0.24                                    # (the recording's; its hits this part of a row after the grid)
ROW = 60 / BPM / 4
# slot: (stem, bar, row, rows, the note at which it sounds as recorded, its volume, its root's Hz or 0), cut on
# the grid; a pitched one is put in tune: the cents (within 50) that put most of its low energy on its root's
# partials, taken off.
# The user, of metal_02: "the chug sounds too robotic: please use the long chug, even if it means lowering the
# tempo" (build/music_lab/long_b_samples chug_long_cut: bar 2 row 0, two rows; it is 44 cents sharp: tuned.
# Bars 3-7 hold no muted hit that stands alone: the guitar there is one wall, its 16ths barely apart, so a row
# of it played again and again is a machine; the long one wants notes two rows apart). "There's a hat or
# something, which really sounds off, like it's being played backwards": the high stab, cut on the grid at bar
# 9 row 4: its hit is most of a row later, at row 5 (the drums fall silent there: they and the guitar answer
# each other), so the sample swelled in from nothing. ALIGN: a cut from its hit, back from the loudest point
# near its place to the valley before it.
CUTS = {'kick': ('drums', 13, 0, 2.0, 'A-1', 64, 0), 'snare': ('drums', 13, 4, 2.5, 'D-2', 64, 0),
        'chug': ('riff', 2, 0, 2.0, 'E-2', 64, 41.203), 'open': ('riff', 13, 0, 4.0, 'B-1', 64, 61.735),
        'stab': ('riff', 9, 5, 1.5, 'A-2', 64, 0)}
ALIGN = {'stab'}
OFF = 0.0                                                 # (where a tuned sample sits against A = 440, in cents:
                                                          # content/tune3_song.py puts them at -4, between the
                                                          # game's korg, 18 flat, and its funbass, 10 sharp)
# The high stab (user 2026-11-17, of metal_01: bars "9-12 and 25-32 need to be reworked and spiced up a little -
# they feel a little empty"): the recording has a second, high guitar there that the first reading left out: in bars
# 9-12 bright stabs on rows 1, 4, 7, 10 and 12 or 13 over dark muted notes (accents every three 16ths), in
# 25-32 open accents and squeals at the bars' ends. Its partials are a cluster (A5, D#6, C7 ..: no one pitch):
# a sample of its own, the riff under it filtered out (HP), played as it is or a little lower or higher. In a
# free slot of the fight tunes' (7); on channel 1 with hi-hats between. (The Amiga plays channels 0 and 3 on
# one side, 1 and 2 on the other: the riff and the drums are one side's, as the rock tune's, so the sounds
# take nothing of them; the lab's render lets a quarter across: metal_01's other side was 12 dB down.)
HP = {'stab': 350}
SLOTN = dict(fv.NUM, stab=7)
fs.S['stab'] = 7
ST = {'0': 'A-2', '-': 'G-2', '+': 'C-3'}                 # (the stab: as cut, 2 semitones down, 3 up)
BKEY = os.environ.get('BKEY', 'e')
CH = {'E': 'E-2', 'F': 'F-2', 'D#': 'D#2', 'D': 'D-2', 'C#': 'C#2', 'G#': 'G#1', 'A': 'A-2', 'C': 'C-2',
      'G': 'G-2', 'B': 'B-1'}                             # (the muted hit's notes)
OP = {'B': 'B-1', 'G#': 'G#1', 'D': 'D-2', 'F': 'F-1', 'C': 'C-2', 'G': 'G-1', 'E': 'E-2', 'A': 'A-1',
      'A#': 'A#1'}                                        # (the open chord's: within 7 semitones of its B)
UP4 = {'C': 'E', 'G': 'B', 'G#': 'C', 'F': 'A'}           # (bars 9-12 onto E)


def stem(name):
    w = wave.open(os.path.join(LAYER, f'long_b_{name}.wav'))
    x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(float) / 32768
    return x, w.getframerate()


def attack(x, sr, t):
    """The start of the loudest hit within 0.6 row of t: back from its peak to the valley before it."""
    hop = int(0.003 * sr)
    a = int((t - 0.6 * ROW) * sr)
    seg = x[a:int((t + 0.6 * ROW) * sr)]
    e = np.sqrt(np.convolve(seg ** 2, np.ones(3 * hop) / (3 * hop), 'same'))[::hop]
    k = int(e.argmax())
    while k > 0 and e[k] > 0.3 * e.max() and (e[k - 1] < e[k] or e[k] > 0.6 * e.max()):
        k -= 1
    return (a + k * hop) / sr


HOT = {}                                                  # slot: dB louder (content/tune3_song.py: hot())


def hot(seg, gain):
    """seg gain dB louder at the same peak: pressed through a soft curve (tanh), as hard as that takes. (A sample
    cut from a stem peaks on its hit and is quiet after it: at the same peak the game's own drums are 8 dB
    louder.) Done before the sample is brought down to its rate."""
    x = seg / (np.abs(seg).max() + 1e-9)
    want = np.sqrt((x ** 2).mean()) * 10 ** (gain / 20)
    lo, hi = 0.01, 40.0
    for _ in range(40):
        k = (lo + hi) / 2
        y = np.tanh(k * x) / np.tanh(k)
        lo, hi = (k, hi) if np.sqrt((y ** 2).mean()) < want else (lo, k)
    return np.tanh(k * x) / np.tanh(k)


def pressed(seg, gain, down):
    """seg brought down to its rate (down()) gain dB louder at the same peak: hot() before it, asked for more
    until what comes out has it (bringing a pressed hit down to a low rate rounds its flat tops again: a kick
    asked for 5.5 dB came out 2.6 up)."""
    level = lambda y: np.sqrt((y ** 2).mean()) / (np.abs(y).max() + 1e-9)
    base, ask = level(down(seg)), gain
    for _ in range(8):
        y = down(hot(seg, ask))
        got = 20 * np.log10(level(y) / base)
        if abs(got - gain) < 0.1:
            break
        ask = min(30.0, ask + gain - got)
    return y


def tuning(seg, sr, f0):
    """The cents (-50 .. 50) that put most of seg's energy under 900 Hz on f0's partials."""
    n = 1 << 17
    sp = np.abs(np.fft.rfft(seg * np.hanning(len(seg)), n)) ** 2
    best = (0, 0)
    for c in range(-50, 51, 2):
        ff, tot = f0 * 2 ** (c / 1200), 0
        for h in range(1, int(900 / ff) + 1):
            k = int(round(h * ff / (sr / n)))
            tot += sp[k - 4:k + 5].sum()
        best = max(best, (tot, c))
    return best[1]


def sample(slot):
    """A slot's sample from its stem: from its hit, in tune, 8 bits at its note's rate, its last 8 ms faded;
    (bytes, volume)."""
    name, bar, r, rows, note, vol, f0 = CUTS[slot]
    x, sr = stem(name)
    if slot in HP:                                        # (what is under it out: a raised edge from HP Hz)
        sp = np.fft.rfft(x)
        f = np.fft.rfftfreq(len(x), 1 / sr)
        sp *= np.clip((f - HP[slot]) / (0.3 * HP[slot]), 0, 1)
        x = np.fft.irfft(sp, len(x))
    t0 = ((bar - 1) * 16 + r + SHIFT) * ROW - 0.004
    if slot in ALIGN:
        t0 = attack(x, sr, t0) - 0.003
    seg = x[int(t0 * sr):int((t0 + rows * ROW) * sr)]
    cents = tuning(seg, sr, f0) if f0 else 0
    rate = ml.CLOCK / fs.per(note)
    step = sr / rate / 2 ** ((cents - OFF) / 1200)         # (sharp: more samples a cycle)
    n = int(len(seg) / step) & ~1
    down = lambda g: np.array([g[int(i * step):max(int(i * step) + 1, int((i + 1) * step))].mean() for i in range(n)])
    y = pressed(seg, HOT[slot], down) if slot in HOT else down(seg)
    y /= np.abs(y).max() + 1e-9
    fade = int(0.008 * rate)
    y[-fade:] *= np.linspace(1, 0, fade)
    return bytes(np.round(y * 118).astype(np.int8).tobytes()), vol


def swap(mod, slots):
    """The module with these slots' samples the stems' (their header entries: length, volume, no loop)."""
    npat = max(mod[472:472 + mod[470]]) + 1
    hdr, pats = bytearray(mod[:600]), mod[600:600 + 1024 * npat]
    data, at, out = mod[600 + 1024 * npat:], 0, b''
    new = {SLOTN[s] - 1: sample(s) for s in slots}
    for i in range(15):
        e = 20 + 30 * i
        ln = 2 * int.from_bytes(hdr[e + 22:e + 24], 'big')
        if i in new:
            raw, vol = new[i]
            hdr[e + 22:e + 30] = struct.pack('>HBBHH', len(raw) // 2, 0, vol, 0, 1)
            out += raw
        else:
            out += data[at:at + ln]
        at += ln
    return bytes(hdr) + pats + out


def riff(bars):
    """Channel 0, a bar 16 words: *E the muted hit on E, !B the open chord on B, - its end, . ringing on."""
    t = T()
    for b, bar in enumerate(bars):
        ws = bar.split()
        assert len(ws) == 16, bar
        for i, w in enumerate(ws):
            row = 16 * b + i
            if w == '-':
                fr.cut(t, row)
            elif w[0] == '*':
                t.at(row, CH[w[1:]], 'chug', 0xC, 64)
            elif w[0] == '!':
                t.at(row, OP[w[1:]], 'open', 0xC, 64)
    return t


def kit(bars):
    """Channel 3: K the kick, k the same softer (the 16ths under the muted riff), s the snare, g a ghost of it."""
    t = T()
    for b, pat in enumerate(bars):
        assert len(pat) == 16, pat
        for i, c in enumerate(pat):
            if c in 'Kk':
                t.at(16 * b + i, 'A-1', 'kick', 0xC, 64 if c == 'K' else 40)
            elif c in 'sg':
                t.at(16 * b + i, 'D-2', 'snare', 0xC, 64 if c == 's' else 30)
    return t


def extra(bars):
    """Channel 1 (the voices' channel: what the tune can lose for a moment): ^0 the high stab, ^- lower, ^+
    higher; x a hi-hat (the remix's)."""
    t = T()
    for b, bar in enumerate(bars):
        ws = bar.split()
        assert len(ws) == 16, bar
        for i, w in enumerate(ws):
            if w[0] == '^':
                t.at(16 * b + i, ST[w[1]], 'stab', 0xC, 64)
            elif w == 'x':
                t.at(16 * b + i, 'C-3', 'hihat', 0xC, 30)
    return t


def score():
    a1 = '*E *E *E *E *E *E *E *E *E *E *E *E *E *E *F *E'
    a4 = '*E *E *E *E *E *E *F *F *E *E *E *E *F *E *E *E'
    a8 = '*E *E *E *E *E *E *E *E *E *E *F *D# *D *C# *G# *C#'
    # bars 9-12: dark muted notes, an open chord on rows 1, 4, 7, 10 and 12, 13 (the recording's bright rows)
    ba = '*C !C . *C !C . *C !C . *C !C *C !G# !C . *C'
    bb = '*C !C . *C !C . *C !F . *G !G *G !G# !C . *C'
    if BKEY == 'e':
        ba, bb = (' '.join(w[0] + UP4[w[1:]] if w[0] in '*!' else w for w in b.split()) for b in (ba, bb))
    xa = '. ^0 x . ^- . x ^0 . . ^- . ^+ . x .'
    xb = '. ^0 x . ^- . x ^+ . . ^- . ^0 ^+ x .'
    c1, c2, c3 = ('!{0} . . . . !{0} . . . !{0} . . . !{0} . .'.format(n) for n in ('B', 'G#', 'D'))
    c4 = '!D . . . . !D . . . !D . . !F . . .'
    # bars 25-32: the muted 16ths on D and A with open chords where the recording strikes (and on the bars' first
    # rows), the drums kept through 29-32 (the recording drops them: a quiet stretch, which a fight tune has none
    # of), a climb G, A, B back to the first riff's E
    d1 = '!D . *D *D *D *D *A *D !A . !D . *D !D . *A'
    d2 = '*D !D . *D *D !D . *D *D *A *D !D . !D . *A'
    d3 = '!A . *D *D *D !D . *A *D *D !D . *D *D *D *D'
    d4 = '!D . *A *A *D !A . *A *D *D !D . *D !D !D *D'
    e1 = '!D . *D *D *D *D *A *D !D . *D *D *D *D *D *A'
    e2 = '!A . *D *D *D *D *A *A !D . *D *D *D *D *D *D'
    e3 = '!D . *A *A *A *A *A *A !A . *D *D *D *D *D *D'
    e4 = '!G . . !G . . !G . !A . . !A . !B !B !B'
    x1 = '. ^0 x . . . x . ^- . x . ^+ . ^0 .'
    x2 = '. . x . . . ^0 . . . ^- . ^+ . x .'
    x3 = '. ^+ x . . . x ^0 . . x . . . ^0 ^-'
    x4 = '. . x . ^0 . x . . . x ^+ . . x ^-'
    xe3 = '^0 . x . . . x . ^- . x . . . x .'
    xe4 = '^0 . . ^0 . . ^0 . ^+ . . ^+ . ^+ ^+ ^+'
    xn = '. ' * 16
    ka, ka4, ka8 = 'kkkks.kkkkkks.kk', 'kkkks.kkkkkks.ss', 'kkkks.kk....s.ss'
    kba, kbb = '.KKKs.gKKKKKsKK.', 'KKKKs.gKKKKKsKKK'
    kc1, kc2, kc24 = 'K...s...KK.KsKK.', 'K...s...K.KKsKKK', 'K...s...KKKKs.ss'
    kd, kd28 = 'KkkKs.K.KkkKs.kk', 'KkkKs.K.ssKks.ss'
    ke31, ke32 = 'KkkKs.K.KkkKs.ss', 'K.sKs.sKs.sKssss'
    # (a pattern is 4 bars and the replayer has no pattern break, its D a volume slide: a tune is a multiple of
    # 4 bars. The first riff's 6 bars made 8, its bars 5-6 twice: 32 bars)
    r = [a1, a4, a1, a1, a1, a1, a1, a8, ba, bb, ba, bb] + [c1, c2, c3, c4] * 3 + [d1, d2, d3, d4, e1, e2, e3, e4]
    k = [ka, ka4, ka, ka, ka, ka, ka, ka8, kba, kbb, kba, kbb] + [kc1, kc2] * 5 + [kc1, kc24] + \
        [kd, kd, kd, kd28, kd, kd, ke31, ke32]
    x = [xn] * 8 + [xa, xb, xa, xb] + [xn] * 12 + [x1, x2, x3, x4, x1, x2, xe3, xe4]
    assert len(r) == len(k) == len(x) and len(r) % 4 == 0
    return r, k, x


def build():
    """The module: the remix's header and samples, these patterns (4 bars each), speed 7, the stems' samples
    in their slots."""
    var, _, _ = fv.build()
    r, k, x = score()
    npv = max(var[472:472 + var[470]]) + 1
    hdr = bytearray(var[:600])
    hdr[:20] = b'hkm metal'.ljust(20, b'\0')
    npat = -(-len(r) // 4)
    hdr[470], hdr[471] = npat, 0
    hdr[472:600] = bytes(128)
    pats = bytearray()
    for p in range(npat):
        hdr[472 + p] = p
        rb, kb, xb = r[4 * p:4 * p + 4], k[4 * p:4 * p + 4], x[4 * p:4 * p + 4]
        tracks = [riff(rb).rows, extra(xb).rows, T().rows, kit(kb).rows]
        if p == 0:                                        # (the speed, once; the riff's first row is a note:
            tracks[2][0] = [0, 0, 0xF, fr.SPEED]          # on the empty channel 2)
        for row in range(64):
            for c in range(4):
                pp, s, e, q = tracks[c][row]
                pats += bytes([(pp >> 8) & 0xF, pp & 0xFF, (s << 4) | e, q])
    return swap(bytes(hdr) + bytes(pats) + var[600 + 1024 * npv:], list(CUTS))


def render(mod, out, seconds=None):
    song = ml.Song(mod)
    a = sys.argv
    mute, _ = ml.apply(song, [f'solo {a[a.index("--solo") + 1]}'] if '--solo' in a else [])
    l, rr = ml.render(song, mute, seconds, fr.TICK_HZ)
    pcm = (np.stack([l, rr], axis=1) / max(1.0, np.abs(np.stack([l, rr])).max()) * 32000).astype('<i2')
    with wave.open(out, 'wb') as w:
        w.setnchannels(2), w.setsampwidth(2), w.setframerate(ml.RATE)
        w.writeframes(pcm.tobytes())
    print(f'{out}: {len(l) / ml.RATE:.1f} s')


def main():
    a = sys.argv[1:]
    sec = float(a[a.index('--seconds') + 1]) if '--seconds' in a else None
    if '--samples' in a:
        var, _, _ = fv.build()
        tot_old = tot_new = 0
        for s in CUTS:
            e = 20 + 30 * (SLOTN[s] - 1)
            old = 2 * int.from_bytes(var[e + 22:e + 24], 'big')
            new = len(sample(s)[0])
            tot_old, tot_new = tot_old + old, tot_new + new
            print(f'{s:6s} {new:5d} bytes ({CUTS[s][3] * ROW * 1000:.0f} ms at {ml.CLOCK / fs.per(CUTS[s][4]):.0f} Hz), '
                  f'the slot\'s today {old}')
        print(f'in all {tot_new} bytes, {tot_old} today: {tot_new - tot_old} more')
        return
    if '--revoice' in a:
        which, out = a[a.index('--revoice') + 1], a[a.index('--revoice') + 2]
        mod = fv.build()[0] if which == 'remix' else fr.build()
        slots = ['chug', 'open'] + (['kick', 'snare'] if os.environ.get('DRUMS') else [])
        render(swap(mod, slots), out, sec)
        return
    mod = build()
    open(a[0], 'wb').write(mod)
    tr, nh = fv.halves(mod)
    print(f'{a[0]}: {mod[470]} patterns, {nh} half tracks ({600 + len(tr)} bytes with its header; song 1\'s place '
          f'4,840); bars 9-12 on {"E" if BKEY == "e" else "C"}')
    if '--mod' in a:
        open(a[a.index('--mod') + 1], 'wb').write(fs.to_protracker(mod))
    if '--wav' in a:
        render(mod, a[a.index('--wav') + 1], sec)


if __name__ == '__main__':
    main()
