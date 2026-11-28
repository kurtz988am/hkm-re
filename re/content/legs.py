#!/usr/bin/env python3
"""The fighters' near legs (user 2026-11-12: Shepski's run under the legs, shepski.i sh_legs): the other's leg on
the viewer's side drawn over Shepski as he passes, its columns and rows by the other's picture.

content/legs.txt: [NAME], then lines "FRAME X0 X1 TOP" (the remaster's frames: the near leg's columns X0 to X1,
X1 not included, in px from the picture's left edge as it faces right, and its first row, TOP rows from the
picture's top, down to its bottom); a frame on two lines has two (Brutus's near hooves). A picture not listed:
no leg drawn (Shepski over all of it).

usage: legs.py show OUTDIR [NAME ...]   each one's walk and stance pictures (6, 15, 22, 23) x4 with a ruler
                                         (every 8 px; 16 px brighter), the legs.txt boxes in red, OUTDIR/NAME.png
       legs.py suggest [NAME ...]        legs.txt lines for the humans' walk and stance (6, 15; 22, 23 where they
                                         are walk pictures): the back leg (the near one, the fighter facing
                                         right: his right side to the viewer) over the bottom REACH rows (the
                                         strides' height, 27, and 3 more), its columns where it stands apart (its
                                         run left of the other); legs together: both (one run)
       legs.py asm LEGS.TXT OUT.i             the table as an include (src/sh_code.i shr_legtab: the game's now)
       legs.py build LEGS.TXT CODE.bin OUT.bin   (till 2026-11-15) src/sh_legs.s's code (assembled: its third word the
                                         table's offset, its end), then the table: 11 words, each character's
                                         list's offset from the table's start (0: none), then the lists: 4 bytes
                                         an entry (frame, X0, X1, TOP), $FF their end; padded to 8 bytes
                                         (content/frames.py: a data block, Shepski's frame 31)
Needs PIL (Pillow) for show."""
import os
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'model'))
import boxes as bx                                     # noqa: E402

NAMES = ['kwon', 'igor', 'shepski', 'maria', 'helga', 'miguel', 'brutus', 'hans', 'franz', 'sagan', 'merkeva']
SHOW = (6, 15, 22, 23)
WALKS = {'maria': (22, 23), 'helga': (22, 23)}       # (frames.i wk_turbo: their own walk pictures)
REACH = 30


def runs(row, least=5):
    """A row's runs of pixels (start, end), those narrower than least left out (a sword's tip, a whip)."""
    out, s = [], None
    for c, v in enumerate(list(row) + [False]):
        if v and s is None:
            s = c
        if not v and s is not None:
            if c - s >= least:
                out.append((s, c))
            s = None
    return out


def suggest(names):
    pics = pictures()
    for name in names or [n for n in NAMES if n not in ('shepski', 'brutus')]:
        print(f'[{name.upper()}]')
        for f in (6, 15) + WALKS.get(name, ()):
            if f not in pics[name]:
                continue
            w, h, _yo, mask, _rgb = pics[name][f]
            top = h - REACH
            back = [runs(mask[r])[0] for r in range(top, h) if runs(mask[r])]
            apart = [runs(mask[r])[0] for r in range(top, h) if len(runs(mask[r])) > 1]
            x0 = min(a for a, _b in back)
            x1 = max(b for _a, b in apart) if apart else max(b for _a, b in back)
            print(f'{f:<3d}{x0:4d}{x1:4d}{top:4d}')


def parse(path):
    out, cur = {}, None
    for n, line in enumerate(open(path, encoding='utf-8'), 1):
        s = line.split('#', 1)[0].strip()
        if not s:
            continue
        if s.startswith('['):
            cur = out.setdefault(NAMES.index(s[1:-1].lower()), [])
            continue
        v = [int(x) for x in s.split()]
        if cur is None or len(v) != 4 or not (0 <= v[0] < 32 and 0 <= v[1] < v[2] <= 255 and 0 <= v[3] < 255):
            sys.exit(f'{path} line {n}: expected "FRAME X0 X1 TOP" in a [NAME]')
        cur.append(tuple(v))
    return out


def build(src, code, out):
    legs = parse(src)
    code = open(code, 'rb').read()
    if struct.unpack('>H', code[8:10])[0] != len(code):
        sys.exit(f'{out}: the code\'s table offset is not its end')
    head, body = [], b''
    for c in range(len(NAMES)):
        if c not in legs:
            head.append(0)
            continue
        head.append(2 * len(NAMES) + len(body))
        body += b''.join(bytes(e) for e in legs[c]) + b'\xff'
    data = code + struct.pack(f'>{len(NAMES)}H', *head) + body
    data += bytes(-len(data) % 8)
    open(out, 'wb').write(data)
    print(f'{out}: {len(data)} bytes (the code {len(code)}), {sum(len(v) for v in legs.values())} legs')


