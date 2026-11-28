#!/usr/bin/env python3
"""The game's tunes and sounds on the Atari ST's sound chip (the YM2149: three square-wave voices, one noise source
shared by them, 16 volume levels a voice): the instruments' tables for the ST's player (atari/src/st_ym.i) and
the game's (src/song1.i), and previews of it (user 2026-11-18, "Please carry on with the ST implementation"; the
plan agreed the same day: the tunes on the YM, the sounds as noise and tone, speech later and on a 1040 only).

How, each 1/50 s (the ST's player does the same each frame, from the replayer's channels as it leaves Paula's
registers in their stand-in):
- each of the Amiga's four channels: its sample, its place in it, its period and its volume;
- a sample is an instrument: a TONE (its pitch the sample's own: the period times the sample's cycle, so a note
  sounds where the Amiga's does: tone period = period * K / 256; its loudness the sample's own at that place, a
  level by 64 bytes, as measured, a looped one's at its loop's whole loudness, plus the instrument's gain and the
  channel's volume), a CHORD (a power chord: its root, a tone; YM_CHORD=arp as an arpeggio: root, fifth and octave
  in turn, a frame each: K, K7, K12, as before 2026-11-19), or a DRUM (a program: tone period, noise
  period and level by the frame, plus the channel's volume); a sound effect is a drum;
- the four channels on three voices (each song's own map: a channel's voice, or none); a drum takes the
  quietest voice for its frames, its channel's own first, a sound's before a tune's; the voice's note again after.
The YM's levels: about 3 dB a step (amplitude 2^((v - 15) / 2)); the three voices summed (the ST's one output).

usage: ym_arrange.py OUTDIR [NAME ...]    previews (from re/content): OUTDIR/NAME_ym.wav, NAME_amiga.wav (the
                                          same length); NAME: remix, fight2, tune3, jingle, win (all by default)
       ym_arrange.py --tables BUILD_DIR   BUILD_DIR/ym_songs.i (the game's: each song's samples' instruments, its
                                          channels' voices; the sounds'), BUILD_DIR/st/ym_inst.i (the kernel's)"""
import math
import os
import sys
import wave

import numpy as np

os.environ.setdefault('SET', 'fit')                       # (jingle_remix, tune3_song: tune3's kit, the fights' second song)
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import music_lab as ml                                    # noqa: E402

YM = 2000000                                              # the ST's YM2149 clock
RATE = 44100
OS = 8                                                    # (the render's oversampling)
MUTE, TONE, CHORD, DRUM = 0, 1, 2, 3
# YM_LEVELS=slices: a looped sample's level by its 64-byte slices as before 2026-11-19 (steady: its loop's
# whole loudness, env_levels); YM_CHORD=arp: a chord as root, fifth and octave a frame each as before (root:
# its root alone, a plain tone; user 2026-11-19, of the previews: "the wobble after the first lead"), for
# comparing with the renders the user heard first.
STEADY = os.environ.get('YM_LEVELS', 'steady') != 'slices'
SLICED = {'wstrings'}                                     # (looped, yet by their slices: the win tune's strings)
# Vibrato: the ST original's lead's (GAME.PRG's instrument 2: the period -2 -2 +2 +2 +2 +2 -2 -2 a frame, about 1%,
# 6.25 a second), on the new fight tune's strings (user 2026-11-19, of fight2_ym: "the only thing I'm not a fan of is
# held notes, e.g. 17-20, 28, and those in 33-36. A little variety would help"): the tone period plus
# period * VTAB / 128 by the frame, rounded (st_ym.i ym_vib, ym_vtab; the instrument's last word, ym_inst).
VIB = {'strings6'}
VTAB = (-1, -2, -1, 0, 1, 2, 1, 0)
CHORD_ARP = os.environ.get('YM_CHORD', 'root') == 'arp'


def tp_of(hz):
    """A tone period (the YM's lowest note 30.5 Hz: an octave up till it fits)."""
    tp = round(YM / 16 / hz)
    while tp > 4095:
        tp //= 2
    return max(1, tp)


