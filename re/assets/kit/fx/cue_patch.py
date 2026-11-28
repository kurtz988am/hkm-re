"""Hand edits of the sized hit cues, kept as patches (the user, 2026-11-17: "Can I edit the cues by hand?"; they
did). The sized cues (cue_sizes.py) are made from Tiertex's lettering, so the pictures themselves never ship: the
source release makes them from its user's own copy, and a hand edit goes with it as its changed pixels only
(cue_N_KIND.patch.png: the picture's size, the changed pixels as they are, every other one KEEP, 16, magenta; as
content/frame_patch.py's patches of his frames).

usage: python3 assets/kit/fx/cue_patch.py make    each sized cue in assets/frames_new/fx against what cue_sizes.py
                                                  makes today: its patch written (or removed: no edit left)
       python3 assets/kit/fx/cue_patch.py apply   the patches painted on the cues there (a release: after
                                                  cue_sizes.py made them)
       python3 assets/kit/fx/cue_patch.py check   make's comparison, nothing written: each patch on a fresh cue
                                                  gives the edit, pixel for pixel"""
import os
import subprocess
import sys
import tempfile
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cue_glyphs import RE

DIR = os.path.join(RE, 'assets', 'frames_new', 'fx')
NAMES = [f'cue_{n}_{k}.png' for n in range(4) for k in ('light', 'strong')]
KEEP, KEEP_RGB = 16, (255, 0, 255)


def pixels(im):
    return list(im.get_flattened_data() if hasattr(im, 'get_flattened_data') else im.getdata())


def fresh(tmp):
    """The sized cues as cue_sizes.py makes them, in tmp."""
    r = subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cue_sizes.py'),
                        '--force'], env=dict(os.environ, CUE_OUT=tmp), capture_output=True, text=True)
    if r.returncode:
        sys.exit(r.stderr.strip() or r.stdout)


def patched(base, patch):
    out = base.copy()
    out.putdata([p if q == KEEP else q for p, q in zip(pixels(base), pixels(patch))])
    return out


def main():
    mode = sys.argv[1] if len(sys.argv) == 2 else ''
    if mode == 'apply':
        n = 0
        for name in NAMES:
            p = os.path.join(DIR, name[:-4] + '.patch.png')
            if os.path.exists(p):
                base = Image.open(os.path.join(DIR, name))
                patch = Image.open(p)
                if patch.size != base.size:
                    sys.exit(f'{name}: its patch is {patch.size}, the cue {base.size}')
                patched(base, patch).save(os.path.join(DIR, name))
                n += 1
        return print(f'cues: {n} hand edits painted on')
    if mode not in ('make', 'check'):
        sys.exit(__doc__)
    with tempfile.TemporaryDirectory() as tmp:
        fresh(tmp)
        for name in NAMES:
            base, edit = Image.open(os.path.join(tmp, name)), Image.open(os.path.join(DIR, name))
            p = os.path.join(DIR, name[:-4] + '.patch.png')
            if base.size != edit.size:
                sys.exit(f'{name}: {edit.size}, made {base.size} today: a patch cannot hold another size')
            b, e = pixels(base), pixels(edit)
            diff = [KEEP if x == y else y for x, y in zip(b, e)]
            changed = sum(v != KEEP for v in diff)
            if mode == 'check':
                ok = (not changed and not os.path.exists(p)) or \
                    (os.path.exists(p) and pixels(patched(base, Image.open(p))) == e)
                print(f'{name}: {changed} pixels edited; ' + ('its patch gives the edit' if ok else 'ITS PATCH DOES NOT'))
                continue
            if not changed:
                if os.path.exists(p):
                    os.remove(p)
                print(f'{name}: as made (no patch)')
                continue
            out = Image.new('P', base.size)
            pal = (base.getpalette() or [])[:48]
            out.putpalette(pal + [0] * (48 - len(pal)) + list(KEEP_RGB))
            out.putdata(diff)
            out.save(p)
            print(f'{name}: {changed} pixels edited -> {os.path.basename(p)}')


if __name__ == '__main__':
    main()
