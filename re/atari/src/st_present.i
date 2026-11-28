; st_present.i - the Amiga's screen shown on the ST. The game's menus, pages and texts draw into four bitplanes
; kept one after the other (8,000 bytes each: plane 0, then 1, 2, 3), as on the Amiga; the ST's screen keeps
; them a word each side by side. present copies one to the other: whole, or the rows that changed.

; present_rows: a0 = the planar screen (4 x 8,000 bytes), a1 = the ST's (32,000), d0 = the first row, d1 = rows.
present_rows:
	movem.l	d2/a2-a4,-(sp)
	mulu	#40,d0
	adda.l	d0,a0				; plane 0's row
	lsl.l	#2,d0
	adda.l	d0,a1				; (160 bytes a row there)
	lea	8000(a0),a2
	lea	8000(a2),a3
	lea	8000(a3),a4
	mulu	#20/4,d1			; a row: 20 words a plane; four of them a turn
	subq.w	#1,d1
.l:	rept	4
	move.w	(a0)+,(a1)+
	move.w	(a2)+,(a1)+
	move.w	(a3)+,(a1)+
	move.w	(a4)+,(a1)+
	endr
	dbf	d1,.l
	movem.l	(sp)+,d2/a2-a4
	rts

; present_swap: as present_rows, colours 0 and 1 exchanged: plane 0's bit turned where the three other planes are
; clear (a fight under a sky: boot2.s st_sky). 88 cycles a 16 pixels (present_rows: 52).
present_swap:
	movem.l	d2-d6/a2-a4,-(sp)
	mulu	#40,d0
	adda.l	d0,a0
	lsl.l	#2,d0
	adda.l	d0,a1
	lea	8000(a0),a2
	lea	8000(a2),a3
	lea	8000(a3),a4
	mulu	#20,d1
	subq.w	#1,d1
	bmi.s	.r
.l:	move.w	(a2)+,d2
	move.w	(a3)+,d3
	move.w	(a4)+,d4
	move.w	d2,d5
	or.w	d3,d5
	or.w	d4,d5
	not.w	d5
	move.w	(a0)+,d6
	eor.w	d5,d6
	move.w	d6,(a1)+
	move.w	d2,(a1)+
	move.w	d3,(a1)+
	move.w	d4,(a1)+
	dbf	d1,.l
.r:	movem.l	(sp)+,d2-d6/a2-a4
	rts

; present_any: as present_rows; the rows under a sky (sky_e) by present_swap. a0, a1, d0, d1 lost.
present_any:
	movem.l	d2-d4/a2-a3,-(sp)
	movea.l	a0,a2
	movea.l	a1,a3
	move.w	d0,d2
	move.w	d0,d3
	add.w	d1,d3				; the rows' end
	move.w	(sky_e).l,d4
	cmp.w	d2,d4
	bls.s	.plain
	cmp.w	d3,d4
	bls.s	.sw
	move.w	d3,d4
.sw:	move.w	d2,d0
	move.w	d4,d1
	sub.w	d2,d1
	bsr.s	present_swap
	move.w	d4,d2
.plain:	move.w	d3,d1
	sub.w	d2,d1
	ble.s	.r
	move.w	d2,d0
	movea.l	a2,a0
	movea.l	a3,a1
	bsr.w	present_rows
.r:	movem.l	(sp)+,d2-d4/a2-a3
	rts
