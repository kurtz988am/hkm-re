#!/usr/bin/env python3
"""Convert content/bios.txt into assembler data for the attract-mode bio pages (src/bios.i; with BLOB.I,
the records in BLOB.I instead, to be assembled at BIO_BUF and loaded from the disk, src/bios.i keeping
the font).

usage: bios.py BIOS.TXT GAME_IMAGE HUD_SHEET.PI1 SHEET_DIR FIXED_DIR OUT.I [BLOB.I] [--remaster BUILT_DIR]

--remaster (user 2026-11-06: the bio pages showed pictures the remaster replaced, and their sheets lose
them): the frames as the remaster has them (BUILT_DIR: content/frames.py build's frames.txt, its sheets and
new pictures, NAME.extras); a page loads its character's new pictures' parts it shows (src/content.i
show_bio: after the records, at BIO_XBUF), each frame's source a long from the sheet's pixels (past them,
in those blocks: rows of its own width, its planes one after the other). Fails if a frame it shows has no
pixels there.

Page layout (320 x 200; the text goes in the 5th bitplane):
  - the character at x = FRAME_X, feet on row FLOOR (each frame at its own height offset, as in
    the game), animated: his pre-fight frame (15), then a short sequence (ANIM, or the section's
    "anim:" line): two steps, two attacks of his own, his win pose if he has one; the area is as
    wide as the widest of them (by their pixels: SHEET_DIR / FIXED_DIR, the fighter sheets);
  - beside it: the name, the job right under it with no label (a "job:" line, user 2026-11-01), then the
    stats (a value too long for the column wraps, indented);
  - the bio text flows on in that column while it fits beside the frame, then full width
    (38 characters) below it; when it continues below, the side part is bottom-aligned with the
    frame's feet, so the text runs on at the normal line spacing.
Fails with a message naming the character and what does not fit.
"""
import re
import struct
import sys

import os

ORG = 0x800
KWON_FRAMES, ENEMY_LIST = 0x25E0, 0x2594
INTRO_FRAME = 15
FRAME_X = 16            # the figure's left edge (on a word: the animation copies words)
SHEETS = [(42, 'kwon'), (54, 'igor'), (60, 'shepski'), (72, 'maria'), (78, 'helga'), (90, 'miguel'),
          (96, 'brutus'), (108, 'hans'), (114, 'franz'), (126, 'sagan'), (132, 'merkeva')]
# The animation (times in frames, 50 a second): after frame 15 for INTRO_HOLD, a step (walk, guard), an
# attack, another step, another attack (the first two of ATTACKS the character draws: not the
# guard's picture), each followed by the guard; the last guard held EN_GARDE before the win pose (9)
# if drawn (user: a pause en garde), else held to the end of the page.
INTRO_HOLD = 50
ATTACKS = [0xE, 0xA, 4, 5]
HOLD = {6: 8, 15: 10, 0xE: 15, 0xA: 15, 4: 15, 5: 15}   # frames each is shown (others 15)
EN_GARDE = 25
FLOOR = 120             # bottom row of every frame
TOP = 8                 # first text row
PITCH = 9               # rows per text line (font: 8)
LEFT, RIGHT = 8, 312    # text area, pixels (38 characters)
LAST_ROW = 200 - 8      # last row a text line may start on
COLOURS = {'name': 0xFC4, 'stat': 0xFFF, 'text': 0xACE}
EXTRA_GLYPHS = {"'": bytes([0x00, 0x30, 0x30, 0x60, 0, 0, 0, 0])}   # not in the HUD sheet: the comma, raised


# How long a page stays (the remaster; the other builds: BIO_HOLD, 12 s): long enough to read it, user
# 2026-11-01: at least HOLD_MIN (10 s), else HOLD_BASE plus its characters (name, job, stats, text) at READ_CPS.
HOLD_MIN, HOLD_BASE, READ_CPS = 10 * 50, 2 * 50, 25


