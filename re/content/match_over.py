#!/usr/bin/env python3
"""MATCH OVER (the remaster; user 2026-11-26: "a MATCH OVER banner that replaces the GAME OVER one, but plays
when a match is over in every mode"): the fx sheet's frame 7 (hkm.s frames_fx: bottom row 159, x 48, 10 words,
24 rows) rebuilt from the sheet's own letters, so no picture of Tiertex's is kept here: M and A from GAME OVER,
C from KNOCKDOWN, H as KNOCKDOWN's K's left half and its mirror (the font splits a block with a white line: a
K's only difference is its notched right side), T drawn here in the font's way (E's top arm over a stem), OVER
as it is. 1 pixel between letters (KNOCKDOWN's tightest) and a 6-pixel space: 160 pixels, the frame's width,
so its entry, its block and the code that places it stay as they are. Colour by row as the font: 15 the
outline, 12 rows 1-9, 10 rows 10-11, 5 below.

build.py (AV_SHEETS) calls match_over(pi1) on assets/sheets/036_logo_knockdown_fx.pi1.
usage: match_over.py SHEET.pi1 OUT.png      a preview, x4, in the sheet's own palette"""
import struct
import sys

Y0, X0, W, H = 136, 48, 160, 24                     # frame 7: rows 136-159, x 48-207
KD_Y0, GO_Y0 = 112, 136                             # KNOCKDOWN's rows, GAME OVER's
# (sheet x, width) of the letters used
SRC = {'M': (GO_Y0, 84, 19), 'A': (GO_Y0, 67, 15), 'C': (KD_Y0, 101, 16), 'K': (KD_Y0, 48, 16),
       'O': (GO_Y0, 131, 17), 'V': (GO_Y0, 150, 17), 'E': (GO_Y0, 169, 17), 'R': (GO_Y0, 188, 16)}
GAP, SPACE = 1, 6

# T, 14 wide: '#' the fill (its colour by row), 'f' the outline
T_ROWS = ['.ffffffffffff.'] + ['f############f'] * 4 + ['.fff######fff.'] + ['...f######f...'] * 17 + \
         ['....ffffff....']


def fill(y):
    return 12 if y < 10 else 10 if y < 12 else 5


def pixels(pi1):
    """The sheet's 320 x 200 colour indices, from the Degas planes."""
    px = bytearray(320 * 200)
    for y in range(200):
        for wd in range(20):
            o = 34 + y * 160 + wd * 8
            ws = struct.unpack('>4H', pi1[o:o + 8])
            for x in range(16):
                px[y * 320 + wd * 16 + x] = sum((ws[p] >> (15 - x) & 1) << p for p in range(4))
    return px


def letter(px, ch):
    y0, x0, w = SRC[ch]
    return [[px[(y0 + y) * 320 + x0 + x] for x in range(w)] for y in range(H)]


def letters(px):
    t = [[15 if c == 'f' else fill(y) if c == '#' else 0 for c in r] for y, r in enumerate(T_ROWS)]
    h = [r[:8] + r[7::-1] for r in letter(px, 'K')]     # the K's left half and its mirror: straight sides
    out = {ch: letter(px, ch) for ch in 'MACOVER'}
    out['T'], out['H'] = t, h
    return out


def banner(px):
    ls = letters(px)
    rows = [[0] * W for _ in range(H)]
    x = 0
    for word_i, word in enumerate(('MATCH', 'OVER')):
        if word_i:
            x += SPACE - GAP
        for ch in word:
            g = ls[ch]
            for y in range(H):
                for i, c in enumerate(g[y]):
                    if c:
                        rows[y][x + i] = c
            x += len(g[0]) + GAP
    if x - GAP != W:
        sys.exit(f'match_over: {x - GAP} pixels, not {W}')
    return rows


def match_over(pi1):
    rows = banner(pixels(pi1))
    d = bytearray(pi1)
    for y in range(H):
        for wd in range(W // 16):
            o = 34 + (Y0 + y) * 160 + (X0 // 16 + wd) * 8
            ws = []
            for p in range(4):
                v = 0
                for x in range(16):
                    v = v << 1 | (rows[y][wd * 16 + x] >> p & 1)
                ws.append(v)
            d[o:o + 8] = struct.pack('>4H', *ws)
    return bytes(d)


if __name__ == '__main__':
    from PIL import Image
    sheet, out = sys.argv[1:3]
    pi1 = open(sheet, 'rb').read()
    st = struct.unpack('>16H', pi1[2:34])
    pal = []
    for c in st:
        pal += [((c >> 8) & 7) * 36, ((c >> 4) & 7) * 36, (c & 7) * 36]
    px = pixels(match_over(pi1))
    im = Image.new('P', (W + 16, 2 * H + 12))
    im.putpalette(pal)
    for y in range(H):                              # KNOCKDOWN above it, for a look
        for x in range(W):
            im.putpixel((8 + x, 4 + y), px[(KD_Y0 + y) * 320 + X0 + x])
            im.putpixel((8 + x, 8 + H + y), px[(Y0 + y) * 320 + X0 + x])
    im.resize((im.width * 4, im.height * 4), Image.NEAREST).save(out)
