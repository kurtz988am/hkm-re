#!/usr/bin/env python3
"""Recursive-descent 68000 disassembler for flat (absolute-addressed) Amiga images.

usage: rdis.py IMAGE LOAD_ADDR OUT.s [--entry ADDR ...] [--labels FILE] [--asm]

Follows control flow from the entry points, marks reachable code, and emits a
listing where everything else is data. A labels file (lines "ADDR name [code|dcl N]")
names addresses, adds extra code entry points and declares pointer tables; "ADDR name blob END" makes
ADDR-END an opaque blob (not analysed, written as incbin data/ADDR.bin, its other labels equ's): the base text
then the same whatever those bytes are (the loader: a cracked image's differs);
"ADDR - nosym" keeps the operands of the instruction at ADDR numeric (e.g. screen offsets
that happen to fall inside the image).

--asm writes vasm (Motorola syntax) source instead of a listing: in-image addresses
become labels, labels inside instructions become equ's, pointer tables become dc.l,
long non-zero data runs go to OUTDIR/data/*.bin as incbin. Assemble with
  vasmm68k_mot -Fbin -m68000 -no-opt -o out.bin OUT.s
"""
import os
import argparse
import re
from capstone import Cs, CS_ARCH_M68K, CS_MODE_M68K_000, CS_MODE_BIG_ENDIAN

COND = 'hi ls cc cs ne eq vc vs pl mi ge lt gt le'.split()
BCC = {'b' + c for c in COND}
DBCC = {'dbra', 'dbf', 'dbt'} | {'db' + c for c in COND}
STOP = {'rts', 'rte', 'rtr', 'illegal', 'stop'}
HEX = re.compile(r'\$([0-9a-f]+)')
# move.l #addr,$64..$7c (autovectors) / $80..$bc (traps) => addr is code
VEC = re.compile(r'^#\$([0-9a-f]+), \$([0-9a-f]+)(?:\.[wl])?$')


def base(mn):
    return mn.split('.')[0]


