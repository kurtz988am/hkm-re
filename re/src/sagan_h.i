; sagan_h.i - Sagan's constants (spec.i, sagan.i): his character, his state's fields (fs_state).
CHAR_SAGAN_	equ	9			; slot_char's
SG_STAGE	equ	0			; per side (fs_state): the double tap's stage (3: the run armed)
SG_TIME		equ	2			; its updates left
SG_RUN		equ	4			; the run: its updates so far (0: none)
SG_FIN		equ	6			; ne: this move a finisher of the run (sagan.i sg_move)
SG_DHIT		equ	8			; his slide landed (its short recovery)
SG_SLW		equ	10			; the run's slide window: down alone stopped it, crouched
SG_AIK		equ	12			; the AI: the run's forward steps before its finisher (0: none)
SG_AI_KMAX	equ	6			; (at most, less one)
SG_RUN_MAX	equ	12			; the run's updates at most
SG_RUN_MIN	equ	2			; at least (both strides seen)
