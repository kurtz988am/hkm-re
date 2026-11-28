#!/usr/bin/env python3
"""The end screens' pictures brought down to the game's size and colours (user 2026-11-14: "the choice of
colours must prioritise the preservation of skin": the first trials' median cut left Maria, Kwon and Merkeva
pale and Helga's body without its shading).

reduce(path, w, h, n, method, skin): the picture (1280 x 800) at w x h in n of the Amiga's 12-bit colours, no
dithering: (indices, palette as R, G, B, ..).
  The colours: the skin's first, then the scenery's with what is left (a first try, one k-means over all the
  pixels with the skin's counting 8 times, gave the skin six tones and took Kwon's official his red, Helga's
  hair and tulips their yellow). Skin: a warm, light, moderately saturated pixel (hue 6-42 degrees,
  saturation 0.16-0.66, value 0.60 up), and its shadows: the same hues darker (value 0.35 up) within 2 pixels
  of it (not the scenery's wood). By the skin's share of the picture 0 (under 0.3%), 2 (under 2%), 3 (under
  6%) or 4 of the colours (one more of 32) are a k-means of the skin's pixels alone, in OKLab (a space where
  equal steps look equal); the others a k-means of the rest, a vivid pixel counting more (1 + 6 x its
  chroma: a small red or yellow is not averaged away into its neighbours). Each centre then the nearest
  12-bit colour.
  method "box": each pixel the mean of its area (in linear light), then its nearest colour; "mode": the picture
  given its colours at full size, each pixel the colour most of its area has (crisper; thin lines can go).
usage: ending_pics.py preview OUT.png W H N IMAGE.png..     each picture: the mean alone (all its colours), then
                                                          median cut + mode (the first trials'), k-means
                                                          with the skin's weight: box, mode
       ending_pics.py sheet OUT.png METHOD IMAGE.png.. -- STORY.png  the gauntlet's at 192 x 120 in 16, the
                                                          story's at 320 x 200 in 32
       ending_pics.py write OUTDIR NAME=IMAGE.png ..      the game's pictures (user 2026-11-14: "all_skin_box
                                                          wins it"): OUTDIR/NAME.png, indexed, box, skin
                                                          first; "story" 320 x 200 in 32 colours, the others
                                                          192 x 120 in 16; colour 0 black (each one's darkest:
                                                          the screen's border and the margins are colour 0).
                                                          From then on OUTDIR's files are the sources
                                                          (build.py), the user's to touch up: not written
                                                          over one that is there unless --force."""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

def lin(c):
    c = c / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def unlin(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055) * 255.0


HUE = 2.0                                      # the colour axes' weight against lightness (below)


def oklab(rgb):
    """sRGB 0-255 (.., 3) -> OKLab, its two colour axes stretched HUE times: a pale yellow is then farther from
    white than a cloud's shade is (as it was, Helga's blonde hair and the yellow tulips went white and red)."""
    r = lin(np.asarray(rgb, dtype=np.float64))
    l = np.cbrt(0.4122214708 * r[..., 0] + 0.5363325363 * r[..., 1] + 0.0514459929 * r[..., 2])
    m = np.cbrt(0.2119034982 * r[..., 0] + 0.6806995451 * r[..., 1] + 0.1073969566 * r[..., 2])
    s = np.cbrt(0.0883024619 * r[..., 0] + 0.2817188376 * r[..., 1] + 0.6299787005 * r[..., 2])
    return np.stack([0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
                     HUE * (1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s),
                     HUE * (0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)], axis=-1)


def unoklab(lab):
    A, B = lab[..., 1] / HUE, lab[..., 2] / HUE
    l = (lab[..., 0] + 0.3963377774 * A + 0.2158037573 * B) ** 3
    m = (lab[..., 0] - 0.1055613458 * A - 0.0638541728 * B) ** 3
    s = (lab[..., 0] - 0.0894841775 * A - 1.2914855480 * B) ** 3
    return unlin(np.stack([4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
                           -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
                           -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s], axis=-1))


def skin_parts(rgb):
    """(skin, shadow): the skin's pixels, and its shadows' (warm and darker, within 2 pixels of skin)."""
    c = np.asarray(rgb, dtype=np.float64) / 255.0
    mx, mn = c.max(axis=-1), c.min(axis=-1)
    d = mx - mn
    sat = np.where(mx > 0, d / np.maximum(mx, 1e-9), 0)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    hue = np.where(d > 0, np.where(mx == r, ((g - b) / np.maximum(d, 1e-9)) % 6,
                                    np.where(mx == g, (b - r) / np.maximum(d, 1e-9) + 2,
                                             (r - g) / np.maximum(d, 1e-9) + 4)) * 60, 0)
    warm = (hue >= 6) & (hue <= 42) & (sat >= 0.16)
    skin = warm & (sat <= 0.66) & (mx >= 0.60)
    near = skin.copy()
    for _ in range(2):                                      # (grown by a pixel each way, twice)
        g2 = near.copy()
        g2[1:, :] |= near[:-1, :]
        g2[:-1, :] |= near[1:, :]
        g2[:, 1:] |= near[:, :-1]
        g2[:, :-1] |= near[:, 1:]
        near = g2
    shadow = warm & ~skin & (mx >= 0.35) & (sat <= 0.80) & near
    return skin, shadow


