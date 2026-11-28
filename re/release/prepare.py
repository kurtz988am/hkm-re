#!/usr/bin/env python3
"""Readies a fresh copy of the source release for build.py: what it needs of the original game, taken from the
images you drop in (release/extract.py), then what is made from them.

  1. the tools checked: Python 3, capstone 5.0.7 (rdis.py: the base it disassembles must be the one the patch
     was made against), Pillow, numpy, vasm (tools/bin/vasmm68k_mot: tools/README.md)
  2. the originals extracted and checked (release/extract.py DROPDIR: the Amiga's game, the Atari ST's disks 1
     and 2: the ST original's tunes, Merkeva's sheet whole)
  3. the pictures made from Tiertex's: the hit cues in his lettering (assets/kit/fx/cue_words.py) and at two
     more sizes (cue_sizes.py, with the hand edits kept as patches: cue_patch.py), the title pictures (their
     credits strip, Tiertex's and GO!'s logos and the copyright line, from your 024_title: content/title_strip.py
     apply on assets/kit/title/title_*.patch.png), Franz's bottle (his two
     frames on the fx sheet), Franz's pointing picture (his punch's own, cut from his sheet)
  4. the base disassembly (rdis.py --asm, src/labels.txt) and src/hkm.s from it (release/hkm.patch)
  5. src/boxes_data.i dated after content/boxes.txt (build.py checks the order; a checkout dates files as it
     pleases)
  6. a loading logo of your own, if DROPDIR has one (bootlogo.png / .iff / .bmp): boot/logo.py makes
     boot/logo_box.bin / .i of it, and build.py then shows it (enhanced and up) in place of Tiertex's.
     bootlogo.png: an indexed PNG of at most 8 colours, at most 100 rows (wider than 128 pixels: its right
     columns left out); bootlogo.iff: an ILBM of 3 bitplanes, 100 rows, at most 128 pixels wide; bootlogo.bmp:
     a 32-bit BMP of the box's logo, as logo.py takes it. Without one, every profile has Tiertex's logo (the
     remaster's as a logo file of its own, made by build.py: its bootblock has no room for it).

usage: python3 re/release/prepare.py DROPDIR   (from the repository's root), then: python3 re/build.py (the Amiga's
                                       re/build/hkm_PROFILE.adf, the Atari ST's re/build/hkm_remaster.st;
                                       --platform amiga or st: one of them)
       release/prepare.py --check      the tools only"""
import os
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
RE = os.path.dirname(HERE)
ROOT = os.path.dirname(RE)
VASM = os.path.join(ROOT, 'tools', 'bin', 'vasmm68k_mot')
CAPSTONE = '5.0.7'
BOTTLE = [((0, 170, 16, 186), 'bottle1.png'), ((16, 170, 32, 186), 'bottle2.png')]   # (fx frames 4, 5)
POINT = ((144, 0, 240, 96), 'point.png')              # (Franz's frame 14 on his sheet: his punch, shown for his
                                                      # jump kick too, content/frames.txt [FRANZ] 3)


def die(msg):
    sys.exit(f'prepare: {msg}')


def check_tools():
    if sys.version_info < (3, 8):
        die('Python 3.8 or newer needed')
    try:
        import capstone
    except ImportError:
        die(f'capstone missing: pip install capstone=={CAPSTONE}')
    if capstone.__version__ != CAPSTONE:
        die(f'capstone {capstone.__version__}: the patch needs {CAPSTONE} exactly (pip install capstone=={CAPSTONE})')
    try:
        import PIL
    except ImportError:
        die('Pillow missing: pip install Pillow')
    try:
        import numpy
    except ImportError:
        die('numpy missing: pip install numpy')
    if not os.access(VASM, os.X_OK):
        die(f'{VASM} missing: build vasm as tools/README.md says')
    print(f'tools: Python {sys.version.split()[0]}, capstone {capstone.__version__}, Pillow {PIL.__version__}, '
          f'numpy {numpy.__version__}, vasm')


