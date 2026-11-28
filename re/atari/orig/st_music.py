#!/usr/bin/env python3
"""The Atari ST original's music (user 2026-11-19: "I just heard the ingame music of the Atari ST original game, and
realised it is a tune of its own ... extract that tune from the .stx images"; "could you extract all the other
tunes present in the two disks of the ST version?"). Its tunes live in AUTO/GAME.PRG on disk 1 (re/orig_st_game.prg,
release/extract.py's copy of it, or read from the disk by atari/stx.py); this plays them as its own driver does (GAME.PRG $1AB4 starts a tune, $2116 its tick, $2274 the
instruments, called from its frame interrupt at $FFC: 50 a second), a frame at a time, and writes what it finds.

usage: st_music.py OUTDIR [TUNE ...] [--bpm N]   (from re/; the tunes 1-4, all by default; --bpm: the looping
       tunes' tempo changed to N, its notes' lengths scaled, the instruments' frames as they are: tuneN_Nbpm.*)

The tunes (GAME.PRG's own calls, $13E's game loop: the fight's routine at $1D8): 1 the won fight's jingle ($356,
after the bonus's count), 2 the fight's opening jingle ($1980), 3 the title's and the high scores' tune ($712,
after the disk prompt's fade), 4 the fights' tune ($1F8, $2F8: the one the user heard), 125 BPM, 72 bars.

For each tune: tuneN.wav (the YM2149 as content/ym_arrange.py renders it), tuneN.txt (each voice's notes: the
frame, the note, its length in frames, the instrument; the sequence as written: patterns, repeats, transposes),
tuneN.mid (the notes as MIDI, a track a voice, 50 frames a second at 120 BPM: a frame a 48th of a beat... read
the tempo from the lengths), tuneN.regs (the 14 registers, a frame a line).

The driver (read from its code, 2026-11-19):
- tune n: three voices' sequences, the mixer (register 7) and a flag that makes every length 3/2 of itself;
- a sequence: words: $95 count transpose pattern.l (play the pattern count times, its notes moved by transpose),
  $9E n .. $9D (repeat what is between n times), $FF or $FE (the tune stops: silence);
- a pattern: words: an instrument ($80 + n, optional), then the note (0: none) and its length in frames; $94 ends
  it. The first voice's instrument also sets the noise's pitch (a table at $1F66): with the mixer of tunes 2-4 it
  plays noise alone, the drums;
- an instrument ($235C, 128 bytes each): 32 volume words (a frame each from the note's start, the last held;
  $FF: from the start again), then 32 words taken from the period each frame (a slide, a vibrato: 0, none).
- a note's period: a table at $2CDC (a word a note: high byte the coarse register, low the fine)."""
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
RE = os.path.dirname(os.path.dirname(HERE))
ROOT = os.path.dirname(RE)
DISK1 = os.path.join(ROOT, 'st', 'Human Killing Machine (1988)(U.S. Gold)(Disk 1 of 2).stx')
PRG = os.path.join(RE, 'orig_st_game.prg')               # (GAME.PRG as release/extract.py takes it from your disk 1:
                                                          # read first; the disk above only without it)

NOTE_TAB, NOISE_TAB, INST_TAB = 0x2CDC, 0x1F66, 0x235C
NAMES_T = {1: 'win_jingle', 2: 'fight_jingle', 3: 'title', 4: 'ingame'}
LOOP = {3: (96, 9984), 4: (0, 6912)}                       # (the looping tunes: their intro's frames, the loop's)
TUNES = {1: ((0x2DC8, 0x2E66, 0x2EFA), 0x38, 0),          # (GAME.PRG $1ACE..: each tune's sequences, mixer, slow flag)
         2: ((0x2F9A, 0x2FC0, 0x2FEA), 0x31, 1),
         3: ((0x30C6, 0x31AA, 0x32DA), 0x31, 1),
         4: ((0x3426, 0x3486, 0x39A4), 0x31, 1)}
YM_CLOCK = 2000000


def program():
    if os.path.exists(PRG):
        return open(PRG, 'rb').read()[28:]             # (the text: addresses as the code's, from 0)
    sys.path.insert(0, os.path.join(RE, 'atari'))
    import stx
    img, g = stx.logical(stx.read(DISK1))
    for path, data, _attr in stx.files(img, g):
        if path.upper() == 'AUTO/GAME.PRG':
            return data[28:]                           # (the text: addresses as the code's, from 0)
    sys.exit('AUTO/GAME.PRG not found on disk 1')


class Voice:
    def __init__(s, seq):
        s.seq, s.spos = seq, 0                         # (its sequence, the place in it: $1E)
        s.pat, s.ppos = 0, 0                           # (the pattern, the place in it: $C)
        s.count = s.transpose = 0                      # ($24, $18)
        s.loop_n = s.loop_at = 0                       # ($2A, $30)
        s.wait = 1                                     # ($12)
        s.clock = 0.0                                  # (with a scale: where its notes fall, exactly)
        s.step = 0                                     # ($36: the instrument's frame, in bytes)
        s.period = 0                                   # ($42:$3C)
        s.inst = 0                                     # ($48)


