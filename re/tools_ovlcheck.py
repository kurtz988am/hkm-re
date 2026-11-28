#!/usr/bin/env python3
"""The remaster's overlay (src/ovl.i), checked on a build's two listings (build.py runs it):

1. From the fight's roots nothing in the menus' half, from the menus' roots nothing in the fight's, from the
   interrupts neither (tools_callgraph.py's graph: a label named in a reached routine counts as reached, so
   the real calls can only be fewer). The fight is the round's start after the pre-fight talk (L_002f06),
   the loop and its calls; the menus everything else, the fight's load (L_000ca6) and the talk included.
2. No data in a half that an instruction writes (state there would go at the next swap), but in the files
   whose memory is fresh each fight by design (PER_FIGHT).
3. The fighters' slots (src/spec.i, --slot: each slot's listing): in a fight only, so nothing of the menus'
   half named there; their own data written only where it is scratch (SLOT_SCRATCH), the fight's half's as
   in 2.

usage: tools_ovlcheck.py IMAGE.lst OVERLAY.lst [--end ADDR] [--slot SLOT.lst ...]   exit status 1 on any
violation"""
import re
import sys
from collections import defaultdict
import tools_callgraph as T

# (pause_view: in Tiertex's F9 / F10 pause's room, L_000d0a till 2026-11-26, the P pause's clean view: hkm.s)
FIGHT = ('L_002f06 restore_background L_001a12 L_000cde L_000cf4 L_00242e swap_screens_wait_vbl music_start '
         'tick_pace tick_clock L_002146 fire_input L_003a26 L_002f92 L_000b38 pause_view tk_end40 tk_end42 '
         'L_000a8e fight_keys tk_down_a0 tk_down_a1 L_000940 L_00095a L_00097c L_0009ee L_000a20 L_000a36 '
         'L_000a68').split()
MENUS = 'L_00081c title_enter attract_menu story_after_load L_001eb6 L_000ca6 esc_to_title'.split()
IRQ = 'irq_level2 irq_level3'.split()
STOP_F = 'L_00085c esc_to_title reboot'.split()                  # the fight's exits (Esc, the end)
STOP_M = 'L_0008e8 L_000940 L_00095a L_00097c L_0009ee L_000a20 L_000a36 L_000a68 ovl_fight'.split()
GUARDED = {'jk_kick', 'jk_open',      # named in song1.i mt_song: only for song 2 with the menus' half in (ovl_now)
           'ai_round',                  # called through ovl.i ovl_ai_round: only with the fight's half in
           'pf_vbl'}                   # pfload.i: from the VBL only while pf_on, the pre-fight's loads (the
                                        # menus' half in)
PER_FIGHT = ('ai.i', 'blocks.i')        # their memory reloads with the fight's half (fresh each fight)
SLOT_SCRATCH = {'hg_n', 'hg_k', 'hg_div'}   # a fighter's: set before each use (helga.i hg_draw)
NOFALL = ('rts', 'rte', 'bra', 'jmp', 'dc', 'dcb', 'incbin', 'ds')
ONE = ('clr', 'st', 'sf', 'not', 'neg', 'negx', 'tas', 'nbcd', 'scc', 'scs', 'seq', 'sne', 'smi', 'spl')
NOWRITE = ('tst', 'cmp', 'cmpi', 'cmpa', 'btst', 'jsr', 'jmp', 'bsr', 'bra', 'pea', 'lea', 'chk')


def table(path):
    t = {}
    for line in open(path, errors='replace'):
        m = re.match(r'^(\w+)\s+([AE]):([0-9A-F]+)\s*$', line)
        if m:
            t[m.group(1)] = (m.group(2), int(m.group(3), 16))
    return t


def strip(text):                        # (a macro's line mark, a local label)
    return re.sub(r'^(\d+M\s+)?(\.\w+:?\s*)?', '', text.strip())


