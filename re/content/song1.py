#!/usr/bin/env python3
"""Song 1 for the remaster (src/song1.i; user 2026-11-05): its patterns as tracks, and the fights' lead.
- The patterns (12 used, 1 KB each: 48 channel tracks of 64 rows) hold only 16 distinct tracks: kept once
  each (256 bytes), after a table of each pattern's 4 tracks (words: offsets from the table's start, which is
  where the replayer's pattern pointer points); 4,192 bytes for 12,288, the rest of the song's place freed.
- The fights' lead (song1.i mt_vary plays song 1's channel 1 on sample 4): korgstring's loop an octave up
  (its 2,166 bytes resampled to 1,084, 1.6 cents flat; a 1-2-1 low pass first) at twice its level (it peaks at
  +-40 of 127; the user: korgstring an octave up, +7 dB, the 2x here and volume 47), after the 4-byte pad
  music_start clears. (music_lab.py's previews: build/music_lab/99_korg_up_plus7.0dB_vol47.wav.)
From the game's own data (src/data: the songs' file and korgstring's): nothing of Tiertex's is in the source.

usage: song1.py SRC_DATA_DIR OUT_TRACKS.bin OUT_LEAD.bin"""
import struct
import sys

import numpy as np

PATTERNS = 12                                         # (the song's positions use 0-11; 13 are stored)
KORG_LOOP = (1014, 2166)                              # korgstring's repeat start and length (bytes)
LEAD_GAIN = 2


def tracks(pat):
    """(the table, the tracks): each pattern's 4 tracks as offsets from the table's start."""
    seen, order, tab = {}, [], []
    for p in range(PATTERNS):
        for c in range(4):
            t = b''.join(pat[1024 * p + 16 * r + 4 * c:1024 * p + 16 * r + 4 * c + 4] for r in range(64))
            if t not in seen:
                seen[t] = len(order)
                order.append(t)
            tab.append(seen[t])
    base = 2 * len(tab)
    return struct.pack(f'>{len(tab)}H', *(base + 256 * i for i in tab)), b''.join(order)


def lead(korg):
    rs, rl = KORG_LOOP
    loop = np.frombuffer(korg, np.int8).astype(float)[rs:rs + rl]
    n = rl // 2 + (rl // 2) % 2                        # (an even length: a word loop)
    lp = (np.roll(loop, 1) + 2 * loop + np.roll(loop, -1)) / 4
    ext = np.concatenate([lp, lp[:2]])
    y = np.interp(np.arange(n) * rl / n, np.arange(len(ext)), ext)
    return np.concatenate([np.zeros(4), y * LEAD_GAIN]).round().clip(-128, 127).astype(np.int8).tobytes()


def main():
    src, out_t, out_l = sys.argv[1:4]
    pat = open(f'{src}/0174c8.bin', 'rb').read()
    tab, trk = tracks(pat)
    for p in range(PATTERNS):                          # (the tracks give the patterns back)
        for c in range(4):
            o = struct.unpack('>H', tab[8 * p + 2 * c:8 * p + 2 * c + 2])[0] - len(tab)
            for r in range(64):
                if trk[o + 4 * r:o + 4 * r + 4] != pat[1024 * p + 16 * r + 4 * c:1024 * p + 16 * r + 4 * c + 4]:
                    sys.exit(f'song1.py: pattern {p} channel {c} row {r} differs')
    ld = lead(open(f'{src}/00adb8.bin', 'rb').read())
    open(out_t, 'wb').write(tab + trk)
    open(out_l, 'wb').write(ld)
    print(f'song 1: {len(trk) // 256} tracks, {len(tab) + len(trk)} bytes; the lead {len(ld)} bytes')


if __name__ == '__main__':
    main()
