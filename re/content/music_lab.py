#!/usr/bin/env python3
"""A lab for the game's songs (15-sample Soundtracker modules, as extract_music.py writes them: the .ust is
the game's data, its samples appended): a recipe applied, the song rendered as the game's replayer plays it
(hkm.s music_start .. music_channel_row), a stereo WAV to listen to; optionally the changed module.

usage: music_lab.py SONG.ust RECIPE OUT.wav [--ust OUT.ust] [--seconds N]
       music_lab.py SONG.ust --dump OUT.txt        the patterns as text (row: per channel note, sample, effect)

RECIPE: a file, or the lines themselves separated by ";" (e.g. "speed 4; transpose -3"). Lines:
  speed N                 ticks (frames) a row everywhere (the song's F effects replaced)
  swing A B               rows alternately A and B ticks (an F effect on every row: those rows' own
                          effects then lost: reported)
  transpose [chN] S       semitones up (+) or down (-), all channels or one; notes off the replayer's table
                          (C-1 .. B-3) are kept at its ends (reported)
  slides chN off|half     the pitch slides (effects 1, 2) of a channel removed or halved
  volume NAME V           a sample's volume (0-64: its header's, this song only)
  instrument chN FROM TO  a channel's notes on sample FROM played on sample TO (names or 1-15)
  synth SLOT WAVE [V]     an empty sample slot (1-15) a single-cycle wave of our own: sine, triangle,
                          square, pulse (25%), saw; 32 bytes (strings6's octave: C at 259 Hz at C-2), after
                          the 4-byte pad music_start clears, looped; volume V (40)
  sample SLOT FILE RS RL [V] [attack]
                          a slot a raw 8-bit sample (e.g. guitar.py's), its loop RS RL bytes, volume V (40);
                          attack: played from its start, then its loop (not the game's replayer yet: UST
                          plays a looped sample's loop only)
  mute chN | solo chN     (the preview only)
Channels 0-3; samples by name (as in the header: strings3 matches st-01:strings3) or number.

The replayer, as the game's: a row every `speed` VBLs (50 Hz); on a row, each channel's sample (its volume,
start; a looped one from its loop start, its loop only, UST) and its note (the period, restarted); on the
other ticks the effects: 0 (and 3-5) arpeggio by the tick (1: + hi, 2: + lo, 3: base, 4: + hi, 5: + lo), 1 (and
6-8) the period down by the parameter (to 113), 2 (and 9-B) up (to 856), D a volume slide, E a kept one, C the
volume (on the row; Paula's only, hkm.s $47a0: the channel's own, which D and E slide from, stays the
sample's), F the speed (the low nibble). Paula: 3,546,895 / period Hz, 8-bit, the channels' volumes
0-64; ch0 and ch3 left, ch1 and ch2 right (mixed a quarter across, for headphones).
"""
import struct
import sys
import wave

import numpy as np

PER = [856, 808, 762, 720, 678, 640, 604, 570, 538, 508, 480, 453, 428, 404, 381, 360, 339, 320, 302, 285, 269, 254,
       240, 226, 214, 202, 190, 180, 170, 160, 151, 143, 135, 127, 120, 113]
NN = ['C-', 'C#', 'D-', 'D#', 'E-', 'F-', 'F#', 'G-', 'G#', 'A-', 'A#', 'B-']
CLOCK, RATE, VBL = 3546895, 44100, 50


