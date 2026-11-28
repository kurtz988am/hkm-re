#!/usr/bin/env python3
"""A stage's animation file (src/stage_anim.i; user 2026-11-15: background animation as an optional feature of the
extra RAM: "the cheering crowd in the Barcelona stage, and some night city lights in Amsterdam" at least): small
rectangles of the stage's picture, each with a few frames shown in a sequence, copied into the picture by the
68000 from the extra RAM (docs/memory_plan.md 7, docs/background_fx.md C).

ANIM.TXT (assets/STAGE/anim.txt), a line a patch:
  patch X Y SEQ [start N] [chip] F0.png F1.png ..
chip: the patch is in the stage's part for a stock A500 too (--chip: a file of those alone, in chip RAM, in the
stage's sky block: build.py; user 2026-11-16: "fit the planes, camera flashes, and the small neons you suggest
into an A500's Chip RAM").
X and the frames' width multiples of 16 px; each patch cut down to the rows and 16-px words where a frame differs
from F0 (2026-11-16: drawn boxes had margins; Amsterdam's chip part then had room for another). The frames: indexed PNGs of one size in the stage's colours, beside
ANIM.TXT; F0 must be the stage's own pixels there (the picture as it loads: the sequence starts on it).
SEQ: its steps, FRAME:UPDATES with commas (0:30,1:3,2:3: frame 0 for 30 updates, 16.7 a second in turbo, then 1
for 3 ..), run round and round; a step may end :FLAGS, as the frame shows: s the screen's shake, b a boom (Merkeva's
when he fights, else the fall's thud, low; 1:2:sb); r its length at random each time, from UPDATES to twice it
less one (user 2026-11-16, Barcelona's crowd: "Ok to randomise"; the schedule below counts UPDATES); a bar in place of a comma (0:1|1:4,2:4): the rounds after the first go on from
the step after it (the stage's own frame shown once only). start N: its first step N updates longer (patches out
of step with each other).
A patch whose frame is more than BUDGET words to copy is split into columns, each a patch of its own, the
columns' steps one update apart (the measure of 2026-11-15: 2,880 words in one update were a late frame in 7%
of them, 640 in none).
A rider at most (user 2026-11-15: "the odd night cyclist along the canal road"; stage_anim.i sa_ride):
  rider ROW FROM TO SPEED GAP STEP DELAY [left|right|both] F0.png F1.png ..
its frames a multiple of 16 px wide (colour 0 clear), facing right (mirrored for its passes to the left; only the
way or ways it rides stored), drawn over the
screen's stage each update from its top row ROW of the picture, its left edge from x FROM to TO (px of the
picture, its band's parallax: wide.i std_bands), SPEED 1/16 px a frame, its frame changing every STEP px (its
pedalling); GAP frames between its passes, the first after DELAY frames; its way: always left (from TO to FROM;
the user's cyclist, 2026-11-16: "The cyclist rides right to left"), always right, or both (each pass back the
other way, the first to the right; the default).

The file: the patches (a word), then 16 bytes each: its offset in a plane (y x 60 + x / 8), its words a row, its
rows, its sequence's offset, the step it is at (an offset) and the updates left of it (the player's work
words), its frames' offset, its frames' count; the rider's record's offset (a word, 0: none); the sequences (a step 4 bytes: frame, flags (none yet), updates
as a word; $FF ends one, its word the step to go on from); the frames, each 4 planes of rows of words, stored as their difference (exclusive or)
from the first, the stage's own pixels (so the first all zeros: the two drafts of 2026-11-15 packed to 8.0 KB
so, 14.7 KB whole), made whole as the file loads (stage_anim.i sa_load); the rider's record (words: ROW, FROM,
TO, SPEED, GAP, its frames' count, the right-going frames' offset, the left-going's, its rows, STEP; its work:
its x (a long, 1/16 px), the frames left of its wait, its way (0 right, 1 left), the frame count at its last
move (a long); then 1 if each pass turns back, 0 if not; its words a row; its work: drawn in the stage, the
first column and the words a row of the stage's pixels kept under it; their room's offset), its frames, whole (a
row: its mask's words, then its 4 planes', a row each), and that room (its words and one, its rows, 4 planes). Offsets from the file's
start.
OUT.bin.whole: the file with its frames whole, as it is in memory (emu/anim_check.py).

The player copies BUDGET words an update at most (stage_anim.i SA_BUDGET): a patch past them waits an update.
Printed: over a long run, the most copied in one, and how often a patch waited.

usage: stage_anim.py STAGE.png ANIM.TXT OUT.bin [PREVIEW.gif] [--chip CHIP.bin]"""
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import frames

