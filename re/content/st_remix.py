#!/usr/bin/env python3
"""The Atari ST original's in-fight tune remixed for the Amiga (user 2026-11-19: "remix it and spice it up for the
Amiga, in a similar way as the other remix we have made, with the samples at hand and within the space
available - replace the new tune3 with this remix of the ST ingame music"; then "I would bring it to 107bpm so
the starter will always be 'fair'. As part of the remixing process, we can also cut some repetitions ... Give me
alternatives where the bass riff is played by the funbass and by the metal guitar chug"; "please don't be shy of
preserving the slides from the original ST tune, where it feels good (which I will confirm)").

The ST tune (GAME.PRG's tune 4: atari/orig/st_music.py, build/st_orig) is 72 bars at 125 BPM; here 40 of them at
107 (speed 7 at the fights' 50 ticks a second: song 1's beat, the starter's), a loop of 89.6 s:
  bars  1- 8  its 1-8 (its 9-16 the same): the riff on E E D D C C D D, the lead's long notes (D, E, D, F#)
  bars  9-12  its 17-20 (21-24 the same): E E A A, the stabs (its dive, then a rhythm) on the open chord
  bars 13-20  its 25-28 and 33-36 (29-32 the same as 25-28): the lead's tune over B A, then G A
  bars 21-28  its 37-40 and 45-48 (41-44 the same as 37-40): octave 16ths over E A, B B, on hallbrass
  bars 29-36  its 49-52 (the riff-like tune on E, hallbrass) and 61-64 (on B, korg; the run down to E)
  bars 37-40  its 69-72 (65-68 nearly the same): E D C D, held notes E D G A back to bar 1
The notes are the ST's own, read from its driver; the riff an octave down (the funbass's thumb, the guitar's
low strings), the lead as written (korg: C-1 sounds C4). Its slides kept: two 32nds in a row (a grace note) are
a slide over that row into the note after it (effects 1 and 2), the stabs' dive a slide down two rows, the run
down a slide a row. Not kept: its lead's fast vibrato (the replayer has none).

The game's (user 2026-11-19: "I say lead_strings6. It may not be as heavy as the tune3 we came up with, but it's
genuinely closer to the 'complete game' the original HKM would have been by merging both versions. In it goes,
with the slides"): the funbass riff, the strings6 lead, the slides kept; the fights' second song in tune3's place
(build.py fight_songs; src/pfload.i mt_put: its file alone, the remix's samples staying).

RIFF=funbass (default) or RIFF=chug: the riff's sample. LEAD=strings6 (default), korg, glead, chug or open: the
lead's sample where korg plays it (user, of the funbass version: "wonder what the korg lead would sound like with
a guitar solo sample rather than korg. Can you try experimenting with string, chug and open chord?"; glead, the
rock tune's guitar lead, besides): each phrase in the highest octave the sample reaches with all its notes (the
guitar samples' B-3 sounds B3: the lead's E5 an octave or two down), at the korg lead's level (measured on its
phrases alone); chug and open chord are short one-shots: a held note picked again, every 16th (chug, tremolo) or
8th (open chord). strings6: Tiertex's string pad (resident; pointer 2, empty in the remix's header).
Channels: 0 the riff, 3 the drums (the two the sounds
never take), 1 the lead and stabs, 2 empty.
Samples: the remix's own, in memory with song 1 in every fight (kick, snare, chug, open chord; resident funbass,
korg, hihat, hallbrass): nothing loaded with this tune. Its file: song 1's place (4,840 bytes: its header 600, a
pattern 16 in the table, a half track 128).

usage: [RIFF=chug] [LEAD=korg] st_remix.py OUTDIR   (from re/: st_remix_RIFF[_lead_LEAD].ust/.mod, .wav once
       through and its first 8 bars again, _fight.wav with a fight's sounds (content/sfx_preview.py))
       st_remix.py --game BUILD_DIR   the game's: song_fight2.bin (its header and half tracks, padded to song 1's
       place: song1_header.bin and song1_tracks.bin's length)"""
