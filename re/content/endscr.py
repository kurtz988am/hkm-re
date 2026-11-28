#!/usr/bin/env python3
"""The remaster's end screens' data (src/endscr.i: a picture at the top, the ending's text typed under it,
scrolled up a line at a time when its area is full; user 2026-11-14).

  pictures(PICDIR) -> [(name, bytes)] in the game's order (the eleven fighters' gauntlet endings, then the
    story's): assets/endings/NAME.png (content/ending_pics.py write; the user's to touch up), indexed: the
    gauntlet's 192 x 120 in 16 colours, the story's 320 x 200 in 32, colour 0 black. A file: its colours (a
    word each, $0RGB), then its pixels deflated (zlib's, raw, level 9): the gauntlet's two a byte (the left
    one the high half), the story's one a byte; src/endscr.i inflates them and turns each row into planes.
  texts(ENDINGS.TXT, DEFEATS.TXT) -> the assembler lines of es_texts: a word per ending (its text from
    es_texts), then for each its name (0-terminated; none for the story's) and its lines (each
    0-terminated, at most 40 characters), $ff after the last. The gauntlet's from content/endings.txt (its
    sections' "title:" replaces the name, "frame:" is the other editions'), the story's from
    content/defeats.txt's [ENDING].
usage: endscr.py PICDIR ENDINGS.TXT DEFEATS.TXT        (a check, as after a touch-up: each picture's bytes on
                                                       the disk, what was changed reading it; each text's
                                                       lines)"""
import os
import re
import sys
import zlib

from PIL import Image

NAMES = ['kwon', 'igor', 'shepski', 'maria', 'helga', 'miguel', 'brutus', 'hans', 'franz', 'sagan', 'merkeva']
COLS = 40
OK = set("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 !',-./:;<=>?")
MAX_LINES = 30                                  # (the text's bitmap: endscr.i ES_TLINES)
NOTES = []                                      # (picture: what it changed in a picture as read)


def die(msg):
    sys.exit(msg)