ROW = 60                                                  # (wide.i WIDE_ROW: a stage's bytes a row)
BUDGET = 700                                              # words copied in an update at most (~0.11 frame)


def die(msg):
    sys.exit(f'stage_anim.py: {msg}')


def planes(rows):
    """Rows of colour indices: 4 planes, each its rows of bytes."""
    out = b''
    for p in range(4):
        for r in rows:
            out += bytes(sum(((r[x + b] >> p) & 1) << (7 - b) for b in range(8)) for x in range(0, len(r), 8))
    return out


RIDER = None                                              # (parse: the rider's, if any)
CHIP = set()                                              # (parse: the patches marked chip)
FLAGS = {'s': 1, 'b': 2, 'r': 4}                          # a step's: s the screen's shake, b a boom (stage_anim.i sa_fx),
                                                          # r its length at random (sa_tick)


def step(s):
    """FRAME:UPDATES[:FLAGS] -> (frame, updates, flags)"""
    v = s.split(':')
    if len(v) not in (2, 3) or any(c not in FLAGS for c in (v[2] if len(v) == 3 else '')):
        die(f'a step is FRAME:UPDATES[:FLAGS], FLAGS of {"".join(FLAGS)}: {s}')
    return int(v[0]), int(v[1]), sum(FLAGS[c] for c in (v[2] if len(v) == 3 else ''))


