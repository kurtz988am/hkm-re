; franz_h.i - Franz's constants (spec.i, franz.i, slots.i): his character, his state's fields (fs_state), his
; props' kinds of thrown object (slots.i fr_kind: his own from FR_MAT on, flown by his slot: franz.i fz_fly).
CHAR_FRANZ_	equ	8			; slot_char's
FZ_MV		equ	0			; per side (fs_state): this move his own (FZM_*; 0: the engine's)
FZ_MASH		equ	2			; snaps (his punch) started in the window (the third: the beer splash)
FZ_MT		equ	4			; the window's updates left
FZ_DN		equ	6			; down held lately: updates left (down, then forward + fire: a throw)
FZ_MW		equ	8			; presses kept while he punches, in the window (qol.i fire_waits)
FZ_SCOOL	equ	12			; the splash's lock-out: held while it flies, then a daze's
						; length after it ends (no counting, no splash)
FZ_LOBS		equ	10			; the lob's strength (its press): its weight; medium or strong, one
						; in the air taken down
FZM_SMACK	equ	1			; FZ_MV: the tray smack (fire + back)
FZM_SPLASH	equ	2			; the beer splash (three snaps quickly)
FZM_LOB		equ	3			; the stein lob (fire + down + back)
FZM_THROW	equ	4			; a throw (down, then forward + fire)
FZM_KEG		equ	5			; the keg roll (back held, then forward + fire)
FZM_WALLET	equ	6			; the wallet (fire + forward; the towel snap: fire, the punch)
FR_MAT		equ	5			; fr_kind: his (a light throw), ...
FR_BREZN	equ	6			; (a medium one)
FR_FBOT		equ	7			; (a strong one: a bottle, the strongest)
FR_LOB		equ	8			; (the stein lob: an arc)
FR_KEG		equ	9			; (the keg: on the floor)
FR_SPLASH	equ	10			; (the beer splash: short)
SPLASH_DAZE	equ	12			; ticks the splash dazes (Helga's lasso: 18)
