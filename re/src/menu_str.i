; menu_str.i - the remaster's menu strings (menu.i's; the other editions keep theirs there), out of the samples'
; block (2026-11-26): both overlay halves the larger by their bytes. Included by hkm.s in the three pockets of
; Tiertex's code the remaster never runs (free_2eba, free_18fc, free_1c00: 76, 128 and 168 bytes; resident,
; there in fights too), each part by MSTR. The Amiga moves parts 1 and 2 only: its overlay's area is at its
; most with them (build.py snd_check: the heavier pairings' sounds staged in the back screen past the staged
; overlay, sfxload.i SND_STAGE), parts 3 and 4 in menu.i; the ST, which stages no sound, all four. The menus
; reach them by the tables' dc.l only (menu.i, demo_res.i, cont.i); txt_mark_l and txt_mark_r stay in menu.i
; (menu_draw's pc-relative leas).
	ifeq	MSTR-1					; free_2eba (75 bytes)
txt_start:	dc.b	'START STORY MODE',0
txt_gauntlet:	dc.b	'START GAUNTLET',0
txt_versus:	dc.b	'START VERSUS MODE',0
txt_options:	dc.b	'OPTIONS',0
txt_knockdowns:	dc.b	'KNOCKDOWNS',0
txt_timing:	dc.b	'SPEED',0
	endc
	ifeq	MSTR-2					; free_18fc (41)
txt_options_hint: dc.b	'LEFT/RIGHT: CHANGE   ESC: BACK',0
txt_back:	dc.b	'BACK',0
txt_game:	dc.b	'GAME',0
	endc
	ifeq	MSTR-3					; free_18fc on the ST (87)
txt_recharge:	dc.b	'LIFEBAR RECHARGE',0
txt_carry:	dc.b	'CARRY OVER - 1 PL',0	; (user 2026-11-18: " - 1PL only" or " - 1 PL" if it does not fit: a
						; value has 17 columns, 21 to 37, its < at 39; versus plays it as best of
						; three, versus.i)
txt_best3:	dc.b	'BEST OF THREE',0
txt_best5:	dc.b	'BEST OF FIVE',0
txt_off:	dc.b	'OFF',0
txt_tiertex_1p:	dc.b	'TIERTEX - 1 PL',0	; (user 2026-11-18: its 18 characters put the cursor's < past the row's
						; end, onto the next row's left)
txt_fixed:	dc.b	'FIXED',0
	endc
	ifeq	MSTR-4					; free_1c00 on the ST (168)
txt_original:	dc.b	'ORIGINAL',0
txt_turbo:	dc.b	'SMOOTHER',0		; (user 2026-11-19: "Turbo" no more: the same speed, more updates a
						; second)
txt_controls:	dc.b	'CONTROLS',0
txt_player1:	dc.b	'PLAYER 1',0
txt_player2:	dc.b	'PLAYER 2',0
txt_p2uses:	dc.b	'PLAYER 2 USES',0
txt_keys:	dc.b	'KEYS',0
txt_keysjoy:	dc.b	'KEYS OR JOYSTICK',0
txt_gt_order:	dc.b	'GAUNTLET ORDER',0
txt_random:	dc.b	'RANDOM',0
txt_gameplay:	dc.b	'GAMEPLAY',0
txt_tiertex:	dc.b	'TIERTEX',0
txt_enhanced:	dc.b	'ENHANCED',0
txt_difficulty:	dc.b	'DIFFICULTY',0
txt_balanced:	dc.b	'BALANCED',0
txt_1button:	dc.b	'1 BUTTON',0
txt_2buttons:	dc.b	'2 BUTTONS',0
	endc
