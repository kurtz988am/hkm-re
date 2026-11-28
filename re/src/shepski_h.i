; shepski_h.i - Shepski's constants (spec.i, shepski.i): his character, his state's fields (sh_state).
CHAR_SHEPSKI_	equ	2			; slot_char's
SH_STAGE	equ	0			; per fighter (sh_state): the motion's stage (3: armed)
SH_TIME		equ	2			; its updates left
SH_PHASE	equ	4			; the latch: 0 none, 1 on, 2 thrown off (off Brutus's back too)
SH_T		equ	6			; updates in it
SH_BITES	equ	8			; bites taken (riding: the stick at the last update)
SH_DHIT		equ	10			; his dash-bite landed (its short recovery)
SH_BCOOL	equ	12			; his bark's cooldown, updates (fight_res.i ai_bark reads it; till
					; 2026-11-15 a word of his frame 31's block)
SH_LEN		equ	14
SH_UNDER	equ	3			; SH_PHASE: under the legs, then (+1) its turn (shepski.i sh_under;
					; jumps.i side_mid holds the side through the run)
SH_RIDE		equ	5			; SH_PHASE: riding Brutus (shepski.i sh_ride; spec.i fs_hl: his fire
					; his own then, his bark's)
SH_JOFF		equ	6			; SH_PHASE: off his back by a jump (shepski.i sh_update .jo: SH_T his
					; back's height still added, px; above SH_RIDE: its dispatch, fs_hl)
SH_JAWS		equ	44			; (guard.i sh_lift: his latch picture's jaws, px up)
