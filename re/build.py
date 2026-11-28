#!/usr/bin/env python3
"""Build bootable HKM floppy images: the Amiga's (ADF) and the Atari ST's (the remaster's conversion).

usage: build.py [--profile fixed|plus|enhanced|remaster|all] [--platform all|amiga|st] [--check-original]
                [--start-enemy N] [--original-merkeva] [--define SYMBOL ...] [--out FILE]

Profiles (each includes the previous one):
  fixed     the original game, fixed: loader, timing, data and compatibility fixes
  plus      + quality of life (QOL): pause, Esc to title, keyboard control, debug mode
  enhanced  + content (CONTENT): story, gameplay, START/OPTIONS menu, attract loop (disclaimer,
            bios); data patches in CONTENT_SHEETS (the comma raised for the 7-row text routine)
  remaster  + graphics and sound (AV): new presentation, on a stock A500
"all" (the default) writes build/hkm_fixed.adf, hkm_plus.adf, hkm_enhanced.adf and hkm_remaster.adf, and (with
--platform all, the default, or st) the Atari ST's build/hkm_remaster.st (main: st_image). --platform amiga: the
ADFs alone; --platform st: the ST's alone. A test build (--define, --start-enemy, --out ...) is the Amiga's.

Layout (same mapping as Tiertex's disk, so the game's load tables are unchanged):
  $0000            bootblock (boot/boot.s)
  $1800            game image (src/hkm.s, loaded to $800)
  N * $1800        Degas sheet for Tiertex track N (assets/sheets/NNN_*.pi1)
Fixed assets in assets/fixed/ replace the extracted ones (e.g. the complete Merkeva
sheet) unless --original-merkeva is given. --start-enemy N (0 = Igor ... 9 = Merkeva)
makes a test build that starts every game at that enemy and level.
"""
import argparse
import glob
import itertools
import os
import re
import shutil
import struct
import subprocess
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
VASM = os.path.join(ROOT, '..', 'tools', 'bin', 'vasmm68k_mot')
ADF_SIZE = 901120
ST_DISK_SIZE = 80 * 2 * 9 * 512                        # the Atari ST's (--define ST): 720 KB, 9 sectors a side, 80 tracks
                                                       # (user 2026-11-19: any ST copier or PC drive writes it; the packed
                                                       # files from ST_PACK_OFS, the kernel packed in the image: build_st.py)
ST_PACK_OFS = 0xa00                                    # (the ST's: after its boot sector and loader, sectors 1-4)
GAME_OFS = 0x1800
PROFILES = {
    'fixed': [],
    'plus': ['QOL'],
    'enhanced': ['QOL', 'CONTENT'],
    'remaster': ['QOL', 'CONTENT', 'AV', 'ANIM'],   # (ANIM: the stages' animation, src/stage_anim.i; a test
}                                                  # build, --define ANIM, till the user 2026-11-16: "Make it all part of the remaster")


