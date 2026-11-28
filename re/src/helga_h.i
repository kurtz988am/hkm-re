; helga_h.i - Helga's constants (spec.i, helga.i): her character, her state's fields (hg_state).
CHAR_HELGA_	equ	4			; slot_char's
HG_STAGE	equ	0			; per fighter (hg_state): the lasso's motion (2: armed)
HG_TIME		equ	2			; its updates left
HG_PHASE	equ	4			; the lasso: 0 none, 1 cast, 2 pulling, 3 coming back
HG_T		equ	6			; updates in the phase
HG_LEN		equ	8			; the chain out from her fist (px)
HG_COOL		equ	10			; updates before the next
HG_SLEN		equ	12
HG_REC		equ	0			; (fs_state, long) her move on the floor's record, chosen at its start (en_move runs
						; more than once a start): 0 not yet, -1 the engine's own (helga.i hg_move)
HG_STOMP	equ	2			; her air stomp's points more, the curb stomp's (user 2026-11-11)
