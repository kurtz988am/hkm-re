#!/usr/bin/env python3
"""The remaster's title for the Atari ST: its 31 colours cut to the ST's 16 of 512 (user 2026-11-18: "pictures: yes,
and please let me compare the reduced 'remaster' title pic to the 16-colour original").

The picture (assets/kit/title/title_amiga.png, 320 x 236, the user's) keeps its pixels: each of its colours is
given one of 16 (no dither: its lines stay as drawn). The 16: its colours merged two at a time, the pair whose
merging costs least first (their distance in OKLab by the pixels they hold: content/ending_pics.py's space; the
skin's and its shadows' pixels count SKIN times: "colours must prioritise the preservation of skin"), each
group's mean then moved to the nearest of the ST's colours (3 bits a gun), groups landing on one colour made
one, the merging carried as far as 16 need; then each colour to its nearest of them and the means again, a few
rounds. Black stays colour 0 (the ST's border).

Two ways to have it:
  one    16 colours for the whole picture
  two    a palette for its top (the logo) and one for the rest (the faces), changed at a row between two screen
         lines (the ST does that with a timer's interrupt): the row that costs least, of ROWS

usage: title_st.py [OUTDIR]   (from re/; default build/st/title): title_one.png, title_two.png (1x, indexed where
       one palette does), compare.png (2x: Tiertex's 16-colour title, the remaster's as the Amiga shows it, the
       two cuts, each with its colours)"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
RE = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(RE, 'content'))
import ending_pics as ep                                  # noqa: E402

SRC = os.path.join(RE, 'assets', 'kit', 'title', 'title_amiga.png')
ORIGINAL = os.path.join(RE, 'assets', 'sheets', '024_title.png')
SKIN = 3.0
ROWS = range(56, 112)
ST = np.array([[r, g, b] for r in range(8) for g in range(8) for b in range(8)])
ST_RGB = np.round(ST * 255 / 7)
ST_LAB = ep.oklab(ST_RGB)


def st_nearest(lab):
    """The ST colour nearest each OKLab point: its number (r * 64 + g * 8 + b)."""
    d = ((lab[:, None, :] - ST_LAB[None, :, :]) ** 2).sum(axis=2)
    return d.argmin(axis=1)


def skin_family(rgb):
    """The skin's pixels with all its shades: ending_pics.py's skin and shadows, and the warm darker colours
    within 6 pixels of skin whatever their saturation (Kwon's neck and jaw are a deep red-brown here: left out,
    they were given the ST's plain dark red)."""
    sk, sh = ep.skin_parts(rgb)
    c = rgb.astype(float) / 255
    mx, mn = c.max(axis=-1), c.min(axis=-1)
    warm = (c[..., 0] == mx) & (c[..., 0] - c[..., 2] > 0.15) & (c[..., 1] >= c[..., 2]) & (mx >= 0.3)
    near = sk.copy()
    for _ in range(6):
        g = near.copy()
        g[1:, :] |= near[:-1, :]
        g[:-1, :] |= near[1:, :]
        g[:, 1:] |= near[:, :-1]
        g[:, :-1] |= near[:, 1:]
        near = g
    return sk | sh | (warm & near)


def cut(rgb, n=16, skin=SKIN, vivid=None):
    """rgb: (H, W, 3). Returns (the picture in n ST colours (H, W, 3), its colours as ST numbers, black first, the
    cost: the mean OKLab distance of a pixel from what it was). vivid: (chroma, weight): a colour at least that
    vivid (OKLab) counts weight times its pixels (content/endscr.py: the story's ending, Kwon's 43 pixels of red,
    merged into a salmon without it)."""
    h, w, _ = rgb.shape
    flat = rgb.reshape(-1, 3)
    cols, inv, cnt = np.unique(flat, axis=0, return_inverse=True, return_counts=True)
    inv = inv.reshape(-1)
    boost = skin_family(rgb).reshape(-1)
    wt = cnt.astype(float) + (skin - 1) * np.bincount(inv, weights=boost.astype(float), minlength=len(cols))
    lab = ep.oklab(cols.astype(float))
    if vivid:
        wt = wt * np.where(np.sqrt(lab[:, 1] ** 2 + lab[:, 2] ** 2) >= vivid[0], vivid[1], 1)
    black = int(np.argmin(cols.sum(axis=1)))
    groups = [[i] for i in range(len(cols))]

    def mean(g):
        return (lab[g] * wt[g, None]).sum(axis=0) / wt[g].sum()

    def landed(gs):
        """Each group's ST colour (black's group: black), and the groups by colour."""
        st = st_nearest(np.array([mean(g) for g in gs]))
        for k, g in enumerate(gs):
            if black in g:
                st[k] = 0
        by = {}
        for k, c in enumerate(st):
            by.setdefault(int(c), []).extend(gs[k])
        return by

    while True:
        by = landed(groups)
        if len(by) <= n:
            break
        best = None                                       # the cheapest pair to merge (Ward's cost)
        for a in range(len(groups)):
            for b in range(a + 1, len(groups)):
                wa, wb = wt[groups[a]].sum(), wt[groups[b]].sum()
                c = wa * wb / (wa + wb) * ((mean(groups[a]) - mean(groups[b])) ** 2).sum()
                if best is None or c < best[0]:
                    best = (c, a, b)
        _, a, b = best
        groups[a] += groups[b]
        del groups[b]
    pal = sorted(by)                                      # the ST colours, black (0) first
    for _ in range(12):                                   # each colour to its nearest, the means again
        near = ((lab[:, None, :] - ST_LAB[pal][None, :, :]) ** 2).sum(axis=2).argmin(axis=1)
        new = []
        for k in range(len(pal)):
            g = np.where(near == k)[0]
            new.append(pal[k] if pal[k] == 0 or not len(g) else int(st_nearest(mean(g)[None, :])[0]))
        new = sorted(set(new) | {0})
        if new == pal:
            break
        pal = new
    near = ((lab[:, None, :] - ST_LAB[pal][None, :, :]) ** 2).sum(axis=2).argmin(axis=1)
    cost = float((np.sqrt(((lab - ST_LAB[pal][near]) ** 2).sum(axis=1)) * cnt).sum() / cnt.sum())
    out = ST_RGB[np.array(pal)[near]][inv].reshape(h, w, 3).astype(np.uint8)
    return out, pal, cost, np.array(near)[inv].reshape(h, w)


def st_word(c):
    return (c >> 6) << 8 | (c >> 3 & 7) << 4 | c & 7


def ste_words(pal, rgb, idx):
    """pal's colours as 16 ST words with an STE's fourth bits (each gun's low bit in bit 3; an ST ignores it and
    shows the same colour; user 2026-11-19, the STE's 4,096 colours): of the two 4-bit levels on the ST's level
    (2q, 2q + 1), the nearer the mean of the source's pixels that colour stands for (rgb, idx: the picture and its
    colour numbers)."""
    rgb = np.asarray(rgb, dtype=float).reshape(-1, 3)
    idx = np.asarray(idx).reshape(-1)
    out = []
    for k, c in enumerate(pal):
        q = np.array([c >> 6, c >> 3 & 7, c & 7])
        sel = idx == k
        mean = rgb[sel].mean(axis=0) if sel.any() else q * 255 / 7
        lo = np.clip(np.round(mean * 15 / 255), 2 * q, 2 * q + 1).astype(int)
        out.append(int(sum((int(q[i]) | (int(lo[i]) & 1) << 3) << s for i, s in enumerate((8, 4, 0)))))
    return out + [0] * (16 - len(out))


def two_palettes(row=None):
    """The title for the ST's screen with two palettes: (the row they change at, the top's 16 colour words, the
    rest's, the pixels' colour numbers as rows). row None: the cheapest of ROWS."""
    rgb = np.array(Image.open(SRC).convert('RGB'))
    h = rgb.shape[0]
    best = None
    for r in ([row] if row else ROWS):
        _, pa, ca, ia = cut(rgb[:r])
        _, pb, cb, ib = cut(rgb[r:])
        c = (ca * r + cb * (h - r)) / h
        if best is None or c < best[0]:
            best = (c, r, pa, ia, pb, ib)
    _, r, pa, ia, pb, ib = best
    words = lambda pal: [st_word(c) for c in pal] + [0] * (16 - len(pal))
    return r, words(pa), words(pb), [list(map(int, line)) for line in np.vstack([ia, ib])]


SPLIT = 104                                               # the game's (src/st_title.i): the menu's band begins there
BAND = (104, 224)                                         # (menu.i MENU_DIM_TOP, MENU_DIM_END, + the top's 36 rows)
DIM = 4 / 10                                              # (menu.i MENU_DIM of content.i BIO_FADE_STEPS)
# The game's, since 2026-11-19 (the user: the title 200 rows on the ST, atari/title200.py): the ST's own picture,
# the screen its TOP_ST rows from the title's file and the first 188 of its Degas picture (the menu's rows 12 lower
# than the Amiga's: its submenus' titles under the logo), the palettes changed and the menu's band from SPLIT_ST
# (a row above the submenus' title row, menu.i MENU_TITLE_ROW 76 + 12: the logo's last row), no lower border.
SRC_ST = os.path.join(RE, 'assets', 'kit', 'title', 'title_st.png')
TOP_ST = 12
SPLIT_ST = 74                                             # (over the logo's foot: the user, "I don't care if the
BAND_ST = (74, 178)                                       # dimmed area covers part of the upper logo"; the band's
                                                          # end above the Tiertex and GO! logos: "please do not
                                                          # anchor it to the bottom"; the submenus' title 4 display
                                                          # lines after the palette's change, menu.i)


def screen(idx):
    """Rows of colour numbers as the ST's screen keeps them (four words a 16 pixels, plane 0 first)."""
    idx = np.asarray(idx, dtype=np.uint16)
    h, w = idx.shape
    g = idx.reshape(h, w // 16, 16)
    wt = (1 << np.arange(15, -1, -1)).astype(np.uint32)
    out = np.zeros((h, w // 16, 4), dtype='>u2')
    for p in range(4):
        out[:, :, p] = ((g >> p & 1) * wt).sum(axis=2)
    return out.tobytes()


def game_data(sticker_px=None, top_rows=TOP_ST, src_path=SRC_ST, split=SPLIT_ST, band_rows=BAND_ST):
    """The title as the game shows it on the ST (src/st_title.i; build.py --define ST): two palettes changed at
    SPLIT. Returns a dict: 'pal_a', 'pal_b' (16 colour words each), 'k' (the colour the lower palette's colour 15
    becomes in the menu's band: colour 15 is the menu's text there), 'top' (the first top_rows rows, the ST's
    screen format), 'pi1' (the last 200 rows as a Degas picture with the lower palette: the title's file),
    'rows' (all the rows' colour numbers), and with sticker_px (the sticker's pixels as the title's colour
    numbers, 31 see-through: content/title_data.py sticker_pixels) 'band': (its first row, its rows, those rows
    with the sticker on, the ST's format).
    The lower palette's colour 15: the one of its colours that the band (dimmed: DIM) loses least by giving to
    another (k): the pixels it has there by its distance from k dimmed, then as it is."""
    import struct
    SPLIT, BAND = split, band_rows
    src = Image.open(src_path)
    rgb = np.array(src.convert('RGB'))
    h = rgb.shape[0]
    _, pa, _, ia = cut(rgb[:SPLIT])
    _, pb, _, ib = cut(rgb[SPLIT:])
    pb = list(pb)
    lab = ST_LAB[pb]
    dim = ep.oklab(np.floor(ST[pb] * DIM) * 255 / 7)
    band = ib[BAND[0] - SPLIT:BAND[1] - SPLIT]
    best = None
    for c in range(1, len(pb)):
        n = int((band == c).sum())
        for k in range(len(pb)):
            if k != c:
                cost = (float(((dim[c] - dim[k]) ** 2).sum()) ** 0.5 + 0.1 * float(((lab[c] - lab[k]) ** 2).sum()) ** 0.5) * max(n, 1)
                if best is None or cost < best[0]:
                    best = (cost, c, k)
    _, c15, k = best
    if len(pb) == 16:                                     # (fewer than 16: colour 15 is free as it is)
        order = [i for i in range(16) if i != c15] + [c15]
        pb = [pb[i] for i in order]
        back = {old: new for new, old in enumerate(order)}
        ib = np.vectorize(back.get)(ib)
        k = back[k]
    else:
        k = 0
    wa, wb = ste_words(pa, rgb[:SPLIT], ia), ste_words(pb, rgb[SPLIT:], ib)   # (an STE's fourth bits too)
    rows = np.vstack([ia, ib])
    out = {'pal_a': wa, 'pal_b': wb, 'k': k, 'rows': rows, 'top': screen(rows[:top_rows]), 'split': SPLIT,
           'pi1': struct.pack('>H16H', 0, *wb) + screen(rows[top_rows:]) + bytes(160 * (200 - (h - top_rows)))
           + bytes(32)}                                   # (a Degas picture's 200 rows: the 200-row title's last 12 black)
    if sticker_px is not None:
        sp = np.frombuffer(sticker_px, dtype=np.uint8).reshape(h, 320)
        on = np.where((sp != 31).any(axis=1))[0]
        sy, sh = int(on[0]), int(on[-1] + 1 - on[0])
        spal = np.array(src.getpalette()[:96]).reshape(32, 3).astype(float)
        slab = ep.oklab(spal)
        with_s = rows.copy()
        for y in range(sy, sy + sh):                      # the sticker's colours: the nearest of the row's palette
            pal = ST_LAB[pa] if y < SPLIT else ST_LAB[pb]
            near = ((slab[:, None, :] - pal[None, :, :]) ** 2).sum(axis=2).argmin(axis=1)
            m = sp[y] != 31
            with_s[y, m] = near[sp[y, m]]
        out['band'] = (sy, sh, screen(with_s[sy:sy + sh]))
        out['rows_sticker'] = with_s
    return out


def preview(d, path, sticker=False):
    """The game's title as the ST shows it, a PNG (for the eye)."""
    rows = d['rows_sticker'] if sticker else d['rows']
    pal = lambda ws: np.array([[(w >> 8 & 7), (w >> 4 & 7), (w & 7)] for w in ws]) * 255 // 7
    a, b = pal(d['pal_a']), pal(d['pal_b'])
    sp = d.get('split', SPLIT)
    img = np.vstack([a[rows[:sp]], b[rows[sp:]]]).astype(np.uint8)
    Image.fromarray(img).save(path)


def swatches(pals, width, sq=14):
    im = Image.new('RGB', (width, sq * len(pals) + 2 * (len(pals) - 1)), (40, 40, 40))
    d = ImageDraw.Draw(im)
    for j, pal in enumerate(pals):
        for i, c in enumerate(pal):
            d.rectangle((i * (sq + 2), j * (sq + 2), i * (sq + 2) + sq - 1, j * (sq + 2) + sq - 1), fill=tuple(int(v) for v in c))
    return im


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RE, 'build', 'st', 'title')
    os.makedirs(out, exist_ok=True)
    src = Image.open(SRC)
    rgb = np.array(src.convert('RGB'))
    h, w, _ = rgb.shape
    one, pal1, cost1, idx1 = cut(rgb)
    im = Image.fromarray(idx1.astype(np.uint8), 'P')
    im.putpalette([int(v) for c in pal1 for v in ST_RGB[c]] + [0] * (768 - 3 * len(pal1)))
    im.save(os.path.join(out, 'title_one.png'))
    print(f'one palette: {len(pal1)} colours, a pixel {cost1:.4f} from what it was; ' + ' '.join(f'{st_word(c):03x}' for c in pal1))
    best = None
    for r in ROWS:
        a, pa, ca, _ = cut(rgb[:r])
        b, pb, cb, _ = cut(rgb[r:])
        c = (ca * r + cb * (h - r)) / h
        if best is None or c < best[0]:
            best = (c, r, a, pa, b, pb)
    cost2, row, a, pa, b, pb = best
    two = np.vstack([a, b])
    Image.fromarray(two).save(os.path.join(out, 'title_two.png'))
    print(f'two palettes, changed at row {row}: a pixel {cost2:.4f} from what it was; the top ' + ' '.join(f'{st_word(c):03x}' for c in pa)
          + '; the rest ' + ' '.join(f'{st_word(c):03x}' for c in pb))
    # the sheet: Tiertex's, the remaster's on the Amiga, the two cuts
    orig = Image.open(ORIGINAL)
    opal = np.array(orig.getpalette()[:48]).reshape(16, 3)
    spal = np.array(src.getpalette()[:96]).reshape(32, 3)
    used = sorted(set(src.tobytes()))
    panels = [('Tiertex\'s title, 16 colours, 320 x 200', orig.convert('RGB'), [opal]),
              (f'the remaster\'s on the Amiga, {len(used)} colours, 320 x 236', Image.fromarray(rgb), [spal[used[:16]], spal[used[16:]]]),
              (f'cut to the ST\'s 16 colours', Image.fromarray(one), [ST_RGB[pal1]]),
              (f'two ST palettes of 16, changed at row {row}', Image.fromarray(two), [ST_RGB[pa], ST_RGB[pb]])]
    z, gap, head = 2, 16, 14
    sheet = Image.new('RGB', (2 * (w * z + gap) + gap, 2 * (236 * z + head + 34 + gap) + gap), (40, 40, 40))
    d = ImageDraw.Draw(sheet)
    for k, (title, pic, pals) in enumerate(panels):
        x, y = gap + (k % 2) * (w * z + gap), gap + (k // 2) * (236 * z + head + 34 + gap)
        d.text((x, y), title, fill=(255, 255, 255))
        sheet.paste(pic.resize((pic.width * z, pic.height * z), Image.NEAREST), (x, y + head))
        sheet.paste(swatches(pals, w * z), (x, y + head + 236 * z + 2))
    sheet.save(os.path.join(out, 'compare.png'))
    print('written:', os.path.join(out, 'compare.png'))


if __name__ == '__main__':
    main()
