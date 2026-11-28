; sky_flap.i - a flier's frames (the remaster; user 2026-11-16, Korea's magpies: "the birds should be smaller - can
; their wing flap be animated?"): from sky.i sky_vbl (a1: the sky's header), the fliers with frames (build.py
; sky_block: "flap NAME FRAMES STEP SEQ"), each STEP frames of the clouds' clock the next frame of its sequence
; copied into its two sprite columns' rows. Here, not in sky.i: the area below $1DF20 had 22 bytes free.
sky_flap:
	cmp.b	#3,sky_state			; a flier's frames (not in the fade's sky; user 2026-11-16,
	beq.b	.r				; Korea's magpies: "can their wing flap be animated?"):
	move.w	12(a1),d0			; every STEP frames the next of its sequence's frames
	beq.b	.r				; copied into its two columns' rows (build.py sky_block)
	lea	(a1,d0.w),a0
	move.w	(a0)+,d1
	bra.b	.fn
.fl:	moveq	#0,d2				; (each: its columns' first data rows, its rows, STEP,
	move.w	sky_t(pc),d2			; its sequence's length, its frames' offset, the sequence)
	divu.w	6(a0),d2			; (the clock / STEP: a new step at its remainder 0)
	swap	d2
	tst.w	d2
	bne.b	.fs
	clr.w	d2
	swap	d2
	divu.w	8(a0),d2			; (the step in the sequence: the remainder)
	swap	d2
	moveq	#0,d3
	move.b	12(a0,d2.w),d3			; its frame: column 0's rows, then column 1's, a long a
	mulu.w	4(a0),d3			; row each
	lsl.l	#3,d3
	movea.l	a1,a2
	adda.w	10(a0),a2
	adda.l	d3,a2
	movea.l	a1,a3
	adda.w	(a0),a3
	move.w	4(a0),d4
	subq.w	#1,d4
.f0:	move.l	(a2)+,(a3)+
	dbf	d4,.f0
	movea.l	a1,a3
	adda.w	2(a0),a3
	move.w	4(a0),d4
	subq.w	#1,d4
.f1:	move.l	(a2)+,(a3)+
	dbf	d4,.f1
.fs:	move.w	8(a0),d0			; (the next: 12 bytes and its sequence's, even)
	addq.w	#1,d0
	and.w	#-2,d0
	lea	12(a0,d0.w),a0
.fn:	dbf	d1,.fl
.r:	rts
