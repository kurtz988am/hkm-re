#!/usr/bin/env python3
"""The title pictures' credits strip from your own copy (user 2026-11-28: "Strip built from your copy"). The
remaster's titles (assets/kit/title/title_amiga.png, title_st.png: the user's, edited by hand) carry the original
title's credits (the Tiertex logo, the copyright line, the GO! logo: its rows STRIP-199, Tiertex's pixels), so
they never ship. The release has each as its .patch.png: the picture's pixels and palette, but in the strip's
rows a pixel the base has there is KEEP (32, magenta), only those that differ as they are. The base: the
original title (assets/sheets/024_title.png) with its credits as content/title_compose.py put them
(content/title_credits.py's layers, the two logos antialiased by content/title_aa.py), each gun to 4 bits, each
pixel the picture's nearest colour of 0-30 (a tie: the later, as Pillow's quantize had it for title_compose.py).

usage: python3 content/title_strip.py make [--force]   the patches from the pictures (one there and different
                                                       kept unless --force; release/make_release.py's)
       python3 content/title_strip.py apply [--force]  the pictures from the patches and your 024_title (a
                                                       release's: release/prepare.py; never in the source tree)
       python3 content/title_strip.py check            nothing written: each picture to its patch (a PNG) and
                                                       back, pixel for pixel and its palette; the patches there
                                                       too; the strip's rows of each hold no pixel of the
                                                       original's (KEEP, or another colour than its)"""
import os
import subprocess
import sys
import tempfile

from PIL import Image

RE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KIT = os.path.join(RE, 'assets', 'kit', 'title')
ORIGINAL = os.path.join(RE, 'assets', 'sheets', '024_title.png')
NAMES = ('title_amiga.png', 'title_st.png')
W, ROWS = 320, 200
STRIP = 174                                     # (the credits' first row: title_credits.py's GO! box)
KEEP, KEEP_RGB = 32, [255, 0, 255]
LAYERS = (('tiertex', '_aa'), ('copyright', ''), ('go', '_aa'))   # (title_compose.py AA=tiertex,go)


def die(msg):
    sys.exit(f'title_strip: {msg}')


def pixels(im):
    return list(im.get_flattened_data() if hasattr(im, 'get_flattened_data') else im.getdata())


def palette(im):
    pal = (im.getpalette() or [])[:96]
    return pal + [0] * (96 - len(pal))


def original():
    """(the original title's 4-bit RGB, rows STRIP-199; with its credits as title_compose.py put them)"""
    if not os.path.exists(ORIGINAL):
        die(f'{os.path.relpath(ORIGINAL, RE)} missing (release/prepare.py extracts it from your originals)')
    o = Image.open(ORIGINAL).convert('RGB')
    if o.size != (W, ROWS):
        o = o.resize((W, ROWS), Image.NEAREST)  # (as title_credits.py)
    plain = o.copy()
    env = {k: v for k, v in os.environ.items() if k != 'STRENGTH'}   # (title_aa.py's default, compose's)
    with tempfile.TemporaryDirectory() as tmp:
        def run(*args):
            r = subprocess.run([sys.executable] + list(args), capture_output=True, text=True, env=env)
            if r.returncode:
                die(f'{os.path.basename(args[0])}: {(r.stderr or r.stdout).strip()}')
        run(os.path.join(RE, 'content', 'title_credits.py'), ORIGINAL, tmp)
        for name, sfx in LAYERS:
            src = os.path.join(tmp, f'credits_{name}.png')
            if sfx:
                run(os.path.join(RE, 'content', 'title_aa.py'), src, src[:-4] + sfx + '.png')
            layer = Image.open(src[:-4] + sfx + '.png').convert('RGBA')
            box = layer.getchannel('A').getbbox()
            if box and box[1] < STRIP:
                die(f'credits_{name}: from row {box[1]}, above the strip ({STRIP})')
            o.paste(layer.convert('RGB'), (0, 0), layer.getchannel('A').point(lambda v: 255 if v > 127 else 0))

    def strip(im):
        return pixels(im.crop((0, STRIP, W, ROWS)).point(lambda v: round(v / 17) * 17))
    return strip(o), strip(plain)


def base(orig, pal):
    """the strip's rows of the original as the picture's colours"""
    cols = [tuple(pal[3 * i:3 * i + 3]) for i in range(31)]
    near = {}
    for c in set(orig):
        near[c] = min(range(31), key=lambda i: (sum((a - b) ** 2 for a, b in zip(c, cols[i])), -i))
    return [near[c] for c in orig]