def prog(rows):
    """A drum's program: (Hz or 0, noise period or 0, level) a frame -> (tone period or 0, noise, level)."""
    return [(tp_of(hz) if hz else 0, n, lv) for hz, n, lv in rows]


# ---- the instruments ---------------------------------------------------------------------------------------------
# TONE, CHORD: (kind, Hz at C-2 (period 428; a chord: its root), gain in levels); their loudness the sample's own.
# The pitches measured from the samples (autocorrelation; the chords' roots from their spectra and how they were
# made: content/fight_song.py power_chord: C at C-2, the root's period 128 bytes; tune3's chug recorded 4 semitones
# under the remix's). The chords an octave above their roots.
# DRUM: (kind, program, gain).
KICK = prog([(160, 12, 15), (110, 0, 15), (80, 0, 14), (64, 0, 12), (55, 0, 10), (50, 0, 7)])
SNARE = prog([(240, 4, 15), (190, 5, 14), (0, 5, 13), (0, 6, 11), (0, 6, 9), (0, 7, 7), (0, 7, 5)])
HAT = prog([(0, 1, 14), (0, 1, 11), (0, 1, 8)])
METAL = prog([(2600, 1, 13), (2550, 1, 11), (2500, 1, 9), (0, 1, 7), (0, 1, 5)])
TOM = prog([(200, 0, 14), (170, 0, 13), (150, 0, 11), (135, 0, 9), (125, 0, 6)])
# the sounds (sfx.i sx_tab's entries; first try, by ear to come): a blow's hit, the strong blow's, a block, a
# fall's thud, the swing's whoosh, a groan, a fighter's own sound
SX_HIT = prog([(130, 8, 15), (110, 9, 14), (95, 10, 12), (0, 12, 10), (0, 14, 8), (0, 16, 5)])
SX_HEAVY = prog([(100, 10, 15), (80, 10, 15), (66, 12, 14), (58, 14, 12), (52, 16, 10), (48, 18, 8), (0, 20, 6),
                 (0, 22, 4)])
SX_BLOCK = prog([(1200, 2, 14), (1150, 3, 11), (0, 3, 8), (0, 4, 5)])
SX_FALL = prog([(75, 20, 15), (62, 22, 14), (55, 24, 13), (48, 26, 11), (44, 28, 9), (40, 30, 7), (0, 31, 5),
                (0, 31, 3)])
SX_SWING = prog([(0, 3, 7), (0, 2, 10), (0, 2, 11), (0, 3, 10), (0, 5, 8), (0, 7, 6)])
SX_GROAN = prog([(210, 18, 13), (200, 18, 14), (190, 20, 14), (175, 20, 13), (160, 22, 12), (150, 22, 11),
                 (140, 24, 10), (130, 24, 9), (125, 26, 7), (120, 26, 5)])
SX_OWN = prog([(330, 14, 13), (310, 14, 14), (290, 16, 13), (270, 16, 12), (250, 18, 10), (230, 18, 8),
               (210, 20, 6)])