def raise_comma(pi1):
    """The game's text routine (L_001696: scores and disclaimer pages) draws glyph rows 0-6
    only, which cuts the comma's tail (row 7) and leaves a dot. Move the comma's 8x8 cell up a
    row, in both copies of the font: cells at x = (c & 31) * 8 from row 0 (c < $40), and the
    same 8 pixels further right from row 150 (used when a character falls in the other byte of
    a screen word). In Degas PI1 a byte-aligned cell row is one byte of each plane's word."""
    d = bytearray(pi1)
    x = (ord(',') & 31) * 8
    for cx, cy in ((x, 0), (x + 8, 150)):
        for plane in range(4):
            rows = [34 + (cy + y) * 160 + (cx // 16) * 8 + plane * 2 + (cx % 16) // 8 for y in range(8)]
            for y in range(7):
                d[rows[y]] = d[rows[y + 1]]
            d[rows[7]] = 0
    return bytes(d)


def maria_hair(pi1):
    """Maria's portrait (HUD sheet, interior x 69-88, y 55-74) had blond hair like Helga's; her
    sprite's is brown (user). Within the portrait: cream (7) -> 532 (8), the hair's white highlights
    (15, not her eye at 77,65) -> 643 (9), and right of column 79 (hair, not cheek) 643 -> 421 (11)."""
    d = bytearray(pi1)

    def get(x, y):
        o = 34 + y * 160 + (x // 16) * 8
        return sum(((struct.unpack('>H', d[o + 2 * p:o + 2 * p + 2])[0] >> (15 - x % 16)) & 1) << p for p in range(4))

    def put(x, y, v):
        o = 34 + y * 160 + (x // 16) * 8
        for p in range(4):
            w = struct.unpack('>H', d[o + 2 * p:o + 2 * p + 2])[0] & ~(1 << (15 - x % 16))
            d[o + 2 * p:o + 2 * p + 2] = struct.pack('>H', w | ((v >> p) & 1) << (15 - x % 16))
    for y in range(55, 75):
        for x in range(69, 89):
            c = get(x, y)
            if c == 7:
                put(x, y, 8)
            elif c == 15 and (x, y) != (77, 65):
                put(x, y, 9)
            elif c == 9 and x > 79:
                put(x, y, 11)
    return bytes(d)


QOL_SHEETS = {'030_hud_portraits_font.pi1': maria_hair}         # plus and up
CONTENT_SHEETS = {'030_hud_portraits_font.pi1': raise_comma}   # enhanced and up (the original never shows a comma)


def kiss_lips(pi1):
    """The remaster: Maria's blown kiss (src/maria.i), a pair of lips on the fx sheet at x 240-255, rows 179-187
    (the unused ruled corner; src/memory.i fx_pack: frames_fx 11), in the fights' palette: 1 black,
    12 red, 5 dark red, 10 pink. 10 x 6 in the 16 x 9 (user 2026-11-03: the 14 x 9 ones looked injected),
    where the larger ones' middle was."""
    rows = ['................',
            '................',
            '...KK..KK.......',
            '..KRPKKPRK......',
            '.KRRRRRRRRK.....',
            '.KDDKKKKDDK.....',
            '..KRRPRRRK......',
            '...KKKKKK.......',
            '................']
    col = {'.': 0, 'K': 1, 'R': 12, 'D': 5, 'P': 10}
    d = bytearray(pi1)
    for y, r in enumerate(rows):
        o = 34 + (179 + y) * 160 + (240 // 16) * 8
        for p in range(4):
            d[o + 2 * p:o + 2 * p + 2] = struct.pack('>H', sum(((col[c] >> p) & 1) << (15 - x) for x, c in enumerate(r)))
    return bytes(d)


def title_pi1(pi1):
    """The remaster: the 32-colour title's last 200 rows, planes 1-4 (content/title_data.py; user 2026-11-11)."""
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    import title_data
    return title_data.pi1(os.path.join(TITLE_DIR, 'title_amiga.png'), os.path.join(TITLE_DIR, 'title_amiga_sticker.png'))


ST_TITLE = {}


def st_title():
    """The Atari ST's title (--define ST; atari/title_st.py game_data: title_st.png (atari/title200.py: the user's title_amiga.png in 200 rows) cut to two ST
    palettes): its dict, and 'blob' (the title file's data, src/st_title.i: the two palettes, the top rows, the
    sticker's band) and 'inc' (their sizes)."""
    if not ST_TITLE:
        sys.path.insert(0, os.path.join(ROOT, 'content'))
        sys.path.insert(0, os.path.join(ROOT, 'atari'))
        import title_data
        import title_st
        h, top, tp, sp, pal = title_data.load(os.path.join(TITLE_DIR, 'title_st.png'),   # (the ST's own, 200 rows:
                                              os.path.join(TITLE_DIR, 'title_st_sticker.png'))   # atari/title200.py)
        d = title_st.game_data(sp, title_st.TOP_ST)
        sy, sh, band = d['band']
        d['blob'] = struct.pack('>32H', *d['pal_a'], *d['pal_b']) + d['top'] + band
        d['inc'] = '\n'.join(['; title_st.i - generated by build.py (atari/title_st.py): do not edit.',
                              f'TI_CUT\t\tequ\t{title_st.SPLIT_ST}\t\t; the row the two palettes change at',
                              f'TI_K\t\tequ\t{d["k"]}\t\t; the lower palette\'s colour 15 in the menu\'s band',
                              f'TI_STOP\t\tequ\t{title_st.TOP_ST}\t\t; the screen\'s rows from the title\'s file',
                              f'TI_BTOP\t\tequ\t{title_st.SPLIT_ST - title_st.TOP_ST}\t\t; the band\'s first row (the picture\'s)',
                              f'TI_BENDP\tequ\t{title_st.BAND_ST[1] - title_st.TOP_ST}\t\t; its end (the picture\'s)',
                              f'TI_SSY\t\tequ\t{sy}\t\t; the sticker\'s band: its first row, its rows',
                              f'TI_SSH\t\tequ\t{sh}', ''])
        ST_TITLE.update(d)
    return ST_TITLE


def pages_logo(pi1):
    """The remaster: the attract pages' logo (user 2026-11-11; content/pages_logo.py, the user's to edit): the
    fx sheet's rows 0-109 and its palette (the pages' alone: the fights draw its frames in the stage's) from
    assets/kit/title/pages_logo.png, indexed with that palette (its Amiga colours: the ST's 3 bits, x 2 x 17)."""
    from PIL import Image
    im = Image.open(os.path.join(TITLE_DIR, 'pages_logo.png'))
    if im.mode != 'P' or im.size != (320, 110):
        sys.exit('pages_logo.png: indexed, 320 x 110 expected')
    pal, px = im.getpalette(), im.tobytes()
    if max(px) > 15:
        sys.exit('pages_logo.png: colours 0-15 only (the fx sheet\'s)')
    d = bytearray(pi1)
    st = [round(pal[3 * i] / 34) << 8 | round(pal[3 * i + 1] / 34) << 4 | round(pal[3 * i + 2] / 34) for i in range(16)]
    d[2:34] = struct.pack('>16H', *st)
    for y in range(110):
        for wd in range(20):
            for p in range(4):
                v = 0
                for x in range(16):
                    v = v << 1 | (px[y * 320 + wd * 16 + x] >> p & 1)
                d[34 + y * 160 + wd * 8 + 2 * p:36 + y * 160 + wd * 8 + 2 * p] = struct.pack('>H', v)
    return bytes(d)


PORTRAIT_DIR = os.path.join(ROOT, 'assets', 'kit', 'portraits')


def hud_portraits(pi1):
    """The remaster: the HUD's portraits redone (user 2026-11-14: drawn from Tiertex's and the remaster's
    sprites, "like the pre-fight portraits of Street Fighter 1 and 2"; the 25 x 24 ones): each box's portrait
    panel (27 x 26: columns 3-29 of Kwon's box, 66-92 of the others'; its rows 5-30) filled with the panel's
    colour, then assets/kit/portraits/NAME.png (content/portraits.py pick; the user's to touch up) a pixel in
    from its edge: 25 x 24, the sheet's 16 colours (each pixel's nearest), all facing right (the select
    screen's; a fight's right side mirrors its own: src/hud.i box_flip). No frame: Tiertex's 19 x 19 had one."""
    from PIL import Image
    d = bytearray(pi1)
    pal = struct.unpack('>16H', d[2:34])
    rgb = [((v >> 8 & 7) * 36, (v >> 4 & 7) * 36, (v & 7) * 36) for v in pal]

    def get(x, y):
        o = 34 + y * 160 + (x // 16) * 8
        return sum(((struct.unpack('>H', d[o + 2 * p:o + 2 * p + 2])[0] >> (15 - x % 16)) & 1) << p for p in range(4))

    def put(x, y, v):
        o = 34 + y * 160 + (x // 16) * 8
        for p in range(4):
            w = struct.unpack('>H', d[o + 2 * p:o + 2 * p + 2])[0] & ~(1 << (15 - x % 16))
            d[o + 2 * p:o + 2 * p + 2] = struct.pack('>H', w | ((v >> p) & 1) << (15 - x % 16))
    for c, name in enumerate(PL_CHARS):
        path = os.path.join(PORTRAIT_DIR, name + '.png')
        if not os.path.exists(path):
            continue
        im = Image.open(path).convert('RGB')
        if im.size != (25, 24):
            sys.exit(f'{path}: 25 x 24 expected')
        x0, y0 = 96 * (c % 3) + (3 if c == 0 else 66), 16 + 32 * (c // 3) + 5
        back = get(x0, y0)
        for y in range(26):
            for x in range(27):
                put(x0 + x, y0 + y, back)
        for y in range(24):
            for x in range(25):
                r, g, b = im.getpixel((x, y))
                put(x0 + 1 + x, y0 + 1 + y, min(range(16), key=lambda k: (r - rgb[k][0]) ** 2 + (g - rgb[k][1]) ** 2
                                               + (b - rgb[k][2]) ** 2))
    return bytes(d)


def match_over(pi1):
    """The remaster: MATCH OVER in GAME OVER's place, frame 7 (content/match_over.py; user 2026-11-26)."""
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    import match_over as mo
    return mo.match_over(pi1)


AV_SHEETS = {'036_logo_knockdown_fx.pi1': lambda pi1: pages_logo(match_over(kiss_lips(pi1))),   # the remaster
             '024_title.pi1': title_pi1, '030_hud_portraits_font.pi1': hud_portraits}


def lint(srcdir):
    """vasm takes anything after an instruction's operands as a comment, ';' or not: a line joined by
    mistake ("st page_packed<TAB>lea -32(a3),a0") assembles without its second instruction. Refuse
    source lines with text after the operands that is not a ';' comment."""
    bad = []
    for p in sorted(glob.glob(os.path.join(srcdir, '*.i'))) + [os.path.join(srcdir, 'hkm.s')]:
        for n, line in enumerate(open(p, encoding='latin-1'), 1):
            code = line.split(';', 1)[0].rstrip()
            if '"' in code or "'" in code:            # strings may hold anything
                continue
            fields = []
            for f in (f for f in code.split('\t') if f.strip()):
                if fields and fields[-1].endswith(','):   # an operand list goes on after a comma
                    fields[-1] += f
                else:
                    fields.append(f)
            if line[:1] not in ' \t':                 # a label first
                fields = fields[1:]
            if len(fields) > 2:
                bad.append(f'{os.path.relpath(p, ROOT)}:{n}: {line.strip()}')
    if bad:
        sys.exit('text after the operands (missing ";" or a joined line):\n  ' + '\n  '.join(bad))


TEXT_FILES = ['menu.i', 'menu_str.i', 'cont.i', 'demo_res.i', 'select.i', 'versus.i', 'talk.i']   # their strings:
# drawn with bio_font (menu_str.i: the remaster's menu strings in Tiertex's pockets; cont.i: CONTINUES; critic)


def text_check(srcdir):
    """Strings in the menus and screens drawn with bio_font (the HUD sheet's small font; content/bios.py):
    refuse a character it has no glyph for (user: no '(' or ')' in it)."""
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    import bios
    _font, usable = bios.load_font(open(os.path.join(ROOT, 'assets', 'sheets', '030_hud_portraits_font.pi1'), 'rb').read())
    bad = []
    for f in TEXT_FILES:
        for n, line in enumerate(open(os.path.join(srcdir, f), encoding='latin-1'), 1):
            code = line.split(';', 1)[0] if "'" not in line.split(';', 1)[0] else line
            for m in re.finditer(r"dc\.b\s+'([^']*)'", code):
                missing = sorted(set(c for c in m.group(1) if c not in usable))
                if missing:
                    bad.append(f'src/{f}:{n}: {" ".join(missing)} in \'{m.group(1)}\'')
    if bad:
        sys.exit('characters the menu font has not got:\n  ' + '\n  '.join(bad))


def vasm(src, out, defines=(), listing=None):
    cmd = [VASM, '-Fbin', '-m68000', '-no-opt', '-quiet', '-maxerrors=500', '-o', out] + (['-L', listing] if listing else [])
    cmd += [f'-D{d}' for d in defines] + [os.path.basename(src)]
    r = subprocess.run(cmd, cwd=os.path.dirname(src), capture_output=True, text=True)
    if r.returncode:
        sys.exit(f'vasm failed on {src}:\n{r.stdout}{r.stderr}')
    return open(out, 'rb').read()


def boot_checksum(bb):
    s = 0
    for (v,) in struct.iter_unpack('>I', bb):
        s += v
        if s > 0xFFFFFFFF:
            s = (s + 1) & 0xFFFFFFFF
    return ~s & 0xFFFFFFFF


REPLAY_TRACK = 140                                     # free disk area at the end (test builds)
ENDINGS_TRACK = 144                                    # the gauntlet endings (as content/quotes.py)
BIO_TRACK = 145                                        # the bio pages' records (content/bios.py)
OVL_F_TRACK, OVL_T_TRACK = 146, 147                    # the remaster's overlay (src/ovl.i): the fight's code, the texts
OVL_END = 0x17234                                      # its area: the resident code's end (samples.i OVL_AREA)
                                                       # to the samples' block's end
ORG = 0x800                                            # the game image's first address (hkm.s org)
OVL_F_FILES = ('ai.i', 'blocks.i', 'damage.i', 'moves.i', 'gameplay.i')   # whole: src/ovl_fight.i
OVL_T_FILES = ('content_data.i', 'disclaimer.i', 'defeats_av.i', 'quotes_av.i')   # (credits.i: resident, in song 1's
                                                                            # place, hkm.s: 2026-11-14)
OVL_F_PARTS = ('engine.i', 'guard.i', 'jumps.i')    # their OVL_PART parts (the rest resident)
SPEC_FIGHTERS = (('helga.i', 4), ('shepski.i', 2), ('maria.i', 3), ('brutus.i', 6), ('igor.i', 1), ('franz.i', 8), ('sagan.i', 9), ('hans.i', 7), ('merkeva.i', 10), ('miguel.i', 5), ('kwon.i', 0))     # the fighters' own code (src/spec.i): file, character
SPEC_TRACK = 150                                       # their packed files: SPEC_TRACK + character (either side's)
SPEC_SIZE = 0x950                                      # a slot (two at the overlay's area's end)
OVL_T_PARTS = ('menu.i', 'talk.i', 'select.i', 'scores.i', 'frames.i', 'memory.i', 'pack.i', 'content.i', 'preload.i', 'pfload.i',
               'title_res.i')
KOREA_TRACK = 138                                      # Kwon's stage, remaster (as slots.i)
WIDE_STAGES = [(142, 'stage_moscow', 'moscow_wide.png', True, 'Moscow'),      # the wide stages (src/wide.i
               (136, 'stage_amsterdam', 'amsterdam_wide.png', True, 'Amsterdam'),   # wide_tab): key track,
               (137, 'stage_barcelona', 'barcelona_wide.png', False, 'Barcelona'),  # folder, picture, a sky
               (143, 'stage_germany', 'germany_wide.png', True, 'Germany'),         # (its sky.txt, clouds)
               (148, 'stage_beirut', 'beirut_wide.png', True, 'Beirut'),
               (139, 'stage_korea', 'korea_sky_wide.png', True, 'Korea')]           # (Korea's: wide.i WIDE_TRACK)
STARTER_TRACK = 149                                    # the round's starter: FIGHT! and its call (src/starter.i)
ANIM_ROOM = 0x6000                                     # a stage's animation's room in the extra RAM (src/stage_anim.i)
ANIM_KEYS = []                                         # (disk_files: each stage with one, its key)
CUE_KEY, CUE_ROOM = 142 * 0x1800 + 0x200, 0x1a00       # the hit cues' sizes (src/cue_size.i CUE_KEY, CUE_ROOM)
DEMO_TRACK = 172                                       # the attract's demo fights (src/demo.i, at samples.i snd_pool)
TITLE_TRACK = 176                                      # the 32-colour title's file (src/title.i, title_res.i TI_AT)
ES_AT, ES_ROOM = 0x26000, 0x2000                       # the end screens' file (src/endscr.i, talk.i ending_go): its
ES_DISK = 0x1800                                       # (its room on the disk: 12 sectors, the file's own; user
                                                       # 2026-11-17, the disk's layout: ES_ROOM's 16 left 4 unused)
ES_OFS = ADF_SIZE - ES_DISK                            # place in memory (slot 2's area), its room, its place on the
                                                       # disk: the last sectors, the pictures' files below it
FIGHT_SONGS = (ADF_SIZE - 0x2A00, ADF_SIZE - 0x1400)   # the fight songs' keys (src/pfload.i mt_pick: song 1's
                                                       # header and tracks, the second song's): packed files
                                                       # since 2026-11-14 (the table's entries 14 bytes: room);
                                                       # raw at these offsets before (never a packed file's key:
                                                       # $D9800 was the bio pages', 145 x $1800: loaded as song
                                                       # 1, a Guru, mkb156; pack_files: no key twice)
MUSIC_TRACK = 177                                      # the songs' samples (samples.i samples .. mu_end: the image's
                                                       # zeros; loaded on the loading screen, title_res.i MU_BUF)
TITLE_DIR = os.path.join(ROOT, 'assets', 'kit', 'title')   # (the user's: title_amiga.png, its sticker, pages_logo.png)
STARTER_MAX = 0x5e000 - 0x5afde                        # (the sound reserve: memory.i SND_BASE .. FX_DIR)
WIDE_SPARE = 6                                         # bytes past a wide file's end (src/wide.i): the copy's spill
                                                       # and its packed bytes' tail (pack_files' area: checked)
WIDE_HDR = 0x70000 - WIDE_SPARE - 4 * 60 * 200 - 34    # a wide file's header (src/wide.i WIDE_HDR)
SKY_MAX = 0x700                                        # a sky block, in front of it (src/sky.i SKY_MAX), past
SKY_AT = WIDE_HDR - SKY_MAX                            # side 1's props (src/props.i PROP_BASE: checked)
PROP_BASE = 0x62310                                    # (src/props.i, hud.i HUD_END)
SKY_FADE_MAX = 704                                     # the fade's sky (src/sky.i sky_fade)
SKY_H0, SKY_H1 = 0x40, 0xdc                            # colour 0: the sky from this colour clock, black from this,
SKY_DIW = (0x2c84, 0xf4bc)                             # and the display's window, the whole frame (a sky's rows
                                                       # only showed a notch: user), where the colour changes fall
                                                       # (the copper's 4-px steps; 1 px into the borders at $3E /
                                                       # $DE, user): 3 px narrower at the left, 5 at the right
                                                       # (measured on the user's screenshot); sky.i sky_end the
                                                       # game's $2C81, $F4C1 again
PROPS_TRACK = 141                                      # the fighters' props: key PROPS_TRACK x $1800 + 256 x character
PROPS = {8: ('franz', [('mat', 4), ('brezn', 4), ('masskrug', 4), ('keg_end', 4), ('splash', 1), ('splash', -1),
                       ('bottle1', 1), ('bottle2', 1)])}   # (the bottle: Tiertex's fx 4, 5, its tumble)
SND_OWN_TRACK = 175                                    # (a character's own: a file each, key x $1800 + 64 x (3 x
                                                       # character + k): one sound the most staged, sfxload.i)
SND_TRACK = 174                                        # each fight's sounds (src/sfxload.i): key SND_TRACK x $1800 +
                                                       # 256 x character, 256 x (16 + groan), steinway's 256 x 20
SW_LEN = 4800                                          # steinway, as kept (src/samples.i): what song 2 plays of it
EXTRA_OFS = 32768                                      # new frames, in the sheet's slot (content/frames.py)
EXTRA_PART2 = 2048                                     # their second part's place past it (frames.py)


def replay_data(trace, ticks=False):
    """The inputs of a trace's first fight (src/trace.i REPLAY): count.w, then per pass Kwon's input,
    his hold count, the enemy's input, the seed and the thrown object's x, y, frame, timer. With
    ticks (a TICKS build, 16.7 updates a second): per tick, as model/ticks.py replay_ticks maps the
    passes (fire on a pass's first tick only; on the others a timer of $FFFF: the seed and the
    thrown object are left alone)."""
    raw = open(trace, 'rb').read()
    recs = [raw[i:i + 208] for i in range(0, len(raw), 208)]
    first = recs[0][18:20]
    recs = [r for r in recs[:next((i for i, r in enumerate(recs) if r[18:20] != first), len(recs))]]
    if not ticks:
        out = struct.pack('>H', len(recs))
        for r in recs:
            out += r[22 + 6:22 + 8] + r[22 + 0xA:22 + 0xC] + r[102 + 6:102 + 8] + r[4:6] + r[198:206]
        return out
    sys.path.insert(0, os.path.join(ROOT, 'model'))
    import ticks as T
    plan = T.replay_ticks(recs)[:(ADF_SIZE - REPLAY_TRACK * 0x1800 - 2) // 16]   # (what fits on the disk)
    out = struct.pack('>H', len(plan))
    for n, first in plan:
        r = recs[n]
        k_in, e_in = struct.unpack('>H', r[28:30])[0], struct.unpack('>H', r[108:110])[0]
        if first:
            out += r[28:30] + r[32:34] + r[108:110] + r[4:6] + r[198:206]
        else:
            out += struct.pack('>HHHH', k_in & 0xF, struct.unpack('>H', r[32:34])[0], e_in & 0xF, 0) \
                + struct.pack('>HHHH', 0, 0, 0, 0xFFFF)
    return out


PLAIN_LOGO = False                                     # (main: --plain-logo, or no box logo in the tree)


def end_screens(tag, st=False):
    """The remaster's end screens (user 2026-11-14): src/endscr.i's file at ES_OFS (assembled at ES_AT against
    the menus' assembly's symbols, all but its own; with its pictures' places, build/endscr_dir.i, and its
    texts, build/endscr_text.i: content/endscr.py), and below it each picture's file (assets/endings: its
    colours, its pixels deflated), from a sector's start, not at a packed file's old offset (src/dz.i dz_in
    would take it for that file). Raw files: their packing is their own."""
    bdir = os.path.join(ROOT, 'build')
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    import endscr
    if st:                                             # (the Atari ST's: 16 of its colours each, endscr.i's ST
        pics = endscr.pictures_st(os.path.join(ROOT, 'assets', 'endings'), os.path.join(bdir, 'st', 'endings'))
    else:                                              # part; previews in build/st/endings)
        pics = endscr.pictures(os.path.join(ROOT, 'assets', 'endings'))
    out, at, rows = [], ES_OFS, []
    if ES_OFS in PACK_RAW:
        sys.exit('the end screens: ES_OFS is a packed file\'s old offset')
    for name, data in pics:                            # (each right under the one before, to the byte, at an even
        at = (at - len(data)) & ~1                     # place: user 2026-11-17, the disk's layout; till then each
        while at & ~511 in PACK_RAW:                   # from a sector's start, 3,315 bytes lost. endscr.i reads it
            at = (at & ~511) - 2                       # from its sector's start: that, not a packed file's key)
        rows.append(f'\tdc.l\t${at:x}\t\t; {name}\n\tdc.w\t{len(data)}')
        out.append((at, data, f'end screen: {name}'))
    open(os.path.join(bdir, 'endscr_dir.i'), 'w').write(
        '; generated by build.py (end_screens): each end screen\'s picture: its place on the disk, its length. '
        'Do not edit.\nes_dir:\n' + '\n'.join(rows) + '\n')
    text, _items = endscr.texts(os.path.join(ROOT, 'content', 'endings.txt'), os.path.join(ROOT, 'content', 'defeats.txt'))
    open(os.path.join(bdir, 'endscr_text.i'), 'w').write(text)
    table = {}
    for line in open(os.path.join(bdir, f'game_{tag}.lst'), errors='replace'):
        m = re.match(r'^(\w+)\s+([AE]):([0-9A-F]+)\s*$', line)
        if m:
            table[m.group(1)] = int(m.group(3), 16)
    own = set(placeholder_syms(('endscr.i',) + (('st_abi.i',) if st else ()), (), 0)) | {'ES_AT', 'ES_ROOM', 'ES_OFS',
                                                                                     'ES_DISK'}
    open(os.path.join(bdir, 'endscr_syms.i'), 'w').write(
        '; generated by build.py: the menus\' assembly\'s symbols for src/endscr.i. Do not edit.\n'
        + ''.join(f'{n}\tequ\t${v:x}\n' for n, v in sorted(table.items())
                  if n not in own and not re.match(r'(es_|ES_|G_)', n)))
    wrap = os.path.join(bdir, 'endscr_wrap.s')
    open(wrap, 'w').write(f'ES_AT\tequ\t${ES_AT:x}\n\tinclude\t"endscr_syms.i"\n'
                          + ('\tinclude\t"../src/st_abi.i"\n' if st else '') + '\tinclude\t"../src/endscr.i"\n'
                          '\tinclude\t"endscr_dir.i"\n\tinclude\t"endscr_text.i"\n')
    code = vasm(wrap, os.path.join(bdir, f'endscr_{tag}.bin'), ('ST',) if st else (), os.path.join(bdir, f'endscr_{tag}.lst'))
    if len(code) > ES_DISK:
        sys.exit(f'the end screens\' file: {len(code)} bytes, ES_DISK {ES_DISK}')
    code += bytes(ES_DISK - len(code))                 # (its sectors whole: the game reads ES_DISK bytes)
    es_lst = os.path.join(bdir, f'endscr_{tag}.lst')
    room = symbol(es_lst, 'ES_CHUNKY') - symbol(es_lst, 'ES_PACK')   # (a picture's file as loaded: its pixels are
    for name, data in pics:                                          # unpacked right after it)
        if len(data) > room:
            sys.exit(f'the end screens: {name}\'s picture is {len(data)} bytes packed, {room} at most (endscr.i ES_PACK)')
    for note in endscr.NOTES:
        print('end screens: ' + note)
    print(f'end screens ({tag}): the file {len(code.rstrip(bytes(1)))} bytes of {ES_DISK} at ${ES_OFS:x}; {len(pics)} pictures '
          f'{sum(len(d) for _n, d in pics)} bytes from ${at:x} (the largest {max(len(d) for _n, d in pics)} of {room} a '
          f'picture)')
    return [(ES_OFS, code, 'the end screens')] + out


def build_adf(profile, out, start_enemy=None, original_merkeva=False, verbose=False, extra=(), replay=None):
    bdir = os.path.join(ROOT, 'build')
    defs = list(PROFILES[profile]) + list(extra)
    rdata = replay_data(replay, 'TICKS' in defs and 'TIMING_DEFAULT=0' not in defs) if replay else None
    if rdata:
        defs += ['REPLAY', f'REPLAY_TRACK={REPLAY_TRACK}', f'REPLAY_LEN={(len(rdata) + 511) & ~511}']
    if start_enemy is not None:
        defs.append(f'START_ENEMY={start_enemy}')
    tag = profile + ('' if start_enemy is None else f'_start{start_enemy}') + ''.join('_' + d.lower() for d in extra) \
        + ('_replay' if rdata else '')
    if 'CONTENT' in defs:                              # the bio pages' records, on the disk
        bios = 'bios_av.bin' if 'AV' in defs else 'bios.bin'   # (the remaster's: its frames, content/bios.py)
        defs = defs + [f'BIO_LEN={os.path.getsize(os.path.join(bdir, bios))}', f'BIO_TRACK={BIO_TRACK}']
    if 'AV' in defs:                                   # the round's starter's file (src/starter.i st_entry)
        sounds = starter_sounds()
        defs = defs + [f'STARTER_LEN={len(starter_file("ST" in defs))}',
                       f'SX_AT={len(starter_file()) - sum(len(v) for _, v in sounds)}'] + [f'{d}={len(v)}' for d, v in sounds] \
            + [f'SND_TRACK={SND_TRACK}', f'SND_OWN_TRACK={SND_OWN_TRACK}', f'SW_LEN={SW_LEN}'] \
            + [f'MT_DISK1={FIGHT_SONGS[0]}', f'MT_DISK2={FIGHT_SONGS[1]}'] \
            + [f'MS_{n}={k}' for n, k in enumerate(SMP_KEYS)] \
            + [f'ES_AT={ES_AT}', f'ES_ROOM={ES_ROOM}', f'ES_OFS={ES_OFS}', f'ES_DISK={ES_DISK}']
    files = disk_files(defs, original_merkeva, rdata)
    if 'AV' in defs:                                   # the remaster: packed (docs/memory_plan.md M3), the overlay
        game, files = build_overlay(defs, tag, files + fight_songs('ST' in defs))
    else:
        game = vasm(os.path.join(ROOT, 'src', 'hkm.s'), os.path.join(bdir, f'game_{tag}.bin'), defs)
    image, game_at = game, GAME_OFS
    if 'AV' in defs:                                   # the remaster: the image packed too (boot.s PACKED; user
        sys.path.insert(0, os.path.join(ROOT, 'content'))   # 2026-11-06: disk room), unpacked by the bootblock
        import dz
        image = dz.pack(game)
        if dz.unpack(image, len(game)) != game:
            sys.exit('the game image: packing does not round-trip')
        game_at = (PACK_END + 511) & ~511              # (after the packed files: a sector's start, the
                                                       # bootblock's read)
    logo_file = os.path.join(ROOT, 'boot', 'logo_box.bin') if 'CONTENT' in defs and not PLAIN_LOGO else None
    if PLAIN_LOGO and image is not game:               # the packed image's bootblock (the unpacker in it) has no
        logo_file = os.path.join(bdir, 'logo_tiertex.bin')   # room for Tiertex's logo and its list (1,164 bytes
        r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'boot', 'logo.py'), '--tiertex',   # of 1,024):
                            os.path.join(ROOT, 'boot', 'logo.bin'), logo_file, logo_file[:-4] + '.i'],  # his logo as
                           capture_output=True, text=True)                                             # a logo file,
        if r.returncode:                               # shown as his bootblock showed it (boot.s TXLOGO)
            sys.exit(r.stderr.strip() or r.stdout)
    boot = vasm(os.path.join(ROOT, 'boot', 'boot.s'), os.path.join(bdir, 'boot.bin'),
                [f'GAME_OFS={game_at}', f'GAME_LEN={len(image)}'] + (['PACKED', f'GAME_ULEN={len(game)}'] if image is not game else [])
                + (['XRAM'] if 'QOL' in defs or 'TRACE' in defs else [])
                + (['BOXLOGO'] if logo_file else [])
                + (['TXLOGO'] if logo_file and PLAIN_LOGO else [])
                + (['XCHIP'] if 'AV' in defs and 'TRACE' not in defs and logo_file else []))
                # (the plain logo in the bootblock, the enhanced image's: no room there for XCHIP, which only
                # says the chip RAM above 512 KB on the loading screen)
    assert len(boot) == 1024, len(boot)
    boot = bytearray(boot)
    boot[4:8] = struct.pack('>I', boot_checksum(boot))

    disk = bytearray(ADF_SIZE)
    used = []

    def put(ofs, data, what):
        end = ofs + len(data)
        if end > ADF_SIZE:
            sys.exit(f'{what} does not fit: ends at ${end:x}')
        for s, e, w in used:
            if ofs < e and s < end:
                sys.exit(f'{what} (${ofs:x}-${end:x}) overlaps {w} (${s:x}-${e:x})')
        disk[ofs:end] = data
        used.append((ofs, end, what))

    put(0, boot, 'bootblock')
    if logo_file and 'ST' not in defs:                 # the box's loading logo (boot/logo.py), track 0 (the ST:
                                                       # its loader there, atari/build_st.py);
                                                       # fixed and plus: Tiertex's, in the bootblock (user;
                                                       # every profile with --plain-logo: the source release,
                                                       # the remaster's as a logo file, above)
        put(0x400, open(logo_file, 'rb').read(), 'loading logo')
    put(game_at, image, 'game image' + (' (packed)' if image is not game else ''))
    for ofs, data, what in files:
        put(ofs, data, what)
    if 'AV' in defs:                                   # the end screens (after the image's place is known:
        es = end_screens(tag, 'ST' in defs)            # their files are not the game's to know but for ES_OFS)
        for ofs, data, what in es:
            put(ofs, data, what)
        if 'ST' in defs:                               # (the Atari ST conversion, atari/build_st.py --game: where its
            open(os.path.join(bdir, f'game_{tag}.where'), 'w').write(   # loader finds the packed image, the free
                f'{game_at} {len(image)} {len(game)} {min(o for o, _d, _w in es)}\n')   # piece's end: the kernel)
        print(f'disk room ({tag}): the game\'s image {len(image)} bytes packed, ${game_at:x}-${game_at + len(image):x}; '
              f'free before the end screens\' pictures (${min(o for o, _d, _w in es):x}): '
              f'{min(o for o, _d, _w in es) - game_at - len(image)} bytes, in one piece')
    if os.path.exists(out):                            # (writable again: FS-UAE Launcher copies the
        os.chmod(out, 0o644)                           # image and needs to write its copy; an earlier
    open(out, 'wb').write(disk)                        # build wrote them read-only)
    if 'AV' in defs and not rdata and start_enemy is None:
        disk_check(disk, game, os.path.join(bdir, f'game_{tag}.lst'))
    if verbose:
        for s, e, w in sorted(used):
            print(f'  ${s:06x}-${e:06x}  {w}')
    print(f'{os.path.relpath(out, ROOT)}: {profile}'
          + (f', starts at enemy {start_enemy}' if start_enemy is not None else '')
          + f', {sum(e - s for s, e, w in used)} of {ADF_SIZE} bytes used')
    return game


def ovl_symbols(listing, files):
    """An overlay half's symbols in the listing of its assembly: the labels in the area, and every symbol
    (labels A:, constants E:) defined in those source files (the half's whole modules): {name: (kind, value)}."""
    defined, cur, table, part = set(), None, {}, 'code'
    for line in open(listing, errors='replace'):
        if line.startswith('Symbols by name:'):
            part = 'names'
            continue
        if line.startswith('Symbols by value:'):
            break
        if part == 'names':
            m = re.match(r'^(\w+)\s+([AE]):([0-9A-F]+)\s*$', line)
            if m:
                table[m.group(1)] = (m.group(2), int(m.group(3), 16))
            continue
        m = re.match(r'^Source: "(.+)"', line)
        if m:
            cur = os.path.basename(m.group(1))
            continue
        if cur in files and '\t' in line:
            text = re.sub(r'^\s*\d+: ?', '', line.rstrip('\n').split('\t', 1)[1])
            m = re.match(r'^([A-Za-z_]\w*)(:|\s+equ\b|\s*=)', text)
            if m:
                defined.add(m.group(1))
    area = table['OVL_AREA'][1]
    defined |= {n for n, (k, v) in table.items() if k == 'A' and area <= v < OVL_END and n != 'OVL_AREA'}
    return {n: table[n] for n in defined if n in table}


def symbol(listing, name):
    for line in open(listing, errors='replace'):
        m = re.match(rf'^{name}\s+[AE]:([0-9A-F]+)\s*$', line)
        if m:
            return int(m.group(1), 16)
    sys.exit(f'{name} not in {listing}')


def write_syms(path, syms, what):
    lines = [f'; {os.path.basename(path)} - generated by build.py: {what} (equates). Do not edit.']
    lines += [f'{n}\tequ\t${v:x}' for n, (k, v) in sorted(syms.items())]
    open(path, 'w').write('\n'.join(lines) + '\n')


def read_syms(path):
    out = {}
    for line in open(path):
        m = re.match(r'^(\w+)\tequ\t\$([0-9a-f]+)$', line)
        if m:
            out[m.group(1)] = ('A', int(m.group(2), 16))
    return out


def placeholder_syms(files, parts, value):
    """Before the first assembly: every label and constant those files define, and the labels in the parts'
    OVL_PART blocks, at a stand-in value."""
    out = {}
    for f in files + parts:
        stack = []                                     # per open block: an OVL_PART one?
        for line in open(os.path.join(ROOT, 'src', f), errors='replace'):
            if re.match(r'^\s+if\w*\b', line):
                stack.append(bool(re.match(r'^\s+ifne\s+(OVL_PART|PK_PART)\b', line)))   # (pack.i's PK_PART:
                                                                                       # OVL_PART's in the remaster)
            elif re.match(r'^\s+(endc|endif)\b', line):
                stack.pop()
            on = f in files or any(stack)
            m = re.match(r'^([A-Za-z_]\w*)(:|\s+equ\b)', line)
            if m and on and (f in files or m.group(2) == ':'):
                out[m.group(1)] = ('A' if m.group(2) == ':' else 'E', value if m.group(2) == ':' else 1)
    return out


def build_overlay(defs, tag, files):
    """The remaster: hkm.s twice, the overlay's area (samples.i OVL_AREA-OVL_END) the menus' half (the image:
    src/ovl_text.i) or the fight's (OVL_FIGHT: src/ovl_fight.i), each one's symbols the other's equates
    (build/ovl_*_syms.i) until they settle; the resident bytes must be the same in both, and
    tools_ovlcheck.py must pass (neither phase reaching the other's half, no state in a half). The two halves
    become packed files (OVL_F_TRACK, OVL_T_TRACK) that src/ovl.i loads; each must unpack in place inside the
    area. Returns the image and the disk files."""
    bdir = os.path.join(ROOT, 'build')
    src = os.path.join(ROOT, 'src', 'hkm.s')
    fsyms, tsyms = os.path.join(bdir, 'ovl_f_syms.i'), os.path.join(bdir, 'ovl_t_syms.i')
    for path, whole, parts, what in ((fsyms, OVL_F_FILES, OVL_F_PARTS, 'the fight overlay\'s symbols'),
                                     (tsyms, OVL_T_FILES, OVL_T_PARTS, 'the menus\' half\'s symbols')):
        want = placeholder_syms(whole, parts, OVL_END - 2)  # (the last build's values for a head start: only
        old = read_syms(path) if os.path.exists(path) else {}   # the names the sources still give the half)
        write_syms(path, {n: old.get(n, v) for n, v in want.items()}, what)
    lens, geo = {'F': 0, 'T': 0, 'D': 0, 'TI': 0, 'MU': 0}, {}
    ovl = lambda data=b'': [(OVL_F_TRACK * 0x1800, data or bytes(2), 'the fight overlay'),
                            (OVL_T_TRACK * 0x1800, data or bytes(2), 'the menus\' texts'),
                            (DEMO_TRACK * 0x1800, data or bytes(2), 'the demo fights'),
                            (TITLE_TRACK * 0x1800, data or bytes(2), 'the title'),
                            (MUSIC_TRACK * 0x1800, data or bytes(2), 'the songs\' samples')]
    sys.path.insert(0, os.path.join(ROOT, 'content'))  # the 32-colour title's data (content/title_data.py)
    import title_data
    blob, inc = title_data.data(os.path.join(TITLE_DIR, 'title_amiga.png'), os.path.join(TITLE_DIR, 'title_amiga_sticker.png'))
    open(os.path.join(bdir, 'title_data.bin'), 'wb').write(blob)
    open(os.path.join(bdir, 'title_data.i'), 'w').write(inc)
    ti_src = 'title.i'
    if 'ST' in defs:                                   # (the ST's title: src/st_title.i, atari/title_st.py's data)
        ti_src = 'st_title.i'
        open(os.path.join(bdir, 'title_st.bin'), 'wb').write(st_title()['blob'])
        open(os.path.join(bdir, 'title_st.i'), 'w').write(st_title()['inc'])

    def title_file(t_lst):
        """src/title.i at title_res.i TI_AT, against the menus' assembly's symbols (all but its own)."""
        table = {}
        for line in open(t_lst, errors='replace'):
            m = re.match(r'^(\w+)\s+([AE]):([0-9A-F]+)\s*$', line)
            if m:
                table[m.group(1)] = int(m.group(3), 16)
        own = set(placeholder_syms((ti_src, 'title_res.i') + (('st_abi.i',) if 'ST' in defs else ()), (), 0)) | {'TI_ROWS', 'TI_TOP', 'TI_SY', 'TI_SH', 'TI_STOP', 'TI_BTOP', 'TI_BENDP', 'TI_SSY', 'TI_SSH', 'RES_PART',
                                                                       'OVL_PART', 'TI_CUT', 'TI_K'}
        open(os.path.join(bdir, 'title_syms.i'), 'w').write(
            '; generated by build.py: the menus\' assembly\'s symbols for src/title.i. Do not edit.\n'
            + ''.join(f'{n}\tequ\t${v:x}\n' for n, v in sorted(table.items()) if n not in own))
        wrap = os.path.join(bdir, 'title_wrap.s')
        open(wrap, 'w').write('\tinclude\t"title_syms.i"\n\tinclude\t"title_data.i"\n'
                              + ('\tinclude\t"title_st.i"\n\tinclude\t"../src/st_abi.i"\n' if 'ST' in defs else '')
                              + 'RES_PART\tset\t1\nOVL_PART\tset\t0\n'
                              f'\tinclude\t"../src/title_res.i"\n\tinclude\t"../src/{ti_src}"\n')   # (its places, as written)
        return vasm(wrap, os.path.join(bdir, f'title_{tag}.bin'), ('ST',) if 'ST' in defs else (),   # (title_res.i's
                    os.path.join(bdir, f'title_{tag}.lst'))   # ST places: the START view's lists, 2026-11-18)

    def both():
        extra = [f'OVL_F_LEN={lens["F"]}', f'OVL_T_LEN={lens["T"]}', f'OVL_F_TRACK={OVL_F_TRACK}',
                 f'OVL_T_TRACK={OVL_T_TRACK}', f'OVL_END={OVL_END}', f'SPEC_TRACK={SPEC_TRACK}',
                 f'SPEC_SIZE={SPEC_SIZE}', f'DM_LEN={lens["D"]}', f'DM_TRACK={DEMO_TRACK}',
                 f'TI_LEN={lens["TI"]}', f'TI_TRACK={TITLE_TRACK}', f'MU_LEN={lens["MU"]}', f'MU_TRACK={MUSIC_TRACK}']
        t_lst, f_lst = os.path.join(bdir, f'game_{tag}.lst'), os.path.join(bdir, f'ovl_{tag}.lst')
        for _ in range(4):                             # each one's symbols from the other, until they settle
            f_bin = vasm(src, os.path.join(bdir, f'ovl_{tag}.bin'), defs + extra + ['OVL_FIGHT'], f_lst)
            fs = ovl_symbols(f_lst, OVL_F_FILES)
            t_bin = vasm(src, os.path.join(bdir, f'game_{tag}.bin'), defs + extra, t_lst)
            ts = ovl_symbols(t_lst, OVL_T_FILES)
            old = (open(fsyms).read(), open(tsyms).read())
            write_syms(fsyms, fs, 'the fight overlay\'s symbols')
            write_syms(tsyms, ts, 'the menus\' half\'s symbols')
            if (open(fsyms).read(), open(tsyms).read()) == old:
                break
        else:
            sys.exit('the overlay\'s symbols do not settle')
        area = symbol(t_lst, 'OVL_AREA')
        if symbol(f_lst, 'OVL_AREA') != area:
            sys.exit('the overlay: its area starts at different places in its two assemblies')
        geo['area'] = area
        lo, hi = area - ORG, OVL_END - ORG
        if t_bin[:lo] + t_bin[hi:] != f_bin[:lo] + f_bin[hi:]:
            d = next(i for i in range(len(t_bin)) if not lo <= i < hi and t_bin[i] != f_bin[i])
            sys.exit(f'the overlay: the resident bytes differ between its two assemblies (at ${d + ORG:x})')
        f_end, t_end = symbol(f_lst, 'ovl_f_end'), symbol(t_lst, 'ovl_t_end')
        ti = title_file(t_lst)
        if 'ST' in defs:                               # (the Atari ST: no sounds' pool for the demo fights, none
            geo['pool'], geo['mu'] = 64, (0, 0)        # yet on the ST: content.i demo_try; no samples: their
            return t_bin, f_bin[lo:f_end - ORG], t_bin[lo:t_end - ORG], bytes(2), ti, bytes(2)   # files empty)
        d_lst = os.path.join(bdir, f'demo_{tag}.lst')          # the demo fights: the menus' assembly with
        d_bin = vasm(src, os.path.join(bdir, f'demo_{tag}.bin'), defs + extra + ['DEMO_FILE'], d_lst)   # its code
        pool, plen = symbol(t_lst, 'snd_pool'), symbol(t_lst, 'SND_POOL_LEN')   # in the sounds' pool (demo.i)
        geo['pool'] = plen
        p0, p1, d_end = pool - ORG, pool + plen - ORG, symbol(d_lst, 'demo_end') - ORG
        if symbol(d_lst, 'snd_pool') != pool or d_bin[:p0] + d_bin[p1:] != t_bin[:p0] + t_bin[p1:]:
            sys.exit('the demo fights: their assembly differs from the image outside the sounds\' pool')
        mu0, mu1 = symbol(t_lst, 'samples') - ORG, symbol(t_lst, 'mu_end') - ORG
        geo['mu'] = (mu0, mu1)
        mu = bytearray(t_bin[mu0:mu1])                 # (song 1's own: a file of their own, fight_songs)
        at = symbol(t_lst, 's_hallbrass') - ORG - mu0
        if at + SMP_ROOM != len(mu):
            sys.exit('the samples: hallbrass and song 1\'s own are not their file\'s end (samples.i)')
        mu[at:at + SMP_ROOM - SONG_TRIM] = bytes(SMP_ROOM - SONG_TRIM)
        return t_bin, f_bin[lo:f_end - ORG], t_bin[lo:t_end - ORG], d_bin[p0:d_end], ti, bytes(mu)

    spec_keys = [(SPEC_TRACK + c) * 0x1800 for f, c in SPEC_FIGHTERS]
    pack_files(files + ovl() + [(k, bytes(2), 'a fighter\'s code') for k in spec_keys])  # (the table's size)
    t_bin, f_data, t_data, d_data, ti_data, mu_data = both()
    over = geo['area'] + len(f_data) - (OVL_END - 2 * SPEC_SIZE)
    if over > 0:                                       # (samples.i's own check is made before the code's final
        sys.exit(f'the overlay: the fight\'s half reaches the fighters\' slots by {over} bytes '   # sizes: it
                 f'(${geo["area"]:x} + {len(f_data)} past ${OVL_END - 2 * SPEC_SIZE:x})')   # missed 6, 2026-11-03)
    lens.update(F=len(f_data), T=len(t_data), D=len(d_data), TI=len(ti_data), MU=len(mu_data))
    t_bin, f_data, t_data, d_data, ti_data, mu_data = both()   # (the menus' half holds the title's and the
    if (len(f_data), len(t_data), len(d_data), len(ti_data), len(mu_data)) \
            != (lens['F'], lens['T'], lens['D'], lens['TI'], lens['MU']):   # samples' lengths: once more with them)
        sys.exit('the overlay\'s lengths changed with themselves')
    specs = build_specs(tag)
    area = {OVL_F_TRACK * 0x1800: OVL_END - geo['area'], OVL_T_TRACK * 0x1800: OVL_END - geo['area']}
    area.update({k: SPEC_SIZE for k in spec_keys})
    area[DEMO_TRACK * 0x1800] = geo['pool']
    area.update({k: ANIM_ROOM for i, k in ANIM_KEYS})
    area[CUE_KEY] = CUE_ROOM
    area.update({k: len(d) + WIDE_SPARE for k, d, w in files if w.endswith(', 480 wide)')})   # (a stage's packed tail
                                                       # short of the screen at $70000: user 2026-11-28, Germany's on it)
    area[TITLE_TRACK * 0x1800] = int(re.search(r'^TI_ROOM\s+equ\s+\$([0-9a-f]+)', open(os.path.join(ROOT, 'src', 'title_res.i')).read(),
                                               re.M).group(1), 16)
    area[MUSIC_TRACK * 0x1800] = 0x42000 - 0x34000      # (title_res.i MU_ROOM: unpacked at MU_BUF)
    s_lst = os.path.join(bdir, f'game_{tag}.lst')      # (the fights' songs: song 1's place, the code after it)
    area.update({k: symbol(s_lst, 'song1_end') - symbol(s_lst, 'song_hkmone') for k in FIGHT_SONGS})
    area.update({k: SMP_ROOM for k in SMP_KEYS})
    packed = pack_files(files + [(OVL_F_TRACK * 0x1800, f_data, 'the fight overlay'),
                                 (OVL_T_TRACK * 0x1800, t_data, 'the menus\' texts'),
                                 (DEMO_TRACK * 0x1800, d_data, 'the demo fights'),
                                 (TITLE_TRACK * 0x1800, ti_data, 'the title'),
                                 (MUSIC_TRACK * 0x1800, mu_data, 'the songs\' samples')] + specs, area=area)
    t_bin2, f_data2, t_data2, d_data2, ti_data2, mu_data2 = both()
    if (f_data2, t_data2, d_data2, ti_data2, mu_data2) != (f_data, t_data, d_data, ti_data, mu_data) \
            or build_specs(tag) != specs:
        sys.exit('the overlay changed with its own lengths and packing: ' + ', '.join(
            n for n, x, y in (('the fight\'s half', f_data2, f_data), ('the menus\'', t_data2, t_data),
                              ('the demo', d_data2, d_data), ('the title', ti_data2, ti_data),
                              ('the samples', mu_data2, mu_data)) if x != y))
    mu0, mu1 = geo['mu']                               # the songs' samples: their file's (loaded on the loading
    t_bin2 = t_bin2[:mu0] + bytes(mu1 - mu0) + t_bin2[mu1:]   # screen, title_res.i ti_boot), not the image's
    print(f'overlay (remaster): the fight\'s half {len(f_data)} bytes '
          f'({OVL_END - 2 * SPEC_SIZE - geo["area"] - len(f_data)} before the slots), the menus\' {len(t_data)}, '
          f'of {OVL_END - geo["area"]} (${geo["area"]:x}-${OVL_END:x}); the fighters\' slots '
          f'{2 * SPEC_SIZE} from ${OVL_END - 2 * SPEC_SIZE:x}: '
          + ', '.join(f'{os.path.splitext(f)[0]} {n}' for f, n in spec_sizes.items()))
    print(f'demo fights (remaster): {len(d_data)} bytes of the sounds\' pool\'s {geo["pool"]}')
    print(f'title (remaster): its file {len(ti_data)} bytes at $42000; the songs\' samples {len(mu_data)} bytes, a file')
    g_lst = os.path.join(bdir, f'game_{tag}.lst')
    pool = symbol(g_lst, 'SND_POOL_LEN')
    total, pair = snd_check(pool, 0x8000 - (OVL_END - geo['area']) - 64   # (src/sfxload.i SND_STAGE; the Amiga's
                            if 'ST' not in defs else 1 << 30)    # overlay's area at its most by it: menu_str.i.
                                                                 # The ST stages none: its snd_load loads nothing)
    print(f'sounds (remaster): each fight\'s in {pool} bytes and steinway\'s {SW_LEN}; the most, {total}, '
          f'characters {pair[0]} and {pair[1]}')
    r = subprocess.run([sys.executable, os.path.join(ROOT, 'tools_ovlcheck.py'), os.path.join(bdir, f'game_{tag}.lst'),
                        os.path.join(bdir, f'ovl_{tag}.lst'), '--end', hex(OVL_END), '--slot']
                       + sorted(glob.glob(os.path.join(bdir, 'spec_*_[ab].lst'))), cwd=ROOT, capture_output=True, text=True)
    if r.returncode:
        sys.exit(r.stdout + 'the overlay check failed (tools_ovlcheck.py)')
    return t_bin2, packed


spec_sizes = {}


def build_specs(tag):
    """The fighters' own code (src/spec.i): each file assembled for each slot (SPEC_A: side 1, SPEC_B: side 2)
    against the fight's assembly's symbols (all of them but the file's own). The two must be the same bytes
    (2026-11-15: one file a fighter on the disk, loaded into either slot; till then a file a side, 17 KB of the
    disk and 11 entries of dz_table): the game's code and data by their address, the slot's own by the pc; a
    line that is not is named."""
    bdir = os.path.join(ROOT, 'build')
    table = {}
    for line in open(os.path.join(bdir, f'ovl_{tag}.lst'), errors='replace'):
        m = re.match(r'^(\w+)\s+([AE]):([0-9A-F]+)\s*$', line)
        if m:
            table[m.group(1)] = int(m.group(3), 16)
    out = []
    for f, c in SPEC_FIGHTERS:
        heads = re.findall(r'^\s+include\s+"(\w+\.i)"', open(os.path.join(ROOT, 'src', f)).read(), re.M)
        own = set(placeholder_syms((f,) + tuple(heads), (), 0))      # (its own names, its headers')
        syms = os.path.join(bdir, f'spec_{os.path.splitext(f)[0]}_syms.i')
        open(syms, 'w').write(f'; generated by build.py: the fight\'s symbols for {f} (spec.i). Do not edit.\n'
                              + ''.join(f'{n}\tequ\t${v:x}\n' for n, v in sorted(table.items())
                                        if n not in own and n not in ('RES_PART', 'OVL_PART')))
        sides = []
        for side, base in ((0, table['SPEC_A']), (1, table['SPEC_B'])):
            name = f'spec_{os.path.splitext(f)[0]}_{"ab"[side]}'
            wrap = os.path.join(bdir, name + '.s')
            open(wrap, 'w').write(f'; generated by build.py. Do not edit.\n\tincdir\t"../src"\n\torg\t${base:x}\n'
                                  f'\tinclude\t"{os.path.basename(syms)}"\n\tinclude\t"{f}"\n')
            data = vasm(wrap, os.path.join(bdir, name + '.bin'), (), os.path.join(bdir, name + '.lst'))
            if len(data) > SPEC_SIZE:
                sys.exit(f'{f}: {len(data)} bytes, more than a slot (build.py SPEC_SIZE {SPEC_SIZE})')
            spec_sizes[f] = len(data)
            sides.append(data)
        if sides[0] != sides[1]:
            where = [o for o in range(min(map(len, sides))) if sides[0][o] != sides[1][o]]
            lines = []
            for line in open(os.path.join(bdir, f'spec_{os.path.splitext(f)[0]}_a.lst'), errors='replace'):
                m = re.match(r'^00:([0-9A-F]{8}) ([0-9A-F]+)\s+(\d+): (.*)', line)
                if m and any(int(m.group(1), 16) <= table['SPEC_A'] + o < int(m.group(1), 16) + len(m.group(2)) // 2
                             for o in where):
                    lines.append(f'  {m.group(3)}: {m.group(4).strip()}')
            sys.exit(f'{f}: its code differs by slot ({len(where)} bytes; one file serves both: the game\'s by '
                     f'address, "(name).l", its own by the pc, "name(pc)"):\n' + '\n'.join(lines[:20]))
        out.append(((SPEC_TRACK + c) * 0x1800, sides[0], f'{f}\'s code'))
    return out


def wide_planes(path):
    """A wide stage's pixels (src/wide.i): 4 planes of 60 bytes x 200 rows from an indexed 480 x 200 PNG (its
    indices the game's colours)."""
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    import frames
    rows = frames.read_png(path)
    if len(rows) != 200 or len(rows[0]) != 480:
        sys.exit(f'{path}: 480 x 200 expected')
    planes = bytearray(4 * 60 * 200)
    for p in range(4):
        for y in range(200):
            for xb in range(60):
                planes[p * 12000 + y * 60 + xb] = sum(((rows[y][xb * 8 + b] >> p) & 1) << (7 - b) for b in range(8))
    return bytes(planes)


def sky_lstar(c):
    """A 12-bit colour's lightness (CIE L*, sRGB)."""
    lin = lambda v: v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (lin(((c >> s) & 15) / 15) for s in (8, 4, 0))
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    return 116 * y ** (1 / 3) - 16 if y > 0.008856 else 903.3 * y


SKY_BLEND = 6                                          # a blend's lines at most (sky_smooth)


def sky_smooth(steps, end):
    """A sky marked smooth (user 2026-11-04: neighbours contrasted): colour 0's steps as spans (first row,
    end row, the even lines' colour, the odd lines'). The steps less than 2 L* from the colour kept before
    dropped (a unit of red or blue: the hue shifted, towards lavender, more than the lightness), the rest
    blended where they meet: up to SKY_BLEND lines alternating the two (from an even line, an even count; a
    line of each side kept; not across line 128, the WAITs' unmasked bit 7)."""
    kept = [steps[0]]
    for row, c in steps[1:]:
        if abs(sky_lstar(c) - sky_lstar(kept[-1][1])) >= 2:
            kept.append((row, c))
    ends = [r for r, _ in kept[1:]] + [end]
    solid = [[r, e, c, c] for (r, c), e in zip(kept, ends)]
    out = []
    for k, sp in enumerate(solid):
        if k + 1 == len(solid):
            out.append(sp)
            break
        nxt = solid[k + 1]
        r = sp[1]
        half = min(SKY_BLEND // 2, (sp[1] - sp[0] - 1) // 2, (nxt[1] - nxt[0] - 1) // 2)
        z0, z1 = r - half, r + half
        if z0 & 1:
            z0, z1 = z0 - 1, z1 - 1
        b128 = 128 - 0x2c                              # (the row of line 128)
        if z0 < b128 < z1:
            z0, z1 = (b128 - 2 * half, b128) if r <= b128 else (b128, b128 + 2 * half)
        if half < 1 or z0 <= sp[0] or z1 >= nxt[1]:
            out.append(sp)
            continue
        sp[1] = z0
        out += [sp, [z0, z1, nxt[2], sp[2]]]           # (even lines the colour below, odd the one above)
        nxt[0] = z1
    return [tuple(x) for x in out]


def st_sky_objects(folder, clouds, planes, flaps, colours, plane_cols, at):
    """The Atari ST's clouds and fliers (user 2026-11-19, "Clouds and fliers": a 1040's; atari/src/st_xram.s
    xr_stage, xr_sky): drawn by the processor into the stage's sky (no sprites there), from the sky block after the
    steps' table (at: its length so far): their count, then each one's record (11 words: row, x, speed, drift (bit
    15 a flier, 14 flying left), words a row, rows, frames, its frames' offset in the block, its flap's (0: none;
    else its STEP, its sequence's length, the sequence as bytes, even), its three colours (bytes: 1 and 2, 3 and 0),
    then the flaps and the pictures (each column's two bits as two words, bit 0's first; a picture shared by those
    that have it). The colours: of the fight's palette (the stage's picture's), the nearest of 2-15 on the ST's 9
    bits to each of the sprites' three (the clouds' "colours", the fliers' "plane_colours"; 0 the sky, 1 black).
    The plumes (Germany's chimney, Beirut's smoke) are left out."""
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    import frames
    from PIL import Image
    pic = next(p for _t, f, p, _s, _n in WIDE_STAGES if f == os.path.basename(folder))
    pal = Image.open(os.path.join(folder, pic)).getpalette()[:48]
    pal = [tuple(v >> 5 for v in pal[3 * i:3 * i + 3]) for i in range(16)]
    near = lambda c: min(range(2, 16), key=lambda i: (sum((a - (c >> s & 15) // 2) ** 2
                                                          for a, s in zip(pal[i], (8, 4, 0))), i))
    objs = [(name, row, x, speed, drift, colours) for name, row, x, speed, drift, pid in clouds if pid is None]
    objs += [(name, row, x, speed, drift | 0x8000 | (0x4000 if left else 0), plane_cols)
             for name, row, x, speed, drift, left in planes]
    head = 2 + 22 * len(objs)
    tail, data_at, flap_at, recs = b'', {}, {}, []
    for name, row, x, speed, drift, cols in objs:
        rows = frames.read_png(os.path.join(folder, f'{name}.png' if name.startswith('plane_') else f'cloud_{name}.png'))
        n, fstep, seq = flaps.get(name, (1, 0, None))
        h, w = len(rows) // n, len(rows[0]) // 16
        if len(rows[0]) % 16 or len(rows) % n:
            sys.exit(f'{folder}: {name}: 16-px columns and {n} frames of one height expected')
        if seq and name not in flap_at:
            flap_at[name] = at + head + len(tail)
            sb = bytes(seq) + (b'\0' if len(seq) & 1 else b'')
            tail += struct.pack('>HH', fstep, len(seq)) + sb
        if name not in data_at:
            data_at[name] = at + head + len(tail)
            for y in range(len(rows)):
                for k in range(w):
                    a = b = 0
                    for i in range(16):
                        v = rows[y][16 * k + i]
                        a |= (v & 1) << (15 - i)
                        b |= (v >> 1 & 1) << (15 - i)
                    tail += struct.pack('>HH', a, b)
        c1, c2, c3 = (near(c) for c in cols)
        recs.append(struct.pack('>11H', row, x, speed, drift, w, h, n, data_at[name], flap_at.get(name, 0),
                                c1 << 8 | c2, c3 << 8))
    return struct.pack('>H', len(objs)) + b''.join(recs) + tail


def sky_block(folder, st=False):
    """A wide stage's sky (src/sky.i), SKY_MAX bytes for SKY_AT, from FOLDER/sky.txt (content/stage_moscow.py)
    and its clouds' pictures (FOLDER/cloud_NAME.png: 0 clear, 1-3 the sprites' colours, 16-px columns), its
    planes' (FOLDER/planes.txt, content/planes.py; FOLDER/plane_NAME.png, 16 or 32 px wide: "plane NAME ROW X
    SPEED DRIFT [left]", x in a loop of 1,024 px, in view while in the sky's 512, a whole pair of channels
    each, its colours "plane_colours C1 C2 C3"; sky.i sky_vbl: the drift's bit 15 a flier, 14 flying left;
    user 2026-11-16, Moscow's airliner, Beirut's jet; "flap NAME FRAMES STEP SEQ": a 32-px plane's picture
    FRAMES frames stacked, top to bottom, each SEQ digit a frame shown STEP frames, sky.i sky_vbl copying it into
    the sprite's rows: user 2026-11-16, Korea's magpies "can their wing flap be animated?"). The
    header (7 words: the colours' table's, the sprites' table's, colour 0's loops' and their length, the plumes'
    table's, their texture's and the fliers' frames' offsets; src/sky.i SKY_TAIL); the copper's tail (BPLCON2
    0: the sprites behind the picture; the eight sprites' pointers; their colours 17-19, 21-23, 25-27, 29-31;
    colour 0's steps, a WAIT on each step's screen row (the display's from $2C) and black again at the sky's
    end); the colours' table (their count, then each one's place in the block and its full value); the
    sprites' table (their count, then each one's POS word's place, x in the sky, speed, drift); the
    sprites' lists: each of the eight channels its clouds' columns top to bottom (POS, CTL, then a row's two
    data words each; a row at least between two), ended by two zero words (an unused one: those only); the
    plumes (FOLDER/plume.png, plume_tex.png: content/stage_wide.py; 2 sprites each, at the scenery's speed:
    src/wide.i std_bands, 5/8 from 30), their table (their count, then each one's two columns' first data
    rows, its rows' table, its height; the rows' table: each row's two columns' masks and its band's offset
    in the texture) and the texture (3 bands of 8 rows, two words a row), rewritten by src/sky.i sky_vbl; the
    fliers' frames (their count, then each one's two columns' first data rows, its rows, STEP, its sequence's
    length, its frames' offset, the sequence (bytes, even); then the frames: column 0's rows then column 1's,
    two words a row)."""
    HDR = 14
    flaps = {}
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    import frames
    steps, end, colours, clouds, plumes, smooth, planes, plane_cols = [], None, None, [], [], False, [], None
    more = [os.path.join(folder, n) for n in ('planes.txt', 'smoke.txt')]   # (the planes: content/planes.py;
    for line in (open(os.path.join(folder, 'sky.txt')).read()     # Germany's chimney smoke: content/chimney.py;
                 + ''.join(open(m).read() for m in more if os.path.exists(m))).split('\n'):   # apart from the
                                                                 # sky's generators' sky.txt)
        f = line.split()
        if not f or f[0].startswith('#'):
            continue
        if f[0] == 'step':
            steps.append((int(f[1]), int(f[2], 16)))
        elif f[0] == 'end':
            end = int(f[1])
        elif f[0] == 'smooth':
            smooth = True
        elif f[0] == 'colours':
            colours = [int(c, 16) for c in f[1:4]]
        elif f[0] == 'cloud':
            clouds.append((f[1],) + tuple(int(v) for v in f[2:6]) + (None,))
        elif f[0] == 'plane':
            planes.append(('plane_' + f[1],) + tuple(int(v) for v in f[2:6]) + (len(f) > 6 and f[6] == 'left',))
        elif f[0] == 'flap':
            flaps['plane_' + f[1]] = (int(f[2]), int(f[3]), [int(c) for c in f[4]])
        elif f[0] == 'plane_colours':
            plane_cols = [int(c, 16) for c in f[1:4]]
        elif f[0] == 'plume':                          # (x in the sky: the scenery's column at 5/8 from 30)
            clouds.append(('plume', int(f[1]), (int(f[2]) + 66) & 511, 5, 0, len(plumes)))
            plumes.append(int(f[1]))
    if st:                                             # the Atari ST's (build.py --define ST; src/sky.i's ST part):
        st9 = lambda c: (c >> 9 & 7) << 8 | (c >> 5 & 7) << 4 | (c >> 1 & 7)   # no copper, no sprites: the steps'
        tab = []                                       # count, each one's first row and colour on the ST's 9 bits
        for row, c in steps:                           # (a step no different there: none), the row the sky ends
            if not tab or st9(c) != tab[-1][1]:        # at; the block's size as it was (the file's length, the
                tab.append((row, st9(c)))              # stage animation's part at its end)
        if not tab or tab[0][0] != 0 or len(tab) > 15 or not end:
            sys.exit(f'{folder}: its sky for the ST: {len(tab)} steps (1 to 15, the first from row 0), its end {end}')
        last = -1                                      # (a step is written at the end of the row before it, by a wait
        for i in range(1, len(tab)):                   # of a row: from row 2 on, 3 rows at least after the one before)
            tab[i] = (max(tab[i][0], last + 3), tab[i][1])
            last = tab[i][0]
        end = max(end, last + 3)
        if end > 120:                                  # (atari/src/boot2.s ALT_ROWS: the stage's plane 0 for the screen)
            sys.exit(f'{folder}: its sky for the ST ends at row {end}, 120 at most')
        block = (struct.pack('>H', len(tab)) + b''.join(struct.pack('>HH', r, c) for r, c in tab)
                 + struct.pack('>H', end))
        # (an STE's table after it, src/sky.i: every step of the Amiga's, its colour's fourth bits (each gun's
        # low bit in bit 3: the ST, which ignores it, sees the same colour), the same spacing, the same end;
        # user 2026-11-19, "please implement the doable features: 4,096-colour palette")
        ste = lambda c: sum(((c >> s & 15) >> 1 | (c >> s & 1) << 3) << s for s in (8, 4, 0))
        tb, last = [], -1
        for row, c in steps:
            if tb and ste(c) == tb[-1][1]:
                continue
            if tb:
                row = max(row, last + 3)
                last = row
            tb.append((row, ste(c)))
        tb = [(r, c) for r, c in tb if r <= end - 3 or r == 0]
        block += (struct.pack('>H', len(tb)) + b''.join(struct.pack('>HH', r, c) for r, c in tb)
                  + struct.pack('>H', end))
        block += st_sky_objects(folder, clouds, planes, flaps, colours, plane_cols, len(block))
        if len(block) > SKY_MAX:
            sys.exit(f'{folder}: its sky block for the ST takes {len(block)} bytes, {SKY_MAX} at most')
        return block + bytes(SKY_MAX - len(block))
    pics = {n: frames.read_png(os.path.join(folder, 'plume.png' if n == 'plume' else f'cloud_{n}.png'))
            for n in {c[0] for c in clouds}}
    pics.update({n: frames.read_png(os.path.join(folder, f'{n}.png')) for n in {p[0] for p in planes}})
    tex = frames.read_png(os.path.join(folder, 'plume_tex.png')) if plumes else None
    band = lambda row: max(0, max(row) - 1)            # (a plume's row: its band, 0 top .. 2 source)
    for n, rows in pics.items():
        if len(rows[0]) % 16:
            sys.exit(f'cloud_{n}.png: its width a multiple of 16 expected')
    # the channels: each cloud's columns on channels free above it whose clouds before end on the same row
    # (their POS and CTL then read on one line: user 2026-11-04, a cloud's halves on channels read at
    # different lines blinked apart at their seam when the VBL moved them late); of those, the fewest
    free = [0] * 8                                     # each channel's next free row (its last cloud's
    lists = [[] for _ in range(8)]                     # end + 1)
    for name, row, x, speed, drift, pid in sorted(clouds, key=lambda c: c[1]):
        rows = pics[name]
        cols = len(rows[0]) // 16
        groups = {}
        for ch in range(8):
            if free[ch] <= row:
                groups.setdefault(free[ch], []).append(ch)
        fit = sorted((g for g in groups.values() if len(g) >= cols), key=len)
        if not fit:
            sys.exit(f'sky.txt: no {cols} sprites free together for the cloud at row {row}')
        for k, ch in enumerate(fit[0][:cols]):
            if pid is None:
                pix = [[rows[y][16 * k + i] for i in range(16)] for y in range(len(rows))]
            else:                                      # (a plume: its texture at t = 0, as sky_vbl writes it)
                pix = [[tex[band(rows[y]) * 8 + y % 8][i] if rows[y][16 * k + i] else 0 for i in range(16)]
                       for y in range(len(rows))]
            lists[ch].append((row, len(rows), x + 16 * k, speed, drift, pix, (pid, k)))
            free[ch] = row + len(rows) + 1
    pair_cols = [colours] * 4                          # (each pair's three colours: the clouds', or a plane's)
    flap_list = []
    for name, row, x, speed, drift, left in planes:    # a plane: a pair of its own (its colours), the last free
        rows = pics[name]
        if name in flaps:                              # (its frames stacked: the first in the list)
            n, fstep, seq = flaps[name]
            h = len(rows) // n
            if len(rows) % n or len(rows[0]) != 32 or not 0 < fstep or not seq or max(seq) >= n:
                sys.exit(f'{folder}: {name}.png 32 px wide, {n} frames of one height, a STEP and frames 0-{n - 1}')
            flap_list.append((name, h, [rows[i * h:(i + 1) * h] for i in range(n)], fstep, seq))
            rows = rows[:h]
        if len(rows[0]) not in (16, 32) or not plane_cols or not 0 < drift < 0x4000:
            sys.exit(f'{folder}: {name}.png 16 or 32 px wide, plane_colours and a drift of 1-16383 expected')
        pair = next((p for p in (3, 2, 1, 0) if not lists[2 * p] and not lists[2 * p + 1]), None)
        if pair is None:
            sys.exit(f'sky.txt: no pair of sprites free for {name}')
        for k in range(len(rows[0]) // 16):
            pix = [[rows[y][16 * k + i] for i in range(16)] for y in range(len(rows))]
            lists[2 * pair + k].append((row, len(rows), x + 16 * k, speed, drift | 0x8000 | (0x4000 if left else 0),
                                        pix, (('flap', name) if name in flaps else None, k)))
        if len(rows[0]) == 16:
            lists[2 * pair + 1].append((row, 1, 0, 0, 0, [[0] * 16], (None, 1)))   # (the pair taken whole)
        pair_cols[pair] = plane_cols
    tail, col_tab = [0x104, 0], []                     # (words; the tail's from header + 8)
    ptr_at = len(tail)
    tail += [0] * 32                                   # (the pointers: below)
    for pair in range(4):
        for n in range(3):
            col_tab.append((HDR + 2 * (len(tail) + 1), pair_cols[pair][n]))
            tail += [0x180 + 2 * (16 + 4 * pair + 1 + n), pair_cols[pair][n]]
    # colour 0: each step a copper loop over its lines (user 2026-11-04: no sky in the borders, which are colour
    # 0 too): the sky's colour from SKY_H0 (the play area's left edge), black from SKY_H1 (its right), and
    # again, unless the step's last line is done (SKIP: by the beam, so a pass run through at a line's end,
    # in the blanking, does no harm); a loop's start in COP2LC. The SKIP and the jump take the copper into
    # the next line (user 2026-11-04: a wait for the line's end, $E2, was never seen, the sky black; $E0
    # caught the next line's, every other line black). Waits on h only (the line's bits masked, but bit 7:
    # no step across line 128).
    # A blend (sky_smooth: two colours, even and odd lines) loops over two lines, its WAITs comparing the
    # line's bit 0 too (mask $81FE): the even line's from H0, then the odd line's.
    rows = (sky_smooth(steps, end) if smooth else
            [(row, steps[k + 1][0] if k + 1 < len(steps) else end, c, c) for k, (row, c) in enumerate(steps)])
    spans = []
    for row, r1, c, c2 in rows:
        a, b = 0x2c + row, 0x2c + r1
        if a < 128 < b:
            spans += [(a, 128, c, c2), (128, b, c, c2)]
        else:
            spans.append((a, b, c, c2))
    loops_at = HDR + 2 * len(tail)                       # (from here to the end: sky.i sky_off's fade copy)
    tail += [0x8e, SKY_DIW[0], 0x90, SKY_DIW[1]]
    tail += [spans[0][0] << 8 | 0x01, 0xfffe]                    # (the first line's start)
    for a, b, c, c2 in spans:
        loop = SKY_AT + HDR + 2 * (len(tail) + 4)
        v7 = (a >> 7) << 15
        tail += [0x84, loop >> 16, 0x86, loop & 0xffff]
        if c == c2:
            tail += [v7 | SKY_H0 | 1, 0x80fe, 0x180, c]
            col_tab.append((HDR + 2 * (len(tail) - 1), c))
            tail += [v7 | SKY_H1 | 1, 0x80fe, 0x180, 0]
        else:
            if a & 1 or (b - a) & 1:
                sys.exit(f'{folder}: a blend from line {a} to {b} (an even line, an even count expected)')
            for par, cc in ((0, c), (1, c2)):
                tail += [v7 | par << 8 | SKY_H0 | 1, 0x81fe, 0x180, cc]
                col_tab.append((HDR + 2 * (len(tail) - 1), cc))
                tail += [v7 | par << 8 | SKY_H1 | 1, 0x81fe, 0x180, 0]
        tail += [(b - 1) << 8 | 0xe0 | 1, 0xffff, 0x8a, 0]
    tail += [0xffff, 0xfffe]
    at = HDR + 2 * len(tail)
    col_ofs = at
    tabs = struct.pack('>H', len(col_tab)) + b''.join(struct.pack('>HH', o, c) for o, c in col_tab)
    nspr = sum(len(l) for l in lists)
    spr_ofs = col_ofs + len(tabs)
    data_at = spr_ofs + 2 + 8 * nspr
    data, spr_tab, ptrs, rows_at = b'', b'', [], {}
    for ch in range(8):
        ptrs.append(SKY_AT + data_at + len(data))
        for row, h, x, speed, drift, pix, (pid, k) in lists[ch]:
            vs, ve = 0x2c + row, 0x2c + row + h
            spr_tab += struct.pack('>HHHH', data_at + len(data), x, speed, drift)
            data += struct.pack('>HH', (vs & 255) << 8, (ve & 255) << 8 | (vs >> 8) << 2 | (ve >> 8) << 1)
            if pid is not None:
                rows_at[pid, k] = data_at + len(data)
            for r in pix:
                data += struct.pack('>HH', sum((v & 1) << (15 - i) for i, v in enumerate(r)),
                                    sum((v >> 1 & 1) << (15 - i) for i, v in enumerate(r)))
        data += bytes(4)
    for ch, p in enumerate(ptrs):
        tail[ptr_at + 4 * ch:ptr_at + 4 * ch + 4] = [0x120 + 4 * ch, p >> 16, 0x122 + 4 * ch, p & 0xffff]
    plume_ofs = tex_ofs = 0
    extra = b''
    if plumes:                                         # the plumes' table, their rows' tables, the texture
        word = lambda r, bit: sum(((v >> bit) & 1) << (15 - i) for i, v in enumerate(r))
        mask = lambda r: sum((1 if v else 0) << (15 - i) for i, v in enumerate(r))
        plume_ofs = data_at + len(data)
        pic = pics['plume']
        ptab_len = 2 + 8 * len(plumes)
        ptab = struct.pack('>H', len(plumes))           # (one rows' table for all: one picture; 2026-11-16,
        for pid in range(len(plumes)):                  # Beirut's 288 bytes for its bomber)
            ptab += struct.pack('>HHHH', rows_at[pid, 0], rows_at[pid, 1], plume_ofs + ptab_len, len(pic))
        rows_tabs = b''.join(struct.pack('>HHH', mask(r[:16]), mask(r[16:32]), 32 * band(r)) for r in pic)
        tex_ofs = plume_ofs + ptab_len + len(rows_tabs)
        extra = ptab + rows_tabs + b''.join(struct.pack('>HH', word(r, 0), word(r, 1)) for r in tex)
    flap_ofs = 0
    if flap_list:                                      # the fliers' frames: their table, then the frames
        bits = lambda r, bit: sum(((v >> bit) & 1) << (15 - i) for i, v in enumerate(r))
        flap_ofs = data_at + len(data) + len(extra)
        ftab_len = 2 + sum(12 + ((len(seq) + 1) & ~1) for _n, _h, _f, _s, seq in flap_list)
        ftab, fdata = struct.pack('>H', len(flap_list)), b''
        for name, h, frs, fstep, seq in flap_list:
            ftab += (struct.pack('>6H', rows_at[('flap', name), 0], rows_at[('flap', name), 1], h, fstep, len(seq),
                                 flap_ofs + ftab_len + len(fdata)) + bytes(seq) + bytes(len(seq) & 1))
            for fr in frs:
                for k in range(2):
                    fdata += b''.join(struct.pack('>HH', bits(r[16 * k:16 * k + 16], 0), bits(r[16 * k:16 * k + 16], 1))
                                      for r in fr)
        extra += ftab + fdata
    loops_len = HDR + 2 * len(tail) - loops_at         # (with its end: user's Esc, DIWSTRT $0042)
    n_fade = sum(1 for o, c in col_tab if o >= loops_at)
    if 8 + loops_len + 2 + 4 * n_fade + 2 > SKY_FADE_MAX:
        sys.exit(f'{folder}: its sky\'s loops do not fit the fade\'s place (src/sky.i sky_fade, {SKY_FADE_MAX} bytes)')
    block = (struct.pack('>7H', col_ofs, spr_ofs, loops_at, loops_len, plume_ofs, tex_ofs, flap_ofs)
             + b''.join(struct.pack('>H', w) for w in tail) + tabs
             + struct.pack('>H', nspr) + spr_tab + data + extra)
    if len(block) > SKY_MAX:
        sys.exit(f'{folder}: its sky block takes {len(block)} bytes, {SKY_MAX} at most (src/sky.i SKY_MAX)')
    return block + bytes(SKY_MAX - len(block))


def starter_file(st=False):
    """The round's starter (src/starter.i): the sample's length (word, bytes), a spare word; FIGHT! (user
    2026-11-04: the pre-fight screen's red letters, doubled) as a block of 8 words x 28 rows, 4 planes then
    its mask, the word in its middle: Tiertex's glyphs F I G H T from the extracted HUD sheet (row 166, 8 x
    12, as L_001822 draws them; its background clear), a ! from the I's stem, a black outline (colour 1)
    round them; then assets/sound/fight.raw (content/starter.py)."""
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    import frames
    sheet = frames.read_png(os.path.join(ROOT, 'assets', 'sheets', '030_hud_portraits_font.png'))

    def glyph(ch):
        if ch == '!':
            i = glyph('I')
            return [[i[y][x] if x in (2, 3, 4) and y < 8 else (5 if x in (2, 3, 4) and y >= 10 else 0)
                     for x in range(8)] for y in range(12)]
        c = ord(ch) - 65                               # (the sheet's indices: the shared colours', its
        return [[sheet[166 + y][8 * c + x] for x in range(8)] for y in range(12)]   # 0 the background)
    word = [[0] * 50 for _ in range(14)]
    for k, ch in enumerate('FIGHT!'):
        for y, row in enumerate(glyph(ch)):
            for x, v in enumerate(row):
                if v:
                    word[y + 1][8 * k + x + 1] = v
    out = [r[:] for r in word]
    for y in range(14):
        for x in range(50):
            if not word[y][x] and any(0 <= y + dy < 14 and 0 <= x + dx < 50 and word[y + dy][x + dx]
                                      for dy in (-1, 0, 1) for dx in (-1, 0, 1)):
                out[y][x] = 1
    W, H = 128, 28                                     # doubled, the word (100 px) in the block's middle
    pic = [[0] * W for _ in range(H)]
    for y in range(H):
        for x in range(100):
            pic[y][14 + x] = out[y // 2][x // 2]
    planes = b''
    for p in range(5):
        for y in range(H):
            for wd in range(W // 16):
                bits = 0
                for i in range(16):
                    v = pic[y][16 * wd + i]
                    if (v >> p & 1) if p < 4 else v:
                        bits |= 1 << (15 - i)
                planes += struct.pack('>H', bits)
    sample = open(os.path.join(ROOT, 'assets', 'sound', 'fight.raw'), 'rb').read()
    if st:                                             # (the Atari ST's: FIGHT! only; the call's and the sounds'
        return struct.pack('>HH', 0, 0) + planes       # place its kernel's tables: starter.i ST_DMT)
    data = struct.pack('>HH', len(sample), 0) + planes + sample
    data += b''.join(sound for _, sound in starter_sounds())  # (the sounds after it: src/sfx.i, SX_AT)
    if len(data) > STARTER_MAX:
        sys.exit(f'the starter takes {len(data)} bytes, {STARTER_MAX} at most (the sound reserve)')
    return data


def fight_songs(st=False):
    """The fights' two songs (user 2026-11-13: one picked at random each fight, loaded into song 1's place for
    all its rounds; src/pfload.i mt_pick): song 1's header and tracks (the image's own, for its return:
    memory.i av_attract) and the second song's (the Atari ST original's tune remixed since 2026-11-19,
    content/st_remix.py --game: padded to song 1's length; tune3 before it, the rock tune before that).
    Packed files since 2026-11-14 (4,840 bytes each -> ~1 KB), their keys FIGHT_SONGS; unpacked in place, their
    packed bytes must not reach past song 1's place (the code after it): each without its last SONG_TRIM
    bytes, zeros in both (so in memory whichever was loaded last). The second song plays song 1's samples (and
    strings6, resident): none loaded with it; song 1's own samples a file for the boot (pfload.i ms_boot)."""
    b = os.path.join(ROOT, 'build')
    s1 = open(os.path.join(b, 'song1_header.bin'), 'rb').read() + open(os.path.join(b, 'song1_tracks.bin'), 'rb').read()
    ind = open(os.path.join(b, 'song_fight2.bin'), 'rb').read()
    if len(ind) != len(s1):
        sys.exit(f'the fight songs: {len(s1)} and {len(ind)} bytes (the same)')
    if any(s1[-SONG_TRIM:]) or any(ind[-SONG_TRIM:]):
        sys.exit(f'the fight songs: their last {SONG_TRIM} bytes are not zeros (build.py SONG_TRIM: unpacked in place)')
    # song 1's own samples where only song 1's lie (samples.i s_hallbrass .. mu_end), a file without the place's
    # last SONG_TRIM bytes: out of the samples' file (build_overlay), loaded at the boot (pfload.i ms_boot)
    orig = open(os.path.join(ROOT, 'orig_game_0800.bin'), 'rb').read()
    smp = [(orig[0x8900 - 0x800:0x8900 - 0x800 + 1200] + open(os.path.join(b, 'song1_samples.bin'), 'rb').read())[:SMP_ROOM - SONG_TRIM]]
    for d in smp:
        if len(d) > SMP_ROOM - SONG_TRIM:
            sys.exit(f'the fight songs\' samples: {len(d)} bytes, {SMP_ROOM - SONG_TRIM} at most')
    return [(FIGHT_SONGS[0], s1[:-SONG_TRIM], 'fight song 1'), (FIGHT_SONGS[1], ind[:-SONG_TRIM], 'fight song 2, the ST\'s tune')] \
        + ([] if st else [(k, d, n) for k, d, n in zip(SMP_KEYS, smp, SMP_NAMES)])   # (the ST: no samples)


SONG_TRIM = 4
SMP_KEYS = tuple(MUSIC_TRACK * 0x1800 + 256 * k for k in range(1, 2))   # (keys only: past the disk's end)
SMP_ROOM = 1200 + 5100                                 # hallbrass's place and song 1's own samples' (samples.i)
SMP_NAMES = ('song 1\'s own samples',)


def starter_sounds():
    """The sound effects kept in the sound reserve after the starter (src/sfx.i; content/sounds.py): (define,
    sample), each an even length."""
    return [(d, open(os.path.join(ROOT, 'assets', 'sound', f + '.raw'), 'rb').read())
            for d, f in (('SX_HIT_LEN', 'sx_hit'), ('SX_HEAVY_LEN', 'sx_heavy'), ('SX_BLOCK_LEN', 'sx_block'),
                         ('SX_FALL_LEN', 'sx_fall'))]


def own_key(c, k):
    """A character's k-th own sound's disk key (src/sfxload.i snd_load)."""
    return SND_OWN_TRACK * 0x1800 + 64 * (3 * c + k)


VOICE_CH = 1                                           # the voices' channel: the lead's (user 2026-11-13: on 0, the
                                                       # funbass, the mix worse; its notes resumed after a sound now,
                                                       # sfx.i sx_vbl)


def snd_files():
    """Each fight's own sounds (src/sfxload.i; content/sounds.py): {key: data}, each file a count (word), then
    per sound its length (words), period, channel and frames held (sfx.i sx_tab's), then the samples."""
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    import sounds

    def pack(names):
        heads, body = b'', b''
        for n in names:
            if n == sounds.SHATTER:                    # (the game's own: sounds.shatter)
                raw = sounds.shatter(ROOT)
            else:
                raw = open(os.path.join(ROOT, 'assets', 'sound', n + '.raw'), 'rb').read()
            per = sounds.period(n)
            pri = 3 if n in sounds.CUES else 1 if n in sounds.BACKGROUND else 2   # (sfx.i: a sound's priority)
            heads += struct.pack('>4H', len(raw) // 2, per, pri << 8 | (2 if n in sounds.IMPACTS else VOICE_CH),
                                 len(raw) * 50 * per // 3546895 + 2)
            body += raw
        return struct.pack('>H', len(names)) + heads + body
    files = {own_key(c, k): pack([n]) for c, names in sounds.OWN.items() for k, n in enumerate(names)}
    files.update({(SND_TRACK * 0x1800 + 256 * (16 + g)): pack([n]) for g, n in enumerate(sounds.GROANS)})
    return files, sounds


def snd_syms():
    """src/sfxload.i's tables (build/snd_files.i): each character's file's length (0: none), each groan's, each
    character's groan."""
    files, sounds = snd_files()
    own = [len(files.get(own_key(c, k), b'')) for c in range(11) for k in range(3)]
    gr = [len(files[SND_TRACK * 0x1800 + 256 * (16 + g)]) for g in range(4)]
    code = lambda c: 0 if c is None else (1 if sounds.S in c else 0) | sum((k + 1) << 4 for k in c if k != sounds.S)
    offs, data = [], []
    for c in range(11):                                # (sx_frames: frame, move or 0, its code: bit 0 the
        offs.append(11 + len(data))                    # swing, bits 4-5 its own sound + 1; $FF ends; the offsets
                                                       # bytes: 2026-11-13, the sounds' pool's 6 bytes back)
        for frame, move, what in sounds.SHOUTS.get(c, []):
            data += [frame, move or 0, code(what)]
        data.append(0xFF)
    if max(offs) > 255:
        sys.exit('sounds.py SHOUTS: past 255 bytes (src/sfxload.i sx_frames: byte offsets)')
    win = [sounds.WIN[c] + 1 if c in sounds.WIN else 0 for c in range(11)]
    open(os.path.join(ROOT, 'build', 'st_samples.i'), 'w').write(   # (the Atari ST's samples.i: the lengths of
        '; st_samples.i - generated by build.py (snd_syms): song 1\'s own samples\' length and the swing\'s (src/'
        'samples.i, the ST: their files not included). Do not edit.\n'   # what it does not include)
        f'ST_S1_LEN\tequ\t{os.path.getsize(os.path.join(ROOT, "build", "song1_samples.bin"))}\n'
        f'ST_SWING_LEN\tequ\t{os.path.getsize(os.path.join(ROOT, "assets", "sound", "sx_swing.raw"))}\n')
    head = lambda d: [int.from_bytes(d[2 + 2 * i:4 + 2 * i], 'big') for i in range(4)] if d else [0, 0, 0, 0]
    open(os.path.join(ROOT, 'build', 'snd_st.i'), 'w').write(  # (the Atari ST's: each sound's entry as its file's
        '; snd_st.i - generated by build.py (snd_syms): each groan\'s and each character\'s own sounds\' entries as '
        'their files\' headers make them (src/sfxload.i, the ST: none loaded): length, period, channel and priority, '
        'frames. Do not edit.\n'                      # header: src/sfxload.i, the ST's snd_load)
        'snd_st_groan:\n' + ''.join(f'\tdc.w\t{",".join(map(str, head(files[SND_TRACK * 0x1800 + 256 * (16 + g)])))}\n'
                                     for g in range(4))
        + 'snd_st_own:\n' + ''.join(f'\tdc.w\t{",".join(map(str, head(files.get(own_key(c, k), b""))))}\n'
                                   for c in range(11) for k in range(3)))
    open(os.path.join(ROOT, 'build', 'snd_files.i'), 'w').write(
        '; snd_files.i - generated by build.py (snd_syms; content/sounds.py): do not edit.\n'
        f'snd_own_len:\tdc.w\t{",".join(map(str, own))}\n'
        f'snd_groan_len:\tdc.w\t{",".join(map(str, gr))}\n'
        f'snd_groan_of:\tdc.b\t{",".join(map(str, sounds.GROAN_OF))}\n'
        f'snd_win:\tdc.b\t{",".join(map(str, win))}\n'
        f'snd_swing_fr:\tdc.b\t{",".join(map(str, sounds.SWING_FRAMES))},$ff\n\teven\n'
        f'snd_shouts:\tdc.b\t{",".join(map(str, offs))}\n'
        f'\tdc.b\t{",".join(map(str, data))}\n\teven\n')


def snd_check(pool, stage):
    """Every pairing's sounds within snd_pool and steinway's place, what lands in the latter within the back
    screen's room (src/sfxload.i snd_load's order: side 1's groan and own, side 2's groan if another, his own
    if another character; a file direct if it unpacks clear of steinway's place, SND_SLACK past its end)."""
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    import dz
    files, sounds = snd_files()
    slack, gap = 32, 16                                # (sfxload.i SND_SLACK, SND_GAP)
    for k, d in files.items():
        p = dz.pack(d)
        inofs = (len(d) + dz.margin(d, p) - len(p) + 1) & ~1
        if inofs + len(p) - len(d) > slack or -inofs > gap:
            sys.exit(f'sounds: a file unpacks past its end by more than {slack} bytes or before its start by more '
                     f'than {gap} (sfxload.i SND_SLACK, SND_GAP)')
    worst = (0, None)
    for a in range(11):
        for b in range(11):
            mine = lambda c: [own_key(c, k) for k in range(len(sounds.OWN.get(c, [])))]
            items = [SND_TRACK * 0x1800 + 256 * (16 + sounds.GROAN_OF[a])] + mine(a) \
                + ([SND_TRACK * 0x1800 + 256 * (16 + sounds.GROAN_OF[b])] if sounds.GROAN_OF[b] != sounds.GROAN_OF[a] else []) \
                + (mine(b) if b != a else [])
            sizes = [len(files[k]) + gap for k in items]
            at, first_staged = gap, None                   # (the pool's first file past a gap too)
            for n in sizes:
                if at + n + slack > pool and first_staged is None:
                    first_staged = at
                at += n
            if at > pool + SW_LEN:
                sys.exit(f'sounds: characters {a} and {b} take {at} bytes, {pool + SW_LEN} at most (snd_pool, steinway)')
            if first_staged is not None and pool + SW_LEN - first_staged + slack > stage:
                sys.exit(f'sounds: characters {a} and {b}: {pool + SW_LEN - first_staged} bytes staged, {stage} at most'
                         ' (the staging room ends below the overlay area, OVL_AREA: a change in the resident block before it'
                         ' moves it; on the Amiga it had 0 bytes slack from 2026-11-26: menu_str.i part 2 back into menu.i gives'
                         ' 41)')
            worst = max(worst, (at, (a, b)))
    return worst


def wide_file(folder, picture, sky, chip=None, st=False):
    """A wide stage's file (src/wide.i, src/sky.i): its sky block (with a sky), a Degas header (colour 0 black,
    the shared colours 1-15), then the planes of assets/FOLDER/PICTURE (content/stage_wide.py, stage_moscow.py).
    CHIP (the remaster's: content/stage_anim.py --chip, the stage's animation's part for a stock A500): at the
    block's end, its last word its offset there (0: none; src/stage_anim.i sa_load); a stage without a sky then
    has a block of its own, the rest zeros (wide.i wide_tab: its length, its sky flag off; user 2026-11-16)."""
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    from stage_korea import SHARED
    folder = os.path.join(ROOT, 'assets', folder)
    block = sky_block(folder, st) if sky else (bytes(SKY_MAX) if chip is not None or st else b'')   # (the
    # Atari ST's Barcelona: no chip part, but src/wide.i wide_tab's length has the block in front with ANIM: its
    # picture had loaded SKY_MAX bytes low, 2026-11-19)
    if chip is not None:
        used = len(block.rstrip(b'\0')) if sky else 0
        at = SKY_MAX - 2 - len(chip)
        if at < used or len(chip) % 2:
            sys.exit(f'{folder}: its animation\'s chip part, {len(chip)} bytes, past its sky block\'s room '
                     f'({SKY_MAX - 2 - used})')
        block = block[:at] + chip + struct.pack('>H', at if chip else 0)
    return (block + struct.pack('>17H', 0, 0, *SHARED)
            + wide_planes(os.path.join(folder, picture)))


def props_file(name, items):
    """A fighter's props (src/props.i): their frames from assets/frames_new/NAME/props/ITEM.png (indexed, the
    sheet's palette, 0 clear), each turned by 90 degrees N times (N > 0: frames 0, 90, 180, 270 clockwise; -1:
    the picture flipped left to right). The file: the frame count (word), then per frame its block's offset
    from the file's start (long), width in words, height (words); then the blocks: 4 planes and the mask, rows
    of W words each (as the fighters' packed blocks, pack.i)."""
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    import frames
    pics = []
    for item, n in items:
        rows = frames.read_png(os.path.join(ROOT, 'assets', 'frames_new', name, 'props', item + '.png'))
        if n < 0:
            pics.append([r[::-1] for r in rows])
            continue
        for k in range(n):
            pics.append(rows)
            rows = [list(r) for r in zip(*rows[::-1])]        # a quarter turn, clockwise
    head = struct.pack('>H', len(pics))
    body, entries = b'', []
    base = 2 + 8 * len(pics)
    for rows in pics:
        h, w = len(rows), len(rows[0])
        W = (w + 15) // 16
        rows = [list(r) + [0] * (16 * W - w) for r in rows]
        entries.append(struct.pack('>LHH', base + len(body), W, h))
        for p in range(4):
            for r in rows:
                body += bytes(sum(((r[x + i] >> p) & 1) << (7 - i) for i in range(8)) for x in range(0, 16 * W, 8))
        for r in rows:
            body += bytes(sum((r[x + i] != 0) << (7 - i) for i in range(8)) for x in range(0, 16 * W, 8))
    return head + b''.join(entries) + body


def disk_files(defs, original_merkeva, rdata):
    """Every file on the disk past the game image: (disk byte offset, data, what)."""
    bdir = os.path.join(ROOT, 'build')
    out = []
    pals = {}                                          # (the remaster: the 320 stages' palettes only)
    for p in sorted(glob.glob(os.path.join(ROOT, 'assets', 'sheets', '*.pi1'))):
        name = os.path.basename(p)
        fixed = os.path.join(ROOT, 'assets', 'fixed', name)
        if os.path.exists(fixed) and not (original_merkeva and 'merkeva' in name):
            p = fixed
        composed = os.path.join(bdir, 'sheets', name)
        if 'AV' in defs and os.path.exists(composed):      # new frames (content/frames.py, pack.i pack_tables)
            p = composed
            box = os.path.join(bdir, 'sheets', name.split('_', 1)[1][:-4] + '.boxes')
            data = open(p, 'rb').read() + open(box, 'rb').read()
            extras = os.path.join(bdir, 'sheets', name.split('_', 1)[1][:-4] + '.extras')
            if os.path.exists(extras) and os.path.getsize(extras):   # its new pictures: in its slot's tail
                xdata = open(extras, 'rb').read()
                n1 = struct.unpack('>H', data[32034 + 4:32034 + 6])[0]   # (the appendix: the parts' lengths)
                out.append((int(name[:3]) * 0x1800 + EXTRA_OFS, xdata[:n1], name + ' (new frames)'))
                if n1 < len(xdata):
                    out.append((int(name[:3]) * 0x1800 + EXTRA_OFS + EXTRA_PART2, xdata[n1:],
                                name + ' (new frames, part 2)'))
        else:
            data = open(p, 'rb').read()
        if 'QOL' in defs and name in QOL_SHEETS:
            data = QOL_SHEETS[name](data)
        if 'CONTENT' in defs and name in CONTENT_SHEETS:
            data = CONTENT_SHEETS[name](data)
        if 'AV' in defs and name in AV_SHEETS:
            data = AV_SHEETS[name](data)
        if 'ST' in defs and name == '024_title.pi1':   # (the ST's: its last 200 rows in 16 colours, its own format)
            data = st_title()['pi1']
        if 'AV' in defs and '_bg_' in name:            # the remaster's stages all wide: of Tiertex's 320 ones
            pals[int(name[:3])] = data[2:34]           # only the palette, for the pre-fight screen (wide.i
            continue                                   # stage_pal_load; user 2026-11-06: disk room)
        out.append((int(name[:3]) * 0x1800, data, name + (' (fixed)' if p == fixed else '')))
    if 'AV' in defs:                                   # Kwon's stage (remaster; slots.i stage_entry): its palette
        korea = open(os.path.join(ROOT, 'assets', 'stage_korea', 'korea.pi1'), 'rb').read()
        order = [pals[t] for t in (0x30, 0x42, 0x54, 0x66, 0x78)] + [korea[2:34]]   # (hkm.s load_table_bg's)
        open(os.path.join(bdir, 'stage_pals.i'), 'w').write(
            '; stage_pals.i - generated by build.py (disk_files): the six stages\' palettes (wide.i). Do not edit.\n'
            'stage_pals:\n' + ''.join('\tdc.w\t' + ','.join(f'${w:04x}' for w in struct.unpack('>16H', p)) + '\n'
                                       for p in order))
        out.append((STARTER_TRACK * 0x1800, starter_file('ST' in defs), 'the round\'s starter (FIGHT! and its call)'))
        ANIM_KEYS.clear()
        chip = {}                                        # (each stage's part for a stock A500: its sky block's)
        if 'ANIM' in defs:                               # the remaster (user 2026-11-15, 16; src/stage_anim.i): a stage's
            for i, (track, folder, picture, sky, name) in enumerate(WIDE_STAGES):   # animation, in the extra RAM:
                txt = os.path.join(ROOT, 'assets', folder, 'anim.txt')             # assets/FOLDER/anim.txt
                if not os.path.exists(txt):
                    continue
                binf = os.path.join(bdir, f'anim_{folder}.bin')
                r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'stage_anim.py'),
                                    os.path.join(ROOT, 'assets', folder, picture), txt, binf,
                                    '--chip', binf + '.chip'], capture_output=True, text=True)
                if r.returncode:
                    sys.exit(r.stderr.strip() or r.stdout)
                print(f'{name}: ' + r.stdout.strip())
                chip[folder] = open(binf + '.chip', 'rb').read()
                out.append((track * 0x1800 + 0x100, open(binf, 'rb').read(), f'{name}\'s animation'))   # (the
                                                   # Atari ST: a 1040's, stage_anim.i; user 2026-11-19)
                ANIM_KEYS.append((i, track * 0x1800 + 0x100))
            if 'ST' not in defs:                           # (the ST: no extra RAM, never loaded)
                out.append((CUE_KEY, open(os.path.join(bdir, 'cue_sizes.bin'), 'rb').read(),
                            'the hit cues\' sizes'))        # (src/cue_size.i: with extra RAM, loaded once)
            open(os.path.join(bdir, 'anim_keys.i'), 'w').write(
                '; anim_keys.i - generated by build.py (disk_files; src/stage_anim.i): each stage with an animation ($416), '
                'its file\'s key. Do not edit.\n'
                + ''.join(f'\tdc.w\t{i}\n\tdc.l\t${k:x}\n' for i, k in ANIM_KEYS) + '\tdc.w\t-1\n')
        for track, folder, picture, sky, name in WIDE_STAGES:   # the wide stages (src/wide.i wide_tab)
            out.append((track * 0x1800, wide_file(folder, picture, sky, chip.get(folder) if 'ANIM' in defs and 'ST' not in defs
                                                  else None, 'ST' in defs),
                        f'{picture} ({name}, 480 wide)'))
        for c, (name, items) in PROPS.items():           # the fighters' props (src/props.i)
            data = props_file(name, items)
            if len(data) > 7168:                         # (props.i PROP_MAX)
                sys.exit(f'{name}\'s props take {len(data)} bytes, 7168 at most (src/props.i PROP_MAX)')
            if PROP_BASE + len(data) > SKY_AT:           # (side 1's, on a sky stage: below its block)
                sys.exit(f'{name}\'s props take {len(data)} bytes, past the sky block at ${SKY_AT:x} (src/sky.i)')
            out.append((PROPS_TRACK * 0x1800 + 256 * c, data, f'{name}\'s props'))
    if 'AV' in defs and 'ST' not in defs:              # each fight's sounds (src/sfxload.i), steinway's reload (the
                                                       # Atari ST: none in its memory, the sounds by number: sfx.i)
        for key, data in snd_files()[0].items():
            out.append((key, data, f'sounds {key // 0x1800}:{key % 0x1800 // 64}'))
        orig = open(os.path.join(ROOT, 'orig_game_0800.bin'), 'rb').read()
        out.append((SND_TRACK * 0x1800 + 256 * 20, orig[0xde8c - 0x800:0xde8c - 0x800 + SW_LEN], 'steinway (song 2)'))
    if 'CONTENT' in defs:                              # the bio pages' records (content/bios.py, content.i)
        out.append((BIO_TRACK * 0x1800, open(os.path.join(bdir, 'bios_av.bin' if 'AV' in defs else 'bios.bin'), 'rb').read(),
                    'bio pages'))
    if 'CONTENT' in defs and 'AV' not in defs:         # the gauntlet endings (content/quotes.py), loaded
        out.append((ENDINGS_TRACK * 0x1800, open(os.path.join(bdir, 'endings.bin'), 'rb').read(), 'endings'))
                                                       # (the remaster's: its end screens, end_screens())
    if rdata:
        out.append((REPLAY_TRACK * 0x1800, rdata, 'replay inputs'))
    return out


PACK_OFS = 0x1800                                      # the remaster's packed files: from track 0's end (the
                                                       # logo before it), to the byte; the packed image after
                                                       # them (2026-11-14; before: the image at $1800, the files
                                                       # from $17800 on sector boundaries, 67 KB in gaps)
SHEET_READ = 0x7D2C                                    # what load_pi1 reads of a sheet (hkm.s $201E)
BACK_SCREEN = 0x8000                                   # a packed sheet unpacks in place in the back screen


PL_CHARS = ('kwon', 'igor', 'shepski', 'maria', 'helga', 'miguel', 'brutus', 'hans', 'franz', 'sagan', 'merkeva')


def preload_tab(files):
    """src/preload_tab.i (src/preload.i: read ahead into the extra RAM; user 2026-11-09): the old disk
    offsets of the packed files, in the order wanted. preload_boot (user 2026-11-09: a quick one, for any
    mode, not the story's): both overlay halves, the round's starter, steinway, every fighter's code,
    every sound file (the groans, each one's own). preload_chars:
    each fighter's (a defeat page reads the next one's): his sheet's files, his code, his props, his own
    sounds, his groan, his stage (the story's: two fighters a stage, Moscow .. Beirut; Kwon's Korea). Only the files on the disk packed (dz_table)."""
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    import sounds
    have = {ofs for ofs, data, what in files}
    named = lambda pred: [ofs for ofs, data, what in sorted(files) if pred(what)]
    slots = {c for f, c in SPEC_FIGHTERS}

    def fighter(c, stage=True):
        n = PL_CHARS[c]
        out = named(lambda w: f'_{n}.pi1' in w)
        if c in slots:
            out.append((SPEC_TRACK + c) * 0x1800)
        out += named(lambda w: w == f"{n}'s props")
        out += [own_key(c, k) for k in range(len(sounds.OWN.get(c, [])))]
        out.append(SND_TRACK * 0x1800 + 256 * (16 + sounds.GROAN_OF[c]))
        if stage:
            out.append(WIDE_STAGES[5 if c == 0 else (c - 1) // 2][0] * 0x1800)
        return out

    def clean(lst):
        seen, out = set(), []
        for o in lst:
            if o in have and o not in seen:
                seen.add(o)
                out.append(o)
        return out + [-1]

    boot = [OVL_F_TRACK * 0x1800, OVL_T_TRACK * 0x1800, STARTER_TRACK * 0x1800, DEMO_TRACK * 0x1800] \
        + named(lambda w: w.startswith('steinway')) \
        + [(SPEC_TRACK + c) * 0x1800 for c in sorted(slots)] \
        + [SND_TRACK * 0x1800 + 256 * (16 + g) for g in range(4)] \
        + [own_key(c, k) for c in range(11) for k in range(len(sounds.OWN.get(c, [])))]
    # preload_small (user 2026-11-13): a block under 1 MB (cache.i CACHE_SMALL) keeps the common files only: the
    # fighters' code and sounds (~140 KB) made the title's files the oldest, dropped in a big fight's load
    dl = lambda lst: ''.join(f'\tdc.l\t{",".join(f"${o:x}" if o >= 0 else "-1" for o in lst[i:i + 8])}\n'
                             for i in range(0, len(lst), 8))
    lines = ['; preload_tab.i - generated by build.py (preload_tab; src/preload.i): the old disk offsets read ahead,',
             '; in their order (-1 ends). Do not edit.', 'preload_boot:', dl(clean(boot)).rstrip('\n'),
             'preload_small:', dl(clean(boot[:4] + named(lambda w: w.startswith('steinway')))).rstrip('\n'),
             'preload_chars:', '\tdc.l\t' + ','.join(f'pl_c{c}' for c in range(11))]
    for c in range(11):
        lines += [f'pl_c{c}:', dl(clean(fighter(c))).rstrip('\n')]
    open(os.path.join(ROOT, 'src', 'preload_tab.i'), 'w').write('\n'.join(lines) + '\n')


def disk_order(ofs, what):
    """A packed file's place in the disk's order (user 2026-11-14: the attract's files together, the music,
    the fights', the code; no gaps): (group, ...). 0 the attract's (the title's sheet and file, the demo
    fights, the bio pages, the endings, then the HUD's and the fx sheets, the fights' too); 1 the music; 2
    the fights': the starter, the groans, then each fighter's (his stage before him, if he is its first: two
    fighters a stage) sheet, new frames, props and own sounds; 3 the code: each fighter's, the overlay's two
    halves (the image after them: build_adf)."""
    front = ['024_title.pi1', 'the title', 'the demo fights', 'bio pages', 'endings', '030_hud_portraits_font.pi1',
             '036_logo_knockdown_fx.pi1']
    for i, n in enumerate(front):
        if what.split(' (')[0] == n:
            return (0, i)
    music = ['the songs\' samples', 'steinway (song 2)', 'fight song 1', 'fight song 2, the ST\'s tune'] + list(SMP_NAMES)
    if what in music:
        return (1, music.index(what))
    if what in ('the fight overlay', 'the menus\' texts'):
        return (3, 99, what)
    m = re.match(r'(\w+)\.i\'s code$', what)
    if m:
        return (3, PL_CHARS.index(m.group(1)), what)
    if what == 'a fighter\'s code':                    # (build_overlay's first pass: the table's size)
        return (3, 50, what)
    if what.startswith('the round\'s starter'):
        return (2, -2, 0)
    if what == 'the hit cues\' sizes':                  # (any fight's, with extra RAM: beside the starter)
        return (2, -2, 1)
    if what.startswith('sounds '):
        if ofs < SND_OWN_TRACK * 0x1800:              # (the groans: any fight's)
            return (2, -1, ofs)
        return (2, (ofs - SND_OWN_TRACK * 0x1800) // 64 // 3, 3, ofs)
    for i, (track, folder, picture, sky, name) in enumerate(WIDE_STAGES):
        if what.startswith(picture) or what == f'{name}\'s animation':   # (its animation after it: its key)
            return (2, 0 if i == 5 else 1 + 2 * i, 0, ofs)
    for c, n in enumerate(PL_CHARS):
        if f'_{n}.pi1' in what:
            return (2, c, 1, ofs)
        if what == f'{n}\'s props':
            return (2, c, 2, ofs)
    sys.exit(f'{what}: no place in the disk\'s order (build.py disk_order)')


PACK_END = PACK_OFS                                    # (pack_files: the packed files' end, the image's place)
PACK_RAW = {}                                          # (pack_files: each old offset's bytes, for disk_check)


ST_DISK = False                                        # (main: --define ST, the Atari ST's disk)


def deflated(what):
    """The packed files deflated (user 2026-11-16, disk compression "Outside fights"): loaded outside the fights
    (the title's picture and code, the menus' texts, the bio pages, the demo fights' data), or with extra RAM only
    (the stages' animations); src/inflate.i unpacks ~20 KB a second on a stock 68000. The Atari ST's disk
    (user 2026-11-19: "Deflate some files", for the 1040's stage animations' room): also the files deflate saves
    the most of for the least unpacking (a sixth or more: the fighters' code and props, the fight's overlay;
    Maria's, Helga's, Miguel's and Sagan's new frames, a tenth: 17.8 KB in all; the first fight's load measured
    0.1 s longer, a fight with one of those four about a second)."""
    if ST_DISK and (what.endswith(".i's code") or what.endswith("'s props") or what in (
            'the fight overlay', '072_maria.pi1 (new frames)', '078_helga.pi1 (new frames)',
            '090_miguel.pi1 (new frames)', '126_sagan.pi1 (new frames)')):
        return True
    return what in ('024_title.pi1', 'the title', 'the demo fights', 'bio pages', "the menus' texts",
                    "the hit cues' sizes") or what.endswith("'s animation")


def pack_files(files, area=None):
    """The remaster (docs/memory_plan.md M3): each file packed (content/dz.py), one after the other from
    PACK_OFS in disk_order's order, to the byte; src/dz_table.i maps each old offset (what the game asks
    for) to its packed bytes (src/dz.i): old offset, packed at (longs), packed length, half the place its
    sector's start is read to from the destination (signed), unpacked length (words). A file not at a
    sector's start: the sector's bytes before it are read too, below its packed bytes, so its place from the
    destination is at least those (raised to them when its area is known and has the room; else the file
    starts a sector), and of their parity (the loader writes longs). A
    sheet is packed as at least the bytes load_pi1 reads (zeros after it, as on an unpacked disk). Packed
    results are cached by content (build/dz_cache, .dz2: the packer of 2026-11-14). The files outside the
    fights (DEFLATED: user 2026-11-16, disk compression "Outside fights") deflated instead (content/inflate.py,
    src/inflate.i; .df in the cache), their packed-at's bit 31 set (src/dz.i)."""
    global PACK_END
    PACK_RAW.clear()
    preload_tab(files)
    sys.path.insert(0, os.path.join(ROOT, 'content'))
    import dz
    import inflate
    import hashlib
    cache = os.path.join(ROOT, 'build', 'dz_cache')
    os.makedirs(cache, exist_ok=True)
    out, table, phys = [], [], PACK_OFS
    raw_total = packed_total = lost = 0
    deflated_n = [0, 0]                                # (the deflated files, and the bytes they save)
    if len({ofs for ofs, data, what in files}) != len(files):
        sys.exit('packed files: an old offset twice')
    def fit(ofs, data, what):                          # (a file's least place from its destination, its packed
        sheet = ofs % 0x1800 == 0 and what.split(' ')[0].endswith('.pi1')   # length, its room: as the loop below)
        if sheet and len(data) < SHEET_READ:
            data = data + bytes(SHEET_READ - len(data))
        defl = deflated(what)
        key = os.path.join(cache, hashlib.sha1(data).hexdigest() + ('.df' if defl else '.dz2'))
        if os.path.exists(key):
            packed = open(key, 'rb').read()
        else:
            packed = inflate.deflate(data) if defl else dz.pack(data)
            open(key, 'wb').write(packed)
        least = inflate.least(data, packed) if defl else len(data) + dz.margin(data, packed) - len(packed)
        return least, len(packed), BACK_SCREEN if sheet else area.get(ofs) if area else None

    def after(at, least, plen, room):                  # (where the next file starts: the loop's rule)
        phase = at & 511
        if least >= phase:
            at += (least - phase) & 1
        elif room is None or phase + plen > room:
            at += (-at) & 511
        return at + plen

    # The order: disk_order's groups as they are; within a group of up to 7 files (a fighter's, the music's, the
    # attract's) the order that ends lowest: a file that must start a sector (a sound: as large packed as not)
    # after one that ends near a sector's end (user 2026-11-17, the disk's layout: 4,819 bytes were lost so).
    order, at, i = [], PACK_OFS, 0
    ranked = sorted(files, key=lambda f: (disk_order(f[0], f[2]), f[0]))
    group = lambda f: (lambda k: k[:2] if k[0] == 2 else k[:1] if k[0] < 2 else k)(disk_order(f[0], f[2]))
    while i < len(ranked):
        j = i
        while j < len(ranked) and group(ranked[j]) == group(ranked[i]):
            j += 1
        run = ranked[i:j]
        info = [fit(*f) for f in run]

        def end(p, at=at, info=info):
            for k in p:
                at = after(at, *info[k])
            return at
        best = min(itertools.permutations(range(len(run))), key=lambda p: (end(p), p)) if 1 < len(run) <= 7 \
            else tuple(range(len(run)))
        order += [run[k] for k in best]
        at, i = end(best), j
    for ofs, data, what in order:
        sheet = ofs % 0x1800 == 0 and what.split(' ')[0].endswith('.pi1')
        if sheet and len(data) < SHEET_READ:
            data = data + bytes(SHEET_READ - len(data))
        defl = deflated(what)
        key = os.path.join(cache, hashlib.sha1(data).hexdigest() + ('.df' if defl else '.dz2'))
        if os.path.exists(key):
            packed = open(key, 'rb').read()
        elif defl:
            packed = inflate.deflate(data)
            open(key, 'wb').write(packed)
        else:
            packed = dz.pack(data)
            if dz.unpack(packed, len(data)) != data:
                sys.exit(f'{what}: packing does not round-trip')
            open(key, 'wb').write(packed)
        if defl:                                       # (its least place from the destination: inflate.least
            least = inflate.least(data, packed)        # checks the round trip)
            deflated_n[0] += 1
            deflated_n[1] += len(dz.pack(data)) - len(packed) if not os.path.exists(key[:-3] + '.dz2') \
                else len(open(key[:-3] + '.dz2', 'rb').read()) - len(packed)
        else:
            least = len(data) + dz.margin(data, packed) - len(packed)
        room = BACK_SCREEN if sheet else area.get(ofs) if area else None
        phase = phys & 511
        if least >= phase:                             # its sector's bytes before it fit below it: its place
            if (least - phase) & 1:                    # the least, what is read to an even address (a byte
                phys += 1                              # left before it if not)
                phase = phys & 511
            inofs = least
        elif room is not None and phase + len(packed) <= room:
            inofs = phase                              # (raised: its sector read to the destination itself)
        else:                                          # a sector's start (as every file before 2026-11-14)
            lost += (-phys) & 511
            phys += (-phys) & 511
            phase, inofs = 0, (least + 1) & ~1
        if sheet and inofs + len(packed) > BACK_SCREEN:
            sys.exit(f'{what}: does not unpack in place in a back screen ({inofs + len(packed)} bytes)')
        if area and ofs in area and inofs + len(packed) > area[ofs]:
            sys.exit(f'{what}: does not unpack in place inside its area ({inofs + len(packed)} of {area[ofs]} bytes)')
        to = inofs - phase                             # (where its sector's start is read to: even)
        if to & 1 or not (-65536 <= to < 65536 and len(packed) < 65536 and len(data) < 65536):
            sys.exit(f'{what}: {len(data)} bytes, {len(packed)} packed, read to {to} from its destination: not a '
                     f'word, or odd (src/dz.i)')
        PACK_RAW[ofs] = (data, what)
        table.append(f'\tdc.l\t${ofs:x},${phys | (0x80000000 if defl else 0):x}\t; {what}'
                     + (' (deflated)' if defl else '') + f'\n\tdc.w\t{len(packed)},{to // 2},{len(data)}')
        out.append((phys, packed, what + ' (packed)'))
        raw_total += len(data)
        packed_total += len(packed)
        phys += len(packed)
    PACK_END = phys
    open(os.path.join(ROOT, 'src', 'dz_table.i'), 'w').write('\n'.join(
        ['; dz_table.i - generated by build.py: the remaster\'s packed files (src/dz.i): old disk offset, packed',
         '; at; then packed length, half its place from the destination, unpacked length. Do not edit.', 'dz_table:']
        + table + ['\tdc.l\t-1']) + '\n')
    print(f'packed files (remaster): {raw_total} -> {packed_total} bytes, ${PACK_OFS:x}-${phys:x} on the disk, '
          f'{lost} lost to files that start a sector; {deflated_n[0]} deflated, {deflated_n[1]} bytes fewer than '
          f'packed')
    return out


def disk_check(disk, game, listing):
    """The remaster's disk, each packed file loaded as the game does (the assembled image's own table: src/dz.i
    dz_in, trackload.i disk_load_go's sectors, dz_out in place, byte by byte) into a memory of other bytes,
    against the file's bytes (pack_files); what is read never starts below the file's place without its
    sector's first bytes, on an even address. Prints the most read past a file's unpacked end."""
    at = symbol(listing, 'dz_table') - ORG
    seen, worst, low = set(), (0, ''), 0
    while True:
        old = struct.unpack('>I', game[at:at + 4])[0]
        if old == 0xFFFFFFFF:
            break
        phys, plen, half, ulen = struct.unpack('>IHhH', game[at + 4:at + 14])
        at += 14
        defl, phys = phys >> 31, phys & 0x7fffffff     # (deflated: src/inflate.i, as content/inflate.py)
        data, what = PACK_RAW[old]
        seen.add(old)
        dest = 0x1000
        mem = bytearray(b'\xa5' * (dest + ulen + 0x1000))
        ph = phys & 511
        a2 = dest + 2 * half
        src, d7 = a2 + ph, plen + ph
        if a2 < dest and ph or ulen != len(data):
            sys.exit(f'disk check: {what}: read to {a2 - dest} from its destination, {ph} bytes before it in its '
                     f'sector; {ulen} bytes unpacked ({len(data)})')
        low = min(low, a2 - dest)
        mem[a2:a2 + d7] = disk[phys - ph:phys - ph + d7]
        if a2 + d7 - dest - ulen > worst[0]:
            worst = (a2 + d7 - dest - ulen, what)
        i, o, end = src, dest, dest + ulen             # (dz_out)
        if defl:
            sys.path.insert(0, os.path.join(ROOT, 'content'))
            import inflate
            inflate.inflate(mem, src, dest, ulen)
            o = end
        while not defl:
            t = mem[i]
            i += 1
            n = t >> 4
            if n == 15:
                while True:
                    b = mem[i]
                    i += 1
                    n += b
                    if b != 255:
                        break
            for _ in range(n):
                mem[o] = mem[i]
                o += 1
                i += 1
            if o >= end:
                break
            off = mem[i] << 8 | mem[i + 1]
            i += 2
            n = t & 15
            if n == 15:
                while True:
                    b = mem[i]
                    i += 1
                    n += b
                    if b != 255:
                        break
            for _ in range(n + 3):
                mem[o] = mem[o - off]
                o += 1
        if bytes(mem[dest:end]) != data or o != end:
            sys.exit(f'disk check: {what}: not its bytes once loaded and unpacked')
    if seen != set(PACK_RAW):
        sys.exit('disk check: the image\'s table and the packed files differ')
    print(f'disk check (remaster): {len(seen)} packed files load as their bytes; the most read past an unpacked '
          f'end: {worst[0]} bytes ({worst[1]}), before a destination: {-low}')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--profile', choices=list(PROFILES) + ['all'], default='all')
    ap.add_argument('--out', help='output ADF (single profile only)')
    ap.add_argument('--original-merkeva', action='store_true')
    ap.add_argument('--check-original', action='store_true',
                    help='also verify src/hkm.s -DORIGINAL against orig_game_0800.bin')
    ap.add_argument('--start-enemy', type=int, choices=range(10))
    ap.add_argument('-v', '--verbose', action='store_true', help='print the disk layout')
    ap.add_argument('--replay', metavar='TRACE.BIN', help='test build: play a trace\'s inputs (needs TRACE)')
    ap.add_argument('--variant', action='append', default=[], metavar='NAME=DIR',
                    help='the remaster: a character\'s new frames from assets/frames_new/DIR where it has them '
                         '(e.g. helga=helga_robust; output name gets a suffix)')
    ap.add_argument('--define', action='append', default=[], metavar='SYMBOL',
                    help='extra assembler symbol for test builds (output name gets a suffix)')
    ap.add_argument('--plain-logo', action='store_true',
                    help='Tiertex\'s loading logo for every profile (the box\'s is U.S. Gold\'s artwork: the source '
                         'release has none and builds so; here the output name gets a suffix)')
    ap.add_argument('--platform', choices=('all', 'amiga', 'st'), default='all',
                    help='the Amiga\'s images (build/hkm_PROFILE.adf), the Atari ST\'s (build/hkm_remaster.st: the '
                         'remaster only, built by a run of this script with --define ST, then atari/build_st.py) or '
                         'both (the default; a test build\'s options: the Amiga\'s alone)')
    a = ap.parse_args()
    test = a.out or a.original_merkeva or a.check_original or a.start_enemy is not None or a.replay or a.variant \
        or a.define
    st_too = a.platform in ('all', 'st') and not test and a.profile in ('all', 'remaster')
    if a.platform == 'st':
        if not st_too:
            sys.exit('--platform st: the Atari ST has the remaster alone (--profile remaster or all), and no test '
                     'build\'s options')
        return st_image(a)
    global PLAIN_LOGO, ADF_SIZE, ES_OFS, PACK_OFS, ST_DISK
    if 'ST' in a.define:                               # the Atari ST's disk: 9 sectors a side (the end screens at
        ADF_SIZE = ST_DISK_SIZE                        # its end; FIGHT_SONGS: keys only, packed files, left)
        ES_OFS = ADF_SIZE - ES_DISK
        PACK_OFS = ST_PACK_OFS
        ST_DISK = True
    PLAIN_LOGO = a.plain_logo or not os.path.exists(os.path.join(ROOT, 'boot', 'logo_box.bin'))
    os.environ['HKM_FRAMES_VARIANT'] = ','.join(a.variant)  # (content/frames.py: the remaster's frames)
    os.makedirs(os.path.join(ROOT, 'build'), exist_ok=True)

    lint(os.path.join(ROOT, 'src'))
    text_check(os.path.join(ROOT, 'src'))
    boxes, corr = os.path.join(ROOT, 'src', 'boxes_data.i'), os.path.join(ROOT, 'content', 'boxes.txt')
    if os.path.getmtime(boxes) < os.path.getmtime(corr):
        sys.exit('src/boxes_data.i is older than content/boxes.txt: run model/boxes.py (see its usage) with '
                 'src/boxes_data.i as the last argument')
    if a.check_original:
        o = vasm(os.path.join(ROOT, 'src', 'hkm.s'), os.path.join(ROOT, 'build', 'orig.bin'), ['ORIGINAL'])
        ok = o == open(os.path.join(ROOT, 'orig_game_0800.bin'), 'rb').read()
        print('original image:', 'byte-identical' if ok else 'DIFFERS')
        if not ok:
            sys.exit(1)

    r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'bios.py'),
                        os.path.join(ROOT, 'content', 'bios.txt'), os.path.join(ROOT, 'orig_game_0800.bin'),
                        os.path.join(ROOT, 'assets', 'sheets', '030_hud_portraits_font.pi1'),
                        os.path.join(ROOT, 'assets', 'sheets'), os.path.join(ROOT, 'assets', 'fixed'),
                        os.path.join(ROOT, 'src', 'bios.i'), os.path.join(ROOT, 'build', 'bios_blob.i')],
                       capture_output=True, text=True)
    if r.returncode:                                   # bio pages (enhanced) from content/bios.txt: the
        sys.exit(r.stderr.strip() or r.stdout)         # records on the disk (content.i show_bio)
    vasm(os.path.join(ROOT, 'build', 'bios_blob.i'), os.path.join(ROOT, 'build', 'bios.bin'))
    r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'disclaimer.py'),
                        os.path.join(ROOT, 'content', 'disclaimer.txt'),
                        os.path.join(ROOT, 'assets', 'sheets', '030_hud_portraits_font.pi1'),
                        os.path.join(ROOT, 'src', 'disclaimer.i')], capture_output=True, text=True)
    if r.returncode:                                   # disclaimer page (enhanced)
        sys.exit(r.stderr.strip() or r.stdout)
    r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'disclaimer.py'),
                        os.path.join(ROOT, 'content', 'CREDITS.txt'),
                        os.path.join(ROOT, 'assets', 'sheets', '030_hud_portraits_font.pi1'),
                        os.path.join(ROOT, 'src', 'credits.i'), 'credits_text'], capture_output=True, text=True)
    if r.returncode:                                   # credits page (enhanced)
        sys.exit(r.stderr.strip() or r.stdout)
    r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'flags.py'),
                        os.path.join(ROOT, 'content', 'flags.txt'), os.path.join(ROOT, 'src', 'flags.i'),
                        os.path.join(ROOT, 'build', 'flags', 'preview.png')], capture_output=True, text=True)
    if r.returncode:                                   # flags (enhanced: select and pre-fight screens)
        sys.exit(r.stderr.strip() or r.stdout)
    r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'cues.py'),
                        os.path.join(ROOT, 'assets', 'frames_new', 'fx'), os.path.join(ROOT, 'src', 'fx_cue.i'),
                        '--sizes', os.path.join(ROOT, 'build', 'cue_sizes.bin')],   # (the hit cues' other sizes:
                       capture_output=True, text=True)                              # src/cue_size.i)
    if r.returncode:                                   # the remaster's hit cues (SPLASH: memory.i fx_pack)
        sys.exit(r.stderr.strip() or r.stdout)
    r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'song1.py'), os.path.join(ROOT, 'src', 'data'),
                        os.path.join(ROOT, 'build', 'song1_tracks.bin'), os.path.join(ROOT, 'build', 'song1_lead.bin')],
                       capture_output=True, text=True)
    if r.returncode:                                   # song 1 as tracks, the fights' lead (src/song1.i)
        sys.exit(r.stderr.strip() or r.stdout)
    r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'fight_variation.py'),
                        os.path.join(ROOT, 'build', 'song1_variation.ust'), '--game', os.path.join(ROOT, 'build')],
                       capture_output=True, text=True)
    if r.returncode:                                   # song 1 the variation (user 2026-11-13): its header, half
        sys.exit(r.stderr.strip() or r.stdout)         # tracks, new samples (src/song1.i, samples.i)
    r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'tune3_song.py'),
                        '--game', os.path.join(ROOT, 'build')], env=dict(os.environ, SET='fit', TAIL='cut'),
                       capture_output=True, text=True)   # (user 2026-11-17: tune3 in the rock tune's place)
    if not r.returncode:                               # (the pre-fight jingle's patterns: its remix, proposal B;
        r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'jingle_remix.py'), '--game',   # its
                            os.path.join(ROOT, 'build')], capture_output=True, text=True)   # chord tune3's: so tune3
    if not r.returncode:                               # still made) the second fight song since 2026-11-19: the
        r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'st_remix.py'), '--game',   # Atari ST
                            os.path.join(ROOT, 'build')], capture_output=True, text=True)   # original's own tune,
                                                       # remixed (content/st_remix.py): song_fight2.bin over tune3's
    if r.returncode:                                   # the second fight song, the rock tune on three channels
        sys.exit(r.stderr.strip() or r.stdout)         # (user 2026-11-14: in half the fights; fight_songs; the
                                                       # industrial one, fight_industrial.py, before it)
    if 'ST' in a.define:                               # (the Atari ST: the songs and sounds on its YM2149, the game's
        r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'ym_arrange.py'), '--tables',
                            os.path.join(ROOT, 'build')], env=dict(os.environ, SET='fit', TAIL='cut'),
                           capture_output=True, text=True)   # tables and the kernel's: build/ym_songs.i,
        if r.returncode:                               # build/st/ym_inst.i; atari/src/st_ym.i)
            sys.exit(r.stderr.strip() or r.stdout)
    snd_syms()                                         # each fight's sounds' tables (src/sfxload.i; after the songs:
                                                       # st_samples.i reads fight_variation.py's song1_samples.bin)
    sheets_av = os.path.join(ROOT, 'build', 'sheets')    # the remaster's new frames (step 7)
    os.makedirs(sheets_av, exist_ok=True)
    for cmd in ([os.path.join(ROOT, 'content', 'legs.py'), 'asm', os.path.join(ROOT, 'content', 'legs.txt'),
                 os.path.join(ROOT, 'build', 'sh_legs_tab.i')],   # (the near legs' table: src/sh_code.i's; till
                                                                  # 2026-11-15 a block in Shepski's frame 31)
                [os.path.join(ROOT, 'content', 'frames.py'), 'build', os.path.join(ROOT, 'orig_game_0800.bin'),
                 os.path.join(ROOT, 'assets', 'sheets'), os.path.join(ROOT, 'assets', 'fixed'),
                 os.path.join(ROOT, 'content', 'frames.txt'), os.path.join(ROOT, 'assets', 'frames_new'), sheets_av],
                [os.path.join(ROOT, 'model', 'boxes.py'), '--sheets', sheets_av, os.path.join(ROOT, 'orig_game_0800.bin'),
                 os.path.join(ROOT, 'assets', 'sheets'), os.path.join(ROOT, 'assets', 'fixed'),
                 os.path.join(ROOT, 'content', 'boxes.txt')],
                [os.path.join(ROOT, 'content', 'frames.py'), 'sheets', sheets_av,  # (reference PNGs: each one's
                 os.path.join(ROOT, 'assets', 'sheets_remaster')]):           # frames as the remaster has them)
        r = subprocess.run([sys.executable, '-I'] + cmd, capture_output=True, text=True)
        if r.returncode:
            sys.exit(r.stderr.strip() or r.stdout)
        if 'room left' in r.stdout:                      # (frames.py: each fighter's room, docs/memory_plan.md;
            print('\n'.join(l for l in r.stdout.strip().splitlines() if 'blanked' in l or 'room left' in l or 'used of each' in l))  # the blanking)
    r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'bios.py'),   # the remaster's bio
                        os.path.join(ROOT, 'content', 'bios.txt'), os.path.join(ROOT, 'orig_game_0800.bin'),   # pages:
                        os.path.join(ROOT, 'assets', 'sheets', '030_hud_portraits_font.pi1'),   # its frames
                        os.path.join(ROOT, 'assets', 'sheets'), os.path.join(ROOT, 'assets', 'fixed'),   # (sheets_av)
                        os.path.join(ROOT, 'build', 'bios_av_font.i'), os.path.join(ROOT, 'build', 'bios_av_blob.i'),
                        '--remaster', sheets_av], capture_output=True, text=True)
    if r.returncode:
        sys.exit(r.stderr.strip() or r.stdout)
    vasm(os.path.join(ROOT, 'build', 'bios_av_blob.i'), os.path.join(ROOT, 'build', 'bios_av.bin'))
    if 0x30200 + os.path.getsize(os.path.join(ROOT, 'build', 'bios_av.bin')) > 0x32000:
        sys.exit('the remaster\'s bio records reach their pages\' new pictures (content/bios.py BIO_XBUF)')
    r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'moves.py'),
                        os.path.join(ROOT, 'content', 'moves.txt'), os.path.join(ROOT, 'orig_game_0800.bin'),
                        os.path.join(ROOT, 'src', 'moves.i'), os.path.join(sheets_av, 'frames.txt')],
                       capture_output=True, text=True)
    if r.returncode:                                   # damage tables (enhanced gameplay)
        sys.exit(r.stderr.strip() or r.stdout)
    r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'defeats.py'),
                        os.path.join(ROOT, 'content', 'defeats.txt'), os.path.join(ROOT, 'orig_game_0800.bin'),
                        os.path.join(ROOT, 'assets', 'sheets', '030_hud_portraits_font.pi1'),
                        os.path.join(ROOT, 'src', 'defeats.i'), os.path.join(sheets_av, 'frames.txt')],
                       capture_output=True, text=True)
    if r.returncode:                                   # after-fight story pages (enhanced)
        sys.exit(r.stderr.strip() or r.stdout)
    r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'quotes.py'),
                        os.path.join(ROOT, 'content'), os.path.join(ROOT, 'orig_game_0800.bin'),
                        os.path.join(ROOT, 'assets', 'sheets', '030_hud_portraits_font.pi1'),
                        os.path.join(ROOT, 'src', 'quotes.i'), os.path.join(ROOT, 'build', 'endings.bin'),
                        os.path.join(sheets_av, 'frames.txt')],   # (the remaster's win poses: win_frame)
                       capture_output=True, text=True)
    if r.returncode:                                   # win quotes, story exchanges, endings (6f)
        sys.exit(r.stderr.strip() or r.stdout)
    r = subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'content', 'textpack.py')]
                       + [os.path.join(ROOT, 'src', n) for n in ('defeats.i', 'quotes.i', 'defeats_av.i', 'quotes_av.i')],
                       capture_output=True, text=True)
    if r.returncode:                                   # the remaster's: their lines packed (talk.i tx_*)
        sys.exit(r.stderr.strip() or r.stdout)
    print(r.stdout.strip())
    profiles = list(PROFILES) if a.profile == 'all' else [a.profile]
    if a.out and len(profiles) > 1:
        sys.exit('--out needs a single --profile')
    for p in profiles:
        suffix = ('' if a.start_enemy is None else f'_start{a.start_enemy}') + ''.join('_' + d.lower() for d in a.define) \
            + ('_replay' if a.replay else '') + ''.join('_' + v.split('=', 1)[1] for v in a.variant) \
            + ('_plainlogo' if a.plain_logo else '')
        out = a.out or os.path.join(ROOT, 'build', f'hkm_{p}{suffix}.adf')
        build_adf(p, out, a.start_enemy, a.original_merkeva, a.verbose, a.define, a.replay)
        if not (suffix.replace('_plainlogo', '') or a.original_merkeva):
            check_image(out)
    if st_too:
        st_image(a)


