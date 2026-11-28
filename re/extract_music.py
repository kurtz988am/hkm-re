#!/usr/bin/env python3
"""Rebuild the HKM songs as ProTracker .mod files (plus the original 15-sample .ust form) and .wav samples.

usage: extract_music.py GAME_0800.BIN OUTDIR

The game keeps a song table at $2157C: per song {module.l, sample-pointer-list.l}.
Each module is a 15-sample Soundtracker header + patterns; the sample data lives
elsewhere (shared by all songs) and is found through the pointer list. Samples are
taken exactly as the game would play them, including Tiertex's own data bugs.

The .ust files are the game data unchanged. The .mod files are ProTracker conversions
that play the way the game's replayer does:
- 31 sample slots + "M.K." tag.
- Order table entries past the song length are zeroed: they hold leftover pattern
  numbers (up to 12), and players size the pattern block from all 128 entries.
- Looped samples (repeat start > 0, in bytes) are trimmed to the loop: the game starts
  them at the loop start and never plays the part before it.
- A 0-length sample that notes still use plays 65536 words from its pointer on Paula;
  it is rebuilt from the game image (song 2, instrument 10).
- Effects 0/1/2/C/F mean the same as in ProTracker (F = speed, patched into the
  replayer's tick counter); the songs only use 1, 2 and F, so patterns are unchanged.
"""
import os
import struct
import sys
import wave

ORG, SONGS = 0x800, 0x2157C
RATE = 8287          # PAL C-2 (period 428)


def main():
    img, out = open(sys.argv[1], 'rb').read(), sys.argv[2]
    os.makedirs(out, exist_ok=True)
    mem = lambda a, n: img[a - ORG:a - ORG + n]
    ptr = lambda a: struct.unpack('>I', mem(a, 4))[0]
    for k in range(3):
        mod, plist = ptr(SONGS + 8 * k), ptr(SONGS + 8 * k + 4)
        hdr = bytearray(mem(mod, 600))
        smp = []
        npat = max(hdr[472:472 + hdr[470]]) + 1
        body = bytes(hdr) + mem(mod + 600, npat * 1024)
        title = hdr[:20].split(b'\0')[0].decode()
        for s in range(15):
            h = hdr[20 + 30 * s:50 + 30 * s]
            ln = struct.unpack('>H', h[22:24])[0] * 2
            data = mem(ptr(plist + 4 * s), ln)
            body += data
            smp.append((ptr(plist + 4 * s), h))
            name = h[:22].split(b'\0')[0].decode().replace(':', '_')
            if ln and k == 0 or name in ('st-01_bassdrum3', 'st-01_popsnare2'):
                with wave.open(f'{out}/{s + 1:02d}_{name}.wav', 'wb') as w:
                    w.setnchannels(1), w.setsampwidth(1), w.setframerate(RATE)
                    w.writeframes(bytes((b + 128) & 0xFF for b in data))   # signed -> unsigned
        open(f'{out}/{title}.ust', 'wb').write(body)
        open(f'{out}/{title}.mod', 'wb').write(to_protracker(hdr, mem(mod + 600, npat * 1024), smp, mem, npat))
        print(f'{title}.mod/.ust: {npat} patterns')


def to_protracker(hdr, patterns, smp, mem, npat):
    used = {n[2] >> 4 for n in (patterns[k:k + 4] for k in range(0, len(patterns), 4))}
    pt, data = bytearray(hdr[:20]), b''
    for s in range(31):
        if s >= 15:
            pt += bytes(22) + struct.pack('>HBBHH', 0, 0, 0, 0, 1)
            continue
        addr, h = smp[s]
        ln, vol, rs, rl = struct.unpack('>HHHH', h[22:30])
        if ln == 0 and s + 1 in used:                  # Paula: LEN 0 = 65536 words
            ln = min(0xFFFF, (0x22AE0 - addr) // 2)
            rs, rl = 0, 1
        raw = mem(addr, ln * 2)
        if rs:                                         # play loop only, from its start
            raw, ln, rs = raw[rs:rs + rl * 2], rl, 0
        pt += h[:22] + struct.pack('>HHHH', ln, vol, rs, rl)
        data += raw
    order = bytearray(hdr[472:600])
    order[hdr[470]:] = bytes(128 - hdr[470])
    pt += bytes([hdr[470], 0x7F]) + order + b'M.K.'
    return bytes(pt) + patterns[:npat * 1024] + data


main()