import os
import struct
import subprocess
import sys
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
RE = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(RE, 'atari', 'orig'))
import fight_rock as fr                                   # noqa: E402
import fight_song as fs                                   # noqa: E402
import fight_variation as fv                              # noqa: E402
import music_lab as ml                                    # noqa: E402
import st_music                                           # noqa: E402

SPEED, TIMER = 7, fv.MT_TIMER
fs.S['strings6'] = 2                                      # (Tiertex's string pad: the shared list's pointer 2)
TICK_HZ = 709379 / TIMER
RIFF = os.environ.get('RIFF', 'funbass')
ST_BARS = list(range(1, 9)) + list(range(17, 21)) + list(range(25, 29)) + list(range(33, 37)) \
    + list(range(37, 41)) + list(range(45, 49)) + list(range(49, 53)) + list(range(61, 65)) + list(range(69, 73))
FILLS = {8, 12, 20, 28, 36, 40}                           # (the drums' fill: each part's last bar)
# Each part's lead sample (by the ST bar): korg, hallbrass; the ST's held B5 at bar 48 and every i2 note korg
# unless the part says hallbrass.
BRASS = set(range(37, 49)) | set(range(49, 53))
STABS = set(range(17, 21))
# The levels (the header's default volumes for this song: a note plain, its slide in the effect's place).
VOL = {'korg': 40, 'hallbrass': 40, 'open': 58, 'funbass': 56, 'chug': 60, 'kick': 64, 'snare': 60, 'hihat': 26,
       'strings6': 34, 'glead': 18}
LEAD = os.environ.get('LEAD', 'strings6')
REPICK = {'chug': 1, 'open': 2}                           # (a held note picked again every N rows)
V_LEAD = {'korg': 40, 'strings6': 33, 'glead': 18, 'chug': 40, 'open': 64}   # (each at the korg's level, lead_level():
                                                                          # the open chord 1.7 dB under at 64)
if os.environ.get('V_LEAD'):
    V_LEAD[LEAD] = int(os.environ['V_LEAD'])
STAB_VOL = 58                                             # (the stabs on the open chord, whatever the lead)
# HOLD: the lead's held notes (6 rows or more, the strings'), user 2026-11-19 of the YM's preview: "still a little too
# static ... Propose derivatives with either option you mention: (a) re-striking; (b) ornamenting the long notes".
# none (as installed); strike8: struck again every 2 rows, the row after each a dip (V_DIP); strike4: every 4 rows,
# a dip 2 rows after; orn: 4 rows in its upper neighbour for a row (the scale's next note: E dorian, the tune's),
# then itself again; every 8 rows struck again slid into from a semitone under (the ST original's grace slides).
GAME_HOLD = 'strike4'                                     # (the game's: user 2026-11-19, "build/st/sound/hold/
                                                          # strike4/fight2_ym wins it")
HOLD = os.environ.get('HOLD', GAME_HOLD)
SCALE = {4, 6, 7, 9, 11, 1, 2}                            # (E dorian: E F# G A B C# D)
V_POP, V_OCT = 40, 50                                     # (the funbass's octave notes popped; the chug's)
NAMES = {'C': 0, 'C#': 1, 'D': 2, 'D#': 3, 'E': 4, 'F': 5, 'F#': 6, 'G': 7, 'G#': 8, 'A': 9, 'A#': 10, 'B': 11}
LOW = {'korg': 60, 'hallbrass': 48, 'funbass': 24, 'chug': 24, 'open': 24, 'strings6': 48, 'glead': 38}
# (each sample's C-1 as MIDI, measured: funbass C1, hallbrass C3 (C4 at C-2), strings6 C3 (its spectrum's peak),
# korg C4 (lead_korg.py's rule); the chug and the open chord C1 (power chords: root and fifth repeat at half the
# root, so a period's measure says an octave under: the chug's E-2 is E2, the open chord's B-1 B1); glead D2,
# 14 cents up (fight_variation.py: 56 bytes a root period, 8,287 / 56 = 148 Hz at C-2))
RIFF_DOWN = {'funbass': 12, 'chug': 0}                   # (the riff under the ST's: the funbass an octave)


