#!/usr/bin/env python3
"""Hit boxes derived from the frames (migration step 3 of docs/moveset_design.md), drawn for review.

usage: boxes.py GAME_0800.BIN SHEET_DIR FIXED_DIR OUTDIR [CORRECTIONS.TXT [ASM.I]]
       boxes.py --sheets DIR GAME_0800.BIN SHEET_DIR FIXED_DIR CORRECTIONS.TXT

--sheets (the remaster's new frames, content/frames.py build): for each character with a composed sheet
in DIR, its boxes from that sheet and its extended table (DIR/frames.txt, frames 0-23; a missing one:
frame 16's), corrections as for the others: DIR/NAME.boxes, FRAMES_MAX (32) records of 12 bytes as box_tables',
appended to the sheet on the disk by build.py (pack.i pack_tables).

For every fighter and frame, from the frame's mask (the pixels that are not background):
  body box    where the fighter can be hit: the solid part of the mask, i.e. the columns at least
              SOLID as tall as its tallest one (so a rifle barrel, a sword, a tray or an outstretched
              arm is not body); on an attack frame only up to the guard pose's front edge (+ MARGIN),
              so a fist or a foot is not body;
  attack box  on the attack frames (2, 3 jump attacks; 4 crouching punch; 5 sweep; $A high kick;
              $E punch): the limb that reaches furthest beyond the guard pose's front edge: the
              row reaching furthest, and the run of rows around it reaching at least REACH of
              that far (so a knee that also passes the line is not taken for the fist).
Boxes are facing right, in pixels: x from the fighter's back edge (the game's x), y from the feet
(negative = up), as the game places frames (draw_frame: bottom at feet - the frame's y offset).
Hand corrections (content/boxes.txt) replace derived boxes per fighter and frame, add body boxes
(a hand, an elbow: what the solid part leaves out), shrunk to the frame's pixels or (body*) as
given, or trim the top of all of a fighter's body boxes (hair, a hat). Writes
OUTDIR/NAME.png per fighter (body green, attack red, corrected ones thicker, the guard's front
dotted) and OUTDIR/boxes.txt (all the boxes as used); with ASM.I, also the game's box tables
(src/boxes_data.i, src/engine.i box_hits): per fighter (Kwon, then the enemies in order) and frame
(0-17; a missing one: frame 16's, as drawn), 12 bytes: body, second body, attack, each x0, x1
(unsigned) and y0, y1 (signed), as above; x1 = 0: no such box.
"""
import os
import struct
import sys
try:                                              # (only for the pictures: without PIL, the boxes alone)
    from PIL import Image, ImageDraw
except ImportError:
    Image = ImageDraw = None

ORG = 0x800
NAMES = ['kwon', 'igor', 'shepski', 'maria', 'helga', 'miguel', 'brutus', 'hans', 'franz', 'sagan', 'merkeva']
TRACKS = [42, 54, 60, 72, 78, 90, 96, 108, 114, 126, 132]
ATTACK = {2: 'jump kick (fwd)', 3: 'jump kick', 4: 'crouch punch', 5: 'sweep', 0xA: 'high kick', 0xE: 'punch'}
GUARD = 0xF
MARGIN = 4
REACH = 0.5
SOLID = 0.3
SCALE = 2
FRAMES_MAX = 32                                   # a fighter's frames in the remaster (src/pack.i)


