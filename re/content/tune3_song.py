#!/usr/bin/env python3
"""tune3 as a tracker tune (user 2026-11-17, of the recording's audio with a funbass line and the korg leads laid on,
content/tune_mix.py: "I kind of like solo_B. Let's see how it all transcribes and mixes down, especially with the
ingame sounds"): written as rows for the game's replayer, on the game's samples and four cut from the
recording's stems, to hear through the lab's replayer alone and with a fight's sounds over it (content/sfx_preview.py).
Not in the game yet.

The bars as heard (the user, of the first render, 36 bars with 4 of drums and the last riff twice, its second
time without drums: "halve the initial drums-only bars; make the chug louder; lower the leads; keep drums on bars
33-34, let's see if it's worth raising to 35", then "in fact, we may want to remove 33-35 altogether: try"):
   1- 2  drums alone (the recording's 3-4: the second ends on a snare fill)
   3- 6  the riff on E (the recording's 5-8), funbass under it
   7-10  the riff again, the chorus's lead on korg (the third chorus lead as content/lead_korg.py --beats wrote it)
  11-22  the held chords B, G#, D, D ending on F, three times (the recording's 13-24)
  23-26  their last phrase again under the solo (content/solo_korg.py's B, the user's pick)
  27-29  the riff on D with A (the recording's 25-27)
  30     the recording's last bar: four rows of D, a rest, a snare fill; then bar 3 again
TAIL: 'cut' that (the default); 'two' or 'three' the first render's eight bars (the recording's 25-32, the old
29-36) with the drums kept through two or three of the old 33-35.
A pattern is 4 bars and the replayer has no pattern break, so what repeats is whole patterns: 28 bars (32 with
the long tail). Removing just the three bars would leave 29, so the recording's bar 28 (the riff's fourth, a fill)
goes with them: the last bar is the phrase's fourth. And the two bars of drums are half a pattern: the first
pattern is the drums and the riff's first two bars, the loop (RESTART) is from pattern 1, the riff's third
bar, and the last pattern ends on the riff's first two bars again. The half tracks are the same either way.
Channels: 0 the guitar, 3 the drums (one side of the Amiga's stereo, the two the sounds never take); 1 (the
voices') the funbass, or the lead where there is one: then the funbass on 2 (the impacts'), else empty.

Each part read from its own stem's hits, not from whole rows on the drums' grid (what failed in fight_metal.py's
score()):
- the riff's bars are one wall of 16ths in the recording, no hit apart. The user: "the chug sounds too robotic: please
  use the long chug, even if it means lowering the tempo": the long chug (two rows) struck every two rows, a
  softer one a row after it once a bar; the run down at the riff's end (F D# D C# G# G#, a third as loud in the
  recording, no low notes under it) an octave up, where the sample lasts a row;
- the held chords stop and start: the stem's level over the recording's bars 13-24 (the same in all three rounds) is
  full on rows 0-4, nothing on row 5, struck again on 6, nothing on 9, struck on 10, 12 and 14 with dips on 11
  and 13; the fourth bar D on 0 and 6, nothing on 11, F from 12. Written so: the open chord, a cut (-), a dip
  (_: its volume down for a row);
- the last riff: D and A by 8ths as the stem's low notes change; open chords on the half bars;
- the drums: the hits sorted by their spectrum (kick and snare only; the snare on every bar's rows 4 and 12).

Samples: the kick, the snare, the long chug and the open chord cut from the stems (fight_metal.py sample(): in
the fight tunes' own slots, so the remix would play them too), the game's funbass and korg. The game's samples
are 18 cents flat (korg) and 10 sharp (funbass): the guitar's two tuned 4 flat, between them.

usage: SET=fit tune3_song.py --game BUILD_DIR   (the game's files: game())
       tune3_song.py OUTDIR   (from re/: tune3.ust, tune3.mod; tune3_tracker.wav: once through, then on from the
       loop for two patterns; tune3_tracker_fight.wav: the same with a fight's sounds; _guitar.wav, _drums.wav:
       a channel alone; ending_*.wav: from the solo's last two bars through the loop's turn, each TAIL)"""
