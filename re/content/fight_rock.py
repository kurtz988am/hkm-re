#!/usr/bin/env python3
"""A fight tune on three channels, rock (user 2026-11-14: "for the other ingame song, not the HKM remix, I'd like
you to try a different approach: use only 3 channels, fit as much in there as possible for a rock-oriented
tune, so effects won't chew into them"; "if it turns out more appropriate than the one we just installed,
we'll swap them"; then "let's use rk_05_lead_octave_up instead of the new song"). In the game: the fights'
second song, picked half the time, loaded into song 1's place (src/pfload.i mt_pick; --game DIR: its file,
song_fight2.bin, build.py fight_songs), in fight_industrial.py's Godflesh version's place.

The sounds take two channels, not one (sfx.i sx_tab: the swings, hits, blocks and falls channel 2, the groans
and each fighter's own voice channel 1: a blow and its groan sound together). So:
- channel 2 empty: nothing for the impacts to take;
- channels 0 and 3, which no sound takes, hold the whole tune: 3 the drum machine, 0 the riff, the guitar and
  the funbass in turn on one channel (a chord's hit, then the bass's run to the next: a one-shot each, the
  next note ends it);
- channel 1, the voices', holds only what the tune can lose for a moment: a held chord under the riff (a loop:
  resumed after a voice, sfx.i sx_vbl), the shaker, the chorus's and the solo's lead (the held chord's sample
  an octave and more up: a guitar in fifths; bends, a vibrato, trills: lead()).

E minor, the fights' beat (28 frames: starter.i ST_BEAT), a row a 16th: speed 7 at 50 ticks a second (song
1's timer; no F but the first row's), so a pattern is 4 bars and a half track 2. Drums alone for two bars (a
round's start), the riff (chords E D E, E G A, the bass's runs between), a verse of muted chords with the
bass's pops (E, G, A, B), a chorus of eight bars (C D E twice, then up A B C D to E, the lead's tune over
it, a run down in unison at its end), a breakdown (bass and drums), a solo over the verse and the riff. The
loop from the riff (RESTART). (User 2026-11-14, of rk_02: "a nice basis but sounds a little simplistic,
especially the chorus and solo": the chorus four bars longer, its chords' hits syncopated, its lead a tune;
the solo's runs, bends, vibrato, a trill, a lick of three over four.)

Samples: the remix's (fight_variation.py NUM: its shaker in sample 9). In song 1's place it would take
4,696 bytes of 4,840 (31 half tracks, 8 patterns).

usage: fight_rock.py OUT.ust [--game DIR] [--mod OUT.mod] [--wav OUT.wav] [--seconds N] [--solo chN]"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fight_song as fs                                   # noqa: E402
import fight_variation as fv                              # noqa: E402
import music_lab as ml                                    # noqa: E402

T = fs.Track
SPEED = 7                                                 # (ticks a row: a 16th, 0.14 s at 50 a second)
TIMER = fv.MT_TIMER
TICK_HZ = 709379 / TIMER
RESTART = 1                                               # (the loop's start, past the drums' opening)
LEAD = os.environ.get('LEAD', 'high')                     # (user 2026-11-14: "in the lead, what happens if you
                                                          # tone it up?": 'high' an octave up, a sample of its
                                                          # own (fight_variation.py glead: the held chord's
                                                          # loop in 126 bytes for 254, an octave and 14 cents
                                                          # up, at volume 18: as loud to the ear): taken, "let's
                                                          # use rk_05_lead_octave_up instead of the new song";
                                                          # 'loud' the held chord's sample at 34, 'low' at 24)
CHORD_VOL = 34 if LEAD == 'loud' else 24                  # (the held chord's sample's volume)
PAD_VOL = 20                                              # (under the riff: a C; after a voice the lead's, till
                                                          # its next chord)
G = {'E': 'E-2', 'F': 'F-2', 'f': 'F#2', 'G': 'G-2', 'A': 'A-2', 'a': 'A#1', 'B': 'B-1', 'C': 'C-2', 'D': 'D-2'}


GAME_TUNE = 2                                             # (the game's: F sharp minor)
TUNE = int(os.environ.get('TUNE', GAME_TUNE))             # (user 2026-11-14: "can we try tuning up the entire
                                                          # rk_05 song?": semitones up from the score as written
                                                          # (E minor): the riff's and the pad's notes; the
                                                          # lead's by its sample, shorter; 2, 3 and 5 tried:
                                                          # "let's go with rk_06_up2")
FOLDED = []


def up(n):
    """A note TUNE semitones up; past the table's top (B-3) an octave down."""
    i = ml.NN.index(n[:2]) + 12 * (int(n[2]) - 1) + TUNE
    if i > 35:
        i -= 12
        FOLDED.append(n)
    return ml.NN[i % 12] + str(i // 12 + 1)


def note(w):
    return w[0].upper() + ('#' if '#' in w else '-') + w[-1]


def words(bars):
    for b, bar in enumerate(bars):
        ws = bar.split()
        assert len(ws) == 16, bar
        for i, w in enumerate(ws):
            if w != '.':
                yield 16 * b + i, w


def riff(bars):
    """Channel 0, a bar 16 words (a 16th each): !E the guitar's open chord on E, ^E the same an octave up, *E
    its muted one; E1, F#1, C2 the funbass, thumbed (small letters: popped, softer); . the note before
    ringing on."""
    t = T()
    for row, w in words(bars):
        if w[0] == '!':
            t.at(row, up(G[w[1]]), 'open', 0xC, 64)
        elif w[0] == '^':                                 # (an octave up: ROCT, a trial)
            n = G[w[1]]
            t.at(row, up(n[:2] + str(int(n[2]) + 1)), 'open', 0xC, 64)
        elif w[0] == '*':
            t.at(row, up(G[w[1]]), 'chug', 0xC, 50)
        else:
            t.at(row, up(note(w)), 'funbass', 0xC, 64 if w[0].isupper() else 52)
    return t


def cut(t, row):
    """A held note's end: a silent one-shot, not a C 0 (which a voice's end would undo, sfx.i sx_vbl)."""
    t.at(row, 'C-3', 'hihat', 0xC, 0)
    t.rows[row][2:] = [0xC, 0]


def pad(bars):
    """Channel 1: the held chord under the riff (E, D, G ...: its loop, steady, quieter than the lead), - its
    end."""
    t = T()
    for row, w in words(bars):
        if w == '-':
            cut(t, row)
        else:
            t.at(row, up(G[w]), 'chord', 0xC, PAD_VOL)
    return t


def lead(bars):
    """Channel 1: the lead, the held chord's sample an octave and more up (D3 .. B3: a guitar in fifths),
    steady, at its sample's volume (no C: a note's row free for an effect, and a voice's end restores it as
    it was). A word: E3 a note; . held; /N a bend up, \\N down (N a tick, 6 ticks a row); ~ a vibrato's row
    (a dip then back, in turn: an even number of them); E3+50 the note trilled with the one 5 semitones up
    (effect 0: the note, + x, + y, a tick each), +50 the trill on; - its end.
    (rk_03's dying notes, tried for "the chorus sounds too much like a single buzz": not taken: user
    2026-11-14, "let's go back to rk_02 ... a little simplistic, especially the chorus and solo".)"""
    t, dip = T(), True
    for row, w in words(bars):
        if w == '-':
            cut(t, row)
        elif w[0] in '/\\':
            t.at(row, None, None, 1 if w[0] == '/' else 2, int(w[1:]))
        elif w == '~':
            t.at(row, None, None, 2 if dip else 1, 1)
            dip = not dip
        elif w[0] == '+':
            t.at(row, None, None, 0, int(w[1:], 16))
        else:
            assert dip, bars                              # (the vibrato before it: back at its note)
            n, _, arp = w.partition('+')
            t.at(row, note(n), 'glead' if LEAD == 'high' else 'chord', 0, int(arp, 16) if arp else 0)
    return t


def shake(bars):
    t = T()
    for b, pat in enumerate(bars):
        for i, c in enumerate(pat):
            if c != '.':
                t.at(16 * b + i, 'C-3', 'metal', 0xC, 46 if c == 'X' else 24)
    return t


def kit(bars):
    """Channel 3: K kick, s snare, h hi-hat, T t f toms."""
    t = T()
    for b, pat in enumerate(bars):
        assert len(pat) == 16, pat
        for i, c in enumerate(pat):
            row = 16 * b + i
            if c == 'K':
                t.at(row, 'A-1', 'kick')
            elif c == 's':
                t.at(row, 'D-2', 'snare')
            elif c == 'h':
                t.at(row, 'C-3', 'hihat')
            elif c in 'Ttf':
                t.at(row, {'T': 'C-2', 't': 'E-2', 'f': 'A-1'}[c], 'kick')
    return t


def score():
    # channel 0: the riff (two bars each: a half track)
    A1 = ['!E . E1 E1 . e2 !D . !E . E1 E1 G1 A1 B1 D2',
          '!E . E1 E1 . e2 !G . !A . A1 A1 B1 A1 G1 E1']
    A2 = [A1[0], '!E . E1 E1 . e2 !G . !A . !A . !B . !B !B']           # (its turn: up to B)
    if os.environ.get('ROCT'):                           # (a trial, user 2026-11-14: "what does it sound like
        A1 = [b.replace('!', '^') for b in A1]            # if the guitar in the riff is raised by an octave?")
        A2 = [b.replace('!', '^') for b in A2]
    V1 = ['*E *E e3 *E *E e3 *E e3 *E *E e3 *E *E e3 !G .',
          '*E *E e3 *E *E e3 *E e3 *E *E e3 *E !A . !G .']
    V2 = ['*G *G g3 *G *G g3 *G g3 *G *G g3 *G *G g3 !A .',
          '*A *A a3 *A *A a3 *A a3 !B . . !B . !B !B !B']
    c = '!C . C2 !C . C2 c3 C2 !D . D2 !D . D2 d3 D2'                 # (C, D: a hit, the bass, a hit on the
    C1 = [c, '!E . E1 !E . E1 e2 E1 !E . G1 A1 !G . A1 B1']             # beat's last 16th, the bass's pop)
    C2 = [c, '!E . E1 !E . E1 e2 E1 !D . !D . !E . . .']                # (stops)
    C3 = ['!A . A1 !A . A1 a2 A1 !B . B1 !B . B1 b2 B1', c]             # (its second half: up A, B, C, D ...)
    C4 = ['!E . E1 !E . E1 e2 E1 !E . E1 e2 G1 A1 B1 D2',               # (... to E, a run down in unison with
          '!E . !E . D2 B1 A1 G1 !E . . . . . . .']                     # the lead, the last chord)
    K1 = ['E1 . E1 e2 . E1 G1 e2 E1 . E1 e2 A1 . B1 .',
          'E1 . E1 e2 . E1 G1 e2 E1 . D2 . B1 A1 G1 .']
    K2 = [K1[0], 'E1 . E1 e2 . E1 G1 e2 A1 A1 A1 A1 B1 B1 B1 B1']       # (into the solo)
    none = ['. ' * 16] * 2
    # channel 1: what a voice may take
    P_A = ['E . . . . . D . E . . . . . . .', 'E . . . . . G . A . . . - . . .']
    P_V = ['XxxxXxxxXxxxXxxx'] * 2
    m = 'G3 . . E3 G3 . A3 . A3 . . F#3 A3 . B3 .'                    # (the chorus's tune: over C, over D)
    L_C1 = [m, 'B3 . . . ~ ~ ~ ~ A3 . G3 . E3 . G3 .']
    L_C2 = [m, 'B3 . A3 G3 E3 . G3 . A3 - A3 - B3 . . .']               # (with the stops)
    L_C3 = ['E3 . . A3 . . E3 A3 F#3 . . B3 . . F#3 B3', m]             # (fourths up, over A and B)
    L_C4 = ['B3 . . . . . A3 G3 E3 . G3 A3 B3 . . .',
            'B3 - B3 - D3 B2 A2 G2 E3 . ~ ~ ~ ~ . .']                   # (the run down with the bass)
    S1 = ['E3 . G3 A3 B3 . ~ ~ ~ ~ A3 G3 A3 B3 A3 G3',                  # (the solo: up to B, a turn)
          'E3 . D3 E3 G3 . E3 . D3 E3 G3 A3 B3 . A3 .']
    S2 = ['G3 . B3 . A3 G3 . D3 G3 A3 B3 A3 G3 D3 E3 G3',               # (over G: a run; over A: a bend and
          'A3 . . /1 /1 \\1 \\1 G3 F#3+50 +50 +50 +50 +50 +50 A3 B3']       # back; over B: a trill, F# and B)
    S3 = ['B3 A3 G3 B3 A3 G3 B3 A3 G3 B3 A3 G3 A3 G3 E3 G3',            # (three notes over four: a lick
          'E3 . G3 . A3 . B3 . A3 . ~ ~ ~ ~ G3 E3']                     # round and round)
    S4 = ['D3 E3 G3 A3 B3 A3 G3 E3 D3 E3 G3 A3 B3 . . .',
          'B3 . ~ ~ ~ ~ A3 G3 A3 . E3 A3 B3 . . .']                     # (held into the chorus)
    # channel 3: the drum machine
    D_I = ['K.h.s.hKK.K.s.h.', 'K.h.s.hKs.ssTtff']
    D_A = ['K.h.s.hKK.K.s.h.', 'K.h.s.hKK.K.s.hK']
    D_A2 = [D_A[0], 'K.h.s.hKs.s.sTtf']
    D_V = ['KhhhshhhKhKhshhh', 'KhhhshhhKhKhshhh']
    D_V2 = [D_V[0], 'KhhhshhhK.hK.sss']
    D_C = ['K.hhs.hhK.Khs.hh', 'K.hhs.hhK.Khs.ss']
    D_C2 = [D_C[0], 'K.hhs.hhs.s.K.tf']
    D_C4 = [D_C[0], 'K.K.sTtfK...sstf']                  # (its end: with the last chords, the run, a fill)
    D_K2 = [D_A[0], 'K.h.s.hKssssssTf']

    def pattern(r, c1, d):
        return [riff(r), c1, T(), kit(d)]

    P = {'intro': pattern(none + A1, pad(['. ' * 16] * 2 + P_A), D_I + D_A),
         'A': pattern(A1 + A2, pad(P_A + P_A), D_A + D_A2),
         'V': pattern(V1 + V2, shake(P_V + P_V), D_V + D_V2),
         'C': pattern(C1 + C2, lead(L_C1 + L_C2), D_C + D_C2),
         'Cb': pattern(C3 + C4, lead(L_C3 + L_C4), D_C + D_C4),
         'K': pattern(K1 + K2, shake(P_V + P_V), D_A + D_K2),
         'S': pattern(V1 + V2, lead(S1 + S2), D_V + D_V2),
         'S2': pattern(A1 + A2, lead(S3 + S4), D_A + D_A2)}
    order = ['intro', 'A', 'V', 'C', 'Cb', 'A', 'V', 'C', 'Cb', 'K', 'S', 'S2', 'C', 'Cb']
    if os.environ.get('RORDER'):
        order = os.environ['RORDER'].split(',')
    return P, order


def build():
    """The module: the remix's samples (its header's entries, its data), these patterns, speed 7."""
    var, _, _ = fv.build()
    P, order = score()
    names = list(dict.fromkeys(order))
    npv = max(var[472:472 + var[470]]) + 1
    hdr = bytearray(var[:600])
    hdr[:20] = b'hkm rock'.ljust(20, b'\0')               # (bytes 18-19: the game's tick)
    hdr[470], hdr[471] = len(order), RESTART
    hdr[472:600] = bytes(128)
    hdr[20 + 30 * (fv.NUM['chord'] - 1) + 25] = CHORD_VOL
    for i, nm in enumerate(order):
        hdr[472 + i] = names.index(nm)
    pats = bytearray()
    for nm in names:
        tracks = [t.rows for t in P[nm]]
        if nm == names[0]:                                # (the speed, once: the song's first row)
            assert tracks[0][0] == [0, 0, 0, 0]
            tracks[0] = [[0, 0, 0xF, SPEED]] + tracks[0][1:]
        for r in range(64):
            for c in range(4):
                p, s, e, q = tracks[c][r]
                pats += bytes([(p >> 8) & 0xF, p & 0xFF, (s << 4) | e, q])
    data = var[600 + 1024 * npv:]
    n = 2 * round(126 / 2 ** (TUNE / 12) / 2)            # (the lead: its notes as written, its sample's loop
    if n != fv.GLEAD_LEN:                                # shorter: 126 bytes / 2 ^ (TUNE / 12), even; the game's
        import struct                                    # the shared block's, fight_variation.py GLEAD_LEN)
        i = fv.NUM['glead'] - 1
        raw, rs, rl = fs.power_chord_loop(n)
        at = sum(2 * int.from_bytes(hdr[20 + 30 * k + 22:20 + 30 * k + 24], 'big') for k in range(i))
        old = 2 * int.from_bytes(hdr[20 + 30 * i + 22:20 + 30 * i + 24], 'big')
        hdr[20 + 30 * i + 22:50 + 30 * i] = struct.pack('>HBBHH', len(raw) // 2, 0, hdr[20 + 30 * i + 25], rs, rl // 2)
        data = data[:at] + raw + data[at + old:]
    return bytes(hdr) + bytes(pats) + data


def main():
    a = sys.argv[1:]
    mod = build()
    open(a[0], 'wb').write(mod)
    tr, nh = fv.halves(mod)
    npat = max(mod[472:472 + mod[470]]) + 1
    used = {c for o in range(600, 600 + 1024 * npat, 4) for c in [(o - 600) // 4 % 4] if any(mod[o:o + 4])}
    print(f'{a[0]}: {mod[470]} positions, {npat} patterns, {nh} half tracks ({600 + len(tr)} bytes with its header; '
          f'song 1\'s place 4,840); channels {sorted(used)}')
    if '--game' in a:                                    # (the fights' second song's file: build.py fight_songs)
        d = a[a.index('--game') + 1]
        if LEAD != 'high' or TUNE != GAME_TUNE:
            sys.exit(f'--game: the game\'s lead is the high one, the song {GAME_TUNE} semitones up (LEAD, TUNE: trials)')
        room = len(open(os.path.join(d, 'song1_header.bin'), 'rb').read()) + \
            len(open(os.path.join(d, 'song1_tracks.bin'), 'rb').read())
        data = fv.game_header(mod, TIMER) + tr
        if len(data) > room:
            sys.exit(f'the rock tune takes {len(data)} bytes, song 1\'s place {room}')
        open(os.path.join(d, 'song_fight2.bin'), 'wb').write(data + bytes(room - len(data)))
        print(f'{d}/song_fight2.bin: {len(data)} bytes of song 1\'s {room}')
    if '--mod' in a:
        open(a[a.index('--mod') + 1], 'wb').write(fs.to_protracker(mod))
    if '--wav' in a:
        import wave
        song = ml.Song(mod)
        mute, _ = ml.apply(song, [f'solo {a[a.index("--solo") + 1]}'] if '--solo' in a else [])
        sec = float(a[a.index('--seconds') + 1]) if '--seconds' in a else None
        l, r = ml.render(song, mute, sec, TICK_HZ)
        pcm = (np.stack([l, r], axis=1) / max(1.0, np.abs(np.stack([l, r])).max()) * 32000).astype('<i2')
        out = a[a.index('--wav') + 1]
        with wave.open(out, 'wb') as w:
            w.setnchannels(2), w.setsampwidth(2), w.setframerate(ml.RATE)
            w.writeframes(pcm.tobytes())
        print(f'{out}: {len(l) / ml.RATE:.1f} s')


if __name__ == '__main__':
    main()
