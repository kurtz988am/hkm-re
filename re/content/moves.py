#!/usr/bin/env python3
"""Convert content/moves.txt into src/moves.i (the damage tables: DIFFICULTY BALANCED, src/damage.i),
with what each character can do (char_can: engine.i en_can).

usage: moves.py MOVES.TXT GAME_0800.BIN OUT.I [FRAMES.TXT]   (FRAMES.TXT: the remaster's tables,
       build/sheets/frames.txt, content/frames.py: its char_can under AV)

Sections [base], [push], [override], [strength], [character], [toughness], [balanced] (computer; remaster, the
remaster's own, optional): a name (words) then its number(s);
[override] lines are a character, a move, then the points. '#' starts a comment. Out: dmg_base (per
character, Kwon .. Merkeva: a word per move in the engine's move order EM_PUNCH .. EM_FLYSPIN, then the
charge, the bottle; [base] with the character's overrides), dmg_str (light, medium, strong), dmg_char (Kwon ..
Merkeva), dmg_level (ten words, by the opponent's place). Also used by model/ticks.py (load, base, can).

char_can (a word per character, bit n: EM_* 1-10, then CAN_CROUCH, _B, _D, CAN_JUMP; engine.i): the moves
whose frame is a picture of its own, not the stance's (frame 15) in the character's frame table (user,
6c: a move without its picture does nothing).
"""
import re
import struct
import sys

ORG = 0x800
STANCE = 15
# char_can's bits: the frame each shows (EM_PUNCH .. EM_FLYSPIN, crouch, crouch $B / $D, jump)
CAN_FRAMES = [(1, 0xE), (2, 0xA), (3, 0xA), (4, 4), (5, 5), (6, 5), (7, 3), (8, 2), (9, 2),
              (11, 0xC), (12, 0xB), (13, 0xD), (14, 0)]
SPECIALS = {'brutus': 10}             # EM_CHARGE: his own move, with his horns-down picture

SECTIONS = {
    'base': ['punch', 'high kick', 'spin kick', 'crouch punch', 'sweep', 'spin sweep', 'jump kick',
             'flying kick', 'flying spin', 'charge', 'bottle'],
    'strength': ['light', 'medium', 'strong'],
    'character': ['kwon', 'igor', 'shepski', 'maria', 'helga', 'miguel', 'brutus', 'hans', 'franz', 'sagan',
                  'merkeva'],
    'balanced': ['computer'],
}
SECTIONS['push'] = SECTIONS['base']
SECTIONS['temperament'] = SECTIONS['character']
SECTIONS['toughness'] = SECTIONS['character']
SECTIONS['jump'] = SECTIONS['character']
LIMITS = {'base': (0, 47), 'strength': (1, 400), 'character': (1, 400), 'balanced': (1, 5000), 'push': (0, 15),
          'temperament': (-100, 400), 'toughness': (25, 400), 'jump': (0, 200)}
ATTACK_H = 32                         # (model/ticks.py: a jump attack shows at the first update at or below it
                                      # after the top)
PLACES = 10


def die(msg):
    sys.exit(f'moves.txt: {msg}')


