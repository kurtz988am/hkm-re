; kwon_h.i - Kwon's constants (spec.i, kwon.i): his character, his state's fields (fs_state).
CHAR_KWON_	equ	0			; slot_char's
KW_REC		equ	0			; his move on the floor's record, chosen at its start (en_move runs
						; more than once a start): 0 not yet, -1 the engine's own; kept to
						; its end (kw_update)
KW_360		equ	4			; (byte) this jump the 360 kick's leap (kw_special): its attack
						; the 360's record (kw_move); cleared on the floor
KW_BLK		equ	5			; (byte) blocking last update (blocks.i bk_pic)
KW_AXE2		equ	6			; (byte) the axe kick's: 1 its chop's blow to come anew, 2 done
KW_ARM		equ	7			; (byte) the counter armed: 1 a new press in its window (blocking, or
						; free on the floor), 2 given (his fire, kw_update; taken by
						; kw_special, else gone the next update)
KW_AXE		equ	8			; frames left of the axe kick's window (forward let go)
KW_CTR		equ	10			; frames left of the kihap counter's window (after the block)
KW_CDN		equ	12			; frames left of its cooldown: no window (after a counter)
KW_HLD		equ	14			; (byte) fire down or waiting the update before (kw_held: a new press)
KW_OPN		equ	15			; (byte) a window opened by this block, till he can act or the
						; computer's decided (kw_aicut)
KW_ACC		equ	16			; the computer's accuracy (in 256: ai_acc, kept by kw_aiplan; 0
						; a player's Kwon)
KW_PRV		equ	18			; (byte) a new press the update before (at the contact: its own update's)
KW_STN		equ	19			; (byte) his stun the update before (grown: a new block)
KW_AXE_WIN	equ	16			; video frames: forward let go, then down + fire: the axe kick
KW_TIMED	equ	48			; back held no longer at a standing block: timed, the counter's
						; (user 2026-11-26: raised from 16, the model's sweep: a guard's
						; blocks in reach opened none, now over a third)
KW_WIN		equ	15			; then a new press within, from the blocked blow's contact (the
						; first update the block shows, its stun too; user 2026-11-26, round
						; 3: 0.3 s, both paces): the counter, once he can act
KW_CD		equ	100			; after one, no window for 2 s (the model's turtle: 1 s, a
						; blocker's counters beat Brutus)
KW_LUNGE	equ	1			; the lunge; the guard cancel (user 2026-11-26, round 4: a press in the
KW_CANCEL	equ	1			; window cuts the block's stun short, kw_update)
KW_GLIDE	equ	3			; the counter's lunge (user 2026-11-26: the block's push left
KW_GLIDE_O	equ	3			; the other out of reach): walk steps an update (each then
KW_GLIDE_T	equ	5			; the kick's reach), for at most its updates (original, turbo:
KW_GLIDE_PX	equ	72			; 0.3 s), so px at most (the computer's test: kw_aicut)