def run(*args):
    r = subprocess.run([sys.executable] + list(args))
    if r.returncode:
        die(f'{os.path.relpath(args[0], RE)} failed')


def pictures():
    from PIL import Image
    fx_kit = os.path.join(RE, 'assets', 'kit', 'fx')
    run(os.path.join(fx_kit, 'cue_words.py'))
    run(os.path.join(fx_kit, 'cue_sizes.py'), '--force')   # (the cues by strength, then the hand edits of them:
    run(os.path.join(fx_kit, 'cue_patch.py'), 'apply')     # their changed pixels, cue_*.patch.png)
    run(os.path.join(RE, 'content', 'title_strip.py'), 'apply', '--force')   # (the titles: their patches, the
                                                                             # credits strip from 024_title)
    fx = Image.open(os.path.join(RE, 'assets', 'sheets', '036_logo_knockdown_fx.png'))
    for box, name in BOTTLE:
        fx.crop(box).save(os.path.join(RE, 'assets', 'frames_new', 'franz', 'props', name))
    box, name = POINT
    Image.open(os.path.join(RE, 'assets', 'sheets', '114_franz.png')).crop(box).save(
        os.path.join(RE, 'assets', 'frames_new', 'franz', name))
    print('pictures: the cues, the titles\' credits strip, the bottle, Franz\'s point')


def main():
    if sys.argv[1:] == ['--check']:
        return check_tools()
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    if os.path.exists(os.path.join(RE, 'NOTES.md')):
        die('this is the source tree, not a release (it has its own originals and logo): run it in a release')
    check_tools()
    run(os.path.join(HERE, 'extract.py'), sys.argv[1], RE)
    pictures()
    base = os.path.join(RE, 'build', 'release', 'base')
    shutil.rmtree(base, ignore_errors=True)
    os.makedirs(base)
    run(os.path.join(RE, 'rdis.py'), os.path.join(RE, 'orig_game_0800.bin'), '0x800', os.path.join(base, 'hkm.s'),
        '--labels', os.path.join(RE, 'src', 'labels.txt'), '--asm')
    run(os.path.join(HERE, 'hkmpatch.py'), 'apply', os.path.join(base, 'hkm.s'), os.path.join(HERE, 'hkm.patch'),
        os.path.join(RE, 'src', 'hkm.s'))
    os.utime(os.path.join(RE, 'src', 'boxes_data.i'))
    boot_logo(sys.argv[1])
    print(f'ready: python3 {os.path.relpath(os.path.join(RE, "build.py"))}   (both platforms; --platform amiga or '
          '--platform st for one)')


def boot_logo(drop):
    """DROPDIR's bootlogo.* (if any) -> boot/logo_box.bin / .i; none: theirs removed (Tiertex's logo)."""
    import struct
    out = [os.path.join(RE, 'boot', 'logo_box.bin'), os.path.join(RE, 'boot', 'logo_box.i')]
    art = next((os.path.join(drop, n) for n in sorted(os.listdir(drop))
                if n.lower() in ('bootlogo.png', 'bootlogo.iff', 'bootlogo.ilbm', 'bootlogo.bmp')), None)
    if art is None:
        for f in out:
            if os.path.exists(f):
                os.remove(f)
        print('loading logo: Tiertex\'s (no bootlogo.* dropped in)')
        return
    extra = []
    if art.lower().endswith('.png'):
        d = open(art, 'rb').read(24)
        width = struct.unpack('>I', d[16:20])[0] if d[:8] == b'\x89PNG\r\n\x1a\n' else 0
        if width > 128:
            extra = ['--trim-right', str(width - 128)]
    run(os.path.join(RE, 'boot', 'logo.py'), art, out[0], out[1], *extra)
    print(f'loading logo: {os.path.basename(art)}')


if __name__ == '__main__':
    main()
