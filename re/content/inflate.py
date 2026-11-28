#!/usr/bin/env python3
"""Deflate for the remaster's packed files outside the fights (user 2026-11-16: "Outside fights": the title's
picture and code, the menus' texts, the bio pages, the demo fights' data, the stages' animations): zlib's raw
deflate (level 9), unpacked in place by src/inflate.i (a port of zlib's puff.c, as src/endscr.i's), which reads
its input a byte at a time exactly as this module's inflate does: es_bits fetches bytes while it holds fewer
bits than asked, the decoder one when it holds none, a stored block its 4 header bytes and its bytes.

deflate(data) -> the raw stream; inflate(mem, i, o, n, trace=None) -> mem[o:o+n] unpacked from the stream at
mem[i] (in place if they overlap: as the 68000 does), the input's end; least(data, packed) -> the packed
bytes' least place from the destination for unpacking in place (no output byte written over a byte still to be
read), as content/dz.py's len(data) + margin - len(packed).
usage: inflate.py FILE..   (each one's sizes, a round trip checked, its least place)"""
import sys
import zlib

LBASE = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195,
         227, 258]
LEXT = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0]
DBASE = [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073,
         4097, 6145, 8193, 12289, 16385, 24577]
DEXT = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13]
ORDER = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15]


# Altered from puff.c (zlib's contrib/puff), whose notice follows; this is an altered version, a Python reimplementation of its decoder (inflate, table),
# not the original software. It stays under puff.c's licence (the zlib licence), not the project's MIT License.
#
#   Copyright (C) 2002-2013 Mark Adler, all rights reserved
#   version 2.3, 21 Jan 2013
#
#   This software is provided 'as-is', without any express or implied
#   warranty.  In no event will the author be held liable for any damages
#   arising from the use of this software.
#
#   Permission is granted to anyone to use this software for any purpose,
#   including commercial applications, and to alter it and redistribute it
#   freely, subject to the following restrictions:
#
#   1. The origin of this software must not be misrepresented; you must not
#      claim that you wrote the original software. If you use this software
#      in a product, an acknowledgment in the product documentation would be
#      appreciated but is not required.
#   2. Altered source versions must be plainly marked as such, and must not be
#      misrepresented as being the original software.
#   3. This notice may not be removed or altered from any source distribution.
#
#   Mark Adler    madler@alumni.caltech.edu

def deflate(data):
    c = zlib.compressobj(9, zlib.DEFLATED, -15, 9)
    return c.compress(data) + c.flush()


def table(lengths):
    """puff.c's construct: counts by length (16), symbols in code order."""
    count = [0] * 16
    for n in lengths:
        count[n] += 1
    count[0] = 0
    offs = [0] * 16
    for k in range(1, 15):
        offs[k + 1] = offs[k] + count[k]
    sym = [0] * len(lengths)
    for s, n in enumerate(lengths):
        if n:
            sym[offs[n]] = s
            offs[n] += 1
    return count, sym


def inflate(mem, i, o, n, trace=None):
    """The stream at mem[i] unpacked to mem[o:o+n], reading and writing mem as the 68000 does (in place if the
    two overlap); trace(o, i): each output byte's place and the input's next byte then. Returns the input's
    end."""
    st = {'i': i, 'bits': 0, 'cnt': 0}
    end = o + n

    def bits(k):
        while st['cnt'] < k:
            st['bits'] |= mem[st['i']] << st['cnt']
            st['i'] += 1
            st['cnt'] += 8
        v = st['bits'] & ((1 << k) - 1)
        st['bits'] >>= k
        st['cnt'] -= k
        return v

    def decode(tab):
        count, sym = tab
        code = first = index = 0
        for length in range(1, 16):
            if not st['cnt']:
                st['bits'] = mem[st['i']]
                st['i'] += 1
                st['cnt'] = 8
            code |= st['bits'] & 1
            st['bits'] >>= 1
            st['cnt'] -= 1
            c = count[length]
            if code - first < c:
                return sym[index + code - first]
            index += c
            first += c
            first <<= 1
            code <<= 1
        raise ValueError('not a stream of ours')

    def put(b):
        nonlocal o
        if trace:
            trace(o, st['i'])
        mem[o] = b
        o += 1
    while True:
        last = bits(1)
        kind = bits(2)
        if kind == 0:
            st['bits'] = st['cnt'] = 0
            j = st['i']
            k = mem[j] | mem[j + 1] << 8
            st['i'] = j + 4
            for _ in range(k):
                b = mem[st['i']]
                st['i'] += 1
                put(b)
        else:
            if kind == 1:
                lt = table([8] * 144 + [9] * 112 + [7] * 24 + [8] * 8)
                dt = table([5] * 30)
            else:
                nlen, ndist, ncode = bits(5) + 257, bits(5) + 1, bits(4) + 4
                cl = [0] * 19
                for k in range(ncode):
                    cl[ORDER[k]] = bits(3)
                ct = table(cl)
                lens = []
                while len(lens) < nlen + ndist:
                    s = decode(ct)
                    if s < 16:
                        lens.append(s)
                    elif s == 16:
                        lens += [lens[-1]] * (3 + bits(2))
                    elif s == 17:
                        lens += [0] * (3 + bits(3))
                    else:
                        lens += [0] * (11 + bits(7))
                lt, dt = table(lens[:nlen]), table(lens[nlen:])
            while True:
                s = decode(lt)
                if s < 256:
                    put(s)
                elif s == 256:
                    break
                else:
                    s -= 257
                    length = LBASE[s] + bits(LEXT[s])
                    d = decode(dt)
                    dist = DBASE[d] + bits(DEXT[d])
                    for _ in range(length):
                        put(mem[o - dist])
        if last:
            break
    if o != end:
        raise ValueError(f'unpacked {o - end + n} bytes, {n} expected')
    return st['i']


def least(data, packed):
    """The packed bytes' least place from the destination: each output byte below the next input byte then
    (unpacked from separate buffers, each output byte's place against the input read so far)."""
    worst = [0]

    def trace(o, i):
        worst[0] = max(worst[0], o - i + 1)
    mem = bytearray(packed) + bytes(len(data) + 8)
    out = bytearray(len(data))
    buf = bytearray(len(packed) + 8 + len(data))
    buf[:len(packed)] = packed
    base = len(packed) + 8
    inflate(buf, 0, base, len(data), lambda o, i: trace(o - base, i))
    if bytes(buf[base:base + len(data)]) != data:
        raise ValueError('inflate: not the file')
    return max(worst[0], 0)


def main():
    for path in sys.argv[1:]:
        data = open(path, 'rb').read()
        p = deflate(data)
        d = least(data, p)
        mem = bytearray(d + len(p) + 16)
        mem[d:d + len(p)] = p
        inflate(mem, d, 0, len(data))
        ok = bytes(mem[:len(data)]) == data
        print(f'{path}: {len(data)} -> {len(p)} deflated; least place {d} ({d + len(p) - len(data)} past its end); '
              f'in place {"ok" if ok else "WRONG"}')


if __name__ == '__main__':
    main()
