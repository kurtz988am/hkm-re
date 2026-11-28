#!/usr/bin/env python3
"""Fighter frames for the remaster's new moves (step 7, docs/step7_design.md).

usage: frames.py export GAME_IMAGE SHEET_DIR FIXED_DIR OUTDIR
       frames.py build GAME_IMAGE SHEET_DIR FIXED_DIR FRAMES.TXT NEWDIR OUTDIR
       frames.py sheets BUILT_DIR OUTDIR

export: every frame of every fighter as an indexed PNG in its sheet's palette (colour 0 the
  background), OUTDIR/NAME/fNN.png, cropped to the frame's box as the game cuts it (its width a
  whole number of 16-pixel words), and OUTDIR/NAME/frames.txt: each frame's size and y offset (rows
  between the feet and its bottom). The templates new frames are drafted from and refined on.
sheets: from build's output, each fighter's remaster frames on one PNG (OUTDIR/NNN_NAME.png): every
  picture its table shows (the sheet's, painted over or not, and the new ones), feet on a common line,
  each labelled with the frames that show it (a reference sheet: redraws, hand edits).
build: the frame table extended by content/frames.txt: a frame takes another's picture, or a new one
  (NEWDIR/NAME/*.png, the same kind of PNG). The sheets are full, so new pictures do not go on them:
  each is a ready block, its 4 planes one after the other (rows of W words), in OUTDIR/NAME.extras,
  which build.py puts on the disk as the sheet slot's EXTRA_OFS (a packed file of its own, at
  most EXTRA_MAX bytes; over that, a second part at EXTRA_OFS + EXTRA_PART2, split between blocks) and
  pack.i packs after the sheet's frames; its table entry's offset is $8000 + its place in the blocks in
  words. A picture marked "nomirror" keeps no mirror in the region (pack.i: mirrored when drawn facing
  left, into a scratch buffer): its block goes last. OUTDIR/NNN_NAME.pi1: the sheet as it is, then an
  appendix: "HKMX", the parts' lengths (2 words), the frames without a mirror (a long, bit = frame),
  each frame's table entry (8 bytes: bottom-line offset, width in words, height, y offset); build.py
  appends the boxes (model/boxes.py --sheets). OUTDIR/frames.txt: the extended
  tables, for model/boxes.py and the model. Characters with no change: no file.
"""
import os
import re
import struct
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import soften_lines                                       # noqa: E402

ORG = 0x800
KEEP = 16                               # "over": a patch's pixel left as the sheet has it (content/frame_patch.py:
                                        # a hand edit of Tiertex's frame, only its changed pixels shipped)
NAMES = ['kwon', 'igor', 'shepski', 'maria', 'helga', 'miguel', 'brutus', 'hans', 'franz', 'sagan', 'merkeva']
TRACKS = [42, 54, 60, 72, 78, 90, 96, 108, 114, 126, 132]
FRAMES, FRAMES_MAX = 18, 32             # the original's per character; the remaster's
EXTRA_OFS, EXTRA_MAX = 32768, 28672     # the new pictures' blocks: after the sheet and its appendix (pack.i);
EXTRA_PART2 = 2048                      # (their second part's place: EXTRA_OFS + this, its own packed file)
                                        # the packed disk (M3) keeps them a file of their own (no longer the
                                        # slot's 4 KB tail), read into a back screen (frames.i pack_extras;
                                        # 32,000 bytes: 28 K leaves its packed bytes room; Helga's makeover
                                        # replaces her whole sheet, ~24 K)
AREA_LEN = 0x40800 - 0x26000            # a fighter's half of the region (src/memory.i AREA_LEN, pack.i)
DIR_BLOCKS = FRAMES_MAX * (4 + 8 + 12)  # pack.i: the directory, the table, the boxes
FULL_FRAME = 5 * 8 * 90 * 2             # a 64 x 90 frame: 4 planes + mask, and its mirror
MIR_MAX, TINT_MAX = 0x1C40, 12800 - 0x1C40  # TL_MFMBUF (12,800 bytes, idle in a fight): a picture without a
                                        # mirror flipped there (pack.i mir_pick), a stance or hit picture
                                        # tinted after it (spec.i FS_TINT: Maria's blush, Franz's soaking)


