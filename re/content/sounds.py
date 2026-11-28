#!/usr/bin/env python3
"""The remaster's sound effects (src/sfx.i; user 2026-11-05): the user's picks among the candidate
sounds (the common ones, and the FIGHT! voice) made game-ready by sfx.py into assets/sound/sx_*.raw (as
starter.py's fight.raw: the raws are what the build reads; this remakes them). The user's cuts: one hit for
light and medium (hit_mid1: hit_light3 was close), the heavy one, the block and the fall shortened to fit
11 kHz's Knockdown (the swing dropped for it); Knockdown (its second version) its "nnn" lead-in cut to its
last 40 ms, 60 ms out of the stop before "down".
The fighters' (user's picks 2026-11-05): the groans (male, female, Brutus's
bull, Shepski's dog) longer than the first previews (user), at 6 kHz (low: little lost); the shouts and
words at 7 kHz: Kwon's kiai longer, Brutus's snort longer, Igor's "Davai!" its lead-in to the d shortened,
Helga's "Kneel!" toned down, Sagan's "Yalla!" faster; Merkeva's launch and boom, Franz's splash; the swing
(swing1, the only viable one: user) for the common moves.

usage: sounds.py   (macOS: afconvert makes each source mp3 a 16-bit mono WAV first)"""
import os
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS = [                                             # (name, source, sfx.py options)
    ('sx_hit', 'hit_mid1', ['--max', '0.2']),
    ('sx_heavy', 'hit_heavy3', ['--max', '0.22']),
    ('sx_block', 'block2', ['--max', '0.15']),
    ('sx_fall', 'fall_heavy4', ['--max', '0.13', '--drive', '6']),   # (fall3 till 2026-11-15; the user: a heavier
                                                    # thud, fall_heavy4 of four,
                                                    # build/sound_audition; 2026-11-16 "I can hardly hear the tank
                                                    # blast (or the fall thud for that matter)": drive 6, its
                                                    # loudest 60 ms 0.70 of full scale, 0.38 before: as
                                                    # Merkeva's boom, 0.79, the heavy hit 0.88)
    ('sx_knockdown', 'knockdown2', ['--start', '0.25', '--end', '0.95', '--cut', '0.50:0.56', '--period', '322']),   # (no longer in the game,
    # user 2026-11-14: src/sfx.i; its file kept)
    ('sx_swing', 'swing1', ['--max', '0.15']),
]
FIGHTERS = [                                           # (each fighter's own)
    ('fx_groan_male', 'groan_male3', ['--max', '0.7', '--period', '590']),
    ('fx_groan_female', 'groan_female3', ['--max', '0.7', '--period', '590']),
    ('fx_groan_bull', 'groan_bull3', ['--start', '0.08', '--max', '0.8', '--period', '590']),
    ('fx_groan_dog', 'groan_dog3', ['--max', '0.3']),
    ('fx_kiai_kwon', 'kiai_kwon1', ['--max', '0.65', '--period', '507']),
    ('fx_ha_maria', 'ha_maria2', ['--max', '0.4', '--period', '507']),
    ('fx_bark_shepski', 'bark_shepski3', ['--max', '0.25']),
    ('fx_growl_shepski', 'growl_shepski3', ['--max', '0.3', '--period', '590']),   # (user 2026-11-12: his run
    ('fx_snarl_shepski', 'snarl_shepski2', ['--max', '0.45', '--period', '590']),  # under the legs; the hit and
                                                    # run's spring: shepski.i sh_sound, not by his pictures; the
                                                    # snarl's second version, user 2026-11-12: loud through 0.45 s)
    ('fx_snort_brutus', 'snort_brutus3', ['--max', '0.6', '--period', '590']),
    ('fx_clop_brutus', 'clop_brutus1', ['--max', '0.16', '--period', '590']),   # a hoof (user 2026-11-10: on each
                                                    # stride of his charge, a gallop's sequence: brutus.i br_post)
    ('fx_hiccup_franz', 'hiccup_franz1', ['--max', '0.15']),
    ('fx_prost_franz', 'prost_franz_oxley', ['--max', '0.5', '--period', '590']),
    ('fx_davai_igor', 'davai_igor_david', ['--start', '0.22', '--end', '0.8', '--period', '507']),
    ('fx_kneel_helga', 'kneel_helga_hope', ['--max', '0.597', '--period', '507', '--level', '0.7', '--drive', '0.8']),
                                                    # (user 2026-11-10: her one line, the lasso's catch and her
                                                    # win, at 7 kHz: "Hebbes!" and "Gotcha!" unlike its voice)
    ('fx_yalla_sagan', 'yalla_sagan_oxley', ['--start', '0.14', '--end', '0.6', '--speed', '1.25', '--period', '507']),
    ('fx_launch_merkeva', 'launch_merkeva1', ['--max', '0.33', '--period', '507']),   # (0.4 till his laugh: the least for it)
    ('fx_boom_merkeva', 'boom_merkeva3', ['--max', '0.44', '--period', '590']),   # (0.5, as the launch)
    ('fx_splash_franz', 'splash_franz2', ['--max', '0.27']),
    ('fx_belch_hans', 'belch_hans3', ['--max', '0.295', '--period', '590']),  # (user 2026-11-06: version 2 with room
                                                                           # for it, else 3: 3, for his lines; trimmed
                                                                           # for "Hau ruck!")
    ('fx_wiewar_hans', 'wiewar_hans_john1', ['--start', '0.72', '--end', '1.58', '--speed', '1.25',
                                             '--period', '590']),   # "Wie war ich?" (his win line; "Na," dropped)
    ('fx_laugh_merkeva', 'laugh_merkeva_david', ['--start', '0.18', '--end', '0.85', '--period', '700']),   # his win
                                                    # line, 3 ha's (user 2026-11-06)
    ('fx_hauruck_hans', 'hauruck3_hans_john_fast', ['--start', '0.16', '--end', '1.015', '--cut', '0.835:0.875',
                                                    '--speed', '1.25', '--period', '590']),   # (his throw's bridge;
                                                    # the closure before "k" shortened, its burst kept)
    ('fx_hwaiting_kwon', 'hwaiting_kwon_adam', ['--start', '0.12', '--end', '0.95', '--period', '590']),   # "Hwaiting!"
                                                    # (user 2026-11-10: his win and the 360's roundhouse)
    ('fx_venga_miguel', 'venga_miguel_david', ['--start', '1.2', '--period', '352']),   # "¡Venga!" (user
                                                    # 2026-11-09: its second burst, his one line, the cape
                                                    # throw only; the highest rate the pool takes)
]
TAKES = os.path.join(ROOT, 'assets', 'kit', 'sound', 'layer', 'common')
# each fight's own sounds (build.py snd_files, src/sfxload.i): the groans (male, female, bull, dog) and each
# character's own, in their order (the triggers' numbers: sfx.i SX_OWN); the impacts on channel 2, the voices 1 (build.py VOICE_CH)
SHATTER = 'smash1'                                    # a bottle's: the songs' unplayed smash1 (Tiertex's: from the
                                                       # game's data at the build, build.py snd_files; user
                                                       # 2026-11-06: out of the resident samples, Franz's only)


