#!/usr/bin/env python3
"""Convert a Pasti .stx Atari ST disk image to a flat .st sector image.

usage: stx2st.py IN.stx OUT.st

Writes tracks in .st order (track 0 side 0, track 0 side 1, track 1 side 0, ...),
sectors 1..N. Reports anything non-standard (missing/odd sectors, fuzzy bytes,
sector size != 512), which is where copy protection lives.
"""
import struct
import sys


def main():
    raw = open(sys.argv[1], 'rb').read()
    assert raw[:4] == b'RSY\0', 'not a Pasti image'
    ntracks = raw[10]
    pos, tracks = 16, {}
    for _ in range(ntracks):
        size, fuzzy, nsec, flags, tlen, tnum, ttype = struct.unpack_from('<IIHHHBB', raw, pos)
        rec = raw[pos:pos + size]
        cyl, side = tnum & 0x7F, tnum >> 7
        sectors = {}
        if flags & 0x01:                                    # sector descriptors present
            descs = [struct.unpack_from('<IHHBBBBHBB', rec, 16 + 16 * i) for i in range(nsec)]
            data_start = 16 + 16 * nsec + fuzzy
            for off, bitpos, rtime, it, isd, isec, isz, crc, fdc, _r in descs:
                n = 128 << isz
                if fdc & 0x10:                              # record not found
                    print(f'cyl {cyl} side {side}: sector {isec} RNF')
                    continue
                sectors[isec] = rec[data_start + off:data_start + off + n]
                if n != 512 or it != cyl:
                    print(f'cyl {cyl} side {side}: odd sector id trk {it} sec {isec} size {n}')
            if fuzzy:
                print(f'cyl {cyl} side {side}: {fuzzy} fuzzy bytes')
        else:                                               # plain 512-byte sectors
            for i in range(nsec):
                sectors[i + 1] = rec[16 + 512 * i:16 + 512 * (i + 1)]
        tracks[(cyl, side)] = sectors
        pos += size
    cyls = max(c for c, s in tracks) + 1
    sides = max(s for c, s in tracks) + 1
    spt = max(len(v) for v in tracks.values())
    out = bytearray()
    for c in range(cyls):
        for s in range(sides):
            sec = tracks.get((c, s), {})
            for n in range(1, spt + 1):
                out += sec.get(n, bytes(512))[:512].ljust(512, b'\0')
    open(sys.argv[2], 'wb').write(out)
    print(f'{cyls} cylinders, {sides} side(s), {spt} sectors/track -> {len(out)} bytes')


main()
