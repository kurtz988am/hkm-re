#!/usr/bin/env python3
"""src/hkm.s as the release carries it: a patch to the base disassembly (rdis.py --asm of the game image, with
src/labels.txt), holding the project's own lines only. The base is made on the builder's machine from their own
game; the patch never carries a line of it: kept and dropped lines go by count (the dropped ones checked by a
hash), and a line of ours that repeats one of the base's instructions (a moved original) by its line number.

The patch (text, a line an operation):
  base SHA1 / result SHA1     the base text's hash, the result's (checked)
  = N                         the next N base lines kept
  - N SHA1                    the next N base lines dropped (the hash of their text)
  + TEXT                      a line of ours
  ^ K REST                    base line K's instruction (its text before its comment), then REST (ours)

usage: release/hkmpatch.py make BASE.s HKM.s OUT.patch [--normalise]
       release/hkmpatch.py apply BASE.s PATCH OUT.s
--normalise first rewrites, in HKM.s, each line of ours that repeats a base instruction with that instruction's
own spacing (the same bytes assembled), so that ^ reproduces it exactly."""
import difflib
import hashlib
import re
import sys

SKIP = re.compile(r'^\s*(ifd|ifnd|ifne|ifeq|ifgt|iflt|else|endc|even|nop|rts|rte|include|incbin|dc\.|dcb\.|ds\.)\b')


def sha1(lines):
    return hashlib.sha1('\n'.join(lines).encode()).hexdigest()


def instr(line):
    """The instruction part (before a comment), its whitespace collapsed; '' for none."""
    t = line.split(';', 1)[0].strip()
    return re.sub(r'\s+', ' ', t)


def raw_instr(line):
    return line.split(';', 1)[0].rstrip()


def repeats(base):
    """instruction -> base line numbers (1-based) having it (lines with an operand, not labels or directives)."""
    out = {}
    for k, l in enumerate(base, 1):
        t = instr(l)
        if t and ' ' in t and l[:1] in ' \t' and not SKIP.match(l):
            out.setdefault(t, []).append(k)
    return out


def pick(cands, near):
    return min(cands, key=lambda k: abs(k - near))


def make(base, cur, normalise):
    rep = repeats(base)
    sm = difflib.SequenceMatcher(None, base, cur, autojunk=False)
    ops, changed = [], 0
    for op, a1, a2, b1, b2 in sm.get_opcodes():
        if op == 'equal':
            ops.append(f'= {a2 - a1}')
            continue
        if a2 > a1:
            ops.append(f'- {a2 - a1} {sha1(base[a1:a2])}')
        for j in range(b1, b2):
            line = cur[j]
            t = instr(line)
            if t in rep and line[:1] in ' \t' and not SKIP.match(line):
                k = pick(rep[t], a1 + 1)
                rest = line[len(raw_instr(line)):]
                want = raw_instr(base[k - 1]) + rest
                if want != line:
                    if not normalise:
                        sys.exit(f'line {j + 1} repeats base line {k}\'s instruction in its own spacing: run with '
                                 f'--normalise (it rewrites it as the base spells it)\n  {line}\n  {base[k - 1]}')
                    cur[j] = want
                    changed += 1
                ops.append(f'^ {k} {rest}')
            else:
                ops.append(f'+ {line}')
    return ops, changed


def apply(base, ops):
    out, a = [], 0
    for op in ops:
        kind, _, arg = op.partition(' ')
        if kind == '=':
            n = int(arg)
            out += base[a:a + n]
            a += n
        elif kind == '-':
            n, h = arg.split(' ', 1)
            n = int(n)
            if sha1(base[a:a + n]) != h:
                sys.exit(f'the base differs from the patch\'s at its line {a + 1} (another game image or rdis.py?)')
            a += n
        elif kind == '+':
            out.append(arg)
        elif kind == '^':
            k, _, rest = arg.partition(' ')
            out.append(raw_instr(base[int(k) - 1]) + rest)
        else:
            sys.exit(f'patch: unknown operation {op!r}')
    if a != len(base):
        sys.exit(f'the patch covers {a} of the base\'s {len(base)} lines')
    return out


def main():
    if len(sys.argv) >= 5 and sys.argv[1] == 'make':
        base = open(sys.argv[2]).read().split('\n')
        cur = open(sys.argv[3]).read().split('\n')
        ops, changed = make(base, cur, '--normalise' in sys.argv)
        if changed:
            open(sys.argv[3], 'w').write('\n'.join(cur))
            print(f'{sys.argv[3]}: {changed} lines given the base\'s spacing')
        if apply(base, ops) != cur:
            sys.exit('the patch does not give the file back (a bug)')
        head = ['# src/hkm.s as a patch to the base disassembly (release/hkmpatch.py; the base: rdis.py --asm of',
                '# the game image with src/labels.txt). No line of the game\'s: see hkmpatch.py for the operations.',
                f'base {sha1(base)}', f'result {sha1(cur)}']
        open(sys.argv[4], 'w').write('\n'.join(head + ops) + '\n')
        n = sum(1 for o in ops if o[0] == '+')
        r = sum(1 for o in ops if o[0] == '^')
        print(f'{sys.argv[4]}: {len(ops)} operations, {n} lines of ours, {r} repeating a base instruction by number')
    elif len(sys.argv) == 5 and sys.argv[1] == 'apply':
        base = open(sys.argv[2]).read().split('\n')
        lines = open(sys.argv[3]).read().split('\n')
        if lines and lines[-1] == '':
            lines = lines[:-1]
        hdr = {l.split()[0]: l.split()[1] for l in lines if l.startswith(('base ', 'result '))}
        if sha1(base) != hdr['base']:
            sys.exit('the base disassembly is not the one the patch was made against (another game image, '
                     'labels.txt or rdis.py / capstone version?)')
        ops = [l for l in lines if l and l[0] in '=-+^' and (len(l) == 1 or l[1] == ' ')]
        out = apply(base, ops)
        if sha1(out) != hdr['result']:
            sys.exit('the result is not the expected one')
        open(sys.argv[4], 'w').write('\n'.join(out))
        print(f'{sys.argv[4]}: {len(out)} lines')
    else:
        sys.exit(__doc__)


if __name__ == '__main__':
    main()
