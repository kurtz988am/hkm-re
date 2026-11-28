# Tools

## vasm (68000 assembler)

The build uses `tools/bin/vasmm68k_mot`: vasm 1.9d, Motorola syntax module, built from source. It assembles
both platforms' code: the Amiga's and the Atari ST's (whose kernel, boot sector and loader are 68000 code too).

The official site (http://sun.hasenbraten.de/vasm/) was unreachable when this was set up (2026-10-23),
so the source came from two independent GitHub mirrors, compared file by file (identical apart from
the mirror's own README/LICENSE/CMakeLists):

- StarWolf3000/vasm-mirror, commit 9bd49dbc3ccc5e7017738034084ca2f45bc0ad34 ("Update to version 1.9d")
- Leffmann/vasm, commit 685a87e5ed ("1.9d")

To rebuild:

```
mkdir -p tools/src tools/bin && cd tools/src
curl -fsSL -o vasm.tar.gz https://codeload.github.com/Leffmann/vasm/tar.gz/685a87e5ed
mkdir vasm && tar xzf vasm.tar.gz -C vasm --strip-components 1 && cd vasm
make CPU=m68k SYNTAX=mot
cp vasmm68k_mot ../../bin/
```

## Python

The scripts in `re/` use Python 3. The disassembler (`rdis.py`) needs `capstone` 5.0.7 exactly (the
release's patch to `src/hkm.s`, `re/release/hkmpatch.py`, is checked against the base it disassembles: another
version may word an instruction differently); the picture scripts need `Pillow`, the music scripts `numpy`. A
virtual environment works: `python3 -m venv .venv && .venv/bin/pip install capstone==5.0.7 pillow numpy`.

## Testing

The Amiga images were tested in FS-UAE 3.2 as an Amiga 500 (Kickstart 1.2, 512 KB of chip RAM), with and without
extra memory. The Atari ST image was tested in Hatari 2.6 as a 520ST, a 1040ST and a 1040STE, with
TOS 1.02, TOS 1.04 and EmuTOS.
