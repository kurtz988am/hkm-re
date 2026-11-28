; demo_res.i - the attract's demo fights (the remaster; user 2026-11-11), their resident part: the flag the hooks
; test, the option, the file's entry and its entry points (demo.i: assembled at samples.i snd_pool, its own file,
; build.py DEMO_TRACK), and the menus' value lists (out of the samples' block: the overlay's area the larger).
; Hooks (each a demo_on test): qol.i fire_input (slot 1's AI), fire_vbl (its button), fight_keys (each pass: the
; prompt, the end); sfx.i sx_play, engine.i tk_fall (silent: the attract's tune goes on); mg_ai.i mg_ai_fetch
; (slot 1's Miguel fetches his cape too). content.i page_done, demo_try: after a bio page; preload.i pl_boot,
; demo_init: the option's place in the menu.
DM_RUN		equ	snd_pool		; (demo.i's branches)
DM_P1		equ	snd_pool+4
DM_PASS		equ	snd_pool+8
DM_VBL		equ	snd_pool+12
DM_LOAD		equ	snd_pool+16
DM_OUT		equ	snd_pool+20
DM_ABORT	equ	snd_pool+24
DEMO_AVAIL	equ	400*1024		; the extra RAM's block: the option offered from this size (the
						; attract's files, 120 KB, and one demo's largest, ~260 KB), ...
DEMO_FULL	equ	1320*1024		; ... on by default from this (every file the attract and the
						; demos load, ~1,285 KB with Beirut's stage since every pairing,
						; 2026-11-26: no drive in the attract)

	ifgt	ai_best+3*6-ai_state-800
	fail	"the AI's state does not fit demo.i's dm_ai1 (DM_AI_MAX)"
	endc
dm_file:	dc.l	snd_pool,DM_LEN		; the demo's file (content.i demo_try): dest, length, track
		dc.w	DM_TRACK
opt_demo:	dc.w	0			; DEMO FIGHTS: 0 off, 1 on (menu.i; demo_init)
demo_on:	dc.b	0			; ne: a demo fight on (demo.i)
	even

vals_knockdowns: dc.l	txt_carry,txt_best3,txt_best5,0	; (menu.i's)
vals_recharge:	dc.l	txt_tiertex_1p,txt_balanced,txt_off,0
vals_timing:	dc.l	txt_original,txt_turbo,0
vals_buttons:	dc.l	txt_1button,txt_2buttons,0
vals_p2port:	dc.l	txt_keys,txt_keysjoy,0
vals_gt_order:	dc.l	txt_random,txt_fixed,0
vals_gameplay:	dc.l	txt_tiertex,txt_enhanced,0
vals_difficulty: dc.l	txt_balanced,txt_tiertex,0
vals_demo:	dc.l	txt_off,txt_on,0
txt_demo:	dc.b	'DEMO FIGHTS',0
txt_on:		dc.b	'ON',0
	even
	ifd	ST				; (the ST: the continues' data here, cont.i; the Amiga's in Tiertex's
CONT_PART	set	1				; free pockets, hkm.s)
	include	"cont.i"
	even
	endc
