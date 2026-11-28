#!/usr/bin/env python3
"""List / extract files from a FAT12 floppy image (Atari ST or PC .st/.img).

usage: fat12.py IMAGE [OUTDIR]     (lists; with OUTDIR also extracts, keeping subdirectories)
"""
import os
import struct
import sys


def main():
    img = open(sys.argv[1], 'rb').read()
    out = sys.argv[2] if len(sys.argv) > 2 else None
    bps, spc, res, nfat, nroot, _tot, _media, spf = struct.unpack_from('<HBHBHHBH', img, 11)
    fat = img[res * bps:(res + spf) * bps]
    root_off = (res + nfat * spf) * bps
    data_off = root_off + nroot * 32
    clus = spc * bps

    def chain(c):
        while 2 <= c < 0xFF0:
            yield c
            o = c * 3 // 2
            v = fat[o] | fat[o + 1] << 8
            c = v >> 4 if c & 1 else v & 0xFFF

    def read(c, size=None):
        b = b''.join(img[data_off + (k - 2) * clus:data_off + (k - 1) * clus] for k in chain(c))
        return b if size is None else b[:size]

    def walk(entries, path):
        for i in range(0, len(entries), 32):
            e = entries[i:i + 32]
            if e[0] in (0, 0xE5) or e[11] & 0x08:
                continue
            name = e[:8].decode('latin-1').rstrip()
            ext = e[8:11].decode('latin-1').rstrip()
            if name in ('.', '..'):
                continue
            full = f'{path}/{name}' + (f'.{ext}' if ext else '')
            start, size = struct.unpack_from('<HI', e, 26)
            if e[11] & 0x10:
                print(f'{full}/')
                walk(read(start), full)
                continue
            print(f'{size:8d}  {full}')
            if out:
                dst = os.path.join(out, full.lstrip('/'))
                os.makedirs(os.path.dirname(dst), exist_ok=True)
                open(dst, 'wb').write(read(start, size))

    walk(img[root_off:data_off], '')


main()
