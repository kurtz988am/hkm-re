#!/usr/bin/env python3
"""Convert content/quotes.txt, prefight.txt and endings.txt (6f) into the game's data.

usage: quotes.py CONTENT_DIR GAME_IMAGE HUD_SHEET.PI1 OUT.I ENDINGS.BIN

- Win quotes (quotes.txt; Gauntlet and Versus: talk.i win_scene, the two fighters on the stage, the
  quote streamed above the winner): lines of at most WIN_COLS characters, at most WIN_LINES; the
  winner's frame there (its victory pose 9, else its pre-fight frame 15).
- Endings (endings.txt; after a gauntlet won): the story pages' layout and records (content/defeats.py,
  read by content.i story_page): the winner's victory pose at x = 8, feet on row 120, its name beside
  it, then the text beside the picture and full width below it.
- Story exchanges (prefight.txt): text items for the pre-fight screen (talk.i prefight_rule), from
  row PF_ROW at the line pitch, above the fighters, the speaker's name in PF_NAME, the words in
  PF_TEXT (game colours), the lines after a speaker's first indented 2; at most PF_LINES lines.
OUT.I (resident, content_data.i): the character names, their win frames, the win quotes by winner
(pair quotes first), the exchanges, and where the endings are on the disk. ENDINGS.BIN: the endings, loaded to ENDING_BUF
when needed (a word offset per character, then the records), placed by build.py at ENDINGS_TRACK.
Fails with a message naming what does not fit.
"""
import os
import re
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bios import COLOURS, LEFT, RIGHT, PITCH, entry, intro_frame, layout, load_font   # noqa: E402


def die(msg):
    sys.exit(msg)

NAMES = ['KWON', 'IGOR', 'SHEPSKI', 'MARIA', 'HELGA', 'MIGUEL', 'BRUTUS', 'HANS', 'FRANZ', 'SAGAN',
         'MERKEVA']
VICTORY_FRAME, INTRO_FRAME = 9, 15
ENDINGS_TRACK = 144                     # disk byte offset ENDINGS_TRACK * $1800: free tracks after the sheets
ENDING_BUF = 0x30000                    # in slot 2's area: no fight follows an ending
PF_ROW, PF_LINES = 34, 4                # the exchange: first row, lines at most (above the fighters)
PF_FEET = 164                           # the pre-fight screen's fighters' feet (talk.i; user: a gap above
                                        # the rounds' lines)
PF_FEET_AV = 174                        # the remaster's (AV; user 2026-11-08: its taller heads under the
                                        # exchange)
PREFIGHT_X = 0x1EA2                     # the original's table: slot 2's x there, 36 - 2 x this (8-px units)
PREFIGHT_OWN = {5: 0}                   # slots.i prefight_x: Brutus at the right (room for the place)
PREFIGHT_OWN_AV = {1: 1, 5: -1, 8: 2}   # the remaster's (slots.i pf_x2: each one clear of the fixed place)
STAGE_DY = [0, 9, 0, 0, 0]              # (pack.i stage_dys: drawn higher on some stages; the remaster's
STAGE_DY_AV = [0, 0, 0, 0, 0]           # none off a fight, ctl.i ft_raise, 2026-11-08)
WIN_COLS, WIN_LINES = 22, 4             # a win quote's lines (centred above the winner)
WIN_RAISE_AV = 10                       # the remaster's win scene: its two that many rows above PF_FEET_AV (talk.i
                                        # WIN_RAISE; user 2026-11-26): each quote's first row checked (talk.i win_quote)
PF_NAME, PF_TEXT = 7, 15                # game colours: pale yellow, white (colours 1-15 are every stage's)


def sections(path, what):
    out, cur = [], None
    for n, line in enumerate(open(path, encoding='utf-8'), 1):
        s = line.strip()
        if not s or s.startswith('#'):
            continue
        m = re.fullmatch(r'\[(\w+)\]', s)
        if m:
            cur = {'section': m.group(1).upper(), 'lines': []}
            out.append(cur)
            continue
        if cur is None:
            die(f'{what} line {n}: text before the first [NAME]')
        cur['lines'].append((n, s))
    return out


