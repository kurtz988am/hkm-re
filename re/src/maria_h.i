; maria_h.i - Maria's constants (spec.i, maria.i): her character, her state's fields (fs_state).
CHAR_MARIA_	equ	3			; slot_char's
MR_STAGE	equ	0			; per side (fs_state): the kiss's motion's stage (3: armed)
MR_TIME		equ	2			; its updates left
MR_KISS		equ	4			; her back + fire move is the kiss (else the backfist)
MR_COOL		equ	6			; updates before the next kiss
MR_BKEY		equ	8			; (long; free: spec.i fs_bkey now)
MR_PREV		equ	12			; (byte) down held the update before (mr_update)
FS_SLEN		equ	20			; (spec.i fs_state: a side's, the common layout's; 18: Hans's HN_TN;
						; 20: Merkeva's MK_BY)
