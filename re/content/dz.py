#!/usr/bin/env python3
"""The remaster's packed files on the disk (docs/memory_plan.md M3; src/dz.i unpacks them).

The format: sequences of a token byte (high nibble: literals, low nibble: match length - 3; 15 = more in
the bytes that follow, each added, 255 = one more byte), its literals, then (unless the output is complete)
a match: a 2-byte big-endian offset back (1-65535) and its length. The unpacker knows the unpacked length,
so the last sequence has literals only.

pack(data) -> packed bytes; margin(data, packed) -> the bytes needed past the unpacked end when the packed
bytes sit at the end of the destination and are unpacked in place, front to back (src/dz.i).
usage: dz.py FILE..   (each one's sizes, a round trip checked)
"""
import sys

MIN_MATCH, MAX_OFFSET, CHAIN = 3, 65535, 64
FAR_SCAN = 2000                                 # (_longest: the suffixes looked at each way for a match in reach)


def _ext(n):
    out = bytearray()
    n -= 15
    while n >= 255:
        out.append(255)
        n -= 255
    out.append(n)
    return out


def _seq(out, lits, mlen, off):
    ll = min(len(lits), 15)
    ml = None if off is None else min(mlen - MIN_MATCH, 15)
    out.append(ll << 4 | (ml or 0))
    if ll == 15:
        out += _ext(len(lits))
    out += lits
    if off is not None:
        out += off.to_bytes(2, 'big')
        if ml == 15:
            out += _ext(mlen - MIN_MATCH)


def _match_len(data, a, b, limit):
    """The length of the common run at a and b (b < a), at most limit (slice compares: C speed)."""
    lo, hi = 0, 1
    while hi <= limit and data[a:a + hi] == data[b:b + hi]:
        lo, hi = hi, hi * 2
    hi = min(hi, limit + 1)
    while hi - lo > 1:
        mid = (lo + hi) // 2
        if data[a:a + mid] == data[b:b + mid]:
            lo = mid
        else:
            hi = mid
    return lo


def _best(data, p, heads, chain):
    n = len(data)
    if p + MIN_MATCH > n:
        return 0, 0
    key = data[p:p + MIN_MATCH]
    best, boff = 0, 0
    for c in reversed(heads.get(key, ())[-chain:]):
        if p - c > MAX_OFFSET:
            break
        L = _match_len(data, p, c, n - p)
        if L > best:
            best, boff = L, p - c
    if p > 0 and data[p - 1] == data[p]:          # (runs: the byte before, overlapping)
        L = _match_len(data, p, p - 1, n - p)
        if L > best:
            best, boff = L, 1
    return best, boff


def pack_fast(data, chain=CHAIN):
    data = bytes(data)
    n, p, lit_start = len(data), 0, 0
    heads = {}
    out = bytearray()

    def add(q):
        heads.setdefault(data[q:q + MIN_MATCH], []).append(q)

    while p < n:
        L, off = _best(data, p, heads, chain)
        if L >= MIN_MATCH and p + 1 < n:          # lazy: a longer one from the next byte wins
            L2, _o2 = _best(data, p + 1, heads, chain)
            if L2 > L + 1:
                add(p)
                p += 1
                continue
        if L >= MIN_MATCH:
            _seq(out, data[lit_start:p], L, off)
            for q in range(p, min(p + L, n - MIN_MATCH + 1)):
                add(q)
            p += L
            lit_start = p
        else:
            add(p)
            p += 1
    _seq(out, data[lit_start:n], 0, None)
    return bytes(out)


def _suffix_array(data):
    """The suffixes' order (numpy, prefix doubling)."""
    import numpy as np
    n = len(data)
    rank = np.frombuffer(data, np.uint8).astype(np.int64)
    k = 1
    while True:
        key2 = np.full(n, -1, np.int64)
        key2[:n - k] = rank[k:]
        order = np.lexsort((key2, rank))
        r, q = rank[order], key2[order]
        new = np.empty(n, np.int64)
        new[order] = np.concatenate(([0], np.cumsum((r[1:] != r[:-1]) | (q[1:] != q[:-1]))))
        rank = new
        if int(rank.max()) == n - 1 or k >= n:
            return order.tolist()
        k *= 2


