; samples.i - the music samples, packed (QOL builds): only what the songs play, same bytes.
; Included by hkm.s in place of the original sample block ($48F0-$17234); nothing else moves.
; Inventory (NOTES, Music): korgstring, nice and analogstring are never played; strings6 and
; strings3 are looped, and a looped sample plays from its loop start (repeat start, bytes from
; the pointer) for its loop length only, so the parts before and after the loop are never heard;
; the drum tail after bassdrum1 was only reached by the bassdrum3 length fixed in variant B.
; Each looped sample keeps 4 bytes before its loop: music_start clears the first long at every
; sample pointer (repeat start 4 in the song headers, hkm.s packed_loops). The pointers of the
; samples never played lead to such a pad too, so that clear never lands in the freed block.
; Samples 10 and 11-15 stay together: sample 10 of songs 2 and 3 is one sound spanning electom ..
; bassdrum1 (13,600 bytes).
STRINGS6_LOOP	equ	3317			; loop length (words), from the song headers
STRINGS3_LOOP	equ	3065

samples:
	ifnd	ST				; (the ST: none; their labels below, samples.i's AV part)
s_funbass:	incbin	"../orig_game_0800.bin",$48f0-$800,6500
s_strings6:	incbin	"../orig_game_0800.bin",$6254+1972-4-$800,4+STRINGS6_LOOP*2
	endc
	ifnd	AV
s_hallbrass:	incbin	"../orig_game_0800.bin",$8900-$800,9400
s_strings3:	incbin	"../orig_game_0800.bin",$bd58+1992-4-$800,4+STRINGS3_LOOP*2
s_steinway:	incbin	"../orig_game_0800.bin",$de8c-$800,6900
s_drums:	incbin	"../orig_game_0800.bin",$135a8-$800,13600	; electom (3000) ..
s_smash1	equ	s_drums+3000
	else
; The remaster (user 2026-11-05): the title plays song 1's fights' version too (song1.i), so strings3 is
; never played; of hallbrass (song 1), steinway (song 2) and electom (the start of songs 2 and 3's sample 10,
; the drums' span) only what the songs play is kept (music_lab.py's replayer, the fights' version: 1,161,
; 4,481 and 559 bytes at most; a margin; their headers' lengths: hkm.s packed_loops, the songs' sample 10).
; The place freed (SND_POOL_LEN) is the sounds' (sfx.i): the swing, then each fight's own (snd_pool).
; Then the swing, each fight's sounds' loader and their pool, steinway last: the heavier pairings' sounds
; run on into its place, for the fight (sfxload.i). The samples' block ends where it did (nothing past it
; moves).
HB_LEN		equ	1200			; (SW_LEN: build.py, its reload's too)
EL_LEN		equ	600
	ifd	ST
; The Atari ST (user 2026-11-18, "on with your plan": the 520's memory): no sample of the Amiga's in memory (the
; YM2149 plays the tunes from the replayer's notes and each sound by its number: atari/src/st_ym.i, sfx.i); the
; samples' labels kept as the Amiga's, at the same distances, but numbers outside the ST's memory (SMP_FAKE):
; the YM's instruments are told apart by the place a note starts at (the song's pointers, its header's
; lengths), nothing is read or written there (the loads into them skipped on the ST: title_res.i, pfload.i,
; sfxload.i; music_start's pad's clear, hkm.s). The block itself the ST's: its screen (ST_SCR, 32,000 bytes on a
; 256-byte boundary: atari/src/boot2.s scr_plain), its kernel's room (ST_BASE: the loader reads the kernel into
; it after the image, atari/src/loader.s), the sounds' code (sfxload.i); its end the Amiga's (nothing past it
; moves). build/st_samples.i: song 1's own samples' length, the swing's (build.py: their files not included).
	include	"../build/st_samples.i"
SMP_FAKE	equ	$f00000
s_funbass	equ	SMP_FAKE
s_strings6	equ	s_funbass+6500
s_drums		equ	s_strings6+4+STRINGS6_LOOP*2
s_hihat2	equ	s_drums+EL_LEN
s_hallbrass	equ	s_hihat2+2000
s_new		equ	s_hallbrass+HB_LEN
	include	"../build/song1_samples.i"
