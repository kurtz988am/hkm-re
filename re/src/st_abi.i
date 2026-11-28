; st_abi.i - the Atari ST conversion (ST builds: build.py --define ST; re/atari): the platform's entry points.
; While the game's code is brought over, the ST's own code is not in the image: atari/src/boot2.s keeps it above
; the game's 512 KB (a 1 MB machine for now) and starts with these jumps, 4 bytes each. (Its place later: the
; image's samples' block, which the ST has no use for.)
ST_BASE		equ	$c600			; the kernel (atari/src/boot2.s): in the Amiga's samples' block, after the
						; ST's screen (samples.i; user 2026-11-18, the 520's memory; $90000 before,
						; a 1 MB machine's), read into its room by the loader (atari/src/loader.s)
ST_KROOM	equ	$3d60			; its room (15,712 bytes: atari/build_st.py checks it; 2026-11-19: +352, the
						; sounds' code after it 14 bytes short of SND_END)
ST_SCR		equ	$4900			; the ST's screen (boot2.s scr_plain), 32,000 bytes, the samples' block's
						; start on a 256-byte boundary
ST_FRAME	equ	ST_BASE+4		; each frame, from the game's interrupt (all registers kept)
ST_KEYS		equ	ST_BASE+8		; a0 = the game's key table (a byte an Amiga key code: $FF down)
ST_INPUT	equ	ST_BASE+12		; d0 = port (0, 1): d0 = its joystick as the game keeps one (bit 0
						; right, 1 left, 2 down, 3 up, 4 fire)
ST_VBL		equ	ST_BASE+20		; a0 = the game's frame handler (ends with rte): entered each frame
ST_LINE		equ	ST_BASE+24		; d0 = the display line the frame is at, 0-312 (the Amiga's beam's place:
						; an MFP timer's count since the frame's interrupt)
ST_WAIT		equ	ST_BASE+28		; waits d0 + 1 display lines (64 us each); all registers kept
ST_JOY0		equ	ST_BASE+$40		; the joysticks as the keyboard's processor reports them (port 0, the
ST_JOY1		equ	ST_BASE+$41		; mouse's; port 1): bit 0 up, 1 down, 2 left, 3 right, 7 the button
ST_READ		equ	ST_BASE+16		; the disk: a2 = where to, d7 = bytes, d6 = the disk's byte offset (a
						; sector's start); as trackload.i's loop leaves them: a2 and d6 past
						; the sectors read, d7 less them
ST_SHOW		equ	ST_BASE+32		; a0 = a raster list (what a copper list was: atari/src/boot2.s says its
						; format), or 0 for none: shown from the next frame on
ST_DIM		equ	ST_BASE+36		; a1 = a raster list, a0 = where its copy goes, d5 = a brightness (0 to
						; BIO_FADE_STEPS): the copy with every colour dimmed; all registers kept
RL_END		equ	0			; a raster list's entries ("dc.w lines, kind", then its data):
RL_C15		equ	2			; colour 15 (dc.w): for the row lines + 1, a text line's
RL_PAL		equ	4			; the palette (16 words) from the row lines + 1 on
RL_OPEN		equ	6			; the lower border opened (lines: 199)
RL_C15O		equ	8			; colour 15, then the lower border
RL_C0		equ	10			; colour 0 (dc.w) from the row lines on
RL_C1		equ	12			; colour 1 (dc.w) from the row lines + 1 on, written at the row lines' end
ST_SWAP		equ	ST_BASE+40		; the game's front screen ($408: four bitplanes) copied to the ST's
ST_BLITB	equ	ST_BASE+44		; hkm.s blit_bob's blit by the processor (jumped to from there)
ST_BLITC	equ	ST_BASE+48		; hkm.s blit_copy's
ST_PAGE		equ	ST_BASE+52		; a page and its text plane copied to the ST's screen: a0 = its four
						; planes, a1 = the text plane, a2 = a byte a row (the text's colour on
						; it, 0: none), d0 = the first row, d1 = rows
ST_TSCR		equ	$34000			; the title's and the menu's screen, 236 rows (37,760 bytes; 16 more kept
						; black, the lower border's last: 40,320 to $3DD80): in the
						; fighters' area, the Amiga's samples' file's (title_res.i MU_BUF: none on
						; the ST), free outside fights (the title rebuilds it each time it shows:
						; the bio pages' parts load over it, st_title.i ti_screen); not through the
						; START view, whose loads fill the fighters' areas: that view on the ST's
						; own screen (ST_SCR), its title's 200 first rows (st_title.i ti_start)
ST_BLIT		equ	ST_BASE+56		; the blit the registers at ST_CHIPS ask for, by the processor
ST_CHIPS	equ	ST_BASE+$100		; the Amiga's chips' registers' stand-in (atari/src/st_blit.i): the
						; base of the routines that program the blitter
ST_STATIC	equ	ST_BASE+$42		; a byte: ne while something that stays on the screen is drawn
; A fight's updates (atari/src/st_dirty.i): only what changed put back from the stage and shown.
ST_BEGIN	equ	ST_BASE+$44		; an update's drawing begins on the back screen
ST_BAND		equ	ST_BASE+$48		; rows put back from the stage: d0 = the first row, d1 = rows, a0 = the
						; source of its column 0 (plane 0), d2 = its bytes a row, d3 = a plane's
ST_MARK		equ	ST_BASE+$4c		; drawn by the game's own loops: d0 = first column (16 px each), d1 =
						; first row, d2 = columns, d3 = rows
ST_INVAL	equ	ST_BASE+$50		; the screens hold something else from now on
ST_BOB		equ	ST_BASE+$54		; a picture through its mask (atari/src/st_bob.i): as ST_BLITB, with
						; d0 = its bytes a row, d1 = from a plane to the next
ST_KEEP		equ	ST_BASE+$58		; a thing that stays: d0 = slot, d1 = first column, d2 = columns, d3 =
						; first row, d4 = rows: eq: still whole in the back screen (not to
						; draw); ne: to draw, ST_STATIC on (the caller turns it off)
ST_STALE	equ	ST_BASE+$5c		; d0 = slot: its picture has changed
ST_SHADE	equ	ST_BASE+$60		; a fighter's shadow (atari/src/st_bob.i: wide.i shd_one's four blits in
						; one pass): a0 = his mask's first row read, a2 = the checkerboard's row,
						; a4 = the screen, d6 = words, d3 = rows, d5 = the shift, d7 = the last
						; word's mask, d0 = bytes back to the mask's next row, d1 = the
						; checkerboard's bytes a row
ST_WHOLE	equ	ST_BASE+$64		; the fight's screens about to be read by others (its end, a fade):
						; each made whole from the stage, then nothing known of them
ST_SKY		equ	ST_BASE+$68		; a0 = the game's own raster list (a fight's sky: its first long 2: the
						; game's screen, colour 1 only the list's), d0 = the rows the sky has
						; (colours 0 and 1 exchanged on them in what the screen is given); or
						; a0 = 0: shown, and put on again by each ST_SWAP
; A machine of 1 MB or more (a 1040STFM: user 2026-11-18, "any features that are capped by the availability of extra
; memory will be available on the 1040STFM"; "please plan 1040-specific scrolling smoothening ... 520 owners will
; have to keep it the way it is now"): the camera by 4 pixels (src/wide.i).
ST_BIG		equ	ST_BASE+$43		; a byte: ne on such a machine
ST_PHASES	equ	ST_BASE+$6c		; a0 = the stage's planes: its three copies 4, 8 and 12 pixels on, at
ST_FINE		equ	$c0000			; ... ST_FINE (48,000 bytes each)
ST_SKYPLANE	equ	ST_BASE+$70		; a0 = the stage's planes, d0 = the rows its sky has: plane 0 of them
ST_ALT		equ	$e4000			; with colours 0 and 1 exchanged, at ST_ALT (60 bytes a row); with 1 MB
ST_ALT_STRIDE	equ	120*60			; the three copies' too, ST_ALT_STRIDE apart. ST_BAND then takes a1 = a
						; band's place in it (or 0), d4 = how many of its rows have it
; A 1040's stage animations, clouds and fliers (user 2026-11-19, the speed plan's step 3, "Deflate some files",
; "Clouds and fliers"): code in its extra memory (atari/src/st_xram.s, copied there by the kernel at its start: only
; on such a machine, ST_BIG), its entries at ST_XRAM. The animation's file at ST_ANIM (src/stage_anim.i: ANIM_ROOM).
ST_XRAM		equ	$80000
ST_XPATCH	equ	ST_XRAM+4		; the stage's pixels changed (in a fight's update, before its swap): a0 = their
						; first word in the stage's plane 0 (wide.i WIDE_PIX), d0 = words a row,
						; d1 = rows; all registers kept