import os
import struct
import subprocess
import sys
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fight_metal as fm                                  # noqa: E402
import fight_rock as fr                                   # noqa: E402
import fight_song as fs                                   # noqa: E402
import fight_variation as fv                              # noqa: E402
import finished                                           # noqa: E402
import lead_korg as lk                                    # noqa: E402
import music_lab as ml                                    # noqa: E402
import solo_korg as sk                                    # noqa: E402

fm.OFF = -4.0
# The open chord 5 rows from bar 17, not fight_metal.py's 4 from bar 13: the recording holds each chord till its stop
# at row 5 (bar 13's own fades from row 3: the second round's B holds), and the D (3 semitones over the
# sample's B: shorter by a sixth) fell silent 2.6 rows before its next hit; so 1.8.
fm.CUTS = dict(fm.CUTS, open=('riff', 17, 0, 5.0, 'B-1', 64, 61.735))
SLOTS = ['kick', 'snare', 'chug', 'open']
# SET=fit: the four in the room a fight has for them (the user: "I'd like this tune in place of the rock one, if we
# could make it fit"; of this set: "I can accept this version, though anything we could recoup to lengthen the open
# chord would be most welcome"). Chip RAM is full in a fight (docs/memory_plan.md); what this tune can take is what
# only the remix plays, each tune's samples loaded with it (src/pfload.i mt_put): hallbrass's place (1,200 bytes),
# the remix's own samples' (5,100), and what this song leaves of song 1's place (4,840: its header and half tracks
# are 3,800). A packed file leaves its place's last 4 bytes alone (build.py: FIT_*). The four as first cut are
# 13,704 bytes. So: the kick a row, after the song in its file; in the other two, one place (samples.i): the
# snare 0.9 row, the long chug, its two rows at a lower rate (its E at C-2, 8,287 Hz for 10,463: its notes
# 4 semitones down, CHUG_DOWN), and the open chord in all that is left: its start as recorded, then a loop
# (open_loop: the recording holds each chord at one level till its stop, so a loop holds it as long as the rows say;
# the D no longer falls silent before its next hit). The loop needs a sample played from its start and then its
# loop (the replayer played a looped sample's loop only): music_lab.py's rule, song1.i mt_loop's in the game.
# Each sample's first 4 bytes are zeros (music_start clears them at every sample's pointer).
SET = os.environ.get('SET', 'full')
FIT_SONG, FIT_SMP = 4840 - 4, 1200 + 5100 - 4
CHUG_DOWN = 0
if SET == 'fit':
    fm.CUTS = dict(fm.CUTS, kick=('drums', 13, 0, 1.0, 'A-1', 64, 0), snare=('drums', 13, 4, 0.9, 'D-2', 64, 0),
                   chug=('riff', 2, 0, 2.0, 'C-2', 64, 41.203), open=('riff', 13, 0, 5.0, 'B-1', 64, 61.735))
    # (the open chord from bar 13 again: its start is the steadier, and its fade from row 3 is past the loop)
    CHUG_DOWN = 4
RESTART = 1                                               # (the loop: from pattern 1, the riff's third bar)
ST_ORDER = [0, 2, 3, 4, 5, 6, 7]                          # the Atari ST's (user 2026-11-18, of the YM preview: "could
                                                          # we remove bars 5-8? just for the ST version"): pattern 1,
                                                          # bars 5-8, left out; the loop from the order's second, now
                                                          # pattern 2: bar 4 to bar 9, on the way in and at each turn
