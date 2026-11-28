#!/usr/bin/env python3
"""A variation on the fights' tune (user 2026-11-13: "a significant variation on the fight tune that plays in
game, using its samples and the new ones"): song 1's fights' version (two semitones down, G minor: G | A# C;
the korg lead, its slides halved; rows of 3 and 4 ticks) through content/fight_song.py's industrial rig. Its
DNA kept: the funbass's 16ths (song 1's own line), the lead's hook (D C D C A# G) and its riff (F G F C D),
the hallbrass stabs on the off-beats; new: the drum machine (kick, gated snare, the hi-hat between them on
channel 0), the guitar doubling the bass's rhythm on the roots in a 3-3-2 gallop, the riff as open power
chords, a half-time breakdown of held chords over a drone, the hook an octave up.

Samples: the new ones (fight_song.py: kick, snare, chug, open, chord, metal) and song 1's, resident in a
fight (funbass, hallbrass's first 1,200 bytes, hihat2, the korg lead); not popsnare2 nor
bassdrum1 (the new ones would take their place). The guitar 18 cents up (funbass is at concert pitch, our
samples, as song 1's strings and korg, 18 cents flat; the held loop 254 bytes: 4 cents flat).

Channels as song 1's (the sounds, sfx.i, take 2 for the impacts and 1 for the voices, as they did): 0 the
funbass (and the swing's F), 1 the lead / stabs / shaker, 2 the guitar, 3 the drum machine and the hi-hat
(sfx_channels: the impacts' channel 2 the guitar's, not the kit's).

usage: fight_variation.py OUT.ust [--game BUILD_DIR] [--mod OUT.mod] [--wav OUT.wav] [--seconds N] [--solo chN]
       fight_variation.py --finish [--force]   its own samples, synthesised, kept as the game's (content/
                                               finished.py: the build then reads them, and makes none)"""
import os
import struct
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fight_song as fs                                   # noqa: E402
import finished                                           # noqa: E402
import music_lab as ml                                    # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
SONG1 = os.path.join(HERE, '..', 'assets', 'music', 'hkmone.ust')
# the game's shared sample pointer list's numbers (samples.i): song 1's own kept (funbass 1, hallbrass 3, the
# korg lead 4, hihat2 13), the new ones in the places no song plays any more (5 strings3, 6 pingbells, 8 nice,
# 9 analogstring) and in popsnare2's and bassdrum1's (14, 15: song 2's drums the new ones too, user)
NUM = {'funbass': 1, 'hallbrass': 3, 'korg': 4, 'chug': 5, 'open': 6, 'chord': 8, 'metal': 9, 'glead': 12,
       'hihat': 13, 'snare': 14, 'kick': 15}             # (glead: the rock tune's lead, fight_rock.py: the held
                                                         # chord's loop in half its length, an octave up; in
                                                         # smash1's place, which no song plays; not this song's)
SLOTS = sorted(NUM, key=NUM.get)
VOL = {'kick': 64, 'snare': 60, 'chug': 64, 'open': 64, 'chord': 26, 'metal': 44, 'funbass': 56,
       'hallbrass': 30, 'hihat': 26, 'korg': 47, 'glead': 18}
fs.S.clear()
fs.S.update(NUM)
T = fs.Track
TRANSPOSE = -2


