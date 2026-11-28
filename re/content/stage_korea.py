#!/usr/bin/env python3
"""Kwon's stage (docs/step6_design.md 6f): the Chamseongdan altar, Mani-san, Ganghwa, from a photograph,
in the game's shared colours (1-15; colour 0 unused: the game makes it black, hkm.s $91C and the pre-fight
screen, so a pixel in it showed black: user).

usage: stage_korea.py PHOTO.JPG OUTDIR

Source: "참성단 소사나무.jpg" by Ssnm1015, Wikimedia Commons, CC BY-SA 4.0
(https://commons.wikimedia.org/wiki/File:%EC%B0%B8%EC%84%B1%EB%8B%A8_%EC%86%8C%EC%82%AC%EB%82%98%EB%AC%B4.jpg);
the stage, derived from it, is CC BY-SA 4.0 too (credit in content/CREDITS.txt).

Writes OUTDIR/korea_wide.png (480 x 200, for the wider arenas to come), OUTDIR/korea.png and
OUTDIR/korea.pi1 (320 x 200, the middle of it: a Degas picture as the other stages, ST palette), and
OUTDIR/korea_preview.png (both, enlarged, the largest knocked-out frame's room marked). Layout (user):
the fighters stand on the ground, and a knocked-out fighter lies on it, not against the scenery (unlike
Igor in Moscow): the largest lying frame (Merkeva's, 43 px high) on the feet's row (188) needs open ground
from row ~145; here the scenery (the photo from SCENE_TOP down to the foot of the wall, WALL_BASE) fills
rows 0 to GROUND_ROW - 1 (a little squeezed: more of the tree), and the floor is the clean sand in front
of the wall (SAND: its right part; the left has the steps' stones) stretched over GROUND_ROW to 199. Towards
pixel art (user: less like a digitised photo): smoothed (no photographic grain), a little more contrast,
the stone greyed (its beige lies between the palette's greys and browns), the sand kept warm; each pixel
the nearest of the 16 colours after a weak 4 x 4 ordered dither (SPREAD: flat areas, a little texture);
then specks cleaned (each pixel the commonest colour around it, CLEAN), and dark outlines where areas of
very different brightness meet (OUTLINE: the darker side's pixel takes the darkest colour, as the game's
drawn graphics have). The 320 x 200 stage is the wide picture's left part (NARROW_X: the whole altar,
less of the tree; user).
"""
import os
import struct
import sys
from PIL import Image, ImageEnhance, ImageFilter

# The shared colours 1-15 (every fighter sheet and stage; Atari ST, 0-7 a gun)
SHARED = [0x000, 0x335, 0x567, 0x444, 0x500, 0x754, 0x765, 0x532, 0x643, 0x733, 0x421, 0x700, 0x123,
          0x233, 0x777]
