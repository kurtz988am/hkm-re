"""SPLASH! and BOOM! in Tiertex's hit-cue lettering (cue_glyphs.py): its capitals (B A M from BAM!, O from POW!,
U G H from UGH!, the !), and S, P, L made from B's strokes (its top bar, stems, middle and bottom bars, in its
sheared rows), their outline the fill's 8 neighbours (Tiertex's own: 14 pixels off over his 16 glyphs). Each
glyph as near the last as leaves a black pixel between them, diagonals too (his BAM!, ZAP!, UGH! exactly, POW!
within 2); his glyphs at their own heights (the bounce his), the new ones raised a little.
Writes assets/frames_new/fx/cue_WORD_COLOUR.png (indexed, the fx sheet's palette: content/cues.py makes their
blocks) and cues.png beside them (a preview, 4x, Tiertex's four on the left).
usage: python3 assets/kit/fx/cue_words.py (with PIL)"""
import sys
from PIL import Image
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cue_glyphs import GLYPHS_ALL, BOXES, RE
OUT_DIR = os.path.join(RE, 'assets', 'frames_new', 'fx')
INDEX = {(0, 0, 0): 0, (0, 182, 0): 1, (182, 218, 255): 3, (0, 0, 255): 12}   # (the sheet's: $050, $567, $007)
OUT, GREEN, BLUE, BLACK = (182, 218, 255), (0, 182, 0), (0, 0, 255), (0, 0, 0)
N8 = [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)]
# B's fill rows (sheared, y from the bottom): its strokes
B_TOP = {-12: range(6, 11), -11: range(6, 12)}
B_UL = {-10: (5, 6), -9: (5, 6), -8: (4, 5)}           # upper bowl, left
B_UR = {-10: (9, 10), -9: (9, 10), -8: (8, 9)}         # upper bowl, right
B_MID = {-7: range(4, 9)}
B_LL = {-6: (3, 4), -5: (3, 4), -4: (2, 3)}            # lower, left
B_LR = {-6: (7, 8), -5: (7, 8), -4: (6, 7)}            # lower, right
B_BOT = {-3: range(2, 8), -2: range(1, 7)}
STEM = {-12: (6, 7), -11: (6, 7), -10: (5, 6), -9: (5, 6), -8: (4, 5), -7: (4, 5), -6: (3, 4), -5: (3, 4),
        -4: (2, 3), -3: (2, 3), -2: (1, 2)}


def fill(*parts):
    return {(x, y) for p in parts for y, xs in p.items() for x in xs}


NEW = {
    'P': fill(B_TOP, B_UL, B_UR, B_MID, {y: STEM[y] for y in range(-6, -1)}),
    'L': fill({y: STEM[y] for y in range(-12, -3)}, B_BOT),
    'S': fill(B_TOP, B_UL, B_MID, B_LR, B_BOT),
}


def glyph(ch, colour):
    """[(x, y, rgb)] at x 0."""
    src = {'B': 'BAM!', 'A': 'BAM!', 'M': 'BAM!', 'O': 'POW!', 'U': 'UGH!', 'G': 'UGH!', 'H': 'UGH!', '!': 'BAM!'}
    if ch in NEW:
        f = NEW[ch]
        o = {(x + dx, y + dy) for x, y in f for dx, dy in N8} - f
        g = [(x, y, colour) for x, y in f] + [(x, y, OUT) for x, y in o]
    else:
        g = [(x, y, OUT if c == OUT else colour) for x, y, c in GLYPHS_ALL[(ch, src[ch])]]
    x0 = min(p[0] for p in g)
    return [(x - x0, y, c) for x, y, c in g]


N4 = [(1, 0), (-1, 0), (0, 1), (0, -1)]
GAP = {'black': N8, 'diagonal': N4, 'touching': []}      # (between glyphs: a black pixel, diagonals too / but
                                                          # diagonally / outlines may touch)


def word(text, colour, dys, gap='black'):
    placed = []
    for ch, dy in zip(text, dys):
        g = [(x, y + dy, c) for x, y, c in glyph(ch, colour)]
        sx = 0
        if placed:
            have = {(x, y) for x, y, c in placed}
            near = {(x + dx, y + dy2) for x, y in have for dx, dy2 in GAP[gap]} | have
            while any((x + sx, y) in near for x, y, c in g):
                sx += 1
        for x, y, c in g:                                 # (an outline under a fill: the fill)
            placed.append((x + sx, y, c))
    pix = {}
    for x, y, c in placed:
        if c != OUT or (x, y) not in pix:
            pix[(x, y)] = c
    return pix


def image(pix, wpx):
    ys = [p[1] for p in pix]
    top = min(ys)
    im = Image.new('RGB', (wpx, max(ys) - top + 1), BLACK)
    for (x, y), c in pix.items():
        im.putpixel((x, y - top), c)
    return im


# (each glyph's rows down; SPLASH without its !: 4 words, 13 rows, the fx area's room, user 2026-11-03; its A a
# row lower for it)
WORDS = {'SPLASH': [0, 0, 0, 1, 0, 0], 'BOOM!': [0, 0, 2, 0, 0]}


def indexed(text, fill, outline):
    """A word as rows of colour indices from its box's top left: its fill and outline as given, -1 elsewhere
    (content/frames.py: "from cue WORD fill F outline O at X Y", a picture keeping the word as made here)."""
    pix = word(text, GREEN, WORDS[text])
    x0, y0 = min(x for x, _y in pix), min(y for _x, y in pix)
    rows = [[-1] * (max(x for x, _y in pix) - x0 + 1) for _ in range(max(y for _x, y in pix) - y0 + 1)]
    for (x, y), c in pix.items():
        rows[y - y0][x - x0] = outline if c == OUT else fill
    return rows


if __name__ == '__main__':
    # (each in both colours: a hit's cue green when slot 1 hits, blue when slot 2 does: hkm.s L_003706)
    words = WORDS
    os.makedirs(OUT_DIR, exist_ok=True)
    sheet_p = Image.open(RE + '/assets/sheets/036_logo_knockdown_fx.png')
    sheet_pal = sheet_p.getpalette()
    sheet = sheet_p.convert('RGB')
    rows = [sheet.crop(b) for b in BOXES]
    made = []
    for name, dys in words.items():
        for cname, col in (('green', GREEN), ('blue', BLUE)):
            pix = word(name, col, dys)
            w = max(p[0] for p in pix) + 1
            im = image(pix, (w + 15) // 16 * 16)
            ix = Image.new('P', im.size)
            ix.putpalette(sheet_pal)
            px = im.get_flattened_data() if hasattr(im, 'get_flattened_data') else im.getdata()
            ix.putdata([INDEX[p] for p in px])
            ix.save(os.path.join(OUT_DIR, f'cue_{name.strip("!").lower()}_{cname}.png'))
            print('   ', 2 * ((w + 15) // 16) * im.size[1] * 5, 'bytes with its mask')
            print(name, cname, 'width', w, 'px:', (w + 15) // 16, 'words,', im.size[1], 'rows')
            made.append(im)
    out = Image.new('RGB', (290, 80), (40, 40, 40))
    for i, r in enumerate(rows):
        out.paste(r, (4 + (i % 2) * 56, 4 + (i // 2) * 22))
    for i, r in enumerate(made):
        out.paste(r, (120 + (i % 2) * 86, 4 + (i // 2) * 24))
    out.resize((out.width * 4, out.height * 4), Image.NEAREST).save(os.path.join(OUT_DIR, 'cues.png'))
