#!/usr/bin/env python3
"""A lead's notes played on the game's korg sample (user 2026-11-17, of three chorus leads: "chorus_lead_3
if it transcribes well"): the lead read by its pitch through time (content/lead_track.py), a note a row, folded
by octaves into the korg's three (at C-1 it sounds C4, 18 cents flat as the game's other samples: C4 to B6),
written on one channel and played by the lab's replayer at the recording's tempo (a row 60 / 107 / 4 s).
- A row whose first half is a semitone or more under its second (the lead glides up into its notes: read whole,
  such rows gave notes that are not in it, A#4 for B4, F#5 for G5) is the second half's note, begun a semitone
  under and slid up through the row (the replayer's effect 1: its period less each tick).
- --beats (a figure a beat, the chorus's lead): a beat's first row is struck even if it is the note before (the
  figure's pulse); a note folded up to or under the beat's first one goes an octave higher (the figure rises).
  Without it (a line, the solo's): a bar mostly under the korg's range goes up an octave whole, single low notes
  are folded, and a note exactly an octave off the one before is taken as the same octave.
- Held (no new note) where the same note goes on within a beat.
Prints the rows as written, and how many of the lead's rows the korg's render reads the same (lead_track.py on
it, octaves aside). --a440: the render 18 cents up, to lay over the recording's audio in tune (the game's own samples
are all 18 cents flat together).
usage: [VOL=n] lead_korg.py LEAD.wav OUT.wav [--a440] [--beats]"""
import os
import sys
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fight_rock as fr                                   # noqa: E402
import fight_song as fs                                   # noqa: E402
import fight_variation as fv                              # noqa: E402
import lead_track as lt                                   # noqa: E402
import music_lab as ml                                    # noqa: E402

ROW = 60 / 107 / 4
VOL = int(os.environ.get('VOL', 32))                       # (the korg's volume: 48 first; the user: lower)
LOW = 60                                                  # (the korg's C-1: C4)


def fold(m):
    while m < LOW:
        m += 12
    while m > LOW + 35:
        m -= 12
    return m


def note(m):
    i = m - LOW
    return ml.NN[i % 12] + str(i // 12 + 1)


def render(rows, a440):
    var, _, _ = fv.build()
    npv = max(var[472:472 + var[470]]) + 1
    hdr = bytearray(var[:600])
    npat = -(-len(rows) // 64)
    hdr[470], hdr[471] = npat, 0
    hdr[472:600] = bytes(128)
    pats = bytearray()
    for p in range(npat):
        hdr[472 + p] = p
        for r in range(64):
            for c in range(4):
                cell = [0, 0, 0, 0]
                i = 64 * p + r
                if c == 1 and i < len(rows) and rows[i]:
                    cell = rows[i]
                if c == 2 and i == 0:
                    cell = [0, 0, 0xF, fr.SPEED]
                pp, s, e, q = cell
                pats += bytes([(pp >> 8) & 0xF, pp & 0xFF, (s << 4) | e, q])
    song = ml.Song(bytes(hdr) + bytes(pats) + var[600 + 1024 * npv:])
    mute, _ = ml.apply(song, [])
    k = 2 ** (18 / 1200) if a440 else 1.0
    left, right = ml.render(song, mute, None, fr.SPEED / ROW / k)   # (slower by what the resampling takes back)
    y = (left + right) / 2
    if a440:
        y = np.interp(np.arange(0, len(y) - 1, k), np.arange(len(y)), y)
    return y[:int(len(rows) * ROW * ml.RATE)]


def main():
    src, out = sys.argv[1], sys.argv[2]
    start, rows = lt.track(src)
    raw = []                                              # each row's note (the glide's end) and whether it glides
    for m, share, (h0, h1) in rows:
        if m is None:
            raw.append((None, False))
        elif h0 is not None and h1 is not None and 1 <= h1 - h0 <= 3:
            raw.append((h1, True))
        else:
            raw.append((m, False))
    if '--beats' not in sys.argv:                         # (a line: a bar mostly under the korg's C4 goes up
        for b in range(0, len(raw), 16):                  # whole, its shape kept; then single notes are folded)
            ns = [m for m, _g in raw[b:b + 16] if m is not None]
            while ns and sum(m < LOW for m in ns) * 2 >= len(ns):
                raw[b:b + 16] = [(m + 12 if m is not None else None, g) for m, g in raw[b:b + 16]]
                ns = [m + 12 for m in ns]
    tgt = [(fold(m) if m is not None else None, g) for m, g in raw]
    beats = '--beats' in sys.argv
    if not beats:                                         # (a line: a note an octave off the one before it is
        prev = None                                       # the tracker's slip on a held note: the same octave)
        for i, (m, g) in enumerate(tgt):
            if m is not None and prev is not None and abs(m - prev) == 12:
                tgt[i] = (prev, g)
            prev = tgt[i][0] if tgt[i][0] is not None else prev
    for b in range(0, len(tgt) if beats else 0, 4):       # a beat: its figure rising
        beat = tgt[b:b + 4]
        first = beat[0][0]
        for i in range(1, len(beat)):
            m, g = beat[i]
            if m is not None and first is not None and i >= 2 and m <= first and m + 12 <= LOW + 35:
                tgt[b + i] = (m + 12, g)
    cells, words, prev = [], [], None
    for i, (m, glide) in enumerate(tgt):
        if m is None:
            cells.append([fs.per('C-3'), fs.S['hihat'], 0xC, 0] if prev is not None else None)   # (a rest: silent)
            words.append('-')
        elif m != prev or (beats and i % 4 == 0):
            if glide and m - 1 >= LOW:
                d = fs.per(note(m - 1)) - fs.per(note(m))
                cells.append([fs.per(note(m - 1)), fs.S['korg'], 1, max(1, round(d / 6))])
                words.append('/' + lt.name(m))
            else:
                cells.append([fs.per(note(m)), fs.S['korg'], 0xC, VOL])
                words.append(lt.name(m))
        else:
            cells.append(None)
            words.append('.')
        prev = m
    for b in range(0, len(words), 16):
        print(f'bar {b // 16 + 1}: ' + ' '.join(f'{w:4s}' for w in words[b:b + 16]))
    y = render(cells, '--a440' in sys.argv)
    w = wave.open(out, 'wb')
    w.setnchannels(1), w.setsampwidth(2), w.setframerate(ml.RATE)
    w.writeframes((y / max(1e-9, np.abs(y).max()) * 30000).astype('<i2').tobytes())
    w.close()
    _s, mine = lt.track(out)
    n = min(len(mine), len(rows))
    same = sum(1 for (a, _g), (b, _p, h) in zip(tgt[:n], mine[:n])      # (a row's end: where a glide lands)
               if (a is None) == (b is None) and (a is None or (a - (h[1] if h[1] is not None else b)) % 12 == 0))
    print(f'{out}: {len(y) / ml.RATE:.1f} s; {same} of {n} of its rows read as the lead\'s notes (octaves aside)')


if __name__ == '__main__':
    main()