def load(path):
    """{section: {name: value or [values]}, 'override': {(character, move): value}}, checked."""
    out, cur = {s: {} for s in list(SECTIONS) + ['override', 'no spin', 'no move', 'remaster']}, None
    for n, line in enumerate(open(path, encoding='utf-8'), 1):
        s = line.split('#', 1)[0].strip()
        if not s:
            continue
        if s.startswith('['):
            cur = s.strip('[]').strip().lower()
            if cur not in out:
                die(f'line {n}: unknown section [{cur}]')
            continue
        if cur is None:
            die(f'line {n}: outside a section')
        words = s.split()
        num = lambda w: w.isdigit() or (w[:1] == '-' and w[1:].isdigit())
        nums = [w for w in words if num(w)]
        name = ' '.join(w for w in words if not num(w)).lower()
        if cur == 'remaster':                     # character, character | toughness, percent; or a move, its
            char, _, field = name.partition(' ')  # points (as [override]); "all", a move: its base points
            if field == 'temperament' and char in SECTIONS['character']:   # (its three: aggression, caution,
                lo, hi = LIMITS['temperament']                            # desperation)
                if len(nums) != 3 or not all(lo <= int(v) <= hi for v in nums):
                    die(f'line {n}: [remaster] temperament wants three numbers, {lo} .. {hi}')
                out[cur][(char, field)] = [int(v) for v in nums]
                continue
            if (char not in SECTIONS['character'] and not (char == 'all' and field in SECTIONS['base'])) \
                    or field not in ('character', 'toughness') + tuple(SECTIONS['base']) or len(nums) != 1:
                die(f'line {n}: [remaster] wants a character, "character", "toughness", "temperament" or a move, '
                    f'and the number(s)')
            out[cur][(char, field)] = int(nums[0])
            continue
        if cur == 'no move':                      # a character and a move
            char, _, move = name.partition(' ')
            if char not in SECTIONS['character'] or move not in SECTIONS['base'][:9] or nums:
                die(f'line {n}: [no move] wants a character and a floor or jump move')
            out[cur][char] = out[cur].get(char, 0) | 1 << (SECTIONS['base'].index(move) + 1)
            continue
        if cur == 'no spin':                      # a character, alone on its line
            if name not in SECTIONS['character'] or nums:
                die(f'line {n}: [no spin] wants a character')
            out[cur][name] = True
            continue
        if cur == 'override':
            char, _, move = name.partition(' ')
            if char not in SECTIONS['character'] or move not in SECTIONS['base'] or len(nums) != 1:
                die(f'line {n}: [override] wants a character, a move and the points')
            lo, hi = LIMITS['base']
            if not lo <= int(nums[0]) <= hi:
                die(f'line {n}: {lo} .. {hi}')
            out[cur][(char, move)] = int(nums[0])
            continue
        if cur == 'balanced' and name == 'remaster':   # (optional: the remaster's own, else computer's)
            if len(nums) != PLACES:
                die(f'line {n}: "remaster" wants {PLACES} numbers')
            out[cur][name] = [int(v) for v in nums]
            continue
        if name not in SECTIONS[cur]:
            die(f'line {n}: [{cur}] has no "{name}" (one of: {", ".join(SECTIONS[cur])})')
        want = PLACES if cur == 'balanced' else 4 if cur == 'jump' else 3 if cur in ('push', 'temperament') else 1
        if len(nums) != want:
            die(f'line {n}: "{name}" wants {want} number(s)')
        lo, hi = LIMITS[cur]
        vals = [int(v) for v in nums]
        if any(not lo <= v <= hi for v in vals):
            die(f'line {n}: "{name}": {lo} .. {hi}')
        out[cur][name] = vals if cur in ('balanced', 'push', 'temperament', 'jump') else vals[0]
    for sec, names in SECTIONS.items():
        for name in names:
            if name not in out[sec]:
                die(f'[{sec}] lacks "{name}"')
    top = max(list(out['base'].values()) + list(out['override'].values()))
    if top * max(out['strength'].values()) * max(out['character'].values()) // 100 > 0xFFFF:
        die('base x strength x character / 100 must stay below 65536 (damage.i)')
    if top * max(out['strength'].values()) * max(out['character'].values()) // 100 \
            * max(out['toughness'].values()) // 100 > 0xFFFF:
        die('base x strength x character x toughness / 10000 must stay below 65536 (damage.i)')
    return out


def arc(height, up):
    """Heights above the floor, update by update (as model/ticks.py arc): up `up` updates to `height`,
    the same down, then the floor."""
    rise = [round(height * (1 - (1 - t / up) ** 2)) for t in range(1, up + 1)]
    return rise + rise[-2::-1] + [0]


def attack_place(table):
    top = table.index(max(table))
    return next(t for t in range(top, len(table)) if table[t] <= ATTACK_H)


