#!/usr/bin/env python3
"""A solo for the tune's bars 25-28 on the game's korg sample, written out (user 2026-11-17: "21-24 should repeat
and feature a melody/solo also based on string or korg"; then "proposal for the solo?"): four bars over the held
chords B, G#, D, then D ending on F.
Version B (this file's): the recording's own solo line (B harmonic minor coming down
in 8ths, then the same an octave lower: under G# its D and E rub against the chord) kept for the first bar, the
rest written to the chords: bar 2 the same shape on G# minor's notes, ending on a held G#; bar 3 a run of 16ths
up D minor to a held A; bar 4 down and up again, its last beat an F arpeggio up to F6, into the riff.
A bar 16 words: F#5 a note, . held, - a rest, /G5 slid into from a semitone under.
usage: solo_korg.py OUT.wav [--a440]"""
import os
import sys
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fight_song as fs                                   # noqa: E402
import lead_korg as lk                                    # noqa: E402
import music_lab as ml                                    # noqa: E402

NAMES = {n: i for i, n in enumerate(['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'])}
VOL = int(os.environ.get('VOL', 40))
SOLO = ['F#5 . . . E5 . D5 . A#4 . B4 . G4 . F#4 .',
        'D#5 . . . C#5 . B4 . C#5 . /D#5 . G#4 . . .',
        'D4 E4 F4 A4 D5 E5 F5 /A5 . . . . G5 F5 E5 D5',
        'F5 . E5 D5 /A5 . . . G5 . F5 . F5 A5 C6 F6']


def midi(w):
    return 12 * (int(w[-1]) + 1) + NAMES[w[:-1]]


def cells(bars):
    out = []
    for bar in bars:
        ws = bar.split()
        assert len(ws) == 16, bar
        for w in ws:
            if w == '.':
                out.append(None)
            elif w == '-':
                out.append([fs.per('C-3'), fs.S['hihat'], 0xC, 0])
            elif w[0] == '/':
                m = midi(w[1:])
                d = fs.per(lk.note(m - 1)) - fs.per(lk.note(m))
                out.append([fs.per(lk.note(m - 1)), fs.S['korg'], 1, max(1, round(d / 6))])
            else:
                out.append([fs.per(lk.note(midi(w))), fs.S['korg'], 0xC, VOL])
    return out


def main():
    y = lk.render(cells(SOLO), '--a440' in sys.argv)
    w = wave.open(sys.argv[1], 'wb')
    w.setnchannels(1), w.setsampwidth(2), w.setframerate(ml.RATE)
    w.writeframes((y / max(1e-9, np.abs(y).max()) * 30000).astype('<i2').tobytes())
    w.close()
    print(f'{sys.argv[1]}: {len(y) / ml.RATE:.1f} s')


if __name__ == '__main__':
    main()