ST_XSKY		equ	ST_XRAM+8		; the clouds and fliers moved and drawn into the stage (after the patches of
						; the update: stage_anim.i sa_tick); all registers kept
ST_XSTAGE	equ	ST_XRAM+12		; a stage loaded (stage_anim.i sa_load, before the patches are made whole):
						; its sky's clouds and fliers taken from its block (SKY_AT); all registers kept
ST_XRIDER	equ	ST_XRAM+16		; its animation's file in (a0; patches made whole): its rider taken from it
ST_XRIDE	equ	ST_XRAM+20		; the rider's place each update: d0 = x in the stage ($8000: not shown), a0 =
						; its frame in the file; all registers kept
ST_ANIM		equ	$ec000			; (ANIM_ROOM bytes: above ST_ALT's four 7,200-byte planes; the YM log of a test
						; build, st_ym.i YM_LOG, at $F0000: run as a 520, ST_SMALL)
ST_FILES	equ	$f8000			; a 1040's files kept (cache.i: its block, set by preload.i pl_boot; user
ST_FILES_LEN	equ	$8000			; 2026-11-27, a continue's loads): the 32 KB above st_xram.s XS_PICS_AT's
						; (TOS's screen at the boot: none of the game's; nothing else writes there
						; in the attract, story fights and their pages, a continue, the end screens,
						; the scores, a gauntlet fight: atari/emu/st_f8_watch.py, Hatari, EmuTOS,
						; TOS 1.02, 1.04, 2026-11-27)