def hold(b):
    n = len(b['name']) + len(b.get('job', '')) + sum(len(l) + 1 + len(v) for l, v in b['stats']) + len(b['text'])
    return max(HOLD_MIN, HOLD_BASE + n * 50 // READ_CPS)


def die(msg):
    sys.exit(f'bios.txt: {msg}')


def parse(path):
    bios, cur, mode = [], None, None
    for n, line in enumerate(open(path, encoding='utf-8'), 1):
        s = line.strip()
        if not s or s.startswith('#'):
            continue
        m = re.fullmatch(r'\[(\w+)\]', s)
        if m:
            cur = {'name': m.group(1).upper(), 'stats': [], 'text': '', 'line': n}
            bios.append(cur)
            mode = 'stats'
            continue
        if cur is None:
            die(f'line {n}: text before the first [NAME]')
        if s.lower() == 'text:':                      # (one text for the enhanced's page and the remaster's:
            mode = 'text'                             # user 2026-11-14)
            continue
        if mode == 'stats' and (s.lower().startswith('anim:') or s.lower().startswith('remaster anim:')):
            key = 'anim' if s.lower().startswith('anim:') else 'anim_av'   # (the remaster's frames: its own)
            try:
                cur[key] = []
                for x in s.split(':', 1)[1].split():
                    f, _, t = x.partition('/')
                    cur[key].append((int(f, 16), round(float(t) * 50) if t else None))
            except ValueError:
                die(f'line {n}: anim: frame numbers in hex, each with an optional time in seconds '
                    '(e.g. "anim: 6 f e f 6 f a f/0.8 9")')
            if not cur[key]:
                die(f'line {n}: anim: no frames')
            continue
        if mode == 'stats' and s.lower().startswith('pause:'):
            try:
                cur['pause'] = round(float(s.split(':', 1)[1]) * 50)
            except ValueError:
                die(f'line {n}: pause: a time in seconds (e.g. "pause: 0.8")')
            if cur['pause'] < 1:
                die(f'line {n}: pause: at least 0.02 seconds')
            continue
        if mode == 'stats':
            if ':' not in s:
                die(f'line {n}: stat lines are "label: value"')
            label, value = s.split(':', 1)
            if label.strip().lower() == 'job':        # (shown first, under the name, without its label)
                cur['job'] = value.strip().upper()
                continue
            cur['stats'].append((label.strip().upper() + ':', value.strip().upper()))
        else:
            cur['text'] += ' ' + s
    for b in bios:
        b['text'] = ' '.join(b['text'].upper().split())
    return bios


def load_font(pi1):
    pix = pi1[34:34 + 32000]

    def px(x, y):
        o = y * 160 + (x // 16) * 8
        planes = struct.unpack('>4H', pix[o:o + 8])
        return any((p >> (15 - x % 16)) & 1 for p in planes)

    font = {}
    for c in range(0x20, 0x60):
        x0, y0 = (c & 31) * 8, 8 if c >= 0x40 else 0
        font[chr(c)] = bytes(sum(px(x0 + i, y0 + r) << (7 - i) for i in range(8)) for r in range(8))
    font.update(EXTRA_GLYPHS)
    usable = {ch for ch, g in font.items() if any(g)} | {' '}
    usable.discard('"')                               # a stray pixel in the sheet, and it would end the dc.b string
    return font, usable


REM = None              # --remaster: {'tabs': per character [frame: (off, w, h, y)], 'dir': BUILT_DIR}
BIO_RECS_AV = 0x30200   # (the remaster) the records: past the copper list (content.i BIO_RECS; the menu's
                        # buffers there, unused during a page); a page's new pictures past them, to slot
BIO_XBUF = 0x32000      # 1's area ($40800): Franz's two parts need 50 KB
BIO_XEND = 0x40800 - 32
KWON_PIX = 0x3A000      # (Kwon's page: his sheet's pixels there, from $39FDE: content.i show_bio; its new
                        # pictures, user 2026-11-14 ("can't he even use his new back kick, elbow hit or hard
                        # punch?"), in what his page leaves free: where the others' sheet loads, up to the
                        # page's plane 5 (content.i BIO_PLANE5, $2E000: a part reaching it showed the text's
                        # bits in his elbow, emu/bio_check.py), then where the others' new pictures go, up to
XREGIONS = {False: [(BIO_XBUF, BIO_XEND)],             # his sheet)
            True: [(0x26000, 0x2E000 - 32), (BIO_XBUF, 0x39FDE - 32)]}
SHEET_PIX = 0x26000     # the sheet's pixels as loaded (content.i show_bio: load_pi1)
EXTRA_OFS, EXTRA_PART2 = 32768, 2048   # (build.py, content/frames.py: the new pictures' disk keys)


def rem_tabs(path):
    tabs, cur = {}, None
    for line in open(path):
        m = re.match(r'\[(\w+)\]', line)
        if m:
            cur = [(0, 0, 0, 0)] * 32           # (src/pack.i FRAMES_MAX)
            tabs[m.group(1).lower()] = cur
            continue
        m = re.match(r'\s*(\d+) (\d+) (\d+) (\d+) (-?\d+)', line)
        if m and cur is not None:
            f, off, w, h, y = map(int, m.groups())
            cur[f] = (off, w, h, y)
    return tabs


def entry(img, index, frame):
    if REM:
        return REM['tabs'][SHEETS[index + 1][1]][frame]
    u32 = lambda a: struct.unpack('>I', img[a - ORG:a - ORG + 4])[0]
    table = KWON_FRAMES if index < 0 else u32(ENEMY_LIST + 4 * index)
    return struct.unpack('>4H', img[table + 8 * frame - ORG:table + 8 * frame + 8 - ORG])


def intro_frame(img, index, frame=INTRO_FRAME):
    off, wfield, h, _y = entry(img, index, frame)
    return off - (h - 1) * 40, wfield * 2, h            # top-left byte offset, width in bytes, height


def extras(index):
    """(the remaster) the character's new pictures' blocks and their first part's length (frames.py)."""
    name = SHEETS[index + 1][1]
    p = os.path.join(REM['dir'], name + '.extras')
    data = open(p, 'rb').read() if os.path.exists(p) else b''
    sh = os.path.join(REM['dir'], f'{SHEETS[index + 1][0]:03d}_{name}.pi1')
    part1 = struct.unpack('>H', open(sh, 'rb').read()[32034 + 4:32034 + 6])[0] if os.path.exists(sh) else len(data)
    return data, part1


def pixels_right(pi1, img, index, frame):
    """The frame's last drawn column + 1 (pixels from its left edge)."""
    off, w, h, _y = entry(img, index, frame)
    if off >= 0x8000:                                 # (the remaster: one of its new pictures' blocks)
        data, _p = extras(index)
        b = (off - 0x8000) * 2
        right = 0
        for r in range(h):
            for g in range(w):
                bits = 0
                for p in range(4):
                    o = b + p * w * 2 * h + r * w * 2 + 2 * g
                    bits |= struct.unpack('>H', data[o:o + 2])[0]
                if bits:
                    right = max(right, 16 * g + 16 - (bits & -bits).bit_length() + 1)
        return right
    px = pi1[34:34 + 32000]
    top, x0 = off // 40 - (h - 1), (off % 40) * 8
    right = 0
    for r in range(h):
        for g in range(w):
            o = (top + r) * 160 + (x0 // 16 + g) * 8
            bits = 0
            for p in range(4):
                bits |= struct.unpack('>H', px[o + 2 * p:o + 2 * p + 2])[0]
            if bits:
                right = max(right, 16 * g + 16 - (bits & -bits).bit_length() + 1)
    return right


def animation(b, img, index, pi1):
    """The frames shown after the intro frame: [(frame, frames held)], the last held (0)."""
    own = lambda f: entry(img, index, f)[0] and entry(img, index, f)[:3] != entry(img, index, 15)[:3]
    if REM and b.get('anim_av'):                      # (the remaster: its own line first)
        b = dict(b, anim=b['anim_av'])
    if b.get('anim'):
        for f, _t in b['anim']:
            if not entry(img, index, f)[0]:
                die(f'[{b["name"]}]: anim: frame {f:x} is not in the table')
        times = [t for _f, t in b['anim']]
        held = [(f, t or HOLD.get(f, 15)) for f, t in b['anim'][:-1]] + [(b['anim'][-1][0], 0)]
        return held
    else:
        step = [6, 15] if own(6) else []
        seq = []
        for f in [a for a in ATTACKS if own(a)][:2]:
            seq += step + [f, 15]
        if not seq:
            seq = step + step
        if own(9):
            seq.append(9)
    held = [(f, HOLD.get(f, 15)) for f in seq[:-1]] + [(seq[-1], 0)]
    if len(held) > 1 and held[-1][0] == 9 and held[-2][0] == 15:
        held[-2] = (15, b.get('pause', EN_GARDE))    # en garde a moment, then the win pose
    return held


def wrap(words, width):
    line = ''
    while words:
        w = words[0]
        if len(w) > width:
            die(f'word "{w}" is longer than a line')
        if not line:
            line = w
        elif len(line) + 1 + len(w) <= width:
            line += ' ' + w
        else:
            break
        words.pop(0)
    return line


def layout(b, area, h, usable, frame_x=FRAME_X):
    """Text items beside a figure frame_x pixels from the left, area pixels wide, h rows tall."""
    for ch in b['name'] + b.get('job', '') + ''.join(l + v for l, v in b['stats']) + b['text']:
        if ch not in usable:
            die(f'[{b["name"]}]: the font has no "{ch}"')
    top = FLOOR - h + 1
    if top < TOP:
        die(f'[{b["name"]}]: frame too tall')
    col_x = frame_x + (area + 7) // 8 * 8 + 8          # text column beside the figure
    col_w = (RIGHT - col_x) // 8
    items, row = [], TOP

    def put(x, text, kind):
        nonlocal row
        if row > LAST_ROW:
            die(f'[{b["name"]}]: does not fit on the page (stats + text too long)')
        items.append((row, x // 8, text, kind))
        row += PITCH

    put(col_x, b['name'], 'name')
    words = b.get('job', '').split()
    while words:                                      # the job: right under the name, no label
        put(col_x, wrap(words, col_w), 'stat')
    row += 3
    for label, value in b['stats']:
        words = value.split()
        first = wrap(words, col_w - len(label) - 1) if len(label) + 1 < col_w else ''
        put(col_x, f'{label} {first}'.rstrip(), 'stat')
        while words:                                  # long value: continue, indented
            put(col_x + 16, wrap(words, col_w - 2), 'stat')
    row += 5
    words = b['text'].split()
    side = []                                         # lines that fit beside the frame
    while words and row + len(side) * PITCH + 8 <= FLOOR + 1:
        side.append(wrap(words, col_w))
    if words and side:                                # text continues below: bottom-align the
        row = FLOOR + 1 - 8 - (len(side) - 1) * PITCH  # side part with the frame's feet
    for text in side:
        put(col_x, text, 'text')
    while words:                                      # then full width, same line spacing
        put(LEFT, wrap(words, (RIGHT - LEFT) // 8), 'text')
    return top, items


def sheet(sheets, fixed, index):
    track, name = SHEETS[index + 1]
    fn = f'{track:03d}_{name}.pi1'
    if REM and os.path.exists(os.path.join(REM['dir'], fn)):   # (the remaster's sheet as built)
        return open(os.path.join(REM['dir'], fn), 'rb').read()
    p = os.path.join(fixed, fn)
    return open(p if os.path.exists(p) else os.path.join(sheets, fn), 'rb').read()


BIO_BUF = 0x34000      # the records' place when loaded (content.i: in slot 2's area, free in the attract
                       # mode, after the bio and menu pages' buffers)


def main():
    global REM
    args = sys.argv[1:]
    if '--remaster' in args:
        i = args.index('--remaster')
        REM = {'dir': args[i + 1], 'tabs': rem_tabs(os.path.join(args[i + 1], 'frames.txt'))}
        del args[i:i + 2]
    txt, image, hud, sheets, fixed, out = args[0:6]
    blob = args[6] if len(args) > 6 else None
    img = open(image, 'rb').read()
    font, usable = load_font(open(hud, 'rb').read())
    bios = parse(txt)
    names = ['KWON', 'IGOR', 'SHEPSKI', 'MARIA', 'HELGA', 'MIGUEL', 'BRUTUS', 'HANS', 'FRANZ', 'SAGAN', 'MERKEVA']
    if [b['name'] for b in bios] != names:
        die('sections must be, in order: ' + ', '.join(names))
    lines = ['; bios.i - generated by content/bios.py from content/bios.txt: do not edit.', '',
             f'BIO_COUNT\tequ\t{len(bios)}', '', 'bio_table:']
    if blob:                                          # the records on the disk (BLOB.I, assembled at BIO_BUF
        lines = ['; bios_blob.i - generated by content/bios.py from content/bios.txt: do not edit. The bio',
                 '; pages\' records, loaded at BIO_BUF when shown (content.i show_bio); bios.i holds the font.',
                 f'\torg\t${BIO_RECS_AV if REM else BIO_BUF:x}', 'bio_table:']
    lines += [f'\tdc.l\tbio_{i}' for i in range(len(bios))]
    lines += ['bio_hold:\t\t\t\t\t; frames each page stays (the remaster, content.i show_page: by its length)',
              '\tdc.w\t' + ','.join(str(hold(b)) for b in bios)]
    report = []
    for i, b in enumerate(bios):
        pi1 = sheet(sheets, fixed, i - 1)
        anim = animation(b, img, i - 1, pi1)
        shown = [INTRO_FRAME] + [f for f, _t in anim]
        rights = {f: pixels_right(pi1, img, i - 1, f) for f in shown}
        for f, r in rights.items():
            if not r:
                die(f'[{b["name"]}]: frame {f:x} shows nothing (no pixels: its picture)')
        area = max(rights.values())
        srcofs, wbytes, h = intro_frame(img, i - 1)
        top, items = layout(b, area, h, usable)

        def place(f):                                 # top-left on the page, as the game does
            off, w, fh, yo = entry(img, i - 1, f)
            t = FLOOR - yo - fh + 1
            if t < 0:
                die(f'[{b["name"]}]: frame {f:x} too tall')
            return off - (fh - 1) * 40, w * 2, fh, t
        rects = [place(f) for f in shown]
        btop = min(r[3] for r in rects)
        bbytes = max(r[1] for r in rects)
        bbot = max(r[3] + r[2] for r in rects)
        src = {}                                      # (the remaster: each frame's source, a long)
        loads = []
        if REM:
            data, part1 = extras(i - 1)
            offs = [entry(img, i - 1, f)[0] for f in shown]
            parts = sorted({0 if (o - 0x8000) * 2 < part1 else 1 for o in offs if o >= 0x8000})
            base, pix = {}, KWON_PIX if i == 0 else SHEET_PIX
            free = [list(r) for r in XREGIONS[i == 0]]
            for pt in parts:
                n = part1 if pt == 0 else len(data) - part1
                need = (n + 64 + 1) & ~1                 # (a packed file unpacks a little past its end)
                reg = next((r for r in free if r[0] + need <= r[1]), None)
                if reg is None:
                    die(f'[{b["name"]}]: its new pictures shown ({n} bytes more) do not fit the page\'s free memory')
                base[pt] = reg[0]
                loads.append((reg[0], n, SHEETS[i][0] * 0x1800 + EXTRA_OFS + (EXTRA_PART2 if pt else 0)))
                reg[0] += need
            for f in shown:
                off, w, fh, yo = entry(img, i - 1, f)
                if off >= 0x8000:
                    e = (off - 0x8000) * 2
                    pt = 0 if e < part1 else 1
                    src[f] = (base[pt] + e - (part1 if pt else 0) - pix) & 0xFFFFFFFF   # (Kwon's: below his sheet)
                else:
                    src[f] = off - (fh - 1) * 40
        lines += ['', f'bio_{i}:\t\t\t\t\t; {b["name"]}', f'\tdc.w\t{i - 1}\t; enemy (-1 = Kwon)']
        if REM:
            lines.append(f'\tdc.w\t{len(loads)}\t; its new pictures\' parts: dest, length, disk key')
            lines += [f'\tdc.l\t${d:x},{n},${k:x}' for d, n, k in loads]
            lines.append(f'\tdc.l\t${src[INTRO_FRAME]:x}')
            lines.append(f'\tdc.w\t{wbytes},{h},${rects[0][3] * 40 + FRAME_X // 8:04x},{INTRO_FRAME}'
                         '\t; frame: source (from the sheet\'s pixels), bytes, rows; screen offset; frame')
        else:
            lines.append(f'\tdc.w\t${srcofs:04x},{wbytes},{h},${rects[0][3] * 40 + FRAME_X // 8:04x},{INTRO_FRAME}'
                         '\t; frame: sheet offset, bytes, rows; screen offset; frame')
        for row, col, text, kind in items:
            lines.append(f'\tdc.w\t${row * 40 + col:04x},${COLOURS[kind]:03x},{row}\n\tdc.b\t"{text}",0\n\teven')
        lines.append('\tdc.w\t-1')
        lines.append(f'\tdc.w\t${btop * 40 + FRAME_X // 8:04x},{bbytes},{bbot - btop},{INTRO_HOLD}'
                     '\t; animation: its area (screen offset, bytes, rows), the intro frame\'s time')
        for (f, t), (so, wb, fh, ft) in zip(anim, rects[1:]):
            if REM:
                lines.append(f'\tdc.l\t${src[f]:x}\n\tdc.w\t{wb},{fh},${ft * 40 + FRAME_X // 8:04x},{f},{t}'
                             '\t; frame (as above), then frames shown (0: to the end)')
                continue
            lines.append(f'\tdc.w\t${so:04x},{wb},{fh},${ft * 40 + FRAME_X // 8:04x},{f},{t}'
                         '\t; frame (as above), then frames shown (0: to the end)')
        report.append(f'{b["name"]:8s} area {area:3d} px, frames ' + ' '.join(f'{f:x}' for f in shown))
    font_lines = ['', '; 8 x 8 font, 1 bit per pixel, characters $20-$5F (from the HUD sheet)', 'bio_font:']
    for c in range(0x20, 0x60):
        font_lines.append('\tdc.b\t' + ','.join(f'${v:02x}' for v in font[chr(c)]) + f'\t; {chr(c)!r}')
    if blob:
        open(blob, 'w').write('\n'.join(lines + ['\teven']) + '\n')
        lines = ['; bios.i - generated by content/bios.py from content/bios.txt: do not edit. The pages\'',
                 '; records are on the disk (bios_blob.i, content.i show_bio); here the font, used by every page.',
                 '; (The remaster: the equates resident, the font in the menus\' half: RES_PART, OVL_PART.)',
                 '', '\tifne\tRES_PART', f'BIO_COUNT\tequ\t{len(bios)}', f'BIO_BUF\t\tequ\t${BIO_BUF:x}', '\tendc']
        font_lines = ['\tifne\tOVL_PART'] + font_lines + ['\tendc']
    open(out, 'w').write('\n'.join(lines + font_lines) + '\n')
    print('\n'.join(report))


if __name__ == '__main__':
    main()
