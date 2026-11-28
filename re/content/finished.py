#!/usr/bin/env python3
"""The tunes' own samples, finished: kept as files once made, and read by the build from then on.

Two sets are made by arithmetic the build should not repeat: the remix's (synthesised: content/fight_song.py,
percussion.py; noise from a seeded generator, filters by FFT) and tune3's (cut from a recording's stems:
content/fight_metal.py, tune3_song.py; the stems are not in the source release). A set kept
here is the game's, byte for byte, whatever the maths library's version, and needs nothing it was made from.

assets/sound/music/SET.txt: a line a sample, "NAME LOOP_START LOOP_LENGTH" (as the tune's module has them: a
loop's start in bytes and its length in words for tune3, in bytes for the remix: each set as its maker returns
it); SET_NAME.raw: its bytes (signed, 8 bits).

load(SET): {NAME: (bytes, LOOP_START, LOOP_LENGTH)}, or None when the set is not there or HKM_SAMPLES=make (the
makers then make it anew: a changed sample is finished again by its maker's --finish, which never writes over
a kept set without --force)."""
import os

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'sound', 'music')


def load(name):
    listing = os.path.join(DIR, name + '.txt')
    if os.environ.get('HKM_SAMPLES') == 'make' or not os.path.exists(listing):
        return None
    out = {}
    for line in open(listing):
        t = line.split('#', 1)[0].split()
        if t:
            out[t[0]] = (open(os.path.join(DIR, f'{name}_{t[0]}.raw'), 'rb').read(), int(t[1]), int(t[2]))
    return out


def save(name, samples, force=False):
    """samples: {NAME: (bytes, LOOP_START, LOOP_LENGTH)}. Returns what it says of it."""
    listing = os.path.join(DIR, name + '.txt')
    if os.path.exists(listing) and not force:
        return f'{os.path.relpath(listing)}: there already (--force writes over it)'
    os.makedirs(DIR, exist_ok=True)
    for n, (raw, a, b) in samples.items():
        open(os.path.join(DIR, f'{name}_{n}.raw'), 'wb').write(raw)
    with open(listing, 'w') as f:
        f.write(f'# {name}: NAME LOOP_START LOOP_LENGTH (content/finished.py)\n')
        for n, (raw, a, b) in samples.items():
            f.write(f'{n} {a} {b}\n')
    return f'{os.path.relpath(listing)}: {len(samples)} samples, {sum(len(v[0]) for v in samples.values())} bytes'