def shatter(root):
    """The shatter's samples from the game's data (ROOT/orig_game_0800.bin): smash1, the drums' span's second,
    2,800 of its 3,500 bytes, the last 400 faded (its tinkle's tail; user 2026-11-06: room for Hans's line)."""
    o = 0x135a8 + 3000 - 0x800
    raw = bytearray(open(os.path.join(root, 'orig_game_0800.bin'), 'rb').read()[o:o + 2800])
    for i in range(400):
        v = raw[2400 + i] - 256 if raw[2400 + i] > 127 else raw[2400 + i]
        raw[2400 + i] = round(v * (400 - i) / 400) & 0xFF
    return bytes(raw)


GROANS = ('fx_groan_male', 'fx_groan_female', 'fx_groan_bull', 'fx_groan_dog')
GROAN_OF = (0, 0, 3, 1, 1, 0, 2, 0, 0, 0, 0)          # (Kwon, Igor, Shepski, Maria, Helga, Miguel, Brutus, Hans,
OWN = {0: ['fx_kiai_kwon', 'fx_hwaiting_kwon'], 1: ['fx_davai_igor'],      # Franz, Sagan, Merkeva)
       2: ['fx_bark_shepski', 'fx_growl_shepski', 'fx_snarl_shepski'], 3: ['fx_ha_maria'], 4: ['fx_kneel_helga'], 6: ['fx_snort_brutus', 'fx_clop_brutus'],
       8: ['fx_prost_franz', 'fx_splash_franz', SHATTER], 9: ['fx_yalla_sagan'],
       5: ['fx_venga_miguel'],
       7: ['fx_belch_hans', 'fx_wiewar_hans', 'fx_hauruck_hans'], 10: ['fx_launch_merkeva', 'fx_boom_merkeva', 'fx_laugh_merkeva']}
IMPACTS = ('fx_launch_merkeva', 'fx_boom_merkeva', 'fx_splash_franz', SHATTER, 'fx_clop_brutus')
CUES = ('fx_boom_merkeva', 'fx_splash_franz', SHATTER) + GROANS   # (sfx.i priority 3: the blows' cues, the groans, to
                                                       # be heard: user 2026-11-05; the others 2)
