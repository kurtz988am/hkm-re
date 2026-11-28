#!/usr/bin/env python3
"""The remaster's texts in the menus' half, packed (user 2026-11-14, the text room full: "Move the credits; then
we'll do 3", 3 a tighter text format at the code compaction; built 2026-11-15): src/defeats.i and src/quotes.i,
as content/defeats.py and content/quotes.py write them (the other editions' still), rewritten as
src/defeats_av.i and src/quotes_av.i (content_data.i includes these ifd AV):

- a page's item (the defeat pages: "dc.w offset,colour,row", its line, even; the pre-fight exchanges: "dc.w
  offset,colour", its line, even) becomes 2 bytes, its row and its column | its colour's number << 6 (tx_cols),
  and its line packed, no padding; a page's "dc.w -1" becomes $FF (and even: the next record's);
- a win quote's lines (wr_*) are packed, its count kept;
- a packed line: its characters; a byte from $80 a pair, of characters or of pairs (tx_pairs: 128 pairs, the
  most frequent two bytes side by side joined, again and again, over all these lines), 0 ends it.

The names (cn_*), the tables and the frames' numbers stay as they are. The conditionals on AV are resolved (the
AV branch alone is kept). src/talk.i unpacks them: tx_line a line, tx_items a page's items into tx_buf as they
were stored before (TX_BUF_LEN: the longest page's, written here), so the readers (talk.i's streams, content.i
story_page, win_quote's items) read what they always did. Checked here: every page and quote unpacked again
(as tx_items and tx_line do) gives the bytes of the unpacked files.

usage: textpack.py DEFEATS.I QUOTES.I DEFEATS_AV.I QUOTES_AV.I"""
import re
import sys
from collections import Counter

PAIRS = 128


def die(msg):
    sys.exit(f'textpack.py: {msg}')


def av_lines(path):
    """The file's lines as the remaster assembles them (ifd AV / ifnd AV / else / endc resolved)."""
    out, stack = [], []
    for line in open(path).read().split('\n'):
        s = line.split(';', 1)[0].strip()
        m = re.fullmatch(r'(ifd|ifnd)\s+AV', s)
        if m:
            stack.append(m.group(1) == 'ifd')
        elif s == 'else' and stack:
            stack[-1] = not stack[-1]
        elif s == 'endc' and stack:
            stack.pop()
        elif re.match(r'if\w*\b', s):
            die(f'{path}: a conditional not on AV: {s}')
        elif all(stack):
            out.append(line)
    return out


