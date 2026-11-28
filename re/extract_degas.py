#!/usr/bin/env python3
"""Extract the Degas Elite (.PI1) pictures and sprite sheets from the HKM ADF as .pi1 + .png.

usage: extract_degas.py ADF OUTDIR

Track numbers: the loader parameter table at $1D70 in the game image, plus the ten
enemy sheets (tracks 54, 60, 72, 78, ...: 6 and 12 tracks after each level background);
on the cracked ADF, original track N starts at byte N * $1800.
"""
import os
import struct
import sys
from PIL import Image

# Track -> name. Levels are 18 tracks apart: background, then the level's two enemies
# (names from the HUD portraits on track 30, in the same order as the enemy frame tables).
SHEETS = {
    24: 'title', 30: 'hud_portraits_font', 36: 'logo_knockdown_fx', 42: 'kwon',
    48: 'bg_moscow', 54: 'igor', 60: 'shepski',
    66: 'bg_amsterdam', 72: 'maria', 78: 'helga',
    84: 'bg_barcelona', 90: 'miguel', 96: 'brutus',
    102: 'bg_germany', 108: 'hans', 114: 'franz',
    120: 'bg_beirut', 126: 'sagan', 132: 'merkeva',
}
SIZE = 0x7d42   # 32066: res word + 16 colours + 32000 pixel bytes + 32 cycle bytes


def st_rgb(w):
    return tuple(((w >> s) & 7) * 255 // 7 for s in (8, 4, 0))


def main():
    adf, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    disk = open(adf, 'rb').read()
    for t, name in SHEETS.items():
        base = f'{out}/{t:03d}_{name}'
        pi1 = disk[t * 0x1800:t * 0x1800 + SIZE]
        open(f'{base}.pi1', 'wb').write(pi1)
        pal = [st_rgb(w) for w in struct.unpack('>16H', pi1[2:34])]
        pix = pi1[34:34 + 32000]
        img = Image.new('P', (320, 200))
        img.putpalette([c for rgb in pal for c in rgb])
        px = img.load()
        for y in range(200):
            for g in range(20):                       # 20 groups of 16 pixels
                o = y * 160 + g * 8
                planes = struct.unpack('>4H', pix[o:o + 8])
                for b in range(16):
                    bit = 15 - b
                    px[g * 16 + b, y] = sum(((planes[p] >> bit) & 1) << p for p in range(4))
        img.save(f'{base}.png')
        print(f'track {t:3d} -> {base}.png')


main()
