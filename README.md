# Human Killing Machine, rebuilt

> Just to reiterate: you won't find the full game images here; you have to build them yourself, and you're going to need the original game disks for _both_ the Amiga and ST versions to build _any_ of the images below. How you source them is for you to figure out. Please don't ask for the originals nor for the built images.

The build system, source patches and new art that turn your own copy of *Human Killing Machine* (Tiertex /
GO!/U.S. Gold, 1988) into four improved Amiga disk images, from a fixed version of the original up to a remaster,
and an Atari ST disk of the remaster. This repository holds none of the game's code or data: you supply them,
and the build takes what it needs from your copy. Each image comes out byte for byte the same as the project's
own, which the build checks.

| Image | Machine | What it is |
|---|---|---|
| `hkm_fixed.adf` | Amiga | the original game, fixed |
| `hkm_plus.adf` | Amiga | + quality of life |
| `hkm_enhanced.adf` | Amiga | + game modes, story, options, a new computer opponent |
| `hkm_remaster.adf` | Amiga | + every fighter reworked, blocking, wide scrolling stages, sounds, new music, endings |
| `hkm_remaster.st` | Atari ST | the remaster, converted |

Each Amiga image includes everything of the one before it. [PROFILES.md](PROFILES.md) says what each adds and
how the Atari ST's differs from the Amiga's remaster; [MOVES.md](MOVES.md) lists the remaster's moves;
[CHANGELOG.md](CHANGELOG.md) says what changed between releases. The Amiga images run on a stock Amiga 500 (Kickstart 1.2, 512 KB of chip RAM) and on later Amigas;
the Atari ST image on a 520ST with a double-sided drive and on later STs, STEs included.

## The remaster literally no one asked for

HKM would be just another poor computer game from Tiertex, had it not had a somewhat interesting story.
It was one of the few games they produced in the 1980's that was not an an arcade conversion, yet was made with
the intent of being the other way round, as it would later happen for Strider II. Following what was seemingly a
success (!) with the Street Fighter arcade ports, they quickly put together another globe-trotting versus fighter
with characters from countries not covered by SF1, and pitched it to Capcom for a sequel. Capcom declined.
U.S. Gold published it anyway. Nobody liked it. It became the lowest-rated game on Lemon Amiga with at least 50 ratings.

Decades later, the YouTube generation re-discovers the game, heavily criticises it for its political stereotypes,
but instead of being hated for them, HKM is derided for its low quality and gains a small cult status. But what
if it hadn't been that terrible? What if Tiertex had learned their lesson and produced a game whose only major
problem was the youthful shock value from its stereotypical characters and rather violent title?

The goal of this project is not to make the best possible versus fighter by current standards; it's not to make a
great game either, just one that would have been decent for what the genre's parameters were in 1988-89, and which
Tiertex could reasonably have developed and U.S. Gold shipped, had they only put a little more care into it. So the
principles by which this version was made are: (a) learn from the experience with Street Fighter 1 and take what good
it offered; (b) do not anticipate too much of what Capcom and SNK would unleash in 1991; (c) stick unapologetically
to the controversial content of the original game; (d) target actual home systems of the time of original release.
Here is what this translates into:

1. SF1 features: blocking, special moves, knockdowns, play styles that differed by fighter, basic background animations, 
scrolling stages, some speech here and there; except for bonus rounds, which weren't cool anyway until SF2's car came.
2. Hold off from adding features introduced in SF2 or Fatal Fury: combos, hit stun, interaction with the environment;
allow throws and close-range moves only for a few selected fighters.
3. Stock A500 or Atari ST 520, with some support for more RAM on both platforms; one double-sided floppy disk; stick to the original 16-colour palette, with minor exceptions.

So here you go: my meagre contribution to an alternate history of the Amiga as a gaming machine. I hope you like it.

And since the Atari ST came to the rescue for a change, by providing both the fixed sprites and an additional ingame tune, I'm returning the favour by releasing a version of the remaster for the ST as well.

## What you need

- **Python 3.8 or newer**, with `capstone` 5.0.7 exactly, `Pillow` and `numpy`:

  ```
  python3 -m venv .venv
  .venv/bin/pip install capstone==5.0.7 Pillow numpy
  ```

  (Use `.venv/bin/python3` for the commands below.) The exact capstone version matters: the build checks that
  its disassembly of your game is the one the source patch was made against. The listed images were built
  with Pillow 13.0.0 and numpy 2.5.4; other versions should give the same bytes, and the build says so if they
  do not.

- **vasm 1.9d** (the Motorola-syntax 68000 assembler), built into `tools/bin/` as [tools/README.md](tools/README.md)
  describes. It needs a C compiler and `make`. Both platforms' images are assembled with it.

