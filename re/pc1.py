#!/usr/bin/env python3
"""Degas Elite compressed (.PC1) -> uncompressed (.PI1) converter.

usage: pc1.py IN.PC1 OUT.PI1

PC1: res word (bit 15 set = compressed), 16-colour palette, then for each of the
200 lines and each of the 4 planes, 40 bytes PackBits-compressed, then 32 bytes of
colour-cycling data. PI1 stores the pixels in ST screen order (4 plane words
interleaved per 16 pixels), so the planes are re-interleaved.
"""
import sys


def unpackbits(src, pos, n):
    out = bytearray()
    while len(out) < n:
        c = src[pos]
        pos += 1
        if c < 128:
            out += src[pos:pos + c + 1]
            pos += c + 1
        elif c > 128:
            out += bytes([src[pos]]) * (257 - c)
            pos += 1
    return bytes(out), pos


def pc1_to_pi1(pc1):
    res = (pc1[0] << 8 | pc1[1]) & 0x7FFF
    pal = pc1[2:34]
    # PackBits runs may cross plane and line boundaries, so decode the whole bitmap at once.
    planes, pos = unpackbits(pc1, 34, 200 * 4 * 40)
    planes = planes[:200 * 160]
    pix = bytearray()
    for y in range(200):
        line = planes[y * 160:(y + 1) * 160]
        for g in range(20):
            for p in range(4):
                pix += line[p * 40 + g * 2:p * 40 + g * 2 + 2]
    tail = pc1[pos:pos + 32].ljust(32, b'\0')
    return bytes([res >> 8, res & 0xFF]) + pal + bytes(pix) + tail


if __name__ == '__main__':
    open(sys.argv[2], 'wb').write(pc1_to_pi1(open(sys.argv[1], 'rb').read()))