class Song:
    def __init__(self, data):
        self.hdr = bytearray(data[:600])
        self.len = self.hdr[470]
        self.order = list(self.hdr[472:472 + self.len])
        self.npat = max(self.order) + 1           # (the song's positions only: the table's tail holds leftover
                                                  # numbers, up to 12; counted, they shifted every sample 1 KB)
        self.pat = bytearray(data[600:600 + 1024 * self.npat])
        self.samples, at = [], 600 + 1024 * self.npat
        for s in range(15):
            h = self.hdr[20 + 30 * s:50 + 30 * s]
            ln = struct.unpack('>H', h[22:24])[0] * 2
            self.samples.append(bytearray(data[at:at + ln]))
            at += ln
        self.attack = set()                       # (the lab's sample ... attack: from the start, then the loop)

    def name(self, s):
        return self.hdr[20 + 30 * s:42 + 30 * s].split(b'\0')[0].decode('latin1')

    def snum(self, key):
        if key.isdigit():
            return int(key)
        hits = [s + 1 for s in range(15) if key.lower() in self.name(s).lower()]
        if len(hits) != 1:
            sys.exit(f'sample {key!r}: {len(hits)} matches')
        return hits[0]

    def sinfo(self, n):                               # (volume, repeat start bytes, repeat length bytes)
        h = self.hdr[20 + 30 * (n - 1):50 + 30 * (n - 1)]
        return h[25], struct.unpack('>H', h[26:28])[0], struct.unpack('>H', h[28:30])[0] * 2

    def cell(self, p, row, ch):
        o = 1024 * p + 16 * row + 4 * ch
        b = self.pat[o:o + 4]
        return ((b[0] & 0xF) << 8) | b[1], b[2] >> 4, b[2] & 0xF, b[3], o

    def put(self, o, per, smp, eff, prm):
        self.pat[o:o + 4] = bytes([(per >> 8) & 0xF, per & 0xFF, (smp << 4) | eff, prm])

    def data(self):
        return bytes(self.hdr) + bytes(self.pat) + b''.join(bytes(s) for s in self.samples)


def note(p):
    return f'{NN[PER.index(p) % 12]}{PER.index(p) // 12 + 1}' if p in PER else (f'?{p}' if p else '---')


