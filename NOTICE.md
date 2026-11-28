# Notices

Copyright (c) 2026 kurtz988am

## The code

The code in this repository (the build scripts, the 68000 source and its patch, the Atari ST conversion's
kernel and tools, the content tools and data) is licensed under the MIT License: you may use, copy, change and
share it, in any project, keeping the copyright line and the licence's text with it. See [LICENSE](LICENSE).

Two decoders are not the project's own: `re/src/inflate.i` and the inflate section of `re/src/endscr.i` are
68000 ports of zlib's `puff.c`, and `re/content/inflate.py` reimplements its decoder in Python. They are altered
versions of `puff.c`, Copyright (C) 2002-2013 Mark Adler, and stay under its licence, the zlib licence, whose
notice each of them carries in full. It is compatible with the MIT License.

The licence concerns this repository's own code only. It grants nothing in the original game, whose code,
pictures, music, characters and names belong to their own rights holders.

## The pictures, sounds and music samples

The new and redrawn pictures (`re/assets/frames_new/`, `re/assets/stage_*/`, `re/assets/endings/`,
`re/assets/kit/portraits/`, `re/assets/kit/title/`), the sounds (`re/assets/sound/`) and the tunes' own samples
(`re/assets/sound/music/`) are licensed under the Creative Commons Attribution 4.0 International licence, but
for Kwon's stage (below). See [LICENSE-ART](LICENSE-ART). Credit: "kurtz988am".

None of them is one of the original game's pictures or sounds. Where a picture keeps part of one of the
original's (the files named `*.patch.png`), the file holds only the pixels that differ from it, and
`re/release/prepare.py` or the build paints them onto the picture taken from your copy of the game: the changed
pixels of an original frame, a new picture that reuses parts of the original's frames (`re/content/frames.txt`
names the frames and places), the hand edits of the hit cues (`re/assets/frames_new/fx/cue_*.patch.png`, on cues
drawn in the original's lettering), and the title pictures (`re/assets/kit/title/title_amiga.patch.png`, `title_st.patch.png`), whose credits (the Tiertex
and GO! logos and the copyright line) the build draws from your copy of the original title
(`re/content/title_strip.py`).

The music samples named `remix_*` are synthesised by the scripts in `re/content/`. The fight tunes themselves
are written as tracker patterns in `re/content/`; the second one remixes the Atari ST original's in-fight tune,
whose notes the build reads from your copy of the ST game, and none of which this repository holds.

### Kwon's stage

Kwon's stage (`re/assets/stage_korea/`: both its pictures, the earlier one from the photograph itself, the wide
one a restyling of it, and what is drawn over them) is made from the photograph "참성단 소사나무.jpg" by
Ssnm1015, from Wikimedia Commons, licensed under CC BY-SA 4.0
(<https://commons.wikimedia.org/wiki/File:%EC%B0%B8%EC%84%B1%EB%8B%A8_%EC%86%8C%EC%82%AC%EB%82%98%EB%AC%B4.jpg>).
The stage is a derivative of it and carries the same licence, the Creative Commons Attribution-ShareAlike 4.0
International licence: see [LICENSE-ART-BY-SA](LICENSE-ART-BY-SA). Credit: "kurtz988am, from a photograph by
Ssnm1015". The game's own credits page names the photograph's source too.

## The original game

*Human Killing Machine* was made by Tiertex and published by U.S. Gold / GO! in 1988, for the Amiga and the
Atari ST among others. This repository contains none of its code, pictures, music or other data. Everything of
the game's that the build needs is taken, at build time, from a copy you supply: its Amiga disk and its two
Atari ST disks (see [README.md](README.md)). The names of the game and its characters, and
its trademarks, belong to their owners. This project is not affiliated with or endorsed by them.

Some pictures allude to other games, in parody (Kwon's ending, for one); their characters, names and
trademarks belong to their own owners, and the licences above grant nothing in them.

## Tools, not included

The build runs tools you install yourself, none of them part of this repository:

- vasm, by Volker Barthelmann (its own licence: <http://sun.hasenbraten.de/vasm/>)
- capstone (BSD-3-Clause)
- Pillow (MIT-CMU licence)
- NumPy (BSD-3-Clause)
- Python (PSF licence)

To play the Atari ST image you need an ST or an emulator such as Hatari (GPL). A TOS image is Atari's and not
part of this repository; Hatari comes with EmuTOS (GPL), which runs the game too.
