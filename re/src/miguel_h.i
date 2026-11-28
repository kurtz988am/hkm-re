; miguel_h.i - Miguel's constants (spec.i, miguel.i): his character, his state's fields (fs_state).
CHAR_MIGUEL_	equ	5			; slot_char's
MG_BRUTUS	equ	6			; (Brutus's: brutus_h.i CHAR_BRUTUS_, not in his slot's symbols)
MG_ROUND	equ	0			; per side (fs_state): ($434) as last seen (long): a new round
MG_CAPE		equ	4			; (byte) the cape: MG_HELD .. MG_LURE
MG_SWAP		equ	5			; (byte) frames 18 and 20 swapped in his table (the dodge as 18)
MG_STAGE	equ	6			; the throw's motion (down, forward: 2 armed), as Merkeva's
MG_TIME		equ	8			; its updates left
MG_PREV		equ	10			; (byte) down / forward held the update before (bits 2, 0)
MG_LN		equ	11			; (byte) the cape away in this move
MG_THR		equ	12			; (byte) this move the throw
MG_TURN		equ	13			; (byte) the blinded one turned away (drawn so: mg_draw)
MG_TT		equ	14			; (byte) updates till he turns again (at random)
MG_VLT		equ	15			; (byte) vaulting off the other (this jump: once; mg_res.i mg_vpass)
MG_CX		equ	16			; the cape on the floor: its middle (px, the world's)
MG_KF		equ	$80			; fs_kissed: blinded by his cape (spec.i fs_daze: his stance)
MG_KF_LOW	equ	$c0			; ... crouched (his crouch)
MG_KF_RUN	equ	$a0			; Brutus lured: after the cape (his charge's picture: his block's, 18)
MG_VTOUCH	equ	44			; px between middles: his vault (miguel.i mg_vault, mg_ai.i)
MG_LP		equ	18			; (byte) the lure: 0 none, 1 Brutus running to it, 2 goring it
MG_LT		equ	19			; (byte) its updates left
FR_CAPE		equ	12			; slots.i fr_kind: his cape flying (his slot flies it: mg_fly)
MG_HELD		equ	0			; in his hand (drawn there: miguel.i mg_capes)
MG_FLY		equ	1			; thrown (the thrown object)
MG_FLOOR	equ	2			; on the floor (picked up by walking over it)
MG_HEAD		equ	3			; over the blinded one's head
MG_LURE		equ	4			; on the floor, Brutus after it
MG_GHOST	equ	5			; still flying, Merkeva's missile on its way to it (the thrown
						; object his: mk_res.i mk_smash, mg_ghost): MG_CX its x (units),
						; MG_TIME its bottom, MG_LT its way (1 right, 2 left)
MG_SPEED	equ	2			; x units (8 px) it flies a pass
MG_DODGE	equ	20			; his dodge (a veronica, the cape held); 18 his sword parry
MG_F_PROPS	equ	31			; the capes his slot draws on its own, one picture by rows (no
						; frame free for each: 16, 22, 23 are the engine's), unmirrored:
MG_P_FLY	equ	0			; in flight: rows 0-23
MG_P_FLY_H	equ	24
MG_P_FLOOR	equ	24			; on the floor: rows 24-35
MG_P_FLOOR_H	equ	12
MG_P_HEAD	equ	36			; over a head: rows 36-68 (32 px of its 48)
MG_P_HEAD_H	equ	33