def kmeans(pts, wts, k, seed=1, rounds=40):
    rng = np.random.default_rng(seed)
    cen = [pts[int(np.argmax(wts * ((pts - (pts * wts[:, None]).sum(0) / wts.sum()) ** 2).sum(1)))]]
    d = ((pts - cen[0]) ** 2).sum(1)
    for _ in range(1, k):                                   # (the farthest weighted point each time: no chance)
        cen.append(pts[int(np.argmax(d * wts))])
        d = np.minimum(d, ((pts - cen[-1]) ** 2).sum(1))
    cen = np.array(cen)
    for _ in range(rounds):
        near = ((pts[:, None, :] - cen[None, :, :]) ** 2).sum(2).argmin(1)
        new = cen.copy()
        for j in range(k):
            m = near == j
            if m.any():
                new[j] = (pts[m] * wts[m, None]).sum(0) / wts[m].sum()
        if np.allclose(new, cen, atol=1e-6):
            break
        cen = new
    del rng
    return cen


def small(path, w, h):
    """The picture at w x h, each pixel its area's mean in linear light (sRGB 0-255 floats)."""
    src = np.asarray(Image.open(path).convert('RGB'), dtype=np.float64)
    out = [np.asarray(Image.fromarray(lin(src[..., c]).astype(np.float32), 'F').resize((w, h), Image.BOX))
           for c in range(3)]
    return unlin(np.stack(out, axis=-1).astype(np.float64)), src


def nearest(lab, cen, chunk=20000):
    flat = lab.reshape(-1, 3)
    out = np.concatenate([((flat[i:i + chunk, None, :] - cen[None, :, :]) ** 2).sum(2).argmin(1)
                          for i in range(0, len(flat), chunk)])
    return out.reshape(lab.shape[:-1])


def reduce(path, w, h, n, method='box', skin=True):
    sm, src = small(path, w, h)
    lab = oklab(sm)
    pts = lab.reshape(-1, 3)
    if skin:
        sk, sh = skin_parts(sm)
        share = sk.mean()
        ks = (0 if share < 0.003 else 2 if share < 0.02 else 3 if share < 0.06 else 4) + (1 if n > 16 and share >= 0.003 else 0)
    else:
        sk = sh = np.zeros(sm.shape[:2], dtype=bool)
        share, ks = 0.0, 0
    grp = (sk | sh).reshape(-1)
    rest = pts[~grp]
    vivid = 1 + 6 * np.sqrt(rest[:, 1] ** 2 + rest[:, 2] ** 2) / HUE
    cen = kmeans(rest, vivid, n - ks)
    if ks:
        cen = np.concatenate([cen, kmeans(pts[grp], np.where(sk.reshape(-1)[grp], 1.0, 0.6), ks)])
    pal = np.clip(np.rint(unoklab(cen) / 17.0), 0, 15).astype(int) * 17          # 12-bit colours
    err = ((pts[:, None, :] - oklab(pal)[None, :, :]) ** 2).sum(2).min(1)
    for i in range(len(pal)):                               # (two centres one 12-bit colour: the second
        if any((pal[i] == pal[j]).all() for j in range(i)):  # the worst-served pixel's instead)
            j = int(np.argmax(err))
            pal[i] = np.clip(np.rint(sm.reshape(-1, 3)[j] / 17.0), 0, 15).astype(int) * 17
            err = np.minimum(err, ((pts - oklab(pal[i])) ** 2).sum(1))
    order = np.argsort(oklab(pal)[:, 0])                                            # (darkest first)
    pal = pal[order]
    cen = oklab(pal)
    reduce.last = (float(share), ks)
    if method == 'box':
        idx = nearest(oklab(sm), cen)
    else:
        full = nearest(oklab(src), cen)
        H, W = full.shape
        idx = np.zeros((h, w), dtype=np.int64)
        for y in range(h):
            y0, y1 = y * H // h, max((y + 1) * H // h, y * H // h + 1)
            for x in range(w):
                x0, x1 = x * W // w, max((x + 1) * W // w, x * W // w + 1)
                idx[y, x] = np.bincount(full[y0:y1, x0:x1].ravel(), minlength=n).argmax()
    return idx.astype(np.uint8), [int(v) for v in pal.reshape(-1)]