mu_end		equ	s_new+ST_S1_LEN
SND_END		equ	samples+(mu_end-SMP_FAKE)+4+STRINGS3_LOOP*2+9400-HB_LEN+6900+3000-EL_LEN+3500
s_swing		equ	mu_end
SX_SWING_LEN	equ	ST_SWING_LEN
snd_pool	equ	s_swing+SX_SWING_LEN+ST_LOADER_LEN	; (sfxload.i's place on the Amiga: its length)
SND_POOL_LEN	equ	SND_END-samples+SMP_FAKE-SW_LEN-SND_SLACK-snd_pool
s_steinway	equ	snd_pool+SND_POOL_LEN
	dcb.b	ST_SCR-*,0
st_screen:	dcb.b	32000,0			; the ST's screen (zeros in the image)
	dcb.b	ST_BASE-*,0
st_kernel:	dcb.b	ST_KROOM,0			; the kernel's room (zeros in the image)
st_loader:
	include	"sfxload.i"
ST_LOADER_LEN	equ	*-st_loader
	even
	ifgt	*-SND_END
	fail	"the ST's screen, its kernel's room and the sounds' code: past the samples' block"
	endc
	dcb.b	SND_END-*,0
	else
s_drums:	incbin	"../orig_game_0800.bin",$135a8-$800,EL_LEN	; electom's start ..
s_hihat2:	incbin	"../orig_game_0800.bin",$135a8+6500-$800,2000	; .. hihat2 (smash1, no song's:
						; Franz's sounds' file, his bottles')
; (hallbrass here since 2026-11-17, with song 1's own samples after it: what only song 1 plays, one place,
; a file loaded at the boot, pfload.i ms_boot; the fights' second song plays them too since 2026-11-19)
s_hallbrass:	incbin	"../orig_game_0800.bin",$8900-$800,HB_LEN
s_new:		incbin	"../build/song1_samples.bin"	; (user 2026-11-13: song 1 the variation,
	include	"../build/song1_samples.i"		; content/fight_variation.py: its new samples in
						; popsnare2's and bassdrum1's place, 5,100 bytes; song
						; 2's drums the new snare and kick too)
mu_end:						; (build.py: from samples, a file loaded on the loading
						; screen, title_res.i ti_boot: MU_BUF; the image has zeros)
SND_END		equ	*+4+STRINGS3_LOOP*2+9400-HB_LEN+6900+3000-EL_LEN+3500	; (the block's end, as before)
s_swing:	incbin	"../assets/sound/sx_swing.raw"		; (sfx.i)
SX_SWING_LEN	equ	*-s_swing
	include	"sfxload.i"
	even					; (dz.i: past the box tables since 2026-11-14, with its
						; table, 6 bytes a file shorter: hkm.s; its place the pool's)
snd_pool:
SND_POOL_LEN	equ	SND_END-SW_LEN-SND_SLACK-snd_pool
	ifnd	DEMO_FILE
	dcb.b	SND_POOL_LEN,0
	else					; (build.py: the demo fights' file, at the pool, silent then)
	include	"demo.i"
demo_end:
	ifgt	demo_end+DM_ROOM-snd_pool-SND_POOL_LEN
	fail	"the demo fights do not fit the sounds' pool"
	endc
	dcb.b	SND_POOL_LEN-(demo_end-snd_pool),0
	endc
s_steinway:	incbin	"../orig_game_0800.bin",$de8c-$800,SW_LEN
	dcb.b	SND_SLACK,0			; (a packed file unpacks in place: up to 29 bytes past
	endc					; (ifd ST: the Amiga's samples)
	endc					; its end; steinway's reload's here, not in menu.i)
	ifnd	AV
s_hihat2	equ	s_smash1+3500
	endc
	ifnd	AV
s_popsnare2	equ	s_hihat2+2000
s_bassdrum1	equ	s_hihat2+6000			; .. bassdrum1 (1100)
	endc
samples_free:					; free: up to the pointer list (~26 KB)
	ifd	CONTENT
	ifnd	AV
	include	"menu.i"			; START GAME / OPTIONS menu (code: the gap is full)
	include	"bios.i"			; bio pages, with their animations (generated)
	include	"scores.i"			; the scores page, the pages' geometry, the modes
	ifd	SLOTS
	include	"slots.i"			; any fighter in either slot
	include	"select.i"			; the character-select screen
	include	"flags.i"			; flags (generated from content/flags.txt)
	include	"damage.i"			; the enhanced's damage (and moves.i, generated)
	include	"ai.i"				; the new AI (DIFFICULTY BALANCED)
	include	"versus.i"			; two players: player 2's input, versus mode
	include	"talk.i"			; quotes, endings, the pre-fight text (6f)
	endc
	else					; the remaster: the resident code and data (of the
OVL_PART	set	0			; overlay's modules, their resident parts), then the
	include	"menu.i"			; overlay's area (ovl.i): the menus' half in the
	include	"scores.i"			; image, the fight's on the disk (build.py)
	include	"slots.i"
	include	"select.i"
	include	"ai_res_code.i"			; (the AI's per-frame hook)
	include	"ai_res_vars.i"
	include	"versus.i"
	include	"talk.i"
	include	"frames.i"			; the remaster's frame machinery (step 7)
	include	"jumps.i"			; the remaster's own jumps (step 7)
	include	"ovl.i"
	include	"memory.i"			; one region for both fighters (M1)
OVL_PART	set	1
	even
SPEC_B		equ	OVL_END-SPEC_SIZE	; the fighters' slots (spec.i; SPEC_SIZE: build.py)
SPEC_A		equ	SPEC_B-SPEC_SIZE
OVL_AREA:					; the overlay's area: from here to OVL_END ($17234)
	ifnd	OVL_FIGHT
	include	"ovl_text.i"			; the menus' half: their code and texts
ovl_t_end:
	include	"../build/ovl_f_syms.i"		; (the other half's symbols: build.py)
	else
	include	"ovl_fight.i"			; the fight's half
ovl_f_end:
	ifgt	*-SPEC_A
	fail	"the fight's half reaches the fighters' slots (spec.i)"
	endc
	include	"../build/ovl_t_syms.i"
	endc
	endc
	endc
	ifgt	*-$17234
	fail	"code in the freed samples' block does not fit below $17234"
	endc
	dcb.b	$17234-*,0
sample_ptr_list:
	dc.l	s_funbass			; 1
	dc.l	s_strings6			; 2
	dc.l	s_hallbrass			; 3
	ifnd	AV
	dc.l	s_strings6			; 4 korgstring: never played (the pad)
	else
	dc.l	s_lead				; 4 the fights' lead in song 1 (song1.i)
	endc
	ifnd	AV
	dc.l	s_strings3			; 5
	dc.l	s_strings3			; 6 pingbells: never played (as before: sample 5's)
	else
	dc.l	s_chug				; 5 song 1's chug (strings3: no longer played)
	dc.l	s_open				; 6 its open chord (pingbells: never played)
	endc
sample_ptr_7:
	dc.l	s_steinway			; 7 (sfxload.i: a pad while a fight's sounds hold its place)
	ifnd	AV
	dc.l	s_strings6			; 8 nice: never played (the pad)
	dc.l	s_strings6			; 9 analogstring: never played (the pad)
	else
	dc.l	s_chord				; 8 its held chord (nice: never played)
	dc.l	s_metal				; 9 its shaker, in the metal clank's place (user 2026-11-13;
						; analogstring: never played)
	endc
	dc.l	s_drums				; 10 (songs 2 and 3: the whole span)
	dc.l	s_drums				; 11 electom (never played)
	ifnd	AV
	dc.l	s_smash1			; 12
	else
	dc.l	s_glead				; 12 the rock tune's lead (content/fight_rock.py; smash1: no song
						; plays it; Franz's sounds)
	endc
	dc.l	s_hihat2			; 13
	ifnd	AV
	dc.l	s_popsnare2			; 14
	dc.l	s_bassdrum1			; 15
	else
	dc.l	s_snare				; 14 the new snare (song 1, song 2)
	dc.l	s_kick				; 15 the new kick (song 1, song 2)
	endc