def keyed(sec, what, keys):
    """Lines "key: text" (text running on over the next lines without a key): [(key, text, line)]."""
    out = []
    for n, s in sec['lines']:
        m = re.match(r'([A-Za-z ]+):\s*(.*)$', s)
        if m and m.group(1).strip().lower() in keys(m.group(1).strip().lower()):
            out.append([m.group(1).strip().lower(), m.group(2), n])
        elif out:
            out[-1][1] += ' ' + s
        else:
            die(f'{what} [{sec["section"]}] line {n}: expected one of ' + ', '.join(sorted(keys(''))))
    return [(k, ' '.join(t.upper().split()), n) for k, t, n in out]


def victory(img, char):
    own = lambda f: entry(img, char - 1, f)[0] and entry(img, char - 1, f)[:3] != entry(img, char - 1, 15)[:3]
    return VICTORY_FRAME if own(VICTORY_FRAME) else INTRO_FRAME


def victory_av(frames_txt, img):
    """The remaster's (user 2026-11-14: "ensure the post-fight screen shows the winner in their winning pose":
    Shepski, Helga, Brutus, Sagan and Merkeva have a win pose of the remaster's own, none on Tiertex's sheets,
    and stood in their stance): each one's frame 9 where its table (content/frames.py build: frames.txt) has
    one that is not its stance's picture."""
    if not frames_txt or not os.path.exists(frames_txt):
        return [victory(img, i) for i in range(len(NAMES))]
    tabs, cur = {}, None
    for line in open(frames_txt):
        m = re.match(r'\[(\w+)\]', line)
        if m:
            cur = tabs.setdefault(m.group(1), {})
        elif cur is not None and line[:1] != '#' and line.strip():
            f, off, w, h, _yo = [int(x) for x in line.split()]
            cur[f] = (off, w, h)
    return [VICTORY_FRAME if tabs.get(n, {}).get(VICTORY_FRAME) and tabs[n][VICTORY_FRAME] != tabs[n].get(INTRO_FRAME)
            else INTRO_FRAME for n in NAMES]


def win_heights(frames_txt, img):
    """The remaster's: each one's win-scene frame's rows above its feet (y offset + height), None without
    frames.txt."""
    if not frames_txt or not os.path.exists(frames_txt):
        return None
    tabs, cur = {}, None
    for line in open(frames_txt):
        m = re.match(r'\[(\w+)\]', line)
        if m:
            cur = tabs.setdefault(m.group(1), {})
        elif cur is not None and line[:1] != '#' and line.strip():
            f, _off, _w, h, yo = [int(x) for x in line.split()]
            cur[f] = yo + h
    return [tabs[n][f] for n, f in zip(NAMES, victory_av(frames_txt, img))]


