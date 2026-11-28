#!/usr/bin/env python3
"""Proposals to hear: the pre-fight jingle (song 2) and the knockdown and win tune (song 3) remixed on the samples
a fight has in memory (user 2026-11-17: "With all the samples that we have, can you propose remixes of the pre
fight and win tunes?"). Not in the game: WAVs through the lab's replayer (50 ticks a second; song 2 two
semitones down, as the game plays it).
The samples: what is always there (funbass, strings6, the korg lead, steinway, the drums' start, hihat2) and the
loaded fight tune's kick, snare and open chord (SET: tune3's, cut from the recording; or the remix's). Not the chug:
tune3's is recorded 4 semitones lower than the remix's, so one pattern would play two keys. An open chord is cut
two rows on (tune3's loops, the remix's does not: the same length either way).
Song 2 as it is: a string pad, the piano's figure A G A C in octaves, 16 kicks then 16 snares; then the drum
run, a hi-hat scale up, three hits E D C and a last one.
  2A drums: the kicks on the beat, loud and soft in turn; the snares a roll that swells; under the drum run a
     kick and a snare in turn; the three hits and the last one with the open chord.
  2B guitar: 2A, and the piano's lower octave gives way to open chords on the figure's accents (A, then C).
  2C (the user, of 2B in the game, 2026-11-17: "The percussion-only parts of bar5-6: can they be restored to the
     original Tiertex jingle? In the crescendo from bar 3 to 4, can we have the kick instead of the snare?"): 2B
     with the swelling roll on the kick and the drum run as Tiertex's, on its three channels, nothing under it.
  2D (the user, of 2C: "now in bar 5-6 I can hear a stab that was not in Tiertex's version"): 2C without the open
     chord on the three hits E D C (the snare there, as before the remix), and with the piano's two low notes
     before the drum run back (2B and 2C lost them).
  2E (the user: "not the way I intended it. Let's go back to prefight_C"; the kick "does rise, but it starts too
     low"): 2C with the roll's volumes 16 to 64 by equal ratios (12 dB).
  2F (the user, of 2E in the game: "I'd still like the kick in bars 3-4 to be louder"): 2E with the roll from 28
     to 64 (64 is the most a channel plays: louder is a higher start; 7 dB of rise).
  2G (the user: "please also implement the jingle with the remix's kick and the new tune's guitar"): 2F on its
     own kick and chord (own()), whichever fight tune is loaded; the snare still the loaded tune's. The game's
     since the disk's layout work made its room (before it the disk was 2,503 bytes short).
  (The drum run of bars 5-6: its sample's volume in the song's header is 0, so it is silent in the game and
  was in Tiertex's. These renders gave it 64 until 2026-11-17: the user's "loud percussion beat ... not on
  Tiertex's version". base() now takes the song's own volumes.)
Song 3 as it is: the funbass's riff in thirds (on D, then G; A, then G; a last D), a hi-hat every beat, a string
pad.
  3A drums: kick and snare in turn for the hi-hat; the last note with a kick.
  3B guitar and lead: 3A; the riff's upper line on the korg, an octave up; open chords on its accents for the pad.
usage: [SET=remix] jingle_remix.py OUTDIR   (from re/)
       jingle_remix.py --game BUILD_DIR   (song 2's patterns in the game: proposal B)"""
import os
import struct
import sys
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
os.environ['SET'] = 'fit' if os.environ.get('SET', 'tune3') != 'remix' else 'full'
import fight_song as fs                                   # noqa: E402
import fight_variation as fv                              # noqa: E402
import music_lab as ml                                    # noqa: E402

REMIX = os.environ['SET'] == 'full'
MUSIC = os.path.join(HERE, '..', 'assets', 'music')
KICK, SNARE, OPEN, KORG, TOM, HAT = 15, 14, 6, 4, 10, 13
JK, JO, JO_LEN = 11, 12, 1160                             # the jingle's own kick and chord: their sample numbers (no
BUILD = os.path.join(HERE, '..', 'build')                 # song plays 11 or 12), the chord's bytes