def parse(png, txt):
    """[(x, y, w, h, [(frame, updates)], start, [frames: rows of indices], loop)], wide ones split into columns."""
    stage, out = frames.read_png(png), []
    global RIDER
    RIDER = None
    CHIP.clear()
    for n, line in enumerate(open(txt), 1):
        t = line.split('#', 1)[0].split()
        if not t:
            continue
        if t[0] == 'rider':
            way = t[8] if len(t) > 8 and t[8] in ('left', 'right', 'both') else 'both'
            names = t[9:] if len(t) > 8 and t[8] == way else t[8:]
            if len(t) < 9 or RIDER or not names:
                die(f'{txt} line {n}: one rider, rider ROW FROM TO SPEED GAP STEP DELAY [left|right|both] F0.png ..')
            fr = [frames.read_png(os.path.join(os.path.dirname(txt), f)) for f in names]
            if any(len(f[0]) != len(fr[0][0]) or len(f[0]) % 16 or len(f[0]) > 128 or len(f) != len(fr[0]) for f in fr) \
                    or int(t[6]) < 1 or int(t[4]) < 1:
                die(f'{txt} line {n}: the rider\'s frames of one size, 16 to 128 px wide by 16; SPEED and STEP 1 or more')
            RIDER = tuple(int(v) for v in t[1:8]) + (fr, way)
            continue
        if t[0] != 'patch' or len(t) < 6:
            die(f'{txt} line {n}: patch X Y SEQ [start N] F0.png F1.png ..')
        x, y = int(t[1]), int(t[2])
        loop = t[3].count(',', 0, t[3].index('|')) + 1 if '|' in t[3] else 0   # (the step a round goes back to)
        seq = [step(s) for s in t[3].replace('|', ',').split(',')]
        rest, start, chip = t[4:], 0, False
        if rest[0] == 'start':
            start, rest = int(rest[1]), rest[2:]
        if rest[0] == 'chip':
            chip, rest = True, rest[1:]
        fr = [frames.read_png(os.path.join(os.path.dirname(txt), f)) for f in rest]
        w, h = len(fr[0][0]), len(fr[0])
        if any((len(f[0]), len(f)) != (w, h) for f in fr):
            die(f'{txt} line {n}: frames of different sizes')
        if x % 16 or w % 16 or x + w > len(stage[0]) or y + h > len(stage):
            die(f'{txt} line {n}: x and the width multiples of 16, inside the picture')
        if any(not 0 <= f < len(fr) or not 1 <= u <= 65535 for f, u, _fl in seq) or len(seq) < 2:
            die(f'{txt} line {n}: a sequence of 2 steps or more, FRAME:UPDATES, the frames 0 .. {len(fr) - 1}')
        if seq[0][0] != 0 or [r[x:x + w] for r in stage[y:y + h]] != fr[0]:
            die(f'{txt} line {n}: {rest[0]} is not the stage\'s own pixels at {x}, {y} (the first frame, the '
                f'sequence\'s first step: the picture as it loads)')
        moved = [r for r in range(h) if any(f[r] != fr[0][r] for f in fr[1:])]   # its rows and words that change
        if moved:                                         # alone (user 2026-11-16: room freed for a stock A500's;
            r0, r1 = moved[0], moved[-1] + 1              # the frames as drawn, a box about them)
            ws = [k for k in range(w // 16)
                  if any(f[r][16 * k:16 * k + 16] != fr[0][r][16 * k:16 * k + 16] for f in fr[1:] for r in range(h))]
            k0, k1 = ws[0], ws[-1] + 1
            fr = [[row[16 * k0:16 * k1] for row in f[r0:r1]] for f in fr]
            x, y, w, h = x + 16 * k0, y + r0, 16 * (k1 - k0), r1 - r0
        cols = 1
        while 4 * h * (w // 16) > BUDGET * cols and cols < w // 16:   # (columns of whole words, about even)
            cols += 1
        cw = -(-(w // 16) // cols) * 16
        for k, cx in enumerate(range(0, w, cw)):
            out.append((x + cx, y, min(cw, w - cx), h, seq, start + k,
                        [[r[cx:cx + cw] for r in f] for f in fr], loop))
            if chip:
                CHIP.add(len(out) - 1)
    return stage, out


def build(patches, whole=False):
    """The file: its frames as their difference from the first (the stage's own pixels: all zeros then; made
    whole again as it loads, stage_anim.i sa_load), or whole (what is in memory then: emu/anim_check.py's)."""
    head = 2 + 16 * len(patches) + 2                     # (the rider's record's offset after the patches')
    seqs, seq_at, data, recs = b'', [], b'', b''
    for x, y, w, h, seq, start, fr, loop in patches:
        seq_at.append(head + len(seqs))
        seqs += b''.join(struct.pack('>BBH', f, fl, u) for f, u, fl in seq) \
            + struct.pack('>BBH', 0xff, 0, seq_at[-1] + 4 * loop)   # (its end: the step to go on from)
    base = head + len(seqs)
    for i, (x, y, w, h, seq, start, fr, loop) in enumerate(patches):
        recs += struct.pack('>8H', y * ROW + x // 8, w // 16, h, seq_at[i], seq_at[i], seq[0][1] + start,
                            base + len(data), len(fr))
        first = planes(fr[0])
        data += b''.join(planes(f) if whole else bytes(a ^ b for a, b in zip(planes(f), first)) for f in fr)
    rider, r_at = b'', 0
    if RIDER:
        row, x0, x1, speed, gap, step_, delay, fr, way = RIDER
        r_at = base + len(data)
        h = len(fr[0])

        words = len(fr[0][0]) // 16

        def bits(r, f):                                   # (a row's words, bit 15 its first pixel)
            return b''.join(struct.pack('>H', sum(f(v) << (15 - i) for i, v in enumerate(r[16 * k:16 * k + 16])))
                            for k in range(words))

        def rows(fs):
            return b''.join(bits(r, lambda v: 1 if v else 0) + b''.join(bits(r, lambda v, p=p: (v >> p) & 1)
                                                                        for p in range(4)) for f in fs for r in f)
        right = rows(fr) if way != 'left' else b''
        left = rows([[r[::-1] for r in f] for f in fr]) if way != 'right' else b''
        r_ofs, l_ofs = r_at + 44, r_at + 44 + len(right)
        keep = l_ofs + len(left)                          # (the stage's pixels it covers: words and one, 4 planes)
        rider = struct.pack('>10HlHHLHH4H', row, x0 & 0xffff, x1 & 0xffff, speed, gap, len(fr),
                            r_ofs if right else l_ofs, l_ofs if left else r_ofs, h, step_,
                            16 * (x1 if way == 'left' else x0), delay, way == 'left', 0, way == 'both',
                            words, 0, 0, 0, keep) + right + left + bytes(8 * (words + 1) * h)
    out = struct.pack('>H', len(patches)) + recs + struct.pack('>H', r_at) + seqs + data + rider
    if len(out) > 0xffff:
        die(f'{len(out)} bytes: 65,535 at most (the offsets are words)')
    return out


def schedule(patches, updates):
    """Each update's words copied, as the player goes (stage_anim.i sa_tick: a patch past the update's BUDGET
    waits an update): [(words, [(patch, frame)], patches made to wait)]."""
    pos, left, out = [0] * len(patches), [p[4][0][1] + p[5] for p in patches], []
    for _ in range(updates):
        words, shown, late = 0, [], 0
        for i, (x, y, w, h, seq, start, fr, loop) in enumerate(patches):
            left[i] -= 1
            if not left[i]:
                cost = 4 * h * (w // 16)
                if words + cost > BUDGET:
                    left[i] = 1
                    late += 1
                    continue
                pos[i] = pos[i] + 1 if pos[i] + 1 < len(seq) else loop
                left[i] = seq[pos[i]][1]
                words += cost
                shown.append((i, seq[pos[i]][0]))
        out.append((words, shown, late))
    return out


def preview(stage, pal, patches, path, updates=None):
    """An animated GIF of the stage's rows the patches are in, twice the size, 60 ms an update (turbo's): as
    long as the longest patch's first round (720 updates at most: 43 s)."""
    from PIL import Image
    if not patches:                                       # (a rider alone: nothing to show here)
        return
    if updates is None:
        updates = min(720, max(240, max(p[5] + sum(s[1] for s in p[4]) for p in patches) + 20))
    y0 = max(0, min(p[1] for p in patches) - 8)
    y1 = min(len(stage), max(p[1] + p[3] for p in patches) + 8)
    pic = [r[:] for r in stage]
    ims = []
    for words, shown, late in schedule(patches, updates):
        for i, f in shown:
            x, y, w, h, seq, start, fr, loop = patches[i]
            for r in range(h):
                pic[y + r][x:x + w] = fr[f][r]
        im = Image.new('P', (len(stage[0]), y1 - y0))
        im.putpalette(pal)
        im.putdata([c for r in pic[y0:y1] for c in r])
        ims.append(im.resize((2 * im.width, 2 * im.height), Image.NEAREST))
    ims[0].save(path, save_all=True, append_images=ims[1:], duration=60, loop=0)


def main():
    args = sys.argv[1:]
    chip_out = None
    if '--chip' in args:
        i = args.index('--chip')
        chip_out, args = args[i + 1], args[:i] + args[i + 2:]
    sys.argv = sys.argv[:1] + args
    png, txt, out = args[:3]
    stage, patches = parse(png, txt)
    if chip_out:                                          # (the stock A500's part: the chip patches, no rider)
        global RIDER
        rider, RIDER = RIDER, None
        mine = [p for i, p in enumerate(patches) if i in CHIP]
        open(chip_out, 'wb').write(build(mine) if mine else b'')
        open(chip_out + '.whole', 'wb').write(build(mine, whole=True) if mine else b'')
        RIDER = rider
    blob = build(patches)
    open(out, 'wb').write(blob)
    open(out + '.whole', 'wb').write(build(patches, whole=True))
    sched = schedule(patches, 6000)
    most = max(w for w, s, l in sched)
    busy = sum(1 for w, s, l in sched if w)
    late = sum(l for w, s, l in sched)
    steps = sum(len(s) for w, s, l in sched)
    if len(sys.argv) > 4:
        from PIL import Image
        preview(stage, Image.open(png).getpalette()[:48], patches, sys.argv[4])
    print(f'stage animation: {len(patches)} patches, {len(blob)} bytes; the most copied in an update {most} words '
          f'({BUDGET} allowed), something copied in {100 * busy // len(sched)}% of them; {late} waits of an update '
          f'in {steps} steps' + (f'; a rider, {len(RIDER[7])} frames of {len(RIDER[7][0])} rows' if RIDER else '')
          + (f'; for chip RAM {len(CHIP)} patches, {os.path.getsize(chip_out)} bytes' if chip_out else ''))


if __name__ == '__main__':
    main()