def base(t, char, move):
    """A character's base points for a move: [override], else [base]."""
    return t['override'].get((char, move), t['base'][move])


def base_av(t, char, move):
    """The remaster's: its [remaster] points for the move, else its [override], else its [remaster] "all" line's,
    else [base]."""
    if (char, move) in t['remaster']:
        return t['remaster'][char, move]
    if (char, move) in t['override']:
        return t['override'][char, move]
    return t['remaster'].get(('all', move), t['base'][move])


def frame_offsets(image, char):
    """The character's frame table: each frame's sheet offset (Kwon's table at $25E0, the others' by
    the pointers at $2594)."""
    w = lambda a: struct.unpack('>H', image[a - ORG:a - ORG + 2])[0]
    t = 0x25E0 if char == 0 else struct.unpack('>I', image[0x2594 + 4 * (char - 1) - ORG:0x2598 + 4 * (char - 1) - ORG])[0]
    return [w(t + 8 * i) for i in range(16)]


def remaster_offsets(path):
    """content/frames.py's extended tables (build/sheets/frames.txt): {character: [offset by frame, 0-15]}."""
    out, cur = {}, None
    for line in open(path):
        s = line.split('#', 1)[0].strip()
        m = re.fullmatch(r'\[(\w+)\]', s)
        if m:
            cur = out.setdefault(SECTIONS['character'].index(m.group(1).lower()), [0] * 16)
        elif s and cur is not None:
            f, off = (int(v) for v in s.split()[:2])
            if f < 16:
                cur[f] = off
    return out


def can(image, remaster=None):
    """char_can: per character, the bits of what it has a picture for (remaster: its extended table)."""
    out = []
    for c in range(len(SECTIONS['character'])):
        offs = (remaster or {}).get(c) or frame_offsets(image, c)
        bits = sum(1 << bit for bit, frame in CAN_FRAMES if offs[frame] != offs[STANCE])
        name = SECTIONS['character'][c]
        out.append(bits | (1 << SPECIALS[name] if name in SPECIALS else 0))
    return out