def song1_track(pat, ch, sample, slides_half=False, octave=0, keep=None):
    """Song 1's channel `ch` of pattern `pat` (the fights' version: two semitones down; its slides halved),
    on our `sample`; `octave` up or down; rows outside `keep` (a range) left out."""
    s = ml.Song(open(SONG1, 'rb').read())
    t = T()
    for r in range(64):
        if keep and r not in keep:
            continue
        p, smp, eff, prm, _ = s.cell(pat, r, ch)
        if not (p or smp):
            continue
        if p in ml.PER:
            i = min(max(ml.PER.index(p) + TRANSPOSE + 12 * octave, 0), len(ml.PER) - 1)
            t.rows[r][0] = ml.PER[i]
        t.rows[r][1] = fs.S[sample]
        if eff in (1, 2) and prm:
            t.rows[r][2:] = [eff, max(1, prm // 2) if slides_half else prm]
    return t


# the roots, a half bar each: G | A# C (song 1's A | C D, two down); the guitar's registers
ROOT = {'G': 'G-2', 'A': 'A#1', 'C': 'C-2', 'F': 'F-2', 'D': 'D-2'}
HALF = ['G', 'G', 'A', 'C']


def gallop(pat, roots=HALF, vol_c=40, vol_o=52):
    """The guitar over the progression: per half bar (8 sixteenths) a string, O open, c chug, . rest, on that
    half bar's root."""
    t = T()
    for h, root in enumerate(roots):
        for i, c in enumerate(pat[h % len(pat)]):
            row = 16 * h + 2 * i
            if c == 'O':
                t.at(row, ROOT[root], 'open', 0xC, vol_o)
            elif c == 'c':
                t.at(row, ROOT[root], 'chug', 0xC, vol_c)
    return t


def kit(bars):
    """Channel 0: K kick, s snare, h hi-hat (between them: one channel), T t f toms (the kick up), m metal."""
    t = T()
    for b, pat in enumerate(bars):
        for i, c in enumerate(pat):
            row = 32 * b + 2 * i
            if c == 'K':
                t.at(row, 'A-1', 'kick')
            elif c == 's':                                # (popsnare2 for the snare: song 1's notes, two down)
                t.at(row, 'A#2' if os.environ.get('POPSNARE') else 'D-2', 'snare')
            elif c == 'h':
                t.at(row, 'C-3', 'hihat')
            elif c in 'Ttf':
                t.at(row, {'T': 'C-2', 't': 'E-2', 'f': 'A-1'}[c], 'kick')
            elif c == 'm':
                t.at(row, 'C-2', 'metal')
    return t


def stabs():
    """Song 1's hallbrass stabs (its channel 3: the off-beats), two down, with a metal clank on each bar's
    last off-beat."""
    t = song1_track(0, 3, 'hallbrass')
    src, last = ml.Song(open(SONG1, 'rb').read()), 0
    for r in range(64):                                   # (its kick and snare: the drum machine's now; a row
        smp = src.cell(0, r, 3)[1] or last                # without a sample replays the last one)
        last = smp
        if t.rows[r][1] and smp != 3:
            t.rows[r] = [0, 0, 0, 0]
    t.at(30, 'C-2', 'metal', 0xC, 40).at(62, 'D#2', 'metal', 0xC, 40)
    if os.environ.get('STABS') == 'metal':               # (a trial: the stabs' room for the jingle's popsnare2)
        for r in range(64):
            if t.rows[r][1] == fs.S['hallbrass']:
                t.rows[r] = [fs.per('G-2' if r % 16 < 8 else 'C-2'), fs.S['metal'], 0xC, 34]
    return t


def score():
    P = {}
    # the drum machine (and the hi-hat)
    D = kit(['K.hKs.h.K.h.s.hh', 'K.hKs.h.K.h.s.hK'])
    D_fill = kit(['K.hKs.h.K.h.s.hh', 'K.hKs.h.K.TtTfTf'])
    D_half = kit(['K.hhm.h.s.hhh.hm', 'K.hhm.hKs.h.TtTf'])   # (fuller: user 2026-11-13, "a bit empty")
    D_drive = kit(['KhhKshhhKhhKshhh', 'KhhKshhhKhhKsTtT'])
    # the guitar
    G_groove = gallop(['OccOccOc'])
    G_hook = gallop(['Occ.cc.c', 'O.c.c.c.'], vol_c=34, vol_o=44)   # (under the lead: lighter)
    G_riff = T()                                          # (the lead's riff, F G F C D, as open chords)
    for row, nt in ((0, 'F-2'), (2, 'G-2'), (4, 'F-2'), (8, 'C-2')):
        G_riff.at(row, nt, 'open', 0xC, 56)
    fs.held(G_riff, 12, 'D-2', 20, vol=54, slide='A#1')   # (a fall-off at the bar's end)
    g2 = gallop(['OccOccOc'], roots=['G', 'G', 'A', 'C'])
    for r in range(32, 64):
        G_riff.rows[r] = g2.rows[r]
    G_riff2 = T()
    for row, nt in ((0, 'F-2'), (2, 'G-2'), (4, 'F-2'), (8, 'C-2')):
        G_riff2.at(row, nt, 'open', 0xC, 56)
    fs.held(G_riff2, 12, 'D-2', 20, vol=54, slide='A#1')
    for row, nt in ((32, 'F-2'), (34, 'G-2'), (36, 'F-2'), (40, 'C-2')):
        G_riff2.at(row, nt, 'open', 0xC, 56)
    fs.held(G_riff2, 44, 'A#1', 4, vol=56)              # (the bass moves to C on row 48: held on, the A# clashed
    fs.held(G_riff2, 48, 'C-2', 16, vol=56, slide='G-2', slide_rows=6)   # with it, user 2026-11-13; it follows
                                                         # the bass, then slides up into the breakdown's G)
    G_break = T()
    fs.held(G_break, 0, 'G-2', 32, vol=50, slide='A#1')   # (along the neck: G down into A#, A# up into C)
    fs.held(G_break, 32, 'A#1', 16, vol=50, slide='C-2', slide_rows=2)
    fs.held(G_break, 48, 'C-2', 16, vol=50)
    G_break2 = T()                                       # (its second time: the held G, then chugs into the drive)
    fs.held(G_break2, 0, 'G-2', 32, vol=50, slide='A#1')
    gb = gallop(['OccOccOc'], roots=['G', 'G', 'A', 'C'], vol_c=40, vol_o=52)
    for r in range(32, 64):
        G_break2.rows[r] = gb.rows[r]
    G_drive = gallop(['cccccccc', 'OccOccOc'], vol_c=44, vol_o=56)
    G_drive.rows[60][2:] = [2, 8]                        # (the phrase's last accent dives)
    # channel 2: the lead (song 1's), the stabs, metal, the drone
    L_hook2 = song1_track(2, 1, 'korg', slides_half=True)
    L_hook3 = song1_track(3, 1, 'korg', slides_half=True)
    L_hi10 = song1_track(10, 1, 'korg', slides_half=True)
    L_hi11 = song1_track(11, 1, 'korg', slides_half=True)
    for t in (L_hi10, L_hi11):                            # (the riff's answer: a held A# then a C, the hook's
        t.at(32, 'A#2', 'korg').at(48, 'C-3', 'korg')     # notes, under the drive)
    S_stabs = stabs()
    M_riff = fs.hats(['m.....m.....n...', 'm.....m...M...n.'])
    for r in range(64):
        if M_riff.rows[r][1]:
            M_riff.rows[r][1] = fs.S['metal']
    L_break = T()                                        # (a slow line over the held chords: song 1's opening
    for row, nt in ((0, 'G-2'), (20, 'F-2'), (24, 'G-2'), (32, 'A#2'), (48, 'C-3'), (56, 'D-3')):   # long notes, G A# C,
        L_break.at(row, nt, 'korg', 0xC, 40)                                                         # and passing ones)
    # the funbass: song 1's line; the breakdown's, its roots only
    B = song1_track(0, 0, 'funbass')
    B_half = song1_track(0, 0, 'funbass', keep=range(0, 64, 4))   # (song 1's line at half density)

    P['intro'] = [B, S_stabs, D, T()]                    # (the groove without the guitar, twice first: user
    P['groove'] = [B, S_stabs, D, G_groove]             # 2026-11-13; the loop's restart past it, song1.i)
    P['hook2'] = [B, L_hook2, D, G_hook]
    P['hook3'] = [B, L_hook3, D_fill, G_hook]
    P['riff'] = [B, M_riff, D, G_riff]
    P['riff2'] = [B, M_riff, D_fill, G_riff2]
    P['break'] = [B_half, L_break, D_half, G_break]
    P['break2'] = [B_half, L_break, D_half, G_break2]
    P['drive10'] = [B, L_hi10, D_drive, G_drive]
    P['drive11'] = [B, L_hi10, D_fill, G_drive]          # (song 1's pattern 11 differs from 10 by a slide's
                                                         # speed only: one track, 128 bytes, song 1's place)
    order = ['intro', 'groove', 'hook2', 'hook3', 'riff', 'riff2', 'break2', 'drive10', 'drive11', 'hook2',
             'hook3', 'groove', 'groove']                # (user 2026-11-13: the intro once, the groove once, then
                                                         # the loop, from the hook (RESTART), its two grooves last)                           # (the groove twice first, user 2026-11-13; the loop
                                                         # back to it from the hook; the breakdown once, its
                                                         # second pattern only: user, fr_08)
    if os.environ.get('ORDER'):
        order = os.environ['ORDER'].split(',')
    return sfx_channels(P), order


def sfx_channels(P):
    """The patterns written [bass, lead, kit, guitar]: in the game the guitar on channel 2, the kit on 3 (user
    2026-11-13: "the sound effects eat so much into this version: they weren't eating into the original song1
    at all"; yes to the swap). The impacts take channel 2 (sfx.i): the original had its hi-hats and a snare
    there, its kick, other snare and brass on 3; with the whole kit on 2 each blow stopped the beat. Now it
    takes a chug or two. The voices' channel 1 as before (the lead: its note resumed, sx_vbl)."""
    return {nm: [t[0], t[1], t[3], t[2]] for nm, t in P.items()}


# RPERC (user 2026-11-13: "variants of the HKM fight song remix that use other percussion than the metal
# clank"): the clank's hits (the stabs' bar ends, the riffs' clanks, the breakdown's kit) on a hand percussion
# of ours (percussion.py) instead, the song as it is otherwise: its low hits (C-2 and below) the instrument's
# low note, the others its high one; its volumes scaled to the instrument. The log drum's notes G and D (the
# song's key: G).
# Taken (user 2026-11-13, of fr_12_conga .. _log: "update it with fr_12_shaker"): the shaker, in the game;
# RPERC=metal the clank again.
RPERC = os.environ.get('RPERC', 'shaker')
if RPERC == 'metal':
    RPERC = ''
RP = {'conga': ('A-1', 'D#2', 1.25), 'wood': ('C-2', 'F-2', 1.05), 'clap': ('G-2', 'G-2', 1.27),
      'shaker': ('C-3', 'C-3', 1.2), 'log': ('G-2', 'D-3', 1.05)}


def hands(t):
    lo, hi, f = RP[RPERC]
    out = T()
    out.rows = [list(r) for r in t.rows]
    for r in out.rows:
        if r[1] == NUM['metal'] and r[0]:
            r[0] = fs.per(lo if r[0] >= fs.per('C-2') else hi)
            if r[2] == 0xC:
                r[3] = min(64, round(r[3] * f))
    return out


def resident():
    img = open(fs.ORIG, 'rb').read()
    at = lambda a, n: img[a - 0x800:a - 0x800 + n]
    r = fs.resident()
    r['funbass'] = (bytes(4) + at(0x48f0, 6500)[4:], 0, 2)
    r['hallbrass'] = (bytes(4) + at(0x8900, 1200)[4:], 0, 2)
    return r


GLEAD_LEN = 112                                          # (the rock tune's lead: the held chord's loop in 126
                                                         # bytes for 254, an octave up; the tune 2 semitones up
                                                         # since (fight_rock.py TUNE): 126 / 2 ^ (2 / 12), even)

def own_samples():
    """The remix's own samples, synthesised (fight_song.py; the clank's place a hand percussion, percussion.py)."""
    samples = {'chord': fs.power_chord_loop(254), 'chug': fs.chug(18), 'open': fs.open_hit(18), 'kick': fs.kick(),
               'snare': fs.snare(), 'metal': fs.metal(), 'glead': fs.power_chord_loop(GLEAD_LEN)}
    if RPERC:
        import percussion as pc
        samples['metal'] = pc.MAKE[RPERC]()
    return samples


def build():
    # (the game's set as kept, assets/sound/music/remix*: content/finished.py; a trial's, or none kept: made here)
    kept = finished.load('remix') if RPERC == 'shaker' else None
    samples = dict(kept) if kept else own_samples()
    samples.update(resident())
    if os.environ.get('POPSNARE'):                       # (a trial: popsnare2's first N bytes, faded, the snare)
        img = open(fs.ORIG, 'rb').read()
        n = int(os.environ['POPSNARE'])
        x = np.frombuffer(img[0x135a8 + 8500 - 0x800:0x135a8 + 8500 - 0x800 + n], np.int8).astype(float)
        x[-min(400, n // 3):] *= np.linspace(1, 0, min(400, n // 3))
        x[:4] = 0
        samples['snare'] = (np.round(x).astype(np.int8).tobytes(), 0, 2)
    P, order = score()
    if RPERC:                                            # (hand percussion in the clank's place: sample 9,
        P = {nm: [hands(t) for t in tracks] for nm, tracks in P.items()}   # own_samples)
    names = list(dict.fromkeys(order))
    hdr = bytearray(600)
    hdr[:20] = b'hkm fight remix'.ljust(20, b'\0')
    data = []
    for i in range(15):                                  # (by the shared list's numbers; the others empty)
        h = 20 + 30 * i
        nm = next((k for k, n in NUM.items() if n == i + 1), None)
        if nm is None:
            hdr[h + 22:h + 30] = struct.pack('>HBBHH', 0, 0, 0, 0, 1)
            continue
        raw, rs, rl = samples[nm]
        hdr[h:h + 22] = nm.encode().ljust(22, b'\0')
        vol = min(64, round(VOL[nm] * RP[RPERC][2])) if RPERC and nm == 'metal' else VOL[nm]
        hdr[h + 22:h + 30] = struct.pack('>HBBHH', len(raw) // 2, 0, vol, rs, max(1, rl // 2))
        data.append(raw)
    hdr[470] = len(order)
    hdr[471] = RESTART                                   # (the loop's start: song1.i mt_restart reads MT_RESTART)
    for i, nm in enumerate(order):
        hdr[472 + i] = names.index(nm)
    pats, distinct = bytearray(), set()
    for nm in names:
        tracks = list(P[nm])
        t0 = T()
        t0.rows = [list(r) for r in tracks[0].rows]
        fs.swing(t0)
        tracks[0] = t0
        for c, t in enumerate(tracks):
            distinct.add(t.key())
        for r in range(64):
            for c in range(4):
                p, s, e, q = tracks[c].rows[r]
                pats += bytes([(p >> 8) & 0xF, p & 0xFF, (s << 4) | e, q])
    return bytes(hdr) + bytes(pats) + b''.join(data), len(distinct), len(order)


RESTART = 2                                              # the loop back to here, the hook (song1.i)
NEW = ['snare', 'kick', 'chug', 'open', 'chord', 'metal', 'glead']   # (in popsnare2's and bassdrum1's place:
                                                         # samples.i)
MT_TIMER = 14188                                         # its tick: CIA-B's timer (709,379 / 14,188: 50 a second;
                                                         # in its game header's bytes 18-19: ctl.i mt_tempo)
NEW_ROOM = 5100
HB_LEN = 1200


def halves(mod):
    """The patterns as 32-row half tracks (song1.i mt_cell): a table, per pattern, its 2 halves' 4 channels'
    offsets (words, from the table: pattern x 8 + half x 4 + channel), then each distinct half once (32
    rows of 4 bytes)."""
    npat = max(mod[472:472 + mod[470]]) + 1
    pats = mod[600:600 + 1024 * npat]
    seen, order, tab = {}, [], []
    for p in range(npat):
        for h in range(2):
            for c in range(4):
                t = b''.join(pats[1024 * p + 16 * r + 4 * c:1024 * p + 16 * r + 4 * c + 4]
                             for r in range(32 * h, 32 * h + 32))
                if t not in seen:
                    seen[t] = len(order)
                    order.append(t)
                tab.append(seen[t])
    base = 2 * len(tab)
    table = struct.pack(f'>{len(tab)}H', *(base + 128 * i for i in tab))
    data = table + b''.join(order)
    for p in range(npat):                                # (read back as mt_cell does: the patterns again)
        for r in range(64):
            for c in range(4):
                d1 = 1024 * p + 16 * r + 4 * c
                i = ((d1 >> 7) & 0xFFFC) + ((d1 >> 2) & 3)
                o = struct.unpack('>H', data[2 * i:2 * i + 2])[0] + ((d1 & 0x1F0) >> 2)
                if data[o:o + 4] != pats[d1:d1 + 4]:
                    sys.exit(f'halves: pattern {p} row {r} channel {c} differs')
    return data, len(order)


def jingle_end(pat):
    """Song 2's patterns (the game's data, src/data/01ab20.bin: its first 1,550 bytes, the rest zeros) with
    its three last hits (pattern 1, rows 28, 30, 32: E, D, C on channels 0-2, popsnare2's in unison) on the new
    drums (user 2026-11-13, of jingle_3 .. _13: _11): channel 0 the kick an octave down, 1 the snare an octave
    down (their body), 2 the snare at the original's notes (its crack)."""
    pat = bytearray(pat)
    for r, lo in zip((28, 30, 32), ('E-2', 'D-2', 'C-2')):
        for c, smp in ((0, NUM['kick']), (1, NUM['snare'])):
            o = 1024 + 16 * r + 4 * c
            p = fs.per(lo)
            pat[o:o + 4] = bytes([(p >> 8) & 0xF, p & 0xFF, (smp << 4) | (pat[o + 2] & 0xF), pat[o + 3]])
    return bytes(pat)


def game_header(mod, timer):
    """A fight song's header in the game (user 2026-11-13: two fight songs, one per fight, in song 1's place,
    src/pfload.i): its tick's timer in its name's last two bytes (ctl.i mt_tempo); its restart, byte 471, read
    by song1.i mt_restart."""
    hdr = bytearray(mod[:600])
    if any(hdr[18:20]):
        sys.exit('the song\'s name reaches its bytes 18-19 (its tick there)')
    hdr[18:20] = struct.pack('>H', timer)
    return bytes(hdr)


def game(mod, out):
    """For the build (user 2026-11-13: the variation replaces song 1, the title's and the fights'): song 1's
    header (600 bytes), its patterns as half tracks (song1_tracks.bin), the new samples in popsnare2's and
    bassdrum1's place (song1_samples.bin, NEW_ROOM bytes) and their places and lengths (song1_samples.i);
    song 2's patterns with its last hits on the new drums (song2_patterns.bin: jingle_end)."""
    s = ml.Song(mod)
    data, nh = halves(mod)
    smp, equ, at = b'', [], 0
    for nm in NEW:
        raw = bytes(s.samples[NUM[nm] - 1])
        equ.append(f's_{nm}\tequ\ts_new+{at}\t\t\t; sample {NUM[nm]} ({len(raw)} bytes)')
        equ.append(f'{nm.upper()}_LEN\tequ\t{len(raw)}')
        smp += raw
        at += len(raw)
    if len(smp) > NEW_ROOM:
        sys.exit(f'the new samples take {len(smp)} bytes, {NEW_ROOM} at most')
    for nm, n in (('funbass', 6500), ('hallbrass', HB_LEN), ('hihat', 2000)):
        if len(s.samples[NUM[nm] - 1]) != n:
            sys.exit(f'{nm}: {len(s.samples[NUM[nm] - 1])} bytes, the game keeps {n}')
    lead = open(os.path.join(out, 'song1_lead.bin'), 'rb').read()
    if bytes(s.samples[NUM['korg'] - 1]) != lead:
        sys.exit('the korg lead differs from build/song1_lead.bin (content/song1.py)')
    open(os.path.join(out, 'song1_header.bin'), 'wb').write(game_header(mod, MT_TIMER))
    src2 = os.path.join(HERE, '..', 'src', 'data', '01ab20.bin')
    open(os.path.join(out, 'song2_patterns.bin'), 'wb').write(jingle_end(open(src2, 'rb').read()))
    open(os.path.join(out, 'song1_tracks.bin'), 'wb').write(data)
    open(os.path.join(out, 'song1_samples.bin'), 'wb').write(smp + bytes(NEW_ROOM - len(smp)))
    with open(os.path.join(out, 'song1_samples.i'), 'w') as f:
        f.write('; generated by content/fight_variation.py: the new samples in popsnare2\'s and bassdrum1\'s place\n')
        f.write('\n'.join(equ) + '\n')
    print(f'{out}: song 1 the variation: {nh} half tracks, {len(data)} bytes; the new samples {len(smp)} of '
          f'{NEW_ROOM} bytes')


def main():
    a = sys.argv[1:]
    if a and a[0] == '--finish':                         # (the own samples made and kept: content/finished.py)
        if RPERC != 'shaker':
            sys.exit('--finish: the game\'s is the shaker (RPERC: a trial)')
        return print(finished.save('remix', own_samples(), '--force' in a))
    mod, ntracks, npos = build()
    open(a[0], 'wb').write(mod)
    if '--game' in a:
        if RPERC != 'shaker':
            sys.exit('--game: the game\'s is the shaker (RPERC: a trial)')
        game(mod, a[a.index('--game') + 1])
    if '--mod' in a:
        open(a[a.index('--mod') + 1], 'wb').write(fs.to_protracker(mod))
    if '--wav' in a:
        import wave
        song = ml.Song(mod)
        mute, _ = ml.apply(song, [])
        l, r = ml.render(song, mute, None, ml.FIGHT_HZ)
        pcm = (np.stack([l, r], axis=1) / max(1.0, np.abs(np.stack([l, r])).max()) * 32000).astype('<i2')
        with wave.open(a[a.index('--wav') + 1], 'wb') as w:
            w.setnchannels(2), w.setsampwidth(2), w.setframerate(ml.RATE)
            w.writeframes(pcm.tobytes())
        print(f'{a[a.index("--wav") + 1]}: {len(l) / ml.RATE:.1f} s')
    print(f'{a[0]}: {npos} positions, {ntracks} distinct tracks')
    if '--mod' in a:
        out = a[a.index('--mod') + 1]
        open(out, 'wb').write(fs.to_protracker(mod))
        print(f'{out}: ProTracker (M.K., 31 samples)')
    if '--wav' in a:
        import wave
        song = ml.Song(mod)
        mute, _ = ml.apply(song, [f'solo {a[a.index("--solo") + 1]}'] if '--solo' in a else [])
        sec = float(a[a.index('--seconds') + 1]) if '--seconds' in a else None
        l, r = ml.render(song, mute, sec, ml.FIGHT_HZ)   # (at the game's fight tempo: ctl.i MT_FAST)
        pk = max(1.0, np.abs(np.stack([l, r])).max())
        pcm = (np.stack([l, r], axis=1) / pk * 32000).astype('<i2')
        out = a[a.index('--wav') + 1]
        with wave.open(out, 'wb') as w:
            w.setnchannels(2), w.setsampwidth(2), w.setframerate(ml.RATE)
            w.writeframes(pcm.tobytes())
        print(f'{out}: {len(l) / ml.RATE:.1f} s')


if __name__ == '__main__':
    main()