def own():
    """The jingle's own two samples (user 2026-11-17: "I like the kick of with_remix and the guitar of with_tune3";
    kept in the menus' half of the overlay, in memory through the pre-fight screen: src/pfload.i jk_kick,
    jk_open): the remix's kick as the game has it, and the first JO_LEN bytes of tune3's open chord, its last 64
    faded. From the build's own files (build.py makes them before this runs)."""
    eq = lambda f: {l.split()[0]: l.split()[2] for l in open(os.path.join(BUILD, f)) if '\tequ\t' in l}
    a, t = eq('song1_samples.i'), eq('tune3_samples.i')
    at = int(a['s_kick'].split('+')[1])
    kick = open(os.path.join(BUILD, 'song1_samples.bin'), 'rb').read()[at:at + int(a['KICK_LEN'])]
    at = int(t['T3_SNARE_LEN']) + int(t['T3_CHUG_LEN'])
    x = np.frombuffer(open(os.path.join(BUILD, 'tune3_smp.bin'), 'rb').read()[at:at + JO_LEN], np.int8).astype(float)
    x[-64:] *= np.linspace(1, 0, 64)
    return kick, np.round(x).astype(np.int8).tobytes()


def base(name):
    """A song of the game's (its patterns; song 2's last hits on the new drums) on the samples in memory."""
    if REMIX:
        kit = fv.build()[0]
    else:
        import tune3_song as t3
        kit = t3.build()
    k, o = ml.Song(kit), ml.Song(open(os.path.join(MUSIC, name + '.ust'), 'rb').read())
    hdr = bytearray(k.hdr)
    smp = [bytes(x) for x in k.samples]
    for slot, src, cut in ((2, 2, None), (7, 7, 4800), (10, 11, 600)):   # strings6, steinway, the drums' start
        raw = bytes(o.samples[src - 1])[:cut]
        e, eo = 20 + 30 * (slot - 1), 20 + 30 * (src - 1)
        hdr[e:e + 30] = o.hdr[eo:eo + 30]
        hdr[e + 22:e + 24] = struct.pack('>H', len(raw) // 2)
        if slot == 10:                                    # (the drum span: the song's own entry, its volume 0: the drum
            hdr[e + 24:e + 30] = struct.pack('>BBHH', 0, o.hdr[20 + 30 * 9 + 25], 0, 1)   # run is written but silent,
        smp[slot - 1] = raw                               # Tiertex's too; 64 here at first: a run no one ever heard)
    for slot, raw in zip((JK, JO), own()):                # (the jingle's own kick and chord)
        hdr[20 + 30 * (slot - 1) + 22:20 + 30 * (slot - 1) + 30] = struct.pack('>HBBHH', len(raw) // 2, 0, 64, 0, 1)
        smp[slot - 1] = raw
    for slot in (13, 14, 15):                             # (the hi-hat's, the snare's and the kick's volumes: the song's
        hdr[20 + 30 * (slot - 1) + 25] = o.hdr[20 + 30 * (slot - 1) + 25]   # own header's, as in the game)
    hdr[470], hdr[471] = o.hdr[470], 0
    hdr[472:600] = o.hdr[472:600]
    pat = bytes(o.pat)
    if name == 'hkmtwo':
        pat = fv.jingle_end(pat)
    return ml.Song(bytes(hdr) + pat + b''.join(smp))


def put(s, p, row, ch, note=None, smp=0, eff=0, prm=0):
    s.put(1024 * p + 16 * row + 4 * ch, fs.per(note) if note else 0, smp, eff, prm)


def clear(s, p, ch, rows=range(64)):
    for r in rows:
        put(s, p, r, ch)


def stab(s, p, row, ch, note, vol=56, rows=2):
    put(s, p, row, ch, note, OPEN, 0xC, vol)
    if row + rows < 64:
        put(s, p, row + rows, ch, 'C-3', HAT, 0xC, 0)        # (its end: a silent one-shot)


def song2(v, s=None):
    s = s or base('hkmtwo')
    if v == 'now':
        return s
    clear(s, 0, 3)
    for i, r in enumerate(range(0, 32, 4)):                # the kicks on the beat, loud and soft
        put(s, 0, r, 3, 'A-1', KICK, 0xC, 64 if i % 2 == 0 else 44)
    for i, r in enumerate(range(32, 64, 2)):               # a roll that swells: the snares; C: the kick
        # (D, the user: "can the kick in 3-4 get progressively louder?": 18 to 63 in equal steps rose 11 dB, 7 of
        # them over its first half; from 6 to 64 by equal ratios: 1.4 dB a hit, 21 in all)
        vol = round(6 * (64 / 6) ** (i / 15)) if v == 'D' else round(16 * 4 ** (i / 15)) if v == 'E' else \
            round(28 * (64 / 28) ** (i / 15)) if v in 'FG' else 18 + 3 * i
        put(s, 0, r, 3, 'A-1' if v in 'CDEFG' else 'D-2', KICK if v in 'CDEFG' else SNARE, 0xC, vol)
    if v in 'CDEFG':                                           # C: the drum run as Tiertex's (its three channels); the two
        for r in (0, 4):                                   # hits before it the snare still (they named no sample: the
            per, _smp, _e, _p, o = s.cell(1, r, 3)         # channel's last, the kick now)
            s.put(o, per, SNARE, 0, 0)
    else:
        clear(s, 1, 1, range(8, 28))                       # the drum run: one channel's, a kick and a snare under it
        clear(s, 1, 2, range(8, 28))
        for i, r in enumerate(range(8, 28, 4)):
            put(s, 1, r, 1, 'A-1', KICK, 0xC, 64)
            put(s, 1, r + 2, 2, 'D-2', SNARE, 0xC, 40 + 5 * i)
    if v == 'D':                                           # D: the three hits as they were (no chord), and the piano's
        for r in (0, 4):                                   # two low notes before the run back (they named no sample:
            per, _smp, _e, _p, o = s.cell(1, r, 2)         # the channel's last, the chords' silent end now)
            s.put(o, per, 7, 0, 0)
    else:
        for r, n in ((28, 'E-2'), (30, 'D-2'), (32, 'C-2')):   # the three hits: kick (as now), snare, the open chord
            put(s, 1, r, 2, n, OPEN, 0xC, 60)
        put(s, 1, 36, 2, 'C-3', HAT, 0xC, 0)
    put(s, 1, 38, 1, 'A-1', KICK, 0xC, 64)                 # the last one: the drum, a kick, the chord, a snare
    stab(s, 1, 38, 2, 'A-1', 60, 6)
    put(s, 1, 38, 3, 'D-2', SNARE, 0xC, 60)
    if v in ('B', 'C', 'D', 'E', 'F', 'G'):                # open chords for the piano's lower octave
        clear(s, 0, 2)
        for half, n in ((0, 'A-1'), (32, 'C-2')):
            for r in (0, 6, 12, 16, 22, 28):
                stab(s, 0, half + r, 2, n, 52, 3)
    if v == 'G':                                           # G: every kick the jingle's own (the remix's), every chord its
        for o in range(0, len(s.pat), 4):                  # own (tune3's), whichever fight tune is loaded
            smp = s.pat[o + 2] >> 4
            if smp in (KICK, OPEN):
                s.pat[o + 2] = ((JK if smp == KICK else JO) << 4) | (s.pat[o + 2] & 0xF)
    return s


def song3(v):
    s = base('hkmthree')
    if v == 'now':
        return s
    for p in (0, 1):                                       # kick and snare in turn for the hi-hat
        clear(s, p, 2)
        for i, r in enumerate(range(0, 64, 4)):
            if i % 2 == 0:
                put(s, p, r, 2, 'A-1', KICK, 0xC, 64)
            else:
                put(s, p, r, 2, 'D-2', SNARE, 0xC, 52)
    put(s, 2, 0, 2, 'A-1', KICK, 0xC, 64)
    if v == 'B':
        for p in (0, 1, 2):                                # the upper line on the korg, an octave up
            for r in range(64):
                per, smp, eff, prm, o = s.cell(p, r, 1)
                if per:
                    i = ml.PER.index(per) - 12 * 2 + 12    # (funbass's octave 2 is the korg's 1; then one up)
                    s.put(o, ml.PER[max(0, min(35, i))], KORG, 0xC, 34)
        clear(s, 0, 3), clear(s, 1, 3), clear(s, 2, 3, range(0, 8))
        for p, a, b in ((0, 'D-2', 'G-1'), (1, 'A-1', 'G-1')):
            for half, n in ((0, a), (32, b)):
                for r in (0, 12, 24):
                    stab(s, p, half + r, 3, n, 54, 3)
        stab(s, 2, 0, 3, 'D-2', 60, 7)
    return s


def main():
    if sys.argv[1] == '--game':                           # (user 2026-11-17: "I'd take prefight_B and leave the win as
        d = sys.argv[2]                                   # now": song 2's patterns for the build, hkm.s song_hkmtwo)
        s = ml.Song(open(os.path.join(MUSIC, 'hkmtwo.ust'), 'rb').read())
        s.pat = bytearray(fv.jingle_end(bytes(s.pat)))
        pat = bytes(song2('G', s).pat)
        data = bytearray(open(os.path.join(HERE, '..', 'src', 'data', '01ab20.bin'), 'rb').read())
        data[:len(pat)] = pat
        open(os.path.join(d, 'song2_patterns.bin'), 'wb').write(data)
        kick, chord = own()
        open(os.path.join(d, 'jingle_kick.bin'), 'wb').write(kick)
        open(os.path.join(d, 'jingle_open.bin'), 'wb').write(chord)
        open(os.path.join(d, 'jingle_samples.i'), 'w').write(
            '; generated by content/jingle_remix.py --game: the pre-fight jingle\'s own kick and chord (src/pfload.i)\n'
            f'JK_KICK_LEN\tequ\t{len(kick)}\nJK_OPEN_LEN\tequ\t{len(chord)}\n')
        print(f'{d}/song2_patterns.bin: the pre-fight jingle, proposal G ({len(pat)} bytes of patterns), its kick and chord')
        return
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, make, low in (('prefight', song2, True), ('win', song3, False)):
        for v in ('now', 'A', 'B') + (('C', 'D', 'E', 'F', 'G') if low else ()):
            s = make(v)
            mute, _ = ml.apply(s, ['transpose -2'] if low else [])
            l, r = ml.render(s, mute, None, 50.0)
            tail = int(1.2 * ml.RATE)
            pcm = np.stack([np.concatenate([l, np.zeros(tail)]), np.concatenate([r, np.zeros(tail)])], axis=1)
            pcm = (pcm / max(1.0, np.abs(pcm).max()) * 32000).astype('<i2')
            f = os.path.join(out, f'{name}_{"as_now" if v == "now" else v}.wav')
            with wave.open(f, 'wb') as w:
                w.setnchannels(2), w.setsampwidth(2), w.setframerate(ml.RATE)
                w.writeframes(pcm.tobytes())
            print(f'{f}: {len(l) / ml.RATE:.1f} s, level {20 * np.log10(np.sqrt(((l + r) ** 2).mean()) + 1e-9):.1f} dB')
            if low and v == 'E':                          # (the user: "That's it! prefight_E - now the mod version": a
                e = 20 + 30                               # ProTracker module of it as the game plays it: its notes two
                _vol, rs, rl = s.sinfo(2)                 # semitones down already (apply), strings6 its loop alone, as
                if rs > 4:                                # the game plays a looped sample; the drum run's volume 0)
                    s.samples[1] = s.samples[1][rs:rs + rl]
                    s.hdr[e + 22:e + 24] = struct.pack('>H', rl // 2)
                    s.hdr[e + 26:e + 30] = struct.pack('>HH', 0, rl // 2)
                open(f[:-4] + '.mod', 'wb').write(fs.to_protracker(s.data()))
                print(f'{f[:-4]}.mod')


if __name__ == '__main__':
    main()