def st_image(a):
    """The Atari ST's disk (the remaster's conversion): this script again with --define ST (its own image of the
    game, build/hkm_remaster_st.adf: a step, not a disk to play), then atari/build_st.py --game (the ST's boot
    sector, kernel and loader around it: build/st/game.st), copied to build/hkm_remaster.st. Its bytes do not
    depend on the loading logo (the ST shows Tiertex's)."""
    print('the Atari ST\'s image (the remaster):', flush=True)
    for cmd in ([os.path.join(ROOT, 'build.py'), '--profile', 'remaster', '--define', 'ST', '--out',
                 os.path.join(ROOT, 'build', 'hkm_remaster_st.adf')] + (['-v'] if a.verbose else []),
                [os.path.join(ROOT, 'atari', 'build_st.py'), '--game']):
        if subprocess.run([sys.executable] + cmd).returncode:
            sys.exit(f'{os.path.relpath(cmd[0], ROOT)} failed (above)')
    out = os.path.join(ROOT, 'build', 'hkm_remaster.st')
    shutil.copyfile(os.path.join(ROOT, 'build', 'st', 'game.st'), out)
    print(f'{os.path.relpath(out, ROOT)}: the Atari ST\'s disk')
    check_image(out)


def check_image(path):
    """An ordinary build's image against release/images.txt (the source release's: what its builds must give)."""
    import hashlib
    listed = os.path.join(ROOT, 'release', 'images.txt')
    if not os.path.exists(listed):
        return
    h = hashlib.sha1(open(path, 'rb').read()).hexdigest()
    known = {l.split()[0] for l in open(listed) if l.strip() and not l.startswith('#')}
    print(f'  {"as release/images.txt lists it" if h in known else "NOT in release/images.txt"} ({h[:12]})')


main()