class Player:
    def __init__(s, prg, tune, scale=1.0):
        s.p = prg
        s.scale = scale                                # (the lengths' scale: a tempo change)
        seqs, s.mixer, s.slow = TUNES[tune]
        s.v = [Voice(a) for a in seqs]
        s.regs = [0] * 14
        s.stopped = False
        s.notes = [[] for _ in range(3)]               # (frame, note, length, instrument) a voice
        s.log = [[] for _ in range(3)]                 # (the sequence as played)
        s.frame = 0
        s.regs[6] = 0x0a
        s.regs[7] = s.mixer
        for i, v in enumerate(s.v):
            s.seq_step(i)

    def w(s, a):
        return struct.unpack_from('>H', s.p, a)[0]

    def l(s, a):
        return struct.unpack_from('>I', s.p, a)[0]

    def seq_step(s, i):                                # ($2072)
        v = s.v[i]
        while True:
            a = v.seq + v.spos
            c = s.w(a)
            if c in (0xFF, 0xFE):
                s.stop()
                return
            if c == 0x95:
                v.count, v.transpose, v.pat = s.w(a + 2), s.w(a + 4), s.l(a + 6)
                v.transpose -= 0x10000 if v.transpose & 0x8000 else 0
                s.log[i].append((s.frame, f'pattern ${v.pat:04x} x{v.count} transpose {v.transpose:+d}'))
                v.spos += 10
                return
            if c == 0x9E:
                v.loop_n = s.w(a + 2)
                v.spos += 4
                v.loop_at = v.spos
                s.log[i].append((s.frame, f'repeat {v.loop_n} times:'))
                continue
            if c == 0x9D:
                v.loop_n = (v.loop_n - 1) & 0xFFFF
                if v.loop_n:
                    v.spos = v.loop_at
                    continue
                if s.w(a + 2) in (0xFF, 0xFE):
                    s.stop()
                    return
                v.spos += 2
                s.log[i].append((s.frame, 'end of repeat'))
                continue
            s.log[i].append((s.frame, f'unknown ${c:04x}: held'))
            return

    def stop(s):                                       # ($202A, and the stop flag)
        s.stopped = True
        s.regs[:11] = [0] * 11

    def voice_tick(s, i):                              # ($21B0)
        v = s.v[i]
        v.wait = (v.wait - 1) & 0xFFFF
        if v.wait:
            return
        while True:
            a = v.pat + v.ppos
            c = s.w(a)
            if c & 0x80:
                if c == 0x94:
                    v.ppos = 0
                    v.count = (v.count - 1) & 0xFFFF
                    if v.count:
                        continue
                    s.seq_step(i)
                    if s.stopped:
                        return
                    continue
                v.inst = c
                if i == 0:
                    s.regs[6] = s.w(NOISE_TAB + (c & 0x7F) * 2) & 0xFF
                v.ppos += 2
                a += 2
            v.ppos += 4
            v.step = 0
            n = s.w(a)
            if n:
                n = (n + v.transpose) & 0xFFFF
            v.period = s.w(NOTE_TAB + n * 2)
            length = s.w(a + 2)
            if s.slow:
                length = (length >> 1) * 3
            if s.scale != 1.0:                         # (scaled: each note's start rounded from the exact time)
                start = v.clock
                v.clock += length * s.scale
                length = max(1, round(v.clock) - round(start))
            v.wait = length
            s.notes[i].append([s.frame, n, length, v.inst & 0x7F, v.period])
            return

    def env(s, i):                                     # ($229A)
        v = s.v[i]
        while True:
            a = INST_TAB + (v.inst & 0x7F) * 0x80 + v.step
            vol = s.w(a)
            if vol == 0xFF:
                v.step = 0
                continue
            break
        s.regs[8 + i] = vol & 0x1F
        if v.step != 0x3E:
            v.step += 2
        d = s.w(a + 0x40)
        if d:
            v.period = (v.period - d) & 0xFFFF
        s.regs[2 * i] = v.period & 0xFF
        s.regs[2 * i + 1] = v.period >> 8 & 0xFF

    def tick(s):                                       # ($2116, then $2274)
        if not s.stopped:
            for i in range(3):
                s.voice_tick(i)
                if s.stopped:
                    break
        if not s.stopped:
            for i in range(3):
                s.env(i)
        s.frame += 1
        return list(s.regs)


def tune_regs(prg, tune, frames, scale=1.0):
    pl = Player(prg, tune, scale)
    regs = []
    for _ in range(frames):
        regs.append(pl.tick())
        if pl.stopped:
            break
    return pl, regs


def loop_frame(pl):
    """The frame where the tune starts over, when every voice's sequence comes back to where it began (none: the
    tune stops or runs on)."""
    return None


def ym_regs(regs):
    """content/ym_arrange.py ym_render's form: (three periods, the noise's period, tone and noise on as its bits,
    three levels)."""
    out = []
    for r in regs:
        tp = [max(1, (r[2 * i] | (r[2 * i + 1] & 15) << 8)) for i in range(3)]
        mix = ~r[7] & 0x3F
        lv = [r[8 + i] & 15 for i in range(3)]
        out.append((tp, max(1, r[6] & 31), mix, lv))
    return out