- **Your copy of the game**, in a folder of its own (the build reads it and never writes to it). All three disks
  are needed, whichever platform you build for:

  - **Amiga**, one of:
    - a WHDLoad install's `Disk.1` (made by WHDLoad's installer from your original disk; an IPF of the
      original goes through that installer in an emulator first);
    - an ADF with the game's tracks at N × $1800 bytes (as the cracked releases have it).
  - **Atari ST, disks 1 and 2** (Pasti `.stx` or flat `.st` images). Disk 1 holds the ST original's own
    in-fight tune, which the remaster's second fight song remixes (the build reads its notes from your disk).
    Disk 2 holds the ST's copy of Merkeva's sprite sheet, which completes the one the Amiga release cut short.
  - **Optionally, a loading logo** of your own: `bootlogo.png` (an indexed PNG of at most 8 colours and 100
    rows; pixels past 128 wide are cut from the right), `bootlogo.iff` (an ILBM of 3 bitplanes, 100 rows, at
    most 128 pixels wide) or `bootlogo.bmp`. Without one, every image shows Tiertex's own loading logo.
    The logo is shown by the Amiga's enhanced and remaster images; the Atari ST's always shows Tiertex's.

  The files are recognised by their contents, whatever their names, but for two things: the Atari ST disks must
  end in `.st` or `.stx`, and the logo must be named as above.

### Supported disk images

These are the dumps the project was built and checked with. Another dump of the same disks works too, as long as
the files the build takes from it are the same: `prepare.py` checks each one against `re/release/originals.txt`
and names any that differ.

```
Amiga: WHDLoad install, Disk.1                                        835,072 bytes
  CRC32 5b63b7c1  MD5 93001f6a25956bac8821be692169ae8f
  SHA-1 d3d2c629428808e14718b578ced61212f201de29

Amiga: Human Killing Machine (1988)(GO!)[cr Diarrhea][t +4 Diarrhea].adf  901,120 bytes
  CRC32 d8eec492  MD5 0fa8f397b49389a86a29db194b263258
  SHA-1 8a645e46db3d2828c9a29136de911b6bc8bff526

Atari ST: Human Killing Machine (1988)(U.S. Gold)(Disk 1 of 2).stx     936,698 bytes
  CRC32 759425e6  MD5 49407e04d610a21bf36fa790f3c4f880
  SHA-1 7bf690c3d9284f7471b3ce7dc6c285510b837c4f

Atari ST: Human Killing Machine (1988)(U.S. Gold)(Disk 2 of 2).stx     936,102 bytes
  CRC32 46838bd3  MD5 3ae3a766309cd3f93761a6a5b04eab0a
  SHA-1 88022671f27818943addf2b45c5aa391d0d57c92
```

One Amiga image is enough: `Disk.1` or the ADF. The cracked ADF's loader is not the original's, which no image
uses; only `build.py --check-original` (the reassembly of the original game, a check for developers) needs
`Disk.1`.

**Do not ask me for the original disk images, nor for the new game builds.** This toolkit, and the guide to using
it, is all I can do for you.

### The images it makes

With no logo of your own, the images are these (SHA-1; `re/release/images.txt` lists them too):

```
hkm_fixed.adf      3b61f07b1aec22da84a5268b7ebfa472e1f79167
hkm_plus.adf       399200f2bb5bfc2957e8ecdd5f077a715669dfbd
hkm_enhanced.adf   eee1a08adfc3236583b4119eff8cecd263211166
hkm_remaster.adf   63ad228eaa4a0657e32fecbdb8b89f82a2c1d7a1
hkm_remaster.st    408765161d0943807242ec139ff63981e8b7d781
```

With a logo of your own, the Amiga's enhanced and remaster images differ from these, as they should; the
others, the Atari ST's included, stay the same.

## Building

```
python3 re/release/prepare.py path/to/your/originals
python3 re/build.py
```

`prepare.py` checks the tools, takes what the build needs from your originals (and checks each file against
`re/release/originals.txt`), makes the game's source from them (`re/src/hkm.s`: a disassembly of your copy with
this project's patch applied) and the few pictures drawn from the game's own. `build.py` then writes the five
images to `re/build/`, and says for each whether it is the one `re/release/images.txt` lists.

To build for one platform only:

```
python3 re/build.py --platform amiga      the four Amiga images
python3 re/build.py --platform st         the Atari ST image
python3 re/build.py --profile remaster    the remaster alone, for both platforms
```

The Atari ST image is built in two steps: `build.py` runs itself again with `--define ST` (the game's code and
data as the ST takes them, written to `re/build/hkm_remaster_st.adf`: a step of the build, not a disk for an
Amiga), then `re/atari/build_st.py --game` puts the ST's boot sector, kernel and loader around it
(`re/build/st/game.st`, copied to `re/build/hkm_remaster.st`). `build.py --help` lists the other options.

Where the remaster keeps one of the original's pictures with a change (Kwon's face on his own frames, for
instance), the repository holds only the changed pixels: the build paints them onto the frames taken from
your copy.

## Playing on an Amiga

