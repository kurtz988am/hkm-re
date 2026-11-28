#!/usr/bin/env python3
"""Everything the build needs from the original game, taken from the images a user drops in, each file checked
against release/originals.txt (hashes only: no data of the game's in the release).

The images (any names, anywhere under DROPDIR), told apart by size and by the game image inside them:
  - Amiga, one of: a WHDLoad install's Disk.1 (made by its installer from an original disk; an IPF of the
    original goes through that installer in an emulator first), or an ADF with the game's tracks at N * $1800
    (as the cracked releases have it: its loader, $3E4A-$4149, its own, which no build uses)
  - Atari ST disks 1 and 2 (Pasti .stx or flat .st): disk 1's AUTO/GAME.PRG (the ST original's in-fight tune,
    which the remaster's second fight song remixes: atari/orig/st_music.py reads its notes), disk 2's
    MERKAVA.PC1 (the rows the Amiga's Merkeva sheet lost)

What it writes under OUT (the tree's re/ folder; default the one this script is in):
  orig_game_0800.bin           the game image ($800-$22AE0)
  src/data/ADDR.bin            the parts of it the source includes as data (release/originals.txt: their
                               addresses and lengths)
  assets/sheets/NNN_NAME.pi1   the picture sheets (and their .png: extract_degas.py)
  assets/fixed/132_merkeva.pi1 Merkeva's sheet whole: the Amiga's rows 0-153, the ST's 154-199
  boot/logo.bin                the bootblock's "HKM" logo
  assets/music/hkmone.ust,     the game's tunes as Soundtracker modules (extract_music.py: the remaster's
  hkmtwo.ust, hkmthree.ust     remixes are written on them, the Atari ST's YM arrangements made from them)
  orig_st_game.prg             the Atari ST original's AUTO/GAME.PRG (disk 1)

usage: release/extract.py DROPDIR [OUT]      extract, then check every file
       release/extract.py --manifest         write release/originals.txt from the files in this tree
(Python 3 with Pillow: extract_degas.py writes the sheets' .png)"""
import hashlib
import os
import struct
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
RE = os.path.dirname(HERE)
MANIFEST = os.path.join(HERE, 'originals.txt')
GAME_LEN = 0x22AE0 - 0x800
CRACK_LOADER = (0x3E4A - 0x800, 0x414A - 0x800)        # the bytes a cracked ADF changed (the loader)
ADF_LEN, DISK1_MIN = 901120, 835072
LOGO_AT = {'disk1': 0x328, 'adf': 0xDB52C}
LOGO_LEN = 192
LOADER_FILES = ('orig_game_0800.bin', 'src/data/003e44.bin')   # (a crack's loader in them: the reassembly's only)
MERKEVA_TRACK, PI1_LEN, ST_ROW = 132, 32066, 154


def sha1(b):
    return hashlib.sha1(b).hexdigest()


def masked(game):
    a, b = CRACK_LOADER
    return game[:a] + bytes(b - a) + game[b:]


def read_manifest():
    m = {'files': {}, 'data': []}
    for line in open(MANIFEST):
        t = line.split('#', 1)[0].split()
        if not t:
            continue
        if t[0] == 'game':
            m['game'], m['game_masked'] = t[1], t[2]
        elif t[0] == 'data':
            m['data'].append((int(t[1], 16), int(t[2])))
        elif t[0] == 'file':
            m['files'][t[2]] = t[1]
    return m


def write_manifest():
    game = open(os.path.join(RE, 'orig_game_0800.bin'), 'rb').read()
    lines = ['# release/originals.txt - written by release/extract.py --manifest: what the build takes from the',
             '# original game, as hashes (SHA-1) and places; no data of the game\'s.',
             '# game FULL MASKED: the game image, whole (WHDLoad Disk.1) and with the loader a crack changes zeroed',
             f'game {sha1(game)} {sha1(masked(game))}',
             '# data ADDR LENGTH: a part of the game image the source includes (src/data/ADDR.bin)']
    files = ['orig_game_0800.bin', 'boot/logo.bin', 'assets/fixed/132_merkeva.pi1', 'assets/music/hkmone.ust',
             'assets/music/hkmtwo.ust', 'assets/music/hkmthree.ust', 'orig_st_game.prg']
    for f in sorted(os.listdir(os.path.join(RE, 'src', 'data'))):
        lines.append(f'data {f[:6]} {os.path.getsize(os.path.join(RE, "src", "data", f))}')
        files.append(f'src/data/{f}')
    files += [f'assets/sheets/{f}' for f in sorted(os.listdir(os.path.join(RE, 'assets', 'sheets'))) if f.endswith('.pi1')]
    lines.append('# file SHA1 PATH: each file written, as the build expects it (the game image: from Disk.1)')
    for f in files:
        lines.append(f'file {sha1(open(os.path.join(RE, f), "rb").read())} {f}')
    open(MANIFEST, 'w').write('\n'.join(lines) + '\n')
    print(f'{MANIFEST}: {len(files)} files')