NAMES = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B']


def pitch(period):
    """The MIDI note nearest a tone period, and how far off (cents)."""
    import math
    if period <= 1:
        return None, 0
    hz = YM_CLOCK / 16 / period
    m = 69 + 12 * math.log2(hz / 440)
    return round(m), round((m - round(m)) * 100)


def name(m):
    return f'{NAMES[m % 12]}{m // 12 - 1}' if m is not None else '--'


def midi(path, pl, tempo_frames):
    """A type-1 MIDI file: a track a voice; a beat tempo_frames frames (its tempo so), 480 ticks a beat."""
    def var(n):
        b = [n & 0x7F]
        n >>= 7
        while n:
            b.append(0x80 | n & 0x7F)
            n >>= 7
        return bytes(reversed(b))
    tpb = 480
    us = round(tempo_frames * 20000)                   # (a beat: its frames x 20 ms)
    tracks = [b'\x00\xff\x51\x03' + us.to_bytes(3, 'big') + b'\x00\xff\x2f\x00']
    for i, notes in enumerate(pl.notes):
        ev = []
        for f, n, length, inst, period in notes:
            m, _c = pitch(period)
            if m is None or not 0 <= m < 128 or n == 0:
                continue
            if i == 0 and pl.mixer & 1:                # (the first voice on noise alone: drums on channel 10,
                m = 36 + inst % 12                     # a drum a instrument)
            t0 = round(f * tpb / tempo_frames)
            t1 = round((f + length) * tpb / tempo_frames)
            ch = 9 if i == 0 and pl.mixer & 1 else i
            ev += [(t0, 1, bytes([0x90 | ch, m, 100])), (t1, 0, bytes([0x80 | ch, m, 0]))]
        ev.sort(key=lambda e: (e[0], e[1]))
        data, last = b'', 0
        for t, _k, msg in ev:
            data += var(t - last) + msg
            last = t
        tracks.append(data + b'\x00\xff\x2f\x00')
    out = b'MThd' + struct.pack('>IHHH', 6, 1, len(tracks), tpb)
    for t in tracks:
        out += b'MTrk' + struct.pack('>I', len(t)) + t
    open(path, 'wb').write(out)


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    a = sys.argv[1:]
    bpm = None
    if '--bpm' in a:
        bpm = float(a[a.index('--bpm') + 1])
        del a[a.index('--bpm'):a.index('--bpm') + 2]
    out = a[0]
    tunes = [int(t) for t in a[1:]] or sorted(TUNES)
    os.makedirs(out, exist_ok=True)
    prg = program()
    sys.path.insert(0, os.path.join(RE, 'content'))
    import ym_arrange
    for t in tunes:
        scale = 125 / bpm if bpm and t in LOOP else 1.0
        intro, loop = LOOP.get(t, (0, 50 * 60))
        pl, regs = tune_regs(prg, t, round((intro + loop) * scale) + 250, scale)   # (once through, 5 s on)
        stem = f'tune{t}_{NAMES_T[t]}' + (f'_{bpm:g}bpm' if scale != 1.0 else '')
        secs = len(regs) / 50
        lens = [n[2] for ch in pl.notes for n in ch if n[2]]
        from collections import Counter
        common = Counter(lens).most_common(4)
        with open(os.path.join(out, f'{stem}.txt'), 'w') as f:
            f.write(f'tune {t} ({NAMES_T[t]}): {len(regs)} frames ({secs:.1f} s), '
                    + ('stops' if pl.stopped else f'once through ({intro} frames of intro, a loop of {loop}) and 5 s')
                    + f'; mixer ${pl.mixer:02x}, lengths x{1.5 if pl.slow else 1}; commonest lengths {common}\n')
            for i in range(3):
                f.write(f'\nvoice {i}: the sequence\n')
                for fr, what in pl.log[i]:
                    f.write(f'  {fr:6}  {what}\n')
                f.write(f'voice {i}: the notes (frame, note, length, instrument, period)\n')
                for fr, n, length, inst, period in pl.notes[i]:
                    m, c = pitch(period)
                    f.write(f'  {fr:6}  {n:3} {name(m) if n else "rest":5} {c:+4}c  {length:3}  i{inst:<2}  ${period:04x}\n')
        open(os.path.join(out, f'{stem}.regs'), 'w').write(
            ''.join(' '.join(f'{b:02x}' for b in r) + '\n' for r in regs))
        ym_arrange.write(os.path.join(out, f'{stem}.wav'), ym_arrange.ym_render(ym_regs(regs)))
        beat = 24 * scale if t in LOOP else common[0][0] * (4 if common[0][0] < 12 else 1)
        midi(os.path.join(out, f'{stem}.mid'), pl, beat)
        print(f'{stem}: {secs:.1f} s, ' + ('stops' if pl.stopped else 'once through and 5 s') + f'; voices\' notes '
              f'{[len(n) for n in pl.notes]}; commonest lengths {common}')


if __name__ == '__main__':
    main()
