#!/usr/bin/env python3
"""The original title's credits as layers (user 2026-11-11: their shapes set; each touched up on its own, then
composed by content/title_compose.py): the Tiertex logo, the copyright lines and the GO! logo, each a 320 x 200
RGBA picture, transparent but for the item, in its place. Each item grown from its own colours, not the art's
around it: Tiertex's and GO!'s blues, the white touching them (the letters' highlights), the black within two
pixels (their outlines), then what they enclose (GO!'s black inside); GO!'s dashes (left of x 232: orange and
yellow, with the black and white touching them); the copyright's grey letters on their black plate (from row 188:
the hand's outline above it left out).
usage: title_credits.py ORIGINAL_TITLE OUTDIR (OUTDIR/credits_tiertex.png, credits_copyright.png, credits_go.png)"""
import os
import sys

from PIL import Image

W, H = 320, 200
BLUES = {(109, 145, 218), (182, 218, 255), (36, 72, 145)}
WHITE, BLACK, GREY = (255, 255, 255), (0, 0, 0), (182, 182, 182)
DASHES = {(218, 145, 36), (255, 218, 145)}
SKIN = {(218, 182, 145), (182, 109, 36), (145, 72, 0), (109, 72, 0), (218, 145, 36), (255, 218, 145),
        (255, 218, 182)}
TIERTEX, TEXT, GO = (0, 176, 92, 200), (104, 188, 208, 200), (200, 174, 320, 200)


def near(m, box, x, y, r=1):
    x0, y0, x1, y1 = box
    return any((x + dx, y + dy) in m for dx in range(-r, r + 1) for dy in range(-r, r + 1)
               if x0 <= x + dx < x1 and y0 <= y + dy < y1)


def holes(m, box):
    """the box's pixels not reached from its border through pixels outside m"""
    x0, y0, x1, y1 = box
    seen = set()
    todo = [(x, y) for x in range(x0, x1) for y in (y0, y1 - 1)] + [(x, y) for y in range(y0, y1) for x in (x0, x1 - 1)]
    todo = [p for p in todo if p not in m]
    seen.update(todo)
    while todo:
        x, y = todo.pop()
        for p in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if x0 <= p[0] < x1 and y0 <= p[1] < y1 and p not in m and p not in seen:
                seen.add(p)
                todo.append(p)
    return {(x, y) for x in range(x0, x1) for y in range(y0, y1)} - seen - m


def logo(px, box, dashes=False):
    x0, y0, x1, y1 = box
    pts = [(x, y) for y in range(y0, y1) for x in range(x0, x1)]
    m = {p for p in pts if px[p] in BLUES}
    if dashes:
        m |= {p for p in pts if px[p] in DASHES and p[0] < 232 and p[1] >= 183}
    m |= {p for p in pts if px[p] == WHITE and near(m, box, *p)}
    if dashes:
        d = {p for p in pts if px[p] in DASHES and p[0] < 232 and p[1] >= 183}
        m |= {p for p in pts if p[0] < 232 and px[p] in (WHITE, BLACK) and near(d, box, *p)}
    m |= {p for p in pts if px[p] == BLACK and near(m, box, *p, r=2)}
    return m | holes(m, box)


def text(px, box):
    x0, y0, x1, y1 = box
    return {(x, y) for y in range(y0, y1) for x in range(x0, x1) if px[x, y] != WHITE and px[x, y] not in SKIN}


orig = Image.open(sys.argv[1]).convert('RGB')
if orig.size != (W, H):
    orig = orig.resize((W, H), Image.NEAREST)
px = orig.load()
out = sys.argv[2]
for name, m in (('tiertex', logo(px, TIERTEX)), ('copyright', text(px, TEXT)), ('go', logo(px, GO, dashes=True))):
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ip = im.load()
    for p in m:
        ip[p] = px[p] + (255,)
    im.save(os.path.join(out, f'credits_{name}.png'))
    print(f'credits_{name}.png: {len(m)} pixels')