class Dis:
    def __init__(self, data, org):
        self.data, self.org, self.end = data, org, org + len(data)
        self.md = Cs(CS_ARCH_M68K, CS_MODE_M68K_000 | CS_MODE_BIG_ENDIAN)
        self.insn = {}          # addr -> capstone insn
        self.blobs = []         # (start, end): opaque ranges (labels file: blob)
        self.owner = {}         # byte addr -> insn start addr
        self.labels = {}        # addr -> name
        self.code_targets = set()
        self.data_refs = set()
        self.ext_refs = {}      # out-of-image addr -> set of referencing addrs
        self.bad = []           # (addr, reason)
        self.indirect = []      # addrs of jmp/jsr via register / table
        self.tables = {}        # addr -> number of dc.l pointers
        self.nosym = set()      # instruction addrs whose operands stay numeric

    def inside(self, a):
        return self.org <= a < self.end

    def decode(self, a):
        off = a - self.org
        for i in self.md.disasm(self.data[off:off + 10], a, 1):
            return i
        return None

    def run(self, entries):
        work = list(entries)
        self.code_targets.update(entries)
        while work:
            a = work.pop()
            regs = {}           # aN -> address last loaded by lea (vector install tracking)
            while True:
                if not self.inside(a) or a & 1:
                    self.bad.append((a, 'target outside image/odd'))
                    break
                if a in self.insn:
                    break
                if any(s <= a < e for s, e in self.blobs):
                    break
                if a in self.owner:
                    self.bad.append((a, f'jump into middle of insn at {self.owner[a]:06x}'))
                    break
                i = self.decode(a)
                if i is None:
                    self.bad.append((a, 'undecodable'))
                    break
                self.insn[a] = i
                for k in range(a, a + i.size):
                    self.owner[k] = a
                mn, ops = base(i.mnemonic), i.op_str
                nums = [int(h, 16) for h in HEX.findall(ops)]
                tgt = None
                if mn in BCC | DBCC | {'bra', 'bsr'}:
                    tgt = nums[-1]
                elif mn in ('jmp', 'jsr'):
                    if re.fullmatch(r'\$[0-9a-f]+(\.[wl]|\(pc\))?', ops):
                        tgt = nums[0]
                    else:
                        self.indirect.append(a)
                else:
                    m = re.fullmatch(r'\$([0-9a-f]+)(?:\(pc\)|\.[wl]), (a[0-6])', ops)
                    if mn == 'lea' and m:
                        regs[m.group(2)] = int(m.group(1), 16)
                    m = re.fullmatch(r'(a[0-6]), \$([0-9a-f]+)(?:\.[wl])?', ops)
                    if mn == 'move' and m and m.group(1) in regs and 0x64 <= int(m.group(2), 16) <= 0xbc:
                        tgt = regs[m.group(1)]
                    m = VEC.match(ops)
                    if mn == 'move' and m and 0x64 <= int(m.group(2), 16) <= 0xbc:
                        tgt = int(m.group(1), 16)
                    for h in re.finditer(r'(#)?\$([0-9a-f]+)(\.[wl]|\(pc)?', ops):
                        n = int(h.group(2), 16)
                        is_addr = h.group(3) or (h.group(1) and i.mnemonic.endswith('.l'))
                        if not is_addr:
                            continue
                        if self.inside(n):
                            self.data_refs.add(n)
                        elif h.group(3) and n >= 0x100 and not (
                                0xbfd000 <= n < 0xc00000 or 0xdff000 <= n < 0xe00000):
                            self.ext_refs.setdefault(n, set()).add(a)
                if tgt is not None:
                    if self.inside(tgt):
                        if tgt not in self.code_targets:
                            self.code_targets.add(tgt)
                            work.append(tgt)
                    else:
                        self.ext_refs.setdefault(tgt, set()).add(a)
                if mn in STOP or mn in ('bra', 'jmp'):
                    break
                a += i.size

    def name(self, a):
        if a in self.labels:
            return self.labels[a]
        if a in self.code_targets:
            return f'L_{a:06x}'
        return f'D_{a:06x}'

    def emit(self, out):
        refs = {a for a in self.code_targets | self.data_refs if self.inside(a)}
        refs |= set(self.labels)
        lines = []
        a = self.org
        while a < self.end:
            if a in refs:
                lines.append(f'{self.name(a)}:')
            if a in self.insn:
                i = self.insn[a]
                ops = HEX.sub(lambda m: self._sym(int(m.group(1), 16), m.group(0)), i.op_str)
                lines.append(f'\t{i.mnemonic:<8} {ops:<36}; {a:06x}: {i.bytes.hex()}')
                a += i.size
                continue
            # data run until next code or label
            s = a
            while a < self.end and a not in self.insn and (a == s or a not in refs):
                a += 1
            self._data(lines, s, a)
        open(out, 'w').write('\n'.join(lines) + '\n')

    # ---- assembler source output -------------------------------------------------
    IMM_SYM = ((0x800, 0x48f0), (0x16ac8, 0x22ae0))     # where #imm.l may be an address

    def emit_asm(self, out):
        outdir = os.path.dirname(out) or '.'
        os.makedirs(os.path.join(outdir, 'data'), exist_ok=True)
        u32 = lambda a: int.from_bytes(self.data[a - self.org:a - self.org + 4], 'big')
        for t, n in self.tables.items():                # table targets need labels
            self.data_refs.update(u32(t + 4 * k) for k in range(n) if self.inside(u32(t + 4 * k)))
        refs = {a for a in self.code_targets | self.data_refs | set(self.labels) if self.inside(a)}
        self.used = set()
        lines = [f'; Human Killing Machine (Tiertex/Go!, 1988): game image, generated by rdis.py --asm',
                 f'; Reassembles byte-identical with: vasmm68k_mot -Fbin -m68000 -no-opt', '',
                 f'\torg\t${self.org:x}', '']
        equs = []
        a = self.org
        blobs = dict(self.blobs)
        while a < self.end:
            if a in refs:
                lines.append(f'{self.name(a)}:')
            if a in blobs:
                e = blobs[a]
                fn = f'data/{a:06x}.bin'
                open(os.path.join(outdir, fn), 'wb').write(self.data[a - self.org:e - self.org])
                lines.append(f'\tincbin   "{fn}"'.ljust(50) + f'; ${a:06x}, {e - a} bytes (an opaque blob)')
                for k in range(a + 1, e):
                    if k in refs:
                        equs.append(f'{self.name(k)}\tequ\t{self.name(a)}+{k - a}')
                a = e
                continue
            if a in self.insn:
                i = self.insn[a]
                mn, ops = self._asm_insn(i)
                lines.append(f'\t{mn:<8} {ops:<40}; ${a:06x}')
                for k in range(a + 1, a + i.size):
                    if k in refs:
                        equs.append(f'{self.name(k)}\tequ\t{self.name(a)}+{k - a}')
                        self.used.add(a)
                a += i.size
                continue
            if a in self.tables:
                for k in range(self.tables[a]):
                    v = u32(a + 4 * k)
                    lines.append(f'\tdc.l     {self.name(v) if self.inside(v) and v in refs else f"${v:x}"}')
                a += 4 * self.tables[a]
                continue
            s = a
            while a < self.end and a not in self.insn and a not in self.tables and (a == s or a not in refs):
                a += 1
            self._asm_data(lines, s, a, outdir)
        need = sorted(self.used - refs)                 # instructions referenced by an equ
        for k in need:
            idx = next(j for j, l in enumerate(lines) if l.endswith(f'; ${k:06x}'))
            lines.insert(idx, f'{self.name(k)}:')
        text = '\n'.join(lines)
        equs = [e for e in equs if re.search(r'\b%s\b' % re.escape(e.split('\t')[0]), text)]
        lines += [''] + equs
        open(out, 'w').write('\n'.join(lines) + '\n')

    def _asm_sym(self, n):
        if self.inside(n):
            self.labels.setdefault(n, self.name(n))
            return self.name(n)
        return None

    def _asm_insn(self, i):
        mn, ops = i.mnemonic, i.op_str
        b = base(mn)
        if i.address in self.nosym:
            pass
        elif b in BCC | DBCC | {'bra', 'bsr'}:
            t = int(HEX.findall(ops)[-1], 16)
            ops = ops[:ops.rfind('$')] + (self._asm_sym(t) or f'${t:x}')
        else:
            def rep(m):
                imm, num, suf = m.group(1), int(m.group(2), 16), m.group(3) or ''
                if suf in ('.l', '.w'):
                    return f'({self._asm_sym(num) or f"${num:x}"}){suf}'
                if suf.startswith('(pc'):
                    return f'{self._asm_sym(num) or f"${num:x}"}{suf}'
                if imm and mn.endswith('.l') and any(lo <= num < hi for lo, hi in self.IMM_SYM) \
                        and (num in self.code_targets or num in self.labels):
                    return f'#{self.name(num)}'
                return m.group(0)
            ops = re.sub(r'(#)?\$([0-9a-f]+)(\.[wl]|\(pc)?', rep, ops)
        if b == 'moveq':
            v = int(re.search(r'#\$([0-9a-f]+)', ops).group(1), 16)
            ops = re.sub(r'#\$[0-9a-f]+', f'#{v - 256 if v > 127 else v}', ops)
        if b in ('btst', 'bset', 'bclr', 'bchg') and re.search(r', d[0-7]$', ops):
            mn = b + '.l'
        return mn, ops.replace(', ', ',')

    def _asm_data(self, lines, s, e, outdir):
        blob = self.data[s - self.org:e - self.org]
        k = 0
        while k < len(blob):
            z = k
            while z < len(blob) and blob[z] == 0:
                z += 1
            if z - k >= 64:
                lines.append(f'\tdcb.b    {z - k},0'.ljust(50) + f'; ${s + k:06x}')
                k = z
                continue
            n = k
            while n < len(blob) and not (blob[n] == 0 and blob[n:n + 64] == bytes(len(blob[n:n + 64])) and len(blob[n:n + 64]) == 64):
                n += 1
            chunk = blob[k:n]
            if len(chunk) >= 512:
                fn = f'data/{s + k:06x}.bin'
                open(os.path.join(outdir, fn), 'wb').write(chunk)
                lines.append(f'\tincbin   "{fn}"'.ljust(50) + f'; ${s + k:06x}, {len(chunk)} bytes')
            else:
                for j in range(0, len(chunk), 16):
                    c = chunk[j:j + 16]
                    lines.append(f'\tdc.b     ' + ','.join(f'${x:02x}' for x in c).ljust(63) + f'; ${s + k + j:06x}')
            k = n

    def _sym(self, n, txt):
        if self.inside(n) and (n in self.code_targets or n in self.data_refs or n in self.labels):
            return self.name(n)
        return txt

    def _data(self, lines, s, e):
        blob = self.data[s - self.org:e - self.org]
        for k in range(0, len(blob), 16):
            chunk = blob[k:k + 16]
            asc = ''.join(chr(c) if 32 <= c < 127 else '.' for c in chunk)
            hx = ','.join(f'${c:02x}' for c in chunk)
            lines.append(f'\tdc.b     {hx:<63}; {s + k:06x}: {asc}')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('image')
    ap.add_argument('org', type=lambda x: int(x, 0))
    ap.add_argument('out')
    ap.add_argument('--entry', type=lambda x: int(x, 0), action='append', default=[])
    ap.add_argument('--labels')
    ap.add_argument('--asm', action='store_true')
    a = ap.parse_args()
    d = Dis(open(a.image, 'rb').read(), a.org)
    entries = a.entry or [a.org]
    entries = list(entries)
    if a.labels:
        for ln in open(a.labels):
            ln = ln.split(';')[0].split()
            if not ln:
                continue
            addr = int(ln[0], 16)
            if ln[1:3] == ['-', 'nosym']:
                d.nosym.add(addr)
                continue
            d.labels[addr] = ln[1]
            if len(ln) > 2 and ln[2] == 'code':
                entries.append(addr)
            if len(ln) > 3 and ln[2] == 'dcl':
                d.tables[addr] = int(ln[3])
            if len(ln) > 3 and ln[2] == 'blob':
                d.blobs.append((addr, int(ln[3], 16)))
    d.run(entries)
    d.emit_asm(a.out) if a.asm else d.emit(a.out)
    code = sum(i.size for i in d.insn.values())
    print(f'code bytes: {code} / {len(d.data)} ({100 * code / len(d.data):.1f}%), '
          f'{len(d.insn)} insns, {len(d.code_targets)} code labels')
    print('indirect jumps/calls:', ' '.join(f'{x:06x}' for x in sorted(d.indirect)))
    print('external refs:', ' '.join(f'{x:x}' for x in sorted(d.ext_refs)))
    for b in d.bad:
        print('BAD %06x %s' % b)


main()
