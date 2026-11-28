#!/usr/bin/env python3
"""Call graph of the game image from a vasm listing (-L): which code a set of roots can reach, by source file.

usage: tools_callgraph.py LISTING ROOT [ROOT ...] [--stop LABEL ...] [--show F.i] [--why LABEL]
Each global label owns the lines up to the next one; an edge is any other label its lines name (jsr, bsr,
jmp, bra, lea, pea, dc.l: a pointer may be a call), and the next label when its code runs on into it (its
last instruction not rts, rte, bra or jmp); local labels (.x) belong to their global label. From
the roots, every label reached; then, per source file, the bytes reached and not (code and data alike).
--stop: labels not followed (exits: where control leaves for good, e.g. back to the title). --why LABEL:
the chain of labels from a root to it. --show F.i: that file's labels, reached or not, with their sizes. Conservative: a label named anywhere in
a reached routine counts as reached (the real calls can only be fewer)."""
import re
import sys
from collections import defaultdict

ROW = re.compile(r'^00:([0-9A-F]{8}) ')
SRC = re.compile(r'^Source: "(.+)"')
LABEL = re.compile(r'^([A-Za-z_]\w*):')
WORD = re.compile(r'\b([A-Za-z_]\w*)\b')


def parse(path):
    """[(addr, file, label, text)] for each listed line with an address."""
    rows, src, label = [], None, None
    for line in open(path, errors='replace'):
        m = SRC.match(line)
        if m:
            src = m.group(1)
            continue
        if '\t' not in line:
            continue
        text = re.sub(r'^\s*\d+:', '', line.rstrip('\n').split('\t', 1)[1]).split(';', 1)[0]
        lm = LABEL.match(text.strip())
        if lm:                                    # (a label alone on its line has no address: it names the next)
            label = lm.group(1)
            text = text.strip()[len(label) + 1:]
        m = ROW.match(line)
        if m:
            rows.append((int(m.group(1), 16), src, label, text))
    return rows


def main():
    args = sys.argv[1:]
    def opt(name, many=False):
        nonlocal args
        if name not in args:
            return [] if many else None
        i = args.index(name)
        j = i + 1
        while many and j < len(args) and not args[j].startswith('--'):
            j += 1
        vals = args[i + 1:j] if many else args[i + 1]
        args = args[:i] + args[(j if many else i + 2):]
        return vals
    show, why, stops = opt('--show'), opt('--why'), set(opt('--stop', True))
    listing, roots = args[0], args[1:]
    rows = parse(listing)
    rows.append((0x22AE0, None, None, ''))
    size, file_of, edges = defaultdict(int), {}, defaultdict(set)
    labels = {r[2] for r in rows if r[2]}
    for i, (addr, src, label, text) in enumerate(rows[:-1]):
        if label is None:
            continue
        n = rows[i + 1][0] - addr
        if 0 <= n < 0x10000:
            size[label] += n
        file_of.setdefault(label, src)
        for w in WORD.findall(text):
            if w in labels and w != label:
                edges[label].add(w)
    order, last = [], {}                          # running on into the next label (no rts, rte, bra, jmp last)
    for addr, src, label, text in rows[:-1]:
        if label and (not order or order[-1] != label):
            order.append(label)
        op = text.strip().split(None, 1)[0].lower() if text.strip() else ''
        if label and op:
            last[label] = op
    for a, b in zip(order, order[1:]):
        if last.get(a, '').split('.')[0] not in ('rts', 'rte', 'bra', 'jmp', 'dc', 'dcb', 'incbin', 'ds'):
            edges[a].add(b)
    seen, todo = set(), [r for r in roots if r in labels]
    missing = [r for r in roots if r not in labels]
    if missing:
        print('roots not found:', missing)
    parent = {r: None for r in todo}
    while todo:
        x = todo.pop()
        if x in seen:
            continue
        seen.add(x)
        for y in edges[x]:
            if y not in seen and y not in stops:
                parent.setdefault(y, x)
                todo.append(y)
    if why:
        chain, x = [], why
        while x is not None and x in parent:
            chain.append(x)
            x = parent[x]
        print('why', why, ':', ' <- '.join(chain) if why in seen else 'not reached')
    per = defaultdict(lambda: [0, 0])
    for lab, n in size.items():
        per[file_of[lab]][0 if lab in seen else 1] += n
    print(f'{"file":22} {"reached":>8} {"not":>8}')
    for f, (a, b) in sorted(per.items(), key=lambda kv: -kv[1][1]):
        print(f'{f:22} {a:8} {b:8}')
    if show:
        print(f'\n{show}:')
        for lab in sorted((l for l in size if file_of[l] == show), key=lambda l: -size[l]):
            print(f'  {"reached" if lab in seen else "-      "} {lab:28} {size[lab]:6}')


if __name__ == '__main__':
    main()