def picture(path, w, h, n):
    """A picture's file and its pixels as unpacked. The picture as an editor may have saved it (the user
    touches these up): indexed or not, at most n colours used; each colour taken to the nearest of the
    Amiga's 4096 (NOTES says which moved); black made colour 0 if it is another (the screen's border and
    margins are colour 0), wanted if none is."""
    im = Image.open(path)
    if im.size != (w, h):
        die(f'{path}: {w} x {h} wanted ({im.size[0]} x {im.size[1]})')
    name = os.path.basename(path)
    if im.mode == 'P':
        px = list(im.tobytes())
        pal = im.getpalette() + [0] * 768
        cols = [tuple(pal[3 * i:3 * i + 3]) for i in range(max(px) + 1)]
        used = sorted(set(px))
        if len(cols) > n:                               # (colours past the n-th: the used ones closed up)
            if len(used) > n:
                die(f'{path}: {len(used)} colours used, {n} at most')
            to = {c: i for i, c in enumerate(used)}
            px, cols = [to[v] for v in px], [cols[c] for c in used]
    else:
        raw = im.convert('RGB').tobytes()
        seen = [tuple(raw[i:i + 3]) for i in range(0, len(raw), 3)]
        cols = sorted(set(seen), key=lambda c: (c != (0, 0, 0), 299 * c[0] + 587 * c[1] + 114 * c[2]))
        if len(cols) > n:
            die(f'{path}: {len(cols)} colours used, {n} at most')
        to = {c: i for i, c in enumerate(cols)}
        px = [to[c] for c in seen]
    snap = [tuple((v + 8) // 17 * 17 for v in c) for c in cols]
    moved = [f'{i} {c} -> {s}' for i, (c, s) in enumerate(zip(cols, snap)) if c != s and i in set(px)]
    if moved:
        NOTES.append(f'{name}: not the Amiga\'s colours, taken to the nearest: ' + '; '.join(moved))
    cols = snap + [(0, 0, 0)] * (n - len(snap))
    if cols[0] != (0, 0, 0):
        if (0, 0, 0) not in cols:
            die(f'{path}: no black among its colours (colour 0 must be black: the screen\'s border and margins)')
        k = cols.index((0, 0, 0))
        cols[0], cols[k] = cols[k], cols[0]
        px = [k if v == 0 else 0 if v == k else v for v in px]
        NOTES.append(f'{name}: black was colour {k}: made colour 0')
    words = [c[0] // 17 << 8 | c[1] // 17 << 4 | c[2] // 17 for c in cols]
    if n == 16:
        raw = bytes(px[i] << 4 | px[i + 1] for i in range(0, len(px), 2))
    else:
        raw = bytes(px)
    c = zlib.compressobj(9, zlib.DEFLATED, -15, 9)
    packed = c.compress(raw) + c.flush()
    assert zlib.decompress(packed, -15) == raw
    return b''.join(v.to_bytes(2, 'big') for v in words) + packed, raw


def pictures(picdir):
    out = []
    for name in NAMES + ['story']:
        w, h, n = (320, 200, 32) if name == 'story' else (192, 120, 16)
        data, _raw = picture(os.path.join(picdir, name + '.png'), w, h, n)
        out.append((name, data))
    return out


def pictures_st(picdir, preview=None):
    """The Atari ST's (src/endscr.i's ST part): each picture in 16 of the ST's 512 colours (3 bits a gun), cut as
    the ST's title (atari/title_st.py cut: merged by OKLab, the skin's colours first; the gauntlet's 16 to the
    nearest the ST has, the story's 32 to 16; a colour as vivid as Kwon's red kept: 43 pixels of it in the story's,
    a salmon without), black colour 0; its file: the 16 colours (ST words), then its
    pixels two a byte deflated, as the gauntlet's. preview: a folder for each as the ST shows it (NAME_st.png)."""
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'atari'))
    import numpy as np
    import title_st
    out = []
    for name in NAMES + ['story']:
        w, h = (320, 200) if name == 'story' else (192, 120)
        im = Image.open(os.path.join(picdir, name + '.png')).convert('RGB')
        if im.size != (w, h):
            die(f'{name}: {w} x {h} wanted ({im.size[0]} x {im.size[1]})')
        shown, pal, _cost, idx = title_st.cut(np.array(im), vivid=(0.3, 20))   # (the story's red: Kwon's)
        if pal[0] != 0:
            die(f'{name}: no black in the ST\'s cut (colour 0 must be black)')
        words = title_st.ste_words(pal, np.array(im), idx)   # (an STE's fourth bits too: the ST sees the same)
        px = idx.reshape(-1).tolist()
        raw = bytes(px[i] << 4 | px[i + 1] for i in range(0, len(px), 2))
        c = zlib.compressobj(9, zlib.DEFLATED, -15, 9)
        packed = c.compress(raw) + c.flush()
        assert zlib.decompress(packed, -15) == raw
        out.append((name, b''.join(v.to_bytes(2, 'big') for v in words) + packed))
        if preview:
            os.makedirs(preview, exist_ok=True)
            Image.fromarray(shown).save(os.path.join(preview, name + '_st.png'))
    return out


def sections(path):
    out, cur = {}, None
    for line in open(path, encoding='utf-8'):
        if line.startswith('#'):
            continue
        m = re.match(r'\[(\w+)\]\s*$', line)
        if m:
            cur = out.setdefault(m.group(1).upper(), {'title': None, 'text': ''})
            continue
        if cur is None or not line.strip():
            continue
        m = re.match(r'(title|frame):\s*(.*)$', line.strip(), re.I)
        if m:
            if m.group(1).lower() == 'title':
                cur['title'] = m.group(2).strip().upper()
            continue
        cur['text'] += ' ' + line.strip()
    return out


def wrap(text, where):
    text = ' '.join(text.upper().split())
    bad = sorted(set(text) - OK)
    if bad:
        die(f'{where}: characters the font has not: {" ".join(bad)}')
    lines, cur = [], ''
    for word in text.split(' '):
        if len(word) > COLS:
            die(f'{where}: "{word}" is longer than a line')
        if cur and len(cur) + 1 + len(word) > COLS:
            lines.append(cur)
            cur = word
        else:
            cur = (cur + ' ' + word) if cur else word
    if cur:
        lines.append(cur)
    if len(lines) > MAX_LINES:
        die(f'{where}: {len(lines)} lines, {MAX_LINES} at most')
    return lines


def texts(endings_txt, defeats_txt):
    e, d = sections(endings_txt), sections(defeats_txt)
    items = []
    for name in NAMES:
        s = e.get(name.upper())
        if not s:
            die(f'{endings_txt}: no [{name.upper()}]')
        title = s['title'] or name.upper()
        if set(title) - OK or len(title) > COLS:
            die(f'{endings_txt} [{name.upper()}]: its title')
        items.append((name, title, wrap(s['text'], f'{endings_txt} [{name.upper()}]')))
    if 'ENDING' not in d:
        die(f'{defeats_txt}: no [ENDING]')
    items.append(('story', '', wrap(d['ENDING']['text'], f'{defeats_txt} [ENDING]')))
    out = ['; generated by content/endscr.py from content/endings.txt and defeats.txt: do not edit.', 'es_texts:']
    out += [f'\tdc.w\tes_t_{name}-es_texts' for name, _t, _l in items]
    for name, title, lines in items:
        out.append(f'es_t_{name}:')
        out.append(f'\tdc.b\t"{title}",0' if title else '\tdc.b\t0')
        out += [f'\tdc.b\t"{l}",0' for l in lines]
        out.append('\tdc.b\t$ff')
    out.append('\teven')
    return '\n'.join(out) + '\n', items


if __name__ == '__main__':
    pics = pictures(sys.argv[1])
    for name, data in pics:
        print(f'{name:8s} {len(data):6d} bytes')
    print(f'{"all":8s} {sum(len(d) for _n, d in pics):6d} bytes')
    for note in NOTES:
        print(note)
    _inc, items = texts(sys.argv[2], sys.argv[3])
    for name, title, lines in items:
        print(f'{name:8s} {len(lines):2d} lines, the longest {max(len(l) for l in lines)}')