def split(im):
    """(the rows above the strip's, the strip's): pixel lists"""
    if im.mode != 'P' or im.size[0] != W or im.size[1] < ROWS:
        die(f'{im.size[0]} x {im.size[1]} {im.mode}: indexed, {W} wide, {ROWS} rows at least expected')
    px = pixels(im)
    at = (im.size[1] - ROWS + STRIP) * W
    return px[:at], px[at:]


def patch_of(pic, orig):
    pal = palette(pic)
    above, strip = split(pic)
    if max(above + strip) >= KEEP:
        die(f'a colour of {KEEP} or more (KEEP\'s)')
    out = Image.new('P', pic.size)
    out.putpalette(pal + KEEP_RGB)
    out.putdata(above + [KEEP if p == q else p for p, q in zip(strip, base(orig, pal))])
    return out


def picture_of(patch, orig):
    pal = palette(patch)
    above, strip = split(patch)
    if KEEP in above:
        die('KEEP above the strip\'s rows')
    out = Image.new('P', patch.size)
    out.putpalette(pal)
    out.putdata(above + [q if p == KEEP else p for p, q in zip(strip, base(orig, pal))])
    return out


def same(a, b):
    return a.size == b.size and palette(a) == palette(b) and pixels(a) == pixels(b)


def strip_test(patch, orig, plain):
    """(the strip's pixels, KEEP, shipped, shipped as the original has it there: by colour number or RGB)"""
    pal = palette(patch)
    _, strip = split(patch)
    b = base(orig, pal)
    keep = sum(p == KEEP for p in strip)
    bad = sum(p != KEEP and (p == q or tuple(pal[3 * p:3 * p + 3]) in (o, r))
              for p, q, o, r in zip(strip, b, orig, plain))
    return len(strip), keep, len(strip) - keep, bad


def main():
    args = sys.argv[1:]
    force = '--force' in args
    mode = [a for a in args if a != '--force']
    if mode not in (['make'], ['apply'], ['check']):
        sys.exit(__doc__)
    mode = mode[0]
    if mode == 'apply' and os.path.exists(os.path.join(RE, 'NOTES.md')):
        die('this is the source tree (its pictures are the user\'s): apply is a release\'s')
    orig, plain = original()
    bad = 0
    for name in NAMES:
        pic_p = os.path.join(KIT, name)
        patch_p = pic_p[:-4] + '.patch.png'
        if mode == 'apply':
            if not os.path.exists(patch_p):
                die(f'{os.path.basename(patch_p)} missing')
            if os.path.exists(pic_p) and not force:
                die(f'{name} is there already: --force to make it again')
            picture_of(Image.open(patch_p), orig).save(pic_p)
            print(f'{name}: made from {os.path.basename(patch_p)} and your 024_title')
            continue
        pic = Image.open(pic_p)
        patch = patch_of(pic, orig)
        with tempfile.TemporaryDirectory() as tmp:     # (through a PNG, as it ships)
            t = os.path.join(tmp, 'p.png')
            patch.save(t)
            back = picture_of(Image.open(t), orig)
        n, keep, shipped, hits = strip_test(patch, orig, plain)
        top = pic.size[1] - ROWS + STRIP
        ok = same(back, pic) and not hits
        bad += not ok
        print(f'{name}: the strip (rows {top}-{pic.size[1] - 1}) {n} pixels: {keep} KEEP, {shipped} shipped, '
              f'{hits} as the original has them; its patch gives the picture '
              + ('back, pixel for pixel and its palette' if same(back, pic) else 'NOT BACK'))
        if mode == 'check':
            if os.path.exists(patch_p):
                on = Image.open(patch_p)
                fine = same(picture_of(on, orig), pic) and not strip_test(on, orig, plain)[3]
                bad += not fine
                print(f'  {os.path.basename(patch_p)} (there): ' + ('gives it too' if fine else 'STALE OR UNCLEAN'))
            continue
        if not ok:
            continue
        if os.path.exists(patch_p):
            if same(Image.open(patch_p), patch):
                print(f'  {os.path.basename(patch_p)}: as it is')
                continue
            if not force:
                die(f'{os.path.basename(patch_p)} is there and differs: --force to make it again')
        patch.save(patch_p)
        print(f'  -> {os.path.basename(patch_p)}')
    if bad:
        die(f'{bad} failed')


if __name__ == '__main__':
    main()