def picture(idx, pal, z=1):
    im = Image.fromarray(idx, 'P')
    im.putpalette(list(pal) + [0] * (768 - len(pal)))
    return im.convert('RGB').resize((idx.shape[1] * z, idx.shape[0] * z), Image.NEAREST)


def swatch(pal, w, h=10):
    n = len(pal) // 3
    im = Image.new('RGB', (w, h))
    d = ImageDraw.Draw(im)
    for i in range(n):
        d.rectangle((i * w // n, 0, (i + 1) * w // n - 1, h - 1), fill=tuple(pal[3 * i:3 * i + 3]))
    return im


def preview(out, w, h, n, takes):
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import ending_trials as T
    z = 3
    cols = ('the mean alone (every colour)', 'median cut, mode (the first trials)',
            'skin first, box', 'skin first, mode')
    sheet = Image.new('RGB', (4 * (w * z + 8), len(takes) * (h * z + 36)), (30, 30, 30))
    d = ImageDraw.Draw(sheet)
    for r, t in enumerate(takes):
        y = r * (h * z + 36)
        sm, _src = small(t, w, h)
        old_idx, old_pal = T.reduce(t, w, h, n, 'mode')
        pics = [(Image.fromarray(np.clip(np.rint(sm), 0, 255).astype(np.uint8)).resize((w * z, h * z), Image.NEAREST), None),
                (picture(old_idx, old_pal, z), old_pal)]
        for m in ('box', 'mode'):
            idx, pal = reduce(t, w, h, n, m)
            pics.append((picture(idx, pal, z), pal))
        for c, (im, pal) in enumerate(pics):
            x = c * (w * z + 8)
            d.text((x + 2, y + 4), f'{os.path.basename(t)[:-4]}: {cols[c]}', fill=(255, 255, 255))
            sheet.paste(im, (x, y + 20))
            if pal:
                sheet.paste(swatch(pal, w * z), (x, y + 22 + h * z))
        print(os.path.basename(t), 'skin %.1f%% of the picture, %d colours' % (100 * reduce.last[0], reduce.last[1]), flush=True)
    sheet.save(out)


def sheet(out, method, gauntlet, story):
    z = 2
    cw, ch = 192 * z + 8, 120 * z + 36
    rows = (len(gauntlet) + 3) // 4
    im = Image.new('RGB', (4 * cw, 400 + 36 + rows * ch), (30, 30, 30))
    d = ImageDraw.Draw(im)
    idx, pal = reduce(story, 320, 200, 32, method)
    d.text((2, 4), f'{os.path.basename(story)[:-4]}: 320 x 200, 32 colours, skin first, {method}', fill=(255, 255, 255))
    im.paste(picture(idx, pal, 2), (0, 20))
    im.paste(swatch(pal, 640), (0, 422))
    for i, t in enumerate(gauntlet):
        x, y = (i % 4) * cw, 436 + (i // 4) * ch
        idx, pal = reduce(t, 192, 120, 16, method)
        d.text((x + 2, y + 4), f'{os.path.basename(t)[:-4]}: 192 x 120, 16 colours', fill=(255, 255, 255))
        im.paste(picture(idx, pal, z), (x, y + 20))
        im.paste(swatch(pal, 192 * z), (x, y + 22 + 120 * z))
        print(os.path.basename(t), 'skin %.1f%% of the picture, %d colours' % (100 * reduce.last[0], reduce.last[1]), flush=True)
    im.save(out)


def write(outdir, pairs, force):
    os.makedirs(outdir, exist_ok=True)
    for pair in pairs:
        name, take = pair.split('=')
        out = os.path.join(outdir, name + '.png')
        if os.path.exists(out) and not force:
            print(f'{out}: there already, left as it is')
            continue
        w, h, n = (320, 200, 32) if name == 'story' else (192, 120, 16)
        idx, pal = reduce(take, w, h, n, 'box')
        was = ''.join('%X' % (v // 17) for v in pal[:3])
        pal[:3] = [0, 0, 0]
        im = Image.fromarray(idx, 'P')
        im.putpalette(pal)
        im.save(out)
        print(f'{out}: {w} x {h}, {n} colours (colour 0 was {was}), skin {100 * reduce.last[0]:.1f}%: '
              f'{reduce.last[1]} colours', flush=True)


if __name__ == '__main__':
    if sys.argv[1] == 'write':
        write(sys.argv[2], [a for a in sys.argv[3:] if a != '--force'], '--force' in sys.argv)
    elif sys.argv[1] == 'preview':
        preview(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5]), sys.argv[6:])
    elif sys.argv[1] == 'sheet':
        cut = sys.argv.index('--')
        sheet(sys.argv[2], sys.argv[3], sys.argv[4:cut], sys.argv[cut + 1])
    else:
        sys.exit(__doc__)