BACKGROUND = ('fx_clop_brutus',)                      # (priority 1, as the swing: Brutus's hooves cut no fall)
# When a fighter's picture changes (sfxload.i sx_frames): the swing (S) and / or one of his own sounds (its
# OWN index), by his frame, his move too where given (his jump attack while one is on; engine.i EM_*: Brutus's charge shows his crouching
# punch's frame); the first entry that matches; past them, the stock attacks' frames swing (SWING_FRAMES:
# the jump kicks 2, 3, the crouching punch 4, the sweeps 5, the high kick $A, the punch $E); None: nothing
# (user 2026-11-05: no swing on Igor's hip throw, Brutus's charge, a run). The win lines (WIN: OWN
# index): as the beaten one lands (user: maybe Davai too).
S = 'swing'
SWING_FRAMES = (2, 3, 4, 5, 0xA, 0xE)
SHOUTS = {0: [(2, 9, (S, 0)), (0x18, None, (S, 0)), (27, None, (S, 0)), (0x1A, None, (S, 1))],   # Kwon: his kiai on the flying spin
                                                     # (EM_FLYSPIN: in the air the jump attack's), the jumping back
                                                     # kick, the kihap counter (user 2026-11-10: not the straight
                                                     # jump's kick, frame 2 too: its swing); "Hwaiting!" on the
                                                     # 360's roundhouse
          1: [(20, None, (S, 0)), (21, None, (0,)), (17, None, (S,))],   # Igor: the headbutt, the hip throw
          2: [(19, None, (0,)), (21, None, None), (5, None, None), (3, None, None)],   # Shepski: the leap; the
                                                     # dash-bite; 3 his dive's top (jumps.i: 3 then 2, one swing)
          3: [(17, None, (S, 0)), (20, None, (0,))],  # Maria: the backfist, the hip check
          4: [(20, None, (0,))],                       # Helga: the lasso's pull ("Kneel!", as her win)
          6: [(4, 10, (0,))],                          # Brutus: the charge (EM_CHARGE)
          8: [(3, None, (0,)), (21, None, (1,)), (20, None, (S,)), (5, None, None), (17, None, None)],
          7: [(17, None, (0,)), (21, None, (2,)), (20, None, None), (3, None, None)],   # Hans: the belch, the
                                                     # bridge ("Hau ruck!"); 3 the roll into his drop: its swing
                                                     # on 2 alone (user 2026-11-13: two whooshes a drop)
          5: [(21, None, (0,)), (9, None, (0,))],      # Miguel: the cape throw; his win pose too (user 2026-11-17:
                                                     # "He says Venga! also in his win pose": as he strikes it)
          10: [(21, None, (0,))],                      # Merkeva: the missile's launch (merkeva.i)
          9: [(21, None, (0,)), (3, None, None), (23, None, (S,)), (17, None, (S,))]}   # Franz: the throw,
WIN = {0: 1, 1: 0, 4: 0, 7: 1, 8: 0, 10: 2}                               # the splash; Sagan: the run, its stride
FTAKES = os.path.join(ROOT, 'assets', 'kit', 'sound', 'layer', 'fighters')


def period(name):
    """A sound's Paula period (sfx.py --period; 428 if none)."""
    if name == SHATTER:
        return 428
    for n, _, opts in SOUNDS + FIGHTERS:
        if n == name:
            return int(opts[opts.index('--period') + 1]) if '--period' in opts else 428
    raise KeyError(name)


def main():
    """usage: sounds.py [--preview DIR] [--only NAME,..]: also each as Paula plays it (DIR/NAME.wav); --only those
    sounds alone (assets/sound/NAME.raw)"""
    tmp = tempfile.mkdtemp()
    pv = sys.argv[sys.argv.index('--preview') + 1] if '--preview' in sys.argv else None
    only = sys.argv[sys.argv.index('--only') + 1].split(',') if '--only' in sys.argv else None
    for d, table in ((TAKES, SOUNDS), (FTAKES, FIGHTERS)):
        for name, take, opts in table:
            if only and name not in only:
                continue
            wav = os.path.join(tmp, take + '.wav')
            subprocess.run(['afconvert', '-f', 'WAVE', '-d', 'LEI16@44100', '-c', '1', os.path.join(d, take + '.mp3'), wav],
                           check=True)
            r = subprocess.run([sys.executable, os.path.join(ROOT, 'content', 'sfx.py'), wav,
                                os.path.join(ROOT, 'assets', 'sound', name + '.raw')] + opts
                               + (['--preview', os.path.join(pv, name + '.wav')] if pv else []), capture_output=True, text=True)
            print((r.stdout.strip() or r.stderr.strip()).replace(os.path.join(ROOT, 'assets', 'sound') + '/', ''))


if __name__ == '__main__':
    main()