def asm(src, out):
    """The table as an include for src/sh_code.i (shr_legtab; 2026-11-15: his code out of his frame 31): the 11
    words, each character's list's offset from the table (0: none), then the lists, $FF their end."""
    legs = parse(src)
    head, body = [], b''
    for c in range(len(NAMES)):
        if c not in legs:
            head.append(0)
            continue
        head.append(2 * len(NAMES) + len(body))
        body += b''.join(bytes(e) for e in legs[c]) + b'\xff'
    text = '; generated by content/legs.py from content/legs.txt. Do not edit.\n\tdc.w\t' \
        + ','.join(str(h) for h in head) + '\n'
    for i in range(0, len(body), 16):
        text += '\tdc.b\t' + ','.join(f'${b:02x}' for b in body[i:i + 16]) + '\n'
    open(out, 'w').write(text)
    print(f'{out}: {2 * len(NAMES) + len(body)} bytes, {sum(len(v) for v in legs.values())} legs')


def pictures():
    """{name: {frame: (W px, H, y offset, mask, rgb)}}: the remaster's, from build/sheets (as the model's)."""
    d = os.path.join(ROOT, 'build', 'sheets')
    img = open(os.path.join(ROOT, 'orig_game_0800.bin'), 'rb').read()
    tables, cur = {}, None
    for line in open(os.path.join(d, 'frames.txt')):
        t = line.split('#', 1)[0].strip()
        if t.startswith('['):
            cur = tables.setdefault(t[1:-1].lower(), [(0, 0, 0, 0)] * bx.FRAMES_MAX)
        elif t and cur is not None:
            v = [int(x) for x in t.split()]
            cur[v[0]] = tuple(v[1:5])
    out = {}
    for name, track in zip(bx.NAMES, bx.TRACKS):
        fn = os.path.join(d, f'{track:03d}_{name}.pi1')
        if os.path.exists(fn):
            xf = os.path.join(d, f'{name}.extras')
            out[name] = bx.frames(img, None, open(fn, 'rb').read(), tables[name],
                                  open(xf, 'rb').read() if os.path.exists(xf) else b'')
    return out


def show(outdir, names):
    from PIL import Image, ImageDraw
    os.makedirs(outdir, exist_ok=True)
    legs = parse(os.path.join(ROOT, 'content', 'legs.txt')) if os.path.exists(
        os.path.join(ROOT, 'content', 'legs.txt')) else {}
    pics = pictures()
    for name in names or [n for n in NAMES if n != 'shepski']:
        fr = pics[name]
        cells = [(f, fr[f]) for f in SHOW if f in fr]
        S, gap = 4, 24
        W = sum(w * S + gap for _f, (w, *_r) in cells) + gap
        H = max(h for _f, (_w, h, *_r) in cells) * S + 2 * gap
        page = Image.new('RGB', (W, H), (40, 40, 48))
        dr = ImageDraw.Draw(page)
        x = gap
        for f, (w, h, _yo, mask, rgb) in cells:
            y = H - gap - h * S
            for r in range(h):
                for c in range(w):
                    if mask[r][c]:
                        dr.rectangle((x + c * S, y + r * S, x + c * S + S - 1, y + r * S + S - 1), fill=rgb[r][c])
            for c in range(0, w + 1, 8):              # the ruler: every 8 px, 16 brighter, its number
                col = (200, 200, 90) if c % 16 == 0 else (110, 110, 60)
                dr.line((x + c * S, y - 6, x + c * S, H - gap + 4), fill=col)
                if c % 16 == 0:
                    dr.text((x + c * S + 1, H - gap + 6), str(c), fill=col)
            for r in range(0, h + 1, 8):
                dr.line((x - 6, y + r * S, x - 1, y + r * S), fill=(200, 200, 90))
                dr.text((x - 22, y + r * S - 5), str(r), fill=(200, 200, 90))
            for lf, x0, x1, top in legs.get(NAMES.index(name), []):
                if lf == f:
                    dr.rectangle((x + x0 * S, y + top * S, x + x1 * S - 1, y + h * S - 1), outline=(255, 40, 40))
            dr.text((x, 4), f'{name} {f}', fill=(255, 255, 255))
            x += w * S + gap
        page.save(os.path.join(outdir, f'{name}.png'))
        print(f'{outdir}/{name}.png: frames {[f for f, _ in cells]}')


if __name__ == '__main__':
    if sys.argv[1] == 'suggest':
        suggest(sys.argv[2:])
    elif sys.argv[1] == 'show':
        show(sys.argv[2], sys.argv[3:])
    elif sys.argv[1] == 'build':
        build(sys.argv[2], sys.argv[3], sys.argv[4])
    elif sys.argv[1] == 'asm':
        asm(sys.argv[2], sys.argv[3])
    else:
        sys.exit(__doc__)
