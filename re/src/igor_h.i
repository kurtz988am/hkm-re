; igor_h.i - Igor's constants (spec.i, igor.i): his character, his state's fields (fs_state).
CHAR_IGOR_	equ	1			; slot_char's
IG_T		equ	0			; per side (fs_state): the throw's flight, its update (0: none)
IG_COOL		equ	2			; updates before another throw
IG_SX		equ	4			; the thrown one's centre at the start, at the end (1/16 px)
IG_EX		equ	6
IG_THR		equ	8			; this move his throw (igor.i ig_move: its record)
IG_HB		equ	10			; this move his headbutt
IG_IN		equ	12			; the throw's closing in: updates left (0: none)
IG_GR		equ	14			; its grip: updates left before the lift (0: none)
IG_GRIP		equ	3			; the grip's updates (user: a fresh press up or away slips it)
IG_FLY		equ	6			; updates the thrown one flies over him
IG_IN_T		equ	4			; updates closing in at most (12 px each, till their bodies meet)
