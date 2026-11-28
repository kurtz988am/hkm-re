"""Tiertex's hit cues (assets/sheets/036_logo_knockdown_fx.png, fx frames 0-3: BAM! POW! ZAP! UGH!) cut into
their glyphs (each word's four regions: three letters and the !), each with its pixels relative to the word's
top-left (x, y, colour). import: GLYPHS {letter: [(x, y, rgb)] at its own x 0}, WORDS."""
from PIL import Image
import os
RE = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
BOXES = [(0, 112, 48, 127), (0, 127, 48, 141), (0, 141, 48, 155), (0, 156, 48, 170)]
WORDS = ['BAM!', 'POW!', 'ZAP!', 'UGH!']
BLACK = (0, 0, 0)


def cut():
    im = Image.open(RE + '/assets/sheets/036_logo_knockdown_fx.png').convert('RGB')
    out = {}
    for word, b in zip(WORDS, BOXES):
        c = im.crop(b)
        W, H = c.size
        px = c.load()
        lab, comps = {}, []
        for y in range(H):
            for x in range(W):
                if px[x, y] != BLACK and (x, y) not in lab:
                    st, comp = [(x, y)], []
                    lab[(x, y)] = 1
                    while st:
                        a, bq = st.pop()
                        comp.append((a, bq))
                        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                            q = (a + dx, bq + dy)
                            if 0 <= q[0] < W and 0 <= q[1] < H and q not in lab and px[q] != BLACK:
                                lab[q] = 1
                                st.append(q)
                    comps.append(comp)
        comps.sort(key=lambda v: min(p[0] for p in v))
        # (the words' bottoms line up: y from the box's bottom)
        for ch, comp in zip(word, comps):
            x0 = min(p[0] for p in comp)
            g = [(x - x0, y - (H - 1), px[x, y]) for x, y in comp]
            out.setdefault((ch, word), g)
    return out


GLYPHS_ALL = cut()

if __name__ == '__main__':
    M = {(182, 218, 255): 'o', (0, 182, 0): 'g', (0, 0, 255): 'b'}
    for (ch, word), g in GLYPHS_ALL.items():
        w = max(p[0] for p in g) + 1
        ys = [p[1] for p in g]
        grid = {(x, y): M[c] for x, y, c in g}
        print(ch, 'from', word, 'width', w, 'rows', min(ys), max(ys))
        for y in range(min(ys), max(ys) + 1):
            print('   ' + ''.join(grid.get((x, y), '.') for x in range(w)))