# build.py --variant NAME=DIR: a character's new pictures from frames_new/DIR where it has them (else NAME's own),
# to compare a look in the game (user: Helga's robust build); HKM_FRAMES_VARIANT="helga=helga_robust,..."
VARIANT = dict(v.split('=', 1) for v in os.environ.get('HKM_FRAMES_VARIANT', '').split(',') if '=' in v)

def area_use(tab, nomir=0):
    """pack.i's layout of a fighter's area: from its destination, the palette and its 2 bytes before it (34),
    the directory and tables, the blocks (4 planes + mask, W words x H rows, one per distinct frame), their
    mirrors after them (on an even address), but for the frames in nomir (bits; their blocks last)."""
    blocks, mirrored, seen = 0, 0, set()
    for f, (off, w, h, _yo) in enumerate(tab):
        if off and (off, w, h) not in seen:
            seen.add((off, w, h))
            blocks += 5 * 2 * w * h
            if not nomir >> f & 1:
                mirrored += 5 * 2 * w * h
    return 34 + DIR_BLOCKS + blocks + (blocks & 1) + mirrored


def die(msg):
    sys.exit(f'frames: {msg}')


def table(img, c):
    u32 = lambda a: struct.unpack('>I', img[a - ORG:a - ORG + 4])[0]
    t = 0x25E0 if c == 0 else u32(0x2594 + 4 * (c - 1))
    return [struct.unpack('>4H', img[t + 8 * f - ORG:t + 8 * f + 8 - ORG]) for f in range(FRAMES)]


def sheet_path(sheets, fixed, c):
    fn = f'{TRACKS[c]:03d}_{NAMES[c]}.pi1'
    return os.path.join(fixed, fn) if os.path.exists(os.path.join(fixed, fn)) else os.path.join(sheets, fn)