def main():
    src, game, dst = sys.argv[1:4]
    t = load(src)
    image = open(game, 'rb').read()
    cans = can(image)
    re_cans = can(image, remaster_offsets(sys.argv[4])) if len(sys.argv) > 4 else cans
    spins = (1 << 3) | (1 << 6) | (1 << 9)    # EM_SPINKICK, EM_SPINSWEEP, EM_FLYSPIN: the remaster's [no spin]
    re_cans = [v & ~spins if c in t['no spin'] else v for c, v in zip(SECTIONS['character'], re_cans)]
    re_cans = [v & ~t['no move'].get(c, 0) for c, v in zip(SECTIONS['character'], re_cans)]
    words = lambda sec: ','.join(str(t[sec][n]) for n in SECTIONS[sec])
    lines = ['; moves.i - generated by content/moves.py from content/moves.txt: do not edit.',
             'dmg_base:\t\t\t\t\t; Kwon .. Merkeva: EM_PUNCH .. EM_CHARGE, the bottle']
    rows = lambda f: ['\tdc.w\t' + ','.join(str(f(t, c, m)) for m in SECTIONS['base']) + f'\t; {c}'
                      for c in SECTIONS['character']]
    if rows(base) == rows(base_av):
        lines += rows(base)
    else:                                         # (the remaster's own points: [remaster])
        lines += ['\tifnd\tAV'] + rows(base) + ['\telse'] + rows(base_av) + ['\tendc']
    lines += ['dmg_str:\tdc.w\t' + words('strength') + '\t; light, medium, strong (percent)',
              '\tifnd\tAV',
              'dmg_char:\tdc.w\t' + words('character') + '\t; Kwon .. Merkeva (percent)',
              'dmg_tough:\tdc.w\t' + words('toughness') + '\t; Kwon .. Merkeva: the damage taken (percent)',
              '\telse\t\t\t\t\t; (the remaster: content/moves.txt [remaster] in place)',
              'dmg_char:\tdc.w\t' + ','.join(str(t['remaster'].get((c, 'character'), t['character'][c])) for c in SECTIONS['character']) + '\t; Kwon .. Merkeva (percent)',
              'dmg_tough:\tdc.w\t' + ','.join(str(t['remaster'].get((c, 'toughness'), t['toughness'][c])) for c in SECTIONS['character']) + '\t; Kwon .. Merkeva: the damage taken (percent)',
              '\tendc',
              '\tifnd\tAV',
              'dmg_level:\tdc.w\t' + ','.join(map(str, t['balanced']['computer']))
              + '\t; the computer: by the opponent\'s place (percent)',
              '\telse',
              'dmg_level:\tdc.w\t' + ','.join(map(str, t['balanced'].get('remaster', t['balanced']['computer'])))
              + '\t; (the remaster\'s: [balanced] remaster)',
              '\tendc',
              'dmg_push:\t\t\t\t\t; EM_PUNCH .. the bottle: steps pushed back (light, medium, strong)']
    lines += [f'\tdc.w\t' + ','.join(map(str, t['push'][m])) + f'\t; {m}' for m in SECTIONS['base']]
    lines += ['\tifnd\tAV',
              'ai_temper:\t\t\t\t\t; Kwon .. Merkeva: the new AI\'s aggression, caution, desperation (percent)']
    lines += [f'\tdc.w\t{",".join(map(str, t["temperament"][c]))},0\t; {c}' for c in SECTIONS['character']]
    lines += ['\telse\t\t\t\t\t; (the remaster: content/moves.txt [remaster] in place)',
              'ai_temper:\t\t\t\t\t; Kwon .. Merkeva: the new AI\'s aggression, caution, desperation (percent)']
    lines += [f'\tdc.w\t{",".join(map(str, t["remaster"].get((c, "temperament"), t["temperament"][c])))},0\t; {c}'
              for c in SECTIONS['character']]
    lines += ['\tendc']
    lines += ['char_can:\t\t\t\t\t; Kwon .. Merkeva: what each has a picture for (engine.i en_can)']
    lines += [f'\tdc.w\t${v:04x}\t; {c}' for c, v in zip(SECTIONS['character'], cans)]
    lines += ['\tifd\tAV',
              'char_can_av:\t\t\t\t; the remaster, GAMEPLAY ENHANCED: by its frame tables (content/frames.py)']
    lines += [f'\tdc.w\t${v:04x}\t; {c}' for c, v in zip(SECTIONS['character'], re_cans)]
    lines += ['; The remaster, GAMEPLAY ENHANCED: each one\'s jump (moves.txt [jump]): its arcs (straight, forward /',
              '; back: heights a turbo update), where a jump attack shows on each, their length, the updates',
              '; going up, the walk steps an update, the dive (engine.i en_arc, en_landing, en_jump_x;',
              '; jumps.i en_dive; ai.i ai_arc).',
              'jump_tab:']
    arcs = []
    for c in SECTIONS['character']:
        h, up, steps, dive = t['jump'][c]
        if not (h and up and steps) or dive > 2:
            die(f'[jump] {c}: height, updates and steps at least 1; dive 0, 1 or 2 (an elbow drop: jumps.i)')
        a0, a1 = arc(32 * h // 100, up), arc(64 * h // 100, up)
        lines.append(f'\tdc.l\tjarc0_{c},jarc1_{c}\n\tdc.b\t{attack_place(a0)},{attack_place(a1)},{len(a0)},{up},'
                     f'{steps},{dive},0,0\t; {c}')
        arcs += [f'jarc0_{c}:\tdc.b\t' + ','.join(map(str, a0)), f'jarc1_{c}:\tdc.b\t' + ','.join(map(str, a1))]
    lines += arcs + ['\teven', '\tendc']
    open(dst, 'w').write('\n'.join(lines) + '\n')


if __name__ == '__main__':
    main()
