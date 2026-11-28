; tl_vbl.i - the drive's motor left on between loads (the remaster; user 2026-11-16: "the motor-on loads"; NOTES.md
; Backlog, Loads 1.): each load from the disk switched the motor on and waited up to 0.5 s for /RDY (many
; A500 drives never give it), ~0.7-0.9 s a load in all; a fight's series of loads (its sounds, codes, props)
; paid it each time. trackload.i tl_motor_off now leaves it on and sets TL_IDLE frames; fixes.i vbl_hook
; counts them down here, and stops it at 0 (trackload.i tl_stop's sequence); tl_motor_on stops the count
; first (a load in progress is never stopped), and skips the spin-up while it spins. Here: trackload.i's
; area below $4260 had no room but for its own change.
TL_IDLE		equ	150			; frames: 3 s without a load

tl_vbl:
	tst.w	tl_idle
	beq.b	.r
	subq.w	#1,tl_idle
	bne.b	.r
	tst.b	(tl_spin).l
	beq.b	.r
	sf	(tl_spin).l
	move.l	a5,-(a7)
	lea	(TL_CIABPRB).l,a5
	jsr	(tl_stop).l
	movea.l	(a7)+,a5
.r:	rts
tl_idle:	dc.w	0			; (frames left before the motor is stopped; 0: none)

; A series of loads over (user 2026-11-18: "3 sec of motor uptime ... can we optimise the time the drive motor is
; kept on?"): the motor stopped at the next frame, not TL_IDLE frames on. TL_IDLE stays 150: measured with every
; load the disk's (emu/motor_gaps.py), the pauses inside a series reach 69 frames before a fight (the HUD packed
; between two loads) and 81 to 108 on the way back to the menu (a picture unpacked and faded in between two):
; a shorter count would stop the motor there and spin it up again, 0.7 to 0.9 s each time. What was wasted is
; the 3 s after a series' last load: pfload.i pf_load (a fight's loads done: the talk goes on, the fight loads
; nothing) and memory.i av_attract (the menus' pictures back) call this.
tl_soon:
	tst.w	tl_idle
	beq.b	.r
	move.w	#1,tl_idle
.r:	rts
