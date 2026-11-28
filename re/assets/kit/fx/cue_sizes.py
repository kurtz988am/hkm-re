"""Tiertex's four hit cues (BAM! POW! in green, slot 1's hits; ZAP! UGH! in blue, slot 2's: the fx sheet's frames
0-3, cue_glyphs.py's BOXES) at two more sizes, for hit cues by strength (user 2026-11-16, "Option 1 please": a light
blow's cue smaller, a strong one's bigger; the medium the sheet's own; in the extra RAM, src/cue_size.i): each
word's fill (its green or blue) scaled by area (a small pixel filled where at least half of it is: 2 x 2
supersampled), then outlined again in the light blue (its 8 neighbours, as Tiertex's), so the lettering stays
crisp. Writes assets/frames_new/fx/cue_N_light.png and cue_N_strong.png (N the fx frame 0-3; indexed, the fx
sheet's palette; 0 clear) and cue_sizes.png (a preview, 4x: light, the sheet's, strong).
The user, 2026-11-17, on seeing them in the game: "The enlarged ones for the hard blow are too large and cropped,
and I wouldn't grow them beyond 1.2x anyway" (the cropping was the game's: src/cue_size.i drew them with the
sheet's size): the strong ones 1.2. "Can I edit the cues by hand? Smaller ones should have a thinner outline":
the light ones outlined by their 4 neighbours only (no corner pixels: at 1 px the outline cannot be thinner),
and a picture already there is left as it is (a hand edit), listed; --force writes them all again.
usage: python3 assets/kit/fx/cue_sizes.py [LIGHT STRONG] [--force]   (the scales: 0.85 1.2)"""
import os
import sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cue_glyphs import BOXES, RE

OUT_DIR = os.environ.get('CUE_OUT') or os.path.join(RE, 'assets', 'frames_new', 'fx')   # (CUE_OUT: elsewhere, to compare)
SHEET = os.path.join(RE, 'assets', 'sheets', '036_logo_knockdown_fx.png')
N8 = [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)]
N4 = N8[:4]


def sized(fill, w, h, k):
    """fill: set of (x, y); its scaled set: a pixel of the new grid filled where at least half its area is."""
    W, H = max(1, round(w * k)), max(1, round(h * k))
    out = set()
    for y in range(H):
        for x in range(W):
            n = 0
            for sy in (0.25, 0.75):
                for sx in (0.25, 0.75):
                    n += (int((x + sx) / k), int((y + sy) / k)) in fill
            if n >= 2:
                out.add((x, y))
    return out, W, H


def main():
    force = '--force' in sys.argv
    args = [a for a in sys.argv[1:] if a != '--force']
    light, strong = (float(args[0]), float(args[1])) if len(args) > 1 else (0.85, 1.2)
    kept = []
    src = Image.open(SHEET)
    pal = src.getpalette()
    px = src.load()
    previews = []
    for n, (x0, y0, x1, y1) in enumerate(BOXES):
        w, h = x1 - x0, y1 - y0
        cols = {}
        for y in range(h):
            for x in range(w):
                c = px[x0 + x, y0 + y]
                if c:
                    cols[c] = cols.get(c, 0) + 1
        outline = 3                                       # (the light blue: the sheet's colour 3)
        fillc = max((c for c in cols if c != outline), key=lambda c: cols[c])
        fill = {(x, y) for y in range(h) for x in range(w) if px[x0 + x, y0 + y] not in (0, outline)}
        row = []
        for name, k in (('light', light), (None, 1.0), ('strong', strong)):
            f, W, H = sized(fill, w, h, k)
            W, H = W + 2, H + 2                           # (room for the outline)
            f = {(x + 1, y + 1) for x, y in f}
            ring = {(x + dx, y + dy) for x, y in f for dx, dy in (N4 if k < 1 else N8)} - f
            im = Image.new('P', (W, H))
            im.putpalette(pal)
            p = im.load()
            for x, y in ring:
                if 0 <= x < W and 0 <= y < H:
                    p[x, y] = outline
            for x, y in f:
                p[x, y] = fillc
            box = im.getbbox()
            im = im.crop(box)
            if name:
                path = os.path.join(OUT_DIR, f'cue_{n}_{name}.png')
                if os.path.exists(path) and not force:
                    if list(Image.open(path).getdata()) != list(im.getdata()) or Image.open(path).size != im.size:
                        kept.append(os.path.basename(path))
                    im = Image.open(path)                 # (the preview: the picture as it is)
                else:
                    im.save(path)
            row.append(im)
        previews.append(row)
    PW = sum(max(r[i].width for r in previews) + 8 for i in range(3)) + 8
    PH = sum(max(i.height for i in r) + 8 for r in previews) + 8
    sheet = Image.new('RGB', (PW, PH), (40, 40, 40))
    y = 8
    for r in previews:
        x = 8
        for i, im in enumerate(r):
            sheet.paste(im.convert('RGB'), (x, y))
            x += max(rr[i].width for rr in previews) + 8
        y += max(i.height for i in r) + 8
    sheet.resize((PW * 4, PH * 4), Image.NEAREST).save(os.path.join(OUT_DIR, 'cue_sizes.png'))
    if kept:
        print('left as they are (--force to write them again): ' + ' '.join(kept))
    print(f'{OUT_DIR}/cue_N_light.png, cue_N_strong.png (N 0-3), cue_sizes.png; light {light}, strong {strong}: '
          + ', '.join(f'{r[0].size} / {r[1].size} / {r[2].size}' for r in previews))


if __name__ == '__main__':
    main()