SKY = 0x000                         # colour 0: black (the game sets it so: no pixel uses it)
WALL_BASE = 0.855                   # the foot of the altar's wall (fraction of the photo's height)
SCENE_TOP = 0.33                    # the scenery's top in the photo
SAND = (0.42, 1.0)                  # the clean sand: left, right (fractions of the photo's width)
GROUND_ROW = 140                    # the stage's first row of open ground
SMOOTH = 11                         # median filter on the photo (pixels): no grain, flat areas
STONE_SAT, SAND_SAT = 0.8, 1.1      # saturation of the scenery and of the sand
SPREAD = 30                         # dither strength (0-255 scale)
CLEAN = 0                           # specks: the commonest colour in a CLEAN x CLEAN square (0: none)
OUTLINE = 60                        # brightness step (0-255) that gets a dark outline
NARROW_X = 0                        # the 320-pixel stage's left edge in the wide picture
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def st_rgb(c):
    return tuple(((c >> s) & 7) * 255 // 7 for s in (8, 4, 0))


def convert(img, palette):
    rgb = [st_rgb(c) for c in palette]
    w, h = img.size
    src = img.load()
    out = Image.new('P', (w, h))
    out.putpalette([v for c in rgb for v in c])
    dst = out.load()
    for y in range(h):
        for x in range(w):
            t = (BAYER[y & 3][x & 3] + 0.5) / 16 - 0.5
            r, g, b = (v + t * SPREAD for v in src[x, y])
            dst[x, y] = min(range(1, len(rgb)), key=lambda i: (r - rgb[i][0]) ** 2 * 3 + (g - rgb[i][1]) ** 2 * 4
                            + (b - rgb[i][2]) ** 2 * 2)
    return out


def outline(img, palette):
    """Dark outlines where areas of very different brightness meet (the darker side's pixel)."""
    lum = [0.3 * r + 0.59 * g + 0.11 * b for r, g, b in (st_rgb(c) for c in palette)]
    dark = min(range(1, len(palette)), key=lambda i: lum[i])     # (not colour 0: unused)
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            a = lum[src[x, y]]
            for nx, ny in ((x + 1, y), (x, y + 1), (x - 1, y), (x, y - 1)):
                if 0 <= nx < w and 0 <= ny < h and lum[src[nx, ny]] - a > OUTLINE:
                    dst[x, y] = dark
                    break
    return out


def pi1(img, palette):
    """A Degas picture (low resolution): 0, the palette, 4 bitplanes interleaved by 16 pixels."""
    data = bytearray(struct.pack('>H', 0) + struct.pack('>16H', *palette))
    px = img.load()
    for y in range(200):
        for g in range(20):
            words = [0, 0, 0, 0]
            for i in range(16):
                v = px[g * 16 + i, y]
                for p in range(4):
                    words[p] |= ((v >> p) & 1) << (15 - i)
            data += struct.pack('>4H', *words)
    return bytes(data)


def main():
    photo, out = sys.argv[1:3]
    os.makedirs(out, exist_ok=True)
    src = Image.open(photo).convert('RGB').filter(ImageFilter.MedianFilter(SMOOTH))   # no grain
    W, H = src.size
    base = int(WALL_BASE * H)
    scene = src.crop((0, int(SCENE_TOP * H), W, base)).resize((480, GROUND_ROW), Image.LANCZOS)
    scene = ImageEnhance.Color(ImageEnhance.Contrast(scene).enhance(1.15)).enhance(STONE_SAT)
    sand = src.crop((int(SAND[0] * W), base, int(SAND[1] * W), H)).resize((480, 200 - GROUND_ROW), Image.LANCZOS)
    sand = ImageEnhance.Color(ImageEnhance.Contrast(sand).enhance(1.1)).enhance(SAND_SAT)
    im = Image.new('RGB', (480, 200))
    im.paste(scene, (0, 0))
    im.paste(sand, (0, GROUND_ROW))
    palette = [SKY] + SHARED
    wide = convert(im, palette)
    if CLEAN:
        wide = wide.filter(ImageFilter.ModeFilter(CLEAN))
    wide = outline(wide, palette)
    wide.save(os.path.join(out, 'korea_wide.png'))
    narrow = wide.crop((NARROW_X, 0, NARROW_X + 320, 200))
    narrow.save(os.path.join(out, 'korea.png'))
    open(os.path.join(out, 'korea.pi1'), 'wb').write(pi1(narrow, palette))
    prev = Image.new('RGB', (960, 820), (16, 16, 16))
    prev.paste(wide.convert('RGB').resize((960, 400), Image.NEAREST), (0, 0))
    room = narrow.convert('RGB')
    from PIL import ImageDraw
    d = ImageDraw.Draw(room)                                    # the largest knocked-out frame
    d.rectangle([100, 188 - 43, 100 + 117, 188], outline=(255, 255, 0))
    prev.paste(room.resize((640, 400), Image.NEAREST), (160, 420))
    prev.save(os.path.join(out, 'korea_preview.png'))
    print(f'wrote {out}/korea_wide.png, korea.png, korea.pi1, korea_preview.png')


if __name__ == '__main__':
    main()