def parse(path):
    """The file as records: ('raw', line), ('item', row, column, colour, with_row, text), ('end',),
    ('quote', text)."""
    lines, out, i, in_page = av_lines(path), [], 0, False
    text = lambda l: re.fullmatch(r'\tdc\.b\t"([^"]*)",0', l)
    while i < len(lines):
        line = lines[i]
        m = re.fullmatch(r'\tdc\.w\t\$([0-9a-f]+),(\$?[0-9a-f]+)(?:,(\d+))?', line)
        t = text(lines[i + 1]) if i + 1 < len(lines) else None
        if m and t:
            if lines[i + 2].strip() != 'even':
                die(f'{path}: an item\'s line without its "even": {lines[i + 1]}')
            ofs, col = int(m.group(1), 16), m.group(2)
            colour = int(col[1:], 16) if col.startswith('$') else int(col)
            if m.group(3) is not None and int(m.group(3)) != ofs // 40:
                die(f'{path}: an item\'s row is not its offset\'s: {line}')
            out.append(('item', ofs // 40, ofs % 40, colour, m.group(3) is not None, t.group(1)))
            in_page, i = True, i + 3
            continue
        if line == '\tdc.w\t-1' and in_page:
            out.append(('end',))
            in_page, i = False, i + 1
            continue
        if re.match(r'wr_\w+:\tdc\.w\t\d+$', line):
            n = int(line.rsplit('\t', 1)[1])
            out.append(('raw', line))
            for k in range(n):
                t = text(lines[i + 1 + k])
                if not t:
                    die(f'{path}: {line.split(":")[0]}: {n} lines expected')
                out.append(('quote', t.group(1)))
            i += 1 + n
            continue
        if text(line) and not in_page:
            die(f'{path}: a line of text of no record known here: {line}')
        if in_page and not line.startswith(';') and line.strip():
            die(f'{path}: a page\'s items not ended before: {line}')
        out.append(('raw', line))
        i += 1
    return out


def train(texts):
    """The pairs: [(a, b)], code 128 + its place; and each text packed."""
    seqs, pairs = [[ord(c) for c in t] for t in texts], []
    for t in texts:
        if any(not 32 <= ord(c) < 128 for c in t):
            die(f'a character outside 32-127: {t}')
    while len(pairs) < PAIRS:
        cnt = Counter()
        for s in seqs:
            for k in range(len(s) - 1):
                cnt[(s[k], s[k + 1])] += 1
        if not cnt:
            break
        (a, b), n = max(cnt.items(), key=lambda kv: (kv[1], -kv[0][0], -kv[0][1]))   # (ties: the same every build)
        if n < 3:                                      # (a pair costs its 2 bytes of the table)
            break
        code = 128 + len(pairs)
        pairs.append((a, b))
        for s in seqs:
            k = 0
            while k < len(s) - 1:
                if s[k] == a and s[k + 1] == b:
                    s[k:k + 2] = [code]
                k += 1
    return pairs, seqs


def unpack(seq, pairs):
    """As talk.i tx_line."""
    out = []

    def put(c):
        if c < 128:
            out.append(c)
        else:
            put(pairs[c - 128][0])
            put(pairs[c - 128][1])
    for c in seq:
        put(c)
    return bytes(out)


def main():
    d_in, q_in, d_out, q_out = sys.argv[1:5]
    recs = {d_in: parse(d_in), q_in: parse(q_in)}
    texts = [r[-1] for rs in recs.values() for r in rs if r[0] in ('item', 'quote')]
    pairs, seqs = train(texts)
    packed = iter(seqs)
    colours = sorted({r[3] for rs in recs.values() for r in rs if r[0] == 'item'})
    if len(colours) > 4:
        die(f'{len(colours)} colours, 4 at most (2 bits): {colours}')
    longest, before, after = 0, 0, 0
    for (src, dst) in ((d_in, d_out), (q_in, q_out)):
        lines = [f'; {dst.rsplit("/", 1)[-1]} - generated by content/textpack.py from {src.rsplit("/", 1)[-1]}: the '
                 'remaster\'s, its lines packed', '; (talk.i tx_line, tx_items). Do not edit.']
        page = b''                                     # (the page's items unpacked: tx_buf's length)
        for r in recs[src]:
            if r[0] == 'raw':
                lines.append(r[1])
                continue
            if r[0] == 'end':
                lines += ['\tdc.b\t$ff', '\teven']
                longest = max(longest, len(page) + 2)
                page = b''
                before, after = before + 2, after + 1
                continue
            seq = next(packed)
            text = r[-1].encode()
            if unpack(seq, pairs) != text:
                die(f'a line does not unpack to itself: {r[-1]}')
            body = ','.join(f'${c:02x}' for c in seq + [0])
            if r[0] == 'item':
                kind, row, col, colour, with_row, _t = r
                if not (row < 255 and col < 64):
                    die(f'an item out of the screen: row {row}, column {col}')
                lines.append(f'\tdc.b\t{row},{col}|{colours.index(colour)}<<6,{body}\t; {r[-1]}')
                item = (row * 40 + col).to_bytes(2, 'big') + colour.to_bytes(2, 'big') \
                    + (row.to_bytes(2, 'big') if with_row else b'') + text + b'\0'
                page += item + bytes(len(item) % 2)
                before, after = before + len(item) + len(item) % 2, after + 2 + len(seq) + 1
            else:
                lines.append(f'\tdc.b\t{body}\t; {r[-1]}')
                before, after = before + len(text) + 1, after + len(seq) + 1
        if dst == q_out:
            lines += ['', '; the packed lines\' pairs (a byte from $80: its two, each a character or a pair), the items\' colours,',
                      '; the longest page unpacked (talk.i tx_buf; a defeat page\'s frame, 12 bytes, before its items)',
                      'tx_pairs:']
            lines += ['\tdc.b\t' + ','.join(f'${a:02x},${b:02x}' for a, b in pairs[k:k + 8])
                      for k in range(0, len(pairs), 8)]
            lines += ['tx_cols:\tdc.w\t' + ','.join(f'${c:x}' for c in colours + [0] * (4 - len(colours))),
                      f'TX_BUF_LEN\tequ\t{(longest + 12 + 1) & ~1}']
        open(dst, 'w').write('\n'.join(lines) + '\n')
    table = 2 * len(pairs) + 8
    print(f'texts packed (remaster): {len(texts)} lines, {before} bytes -> {after} and {table} of pairs and colours: '
          f'{before - after - table} fewer; the longest page {longest + 12} bytes unpacked')


if __name__ == '__main__':
    main()
