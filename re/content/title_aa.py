#!/usr/bin/env python3
"""A credits layer antialiased (user 2026-11-11: the Tiertex and GO! logos; content/title_credits.py's layers):
the shapes kept, only the steps of a letter's edge softened. A black pixel of the item in a step's inner corner
(the item's colour on two sides that meet, an up or down neighbour and a left or right one, the same colour, and
neither of the other two) takes the colour halfway between black and that one, rounded to the Amiga's 4 bits a
gun; with STRENGTH (0-1, default 0.5) the share of the letter's colour. The layer's outer edge (where the item
meets the picture) is left as it is: the black there is the outline over the art.
usage: title_aa.py LAYER.png OUT.png"""
import os
import sys

from PIL import Image

BLACK = (0, 0, 0)
STRENGTH = float(os.environ.get('STRENGTH', '0.5'))
src = Image.open(sys.argv[1]).convert('RGBA')
w, h = src.size
px = src.load()
out = src.copy()
op = out.load()


def col(x, y):
    """the item's colour at x, y (None: outside it or off the picture)"""
    if 0 <= x < w and 0 <= y < h and px[x, y][3] > 127:
        return px[x, y][:3]
    return None


n = 0
for y in range(h):
    for x in range(w):
        if col(x, y) != BLACK:
            continue
        nb = {d: col(x + d[0], y + d[1]) for d in ((0, -1), (0, 1), (-1, 0), (1, 0))}
        if any(c is None for c in nb.values()):
            continue                                    # (the outline over the art)
        for vy in ((0, -1), (0, 1)):
            for hx in ((-1, 0), (1, 0)):
                c = nb[vy]
                if c in (None, BLACK) or nb[hx] != c:
                    continue
                oy, ox = (0, -vy[1]), (-hx[0], 0)
                if nb[oy] == c or nb[ox] == c:
                    continue
                mix = tuple(round(v * STRENGTH / 17) * 17 for v in c)
                if mix != BLACK:
                    op[x, y] = mix + (255,)
                    n += 1
                break
            else:
                continue
            break
out.save(sys.argv[2])
print(f'{os.path.basename(sys.argv[2])}: {n} pixels softened')