def apply(song, lines):
    """The recipe on the song (its patterns and header); the preview's mutes. Returns (mute set, notes)."""
    mute, notes, solo = set(), [], None
    used_pats = sorted(set(song.order))
    for raw in lines:
        t = raw.split('#')[0].split()
        if not t:
            continue
        cmd, a = t[0], t[1:]
        chan = lambda s: int(s[2:]) if s.startswith('ch') else None
        if cmd == 'speed':
            for p in used_pats:
                for r in range(64):
                    for c in range(4):
                        per, smp, eff, prm, o = song.cell(p, r, c)
                        if eff == 0xF:
                            song.put(o, per, smp, 0xF, int(a[0]))
            first = song.cell(song.order[0], 0, 0)
            if first[2] != 0xF:                       # (the song's start: its speed set there)
                notes.append('speed: no F effect at the start (the replayer starts at 6)')
        elif cmd == 'swing':
            lost = 0
            for p in used_pats:
                for r in range(64):
                    per, smp, eff, prm, o = song.cell(p, r, 0)
                    if (eff or prm) and eff != 0xF:
                        lost += 1
                    song.put(o, per, smp, 0xF, int(a[r % 2]))
            notes.append(f'swing: {lost} effects on channel 0 lost')
        elif cmd == 'transpose':
            ch, st = (chan(a[0]), int(a[1])) if len(a) == 2 else (None, int(a[0]))
            off = 0
            for p in used_pats:
                for r in range(64):
                    for c in range(4):
                        if ch is not None and c != ch:
                            continue
                        per, smp, eff, prm, o = song.cell(p, r, c)
                        if per in PER:
                            i = PER.index(per) + st
                            if not 0 <= i < len(PER):
                                off += 1
                                i = min(max(i, 0), len(PER) - 1)
                            song.put(o, PER[i], smp, eff, prm)
            if off:
                notes.append(f'transpose {st}: {off} notes kept at the table\'s end')
        elif cmd == 'slides':
            ch = chan(a[0])
            for p in used_pats:
                for r in range(64):
                    per, smp, eff, prm, o = song.cell(p, r, ch)
                    if eff in (1, 2, 6, 7, 8, 9, 10, 11) and prm:
                        song.put(o, per, smp, 0 if a[1] == 'off' else eff, 0 if a[1] == 'off' else max(1, prm // 2))
        elif cmd == 'volume':
            n = song.snum(a[0])
            song.hdr[20 + 30 * (n - 1) + 25] = int(a[1])
        elif cmd == 'instrument':
            ch, f, to = chan(a[0]), song.snum(a[1]), song.snum(a[2])
            for p in used_pats:
                for r in range(64):
                    per, smp, eff, prm, o = song.cell(p, r, ch)
                    if smp == f:
                        song.put(o, per, to, eff, prm)
        elif cmd == 'synth':
            n, w = int(a[0]), a[1]
            x = np.arange(32) / 32
            wave_ = {'sine': np.sin(2 * np.pi * x), 'triangle': 1 - 4 * np.abs(x - 0.5),
                     'square': np.where(x < 0.5, 1.0, -1.0), 'pulse': np.where(x < 0.25, 1.0, -1.0),
                     'saw': 2 * x - 1}[w]
            cyc = bytes(int(round(v * 100)) & 0xFF for v in wave_)
            song.samples[n - 1] = bytearray(bytes(4) + cyc)
            h = 20 + 30 * (n - 1)
            song.hdr[h:h + 22] = (f'synth:{w}'.encode() + bytes(22))[:22]
            song.hdr[h + 22:h + 30] = struct.pack('>HBBHH', 18, 0, int(a[2]) if len(a) > 2 else 40, 4, 16)
        elif cmd == 'sample':
            n, raw = int(a[0]), open(a[1], 'rb').read()
            song.samples[n - 1] = bytearray(raw)
            h = 20 + 30 * (n - 1)
            song.hdr[h:h + 22] = (a[1].split('/')[-1].encode() + bytes(22))[:22]
            song.hdr[h + 22:h + 30] = struct.pack('>HBBHH', len(raw) // 2, 0, int(a[4]) if a[4:5] and a[4].isdigit() else 40,
                                                  int(a[2]), int(a[3]) // 2)
            if 'attack' in a[4:]:
                song.attack.add(n)
        elif cmd == 'mute':
            mute.add(chan(a[0]))
        elif cmd == 'solo':
            solo = chan(a[0])
        else:
            sys.exit(f'recipe: {raw!r}?')
    if solo is not None:
        mute = {0, 1, 2, 3} - {solo}
    return mute, notes


FIGHT_HZ = 709379 / 14188                             # songs 1 and 4's tick (ctl.i MT_FAST: CIA-B's timer; 50 a
                                                      # second again, user 2026-11-13; 53.85 before)


def render(song, mute, seconds=None, tick_hz=VBL):
    """The song once through, as the game's replayer plays it: (left, right) float arrays."""
    chs = [dict(start=0, ln=0, loop=False, pos=0.0, per=0, base=0, vol=0, eff=0, prm=0, kept=0, smp=0, on=False)
           for _ in range(4)]
    speed, out = 6, []
    limit = int((seconds or 1e9) * tick_hz)
    acc, done = 0.0, 0                                # (a tick's samples: RATE / tick_hz, carried over)
    ticks = 0
    for pos in song.order:
        for row in range(64):
            for c in range(4):
                per, smp, eff, prm, _o = song.cell(pos, row, c)
                ch = chs[c]
                ch['eff'], ch['prm'] = eff, prm
                if smp:
                    vol, rs, rl = song.sinfo(smp)
                    ch['smp'], ch['vol'], ch['out'] = smp, vol, vol
                    ch['lp'] = 0
                    if rs and (smp in song.attack or (rs > 4 and len(song.samples[smp - 1]) == rs + rl)):
                        # (from the start, then the loop: the lab's attack; or a sample that is its attack
                        # and its loop and nothing more, content/tune3_song.py's open chord: the game's
                        # own looped samples have a 4-byte pad there, the originals a tail past the loop)
                        ch['start'], ch['ln'], ch['loop'], ch['lp'] = 0, rs + rl, True, rs
                    elif rs:                          # (UST: from the loop's start, its loop only)
                        ch['start'], ch['ln'], ch['loop'] = rs, rl, True
                    elif rl > 2:                      # (from the start, then its first rl bytes looped)
                        ch['start'], ch['ln'], ch['loop'] = 0, rl, True
                    else:
                        ch['start'], ch['ln'], ch['loop'] = 0, len(song.samples[smp - 1]), False
                if per:
                    ch['per'] = ch['base'] = per
                    ch['pos'], ch['on'] = 0.0, ch['smp'] > 0
                if eff == 0xE:
                    ch['kept'] = prm
                elif prm == 0:
                    ch['kept'] = 0
                if eff == 0xC:                        # (C: Paula's volume only, hkm.s $47a0; the channel's own,
                    ch['out'] = prm                   # which the slides start from, is the sample's: $12)
                if eff == 0xF and prm & 0xF:
                    speed = prm & 0xF
            for tick in range(speed):
                if tick:
                    for ch in chs:
                        effect(ch, tick)
                acc += RATE / tick_hz
                n = int(acc) - done
                done += n
                out.append(mix(song, chs, n, mute))
                ticks += 1
                if ticks >= limit:
                    return np.concatenate(out).T
    return np.concatenate(out).T


def effect(ch, tick):
    if ch['kept']:                                    # E: a kept volume slide
        hi, lo = ch['kept'] >> 4, ch['kept'] & 0xF
        ch['vol'] = min(64, ch['vol'] + hi) if hi else max(0, ch['vol'] - lo)
        ch['out'] = ch['vol']
    e, p = ch['eff'], ch['prm']
    if e in (0, 3, 4, 5) and p:
        i = PER.index(ch['base']) if ch['base'] in PER else None
        if i is not None:
            step = {1: p >> 4, 2: p & 0xF, 3: 0, 4: p >> 4, 5: p & 0xF}.get(tick, 0)
            ch['per'] = PER[min(i + step, len(PER) - 1)]
    elif e in (1, 6, 7, 8):
        ch['per'] = max(113, ch['per'] - p)
    elif e in (2, 9, 10, 11):
        ch['per'] = min(856, ch['per'] + p)
    elif e == 0xD:
        hi, lo = p >> 4, p & 0xF
        ch['vol'] = min(64, ch['vol'] + hi) if hi else max(0, ch['vol'] - lo)
        ch['out'] = ch['vol']


def mix(song, chs, n, mute):
    lr = np.zeros((n, 2))
    for c, ch in enumerate(chs):
        if not ch['on'] or not ch['per'] or c in mute:
            continue
        data = song.samples[ch['smp'] - 1]
        seg = np.frombuffer(bytes(data[ch['start']:ch['start'] + ch['ln']]), dtype=np.int8).astype(float)
        if not len(seg):
            continue
        step = CLOCK / ch['per'] / RATE
        idx = ch['pos'] + step * np.arange(n)
        if ch['loop']:
            lp, L = ch.get('lp', 0), len(seg)
            wrap = lambda i: np.where(i >= L, lp + (i - lp) % (L - lp), i)
            idx = wrap(idx)
            ch['pos'] = float(wrap(np.array(ch['pos'] + step * n)))
        else:
            alive = idx < len(seg)
            idx = np.where(alive, idx, 0)
            ch['pos'] += step * n
            if ch['pos'] >= len(seg):
                ch['on'] = False
        v = seg[idx.astype(int)] * (min(64, ch.get('out', ch['vol'])) / 64.0)
        if not ch['loop']:
            v = v * alive
        side = 0 if c in (0, 3) else 1
        lr[:, side] += v
        lr[:, 1 - side] += v * 0.25
    return lr


def main():
    a = sys.argv[1:]
    song = Song(open(a[0], 'rb').read())
    if a[1] == '--dump':
        with open(a[2], 'w') as f:
            f.write(f'# {a[0]}: positions {song.order}\n# row: per channel note sample effect\n')
            for p in sorted(set(song.order)):
                f.write(f'\npattern {p}\n')
                for r in range(64):
                    cells = []
                    for c in range(4):
                        per, smp, eff, prm, _o = song.cell(p, r, c)
                        cells.append(f'{note(per)} {smp:2d} {eff:X}{prm:02X}' if (per or smp or eff or prm) else '--- -- ---')
                    f.write(f'{r:02d}  ' + '  |  '.join(cells) + '\n')
        print(f'{a[2]}: {len(set(song.order))} patterns; samples:', ', '.join(f'{s + 1} {song.name(s)}' for s in range(15) if song.samples[s]))
        return
    recipe = open(a[1]).read().split('\n') if not ';' in a[1] and a[1].endswith('.txt') else a[1].split(';')
    seconds = float(a[a.index('--seconds') + 1]) if '--seconds' in a else None
    mute, notes = apply(song, recipe)
    for n in notes:
        print(' ', n)
    l, r = render(song, mute, seconds)
    peak = max(1.0, np.abs(np.stack([l, r])).max())
    pcm = (np.stack([l, r], axis=1) / peak * 32000).astype('<i2')
    with wave.open(a[2], 'wb') as w:
        w.setnchannels(2), w.setsampwidth(2), w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    print(f'{a[2]}: {len(l) / RATE:.1f} s')
    if '--ust' in a:
        open(a[a.index('--ust') + 1], 'wb').write(song.data())


if __name__ == '__main__':
    main()