Any Amiga emulator configured as an Amiga 500 runs the images: Kickstart 1.2 or 1.3, 512 KB of chip RAM. The
remaster needs no more than that. With extra memory it keeps what it loads and reloads nothing, animates the
stages and plays demo fights in the attract loop. Keys: P pauses, Esc returns to the title (from plus on); in
the remaster, H while paused shows the screen undimmed (for a screenshot), and in its fights F1, F2 and F3 switch
the stage's parallax, the impact shake and the shadows. Player 1
plays with a joystick in port 2 or the keyboard (the cursor keys, Right Alt to fire, Right Shift as the second
button); player 2, in versus, with W A S D, Left Alt and Left Shift, or a joystick in port 1. The OPTIONS
menu's CONTROLS set one or two fire buttons; with two, each fighter's moves are shared out between them.

The game saves its high scores to its disk, and an emulator may keep that written disk apart from your image
file: FS-UAE, unless told otherwise, keeps it in its save states folder (`Save States/<configuration>/`, under
the image's name) and from then on loads that copy whenever the configuration inserts an image of the same name,
even a newly built one. After a rebuild, if you see an older version, delete that copy (or give the new image
another name). With `writable_floppy_images = 1` in the configuration, FS-UAE writes into the image itself and
keeps no copy, but delete any old copy first: FS-UAE would otherwise load it and save it over your new image.
The image's SHA-1 then changes as you play, which is expected.

## Playing on an Atari ST

`hkm_remaster.st` is a 720 KB disk (80 tracks, 2 sides, 9 sectors): a double-sided drive is needed. It boots
from TOS by itself (no desktop, no files) and was tested with TOS 1.02, TOS 1.04 and EmuTOS.

- **A 520ST** (512 KB) plays the whole game.
- **A 1040ST** (1 MB) also draws the fighters faster (a cache of their shifted pictures), animates the stages,
  draws their drifting clouds and fliers, and scrolls the stages in 4-pixel steps in place of 16 when **F4** is
  pressed in a fight (off by default: the fight's pace comes first).
- **An STE** (520 or 1040) also shows the skies, the title and the endings in its 4,096 colours, and reads
  Atari Jaguar pads in its joypad ports: pad A is player 1 and pad B player 2, A or C the fire button, B the
  second button, Pause the pause.

Keys and joysticks: player 1 plays with a joystick in port 1 or the keyboard (the cursor keys, Caps Lock to fire,
Alternate too except in versus, Right Shift as the second button); player 2, in versus, with W A S D, Alternate
and Left Shift, or a joystick in port 0 (the mouse's port: set CONTROLS, PLAYER 2 USES, KEYS OR JOYSTICK, and
unplug the mouse, which reads as a stick held). P pauses (H then shows it undimmed), Esc returns to the title,
and F1, F2 and F3 switch the parallax, the impact shake and the shadows, as on the Amiga.

In [Hatari](https://www.hatari-emu.org/) (2.6 was used), from the repository's root:

```
hatari --machine st  --memsize 0    --tos YOUR_TOS.img --disk-a re/build/hkm_remaster.st     a 520ST
hatari --machine st  --memsize 1024 --tos YOUR_TOS.img --disk-a re/build/hkm_remaster.st     a 1040ST
hatari --machine ste --memsize 1024 --disk-a re/build/hkm_remaster.st                        a 1040STE
```

Leave out `--tos` to use the EmuTOS that comes with Hatari; an STE needs EmuTOS or an STE's own TOS (TOS 1.02
and 1.04 are an ST's). Add `--joy1 real` for a real joystick or pad in port 1; `--joy2 real` makes it an STE's
Jaguar pad A. Hatari's own keyboard joystick (its settings, F12) uses the cursor keys too: turn it off to play
with the game's keys alone.

## Licence

The code is under the MIT License; the new pictures, sounds and music samples are CC BY 4.0, but for Kwon's
stage, CC BY-SA 4.0 as the photograph it is made from. See [NOTICE.md](NOTICE.md), [LICENSE](LICENSE),
[LICENSE-ART](LICENSE-ART) and [LICENSE-ART-BY-SA](LICENSE-ART-BY-SA).
*Human Killing Machine*, its characters and its names belong to their owners; this project is not affiliated
with them.

## The repository

| Path | What it holds |
|---|---|
| `re/build.py` | builds the images |
| `re/release/` | `prepare.py`, the extraction (`extract.py`, `originals.txt`), the source patch (`hkm.patch`, `hkmpatch.py`), the images' hashes (`images.txt`) |
| `re/src/` | the project's 68000 source (`hkm.s` itself is made by `prepare.py`); the Atari ST's changes to it are under `ifd ST` |
| `re/boot/` | the Amiga's bootblock and its logo converter |
| `re/atari/` | the Atari ST conversion: `build_st.py` (its disk), `src/` (its boot sector, kernel and loader: the screen, the keyboard, the floppy, the YM2149's music and sounds), `title_st.py` (its title in 16 colours), `orig/st_music.py` (the ST original's tunes, read from your disk 1's GAME.PRG) |
| `re/content/` | the game's texts, moves, frames, boxes and tunes as data, and the tools that turn them into source |
| `re/assets/` | the new pictures, the stages, the endings, the sounds and the tunes' samples |
| `re/rdis.py` | the disassembler `prepare.py` runs on your copy (with `re/src/labels.txt`: its names) |