def frames(img, table, pi, entries=None, extras=b''):
    """{frame: (W px, H, y offset, mask rows (lists of bools), rgb rows)} from a fighter's sheet (entries:
    its table as (offset, W, H, y offset) by frame, else the image's at table; an offset of $8000 on:
    a block in extras, content/frames.py's new pictures: 4 planes, rows of W words)."""
    pal = [struct.unpack('>H', pi[2 + 2 * k:4 + 2 * k])[0] for k in range(16)]
    rgb = [(((c >> 8) & 7) * 255 // 7, ((c >> 4) & 7) * 255 // 7, (c & 7) * 255 // 7) for c in pal]
    px = pi[34:34 + 32000]

    def colour(x, y):
        g, b, v = x // 16, 15 - x % 16, 0
        for p in range(4):
            w = struct.unpack('>H', px[y * 160 + g * 8 + p * 2:y * 160 + g * 8 + p * 2 + 2])[0]
            v |= ((w >> b) & 1) << p
        return v

    out = {}
    for f in range(len(entries) if entries else 18):
        off, W, H, yo = entries[f] if entries else struct.unpack('>4H', img[table + 8 * f - ORG:table + 8 * f + 8 - ORG])
        if off == 0 or H == 0:
            continue
        if off & 0x8000:                          # a new picture's block
            b, plane = (off & 0x7FFF) * 2, 2 * W * H  # (its place in words)
            bit = lambda p, r, c: (extras[b + p * plane + r * 2 * W + c // 8] >> (7 - c % 8)) & 1
            cols = [[sum(bit(p, r, c) << p for p in range(4)) for c in range(16 * W)] for r in range(H)]
            out[f] = (16 * W, H, yo, [[v != 0 for v in row] for row in cols], [[rgb[v] for v in row] for row in cols])
            continue
        top, x0 = off // 40 - (H - 1), (off % 40) * 8
        cols = [[colour(x0 + c, top + r) for c in range(16 * W)] for r in range(H)]
        out[f] = (16 * W, H, yo, [[v != 0 for v in row] for row in cols], [[rgb[v] for v in row] for row in cols])
    return out


def bbox(mask, keep=lambda c: True):
    xs = [c for row in mask for c, v in enumerate(row) if v and keep(c)]
    ys = [r for r, row in enumerate(mask) if any(v and keep(c) for c, v in enumerate(row))]
    return (min(xs), max(xs) + 1, min(ys), max(ys) + 1) if xs else None


def limb(mask, front):
    """The furthest-reaching limb beyond x = front: (x0, x1, y0, y1) in the frame, or None."""
    reach = [max((c for c, v in enumerate(row) if v), default=-1) + 1 - front for row in mask]
    tip = max(reach)
    if tip <= 0:
        return None
    r0 = r1 = reach.index(tip)
    while r0 > 0 and reach[r0 - 1] >= tip * REACH:
        r0 -= 1
    while r1 < len(mask) - 1 and reach[r1 + 1] >= tip * REACH:
        r1 += 1
    return (front, front + tip, r0, r1 + 1)


def solid(mask):
    """The columns at least SOLID as tall as the tallest: the body, not what it holds out."""
    heights = [sum(row[c] for row in mask) for c in range(len(mask[0]))]
    top = max(heights)
    return {c for c, n in enumerate(heights) if n >= top * SOLID}


def derive(fr, corrections=None):
    """{frame: (body boxes, attack, corrected)}; boxes (x0, x1, y0, y1) in pixels from the back edge /
    the feet."""
    g = fr.get(GUARD)
    front = bbox(g[3])[1] + MARGIN if g else None
    res = {}
    for f, (w, h, yo, mask, _rgb) in fr.items():
        place = lambda b: None if b is None else (b[0], b[1], b[2] - h - yo, b[3] - h - yo)
        cols = solid(mask)
        if f in ATTACK and front is not None:
            body = place(bbox(mask, lambda c: c in cols and c < front))
            atk = place(limb(mask, front))
        else:
            body, atk = place(bbox(mask, lambda c: c in cols)), None
        trim = (corrections or {}).get('all', {}).get('trim-top', 0)
        if body and trim:
            body = (body[0], body[1], body[2] + trim, body[3])
        body, fixed = [body] if body else [], set()
        for kind, box in (corrections or {}).get(f, {}).items():
            fixed.add(kind)
            if kind == 'body':
                body = [box] if box else []       # ("body -": none, e.g. Shepski's run under the legs)
            elif kind == 'attack':
                atk = box
        body += (corrections or {}).get(f, {}).get('body*', [])
        for x0, x1, y0, y1 in (corrections or {}).get(f, {}).get('body+', []):
            r0, r1 = y0 + h + yo, y1 + h + yo
            sub = [[v and x0 <= c < x1 and r0 <= r < r1 for c, v in enumerate(row)] for r, row in enumerate(mask)]
            if place(bbox(sub)):
                body.append(place(bbox(sub)))
        res[f] = (body, atk, fixed)
    return res, front


def corrections(path, remaster=False):
    """content/boxes.txt -> {NAME: {frame: {'body' / 'attack': box or None, 'body+': [box]}}}; lines starting
    "remaster" only for the remaster's boxes (remaster(): its own gameplay, user), after the others."""
    out, cur = {}, None
    for n, line in enumerate(open(path, encoding='utf-8'), 1):
        s = line.split('#', 1)[0].strip()
        if not s:
            continue
        if s.startswith('remaster '):
            if not remaster:
                continue
            s = s[len('remaster '):].strip()
        if s.startswith('['):
            cur = out.setdefault(s.strip('[]').upper(), {})
            continue
        f, kind, *v = s.split()
        if f == 'all' and kind == 'trim-top' and len(v) == 1 and cur is not None:
            cur.setdefault('all', {})[kind] = int(v[0])
            continue
        if cur is None or kind not in ('body', 'body+', 'body*', 'attack') or not (v == ['-'] or len(v) == 4):
            sys.exit(f'{path}:{n}: expected "FRAME body|body+|body*|attack X0 X1 Y0 Y1" (or "body -", "attack -") in a [NAME]')
        box = None if v == ['-'] else tuple(int(x) for x in v)
        if kind in ('body+', 'body*'):
            if box is None:                       # ("body+ -": none, e.g. a remaster picture in place)
                cur.setdefault(int(f, 0), {})[kind] = []
                continue
            cur.setdefault(int(f, 0), {}).setdefault(kind, []).append(box)
        else:
            cur.setdefault(int(f, 0), {})[kind] = box
    return out


def render(name, fr, boxes, front, path):
    if Image is None:
        return
    cells = []
    for f in sorted(fr):
        w, h, yo, mask, rgb = fr[f]
        im = Image.new('RGB', (w, h), (40, 40, 48))
        for r in range(h):
            for c in range(w):
                if mask[r][c]:
                    im.putpixel((c, r), rgb[r][c])
        im = im.resize((w * SCALE, h * SCALE), Image.NEAREST)
        d = ImageDraw.Draw(im)
        body, atk, fixed = boxes[f]
        extra = 'body*' if 'body*' in fixed else 'body+'
        drawn = [(b, (0, 255, 0), 'body' if i == 0 else extra) for i, b in enumerate(body)]
        for box, col, kind in drawn + [(atk, (255, 40, 40), 'attack')]:
            if box:
                x0, x1, y0, y1 = box
                y0, y1 = y0 + h + yo, y1 + h + yo        # back to the frame's rows
                d.rectangle([x0 * SCALE, y0 * SCALE, x1 * SCALE - 1, y1 * SCALE - 1], outline=col,
                            width=4 if kind in fixed else 2)
        if front is not None and front < w:
            for yy in range(0, h * SCALE, 6):
                d.line([(front * SCALE, yy), (front * SCALE, yy + 2)], fill=(255, 255, 0))
        cells.append((f, im))
    pad, lh = 8, 14
    width = sum(im.width + pad for _f, im in cells) + pad
    height = max(im.height for _f, im in cells) + lh * 2 + pad
    page = Image.new('RGB', (width, height), (16, 16, 16))
    d = ImageDraw.Draw(page)
    x = pad
    base = height - pad
    for f, im in cells:
        page.paste(im, (x, base - im.height))
        d.text((x, 2), f'{f}' + (f' {ATTACK[f]}' if f in ATTACK else ''), fill=(230, 230, 230))
        x += im.width + pad
    d.text((pad, lh), f'{name}: green body, red attack, yellow dots: guard front + {MARGIN} px', fill=(160, 160, 160))
    page.save(path)


def record(boxes, f):
    """A frame's 12 bytes as box_tables: body, second body, attack, each x0, x1 (unsigned), y0, y1
    (signed); a missing frame: frame 16's."""
    body, atk, _fixed = boxes.get(f) or boxes[0x10]
    out = b''
    for b in (body + [None, None])[:2] + [atk]:
        if b is None:
            out += bytes(4)
            continue
        x0, x1, y0, y1 = b
        assert 0 <= x0 < x1 <= 255 and -128 <= y0 < y1 <= 127, (f, b)
        out += struct.pack('>BBbb', x0, x1, y0, y1)
    return out


def remaster(argv):
    d, img_path, sheets, fixed, corr_path = argv
    img = open(img_path, 'rb').read()
    corr = corrections(corr_path, remaster=True)
    tables, cur = {}, None
    for line in open(os.path.join(d, 'frames.txt')):
        t = line.split('#', 1)[0].strip()
        if t.startswith('['):
            cur = tables.setdefault(t[1:-1].lower(), [(0, 0, 0, 0)] * FRAMES_MAX)
        elif t and cur is not None:
            v = [int(x) for x in t.split()]
            cur[v[0]] = tuple(v[1:5])
    n = 0
    for name, track in zip(NAMES, TRACKS):
        fn = os.path.join(d, f'{track:03d}_{name}.pi1')
        if not os.path.exists(fn):
            continue
        xf = os.path.join(d, f'{name}.extras')
        fr = frames(img, None, open(fn, 'rb').read(), tables[name], open(xf, 'rb').read() if os.path.exists(xf) else b'')
        boxes, _front = derive(fr, corr.get(name.upper()))
        open(os.path.join(d, f'{name}.boxes'), 'wb').write(b''.join(record(boxes, f) for f in range(FRAMES_MAX)))
        n += 1
    print(f'boxes: {n} composed sheet(s) in {d}')


def main():
    if sys.argv[1] == '--sheets':
        return remaster(sys.argv[2:7])
    img = open(sys.argv[1], 'rb').read()
    sheets, fixed, out = sys.argv[2:5]
    corr = corrections(sys.argv[5]) if len(sys.argv) > 5 else {}
    os.makedirs(out, exist_ok=True)
    u32 = lambda a: struct.unpack('>I', img[a - ORG:a - ORG + 4])[0]
    tables = [0x25E0] + [u32(0x2594 + 4 * i) for i in range(10)]
    every = []
    lines = ['# GENERATED: rewritten on every run; corrections go in content/boxes.txt.',
             '# Hit boxes derived from the frames (model/boxes.py). Facing right, in pixels: x from the',
             '# back edge, y from the feet (negative = up). body x0 x1 y0 y1 | attack x0 x1 y0 y1 (- = none)']
    for name, track, table in zip(NAMES, TRACKS, tables):
        fn = f'{track:03d}_{name}.pi1'
        p = os.path.join(fixed, fn) if os.path.exists(os.path.join(fixed, fn)) else os.path.join(sheets, fn)
        fr = frames(img, table, open(p, 'rb').read())
        boxes, front = derive(fr, corr.get(name.upper()))
        every.append((name, boxes))
        render(name, fr, boxes, front, os.path.join(out, f'{name}.png'))
        lines.append(f'[{name.upper()}]')
        for f in sorted(boxes):
            b, a, _fixed = boxes[f]
            fmt = lambda x: ' '.join(f'{v:4d}' for v in x) if x else '   -    -    -    -'
            lines.append(f'{f:2d}  body {fmt(b[0] if b else None)} | attack {fmt(a)}'
                         + ''.join(f' | body+ {fmt(x)}' for x in b[1:]))
    open(os.path.join(out, 'boxes.txt'), 'w').write('\n'.join(lines) + '\n')
    print(f'wrote {out}/' + ('*.png and ' if Image else '') + 'boxes.txt' + ('' if Image else ' (no PIL: no pictures)'))
    if len(sys.argv) > 6:
        write_asm(sys.argv[6], every)
        print(f'wrote {sys.argv[6]}')


def write_asm(path, every):
    """The box tables for the game (see the docstring)."""
    out = ['; boxes_data.i - hit boxes per fighter and frame (GENERATED by model/boxes.py from the frames',
           '; and content/boxes.txt: edit those, then run it). Layout: model/boxes.py, src/engine.i box_hits.',
           'box_tables:']
    for name, boxes in every:
        out.append(f'; {name}')
        for f in range(18):
            body, atk, _fixed = boxes.get(f) or boxes[0x10]
            cells = []
            for b in (body + [None, None])[:2] + [atk]:
                if b is None:
                    cells.append('0,0,0,0')
                    continue
                x0, x1, y0, y1 = b
                assert 0 <= x0 < x1 <= 255 and -128 <= y0 < y1 <= 127, (name, f, b)
                cells.append(f'{x0},{x1},{y0},{y1}')
            out.append(f'\tdc.b\t{",  ".join(cells)}\t; {f}')
    open(path, 'w').write('\n'.join(out) + '\n')


if __name__ == '__main__':
    main()