INST = {
    '': (MUTE, 0, 0),
    'funbass': (TONE, 65.50, 0),
    'strings6': (TONE, 260.4, 1),
    'wstrings': (TONE, 260.4, 1),                        # (the win tune's strings: strings6 by its slices' levels,
                                                         # as the render the user preferred, before/win_ym.wav)
    'jstrings': (TONE, 260.4, -1),                       # (the jingle's pad: strings6 two levels under, its fast
                                                         # piano lead on top, as on the Amiga: user 2026-11-19)
    'hallbrass': (TONE, 260.8, -1),
    'korg': (TONE, 259.7, 0),
    'steinway': (TONE, 129.7, 3),                        # (the jingle's fast lead: user 2026-11-19, "ensure the
                                                         # first part of the jingle preserves the faster lead of
                                                         # the Amiga version (which was on the original ST jingle
                                                         # by Tiertex too)": 9-12 dB under the pad's square before)
    'chug': (CHORD, 130.8, 0),
    'open': (CHORD, 130.8, 0),
    'chord': (CHORD, 130.8, -2),
    'glead': (CHORD, 261.6, -3),
    't_chug': (CHORD, 103.8, 0),
    't_open': (CHORD, 130.8, 0),
    'kick': (DRUM, KICK, 0),
    'snare': (DRUM, SNARE, 0),
    'hihat': (DRUM, HAT, 0),
    'metal': (DRUM, METAL, 0),
    'electom': (DRUM, TOM, 0),
    'sx_hit': (DRUM, SX_HIT, 0),
    'sx_heavy': (DRUM, SX_HEAVY, 0),
    'sx_block': (DRUM, SX_BLOCK, 0),
    'sx_fall': (DRUM, SX_FALL, 0),
    'sx_swing': (DRUM, SX_SWING, 0),
    'sx_groan': (DRUM, SX_GROAN, 0),
    'sx_own': (DRUM, SX_OWN, 0),
}
ALIAS = {'korgstring': 'korg', 'bassdrum3': 'kick', 'bassdrum1': 'kick', 'popsnare2': 'snare', 'hihat2': 'hihat',
         'smash1': 'metal'}
ARP = (0, 7, 12)
# sfx.i sx_tab's entries: the hit, the strong blow's, the block, the fall, the swing; each side's groan; each side's
# own three (sfx.i SX_OWN, SX_OWN_N)
SFX = ['sx_hit', 'sx_heavy', 'sx_block', 'sx_fall', 'sx_swing', 'sx_groan', 'sx_groan'] + ['sx_own'] * 6


# ---- the songs ---------------------------------------------------------------------------------------------------
# each: the module as the game plays it, the lab's recipe (song 2: two semitones down, song1.i mt_low), the slots
# whose instrument is not the header's name, each Amiga channel's YM voice (0 A, 1 B, 2 C; None: drums only)
def song_remix():
    return ml.Song(open(os.path.join(HERE, '..', 'build', 'song1_variation.ust'), 'rb').read()), [], {}


def song_tune3():
    import tune3_song as t3
    return ml.Song(t3.build(order=t3.ST_ORDER)), [], {5: 't_chug', 6: 't_open'}   # (the ST's order: no bars 5-8)


def song_fight2():
    """The fights' second song since 2026-11-19: the Atari ST original's own tune remixed (content/st_remix.py,
    the game's: the funbass riff, the strings6 lead), back on the chip it was written for."""
    import st_remix as sr
    return ml.Song(sr.build()), [], {}


def song_jingle():
    import jingle_remix as jr
    return jr.song2('G'), ['transpose -2'], {11: 'kick', 12: 't_open', 2: 'jstrings'}


def song_win():
    import jingle_remix as jr
    return jr.song3('now'), [], {2: 'wstrings'}


SONGS = {
    'remix': (song_remix, (0, 1, 2, 2)),                 # bass, lead and stabs, guitar; the drum machine on the
                                                         # guitar's voice, its own (2026-11-19: not the lead's)
    'tune3': (song_tune3, (2, 1, 0, None)),              # guitar, funbass or lead, funbass; the drums
    'fight2': (song_fight2, (0, 1, None, 2)),            # the funbass riff, the lead and stabs, (none); the drums on
                                                         # C, their own (channel 2 plays nothing)
    'jingle': (song_jingle, (0, 1, 2, 2)),               # strings, the piano's two octaves; the drums on the
                                                         # piano's second octave's voice, their own
    'win': (song_win, (0, 1, 2, 2)),                     # funbass in thirds, the hi-hat, the strings: the hi-hat
                                                         # on the strings' voice, its own (the user, 2026-11-19: "I
                                                         # liked the win tune at build/st/sound/before/win_ym
                                                         # better": there the hat took the strings' voice, the
                                                         # bass whole; since, the bass's)
}


