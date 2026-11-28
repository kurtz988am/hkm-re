#!/usr/bin/env python3
"""The loading logo of the plus disk and up (user): the box's HKM logo, scaled down, cleaned up and
recoloured, for the bootblock (boot.s, BOXLOGO) to read from track 0's free sectors.

usage: logo.py ART.PNG|ART.IFF|ART.BMP OUT.BIN OUT.I [PREVIEW.PNG] [--grade N] [--trim-right N]
       logo.py --tiertex LOGO.BIN OUT.BIN OUT.I

--tiertex: Tiertex's own loading logo (boot/logo.bin: 128 x 12, one bitplane, from the original bootblock) as a
logo file, shown as his bootblock showed it: at screen row 32, 96 pixels in, its colour graded line by line
(his copper list's own values), the text strip under it where his text was (its baseline on row 53). For the
remaster built without a logo file of its own (build.py --plain-logo, the source release): its bootblock holds
the unpacker and has no room left for the logo and its list (boot.s: 1,164 bytes of 1,024).

ART.PNG (user: the logo as drawn, assets/logo/hkm_amiga_8color_100px.png): an indexed PNG of at most 8
colours, at most H rows and W pixels wide, taken as it is (its colours, 8 bits a gun, to the Amiga's
4: the top nibble); centred in W, and in the H rows the screen gives the logo. --trim-right N: its last
N columns left out (hkm_trimmed_amiga_8color_100px.png is 129 wide: its last column, 6 pixels of the TM
mark's edge, goes; 144 wide would not fit track 0).

ART.IFF (user: a hand-made logo): an IFF ILBM of 3 bitplanes (8 colours), H rows, at most W pixels
wide (a multiple of 16; centred in W), packed (ByteRun1) or not; taken as it is, its colours too.
--grade N: its colour N graded by the copper as below (else no gradient).

ART.BMP: the logo from the box (art/logo_box.bmp, 32-bit BMP; its TM mark is left out). It is
area-averaged down to W x H, and each pixel sorted into what it is: the black background, the dark
outline (dark or blended pixels next to the logo), the letters (by their green against the row's
letters: highlight, body, shade) or the blue block (by its brightness: three tones); a pixel unlike
its four neighbours then takes theirs. The letters' body is one colour the copper grades from yellow
at the top to orange at the bottom (BAND rows a step: user, "dither / gradient as needed").
OUT.BIN: the screen's copper list (its bitplane and text-strip pointers 0: the bootblock fills them
in; the text strip 320 pixels wide, boot.s TEXT_W), then the 3 bitplanes, W / 8 bytes a row; at most
LIMIT bytes (track 0 after the bootblock).
OUT.I: where things are in it, for boot.s.
"""
import struct
import sys
import zlib

W, H = 128, 100
LIMIT = 0x1800 - 0x400
PAL = [(0, 0, 0), (1, 1, 3), (1, 4, 7), (2, 9, 11), (6, 12, 14), (13, 6, 1), (15, 12, 2), (15, 15, 9)]
BODY = 6                                # the letters' body: graded by the copper
TOP, BOT = (15, 14, 3), (15, 8, 0)      # its colour at the top and the bottom
BAND = 5
SCREEN_Y, TEXT_Y, TEXT_ROWS = 40, 146, 10   # screen rows (the display starts at line $2C)
DDF = 0x68                              # 128 px from x = 96
TM = (156, 174, 6, 27)                  # the TM mark's box in the art


def load(path):
    d = open(path, 'rb').read()
    if d[:2] != b'BM' or struct.unpack('<H', d[28:30])[0] != 32:
        sys.exit(f'{path}: a 32-bit BMP expected')
    off = struct.unpack('<I', d[10:14])[0]
    w, h = struct.unpack('<ii', d[18:26])
    px = [[None] * w for _ in range(abs(h))]
    for y in range(abs(h)):
        yy = abs(h) - 1 - y if h > 0 else y
        row = d[off + yy * w * 4:off + (yy + 1) * w * 4]
        for x in range(w):
            b, g, r, _a = row[4 * x:4 * x + 4]
            if TM[0] <= x <= TM[1] and TM[2] <= y <= TM[3] and min(r, g, b) > 60 and max(r, g, b) - min(r, g, b) < 60:
                r = g = b = 0
            px[y][x] = (r, g, b)
    return px