TAIL = os.environ.get('TAIL', 'cut')
# The drums against the guitar: first as in the recording's stems (3.5 dB over it under the first riff, 1 under it
# under the held chords: the chug at 42); the user, of that: "make the chug louder": 60, 3 dB up.
V_CHUG, V_OPEN, V_KICK = (int(os.environ.get(k, v)) for k, v in (('V_CHUG', 60), ('V_OPEN', 58), ('V_KICK', 54)))
DIP = V_OPEN * 5 // 9                                     # (a held chord's dip: its volume for a row)
# Levels as in the preview the user heard (content/tune_mix.py: against the guitar and drums together, the
# funbass 7 dB under, the chorus's lead 9 under after "maybe lower the korg volume on that", the solo 6 under),
# measured on the render's channels: the funbass's sample is loud, at 64 it equalled the guitar and drums.
V_BASS, V_POP = int(os.environ.get('V_BASS', 28)), int(os.environ.get('V_POP', 22))
# The user, of that render: "lower the leads": 29 and 39 first; 3 dB down each (the chorus's is over the riff,
# whose louder chug puts it lower again).
V_CHORUS = int(os.environ.get('V_CHORUS', 21))
V_SOLO = int(os.environ.get('V_SOLO', 28))
# The user, of the tune in the game (mkb226): "The new tune's volume is too low, and superseded by the effects".
# Measured through the replayer it was 2.9 dB under the remix, its drums 4.9: a sample cut from a stem peaks on
# its hit, so at the same peak the remix's kick is 7.8 dB louder than this one, its chug 4.7. LOUD: the whole
# tune that many dB up, its balance kept: the four samples pressed louder (fight_metal.py hot()), the guitar's
# volumes to 64, the funbass's and the leads' cells up by the same.
LOUD = float(os.environ.get('LOUD', 3.5)) if SET == 'fit' else 0.0   # (5.5 first; the user, in the game: "a couple decibel down")
GAME_SET = SET == 'fit' and not any(k in os.environ for k in ('LOUD', 'V_CHUG', 'V_OPEN'))   # (the samples the game has)
if LOUD:
    fm.HOT = {'kick': LOUD, 'snare': LOUD, 'chug': LOUD - 20 * np.log10(64 / V_CHUG)}
    HOT_OPEN = LOUD - 20 * np.log10(64 / V_OPEN)
    V_BASS, V_POP, V_CHORUS, V_SOLO = (min(64, round(v * 10 ** (LOUD / 20))) for v in (V_BASS, V_POP, V_CHORUS, V_SOLO))
    V_CHUG = V_OPEN = 64
    DIP = V_OPEN * 5 // 9
UP = {'F': 'F-3', 'D#': 'D#3', 'D': 'D-3', 'C#': 'C#3', 'G#': 'G#2'}     # (the chug an octave up)
CHORUS = ['E4 /B4 /G4 /G5 E4 /B4 /G5 . E4 /B4 /G5 . E4 /B4 /G5 .',
          'E4 /B4 /G5 . E4 /B4 /G5 . E4 /B4 /G5 . E4 /B4 /G5 .',
          'G4 /B4 /G5 . G4 /B4 /G5 . G4 /B4 /G5 . G4 /B4 G5 .',
          'G4 /B4 /G5 . G4 /B4 G5 G6 G4 B4 /G6 . G5 /B5 /G6 .']


class Long(fs.Track):
    """A channel's rows through the whole tune."""

    def __init__(self, bars):
        self.rows = [[0, 0, 0, 0] for _ in range(16 * bars)]


def words(bar):
    ws = bar.split()
    assert len(ws) == 16, bar
    return ws


