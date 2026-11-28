; merkeva_h.i - Merkeva's constants (spec.i, merkeva.i): his character, his state's fields (fs_state).
CHAR_MERKEVA_	equ	10			; slot_char's
MK_STAGE	equ	0			; per side (fs_state): the missile's motion (down, forward: 2 armed)
MK_TIME		equ	2			; its updates left
MK_COOL		equ	4			; updates before the next missile
MK_MSL		equ	6			; (byte) this move the missile
MK_HB		equ	7			; (byte) this move the headbutt
MK_LN		equ	8			; (byte) the missile launched in this move
MK_PREV		equ	9			; (byte) down / forward held the update before (bits 2, 0)
MK_STR		equ	10			; (byte) the press's strength (0 .. 2): strong takes him down
MK_BOOM		equ	11			; (byte) BOOM!'s updates left (0: none)
MK_Y		equ	12			; the missile's bottom row, 1/16 px
MK_DY		equ	14			; its rise a pass towards his face, 1/16 px
MK_BX		equ	16			; BOOM!'s place: x, y (px, the world's)
MK_BY		equ	18
FR_MISSILE	equ	11			; slots.i fr_kind: his missile (flown by his slot: mk_fly)
MK_SPEED	equ	3			; x units (8 px) it flies a pass (ai_fz.i ai_fzfly too)
MK_COOL_T	equ	56			; updates between two missiles (~3.4 s; user 2026-11-12: 40, ~2.4 s, the AIs
					; hit 3-4 times running, model/missile_probe.py; 80, ~4.8 s, too long: user)
MK_BOOM_T	equ	12			; updates BOOM! is shown
MK_FRAME_A	equ	23			; the missile's pictures: frame 23, and frame 19's top 14 rows
MK_FRAME_B	equ	19			; (BOOM! its rows 14-27)