def _longest(data):
    """Each position's longest match in what comes before it (length, offset back; 0, 0: none of MIN_MATCH):
    its two neighbours in the suffixes' order that start before it (the longest previous factor); one further
    back than MAX_OFFSET: the hash chains' instead."""
    n = len(data)
    sa = _suffix_array(data)
    psv, nsv, stack = [-1] * n, [-1] * n, []
    for p in sa:
        while stack and stack[-1] > p:
            nsv[stack.pop()] = p
        psv[p] = stack[-1] if stack else -1
        stack.append(p)
    out, heads, far = [(0, 0)] * n, None, []
    for p in range(1, n):
        best, boff = 0, 0
        for c in (psv[p], nsv[p]):
            if c >= 0:
                L = _match_len(data, p, c, n - p)
                if L > best:
                    best, boff = L, p - c
        if boff > MAX_OFFSET:
            far.append(p)
        elif best >= MIN_MATCH:
            out[p] = (best, boff)
    if far:                                       # (a file over 64 KB: the image)
        rank = [0] * n                            # its longest match within MAX_OFFSET: the suffixes nearest
        for i, q in enumerate(sa):                # it in their order, each way, are the ones that share the
            rank[q] = i                           # most with it: the first of them that starts before it and
        heads = None                              # within reach is that side's longest (exact; until
        for p in far:                             # 2026-11-15 the last 4096 places of its first 3 bytes were
            low, r = p - MAX_OFFSET, rank[p]      # each tried: 32 million compares for the image, a minute)
            best, boff, open_ = 0, 0, False
            for step in (-1, 1):
                i = r + step
                for _ in range(FAR_SCAN):
                    if not 0 <= i < n:
                        break
                    c = sa[i]
                    if low <= c < p:
                        L = _match_len(data, p, c, n - p)
                        if L > best or L == best and p - c < boff:
                            best, boff = L, p - c
                        break
                    i += step
                else:
                    open_ = True                  # (none within FAR_SCAN suffixes: the old way too)
            if open_:
                if heads is None:
                    import bisect
                    heads = {}
                    for q in range(n - MIN_MATCH + 1):
                        heads.setdefault(data[q:q + MIN_MATCH], []).append(q)
                lst = heads.get(data[p:p + MIN_MATCH], ())
                hi = bisect.bisect_left(lst, p)
                lo = bisect.bisect_left(lst, low)
                for c in lst[max(lo, hi - 4096):hi]:
                    L = _match_len(data, p, c, n - p)
                    if L > best or L == best and p - c < boff:
                        best, boff = L, p - c
            if best >= MIN_MATCH:
                out[p] = (best, boff)
    return out


def _mext(m):
    """A match of m bytes: its length's bytes past the token."""
    return 0 if m - MIN_MATCH < 15 else 1 + (m - MIN_MATCH - 15) // 255


def pack(data, chain=None):
    """The same format, the fewest bytes (but for a long literal run's length bytes, not weighed): each
    position's longest match (any shorter one costs the same 2 bytes of offset), then from the end the
    cheapest way on from each: a literal, or a match of any length up to its longest (the first 16 lengths
    and the last 600, by its length's bytes' steps). pack_fast: the greedy one before it (2026-11-14)."""
    data = bytes(data)
    n = len(data)
    if n < 16:
        return pack_fast(data)
    longest = _longest(data)
    B = [0] * (n + 1)                             # (the bytes from p on, a sequence's token paid)
    take = [0] * n
    for p in range(n - 1, -1, -1):
        best, m = 1 + B[p + 1], 0
        L = longest[p][0]
        if L >= MIN_MATCH:
            lo = MIN_MATCH                        # (lengths lo .. hi cost the same bytes of length)
            while lo <= L:
                e = _mext(lo)
                hi = min(L, MIN_MATCH + 14 if e == 0 else MIN_MATCH + 15 + 255 * e - 1)
                if hi > L - 600 or lo < MIN_MATCH + 16:
                    a = max(lo, L - 600) if lo >= MIN_MATCH + 16 else lo
                    seg = B[p + a:p + hi + 1]
                    v = min(seg)
                    c = 3 + e + v                 # (its offset, the next token)
                    if c <= best:                 # (the longest of the cheapest)
                        k = len(seg) - 1 - seg[::-1].index(v)
                        best, m = c, a + k
                lo = hi + 1
        B[p], take[p] = best, m
    out, p, lit_start = bytearray(), 0, 0
    while p < n:
        if take[p]:
            _seq(out, data[lit_start:p], take[p], longest[p][1])
            p += take[p]
            lit_start = p
        else:
            p += 1
    _seq(out, data[lit_start:n], 0, None)
    return bytes(out)


def unpack(packed, n):
    out, i = bytearray(), 0
    while True:
        t = packed[i]
        i += 1
        ll = t >> 4
        if ll == 15:
            while True:
                b = packed[i]
                i += 1
                ll += b
                if b != 255:
                    break
        out += packed[i:i + ll]
        i += ll
        if len(out) >= n:
            return bytes(out[:n])
        off = packed[i] << 8 | packed[i + 1]
        i += 2
        ml = t & 15
        if ml == 15:
            while True:
                b = packed[i]
                i += 1
                ml += b
                if b != 255:
                    break
        for _ in range(ml + MIN_MATCH):
            out.append(out[-off])


def margin(data, packed):
    """In place: packed at [raw + m - len(packed), raw + m) of the destination, unpacked from 0. Each output
    byte o must be written below the next input byte still to read: the least m that keeps it so."""
    n, worst, i, o = len(data), 0, 0, 0
    base = n - len(packed)                        # (input byte k at base + m + k)
    while True:
        t = packed[i]
        i += 1
        ll = t >> 4
        if ll == 15:
            while True:
                b = packed[i]
                i += 1
                ll += b
                if b != 255:
                    break
        for _ in range(ll):                       # each literal: read at i, written at o
            i += 1
            worst = max(worst, o - (base + i) + 1)
            o += 1
        if o >= n:
            return max(0, worst)
        i += 2
        ml = t & 15
        if ml == 15:
            while True:
                b = packed[i]
                i += 1
                ml += b
                if b != 255:
                    break
        for _ in range(ml + MIN_MATCH):
            worst = max(worst, o - (base + i) + 1)
            o += 1


def main():
    total_raw = total_packed = 0
    for path in sys.argv[1:]:
        data = open(path, 'rb').read()
        packed = pack(data)
        assert unpack(packed, len(data)) == data, path
        total_raw += len(data)
        total_packed += len(packed)
        print(f'{path}: {len(data)} -> {len(packed)} ({100 * len(packed) // len(data)}%), margin {margin(data, packed)}')
    print(f'total {total_raw} -> {total_packed}')


if __name__ == '__main__':
    main()