def tnote(smp, m):
    """MIDI note m as smp's tracker note (C-1 .. B-3), by octaves into its range."""
    i = m - LOW[smp]
    while i < 0:
        i += 12
    while i > 35:
        i -= 12
    return ml.NN[i % 12] + str(i // 12 + 1)


def st_notes():
    """The ST tune's two voices (bass, lead), each [(bar, pos in 16ths, MIDI or None, ST instrument)]."""
    prg = st_music.program()
    pl, _regs = st_music.tune_regs(prg, 4, 6912)
    out = []
    for v in (1, 2):
        ev = []
        for f, n, _l, inst, period in pl.notes[v]:
            m, _c = st_music.pitch(period)
            ev.append((f // 96 + 1, (f % 96) / 6, m if n else None, inst))
        out.append(ev)
    return out


class Long(fs.Track):
    def __init__(self, bars):
        self.rows = [[0, 0, 0, 0] for _ in range(16 * bars)]


def slide(t, row, smp, m0, m1):
    """A note m0 slid into m1 over the row (6 ticks of 7)."""
    p0, p1 = fs.per(tnote(smp, m0)), fs.per(tnote(smp, m1))
    t.at(row, tnote(smp, m0), smp)
    t.rows[row][2:] = [1 if p1 < p0 else 2, max(1, round(abs(p0 - p1) / 6))]


def lead_shift(notes):
    """Each korg phrase's octave for LEAD: {remix bar: semitones}, the highest of 0, -12, -24 with every note of
    the phrase (its run of bars) in the sample's range (korg: 0, as written)."""
    runs, cur = [], []
    for rb, sb in enumerate(ST_BARS):
        if sb in STABS or (sb in BRASS and sb != 48):
            if cur:
                runs.append(cur)
            cur = []
            continue
        cur.append(rb)
    if cur:
        runs.append(cur)
    out = {}
    for run in runs:
        ms = [m for rb in run for b, _p, m, _i in notes if b == ST_BARS[rb] and m is not None and m >= 60]
        s = 0
        if LEAD != 'korg':
            s = next((k for k in (0, -12, -24) if all(0 <= m + k - LOW[LEAD] <= 35 for m in ms)), -24)
        out.update({rb: s for rb in run})
    return out


def lead(t, notes):
    """The lead's notes into channel 1, bar by bar as the remix takes them; two 32nds in a row a slide. Returns
    {row: the note sounding from it, or None}, the lead sample's rows (repick())."""
    shift = lead_shift(notes)
    sounding = {}
    for rb, sb in enumerate(ST_BARS):
        if sb in STABS:
            continue
        bar = [e for e in notes if e[0] == sb]
        rows = {}
        for _b, pos, m, inst in bar:
            rows.setdefault(int(pos), []).append((pos, m, inst))
        skip = set()
        for r in range(16):
            if r in skip or r not in rows:
                continue
            row = 16 * rb + r
            evs = rows[r]
            smp = 'korg' if (sb not in BRASS or evs[0][2] == 17 and sb == 48) else 'hallbrass'
            if sb in range(49, 53):
                smp = 'hallbrass'
            k = 0
            if smp == 'korg':
                smp, k = LEAD, shift[rb]
            if len(evs) == 1:
                pos, m, _i = evs[0]
                if m is None:
                    fr.cut(t, row)
                    sounding[row] = None
                elif pos == r:
                    t.at(row, tnote(smp, m + k), smp)
                    sounding[row] = (tnote(smp, m + k), smp)
                continue
            m0, m1 = evs[0][1], evs[-1][1]
            nxt = rows.get(r + 1)
            if nxt and nxt[0][0] == r + 1 and len(nxt) == 1 and nxt[0][1] is not None and abs(nxt[0][1] - m1) <= 2:
                m1 = nxt[0][1]                         # (into the note at the next row: held there, not struck)
                skip.add(r + 1)
            slide(t, row, smp, m0 + k, m1 + k)
            sounding[row] = (tnote(smp, m1 + k), smp)
    return sounding


def upper(m):
    """The scale's next note above m (a whole tone if in it, else a semitone); past the lead's sample's range (its
    B-3), the next one under it (bar 28's B5: B A B)."""
    u = m + 2 if (m + 2) % 12 in SCALE else m + 1
    if u - LOW[LEAD] > 35:
        u = m - 2 if (m - 2) % 12 in SCALE else m - 1
    return u


def held(t, sounding, notes):
    """HOLD's derivatives on the lead's held notes (its sample's, 6 rows or more, up to the next cell or a part
    that is not the lead's)."""
    if HOLD == 'none':
        return
    pitch = {}                                         # (each sounding row's MIDI note: its tracker note back)
    for row, snd in sounding.items():
        if snd and snd[1] == LEAD:
            i = ml.NN.index(snd[0][:2]) + 12 * (int(snd[0][2]) - 1)
            pitch[row] = i + LOW[LEAD]
    dip = V_LEAD[LEAD] * 2 // 3
    for s, m in sorted(pitch.items()):
        e = s + 1
        while e < len(t.rows) and t.rows[e] == [0, 0, 0, 0] and e not in sounding \
                and ST_BARS[e // 16] not in STABS:
            e += 1
        if e - s < 6:
            continue
        for k in range(1, e - s):
            row = s + k
            if HOLD == 'strike8':
                if k % 2 == 0:
                    t.at(row, tnote(LEAD, m), LEAD)
                else:
                    t.rows[row][2:] = [0xC, dip]
            elif HOLD == 'strike4':
                if k % 4 == 0:
                    t.at(row, tnote(LEAD, m), LEAD)
                elif k % 4 == 2:
                    t.rows[row][2:] = [0xC, dip]
            elif HOLD == 'orn':
                if k % 8 == 4 and k + 1 < e - s:
                    t.at(row, tnote(LEAD, upper(m)), LEAD)
                    t.at(row + 1, tnote(LEAD, m), LEAD)
                elif k % 8 == 0:
                    slide(t, row, LEAD, m - 1, m)


def repick(t, sounding):
    """A short sample's held note picked again every REPICK rows (the lead's sample's rows only), till the next
    note, rest or a part of another sample."""
    every = REPICK.get(LEAD)
    if not every:
        return
    cur, since = None, 0
    for row in range(len(t.rows)):
        if row in sounding:
            cur, since = sounding[row], 0
            continue
        if t.rows[row][:2] != [0, 0]:                  # (another part's note: the lead's ends)
            cur = None
            continue
        since += 1
        if cur and cur[1] == LEAD and since % every == 0 and not ST_BARS[row // 16] in STABS:
            t.at(row, *cur)


def stabs(t):
    """The stabs (the ST's 17-20: its dive, then a rhythm on the open chord) on E and A."""
    for rb, sb in enumerate(ST_BARS):
        if sb not in STABS:
            continue
        root = 40 if sb in (17, 18) else 33            # (E-2, A-1: the open chord's voicing, fight_metal.py OP)
        row = 16 * rb
        hi = fs.per(tnote('open', root + 12))
        lo = fs.per(tnote('open', root - 12))
        t.at(row, tnote('open', root + 12), 'open')
        t.rows[row][2:] = [2, max(1, round((lo - hi) / 12))]   # (the dive: two rows down two octaves)
        t.rows[row + 1][2:] = [2, max(1, round((lo - hi) / 12))]
        for r in (2, 3, 4, 6, 8, 12, 13, 14):
            t.at(row + r, tnote('open', root), 'open')
            if LEAD == 'open':                         # (the header's volume the lead's then)
                t.rows[row + r][2:] = [0xC, STAB_VOL]


def riff(t, notes):
    """The bass's notes into channel 0 an octave down: low notes thumbed (chugged), octave notes popped."""
    smp = RIFF
    for rb, sb in enumerate(ST_BARS):
        bar = [e for e in notes if e[0] == sb]
        lowest = min(m for _b, _p, m, _i in bar if m is not None)
        for _b, pos, m, _i in bar:
            row = 16 * rb + int(pos)
            if m is None:
                fr.cut(t, row)
                continue
            t.at(row, tnote(smp, m - RIFF_DOWN[smp]), smp)
            if m >= lowest + 12:
                t.rows[row][2:] = [0xC, V_POP if smp == 'funbass' else V_OCT]


def drums(t):
    """The ST's bar: kick on 0, 6, 7, 9, 10, snare on 4 and 12, hats between; each part's last bar a fill."""
    plain = 'K.hhShKKhKKhS.h.'
    fill = 'K.hhShKKhKKhSsSS'
    for rb in range(len(ST_BARS)):
        pat = fill if rb + 1 in FILLS else plain
        for i, c in enumerate(pat):
            row = 16 * rb + i
            if c == 'K':
                t.at(row, 'A-1', 'kick')
            elif c == 'S':
                t.at(row, 'C-2' if i == 4 else 'D-2', 'snare')
            elif c == 's':
                t.at(row, 'D-2', 'snare', 0xC, 40)
            elif c == 'h':
                t.at(row, 'C-3', 'hihat')


def build():
    """The module: the remix's header and samples (this song's default volumes), these patterns."""
    var, _, _ = fv.build()
    npv = max(var[472:472 + var[470]]) + 1
    hdr = bytearray(var[:600])
    hdr[:20] = f'hkm st {RIFF}'.encode().ljust(20, b'\0')[:18] + b'\0\0'
    data = var[600 + 1024 * npv:]
    if LEAD == 'strings6':                               # (Tiertex's string pad in slot 2, the shared list's)
        raw, rs, rl = fs.resident()['strings6']
        hdr[20 + 30:20 + 30 + 30] = b'strings6'.ljust(22, b'\0') + struct.pack('>HBBHH', len(raw) // 2, 0, 0, rs,
                                                                               rl // 2)
        f = 2 * int.from_bytes(hdr[20 + 22:20 + 24], 'big')   # (after slot 1's data: funbass)
        data = var[600 + 1024 * npv:][:f] + raw + var[600 + 1024 * npv:][f:]
    for nm, v in VOL.items():
        if nm in fv.NUM or nm == LEAD == 'strings6':
            hdr[20 + 30 * ((fv.NUM.get(nm) or 2) - 1) + 25] = V_LEAD[LEAD] if nm == LEAD else v
    bass, lead_notes = st_notes()
    n = len(ST_BARS)
    c0, c1, c2, c3 = (Long(n) for _ in range(4))
    riff(c0, bass)
    sounding = lead(c1, lead_notes)
    held(c1, sounding, lead_notes)
    stabs(c1)
    repick(c1, sounding)
    drums(c3)
    for row in (0, 64):                                  # (the speed: the lead's first row, a plain note; and bar 5's,
        if c1.rows[row][2:] != [0, 0]:                   # the same as bars 1-2 then: one half track for both)
            sys.exit(f'the lead\'s row {row} has an effect: the speed needs its place')
        c1.rows[row][2:] = [0xF, SPEED]
    tracks = [c0.rows, c1.rows, c2.rows, c3.rows]
    npat = n // 4
    pats, keys, order = bytearray(), {}, []
    for p in range(npat):
        cells = bytearray()
        for r in range(64 * p, 64 * p + 64):
            for c in range(4):
                pp, s, e, q = tracks[c][r]
                cells += bytes([(pp >> 8) & 0xF, pp & 0xFF, (s << 4) | e, q])
        k = bytes(cells)
        if k not in keys:                              # (a pattern twice: once, in the order twice)
            keys[k] = len(keys)
            pats += k
        order.append(keys[k])
    hdr[470], hdr[471] = len(order), 0
    hdr[472:600] = bytes(order).ljust(128, b'\0')
    return bytes(hdr) + bytes(pats) + data


def render(mod, out, seconds=None):
    song = ml.Song(mod)
    mute, _ = ml.apply(song, [])
    l, r = ml.render(song, mute, seconds, TICK_HZ)
    pcm = (np.stack([l, r], axis=1) / max(1.0, np.abs(np.stack([l, r])).max()) * 32000).astype('<i2')
    with wave.open(out, 'wb') as w:
        w.setnchannels(2), w.setsampwidth(2), w.setframerate(ml.RATE)
        w.writeframes(pcm.tobytes())
    return l, r


def lead_level(mod):
    """Channel 1's level over the lead's first two parts' bars (1-8, 13-20: the lead alone there), in dB."""
    song = ml.Song(mod)
    mute, _ = ml.apply(song, ['solo ch1'])
    l, r = ml.render(song, mute, 20 * 16 * SPEED / TICK_HZ, TICK_HZ)
    bar = int(ml.RATE * 16 * SPEED / TICK_HZ)
    x = np.concatenate([l[:8 * bar], l[12 * bar:20 * bar]])
    return 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9)


def game(d):
    """The fights' second song's file (build.py fight_songs): the game's header (its tick, fv.game_header), the
    half tracks, zeros to song 1's place's length; its last 4 bytes zeros (build.py SONG_TRIM: unpacked in place)."""
    if RIFF != 'funbass' or LEAD != 'strings6' or os.environ.get('V_LEAD') or HOLD != GAME_HOLD:
        sys.exit('--game: the game\'s is the funbass riff and the strings6 lead at their levels (RIFF, LEAD, V_LEAD: trials)')
    mod = build()
    tr, nh = fv.halves(mod)
    room = sum(len(open(os.path.join(d, f), 'rb').read()) for f in ('song1_header.bin', 'song1_tracks.bin'))
    data = fv.game_header(mod, TIMER) + tr
    if len(data) > room - 4:
        sys.exit(f'the ST\'s tune: {len(data)} bytes, song 1\'s place {room} (its last 4 zeros)')
    open(os.path.join(d, 'song_fight2.bin'), 'wb').write(data + bytes(room - len(data)))
    print(f'{d}/song_fight2.bin: the ST\'s tune, {nh} half tracks, {len(data)} bytes of song 1\'s {room}')


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    if sys.argv[1] == '--game':
        return game(sys.argv[2])
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    mod = build()
    tr, nh = fv.halves(mod)
    size = 600 + len(tr)
    stem = os.path.join(out, f'st_remix_{RIFF}' + (f'_lead_{LEAD}' if LEAD != 'korg' else '')
                        + (f'_hold_{HOLD}' if HOLD != 'none' else ''))   # (the first
                                                         # renders' names: the korg's without a suffix)
    open(stem + '.ust', 'wb').write(mod)
    open(stem + '.mod', 'wb').write(fs.to_protracker(mod))
    loop = len(ST_BARS) * 16 * SPEED / TICK_HZ
    render(mod, stem + '.wav', loop + 8 * 16 * SPEED / TICK_HZ)
    r = subprocess.run([sys.executable, os.path.join(HERE, 'sfx_preview.py'), stem + '.ust', str(TICK_HZ),
                        stem + '_fight.wav', '--seconds', f'{loop:.1f}'], capture_output=True, text=True)
    if r.returncode:
        print(r.stderr.strip() or r.stdout)
    print(f'lead {LEAD}: level in its phrases {lead_level(mod):.1f} dB (korg\'s 40: measure with LEAD=korg)')
    print(f'{stem}.ust: {mod[470]} positions, {max(mod[472:472 + mod[470]]) + 1} patterns, {nh} half tracks: '
          f'{size} bytes of song 1\'s place 4,840 ({4840 - 4 - size} left); a loop of {loop:.1f} s')


if __name__ == '__main__':
    main()