def main():
    args = sys.argv[1:]
    end = int(args[args.index('--end') + 1], 0) if '--end' in args else 0x17234
    slots = args[args.index('--slot') + 1:] if '--slot' in args else []
    slots = slots[:next((i for i, a in enumerate(slots) if a.startswith('--')), len(slots))]
    img, ovl = [a for a in args if not a.startswith('--') and not re.match(r'^(0x)?[0-9a-fA-F]+$', a)
                and a not in slots][:2]
    ti, to = table(img), table(ovl)
    area = ti['OVL_AREA'][1]
    half = lambda t: {n for n, (k, v) in t.items() if k == 'A' and area <= v < end and n != 'OVL_AREA'}
    t_half, f_half = half(ti), half(to)
    segs = [T.parse(img), [r for r in T.parse(ovl) if area <= r[0] < end]]
    labels = {r[2] for s in segs for r in s if r[2]}
    edges, last, order, src = defaultdict(set), {}, [], {}
    for rows in segs:
        for addr, s, label, text in rows:
            if label is None:
                continue
            src.setdefault(label, s)
            tx = strip(text)
            if tx:
                last[label] = tx.split(None, 1)[0].lower()
            if not order or order[-1] != label:
                order.append(label)
            for w in T.WORD.findall(text):
                if w in labels and w != label:
                    edges[label].add(w)
        order.append(None)
    for a, b in zip(order, order[1:]):
        if a and b and last.get(a, '').split('.')[0] not in NOFALL:
            edges[a].add(b)

    def reach(roots, stops):
        par = {r: None for r in roots if r in labels}
        todo = list(par)
        while todo:
            x = todo.pop()
            for y in edges[x]:
                if y not in par and y not in stops and y not in GUARDED:
                    par[y] = x
                    todo.append(y)
        return par

    bad = 0
    for name, roots, stops, wrong in (('the fight', FIGHT, STOP_F, t_half), ('the menus', MENUS, STOP_M, f_half),
                                      ('the interrupts', IRQ, (), t_half | f_half)):
        par = reach(roots, stops)
        for h in sorted(set(par) & wrong):
            chain, x = [], h
            while x is not None and len(chain) < 8:
                chain.append(x)
                x = par[x]
            print(f'overlay: {name} reach {h}, in the other half: {" <- ".join(chain)}')
            bad += 1
    for rows in segs:
        for addr, s, label, text in rows:
            t = strip(text)
            parts = t.split(None, 1)
            if not parts:
                continue
            base = parts[0].lower().split('.')[0]
            if base in ('dc', 'ds', 'dcb', 'include', 'incbin') or base.startswith('b') or base in NOWRITE:
                continue
            ops, depth, cur = [], 0, ''
            for ch in (parts[1] if len(parts) > 1 else ''):
                depth += (ch == '(') - (ch == ')')
                if ch == ',' and depth == 0:
                    ops.append(cur)
                    cur = ''
                else:
                    cur += ch
            ops.append(cur)
            dest = ops[0] if (base in ONE or len(ops) == 1) else ops[-1]
            for w in T.WORD.findall(dest):
                if (w in t_half or w in f_half) and src.get(w) not in PER_FIGHT:
                    print(f'overlay: {w} ({src.get(w)}) is written ({s}: {t[:40]}): state in a half, lost at a swap')
                    bad += 1
    for lst in slots:                       # the fighters' slots: a fight's only
        rows = T.parse(lst)
        own = {r[2] for r in rows if r[2]}
        for addr, s, label, text in rows:
            t = strip(text)
            parts = t.split(None, 1)
            if not parts:
                continue
            for w in T.WORD.findall(t.split(';', 1)[0]):
                if w in t_half and w not in own:
                    print(f'overlay: {lst}: {label} names {w}, in the menus\' half (a slot is in a fight only)')
                    bad += 1
            base = parts[0].lower().split('.')[0]
            if base in ('dc', 'ds', 'dcb', 'include', 'incbin') or base.startswith('b') or base in NOWRITE:
                continue
            ops, depth, cur = [], 0, ''
            for ch in (parts[1] if len(parts) > 1 else ''):
                depth += (ch == '(') - (ch == ')')
                if ch == ',' and depth == 0:
                    ops.append(cur)
                    cur = ''
                else:
                    cur += ch
            ops.append(cur)
            dest = ops[0] if (base in ONE or len(ops) == 1) else ops[-1]
            for w in T.WORD.findall(dest):
                if (w in own and w not in SLOT_SCRATCH) or (w in f_half and src.get(w) not in PER_FIGHT):
                    print(f'overlay: {lst}: {w} is written ({t[:40]}): state in a slot or a half, lost')
                    bad += 1
    print(f'overlay check: {len(t_half)} labels in the menus\' half, {len(f_half)} in the fight\'s, '
          f'{len(slots)} slots, {bad} problems')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