def scale(src, ow, oh):
    h, w = len(src), len(src[0])
    out = []
    for oy in range(oh):
        y0, y1 = oy * h / oh, (oy + 1) * h / oh
        row = []
        for ox in range(ow):
            x0, x1 = ox * w / ow, (ox + 1) * w / ow
            acc, wt = [0, 0, 0], 0
            for y in range(int(y0), min(h, int(y1) + 1)):
                fy = min(y + 1, y1) - max(y, y0)
                for x in range(int(x0), min(w, int(x1) + 1)):
                    f = fy * (min(x + 1, x1) - max(x, x0))
                    if f > 0:
                        for i in range(3):
                            acc[i] += src[y][x][i] * f
                        wt += f
            row.append(tuple(a / wt for a in acc))
        out.append(row)
    return out


def kind(p):
    r, g, b = p
    if max(p) < 55:
        return 'dark'
    if r > b + 50 and r > 110 and g > 70:              # the letters (shaded later, by the row)
        return 'letter'
    if b >= r - 10 and b > 60:                        # the blue block
        light = (r + g + b) / 3
        return 4 if light > 135 else 3 if light > 85 else 2
    return 'edge'


def ilbm(path):
    """An IFF ILBM: (palette [(r, g, b) 0-15], rows of colour indices, W wide)."""
    d = open(path, 'rb').read()
    if d[:4] != b'FORM' or d[8:12] != b'ILBM':
        sys.exit(f'{path}: not an IFF ILBM')
    chunks, i = {}, 12
    while i + 8 <= len(d):
        cid, n = d[i:i + 4], struct.unpack('>I', d[i + 4:i + 8])[0]
        chunks[cid] = d[i + 8:i + 8 + n]
        i += 8 + n + (n & 1)
    w, h, _x, _y, depth, _mask, comp = struct.unpack('>HHhhBBB', chunks[b'BMHD'][:11])
    if depth != 3 or h != H or w > W or w % 16:
        sys.exit(f'{path}: {w} x {h}, {depth} planes; {H} rows of 3 planes, at most {W} wide (a multiple of 16) expected')
    cmap = chunks[b'CMAP']
    pal = [tuple(cmap[3 * c + k] >> 4 for k in range(3)) for c in range(8)]
    body, raw, rowbytes = chunks[b'BODY'], bytearray(), w // 8
    if comp == 1:                                     # ByteRun1
        j = 0
        while j < len(body):
            n = body[j] if body[j] < 128 else body[j] - 256
            j += 1
            if n >= 0:
                raw += body[j:j + n + 1]
                j += n + 1
            elif n != -128:
                raw += bytes([body[j]]) * (1 - n)
                j += 1
    else:
        raw = bytearray(body)
    pad = (W - w) // 2
    lab = []
    for y in range(h):
        row = [0] * W
        for x in range(w):
            c = 0
            for p in range(3):
                byte = raw[(y * 3 + p) * rowbytes + x // 8]
                c |= ((byte >> (7 - x % 8)) & 1) << p
            row[pad + x] = c
        lab.append(row)
    return pal, lab


def png(path, trim=0):
    """An indexed PNG: (palette [(r, g, b) 0-15], rows of colour indices, W wide; its own height)."""
    d = open(path, 'rb').read()
    if d[:8] != b'\x89PNG\r\n\x1a\n':
        sys.exit(f'{path}: not a PNG')
    i, idat, plte = 8, b'', b''
    while i < len(d):
        n, t = struct.unpack('>I', d[i:i + 4])[0], d[i + 4:i + 8]
        if t == b'IHDR':
            w, h, depth, ctype, _c, _f, inter = struct.unpack('>IIBBBBB', d[i + 8:i + 21])
        elif t == b'PLTE':
            plte = d[i + 8:i + 8 + n]
        elif t == b'IDAT':
            idat += d[i + 8:i + 8 + n]
        i += 12 + n
    if ctype != 3 or inter or depth not in (1, 2, 4, 8):
        sys.exit(f'{path}: an indexed (palette) PNG, not interlaced, expected')
    w_drawn, w = w, w - trim
    if len(plte) // 3 > 8 or w > W or h > H:
        sys.exit(f'{path}: {w} x {h}, {len(plte) // 3} colours; at most {W} x {H}, 8 colours expected')
    pal = [tuple(plte[3 * c + k] >> 4 for k in range(3)) for c in range(len(plte) // 3)]
    pal += [(0, 0, 0)] * (8 - len(pal))
    raw, stride = zlib.decompress(idat), (w_drawn * depth + 7) // 8
    rows, prev, j = [], bytearray(stride), 0
    for _y in range(h):                               # unfiltered (filter bytes per row; 1 byte a pixel or less)
        f, line = raw[j], bytearray(raw[j + 1:j + 1 + stride])
        j += 1 + stride
        for x in range(stride):
            a = line[x - 1] if x else 0
            b, c = prev[x], prev[x - 1] if x else 0
            if f == 1:
                line[x] = (line[x] + a) & 255
            elif f == 2:
                line[x] = (line[x] + b) & 255
            elif f == 3:
                line[x] = (line[x] + (a + b) // 2) & 255
            elif f == 4:
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(line)
        prev = line
    pad = (W - w) // 2
    lab = []
    for line in rows:
        row = [0] * W
        for x in range(w):
            bit = x * depth
            row[pad + x] = (line[bit // 8] >> (8 - depth - bit % 8)) & ((1 << depth) - 1)
        lab.append(row)
    return pal, lab


ROW_COLOURS = {}                        # logo row: colour 1 from that line on (--tiertex: his gradient)
TIERTEX_ROWS = {1: 0x0EF, 2: 0x0FF, 3: 0x2FF, 4: 0x4FF, 5: 0x6FF, 6: 0x8FF, 7: 0xAFF, 8: 0xCFF, 10: 0xEFF}
                                        # (his list, lines $4D-$56; the logo's first line, $4C: $0AF)


def tiertex(args):
    global PAL, BODY, H, SCREEN_Y, TEXT_Y, ROW_COLOURS
    d = open(args[0], 'rb').read()
    if len(d) != W // 8 * 12:
        sys.exit(f'{args[0]}: {len(d)} bytes, not Tiertex\'s logo (128 x 12, one bitplane)')
    lab = [[d[W // 8 * y + x // 8] >> (7 - x % 8) & 1 for x in range(W)] for y in range(12)]
    PAL, BODY, H = [(0, 0, 0), (0, 10, 15)], -1, 12
    SCREEN_Y, TEXT_Y = 32, 53 - 7       # (boot.s: the text's baseline is the strip's row 7)
    ROW_COLOURS = TIERTEX_ROWS
    write(lab, args[1], args)


def main():
    global PAL, BODY, H, SCREEN_Y
    args = sys.argv[1:]
    if '--tiertex' in args:
        args.remove('--tiertex')
        return tiertex(args)
    grade_n, trim = None, 0
    if '--trim-right' in args:
        k = args.index('--trim-right')
        trim = int(args[k + 1])
        del args[k:k + 2]
    if '--grade' in args:
        k = args.index('--grade')
        grade_n = int(args[k + 1])
        del args[k:k + 2]
    art, out = args[0], args[1]
    if art.lower().endswith('.png'):
        PAL, lab = png(art, trim)
        SCREEN_Y += (H - len(lab)) // 2               # (centred in the logo's rows)
        H = len(lab)
        BODY = -1 if grade_n is None else grade_n
        return write(lab, out, args)
    if art.lower().endswith(('.iff', '.ilbm', '.lbm')):
        PAL, lab = ilbm(art)
        BODY = -1 if grade_n is None else grade_n
        return write(lab, out, args)
    img = scale(load(art), W, H)
    first = [[kind(p) for p in r] for r in img]
    for y, r in enumerate(first):                     # letters: against the row's average green
        greens = [img[y][x][1] for x, k in enumerate(r) if k == 'letter']
        mean = sum(greens) / len(greens) if greens else 0
        for x, k in enumerate(r):
            if k == 'letter':
                g = img[y][x][1]
                r[x] = 7 if g > mean + 28 else 5 if g < mean - 32 else BODY
    lab = [r[:] for r in first]
    for y in range(H):
        for x in range(W):
            if lab[y][x] in ('dark', 'edge'):
                near = any(0 <= y + dy < H and 0 <= x + dx < W and isinstance(first[y + dy][x + dx], int)
                           for dy in (-1, 0, 1) for dx in (-1, 0, 1))
                lab[y][x] = 1 if near or lab[y][x] == 'edge' else 0
    for _ in range(2):
        new = [r[:] for r in lab]
        for y in range(1, H - 1):
            for x in range(1, W - 1):
                n = [lab[y - 1][x], lab[y + 1][x], lab[y][x - 1], lab[y][x + 1]]
                if lab[y][x] not in n:
                    new[y][x] = max(set(n), key=n.count)
        lab = new
    write(lab, out, args)


def write(lab, out, args):
    rgb = lambda c: c[0] << 8 | c[1] << 4 | c[2]
    grade = lambda y: tuple(round(TOP[i] + (BOT[i] - TOP[i]) * y / (H - 1)) for i in range(3))
    line = lambda row: (row + 0x2C) << 8 | 1
    cop = [0xE0, 0, 0xE2, 0, 0xE4, 0, 0xE6, 0, 0xE8, 0, 0xEA, 0,     # BPL1-3PT (filled in)
           0x8E, 0x2C81, 0x90, 0xF4C1, 0x92, DDF, 0x94, DDF + 8 * (W // 16 - 1),
           0x100, 0x0200, 0x102, 0, 0x104, 0, 0x108, 0, 0x10A, 0]   # no bitplanes above the logo
    for i, c in enumerate(PAL):
        cop += [0x180 + 2 * i, rgb(grade(0) if i == BODY else c)]
    cop += [line(SCREEN_Y), 0xFFFE, 0x100, 0x3200]
    for y in range(BAND, H, BAND) if BODY >= 0 else ():
        cop += [line(SCREEN_Y + y), 0xFFFE, 0x180 + 2 * BODY, rgb(grade(y))]
    for y, c in sorted(ROW_COLOURS.items()):
        cop += [line(SCREEN_Y + y), 0xFFFE, 0x182, c]
    cop += [line(SCREEN_Y + H), 0xFFFE, 0x100, 0x0200]
    text_pt = 2 * len(cop) + 12                          # the text strip: the screen's whole width (user:
    cop += [line(TEXT_Y), 0xFFFE, 0x92, 0x38, 0x94, 0xD0,  # the ROM font is wider than 8 px on KS 1.2)
            0xE0, 0, 0xE2, 0, 0x100, 0x1200, 0x182, 0xFFF,
            line(TEXT_Y + TEXT_ROWS), 0xFFFE, 0x100, 0x0200, 0xFFFF, 0xFFFE]
    data = struct.pack(f'>{len(cop)}H', *cop)
    coplen = len(data)
    for plane in range(3):
        for y in range(H):
            data += bytes(sum(((lab[y][x + i] >> plane) & 1) << (7 - i) for i in range(8)) for x in range(0, W, 8))
    if len(data) > LIMIT:
        sys.exit(f'logo: {len(data)} bytes, more than track 0 holds after the bootblock ({LIMIT})')
    if TEXT_Y < SCREEN_Y + H:
        sys.exit('logo: the text strip overlaps the logo')
    open(out, 'wb').write(data)
    open(args[2], 'w').write('; logo_box.i - generated by boot/logo.py: do not edit.\n'
                                 f'LOGO_COPLEN\tequ\t{coplen}\t\t; the copper list, then the planes\n'
                                 f'LOGO_PLANE\tequ\t{W // 8 * H}\t\t; bytes a plane\n'
                                 f'LOGO_TEXTPT\tequ\t{text_pt}\t\t; the text strip\'s BPL1PT move\n'
                                 f'LOGO_W\tequ\t{W}\nLOGO_TEXT_ROWS\tequ\t{TEXT_ROWS}\n')
    if len(args) > 3:
        z, rows = 3, []
        for y in range(H):
            line = []
            for x in range(W):
                c = grade(y) if lab[y][x] == BODY else PAL[lab[y][x]]
                line += [c[0] * 17, c[1] * 17, c[2] * 17] * z
            rows += [line] * z
        raw = b''.join(b'\0' + bytes(r) for r in rows)
        ch = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
        open(args[3], 'wb').write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', W * z, H * z, 8, 2, 0, 0, 0))
                                      + ch(b'IDAT', zlib.compress(raw)) + ch(b'IEND', b''))
    print(f'logo: {W} x {H}, {len(PAL)} colours{" (one graded)" if BODY >= 0 or ROW_COLOURS else ""}, {len(data)} bytes '
          f'({coplen} the copper list)')


if __name__ == '__main__':
    main()
