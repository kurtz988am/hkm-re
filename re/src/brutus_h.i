; brutus_h.i - Brutus's constants (engine.i, brutus.i): his character, his charge's times.
CHAR_BRUTUS_	equ	6			; slot_char's
CHARGE_FRAMES	equ	40			; back held this long charges him (0.8 s)
CHARGE_KEEP	equ	24			; ... and keeps this long after back is let go (fire counts
						; on its release: the stick forward and a tap take ~10-20)
BR_REC		equ	0			; (fs_state) his move on the floor's record, chosen at its start: 0
						; not yet, -1 the engine's own (brutus.i br_move)
BR_LAST		equ	4			; (fs_state) his picture last drawn (brutus.i br_post: a stride's hoof)
BR_QK		equ	5			; (fs_state) ne: his quake under way, not yet slammed (brutus.i br_quake)
BR_QK_PTS	equ	2			; the quake's points (user 2026-11-13: 1 was offset at once by the
						; lifebar's recharge; never his last)
BR_QK_SHAKE	equ	3			; the quake's shake (wide.i shk_y: its step, the bark's)
BR_SH		equ	6			; (fs_state) ne: a stomp's hold (fire 1 pressed with down; brutus.i
						; br_hold, br_special)
BR_FB		equ	7			; (fs_state) fire 1 held the update before
BR_HT		equ	8			; (fs_state) the stomp's hold: video frames held (to 255)
BR_QC		equ	10			; (fs_state, word) the quake's cooldown: video frames left
BR_QK_COOL	equ	150			; (3 s: user 2026-11-13, the bark's; the AI does not see its tell)
BR_QK_HOLD	equ	50			; the quake's hold: a second at least (user 2026-11-13: 1 s, 2 s tried, 1 s kept: model/quake_probe.py; 16-49 frames
						; a strong stomp)
BR_HOLD_CAP	equ	10			; the hold's own count kept under qol.i FIRE_STRONG (its update's frames
						; too): never fired by itself, only on its release
