; fz_res.i - Franz's resident code (the remaster; his slot, franz.i, is full): his splash's soaking, drawn;
; the pop where his thrown ones land.

; franz.i fz_fly, his thrown one (D_002366, d7 its kind) just landed on a5 or blocked (d6.b: ne, blocked; a6
; Franz): a pop there (user 2026-11-03: as Shepski's bite's, blocks.i bk_pop's): the spark as a hit's (L_003706),
; about the thrown one's middle: blocked, the block's white pop (fx 8); a hit, the hit's own spark (user: not
; the block's cue); the random seed ($460) as it was (the spark's pick of a word: the model's sequence kept).
; Not the splash (its own look).
fz_pop:
	cmp.b	#FR_SPLASH,d7
	beq.b	.r
	bsr.b	fz_intime
	movem.l	d0-d7/a0-a6,-(a7)
	move.w	($460).l,-(a7)
	clr.w	($464).l			; who attacks (as bx_land sets it)
	cmpa.l	#D_002226,a6
	beq.b	.k
	move.w	#2,($464).l
.k:	move.b	d6,-(a7)			; (blocked: L_003706 takes d6 for the spark's frame)
	jsr	(L_003706).l			; a0: the spark
	tst.b	(a7)+
	beq.b	.f
	move.w	#8,$4(a0)
.f:	lea	(D_002366).l,a1
	move.w	(a1),(a0)			; (its x: 8-px units, as the fx)
	move.w	$2(a1),$2(a0)			; (its bottom row: the pop about its middle)
	move.w	(a7)+,($460).l
	movem.l	(a7)+,d0-d7/a0-a6
.r:	rts

; franz.i fz_launch, a6 = Franz, d1 the kind: the splash no whiff (a throw, engine.i en_landed); the others a
; whiff spared only if they land in time (user 2026-11-03: they fly on after his move): pending (bx_wpend).
fz_thrown:
	cmp.b	#FR_SPLASH,d1
	bne.b	.p
	jmp	(en_landed).l
.p:	move.l	a0,-(a7)
	jsr	(en_lflag).l
	st	2(a0)
	movea.l	(a7)+,a0
	rts

; fz_pop, a6 = Franz: his thrown one landed (on him or blocked); its whiff pending (no move of his since,
; engine.i en_fresh) and no blow of his landed: his move still on, landed (en_whiff spares him); over, the
; whiff it added (tm_2) off his recovery.
fz_intime:
	movem.l	d0/a0,-(a7)
	jsr	(en_lflag).l
	tst.b	2(a0)
	beq.b	.r
	sf	2(a0)
	tst.b	(a0)
	bne.b	.r
	st	(a0)
	tst.w	$20(a6)
	bne.b	.r
	tst.w	(opt_gameplay).l		; (en_whiff: ENHANCED)
	beq.b	.r
	move.w	$1e(a6),d0
	sub.w	(tm_2).l,d0
	bcc.b	.k
	moveq	#0,d0
.k:	move.w	d0,$1e(a6)
.r:	movem.l	(a7)+,d0/a0
	rts

; franz.i fz_draw (spec.i fs_draw): a6 soaked by his splash (dazed, spec.i fs_daze), a1 the block he shows
; (facing left, its mirror), d1 W (words), d2 H: through the daze, blinking at its end (user: Maria's blush as the cue, to
; time a follow-up), his skin's tones (6, 7) and whites (15) beer (9), worked a word at a time on the
; planes (a pixel 6, 7 or 15: planes 2 and 1 set, 3 clear or 0 set; 9: planes 3 and 0), into the buffer
; Maria's blush uses (one at a time: spec.i fs_bkey), kept for the next draws.
FZ_SOAK		equ	FS_TINT			; (spec.i; maria.i MR_BLUSH)
fz_soak:
	movem.l	d0-d7/a0/a2-a5,-(a7)
	lea	(hg_daze).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.s
	addq.l	#2,a0
.s:	move.w	(a0),d0
	cmp.w	#4,d0				; (the last 4 updates: every other 2)
	bcc.b	.on
	btst	#1,d0
	beq.b	.r
.on:	cmpa.l	(fs_bkey).l,a1
	beq.b	.got
	move.l	a1,(fs_bkey).l
	move.w	d1,d5				; words a plane
	mulu.w	d2,d5
	move.l	d5,d6
	add.l	d6,d6				; (bytes)
	move.l	#FZ_SOAK,d7			; d7: the copy's offset from the block
	sub.l	a1,d7
	movea.l	a1,a0				; planes 0 .. 3
	lea	(a0,d6.l),a3
	lea	(a3,d6.l),a4
	lea	(a4,d6.l),a5
	subq.w	#1,d5
	move.w	d5,d6
.w:	move.w	(a0),d0
	move.w	(a3),d1
	move.w	(a4),d2
	move.w	(a5),d3
	move.w	d3,d4				; d4: 6, 7, 15
	not.w	d4
	or.w	d0,d4
	and.w	d1,d4
	and.w	d2,d4
	or.w	d4,d0
	or.w	d4,d3
	not.w	d4
	and.w	d4,d1
	and.w	d4,d2
	move.w	d0,(a0,d7.l)
	move.w	d1,(a3,d7.l)
	move.w	d2,(a4,d7.l)
	move.w	d3,(a5,d7.l)
	addq.l	#2,a0
	addq.l	#2,a3
	addq.l	#2,a4
	addq.l	#2,a5
	dbf	d5,.w
.mk:	move.w	(a5),(a5,d7.l)			; the mask as it is
	addq.l	#2,a5
	dbf	d6,.mk
.got:	lea	(FZ_SOAK).l,a1
.r:	movem.l	(a7)+,d0-d7/a0/a2-a5
	rts

