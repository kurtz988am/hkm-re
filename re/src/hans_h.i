; hans_h.i - Hans's constants (spec.i, hans.i): his character, his state's fields (fs_state). His throw's
; fields and timings are Igor's (igor_h.i IG_*: the same machinery, his own copy in his slot).
CHAR_HANS_	equ	7			; slot_char's
HN_THR		equ	8			; (byte) this move his throw (hans.i hn_move: its record): his
						; facing as it began + 1 (kept through it)
HN_BR		equ	9			; (byte) the throw past its grip: the bridge (its picture)
HN_LIFT_T	equ	4			; the flight's updates before the bridge: IG_T 1 the grab still, 2, 3
						; (the other rising, 14 then 28 px) the lift's picture (24; user
						; 2026-11-13, a transition; 2026-11-26, one update later: hn_move)
HN_BL		equ	10			; (byte) this move his belch
HN_DZ		equ	11			; (byte) his belch landed: the other dazed once his stun is over
HN_TN		equ	16			; (byte) in his throw: his side + 1 as last seen (hn_update: the
						; engine's turn about his middle undone; his facing kept)
HN_ED		equ	17			; (byte) his elbow drop: bit 0 down in the air or recovering
						; (crouched through it), bit 1 its victim's lie to shorten;
						; bit 2 his belch's cloud on the other (landed, till his daze ends)
HN_CLOUD	equ	23			; the cloud's picture (content/frames.txt; never shown as him)
HN_CX		equ	20			; px: the belch's cloud from his centre (its near edge: his mouth)
HN_CY		equ	71			; px: its bottom above his feet
HN_CFACE	equ	6			; px: on the dazed one, its top above his stance's
HN_LIE		equ	2			; updates its victim lies (spec.i FD_LIE: 14; user 2026-11-06:
						; his recovery short, the victim up first)
HN_DAZE		equ	12			; updates the belch dazes (Franz's splash: 12; Helga's lasso: 18)
