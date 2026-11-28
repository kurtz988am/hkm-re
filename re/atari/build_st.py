#!/usr/bin/env python3
"""Builds the Atari ST disk image of the remaster's conversion (user 2026-11-18: a 520STFM, a double-sided drive,
a one-button joystick; what extra memory allows on a 1040STFM).

The image (build/st/game.st): a plain 720 KB disk as an emulator and a drive take it, 80 tracks of 2 sides of
9 sectors of 512 bytes, in the disk's own order (a track's side 0, then its side 1). Sector 0 is the boot sector
(src/boot.s, its words adding up to $1234: TOS runs it), the kernel follows from sector 1; no file system.

usage: build_st.py --game [TAG]   the game's own image (build.py --profile remaster --define ST: build/game_TAG.bin,
                            default remaster_st) started by src/boot2.s: build/st/game.st (emu/game_run.py)
       (from re/; vasm as the Amiga build's: tools/bin/vasmm68k_mot; build.py --platform st runs it. The first
       steps' test disks, --m0 to --m5, went in the cleanup of 2026-11-20: tag pre-cleanup)"""
import os
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
RE = os.path.dirname(HERE)
VASM = os.path.join(RE, '..', 'tools', 'bin', 'vasmm68k_mot')
OUT = os.path.join(RE, 'build', 'st')
TRACKS, SIDES, SPT, SECTOR = 80, 2, 9, 512
DISK = TRACKS * SIDES * SPT * SECTOR
KERNEL_AT = 0x40000                     # (clear of TOS's own memory while it still runs, and of the screen)


def vasm(src, out, defines=(), listing=None):
    cmd = [VASM, '-Fbin', '-m68000', '-no-opt', '-quiet', '-o', out] + (['-L', listing] if listing else []) \
        + [f'-D{d}' for d in defines] + [os.path.basename(src)]
    r = subprocess.run(cmd, cwd=os.path.dirname(src), capture_output=True, text=True)
    if r.returncode:
        sys.exit(f'vasm failed on {src}:\n{r.stdout}{r.stderr}')
    return open(out, 'rb').read()


def symbols(listing):
    """vasm's listing: {label: address}."""
    import re
    out = {}
    for line in open(listing, errors='replace'):
        m = re.match(r'^(\w+)\s+[AE]:([0-9A-F]+)\s*$', line)
        if m:
            out[m.group(1)] = int(m.group(2), 16)
    return out


def boot_sector(kernel_len, first=1, second=None):
    """first: the kernel's first sector, counted in the disk's order (a track's side 0, its side 1, the next
    track); 1: right after this one. second: (sectors in the first run, the second run's first sector): the
    kernel in two pieces of the disk."""
    sects = (kernel_len + SECTOR - 1) // SECTOR
    place = lambda n, k: [f'{n}_TRACK={k // (2 * SPT)}', f'{n}_SIDE={k // SPT % 2}', f'{n}_SECT={k % SPT + 1}']
    defs = [f'KERNEL_AT={KERNEL_AT}', f'SPT={SPT}'] + place('K', first)
    if second and sects > second[0]:
        defs += [f'KERNEL_SECTS={second[0]}', f'K2_SECTS={sects - second[0]}'] + place('K2', second[1])
    else:
        defs += [f'KERNEL_SECTS={sects}']
    b = bytearray(vasm(os.path.join(HERE, 'src', 'boot.s'), os.path.join(OUT, 'boot.bin'), defs))
    if len(b) != SECTOR:
        sys.exit(f'boot.s: {len(b)} bytes')
    s = sum(struct.unpack('>255H', b[:510])) & 0xFFFF
    b[510:512] = struct.pack('>H', (0x1234 - s) & 0xFFFF)
    assert sum(struct.unpack('>256H', b)) & 0xFFFF == 0x1234
    return bytes(b)


LOADER_AT = 0x70000                     # (loader.s: TOS's screen at $78000 above it, the packed image read to below it)
XRAM_AT, XRAM_END = 0x80000, 0xc0000     # (a 1040's: st_xram.s and its cache's pool, below ST_FINE's copies)
XS_CLEAN_ROOM = 0xbc00                    # (st_xram.s XS_CLEAN: the stage's 48,000 bytes, at the pool's end)