def find_sources(drop, m):
    """(amiga: (kind, ADF-layout bytes, game image)), st: [paths]."""
    amiga, st = None, []
    for top, _dirs, names in os.walk(drop):
        for n in sorted(names):
            p = os.path.join(top, n)
            low = n.lower()
            if low.endswith(('.stx', '.st')):
                st.append(p)
                continue
            size = os.path.getsize(p)
            if size not in (ADF_LEN,) and not DISK1_MIN <= size < ADF_LEN:
                continue
            d = open(p, 'rb').read()
            for kind, at, layout in (('adf', 0x1800, lambda d: d), ('disk1', 0x1600, lambda d: bytes(0x200) + d)):
                game = d[at:at + GAME_LEN]
                if len(game) == GAME_LEN and sha1(masked(game)) == m['game_masked']:
                    lay = layout(d)
                    lay += bytes(max(0, ADF_LEN - len(lay)))
                    if amiga is None or (kind == 'disk1' and amiga[0] != 'disk1'):   # (Disk.1: the loader whole)
                        amiga = (kind, lay, game, p, d)
    return amiga, st


def run(*args):
    r = subprocess.run([sys.executable, '-I'] + list(args), capture_output=True, text=True)
    if r.returncode:
        sys.exit(f'{os.path.basename(args[0])}: {r.stderr.strip() or r.stdout.strip()}')


def st_files(paths, tmp):
    """From whichever ST disks hold them: {'MERKAVA.PC1': the sheet as a PI1, 'GAME.PRG': AUTO/GAME.PRG}."""
    got = {}
    for i, p in enumerate(paths):
        flat = p
        if p.lower().endswith('.stx'):
            flat = os.path.join(tmp, f'st{i}.st')
            run(os.path.join(RE, 'stx2st.py'), p, flat)
        out = os.path.join(tmp, f'st{i}')
        run(os.path.join(RE, 'fat12.py'), flat, out)
        for top, _d, names in os.walk(out):
            for n in names:
                if n.upper() == 'MERKAVA.PC1' and 'MERKAVA.PC1' not in got:
                    pi1 = os.path.join(tmp, 'merkava.pi1')
                    run(os.path.join(RE, 'pc1.py'), os.path.join(top, n), pi1)
                    got['MERKAVA.PC1'] = open(pi1, 'rb').read()
                elif n.upper() == 'GAME.PRG' and os.path.basename(top).upper() == 'AUTO' and 'GAME.PRG' not in got:
                    got['GAME.PRG'] = open(os.path.join(top, n), 'rb').read()
    return got


def main():
    if sys.argv[1:] == ['--manifest']:
        return write_manifest()
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    drop = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else RE
    m = read_manifest()
    amiga, st = find_sources(drop, m)
    if not amiga:
        sys.exit(f'{drop}: no Amiga image of the game (a WHDLoad Disk.1 or an ADF; see the usage)')
    kind, lay, game, path, raw = amiga
    print(f'Amiga: {path} ({"WHDLoad Disk.1" if kind == "disk1" else "ADF"})')
    whole = sha1(game) == m['game']
    if not whole:
        print('  its loader is not the original\'s (a cracked image): fine for every profile, not for the '
              'reassembly check (build.py --check-original)')
    w = lambda rel, data: (os.makedirs(os.path.dirname(os.path.join(out, rel)) or '.', exist_ok=True),
                           open(os.path.join(out, rel), 'wb').write(data))
    w('orig_game_0800.bin', game)
    for addr, n in m['data']:
        w(f'src/data/{addr:06x}.bin', game[addr - 0x800:addr - 0x800 + n])
    w('boot/logo.bin', raw[LOGO_AT[kind]:LOGO_AT[kind] + LOGO_LEN])
    run(os.path.join(RE, 'extract_music.py'), os.path.join(out, 'orig_game_0800.bin'), os.path.join(out, 'assets', 'music'))
    with tempfile.TemporaryDirectory() as tmp:
        adf = os.path.join(tmp, 'layout.adf')
        open(adf, 'wb').write(lay)
        run(os.path.join(RE, 'extract_degas.py'), adf, os.path.join(out, 'assets', 'sheets'))
        st_got = st_files(st, tmp)
    if 'MERKAVA.PC1' not in st_got:
        sys.exit('no Atari ST disk with MERKAVA.PC1 (disk 2): Merkeva\'s sheet cannot be completed')
    if 'GAME.PRG' not in st_got:
        sys.exit('no Atari ST disk with AUTO/GAME.PRG (disk 1): the remaster\'s second fight tune is the ST '
                 'original\'s, remixed from its notes')
    print('Atari ST: ' + ', '.join(sorted(os.path.basename(p) for p in st)))
    w('orig_st_game.prg', st_got['GAME.PRG'])
    st_pi1 = st_got['MERKAVA.PC1']
    am = open(os.path.join(out, 'assets', 'sheets', '132_merkeva.pi1'), 'rb').read()
    o = 34 + ST_ROW * 160
    w('assets/fixed/132_merkeva.pi1', am[:o] + st_pi1[o:34 + 32000] + am[34 + 32000:])
    bad = 0
    for rel, h in m['files'].items():
        got = sha1(open(os.path.join(out, rel), 'rb').read())
        if got != h and not (rel in LOADER_FILES and not whole):
            print(f'  {rel}: not as expected ({got[:12]}, the manifest {h[:12]})')
            bad += 1
    print(f'{len(m["files"]) - bad} of {len(m["files"])} files as expected' + ('' if whole else
          ' (the game image\'s loader aside)'))
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