class Sheet:
    """A Degas PI1: palette (Atari ST $0RGB words, 3 bits a gun) and 320 x 200 pixels, 4 planes."""

    def __init__(self, data):
        self.data = bytearray(data)
        self.pal = [struct.unpack('>H', data[2 + 2 * k:4 + 2 * k])[0] for k in range(16)]

    def get(self, x, y):
        o = 34 + y * 160 + (x // 16) * 8
        return sum(((struct.unpack('>H', self.data[o + 2 * p:o + 2 * p + 2])[0] >> (15 - x % 16)) & 1) << p
                   for p in range(4))

    def put(self, x, y, v):
        o = 34 + y * 160 + (x // 16) * 8
        for p in range(4):
            w = struct.unpack('>H', self.data[o + 2 * p:o + 2 * p + 2])[0] & ~(1 << (15 - x % 16))
            self.data[o + 2 * p:o + 2 * p + 2] = struct.pack('>H', w | ((v >> p) & 1) << (15 - x % 16))

    def rgb(self):                                    # 8-bit guns from 3-bit ones
        return [(((c >> 8) & 7) * 255 // 7, ((c >> 4) & 7) * 255 // 7, (c & 7) * 255 // 7) for c in self.pal]


def write_png(path, rows, pal):
    """An indexed PNG (8 bits a pixel), palette pal [(r, g, b)]."""
    h, w = len(rows), len(rows[0])
    raw = b''.join(b'\0' + bytes(r) for r in rows)
    ch = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
    data = (b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 3, 0, 0, 0))
            + ch(b'PLTE', b''.join(bytes(c) for c in pal)) + ch(b'IDAT', zlib.compress(raw)) + ch(b'IEND', b''))
    open(path, 'wb').write(data)                          # (made first: a failure leaves no empty file)


def read_png(path):
    """An indexed PNG: rows of colour indices (filters undone; 1-8 bits a pixel)."""
    d = open(path, 'rb').read()
    if d[:8] != b'\x89PNG\r\n\x1a\n':
        die(f'{path}: not a PNG')
    i, idat = 8, b''
    while i < len(d):
        n, t = struct.unpack('>I', d[i:i + 4])[0], d[i + 4:i + 8]
        if t == b'IHDR':
            w, h, depth, ctype, _c, _f, inter = struct.unpack('>IIBBBBB', d[i + 8:i + 21])
        elif t == b'IDAT':
            idat += d[i + 8:i + 8 + n]
        i += 12 + n
    if ctype != 3 or inter:
        die(f'{path}: an indexed PNG (the sheet\'s palette), not interlaced, expected')
    raw, stride = zlib.decompress(idat), (w * depth + 7) // 8
    rows, prev, j = [], bytearray(stride), 0
    for _y in range(h):
        f, line = raw[j], bytearray(raw[j + 1:j + 1 + stride])
        j += 1 + stride
        for x in range(stride):
            a, b, c = line[x - 1] if x else 0, prev[x], prev[x - 1] if x else 0
            if f == 1:
                line[x] = (line[x] + a) & 255
            elif f == 2:
                line[x] = (line[x] + b) & 255
            elif f == 3:
                line[x] = (line[x] + (a + b) // 2) & 255
            elif f == 4:
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append([(line[(x * depth) // 8] >> (8 - depth - (x * depth) % 8)) & ((1 << depth) - 1)
                     for x in range(w)])
        prev = line
    return rows


def export(img, sheets, fixed, out):
    for c, name in enumerate(NAMES):
        sh = Sheet(open(sheet_path(sheets, fixed, c), 'rb').read())
        d = os.path.join(out, name)
        os.makedirs(d, exist_ok=True)
        lines = [f'# {name}: frame, width x height (px), y offset (rows from the feet to the frame\'s bottom)']
        seen = {}
        for f, (off, w, h, yo) in enumerate(table(img, c)):
            if off == 0 or h == 0:
                continue
            if (off, w, h) in seen:
                lines.append(f'{f:2d}  as {seen[(off, w, h)]}')
                continue
            seen[(off, w, h)] = f
            top, x0 = off // 40 - (h - 1), (off % 40) * 8
            write_png(os.path.join(d, f'f{f:02d}.png'),
                      [[sh.get(x0 + x, top + y) for x in range(16 * w)] for y in range(h)], sh.rgb())
            lines.append(f'{f:2d}  {16 * w} x {h}  y {yo}')
        open(os.path.join(d, 'frames.txt'), 'w').write('\n'.join(lines) + '\n')
    print(f'exported every fighter\'s frames to {out}/NAME/')


def parse(path):
    """content/frames.txt: [NAME], then lines "lower N" (every picture of his drawn N rows lower: Miguel's, whose
    boots touch their line with the toe's tip alone, user 2026-11-15), "FRAME FILE.png [y N]" (a new picture; y: rows from the feet to
    its bottom), "FRAME FILE.png over [y N]" (a redrawn picture the size of the sheet's own for that frame:
    painted over it on the sheet, its table entry kept, or its y given: no memory, no extras; a frame no
    longer showing Tiertex's picture lends its place; FILE.patch.png: only its pixels other than KEEP painted,
    content/frame_patch.py) or "FRAME = OTHER" (the picture of
    another frame of its own: no memory, the same block); a new picture's line may end "nomirror" (no
    mirror kept: see the usage), and "FRAME nomirror" keeps the sheet's own picture without its mirror
    (user 2026-11-10: Kwon's rare ones, room for his new pictures; pack.i packs them first). "FRAME FILE.bin
  nomirror": a data block in the picture's place (OUTDIR/FILE.bin, made before this, e.g. content/legs.py's:
  W 1, its bytes as its 4 planes, padded to 8; never drawn; user 2026-11-12, Shepski's legs' table). A new
  picture's line may also carry "from F [mirror] at X Y" clauses (FROM): the picture an edit of Tiertex's frame
  F (its box as export cuts it, mirrored first or not), the frame's top left at (X, Y) in the picture; "from cue
  WORD fill F outline O at X Y": a word in Tiertex's hit-cue lettering (assets/kit/fx/cue_words.py WORDS, made from
  the fx sheet's glyphs), its fill colour F, its outline O, its box's top left at (X, Y). This tree
  keeps FILE.png; the release ships FILE.patch.png instead (content/frame_patch.py from make: each pixel equal
  to the k-th clause's frame there KEEP + k, the rest as they are), and build paints it on the frames cut from
  the sheet when FILE.png is not there (2026-11-28: pictures keeping parts of his frames pixel for pixel)."""
    out, cur = {}, None
    for n, line in enumerate(open(path, encoding='utf-8'), 1):
        s = line.split('#', 1)[0].strip()
        if not s:
            continue
        m = re.fullmatch(r'\[(\w+)\]', s)
        if m:
            if m.group(1).lower() not in NAMES:
                die(f'{path} line {n}: no character {m.group(1)}')
            cur_c = NAMES.index(m.group(1).lower())
            cur = out.setdefault(cur_c, [])
            continue
        if s == 'soften':                                 # his pictures' black lines softened (soften_lines.py)
            if cur is None:
                die(f'{path} line {n}: no character yet')
            SOFTEN.add(cur_c)
            continue
        m = re.fullmatch(r'lower\s+(\d+)', s)             # every picture of his that many rows lower
        if m:
            if cur is None:
                die(f'{path} line {n}: no character yet')
            LOWER[cur_c] = int(m.group(1))
            continue
        froms = [(int(f) if f else ('cue', w, int(fi), int(ou)), bool(mi), int(x), int(y))
                 for f, mi, w, fi, ou, x, y in re.findall(FROM_RE, s)]
        s = re.sub(FROM_RE, '', s).strip()
        nomir = s.endswith(' nomirror')
        s = s[:-len(' nomirror')].rstrip() if nomir else s
        if nomir and re.fullmatch(r'\d+', s):         # the sheet's own picture, its mirror not kept
            if cur is None:
                die(f'{path} line {n}: no character yet')
            cur.append((int(s), 'keep', None, n, True))
            continue
        m = re.fullmatch(r'(\d+)\s+(\S+\.(?:png|bin))(?:\s+y\s+(-?\d+)|\s+(over)(?:\s+y\s+(-?\d+))?)?', s) \
            or re.fullmatch(r'(\d+)\s*=\s*(\d+)', s)
        if not m or cur is None:
            die(f'{path} line {n}: expected "[NAME]", "FRAME FILE.png [y N | over [y N]] [nomirror]" or '
                f'"FRAME = OTHER"')
        if nomir and (m.group(2).isdigit() or m.group(4)):
            die(f'{path} line {n}: "nomirror" is for a new picture only')
        if froms and (m.group(2).isdigit() or not m.group(2).endswith('.png')   # ("over" too: Helga's
                      or m.group(2).endswith('.patch.png')):                      # down.png, its shoe)
            die(f'{path} line {n}: "from F at X Y" is for a new picture (FILE.png) only')
        if froms:
            FROM[(cur_c, m.group(2))] = froms
        f = int(m.group(1))
        if not 0 <= f < FRAMES_MAX:
            die(f'{path} line {n}: frames are 0-{FRAMES_MAX - 1}')
        if m.group(2).isdigit():
            cur.append((f, int(m.group(2)), None, n, False))
        elif m.group(4):
            cur.append((f, m.group(2), ('over', m.group(5) and int(m.group(5))), n, False))
        else:
            cur.append((f, m.group(2), int(m.group(3) or 0), n, nomir))
    return out


LOWER = {}                                                # (parse: a character's "lower N")
SOFTEN = set()                                            # (parse: the characters with "soften")
FROM = {}                                                 # (parse: (character, FILE.png): [(F, mirror, X, Y)]; F
                                                          # ('cue', WORD, fill, outline) for a cue's word)
FROM_RE = r'\s+from\s+(?:(\d+)(\s+mirror)?|cue\s+(\S+)\s+fill\s+(\d+)\s+outline\s+(\d+))\s+at\s+(-?\d+)\s+(-?\d+)'


def frame_pixels(sh, entry, mirror=False):
    """A frame of the sheet's own (its table entry), cut as export cuts it: rows of colour indices."""
    off, w, h, _y = entry
    if not 0 < off < 0x8000 or not h:
        return None
    top, x0 = off // 40 - (h - 1), (off % 40) * 8
    rows = [[sh.get(x0 + x, top + y) for x in range(16 * w)] for y in range(h)]
    return [r[::-1] for r in rows] if mirror else rows


def cue_rows(text, fill, outline):
    """A word in Tiertex's hit-cue lettering (assets/kit/fx/cue_words.py, from the fx sheet's glyphs), its fill and
    outline those colours, -1 where it has no pixel."""
    kit = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'kit', 'fx')
    if kit not in sys.path:
        sys.path.insert(0, kit)
    import cue_words                                      # pyrefly: ignore[missing-import]  (assets/kit/fx: on the path above)
    if text not in cue_words.WORDS:
        die(f'from cue {text}: cue_words.py makes {", ".join(cue_words.WORDS)}')
    return cue_words.indexed(text, fill, outline)


def from_bases(sh, tab, froms):
    """A FROM picture's frames: [(rows, X, Y)], from the sheet as extracted (sh) and the original's table; a
    cue's word made from the fx sheet (cue_rows)."""
    out = []
    for f, mirror, x, y in froms:
        if isinstance(f, tuple):
            out.append((cue_rows(*f[1:]), x, y))
            continue
        rows = frame_pixels(sh, tab[f], mirror) if f < len(tab) else None
        if rows is None:
            die(f'from {f}: no picture of the sheet\'s')
        out.append((rows, x, y))
    return out


def unpatch(patch, bases):
    """A FROM picture back from its patch: KEEP + k the k-th frame's pixel there, the rest as they are."""
    out = []
    for y, r in enumerate(patch):
        row = []
        for x, v in enumerate(r):
            if v >= KEEP:
                if v - KEEP >= len(bases):
                    die(f'a patch\'s colour {v}: no "from" clause {v - KEEP}')
                rows, bx, by = bases[v - KEEP]
                u, t = x - bx, y - by
                if not (0 <= t < len(rows) and 0 <= u < len(rows[0])) or rows[t][u] < 0:
                    die(f'a patch\'s pixel ({x}, {y}): outside its frame')
                v = rows[t][u]
            row.append(v)
        out.append(row)
    return out


def build(img, sheets, fixed, listing, newdir, out):
    os.makedirs(out, exist_ok=True)
    new = parse(listing)
    lines = ['# GENERATED by content/frames.py build: the remaster\'s frame tables (character, frame:',
             '# bottom-line offset, width in words, height, y offset); frames 0-17 as the original\'s.']
    room, over, exact = [], [], []
    for c, name in enumerate(NAMES):
        tab = table(img, c) + [(0, 0, 0, 0)] * (FRAMES_MAX - FRAMES)
        if c in new:
            src = sheet_path(sheets, fixed, c)
            sh = Sheet(open(src, 'rb').read())
            orig = Sheet(bytes(sh.data))              # (as extracted: the FROM pictures' frames)
            extras, last, kept = b'', [], set()      # (the unmirrored pictures: last; the sheet's: kept)
            for f, fn, yo, n, nomir in new[c]:
                if fn == 'keep':                          # the sheet's picture, its mirror not kept
                    off, w, hh, _y = tab[f]
                    if not 0 < off < 0x8000:
                        die(f'{listing} line {n}: {name} frame {f} is no picture of the sheet\'s')
                    if 10 * w * hh > MIR_MAX:
                        die(f'{name}: frame {f} is {10 * w * hh} bytes with its mask: flipped into {MIR_MAX} at '
                            f'most (pack.i mir_pick, spec.i FS_TINT)')
                    kept.add(f)
                    continue
                if isinstance(fn, int):                   # another frame's picture
                    if not tab[fn][0]:
                        die(f'{listing} line {n}: {name} has no frame {fn}')
                    tab[f] = tab[fn]
                    continue
                if fn.endswith('.bin'):                   # a data block (OUTDIR/FILE.bin), never drawn
                    if not nomir:
                        die(f'{listing} line {n}: {fn}: a data block is "nomirror"')
                    data = open(os.path.join(out, fn), 'rb').read()
                    data += bytes(-len(data) % 8)
                    tab[f] = ('last', f)
                    last.append((f, data, 1, len(data) // 8, 0))
                    continue
                vdir = VARIANT.get(name)              # (a variant's picture, if it has one: build.py --variant)
                path = os.path.join(newdir, vdir, fn) if vdir else ''
                pic = path if path and os.path.exists(path) else os.path.join(newdir, name, fn)
                if (c, fn) in FROM and not os.path.exists(pic):   # (a release: the patch on his frames)
                    rows = unpatch(read_png(pic[:-4] + '.patch.png'), from_bases(orig, table(img, c), FROM[(c, fn)]))
                else:
                    rows = read_png(pic)
                h, wpx = len(rows), len(rows[0])
                if isinstance(yo, tuple):                 # painted over the sheet's own picture
                    off, w, hh, _y = tab[f]
                    if off >= 0x8000 or not off or (w * 16, hh) != (wpx, h):
                        die(f'{listing} line {n}: {name}/{fn} is {wpx} x {h}; "over" needs frame {f}\'s own '
                            f'picture on the sheet, the same size ({w * 16} x {hh})')
                    x0, y1 = (off % 40) * 8, off // 40   # (its bottom line: plane offset y * 40 + x / 8)
                    for y in range(h):
                        for x in range(wpx):
                            if rows[y][x] != KEEP:        # (a patch's: content/frame_patch.py)
                                sh.put(x0 + x, y1 - h + 1 + y, rows[y][x])
                    if yo[1] is not None:                 # ("over y N": its own rows from the feet)
                        tab[f] = (off, w, hh, yo[1])
                    continue
                if c in SOFTEN:                           # ("soften": this picture's lines; the sheet's own below)
                    rows = soften_lines.soften(rows)
                if wpx % 16:
                    die(f'{name}/{fn}: {wpx} wide, a multiple of 16 expected')
                if any(v > 15 for r in rows for v in r):
                    die(f'{name}/{fn}: colours 0-15 only (the sheet\'s palette)')
                block = b''
                for p in range(4):                        # the block's 4 planes, rows of W words
                    for y in range(h):
                        block += bytes(sum(((rows[y][x + i] >> p) & 1) << (7 - i) for i in range(8))
                                       for x in range(0, wpx, 8))
                if nomir:
                    if len(block) // 4 * 5 > MIR_MAX:     # (4 planes and its mask, flipped in TL_MFMBUF)
                        die(f'{name}: {fn} is {len(block) // 4 * 5} bytes with its mask: a picture without a '
                            f'mirror is flipped into {MIR_MAX} at most (pack.i mir_pick, spec.i FS_TINT)')
                    tab[f] = ('last', f)                  # (its place once the others are in)
                    last.append((f, block, wpx // 16, h, yo))
                    continue
                tab[f] = (0x8000 + len(extras) // 2, wpx // 16, h, yo)
                extras += block
            if c in SOFTEN:                               # ("soften": the sheet's own pictures still shown, each once)
                for off, w, hh in sorted({e[:3] for e in tab if isinstance(e[0], int) and 0 < e[0] < 0x8000}):
                    x0, y1 = (off % 40) * 8, off // 40
                    pic = [[sh.get(x0 + x, y1 - hh + 1 + y) for x in range(w * 16)] for y in range(hh)]
                    for y, row in enumerate(soften_lines.soften(pic)):
                        for x, v in enumerate(row):
                            if v != pic[y][x]:
                                sh.put(x0 + x, y1 - hh + 1 + y, v)
            nomask, cuts = 0, [len(extras)]
            for f, block, w, h, yo in last:
                e = (0x8000 + len(extras) // 2, w, h, yo)
                tab = [e if t == ('last', f) else t for t in tab]
                extras += block
                cuts.append(len(extras))
            for f, e in enumerate(tab):
                if any(e == tab[g] for g, *_ in last) or any(e == tab[g] for g in kept):
                    nomask |= 1 << f
            if c in LOWER:                                # ("lower N": drawn N rows lower, its feet's line under it)
                tab = [(off, w, h, yo - LOWER[c]) if off else (off, w, h, yo) for off, w, h, yo in tab]
            if len(extras) > 2 * EXTRA_MAX:
                die(f'{name}: its new pictures take {len(extras)} bytes, {2 * EXTRA_MAX} at most in its slot')
            part1 = len(extras)                           # two parts if need be: split between blocks
            if part1 > EXTRA_MAX:
                ends = sorted({(e[0] - 0x8000) * 2 + 8 * e[1] * e[2] for e in tab if e[0] >= 0x8000} | set(cuts))
                part1 = max((x for x in ends if x <= EXTRA_MAX), default=0)   # ("nomirror" ones in either:
                                                                                # pack_extras reads part 1 again)
                if len(extras) - part1 > EXTRA_MAX or not part1:
                    die(f'{name}: its new pictures ({len(extras)} bytes) do not split in two parts of '
                        f'{EXTRA_MAX} at most')
            keep = set()                                  # the sheet's pictures the table no longer shows
            for off, w, hh, _y in tab:                    # blanked (user 2026-11-06: disk room; every reader
                if 0 < off < 0x8000:                      # goes through this table in the remaster: the fights,
                    y1, b0 = off // 40, off % 40          # the bio pages, content/bios.py --remaster, the story
                    for y in range(y1 - hh + 1, y1 + 1):  # pages): whole 16-px words none of its pictures touch
                        keep.update((y, x) for x in range(b0 // 2, (b0 + 2 * w - 1) // 2 + 1))
            blanked = 0
            for y in range(200):
                for x in range(20):
                    if (y, x) not in keep:
                        o = 34 + y * 160 + x * 8
                        blanked += any(sh.data[o:o + 8])
                        sh.data[o:o + 8] = bytes(8)
            if blanked:
                print(f'frames: {name}: {blanked} words of pictures no longer shown blanked')
            app = b'HKMX' + struct.pack('>HHL', part1, len(extras) - part1, nomask) + \
                b''.join(struct.pack('>4H', *e[:3], e[3] & 0xFFFF) for e in tab)
            open(os.path.join(out, os.path.basename(src)), 'wb').write(bytes(sh.data[:32034]) + app)
            open(os.path.join(out, f'{name}.extras'), 'wb').write(extras)
        lines.append(f'[{name.upper()}]')
        for f in (0xF, 0x10):                             # (his stance, his hit picture: tinted by a blush or a
            if tab[f][1] * tab[f][2] * 10 > TINT_MAX:     # soaking, spec.i FS_TINT)
                die(f'{name}: frame {f} is {tab[f][1] * tab[f][2] * 10} bytes: a tinted copy takes {TINT_MAX} '
                    f'at most (spec.i FS_TINT)')
        lines += [f'{f:2d} {off} {w} {h} {yo}' for f, (off, w, h, yo) in enumerate(tab) if off]
        use = area_use(tab, nomask if c in new else 0)
        room.append(f'{name} {(AREA_LEN - use) // 1024}K ({(AREA_LEN - use) // FULL_FRAME})')
        exact.append(f'{name} {use}')
        if use > AREA_LEN:
            over.append(f'{name}: {use} bytes packed, {AREA_LEN} at most (docs/memory_plan.md)')
    open(os.path.join(out, 'frames.txt'), 'w').write('\n'.join(lines) + '\n')
    if over:
        die('a fighter does not fit its half of the region: ' + '; '.join(over))
    print(f'frames: {sum(len(v) for v in new.values())} new frame(s), {len(new)} sheet(s) in {out}')
    print('room left in the region (remaster; full 64 x 90 frames): ' + ', '.join(room))
    print(f'  used of each one\'s {AREA_LEN} bytes (docs/memory_plan.md): ' + ', '.join(exact))


DIGITS = {'0': '111101101101111', '1': '010110010010111', '2': '111001111100111', '3': '111001111001111',
          '4': '101101111001001', '5': '111100111001111', '6': '111100111101111', '7': '111001001001001',
          '8': '111101111101111', '9': '111101111001111', ',': '000000000010100'}


def sheets(built, out):
    """Each fighter's remaster frames on one reference PNG (see the usage)."""
    os.makedirs(out, exist_ok=True)
    tabs, cur = {}, None
    for line in open(os.path.join(built, 'frames.txt')):
        t = line.split('#', 1)[0].strip()
        if t.startswith('['):
            cur = tabs.setdefault(t.strip('[]').lower(), {})
        elif t and cur is not None:
            f, off, w, h, yo = map(int, t.split())
            cur[f] = (off, w, h, yo)
    BG, INK, LINE = 16, 17, 18
    for c, name in enumerate(NAMES):
        pi1 = os.path.join(built, f'{TRACKS[c]:03d}_{name}.pi1')
        if name not in tabs or not os.path.exists(pi1):
            continue
        sh = Sheet(open(pi1, 'rb').read())
        xp = os.path.join(built, f'{name}.extras')
        extras = open(xp, 'rb').read() if os.path.exists(xp) else b''
        pics = {}                                     # (off, w, h) -> ([frames], yo)
        for f, (off, w, h, yo) in sorted(tabs[name].items()):
            if off and h:
                pics.setdefault((off, w, h), ([], yo))[0].append(f)

        def pixel(off, w, h, x, y):
            if off < 0x8000:
                return sh.get((off % 40) * 8 + x, off // 40 - (h - 1) + y)
            o, plane = (off - 0x8000) * 2, 2 * w * h
            return sum(((extras[o + p * plane + y * 2 * w + x // 8] >> (7 - x % 8)) & 1) << p for p in range(4))
        W, gap, label = 640, 8, 8
        rows, x, cur_row = [], gap, []
        for key, (fs, yo) in pics.items():
            pw = 16 * key[1]
            if x + pw + gap > W and cur_row:
                rows.append(cur_row)
                cur_row, x = [], gap
            cur_row.append((x, key, fs, yo))
            x += pw + gap
        if cur_row:
            rows.append(cur_row)
        heights = [label + max(k[2] + yo for _x, k, _f, yo in r) + gap for r in rows]
        img = [[BG] * W for _ in range(sum(heights) + gap)]
        top = gap
        for r, rh in zip(rows, heights):
            base = top + rh - gap                     # the feet's line
            for x0 in range(W):
                img[base][x0] = LINE
            for x, (off, w, h), fs, yo in r:
                text = ','.join(map(str, fs))
                for i, ch in enumerate(text):
                    for k, bit in enumerate(DIGITS[ch]):
                        if bit == '1' and x + 4 * i + k % 3 < W:
                            img[top + k // 3][x + 4 * i + k % 3] = INK
                for y in range(h):
                    for xx in range(16 * w):
                        v = pixel(off, w, h, xx, y)
                        if v:
                            img[base - yo - h + y][x + xx] = v
            top += rh
        pal = sh.rgb() + [(120, 120, 120), (255, 255, 255), (90, 90, 90)]
        write_png(os.path.join(out, f'{TRACKS[c]:03d}_{name}.png'), img, pal)
    print(f'the remaster\'s frame sheets: {out}/NNN_NAME.png')


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in ('export', 'build', 'sheets'):
        sys.exit(__doc__)
    if sys.argv[1] == 'sheets':
        return sheets(*sys.argv[2:4])
    img = open(sys.argv[2], 'rb').read()
    if sys.argv[1] == 'export':
        export(img, *sys.argv[3:6])
    else:
        build(img, *sys.argv[3:8])


if __name__ == '__main__':
    main()