def page(img, char, name, text, usable, frame=None):
    """A story-page record (without its enemy number): frame info, then items. [(asm), bytes]."""
    frame = victory(img, char) if frame is None else frame
    srcofs, wbytes, h = intro_frame(img, char - 1, frame)
    top, items = layout({'name': name, 'stats': [], 'text': text}, wbytes * 8, h, usable, frame_x=LEFT)
    asm = [f'\tdc.w\t${srcofs:04x},{wbytes},{h},${top * 40 + LEFT // 8:04x},{frame}']
    data = struct.pack('>HHHHH', srcofs, wbytes, h, top * 40 + LEFT // 8, frame)
    for row, col, t, kind in items:
        asm.append(f'\tdc.w\t${row * 40 + col:04x},${COLOURS[kind]:03x},{row}\n\tdc.b\t"{t}",0\n\teven')
        b = t.encode('ascii') + b'\0'
        data += struct.pack('>HHH', row * 40 + col, COLOURS[kind], row) + b + b'\0' * (len(b) & 1)
    asm.append('\tdc.w\t-1')
    data += struct.pack('>h', -1)
    return asm, data, items


def prefight_boxes(img, enemy, feet=PF_FEET, stage_dy=STAGE_DY, own=PREFIGHT_OWN):
    """The story's pre-fight screen before enemy (0-9): Kwon's and its frame-15 boxes, (x0, x1, y0, y1)."""
    u16 = lambda a: struct.unpack('>H', img[a - 0x800:a - 0x800 + 2])[0]
    out = []
    for index, x, left in ((-1, 6, False), (enemy, 36 - 2 * own.get(enemy, u16(PREFIGHT_X + 2 * enemy)), True)):
        _off, w, h, yofs = entry(img, index, INTRO_FRAME)
        px0 = x * 8 + 16 - w * 16 if left else x * 8
        top = feet - (yofs + h) - stage_dy[enemy // 2]
        out.append((px0, px0 + w * 16, top, top + h))
    return out


def check_font(text, usable, where):
    for ch in text:
        if ch not in usable:
            die(f'{where}: the font has no "{ch}"')


def wrap(words, width):
    line = ''
    while words and len(line) + (1 if line else 0) + len(words[0]) <= width:
        line += (' ' if line else '') + words.pop(0)
    if not line and words:
        die(f'word "{words[0]}" is longer than a line')
    return line


def main():
    cdir, image, hud, out, endings_bin = sys.argv[1:6]
    img = open(image, 'rb').read()
    _font, usable = load_font(open(hud, 'rb').read())
    lines = ['; quotes.i - generated by content/quotes.py from content/quotes.txt, prefight.txt and',
             '; endings.txt: do not edit.', '', '\tifd\tAV', f'PF_FEET\tequ\t{PF_FEET_AV}', '\telse', f'PF_FEET\tequ\t{PF_FEET}', '\tendc',
             f'ENDINGS_TRACK\tequ\t{ENDINGS_TRACK}', f'ENDING_BUF\tequ\t${ENDING_BUF:x}', '',
             'char_names:'] + [f'\tdc.l\tcn_{i}' for i in range(len(NAMES))]
    lines += [f'cn_{i}:\tdc.b\t"{n}",0' for i, n in enumerate(NAMES)] + ['\teven', '']
    lines += ['win_frame:\t\t\t\t; each one\'s frame on the win scene (the remaster: its own win poses)',
              '\tifd\tAV', '\tdc.b\t' + ','.join(str(f) for f in victory_av(sys.argv[6] if len(sys.argv) > 6 else None, img)),
              '\telse', '\tdc.b\t' + ','.join(str(victory(img, i)) for i in range(len(NAMES))), '\tendc', '\teven', '']
    report = []

    # win pages
    secs = sections(os.path.join(cdir, 'quotes.txt'), 'quotes.txt')
    if [s['section'] for s in secs] != NAMES:
        die('quotes.txt: sections must be, in order: ' + ', '.join(NAMES))
    keys = lambda k: {'win'} | {f'win vs {n.lower()}' for n in NAMES}
    heights = win_heights(sys.argv[6] if len(sys.argv) > 6 else None, img)
    lines.append('win_table:')
    lines += [f'\tdc.l\twl_{i}' for i in range(len(NAMES))]
    recs = []
    for i, s in enumerate(secs):
        q = keyed(s, 'quotes.txt', keys)
        generic = [t for k, t, n in q if k == 'win']
        if len(generic) != 1:
            die(f'quotes.txt [{s["section"]}]: one "win:" line needed')
        pairs = [(NAMES.index(k[7:].upper()), t) for k, t, n in q if k != 'win']
        lines.append(f'wl_{i}:')
        for loser, t in pairs:
            lines += [f'\tdc.w\t{loser}', f'\tdc.l\twr_{i}_{loser}']
        lines += ['\tdc.w\t-1', f'\tdc.l\twr_{i}']
        for loser, t in [(None, generic[0])] + pairs:
            check_font(t, usable, f'quotes.txt [{s["section"]}]')
            words, said = t.split(), []
            while words:
                said.append(wrap(words, WIN_COLS))
            if len(said) > WIN_LINES:
                die(f'quotes.txt [{s["section"]}]: {len(said)} lines of {WIN_COLS} characters (at most {WIN_LINES})')
            if heights and PF_FEET_AV - WIN_RAISE_AV - heights[i] - 9 * len(said) - 4 < 0:
                die(f'quotes.txt [{s["section"]}]: {len(said)} lines above the remaster\'s win pose run off the '
                    f'screen\'s top (talk.i win_quote, WIN_RAISE)')
            label = f'wr_{i}' if loser is None else f'wr_{i}_{loser}'
            recs += [f'{label}:\tdc.w\t{len(said)}'] + [f'\tdc.b\t"{l}",0' for l in said] + ['\teven']
            report.append(f'win {NAMES[i]:8s} {"" if loser is None else "vs " + NAMES[loser]:11s} {len(said)} lines')
    lines += recs + ['']

    # story exchanges
    secs = sections(os.path.join(cdir, 'prefight.txt'), 'prefight.txt')
    if [s['section'] for s in secs] != NAMES[1:]:
        die('prefight.txt: sections must be, in order: ' + ', '.join(NAMES[1:]))
    lines.append('prefight_table:')
    lines += [f'\tdc.l\tpf_{i}' for i in range(len(secs))]
    for i, s in enumerate(secs):
        enemy = s['section'].lower()
        said = keyed(s, 'prefight.txt', lambda k: {'kwon', enemy})
        lines.append(f'pf_{i}:')
        row = PF_ROW
        boxes = [b + (8,) for b in prefight_boxes(img, i)] \
            + [b + (9,) for b in prefight_boxes(img, i, PF_FEET_AV, STAGE_DY_AV, PREFIGHT_OWN_AV)]
                                                # (the remaster's text a row taller: its black shadow a row
                                                # lower, on the blue, hkm.s PF_SHD; user 2026-11-26)
        for who, t, n in said:
            check_font(t, usable, f'prefight.txt [{s["section"]}] line {n}')
            name = who.upper() + ':'
            words, col, width = t.split(), LEFT // 8, (RIGHT - LEFT) // 8
            indent = len(name) + 1
            first = True
            while words:
                if row > PF_ROW + (PF_LINES - 1) * PITCH:
                    die(f'prefight.txt [{s["section"]}]: more than {PF_LINES} lines')
                if first:
                    lines += [f'\tdc.w\t${row * 40 + col:04x},{PF_NAME}', f'\tdc.b\t"{name}",0', '\teven']
                else:
                    indent = 2
                text = wrap(words, width - indent)
                x0, x1 = (col + indent) * 8, (col + indent + len(text)) * 8
                for bx0, bx1, by0, by1, rows in boxes:
                    if x0 < bx1 and bx0 < x1 and row < by1 and by0 < row + rows:
                        die(f'prefight.txt [{s["section"]}]: "{text}" runs over a fighter\'s head (rows {by0}-)')
                lines += [f'\tdc.w\t${row * 40 + col + indent:04x},{PF_TEXT}', f'\tdc.b\t"{text}",0', '\teven']
                first = False
                row += PITCH
        lines.append('\tdc.w\t-1')
        report.append(f'pre-fight {s["section"]:8s} {(row - PF_ROW) // PITCH} lines')
    lines.append('')

    # endings (the disk)
    secs = sections(os.path.join(cdir, 'endings.txt'), 'endings.txt')
    if [s['section'] for s in secs] != NAMES:
        die('endings.txt: sections must be, in order: ' + ', '.join(NAMES))
    blobs = []
    for i, s in enumerate(secs):
        title, frame, text = NAMES[i], None, []
        for n, l in s['lines']:
            if l.lower().startswith('title:') and not text:
                title = l.split(':', 1)[1].strip().upper()
            elif l.lower().startswith('frame:') and not text:
                v = l.split(':', 1)[1].strip()
                if not v.isdigit() or int(v) > 17:
                    die(f'endings.txt line {n}: frame is a number 0-17')
                frame = int(v)
            else:
                text.append(l)
        text = ' '.join(' '.join(text).upper().split())
        check_font(title + text, usable, f'endings.txt [{s["section"]}]')
        _asm, data, items = page(img, i, title, text, usable, frame)
        blobs.append(data)
        report.append(f'ending {NAMES[i]:8s} {len(items) - 1} lines, last row {items[-1][0]}')
    blob, ofs = b'', 2 * len(blobs)
    for d in blobs:
        blob += struct.pack('>H', ofs)
        ofs += len(d)
    blob += b''.join(blobs)
    open(endings_bin, 'wb').write(blob)
    lines += [f'ENDINGS_LEN\tequ\t{len(blob)}', '']
    open(out, 'w').write('\n'.join(lines) + '\n')
    print('\n'.join(report) + f'\nendings: {len(blob)} bytes on the disk')


if __name__ == '__main__':
    main()