ST_DMA		equ	ST_BASE+$74		; the sound (atari/src/st_ym.i): d0 = a DMACON word as Paula takes it (bit
						; 15 on, else off; bits 0-3 the channels): on, each channel starts its
						; sample from its place and length at ST_CHIPS + $A0 + 16 * channel (the
						; game's Paula writes go there); all registers kept
ST_SONG		equ	ST_BASE+$78		; a0 = the replayer's sample pointers (15 longs), a1 = where the song's
						; header's address is, a2 = the song's table (content/ym_arrange.py: 15
						; slots' instruments, each channel's voice; 0: no tune)
ST_PAUSE	equ	ST_BASE+$7c		; the sound held silent, or let go (each call the other)
ST_SFX		equ	ST_BASE+$80		; a sound: d0 = its volume (0-64), d1 = its channel (its voice first), d2 =
						; its instrument (content/ym_arrange.py SFX, build/ym_songs.i ym_s_sfx)
ST_DIM1		equ	ST_BASE+$88		; d0 = a colour as the ST has it (an STE's fourth bits too), d5 = a
						; brightness (0 to BIO_FADE_STEPS): d0 at it (an ST's 3 bits as content.i
						; bio_dim's; the title's palettes, the end screens' pictures')
ST_SETTLE	equ	ST_BASE+$8c		; the game about to wait for a frame (fixes.i wait_vbl): what it drew whole,
						; the rolling copy of its front screen done now (outside a fight)
ST_STE		equ	ST_BASE+$84		; a byte: ne on an STE (user 2026-11-19: its joypads, as port 1's and port
						; 0's joysticks, B the second button in bit 6 of ST_JOY1, ST_JOY0; its
						; colours' fourth bit: the skies' own steps, sky.i)