def game(tag='remaster_st'):
    """The game itself, as build.py --profile remaster --define ST makes it: its disk (build/hkm_TAG.adf) with the
    ST's boot sector in the Amiga's bootblock's place, the loader (loader.s) after it (sectors 1-3: the packed
    files from build.py ST_PACK_OFS on), the packed image where build/game_TAG.where says, with the kernel (boot2.s,
    assembled at its room in the image: src/samples.i ST_BASE, zeros there) put into it and the image packed again
    (the free piece after it, up to the end screens' pictures, takes the larger image), every file where the game
    asks for it. The disk: 720 KB, 9 sectors a side, 80 tracks (737,280 bytes, build.py ST_DISK_SIZE: user
    2026-11-19; the files the ST never reads are not on it)."""
    global KERNEL_AT, SPT, DISK
    sys.path.insert(0, os.path.join(RE, 'content'))
    import dz
    adf = bytearray(open(os.path.join(RE, 'build', f'hkm_{tag}.adf'), 'rb').read())
    at, plen, ulen, free_end = (int(v) for v in open(os.path.join(RE, 'build', f'game_{tag}.where')).read().split())
    SPT, DISK = 9, len(adf)
    if DISK != TRACKS * SIDES * SPT * SECTOR:
        sys.exit(f'build/hkm_{tag}.adf: {DISK} bytes, not the ST\'s 9 sectors a side (build.py --define ST)')
    gsym = symbols(os.path.join(RE, 'build', f'game_{tag}.lst'))   # (the game's places the platform reads)
    kdefs = [f'KERNEL_AT={gsym["ST_BASE"]}', f'FD_SPT={SPT}', f'BOB_X={gsym["bob_x"]}', f'ST_SCR={gsym["ST_SCR"]}',
             f'DM_TABLES={gsym["ST_SAMPLE"]}', f'DM_TABLES_END={gsym["FX_DIR"]}', f'XRAM_AT={XRAM_AT}',
             f'GAME_MODE={gsym["game_mode"]}'] \
        + [d for d in os.environ.get('ST_DEFS', '').split() if d]   # (src/starter.i ST_DMT, ST_DMT_END: those,
                                                                     # the listing having only what is used)
    klst = os.path.join(OUT, 'boot2.lst')
    vasm(os.path.join(HERE, 'src', 'boot2.s'), os.path.join(OUT, 'boot2.bin'), kdefs + ['XR_LEN=4'], klst)
    ksym = symbols(klst)
    # a 1040's extra memory's code (st_xram.s: the picture cache), assembled at XRAM_AT with the kernel's places;
    # its bytes in the image where the ST's screen will be, copied up by the kernel on a 1040 (boot2.s xr_on)
    # (and the stage animations', clouds' and fliers' code: the game's places it reads; the stage's clean copy at
    # POOL_END, the pool shortened by its 48,000 bytes)
    xr = vasm(os.path.join(HERE, 'src', 'st_xram.s'), os.path.join(OUT, 'st_xram.bin'),
              [f'XRAM_AT={XRAM_AT}', f'POOL_END={XRAM_END - XS_CLEAN_ROOM}', f'TL_MFMBUF={gsym["TL_MFMBUF"]}',
               f'TL_MFMLEN={0x3400}', f'BOB_X={gsym["bob_x"]}', f'ALT_AT={gsym["ST_ALT"]}']
              + [f'{n.upper()}={ksym[n]}' for n in
                 ('dm_locate', 'dm_sm', 'dm_flush_row', 'dm_static', 'dm_armed', 'fd_count', 'dm_m', 'scr_plain',
                  'dm_valid', 'dm_bs')]
              + [f'{n}={ksym[n]}' for n in ('DB_R', 'DB_N', 'DB_SRC', 'DB_ST', 'DB_RNG', 'DB_SMD', 'DM_BUF', 'DB_SLOT',
                                            'DM_SLOT', 'DM_SLOTS', 'DB_ALT', 'DB_BK', 'DM_BAND', 'DM_BANDS')]
              + [f'{n.upper()}={gsym[n]}' for n in
                 ('view_x', 'fx_par', 'par_now', 'flat_band', 'sky_state', 'sky_dim', 'sky_have', 'vbl_count')]
              + [f'{n}={gsym[n]}' for n in ('WIDE_PIX', 'SKY_AT')]
              + [f'FX_FINE={gsym["fx_fine"]}', f'SKY_ROWS={gsym["sky_rows"]}', f'FINE_AT={gsym["ST_FINE"]}',
                 f'KERNEL_AT={gsym["ST_BASE"]}']
              + [d for d in os.environ.get('ST_DEFS', '').split() if d],   # (test builds: XS_VERIFY)
              os.path.join(OUT, 'st_xram.lst'))
    if len(xr) > 32000:
        sys.exit(f'st_xram.s: {len(xr)} bytes, more than the ST\'s screen\'s 32,000 it travels in')
    kernel = vasm(os.path.join(HERE, 'src', 'boot2.s'), os.path.join(OUT, 'boot2.bin'), kdefs + [f'XR_LEN={len(xr)}'], klst)
    if {k: v for k, v in symbols(klst).items() if k != 'XR_LEN'} != {k: v for k, v in ksym.items() if k != 'XR_LEN'}:
        sys.exit('boot2.s: its places moved with XR_LEN')
    if len(kernel) > gsym['ST_KROOM']:
        sys.exit(f'the kernel (boot2.s, {len(kernel)} bytes) is larger than its room (src/st_abi.i ST_KROOM, '
                 f'{gsym["ST_KROOM"]})')
    if at % SECTOR:
        sys.exit('the image is not on a sector')
    image = bytearray(dz.unpack(bytes(adf[at:at + plen]), ulen))   # the kernel into the image, packed again
    k = gsym['ST_BASE'] - 0x800
    if any(image[k:k + len(kernel)]):
        sys.exit('the kernel\'s room in the image is not empty')
    image[k:k + len(kernel)] = kernel
    x = gsym['ST_SCR'] - 0x800                         # (st_xram.s where the screen will be)
    if any(image[x:x + len(xr)]):
        sys.exit('the ST\'s screen\'s place in the image is not empty')
    image[x:x + len(xr)] = xr
    packed = dz.pack(bytes(image))
    if dz.unpack(packed, ulen) != bytes(image):
        sys.exit('the image with the kernel: packing does not round-trip')
    if at + len(packed) > free_end or any(adf[at + plen:free_end]):
        sys.exit(f'the image with the kernel ({len(packed)} bytes packed) does not fit before the end screens\' '
                 f'pictures (${free_end:x}): {at + len(packed) - free_end} bytes over')
    sects = (len(packed) + SECTOR - 1) // SECTOR
    packed_at = LOADER_AT - sects * SECTOR             # (the packed image read to just below the loader: clear of
    if packed_at < 0x800 + ulen:                       # what it unpacks to)
        sys.exit('the packed image would be read over what it unpacks to')
    adf[at:at + len(packed)] = packed
    KERNEL_AT = LOADER_AT
    loader = vasm(os.path.join(HERE, 'src', 'loader.s'), os.path.join(OUT, 'loader.bin'),
                  [f'LOADER_AT={LOADER_AT}', f'PACKED_AT={packed_at}', f'IMAGE_SECT={at // SECTOR}',
                   f'IMAGE_SECTS={sects}', f'IMAGE_ULEN={ulen}', f'FD_SPT={SPT}',
                   f'ST_BASE={gsym["ST_BASE"]}'],
                  os.path.join(OUT, 'loader.lst'))
    pack_ofs = next(i for i in range(0x400, len(adf)) if adf[i])    # (the packed files' first byte, past the
    room = pack_ofs - SECTOR                                         # Amiga's bootblock: build.py ST_PACK_OFS)
    if len(loader) > room:
        sys.exit(f'the loader ({len(loader)} bytes) does not fit before the packed files ({room} bytes)')
    adf[:pack_ofs] = bytes(pack_ofs)
    adf[:SECTOR] = boot_sector(len(loader), 1)
    adf[SECTOR:SECTOR + len(loader)] = loader
    path = os.path.join(OUT, 'game.st')
    open(path, 'wb').write(adf)
    print(f'{os.path.relpath(path, RE)}: {tag}\'s disk, {SPT} sectors a side; the loader {len(loader)} bytes of '
          f'{room} at ${LOADER_AT:x}; the kernel {len(kernel)} bytes of {gsym["ST_KROOM"]} at ${gsym["ST_BASE"]:x}, in '
          f'the image: {len(packed)} bytes packed at ${at:x} ({len(packed) - plen} more), '
          f'{free_end - at - len(packed)} bytes free after it')
    return path


def main():
    os.makedirs(OUT, exist_ok=True)
    if sys.argv[1:2] == ['--game']:
        return game(*sys.argv[2:3])
    sys.exit(__doc__)


if __name__ == '__main__':
    main()
