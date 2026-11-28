; dz.i - the remaster's packed files (docs/memory_plan.md M3; AV builds, the freed samples' block).
; content/dz.py packs every file after the game image; build.py places them one after the other from
; the first sheet's track and writes dz_table.i. The game's loads keep asking for the old places (track x
; $1800, or a sheet slot's new pictures at EXTRA_OFS): trackload.i disk_load_go asks dz_in, which turns
; a packed file's old place into its packed bytes, read at the end of the destination, and dz_out unpacks
; them there in place, front to back (dz.py margin: the output never reaches a byte still to be read).

; trackload.i disk_load_go: a2 = destination, d7 = length, d6 = disk byte offset. A packed file's: a2, d7,
; d6 for its packed bytes instead, and dz_end set for dz_out. The table (build.py pack_files; 14 bytes a
; file since 2026-11-14, 20 before): old offset, packed at (longs), packed length, half the place its
; sector's start is read to from the destination (signed, even: a file no smaller packed, at a sector's
; start, sits a few bytes below it), unpacked length (words). The files follow each other to the byte: the
; loader reads from a sector's start, so the sector's bytes before the file are read too, below its packed
; bytes (never below the destination: pack_files). Its packed-at's bit 31 set: deflated (user 2026-11-16, the
; files outside the fights: inflate.i), so dz_out inflates it.
dz_in:
	movem.l	d0/a0,-(a7)
	clr.l	dz_end
	lea	(dz_table).l,a0
.f:	move.l	(a0)+,d0
	bmi.b	.r
	cmp.l	d0,d6
	beq.b	.got
	lea	10(a0),a0
	bra.b	.f
.got:	move.l	a2,dz_dest
	move.l	(a0)+,d6
	bclr	#31,d6				; (deflated: inflate.i)
	sne	dz_inf
	moveq	#0,d7
	move.w	(a0)+,d7
	move.w	(a0)+,d0
	ext.l	d0
	add.l	d0,d0
	adda.l	d0,a2				; (its sector's start: here)
	move.l	#511,d0				; the sector's bytes before it
	and.l	d6,d0
	add.l	d0,d7
	add.l	a2,d0
	move.l	d0,dz_src
	moveq	#0,d0
	move.w	(a0),d0
	add.l	dz_dest(pc),d0
	move.l	d0,dz_end
.r:	movem.l	(a7)+,d0/a0
	rts

; trackload.i disk_load_go, its reads done: a packed file unpacked (dz_src -> dz_dest .. dz_end).
dz_out:
	tst.l	dz_end
	beq.b	.r
	tst.b	dz_inf
	bne.b	.inf
	movem.l	d0-d2/a0-a3,-(a7)
	movea.l	dz_src(pc),a0
	movea.l	dz_dest(pc),a1
	movea.l	dz_end(pc),a2
.seq:	moveq	#0,d0				; a token: literals (high nibble), match - 3 (low)
	move.b	(a0)+,d0
	move.w	d0,d1
	lsr.w	#4,d0
	beq.b	.m
	cmp.w	#15,d0
	bne.b	.lc
	bsr.b	.more
.lc:	subq.w	#1,d0
.l:	move.b	(a0)+,(a1)+
	dbf	d0,.l
.m:	cmpa.l	a2,a1				; all out: done (the last has literals only)
	bcc.b	.done
	moveq	#0,d2				; the match: 2 bytes back, its length
	move.b	(a0)+,d2
	lsl.w	#8,d2
	move.b	(a0)+,d2
	movea.l	a1,a3
	suba.l	d2,a3
	andi.w	#15,d1
	move.w	d1,d0
	cmp.w	#15,d0
	bne.b	.mc
	bsr.b	.more
.mc:	addq.w	#3-1,d0
.c:	move.b	(a3)+,(a1)+
	dbf	d0,.c
	bra.b	.seq
.done:	clr.l	dz_end
	movem.l	(a7)+,d0-d2/a0-a3
.r:	rts
.more:	moveq	#0,d2				; d0 += the bytes that follow (255: one more)
.mb:	move.b	(a0)+,d2
	add.w	d2,d0
	cmp.b	#255,d2
	beq.b	.mb
	rts
.inf:	movem.l	d0-d7/a0-a6,-(a7)		; deflated: inflate.i
	movea.l	dz_src(pc),a0
	movea.l	dz_dest(pc),a1
	jsr	(inf_inflate).l
	clr.l	dz_end
	movem.l	(a7)+,d0-d7/a0-a6
	rts

dz_src:		dc.l	0
dz_dest:	dc.l	0
dz_end:		dc.l	0			; (0: not a packed file)
dz_inf:		dc.b	0			; (ne: deflated)
	even
						; (dz_table.i: past the box tables, hkm.s; 2026-11-08: its
						; bytes the sounds' pool's)
	even