def slot_names(song, names):
    """Each sample slot's instrument (1-15)."""
    out = {}
    for s in range(1, 16):
        n = names.get(s, song.name(s - 1).split(':')[-1].lower())
        out[s] = ALIAS.get(n, n) if ALIAS.get(n, n) in INST else ''
    return out


def played(song, s):
    """A slot's bytes as the game plays them: a sample with a repeat start, its loop alone (UST: the game's
    looped samples keep only the loop, after a 4-byte pad), unless it is its attack and its loop and no more
    (tune3's open chord: from its start)."""
    data = bytes(song.samples[s - 1])
    _vol, rs, rl = song.sinfo(s)
    if rs and not (rs > 4 and len(data) == rs + rl):
        return data[rs:rs + rl]
    return data


def env_levels(data, steady=False):
    """A sample's loudness by 64 bytes, as YM levels (15: a full sample's, about 90 RMS of 127). steady: a loop's
    (the sample's sustain), all its slices at its whole loudness (user 2026-11-19, of the ST's tune on the YM:
    "several notes of the leads sounds like they just vanish and reappear intermittently - there is no
    continuity": strings6's chorus beats, which by 64-byte slices made 6-9 dB dips of 3-5 frames)."""
    x = np.frombuffer(bytes(data), dtype=np.int8).astype(float)
    if steady and len(x):
        r = math.sqrt(float(np.mean(x ** 2)))
        n = max(1, -(-len(x) // 64))
        return [max(-30, round(15 + 2 * math.log2(r / 90))) if r > 0.5 else -30] * n
    lv = []
    for i in range(0, max(1, len(x)), 64):
        seg = x[i:i + 64]
        r = math.sqrt(float(np.mean(seg ** 2))) if len(seg) else 0.0
        lv.append(max(-30, round(15 + 2 * math.log2(r / 90))) if r > 0.5 else -30)
    return lv


VOLTAB = [round(2 * math.log2(v / 64)) if v else -99 for v in range(65)]   # a channel's volume as levels


class Tables:
    """The instruments as the ST plays them: kind, gain, K (K7, K12: a chord's fifth and octave), the
    loudness by 64 bytes (a tone) or the program (a drum); each song's slots and voices; the sounds'."""

    def __init__(self, names=None):
        self.songs = {}
        self.env = {}
        for name in names or [n for n in SONGS if n in GAME_SONGS]:   # (the game's songs: an instrument's levels
                                                                       # from the first of them that has it; tune3,
                                                                       # gone from the game, gave the jingle's chord
                                                                       # its own's, 2026-11-19)
            make, voices = SONGS[name]
            song, recipe, over = make()
            slots = slot_names(song, over)
            self.songs[name] = (song, recipe, slots, voices)
            for s, n in slots.items():
                if INST[n][0] in (TONE, CHORD) and n not in self.env and song.samples[s - 1]:
                    _v, rs, rl = song.sinfo(s)
                    looped = rs and not (rs > 4 and len(song.samples[s - 1]) == rs + rl)   # (played(): the loop)
                    self.env[n] = env_levels(song.samples[s - 1]) if n in SLICED else \
                        env_levels(played(song, s), steady=bool(looped) and STEADY)   # (SLICED: the whole
                                                                                       # sample's, by its place
                                                                                       # from its start, as the
                                                                                       # kernel reads it)
        self.ids = list(INST)                             # (0: '', the silence)
        self.rec = {}
        for n, (kind, a, gain) in INST.items():
            if kind in (TONE, CHORD):
                k = round(256 * YM / 16 / 428 / a)
                if kind == CHORD and not CHORD_ARP:              # (its root alone: a tone; the kernel's too)
                    self.rec[n] = (TONE, gain, k, k, k, self.env.get(n, [-30]))
                    continue
                self.rec[n] = (kind, gain, k, round(k * 2 ** (-7 / 12)), k // 2, self.env.get(n, [-30]))
            else:
                self.rec[n] = (kind, gain, 0, 0, 0, a if kind == DRUM else [])


def tp_fold(tp):
    while tp > 4095:
        tp >>= 1
    return max(1, tp)


# ---- the replayer: each tick, each channel's state ----------------------------------------------------------------
def ticks(song, seconds=None):
    """As music_lab.render (the game's replayer), without the mixing: a list a tick of four channel states
    (sample slot, place in its played bytes, period, volume 0-64, a note begun this tick)."""
    chs = [dict(start=0, ln=0, loop=False, pos=0.0, per=0, base=0, vol=0, out=0, eff=0, prm=0, kept=0, smp=0,
                on=False, lp=0) for _ in range(4)]
    speed, out = 6, []
    limit = int((seconds or 1e9) * 50)
    for pos in song.order:
        for row in range(64):
            new = [False] * 4
            for c in range(4):
                per, smp, eff, prm, _o = song.cell(pos, row, c)
                ch = chs[c]
                ch['eff'], ch['prm'] = eff, prm
                if smp:
                    vol, rs, rl = song.sinfo(smp)
                    ch['smp'], ch['vol'], ch['out'], ch['lp'] = smp, vol, vol, 0
                    if rs and (smp in song.attack or (rs > 4 and len(song.samples[smp - 1]) == rs + rl)):
                        ch['start'], ch['ln'], ch['loop'], ch['lp'] = 0, rs + rl, True, rs
                    elif rs:
                        ch['start'], ch['ln'], ch['loop'] = rs, rl, True
                    elif rl > 2:
                        ch['start'], ch['ln'], ch['loop'] = 0, rl, True
                    else:
                        ch['start'], ch['ln'], ch['loop'] = 0, len(song.samples[smp - 1]), False
                if per:
                    ch['per'] = ch['base'] = per
                    ch['pos'], ch['on'] = 0.0, ch['smp'] > 0
                    new[c] = ch['on']
                if eff == 0xE:
                    ch['kept'] = prm
                elif prm == 0:
                    ch['kept'] = 0
                if eff == 0xC:
                    ch['out'] = prm
                if eff == 0xF and prm & 0xF:
                    speed = prm & 0xF
            for tick in range(speed):
                if tick:
                    for ch in chs:
                        ml.effect(ch, tick)
                state = []
                for c, ch in enumerate(chs):
                    on = ch['on'] and ch['per'] > 0
                    state.append(dict(smp=ch['smp'] if on else 0, pos=int(ch['pos']), per=ch['per'],
                                      vol=min(64, ch['out']), new=new[c] and tick == 0, start=ch['start']))
                    if on:                            # (the place: on by a tick's bytes)
                        ch['pos'] += ml.CLOCK / ch['per'] / 50
                        if ch['pos'] >= ch['ln']:
                            if ch['loop']:
                                lp = ch['lp']
                                ch['pos'] = lp + (ch['pos'] - lp) % max(1, ch['ln'] - lp)
                            else:
                                ch['on'] = False
                out.append(state)
                if len(out) >= limit:
                    return out
    return out


# ---- the arrangement, as the ST's player makes it ---------------------------------------------------------------
CUT = {}                                                  # (render_regs: each song's frames of a note under a drum)


def render_regs(tab, name, seconds=None, only=None):
    """The YM's registers a tick: (tone periods [3], noise period, mixer (bits on: tone A B C, noise A B C),
    levels [3])."""
    song, _recipe, slots, voices = tab.songs[name]
    drums = {}                                            # voice: [program, frame, level offset, channel]
    last = [0, 0, 0]
    regs, n = [], 0
    for state in ticks(song, seconds):
        n += 1
        tonal = [None, None, None]                        # each voice: (tone period, level) of its loudest channel
        busy = [False, False, False]                      # each voice: a channel's note on it (atari/src/st_ym.i
        struck = [False, False, False]                    # ym_busy: a tone's sample playing, not a pad); one struck
        for c, st in enumerate(state):                    # this frame (ym_struck)
            if st['smp'] and voices[c] is not None and tab.rec[slots[st['smp']]][0] in (TONE, CHORD):
                busy[voices[c]] = True
                struck[voices[c]] |= st['new']
        for c, st in enumerate(state):
            if not st['smp'] or (only is not None and c != only):
                continue
            kind, gain, k0, k7, k12, data = tab.rec[slots[st['smp']]]   # (a chord a tone unless YM_CHORD=arp)
            if kind == DRUM:                              # a hit: its own voice if free or its own drum's; else
                if st['new'] and VOLTAB[st['vol']] + gain > -15:   # a voice with no note on it, the quietest
                    own = voices[c]                       # (2026-11-19: the drums took the leads' voices between
                    hit = [False, False, False]           # short notes, the next note held off by them; FREE: a
                    for c2 in range(c):                   # note struck on its own voice by a channel before it
                        s2 = state[c2]                    # this frame, as the kernel knows it: another voice
                        if s2['new'] and s2['smp'] and voices[c2] is not None and \
                                tab.rec[slots[s2['smp']]][0] in (TONE, CHORD):
                            hit[voices[c2]] = True        # first, if one is free)
                    def score(v):
                        if v == own and (v not in drums or drums[v][3] == c) and not (name in FREE and hit[v]):
                            return 0
                        return (2 * last[v] + (50 if v in drums and drums[v][3] != c else 0)
                                + (20 if busy[v] else 0) + (0 if v == own else 1))
                    v = min(range(3), key=lambda v: (score(v), v))
                    drums[v] = [data, 0, VOLTAB[st['vol']] + gain, c, name in LAYER and struck[v]]
                continue
            if kind == MUTE or voices[c] is None:
                continue
            v = voices[c]
            if st['new'] and v in drums and drums[v][3] != c and (drums[v][1] or voices[drums[v][3]] != v):
                del drums[v]                              # (one struck this same frame on its own voice keeps it:
                                                          # the win's hat; on another's, the note ends it)                              # (a note struck on its voice: another channel's drum
                                                          # there ends; ym_start)
            at = st['pos'] + (st['start'] if slots[st['smp']] in SLICED else 0)
            lvl = data[min(len(data) - 1, at >> 6)] + gain + VOLTAB[st['vol']]
            if lvl <= 0:
                continue
            k = (k0, k7, k12)[n % 3] if kind == CHORD else k0
            v = voices[c]
            if tonal[v] is None or lvl > tonal[v][1]:
                tp1 = tp_fold(st['per'] * k >> 8)
                if slots[st['smp']] in VIB:
                    tp1 += (tp1 * VTAB[n & 7] + 64) >> 7     # (rounded: the high notes' too, B5's 127)
                tonal[v] = (tp1, lvl)
        tp, lv, mix, noise = [1, 1, 1], [0, 0, 0], 0, 0
        for v in range(3):                                # (a note under a drum, by voice)
            if v in drums and tonal[v]:
                CUT[name, v] = CUT.get((name, v), 0) + 1
        for v in range(3):
            if v in drums:
                pr, f, vl, _c, layer = drums[v]
                t, nz, l = pr[f]
                if layer and tonal[v]:                    # (over the note struck with it: its tone, the drum's
                    t, l = tonal[v][0], max(tonal[v][1] - vl, l)   # noise, the louder)
                if t:
                    tp[v], mix = t, mix | 1 << v
                if nz:
                    noise, mix = nz, mix | 8 << v
                lv[v] = max(0, min(15, l + vl))
                drums[v][1] += 1
                if drums[v][1] >= len(pr):
                    del drums[v]
            elif tonal[v]:
                tp[v], lv[v], mix = tonal[v][0], max(0, min(15, tonal[v][1])), mix | 1 << v
        last = lv
        regs.append((tp, noise or 1, mix, lv))
    return regs


# ---- the YM2149 ----------------------------------------------------------------------------------------------------
AMP = [0.0] + [2 ** ((v - 15) / 2) for v in range(1, 16)]


def lfsr_bits():
    """The noise: a 17-bit shift register's output, its whole period."""
    r, out = 1, np.empty((1 << 17) - 1, dtype=bool)
    for i in range(len(out)):
        b = (r ^ (r >> 3)) & 1
        r = (r >> 1) | (b << 16)
        out[i] = r & 1
    return out


def ym_render(regs):
    fs = RATE * OS
    per_tick = fs // 50
    phase = np.zeros(3)
    seq = lfsr_bits()
    nphase = 0.0                                          # (shifts so far, fractional)
    t = np.arange(1, per_tick + 1)
    out = []
    for tp, npd, mix, lv in regs:
        acc = np.zeros(per_tick)
        step = YM / 32 / npd / fs                         # (shifted at YM / 32 / its period)
        bits = seq[(np.floor(nphase + step * t)).astype(np.int64) % len(seq)]
        nphase += step * per_tick
        for v in range(3):
            if not lv[v]:
                continue
            f = YM / 16 / tp[v]                           # (its note: the clock / 16 / the period)
            ph = phase[v] + f / fs * t
            phase[v] = ph[-1] % 1.0
            tone = (ph % 1.0) < 0.5 if mix & 1 << v else np.ones(per_tick, bool)
            nz = bits if mix & 8 << v else np.ones(per_tick, bool)
            acc += AMP[lv[v]] * (tone & nz)
        out.append(acc)
    x = np.concatenate(out) if out else np.zeros(OS)
    x = x.reshape(-1, OS).mean(axis=1)                    # (down to RATE)
    try:                                                  # (the DC off: a high pass, about 35 Hz)
        from scipy.signal import lfilter
        return lfilter([1, -1], [1, -0.995], x)
    except ImportError:
        y, px, py = np.empty_like(x), 0.0, 0.0
        for i in range(len(x)):
            py = 0.995 * (py + x[i] - px)
            px = x[i]
            y[i] = py
        return y


def write(path, x):
    pcm = (x / max(1e-9, np.abs(x).max()) * 30000).astype('<i2')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1), w.setsampwidth(2), w.setframerate(RATE)
        w.writeframes(pcm.tobytes())


# ---- the tables for the builds -------------------------------------------------------------------------------------
GAME_SONGS = {'remix': 'ym_s_remix', 'fight2': 'ym_s_fight2', 'jingle': 'ym_s_jingle', 'win': 'ym_s_win'}
# The songs whose drums layer over a note struck at the same frame on their shared voice (the note's tone, the
# drum's noise, the louder level) instead of replacing it: the remix (user 2026-11-19, of its guitar on the YM:
# "give a little more regularity to the wobbly stutter that replaced the Amiga's guitar chug": a chug struck with
# a kick, snare or hat was lost under it, so only the chugs between drums sounded). In the song's table after its
# voices (atari/src/st_ym.i ym_layer).
LAYER = {'remix'}
FREE = {'jingle'}                                         # (a drum struck with a note on its own voice: a free voice
                                                          # first, if one is; user 2026-11-19, of jingle_ym's last
                                                          # bar: "I could hear a note or two drop out": its final
                                                          # chord under the snare, a voice idle; the win's hat keeps
                                                          # the strings' voice, as the user chose)


def tables(bdir):
    tab = Tables()
    ids = tab.ids
    g = ['; generated by content/ym_arrange.py --tables: the songs on the ST\'s sound chip (src/song1.i mt_song:',
         '; atari/src/st_ym.i). Each song: its 15 sample slots\' instruments, then its four channels\' voices ($ff',
         '; none); the sounds: sfx.i sx_tab\'s entries\' instruments.']
    for name, label in GAME_SONGS.items():
        _s, _r, slots, voices = tab.songs[name]
        g.append(f'{label}:\tdc.b\t' + ','.join(str(ids.index(slots[s])) for s in range(1, 16))
                 + '\t; ' + ' '.join(slots[s] or '-' for s in range(1, 16)))
        g.append('\tdc.b\t' + ','.join('$ff' if v is None else str(v) for v in voices) + f',{int(name in LAYER) | 2 * int(name in FREE)}'
                 + '\t; the channels\' voices; bit 0 the drums layered, bit 1 a free voice first (ym_layer)')
    g.append('ym_s_sfx:\tdc.b\t' + ','.join(str(ids.index(n)) for n in SFX) + '\t; ' + ' '.join(SFX))
    g.append(f'YM_SFX_N\tequ\t{len(SFX)}')
    g.append('\teven')
    open(os.path.join(bdir, 'ym_songs.i'), 'w').write('\n'.join(g) + '\n')
    k = ['; generated by content/ym_arrange.py --tables: the instruments of the ST\'s sound chip\'s player',
         '; (atari/src/st_ym.i). 16 bytes each: kind (0 none, 1 tone, 2 chord, 3 drum), gain (levels), K, K7, K12',
         '; (a tone\'s period: the Amiga\'s period * K / 256; a chord\'s fifth, octave), its rows, its table (a tone:',
         '; a level by 64 bytes; a drum: a row a frame: tone period (0: none), noise period (0: none), level), 0.',
         f'YM_INSTS\tequ\t{len(ids)}', 'ym_inst:']
    data = []
    for i, n in enumerate(ids):
        kind, gain, k0, k7, k12, d = tab.rec[n]
        lab = f'ym_d{i}'
        k.append(f'\tdc.b\t{kind},{gain & 255}\n\tdc.w\t{k0},{k7},{k12},{len(d)}\n\tdc.l\t{lab}\n\tdc.w\t{int(n in VIB)}\t; {n or "(none)"}')
        if kind == DRUM:
            data.append(f'{lab}:' + ''.join(f'\n\tdc.w\t{t}\n\tdc.b\t{nz},{lv}' for t, nz, lv in d))
        elif d:
            data.append(f'{lab}:\tdc.b\t' + ','.join(str(v & 255) for v in d))
            data.append('\teven')
        else:
            data.append(f'{lab}:')
    k += data
    k.append('ym_vol:\tdc.b\t' + ','.join(str(max(-99, v) & 255) for v in VOLTAB) + '\t; a channel\'s volume (0-64) as levels')
    k.append('\teven')
    os.makedirs(os.path.join(bdir, 'st'), exist_ok=True)
    open(os.path.join(bdir, 'st', 'ym_inst.i'), 'w').write('\n'.join(k) + '\n')
    print(f'{bdir}/ym_songs.i, {bdir}/st/ym_inst.i: {len(ids)} instruments')


def main():
    a = sys.argv[1:]
    if not a:
        sys.exit(__doc__)
    if a[0] == '--tables':
        return tables(a[1])
    out = a[0]
    os.makedirs(out, exist_ok=True)
    tab = Tables([n for n in SONGS if n in GAME_SONGS] + [n for n in a[1:] if n not in GAME_SONGS])   # (the game's
                                                          # songs first, as its tables; others asked for after: an instrument's
                                                          # levels from the first song that has it, the remix's
                                                          # first; a few songs alone took another's: 2026-11-19)
    for name in a[1:] or list(SONGS):
        song, recipe, _slots, _voices = tab.songs[name]
        mute, _ = ml.apply(song, recipe)
        regs = render_regs(tab, name)
        write(os.path.join(out, f'{name}_ym.wav'), ym_render(regs))
        l, r = ml.render(song, mute, len(regs) / 50, 50.0)
        write(os.path.join(out, f'{name}_amiga.wav'), (l + r) / 2)
        print(f'{out}/{name}_ym.wav, {name}_amiga.wav: {len(regs) / 50:.1f} s')


if __name__ == '__main__':
    main()