def low(note, k):
    """A note k semitones down."""
    i = ml.NN.index(note[:2]) + 12 * (int(note[2]) - 1) - k
    return ml.NN[i % 12] + str(i // 12 + 1)


def open_loop(room):
    """The open chord as its start and a loop, in room bytes: (bytes, the loop's start in bytes, its length in
    words, how alike the two sides of its seam are). The chord in tune at its note's rate (as fight_metal.py
    sample()). It repeats by its root's period (127 bytes at B: nine parts in ten alike a period on, less with
    every period more), so the loop is 8, 10 or 12 of them, ending at the room's end or up to two periods
    before it: the one whose last period and the period before its start are most alike, its last period faded
    into that one."""
    name, bar, r, rows, note, vol, f0 = fm.CUTS['open']
    x, sr = fm.stem(name)
    t0 = ((bar - 1) * 16 + r + fm.SHIFT) * fm.ROW - 0.004
    seg = x[int(t0 * sr):int((t0 + rows * fm.ROW) * sr)]
    rate = ml.CLOCK / fs.per(note)
    step = sr / rate / 2 ** ((fm.tuning(seg, sr, f0) - fm.OFF) / 1200)
    down = lambda g: np.array([g[int(i * step):max(int(i * step) + 1, int((i + 1) * step))].mean()
                               for i in range(int(len(g) / step))])
    y = fm.pressed(seg, HOT_OPEN, down) if LOUD else down(seg)
    per = rate / (f0 * 2 ** (fm.OFF / 1200))
    w = int(per) + 1
    seam = lambda s, n: float((y[s - w:s] * y[s + n - w:s + n]).sum()
                              / np.sqrt((y[s - w:s] ** 2).sum() * (y[s + n - w:s + n] ** 2).sum()))
    cands = [(s, n) for k in (8, 10, 12) for n in range(int(round(k * per / 2)) * 2 - 4, int(round(k * per / 2)) * 2 + 5, 2)
             for s in range(max(300, (room - n - 2 * w) & ~1), room - n + 1, 2)]
    s, n = max(cands, key=lambda q: seam(*q))
    loop = y[s:s + n].copy()
    a = np.linspace(0, 1, w)
    loop[-w:] = (1 - a) * loop[-w:] + a * y[s - w:s]
    out = np.concatenate([y[:s], loop])
    out /= np.abs(out).max() + 1e-9
    return bytes(np.round(out * 118).astype(np.int8).tobytes()), s, n // 2, seam(s, n)


def put(mod, slot, raw, vol, rs=0, rl=1):
    """The module with a slot's sample this one (its header: length, volume, loop)."""
    npat = max(mod[472:472 + mod[470]]) + 1
    hdr, at = bytearray(mod[:600]), 600 + 1024 * npat
    for i in range(slot - 1):
        at += 2 * int.from_bytes(hdr[20 + 30 * i + 22:20 + 30 * i + 24], 'big')
    e = 20 + 30 * (slot - 1)
    old = 2 * int.from_bytes(hdr[e + 22:e + 24], 'big')
    hdr[e + 22:e + 30] = struct.pack('>HBBHH', len(raw) // 2, 0, vol, rs, rl)
    return bytes(hdr) + mod[600:at] + raw + mod[at + old:]


def guitar(t, b, bar):
    """*E the long chug on E, +E the same softer, ^F an octave up, !B the open chord on B, - its end, _ a dip."""
    for i, w in enumerate(words(bar)):
        row = 16 * b + i
        if w == '-':
            fr.cut(t, row)
        elif w == '_':
            t.rows[row][2:] = [0xC, DIP]
        elif w[0] == '*':
            t.at(row, low(fm.CH[w[1:]], CHUG_DOWN), 'chug', 0xC, V_CHUG)
        elif w[0] == '+':
            t.at(row, low(fm.CH[w[1:]], CHUG_DOWN), 'chug', 0xC, V_CHUG * 2 // 3)
        elif w[0] == '^':
            t.at(row, low(UP[w[1:]], CHUG_DOWN), 'chug', 0xC, V_CHUG * 7 // 8)
        elif w[0] == '!':
            t.at(row, fm.OP[w[1:]], 'open', 0xC, V_OPEN)


def kit(t, b, pat):
    """K the kick, k the same softer, s the snare."""
    assert len(pat) == 16, pat
    for i, c in enumerate(pat):
        if c in 'Kk':
            t.at(16 * b + i, 'A-1', 'kick', 0xC, 64 if c == 'K' else V_KICK)
        elif c == 's':
            t.at(16 * b + i, 'D-2', 'snare', 0xC, 64)


def bass(t, b, bar):
    """E1 the funbass thumbed, e2 popped and softer (content/tune_mix.py's line)."""
    for i, w in enumerate(words(bar)):
        if w != '.':
            note = w[0].upper() + ('#' if '#' in w else '-') + w[-1]
            t.at(16 * b + i, note, 'funbass', 0xC, V_BASS if w[0].isupper() else V_POP)


def lead(t, b, bar, vol):
    """F#5 a note on the korg, . held, - a rest, /G5 slid into from a semitone under (the replayer's effect 1)."""
    for i, w in enumerate(words(bar)):
        row = 16 * b + i
        if w == '-':
            fr.cut(t, row)
        elif w[0] == '/':
            m = sk.midi(w[1:])
            d = fs.per(lk.note(m - 1)) - fs.per(lk.note(m))
            # (no sample number: the note before's sample again at its volume, hkm.s music_channel_row; with
            # one it would be the sample's own volume, 47, louder than the notes around it)
            t.rows[row] = [fs.per(lk.note(m - 1)), 0, 1, max(1, round(d / 6))]
        elif w != '.':
            t.at(row, lk.note(sk.midi(w)), 'korg', 0xC, vol)


def score(tail=None):
    """The four channels' rows: two bars of drums, the bars that repeat, their first two again."""
    tail = tail or TAIL
    r1 = '*E . *E . *E . *E +E *E . *E . *E . *F .'
    r2 = '*E . *E . *E . *E +E *E . *E . *E . *E +E'
    r8 = '*E . *E . *E . *E +E *E . ^F ^D# ^D ^C# ^G# ^G#'
    hB, hG, hD = ('!{0} . . . . - !{0} . . - !{0} _ !{0} _ !{0} .'.format(n) for n in ('B', 'G#', 'D'))
    hF = '!D . . . . - !D . . . . - !F . . .'
    q1 = '!D . *D . *D +D *A . *A . *D . *A . *D +D'
    q2 = '!A . *D . *D +D *D . !D . *D . *D +D *D .'
    q3 = '!A . *A . *D +D *A . !D . *D . *D +D *D .'
    q4 = '!D . *A . *D +D *A . !D . *D . *D . *D +D'
    q5 = '!D . *D . *D +D *D . !D . *A . *D . *D +D'
    q7 = '!D . *A . *A +A *A . !A . *D . *D +D *D .'
    q8 = '!D . !D . - . . . . . . . . . . .'
    ka, ka4, ka8 = 'Kkkks.kkKkkks.kk', 'Kkkks.kkKkkks.ss', 'Kkkks.kk....s.ss'
    kc1, kc2, kc24 = 'K...s...KK.KsKK.', 'K...s...K.KKsKKK', 'K...s...KKKKs.ss'
    kd, kd28, kn, k36 = 'KkkKs.K.KkkKs.kk', 'kkkKs.K.sskks.ss', '.' * 16, 'K.K.........s.ss'
    e1 = 'E1 . E1 E1 . e2 E1 . E1 . E1 E1 . e2 G1 A1'
    e2 = 'E1 . E1 E1 . e2 E1 . E1 . E1 E1 F1 . F1 E1'
    hold = lambda a, b: f'{a} . {a} . {b} . {a} . {a} . {b} . {a} {a} {b} .'
    cb, cg, cd = hold('B1', 'b2'), hold('G#1', 'g#2'), hold('D2', 'd3')
    cf = 'D2 . D2 . d3 . D2 . D2 . d3 . F2 F2 f3 .'
    d1 = 'D2 . D2 D2 . d3 D2 . D2 . D2 D2 . d3 A1 D2'
    d2 = 'D2 . D2 D2 . d3 A1 . D2 . D2 D2 . d3 D2 A1'
    z = 'D2 . D2 . d3 . D2 . D2 . . . . . . .'
    gtr = [r1, r2, r1, r8] * 2 + [hB, hG, hD, hF] * 4
    drums = [ka, ka, ka, ka8] * 2 + [kc1, kc2] * 5 + [kc1, kc24] + [kc1, kc2, kc1, kc24]
    line = [e1, e2] * 4 + [cb, cg, cd, cf] * 4
    if tail == 'cut':
        gtr, drums, line = gtr + [q1, q2, q3, q8], drums + [kd, kd, kd, k36], line + [d1, d2, d1, z]
    else:
        gtr += [q1, q2, q3, q4, q5, q3, q7, q8]
        drums += [kd, kd, kd, kd28, kd, kd, kd if tail == 'three' else kn, k36]
        line += [d1, d2] * 3 + [d1, z]
    assert len(gtr) == len(drums) == len(line) and len(gtr) % 4 == 0
    leads = {4 + i: (CHORUS[i], V_CHORUS) for i in range(4)}
    leads.update({20 + i: (sk.SOLO[i], V_SOLO) for i in range(4)})
    seq = [None, None] + list(range(len(gtr))) + [0, 1]   # (None: a bar of drums alone)
    g, c1, c2, d = (Long(len(seq)) for _ in range(4))
    for b, c in enumerate(seq):
        if c is None:
            kit(d, b, (ka, ka4)[b])
            continue
        guitar(g, b, gtr[c])
        kit(d, b, drums[c])
        if c in leads:
            lead(c1, b, *leads[c])
            bass(c2, b, line[c])
        else:
            bass(c1, b, line[c])
    return g, c1, c2, d


def build(order=None, tail=None):
    """The module: the remix's header and samples, these patterns, speed 7, the stems' samples in their slots.
    order: the patterns' order to hear (the game's: each once, then from RESTART), or 'loop': that and the
    loop's first two patterns."""
    var, _, _ = fv.build()
    npv = max(var[472:472 + var[470]]) + 1
    hdr = bytearray(var[:600])
    hdr[:20] = b'hkm tune3'.ljust(20, b'\0')
    tracks = [t.rows for t in score(tail)]
    npat = len(tracks[0]) // 64
    order = list(range(npat)) + [RESTART, RESTART + 1] if order == 'loop' else order or list(range(npat))
    hdr[470], hdr[471] = len(order), RESTART
    hdr[472:600] = bytes(order).ljust(128, b'\0')
    if tracks[2][0] == [0, 0, 0, 0]:
        tracks[2][0] = [0, 0, 0xF, fr.SPEED]              # (the speed, once: on the empty channel's first row)
    pats = bytearray()
    for row in range(64 * npat):
        for c in range(4):
            pp, s, e, q = tracks[c][row]
            pats += bytes([(pp >> 8) & 0xF, pp & 0xFF, (s << 4) | e, q])
    mod = bytes(hdr) + bytes(pats) + var[600 + 1024 * npv:]
    if SET != 'fit':
        return fm.swap(mod, SLOTS)
    kept = finished.load('tune3') if GAME_SET else None   # (the game's four as kept, assets/sound/music/tune3*:
    if kept:                                              # content/finished.py; the stems are not needed then)
        for n in SLOTS:
            raw, rs, rl = kept[n]
            mod = put(mod, fm.SLOTN[n], raw, 64, rs, rl)
        return mod
    mod = fm.swap(mod, ['kick', 'snare', 'chug'])
    raw, rs, rl, _e = open_loop(FIT_SMP - size(mod, 'snare') - size(mod, 'chug'))
    mod = bytearray(put(mod, fm.SLOTN['open'], raw, 64, rs, rl))
    at = 600 + 1024 * npat
    for i in range(15):                                   # (each of the four: its first 4 bytes zeros)
        if i + 1 in (fm.SLOTN[n] for n in SLOTS):
            mod[at:at + 4] = bytes(4)
        at += 2 * int.from_bytes(mod[20 + 30 * i + 22:20 + 30 * i + 24], 'big')
    return bytes(mod)


def size(mod, name):
    return 2 * int.from_bytes(mod[20 + 30 * (fm.SLOTN[name] - 1) + 22:][:2], 'big')


def game(mod, d):
    """For the build (the fights' second song in song 1's place, build.py fight_songs; its samples' files, src/
    pfload.i mt_put): song_fight2.bin its header (its tick's timer, its restart), its half tracks and its kick,
    padded to song 1's place; tune3_smp.bin the snare, the chug and the open chord (hallbrass's and the remix's
    samples' place); tune3_samples.i their places and lengths."""
    if SET != 'fit' or TAIL != 'cut':
        sys.exit('--game: the game\'s is SET=fit, TAIL=cut')
    tr, _nh = fv.halves(mod)
    room = sum(len(open(os.path.join(d, f), 'rb').read()) for f in ('song1_header.bin', 'song1_tracks.bin'))
    smp = {n: bytes(ml.Song(mod).samples[fm.SLOTN[n] - 1]) for n in SLOTS}
    kick_at = 600 + len(tr)
    data = fv.game_header(mod, fr.TIMER) + tr + smp['kick']
    c = smp['snare'] + smp['chug'] + smp['open']
    for what, n, most in (('the song and its kick', len(data), room - 4),
                          ('the snare, the chug and the open chord', len(c), FIT_SMP)):
        if n > most:
            sys.exit(f'tune3: {what} take {n} bytes, {most} at most')
    open(os.path.join(d, 'song_fight2.bin'), 'wb').write(data + bytes(room - len(data)))
    st = bytearray(data)                                  # (the ST's: its order without bars 5-8, ST_ORDER)
    st[470], st[472:600] = len(ST_ORDER), bytes(ST_ORDER).ljust(128, b'\0')
    open(os.path.join(d, 'song_fight2_st.bin'), 'wb').write(bytes(st) + bytes(room - len(data)))
    open(os.path.join(d, 'tune3_smp.bin'), 'wb').write(c)
    with open(os.path.join(d, 'tune3_samples.i'), 'w') as f:
        f.write('; generated by content/tune3_song.py --game: the second fight song\'s samples (src/pfload.i mt_put)\n'
                f'T3_KICK_AT\tequ\t{kick_at}\t\t\t; in song 1\'s place, past the song\n'
                + ''.join(f'T3_{n.upper()}_LEN\tequ\t{len(smp[n])}\n' for n in SLOTS)
                + f'T3_OPEN_RS\tequ\t{int.from_bytes(mod[20 + 30 * 5 + 26:][:2], "big")}\t\t\t; its loop\'s start (bytes)\n'
                + f'T3_OPEN_RL\tequ\t{int.from_bytes(mod[20 + 30 * 5 + 28:][:2], "big")}\t\t\t; its length (words)\n')
    print(f'{d}/song_fight2.bin: {len(data)} bytes of song 1\'s {room} (the song {kick_at}, its kick {len(smp["kick"])}); '
          f'the snare {len(smp["snare"])}, the chug {len(smp["chug"])} and the open chord {len(smp["open"])}: {len(c)} of {FIT_SMP}')


def render(mod, out, solo=None):
    song = ml.Song(mod)
    mute, _ = ml.apply(song, [f'solo ch{solo}'] if solo is not None else [])
    l, r = ml.render(song, mute, None, fr.TICK_HZ)
    pcm = (np.stack([l, r], axis=1) / max(1.0, np.abs(np.stack([l, r])).max()) * 32000).astype('<i2')
    with wave.open(out, 'wb') as w:
        w.setnchannels(2), w.setsampwidth(2), w.setframerate(ml.RATE)
        w.writeframes(pcm.tobytes())
    return l, r


def finish(force):
    """The game's four samples, cut from the stems, kept (content/finished.py)."""
    if not GAME_SET:
        sys.exit('--finish: the game\'s set is SET=fit with its own levels (no LOUD, V_CHUG, V_OPEN)')
    os.environ['HKM_SAMPLES'] = 'make'
    mod = build()
    smp = ml.Song(mod).samples
    out = {}
    for n in SLOTS:
        e = 20 + 30 * (fm.SLOTN[n] - 1)
        out[n] = (bytes(smp[fm.SLOTN[n] - 1]), int.from_bytes(mod[e + 26:e + 28], 'big'), int.from_bytes(mod[e + 28:e + 30], 'big'))
    print(finished.save('tune3', out, force))


def main():
    if '--finish' in sys.argv:
        return finish('--force' in sys.argv)
    if '--game' in sys.argv:
        return game(build(), sys.argv[sys.argv.index('--game') + 1])
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    mod = build()
    open(os.path.join(out, 'tune3.ust'), 'wb').write(mod)
    open(os.path.join(out, 'tune3.mod'), 'wb').write(fs.to_protracker(mod))
    tr, nh = fv.halves(mod)
    print(f'tune3.ust ({TAIL}): {mod[470]} patterns, {nh} half tracks, {600 + len(tr)} bytes with its header '
          f'(song 1\'s place 4,840)')
    var, _, _ = fv.build()
    old = new = 0
    for s in SLOTS:
        e = 20 + 30 * (fm.SLOTN[s] - 1)
        o, n = 2 * int.from_bytes(var[e + 22:e + 24], 'big'), 2 * int.from_bytes(mod[e + 22:e + 24], 'big')
        old, new = old + o, new + n
        print(f'  {s:6s} {n:5d} bytes (the slot\'s today {o})')
    print(f'  the four: {new} bytes, {old} today: {new - old} more')
    loop = build('loop')
    lp = os.path.join(out, 'tune3_loop.ust')
    open(lp, 'wb').write(loop)
    l, r = render(loop, os.path.join(out, 'tune3_tracker.wav'))
    sec = len(l) / ml.RATE
    print(f'tune3_tracker.wav: {sec:.1f} s')
    bar = 16 * fr.SPEED / fr.TICK_HZ
    chans = []
    for c, name in enumerate(('guitar', 'ch1', 'ch2', 'drums')):
        sl, sr_ = render(loop, os.path.join(out, f'tune3_tracker_{name}.wav'), c)
        chans.append(sl + sr_)
        if name in ('ch1', 'ch2'):
            os.remove(os.path.join(out, f'tune3_tracker_{name}.wav'))
    db = lambda x: 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9)
    cut = lambda c, a, b: chans[c][int((a - 1) * bar * ml.RATE):int(b * bar * ml.RATE)]
    for name, a, b in (('the riff 3-6', 3, 6), ('the chorus 7-10', 7, 10), ('the held chords 11-22', 11, 22),
                       ('the solo 23-26', 23, 26), ('the last riff 27-29', 27, 29)):
        both = cut(0, a, b) + cut(3, a, b)
        print(f'  {name:22s} drums {db(cut(3, a, b)) - db(cut(0, a, b)):+5.1f} dB against the guitar; against both: '
              f'channel 1 {db(cut(1, a, b)) - db(both):+5.1f}, channel 2 {db(cut(2, a, b)) - db(both):+6.1f}')
    subprocess.run([sys.executable, os.path.join(HERE, 'sfx_preview.py'), lp, str(fr.TICK_HZ),
                    os.path.join(out, 'tune3_tracker_fight.wav'), '--seconds', str(int(sec))], check=True)
    os.remove(lp)
    if SET == 'fit':
        e = 20 + 30 * (fm.SLOTN['open'] - 1)
        rs, rl = int.from_bytes(mod[e + 26:e + 28], 'big'), 2 * int.from_bytes(mod[e + 28:e + 30], 'big')
        rate = ml.CLOCK / fs.per('B-1')
        print(f'  the open chord: {rs} bytes as recorded ({rs / rate / fm.ROW:.2f} row), then a loop of {rl} '
              f'({1000 * rl / rate:.0f} ms); its seam\'s two sides {open_loop(rs + rl)[3]:.2f} alike (1: the same)')
        return
    for tail, name in (('cut', 'ending_removed'), ('two', 'ending_kept_drums_on_2'), ('three', 'ending_kept_drums_on_3')):
        m = build(None, tail)                             # (from the solo's last two bars to the file's end: the
        tmp = os.path.join(out, name + '_all.wav')        # loop's turn and the riff's first two bars)
        l, r = render(m, tmp)
        os.remove(tmp)
        a = int(24 * bar * ml.RATE)
        pcm = (np.stack([l[a:], r[a:]], axis=1) / max(1.0, np.abs(np.stack([l, r])).max()) * 32000).astype('<i2')
        with wave.open(os.path.join(out, name + '.wav'), 'wb') as w:
            w.setnchannels(2), w.setsampwidth(2), w.setframerate(ml.RATE)
            w.writeframes(pcm.tobytes())
        print(f'{name}.wav: {len(pcm) / ml.RATE:.1f} s ({m[470]} patterns, {fv.halves(m)[1]} half tracks)')


if __name__ == '__main__':
    main()
