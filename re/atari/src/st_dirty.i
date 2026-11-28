; st_dirty.i - a fight's updates on the ST: only what changed is put back and shown.
;
; The Amiga's game copies the whole stage onto its back screen each update (its blitter: wide.i stage_restore),
; draws the fighters over it and exchanges the screens. The ST's processor has no time for either whole copy (a
; screen from the stage: a frame; a screen to the ST's: 1.3 frames). So, while the game keeps drawing into its
; two screens as it does (four bitplanes one after the other):
; - each thing drawn is marked (dm_mark: from the stand-in blitter, st_blit.i, and the pictures' and shadows'
;   routines, st_bob.i; ST_MARK for what the game's own loops draw): a long a screen row, a bit a 16-pixel column;
; - what a buffer's last update marked is from then on "stale" there: the stage's own words are what counts, and
;   they are NOT copied back (ST_BEGIN; ST_BAND only notes each band's rows and source): a picture's row is merged
;   straight from the stage's words where it can be (st_bob.i: put back and drawn in one go); anything else drawn
;   has the stage's words fetched under it first (dm_mark). When a band's place in the stage is not the one of the
;   buffer's last update (the camera's step, a band's, the shake) its rows are stale whole: nothing is copied;
; - the swap (ST_SWAP, boot2.s) copies to the ST's one screen what this update and the one before marked (the
;   screen shows the one before's), and a band's rows whole when the screen does not show its source yet: each
;   column from the game's screen, or from the stage where the screen is stale: after a frame's interrupt, the
;   copy runs ahead of the beam. A camera's step is so one pass, the stage to the ST's screen.
; Things that stay (the HUD's boxes, the scores' lines) are marked "static" (ST_STATIC set while they are drawn):
; shown, not put back; ST_KEEP tells the game whether one is still whole in the back buffer (nothing to put back
; over it), so that it is drawn once a buffer and not every update; ST_STALE: its picture has changed.
; Any swap with no ST_BEGIN before it (the menus, the pages, a fade, the starter's second) first makes both of the
; game's screens whole (dm_whole: every stale column fetched from the stage: whoever reads them next finds a
; picture), copies the whole screen and forgets what the buffers held; so do a load into them or over the stage
; (boot2.s st_read), ST_WHOLE (the fight's end, a fade's start) and, without the fetch, ST_INVAL.
;
; A buffer's tables (0: $70000, 1: $78000; DM_BUF bytes each, from DM_TABLES), a long a row: DB_M what this update
; marked; DB_N of that, what is stale from the next one on; DB_R what is stale now (the stage's words count, not the
; buffer's); DB_SRC the row's source in the stage (plane 0, column 0; 0: none: the buffer's words count). DB_RNG:
; the rows DB_N has marks in (first, last + 1). DB_ALT: the row's plane 0 for the copy to the ST's screen, under a
; sky (boot2.s st_sky: colours 0 and 1 exchanged; 0: the source's own). DB_BK: each ST_BAND call's rows, source
; and plane 0 the last time. DB_SLOT: the things that stay. dm_bs: each ST_BAND call's as the ST's screen shows.

DM_FULL		equ	$000fffff		; a row's 20 columns
DM_SLOTS	equ	4			; things that stay, a buffer
DM_SLOT		equ	10			; a slot: valid (byte), -, first row, rows, columns' mask
DM_BANDS	equ	8			; ST_BAND calls an update, at most (more: whole rows each time)
DB_M		equ	0
DB_R		equ	800
DB_N		equ	1600
DB_SRC		equ	2400
DB_ALT		equ	3200
DB_ST		equ	4000			; a row's columns under the things that stay (dm_sm makes it from them)
DB_RNG		equ	4800
DB_SMD		equ	4804			; (a byte: ne: DB_ST to make again: a thing that stays has changed)
DB_BK		equ	4806
DM_BAND		equ	12			; a call's record: its first row, rows, source, plane 0 (under a sky)
DB_SLOT		equ	DB_BK+DM_BAND*DM_BANDS
DM_BUF		equ	DB_SLOT+DM_SLOTS*DM_SLOT
dm_m		equ	DM_TABLES		; (not in the file: cleared at the start, boot2.s main; on the ST in the
DM_TABLES_LEN	equ	2*DM_BUF		; starter's freed place, starter.i ST_DMT: the title's picture covers it
						; outside fights, so nothing writes there but a fight's updates: the
						; band records, written by ST_INVAL at every page, in the kernel: dm_bs)

; a2 = the back buffer's tables, a3 = the buffer, d7 = its number (the others kept)
dm_back:
	lea	(dm_m).l,a2
	movea.l	($404).w,a3
	moveq	#0,d7
	btst	#7,($406).w			; ($404: $70000 or $78000)
	beq.s	.r
	lea	DM_BUF(a2),a2
	moveq	#1,d7
.r:	rts

; ST_BEGIN: an update's drawing begins on the back buffer ($404). All registers kept.
st_begin:
	movem.l	d0-d2/d7/a0-a4,-(sp)
	bsr.s	dm_back
	sf	(roll_on).l			; (boot2.s st_frame: no rolling copy in a fight: the screens are stale in
						; places)
	lea	DB_SLOT(a2),a4
	lea	(dm_valid).l,a0
	tst.b	(a0,d7.w)
	bne.s	.held
	st	(a0,d7.w)			; the buffer's content unknown: stale whole, no row's source, no
	moveq	#1,d0				; band's, nothing that stays; and the other's marks none if its
	eor.w	d7,d0				; content is unknown too (the swap reads them: what the title
	tst.b	(a0,d0.w)			; left there, columns past a row's end: the copy ran into the
	bne.s	.ov				; kernel, 2026-11-19, Barcelona)
	lea	(dm_m).l,a0
	tst.w	d0
	beq.s	.o0
	lea	DM_BUF(a0),a0
.o0:	bsr.w	dm_clear
.ov:	lea	DB_R(a2),a0
	move.w	#200-1,d1
.st:	move.l	#DM_FULL,(a0)+
	dbf	d1,.st
	bsr.w	dm_clear			; (DB_N)
	bsr.w	dm_clear			; (DB_SRC)
	bsr.w	dm_clear			; (DB_ALT)
	st	DB_SMD(a2)
	lea	DB_BK(a2),a0
	moveq	#DM_BAND*DM_BANDS/4-1,d0
.nb:	clr.l	(a0)+
	dbf	d0,.nb
	moveq	#DM_SLOTS-1,d0
.nv:	sf	(a4)
	lea	DM_SLOT(a4),a4
	dbf	d0,.nv
	bra.s	.m
.held:	move.w	DB_RNG(a2),d0			; what its last update marked: stale from now on
	move.w	DB_RNG+2(a2),d1
	sub.w	d0,d1
	ble.s	.sl0
	lsl.w	#2,d0
	lea	DB_N(a2),a0
	adda.w	d0,a0
	subq.w	#1,d1
.mv:	move.l	(a0),d2
	or.l	d2,DB_R-DB_N(a0)
	clr.l	(a0)+
	dbf	d1,.mv
.sl0:	moveq	#DM_SLOTS-1,d0			; a thing that stays: no more if something of it is stale
.sl:	tst.b	(a4)
	beq.s	.sn
	move.w	2(a4),d1
	lsl.w	#2,d1
	lea	DB_R(a2),a0
	adda.w	d1,a0
	move.w	4(a4),d1
	subq.w	#1,d1
.sr:	move.l	(a0)+,d2
	and.l	6(a4),d2
	bne.s	.gone
	dbf	d1,.sr
	bra.s	.sn
.gone:	sf	(a4)
	st	DB_SMD(a2)
.sn:	lea	DM_SLOT(a4),a4
	dbf	d0,.sl
.m:	move.l	#200<<16,DB_RNG(a2)		; this update's marks: none yet
	movea.l	a2,a0
	bsr.w	dm_clear
	clr.w	(dm_bi).l
	st	(dm_armed).l
	movem.l	(sp)+,d0-d2/d7/a0-a4
	rts

; a0 = 200 longs: cleared (a0 past them; d1 lost)
dm_clear:
	moveq	#200/8-1,d1
.c:	clr.l	(a0)+
	clr.l	(a0)+
	clr.l	(a0)+
	clr.l	(a0)+
	clr.l	(a0)+
	clr.l	(a0)+
	clr.l	(a0)+
	clr.l	(a0)+
	dbf	d1,.c
	rts

; ST_INVAL: the buffers hold something else from now on (and the ST's screen may): the next swap a whole one.
st_inval:
	clr.w	(dm_valid).l
	sf	(dm_armed).l
	movem.l	d0/a0,-(sp)
	lea	(dm_bs).l,a0
	moveq	#DM_BAND*DM_BANDS/4-1,d0
.c:	clr.l	(a0)+
	dbf	d0,.c
	movem.l	(sp)+,d0/a0
	rts

; ST_BAND: a band of the stage on the back buffer: d0 = its first row, d1 = rows, a0 = the source of the first one's
; column 0 (plane 0), d2 = the source's bytes a row, d3 = a plane's (BB_PS: no other); under a sky (boot2.s
; st_sky) a1 = the same place in the stage's plane 0 with colours 0 and 1 exchanged (ST_SKYPLANE's: what the copy to
; the ST's screen takes for plane 0), d4 = how many of the rows have it (the sky's); else a1 = 0. The same rows
; from the same source and plane 0 as this call of the buffer's last update: nothing. Else the rows are stale
; whole, each with its new source (and shown whole at the swap, unless the ST's screen shows that already), but
; for the things that stay, which the buffer holds whole. Nothing is copied. All registers kept.
st_band:
	movem.l	d0-d7/a0-a6,-(sp)
	movea.l	a1,a4				; a4: plane 0 for the screen (a1 is dm_back's)
	bsr.w	dm_back
	cmpi.l	#BB_PS,d3
	beq.s	.ps
	illegal					; (the pictures' and the swap's loops are made for these planes)
.ps:	move.l	d3,(dm_ps).l
	cmpa.l	(dm_lo).l,a0			; (the lowest source: a load from there up goes over the stage)
	bcc.s	.lo
	move.l	a0,(dm_lo).l
.lo:	move.w	(dm_bi).l,d6
	cmpi.w	#DM_BAND*DM_BANDS,d6
	bcs.s	.rec
	moveq	#DM_BAND*(DM_BANDS-1),d6	; (more calls than records: the last one's, never the same)
	subi.w	#DM_BAND,(dm_bi).l
.rec:	addi.w	#DM_BAND,(dm_bi).l
	lea	DB_BK(a2),a3
	adda.w	d6,a3
	cmp.w	(a3),d0
	bne.s	.new
	cmp.w	2(a3),d1
	bne.s	.new
	cmpa.l	4(a3),a0
	bne.s	.new
	cmpa.l	8(a3),a4
	beq.w	.out
.new:	move.w	d0,(a3)				; the band elsewhere: its record,
	move.w	d1,2(a3)
	move.l	a0,4(a3)
	move.l	a4,8(a3)
	lea	(dm_bs).l,a3			; what the ST's screen shows of it: if not this, the rows marked
	adda.w	d6,a3				; whole
	cmp.w	(a3),d0
	bne.s	.show
	cmp.w	2(a3),d1
	bne.s	.show
	cmpa.l	4(a3),a0
	bne.s	.show
	cmpa.l	8(a3),a4
	beq.s	.whole
.show:	move.w	d0,(a3)
	move.w	d1,2(a3)
	move.l	a0,4(a3)
	move.l	a4,8(a3)
	move.w	d0,d5
	lsl.w	#2,d5
	lea	DB_M(a2),a3
	adda.w	d5,a3
	move.w	d1,d5
	subq.w	#1,d5
	bmi.s	.whole
.mf:	move.l	#DM_FULL,(a3)+
	dbf	d5,.mf
.whole:	move.w	d0,d6				; the rows stale whole, each with its source and its plane 0 for the
	move.w	d1,d7				; screen (d6, d7: the band's rows, for the things that stay)
	lsl.w	#2,d0
	lea	DB_R(a2),a3
	adda.w	d0,a3
	move.l	a4,d0
	bne.s	.wn
	moveq	#0,d4				; (no sky: no row has one)
.wn:	subq.w	#1,d1
	bmi.s	.out
.wr:	move.l	a0,DB_SRC-DB_R(a3)
	clr.l	DB_ALT-DB_R(a3)
	subq.w	#1,d4
	bmi.s	.wa
	move.l	a4,DB_ALT-DB_R(a3)
.wa:	move.l	#DM_FULL,(a3)+
	adda.w	d2,a0
	adda.w	d2,a4
	dbf	d1,.wr
	lea	DB_SLOT(a2),a3			; but not the things that stay and cover their rectangle (the HUD's
	add.w	d6,d7				; boxes): each is whole in the buffer and nothing of the stage shows
	moveq	#DM_SLOTS-1,d3			; through: its columns on its rows within the band are the buffer's still
.ks:	tst.b	(a3)
	beq.s	.kn
	tst.b	1(a3)				; (one that covers its whole rectangle only: a score's line has the
	bne.s	.kk				; stage's own pixels beside its letters: drawn again)
	sf	(a3)
	st	DB_SMD(a2)
	bra.s	.kn
.kk:	move.w	2(a3),d0			; its rows within the band's (d6 .. d7)
	move.w	d0,d1
	add.w	4(a3),d1
	cmp.w	d6,d0
	bge.s	.k0
	move.w	d6,d0
.k0:	cmp.w	d7,d1
	ble.s	.k1
	move.w	d7,d1
.k1:	sub.w	d0,d1
	ble.s	.kn
	move.l	6(a3),d5
	not.l	d5
	lsl.w	#2,d0
	lea	DB_R(a2),a0
	adda.w	d0,a0
	subq.w	#1,d1
.kr:	and.l	d5,(a0)+
	dbf	d1,.kr
.kn:	lea	DM_SLOT(a3),a3
	dbf	d3,.ks
.out:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; d5 = columns (not 0), a0 = the row's source (plane 0, column 0), a1 = the buffer's row: those columns' words put
; back, four planes. d0, d4-d6, a2, a4-a6 lost.
dm_restore_row:
	lea	(dm_ca).l,a6
	cmp.l	(a6)+,d5
	beq.s	.have
	bsr.w	dm_decode
.have:
.run:	move.w	(a6)+,d4			; a run: its first column's bytes,
	bmi.s	.r
	move.w	(a6)+,d0			; its place in the copy's 20 moves
	addq.l	#2,a6
	lea	(a0,d4.w),a4
	lea	(a1,d4.w),a5
	move.w	#8000-40,d6
	add.w	d0,d6				; (from a plane's run's end to the next plane's start)
	moveq	#4-1,d4
.pl:	movea.l	a4,a2
	jmp	.cp(pc,d0.w)
.cp:	rept	20
	move.w	(a2)+,(a5)+
	endr
	adda.l	(dm_ps).l,a4
	adda.w	d6,a5
	dbf	d4,.pl
	bra.s	.run
.r:	rts

; a2 = a buffer's tables' row, a3 = the buffer's row, d0 = columns of it that are to put back (not 0): put back
; (a row with no source: left), no longer to. All registers kept.
dm_flush_row:
	movem.l	d0/d4-d6/a0-a2/a4-a6,-(sp)
	move.l	DB_SRC(a2),d4
	beq.s	.none
	movea.l	d4,a0
	movea.l	a3,a1
	move.l	d0,d5
	bsr.s	dm_restore_row
.none:	movem.l	(sp)+,d0/d4-d6/a0-a2/a4-a6
	not.l	d0
	and.l	d0,DB_R(a2)
	not.l	d0
	rts

; Both of the game's screens made whole: every stale column fetched from the stage (a buffer whose content is
; known; a row with its source). All registers kept.
dm_whole:
	movem.l	d0-d2/a2-a4,-(sp)
	lea	(dm_m).l,a2
	movea.l	#$70000,a3
	moveq	#0,d2
.b:	lea	(dm_valid).l,a4
	tst.b	(a4,d2.w)
	beq.s	.nb
	movem.l	a2-a3,-(sp)
	move.w	#200-1,d1
.l:	move.l	DB_R(a2),d0
	beq.s	.n
	bsr.w	dm_flush_row
.n:	addq.l	#4,a2
	lea	40(a3),a3
	dbf	d1,.l
	movem.l	(sp)+,a2-a3
.nb:	lea	DM_BUF(a2),a2
	adda.l	#$8000,a3
	addq.w	#1,d2
	cmpi.w	#2,d2
	bne.s	.b
	movem.l	(sp)+,d0-d2/a2-a4
	rts

; ST_WHOLE: the fight's screens are about to be read by others (its end, a fade): both made whole, then nothing
; known of them (ST_INVAL). All registers kept.
st_whole:
	bsr.s	dm_whole
	bra.w	st_inval

; d5 = a row's marks (not 0), a6 = a runs' list (dm_ca + 4, dm_cb + 4): its runs there: each its first column
; x 2, (20 - its columns) x 2 and x 10 (the places in the two copies' unrolled moves), ended by -1; the marks kept
; in the long before the list: the rows after with the same marks find it made. All registers kept.
dm_decode:
	movem.l	d4-d7/a4,-(sp)
	movea.l	a6,a4
	move.l	d5,-4(a6)
	moveq	#0,d6
.sc:	lsr.l	#1,d5
	bcs.s	.run
	beq.s	.end
	addq.w	#1,d6
	bra.s	.sc
.run:	move.w	d6,d4
	add.w	d4,d4
	move.w	d4,(a4)+
	moveq	#20-1,d7
.rc:	addq.w	#1,d6
	lsr.l	#1,d5
	bcc.s	.re
	subq.w	#1,d7
	bra.s	.rc
.re:	add.w	d7,d7				; (20 - columns) x 2
	move.w	d7,(a4)+
	move.w	d7,d4
	add.w	d7,d7
	add.w	d7,d7
	add.w	d4,d7				; x 10
	move.w	d7,(a4)+
	addq.w	#1,d6
	tst.l	d5
	bne.s	.sc
.end:	move.w	#-1,(a4)
	movem.l	(sp)+,d4-d7/a4
	rts

; ST_MARK: something drawn into the back buffer by the game's own loops: d0 = its first column (16 pixels each),
; d1 = its first row, d2 = columns, d3 = rows. To call BEFORE it is drawn (what is to put back under it is, here).
; All registers kept.
st_mark:
	movem.l	d0-d4/d7/a2-a3,-(sp)
	bsr.w	dm_back
	bsr.s	dm_mark
	movem.l	(sp)+,d0-d4/d7/a2-a3
	rts

; a2 = a buffer's tables, a3 = the buffer, d0 = first column, d1 = first row, d2 = columns, d3 = rows (clipped
; here): the stage's words fetched where the buffer is stale there; marked; stale from the next update on unless
; static. Outside a fight's update (no ST_BEGIN since the last swap: a page, the pre-fight screen): nothing: the
; tables say nothing of what the screens hold then, and that swap copies everything. d0-d4, a2-a3 lost.
dm_mark:
	tst.b	(dm_armed).l
	beq.w	.r
	tst.w	d0
	bpl.s	.x0
	add.w	d0,d2
	moveq	#0,d0
.x0:	move.w	d0,d4
	add.w	d2,d4
	subi.w	#20,d4
	ble.s	.x1
	sub.w	d4,d2
.x1:	tst.w	d2
	ble.s	.r
	tst.w	d1
	bpl.s	.y0
	add.w	d1,d3
	moveq	#0,d1
.y0:	move.w	d1,d4
	add.w	d3,d4
	subi.w	#200,d4
	ble.s	.y1
	sub.w	d4,d3
.y1:	tst.w	d3
	ble.s	.r
	moveq	#1,d4
	lsl.l	d2,d4
	subq.l	#1,d4
	lsl.l	d0,d4
	tst.b	(dm_static).l
	bne.s	.go
	cmp.w	DB_RNG(a2),d1			; (the rows with something to put back next time)
	bge.s	.r0
	move.w	d1,DB_RNG(a2)
.r0:	move.w	d1,d0
	add.w	d3,d0
	cmp.w	DB_RNG+2(a2),d0
	ble.s	.go
	move.w	d0,DB_RNG+2(a2)
.go:	move.w	d1,d0
	mulu	#40,d0
	adda.l	d0,a3
	lsl.w	#2,d1
	adda.w	d1,a2
	subq.w	#1,d3
.l:	move.l	DB_R(a2),d0
	and.l	d4,d0
	beq.s	.nf
	bsr.w	dm_flush_row
.nf:	tst.b	(dm_static).l
	bne.s	.ns
	or.l	d4,DB_N(a2)
.ns:	or.l	d4,(a2)+
	lea	40(a3),a3
	dbf	d3,.l
.r:	rts

; a0 = an address in one of the game's two screens (any plane): a2 = that buffer's tables, a3 = the buffer, d0 =
; the address's column, d1 = its row.
dm_locate:
	move.l	a0,d0
	lea	(dm_m).l,a2
	movea.l	#$70000,a3
	subi.l	#$70000,d0
	cmpi.l	#$8000,d0
	bcs.s	.b
	subi.l	#$8000,d0
	lea	DM_BUF(a2),a2
	movea.l	#$78000,a3
.b:	divu	#8000,d0			; (any plane: its place within the plane)
	clr.w	d0
	swap	d0
	divu	#40,d0
	move.w	d0,d1				; the row
	swap	d0
	lsr.w	#1,d0				; the column
	rts

; a0 = an address in one of the game's two screens (a blit's or a picture's first word there), d2 = words a row,
; d3 = rows: marked in that buffer (dm_mark). A first word in a row's last column with more than one word: the
; word before the row after's first column (a picture clipped at the left). d0-d4, a2-a3 lost.
dm_mark_at:
	bsr.s	dm_locate
	move.w	d0,d4
	add.w	d2,d4
	cmpi.w	#20,d4
	bls.w	dm_mark
	cmpi.w	#19,d0
	bne.w	dm_mark
	cmpi.w	#1,d2
	beq.w	dm_mark
	moveq	#-1,d0
	addq.w	#1,d1
	bra.w	dm_mark

; ST_KEEP: a thing that stays (a HUD box): d0 = its slot (0 to DM_SLOTS - 1; its bit 7 set: it covers its whole
; rectangle: it survives a band's change under it), d1 = its first column, d2 = columns, d3 = its first row, d4 =
; rows. Eq: the back buffer still holds it whole: not to draw. Ne: to draw now: static
; is on for its drawing (ST_STATIC: the caller turns it off after). d0-d4 lost.
st_keep:
	tst.b	(dm_armed).l			; (outside a fight's update: to draw, nothing kept)
	bne.s	.in
	st	(dm_static).l
	moveq	#1,d0
	rts
.in:	movem.l	d5-d7/a2-a4,-(sp)
	bsr.w	dm_back
	lea	DB_SLOT(a2),a4
	move.b	d0,d6				; (bit 7: covers its rectangle)
	andi.w	#$7f,d0
	mulu	#DM_SLOT,d0
	adda.w	d0,a4
	moveq	#1,d5
	lsl.l	d2,d5
	subq.l	#1,d5
	lsl.l	d1,d5				; its columns
	tst.b	(a4)
	beq.s	.draw
	cmp.w	2(a4),d3
	bne.s	.draw
	cmp.w	4(a4),d4
	bne.s	.draw
	cmp.l	6(a4),d5
	bne.s	.draw
	movem.l	(sp)+,d5-d7/a2-a4
	moveq	#0,d0				; (eq)
	rts
.draw:	st	(a4)
	st	DB_SMD(a2)
	tst.b	d6
	smi	1(a4)
	move.w	d3,2(a4)
	move.w	d4,4(a4)
	move.l	d5,6(a4)
	st	(dm_static).l
	move.w	d1,d0				; (its place marked: shown at the swap)
	move.w	d3,d1
	move.w	d4,d3
	bsr.w	dm_mark
	movem.l	(sp)+,d5-d7/a2-a4
	moveq	#1,d0				; (ne)
	rts

; ST_STALE: d0 = a slot: its picture has changed: to draw again in both buffers. All registers kept.
st_stale:
	movem.l	d0/a0,-(sp)
	mulu	#DM_SLOT,d0
	lea	(dm_m+DB_SLOT).l,a0
	adda.w	d0,a0
	sf	(a0)
	sf	DM_BUF(a0)
	st	(dm_m+DB_SMD).l
	st	(dm_m+DM_BUF+DB_SMD).l
	movem.l	(sp)+,d0/a0
	rts

; a2 = a buffer's tables: DB_ST made from its things that stay: each row's columns under one. A picture's row over
; any of them goes over the buffer (st_bob.i): merged from the stage's words it would wipe the thing. All
; registers kept.
dm_sm:	movem.l	d0-d2/a0-a1,-(sp)
	sf	DB_SMD(a2)
	lea	DB_ST(a2),a0
	bsr.w	dm_clear
	lea	DB_SLOT(a2),a1
	moveq	#DM_SLOTS-1,d0
.s:	tst.b	(a1)
	beq.s	.n
	move.w	2(a1),d1
	lsl.w	#2,d1
	lea	DB_ST(a2),a0
	adda.w	d1,a0
	move.w	4(a1),d1
	subq.w	#1,d1
	bmi.s	.n
	move.l	6(a1),d2
.r:	or.l	d2,(a0)+
	dbf	d1,.r
.n:	lea	DM_SLOT(a1),a1
	dbf	d0,.s
	movem.l	(sp)+,d0-d2/a0-a1
	rts

; The swap of an update begun with ST_BEGIN: a0 = the game's front screen, a1 = the ST's: the columns this update
; or the one before marked (either buffer's marks), copied: from the stage where the front screen is stale (its
; plane 0 the row's DB_ALT under a sky), else from the front screen (on the sky's rows with colours 0 and 1
; exchanged: boot2.s st_sky). d0-d7, a0-a6 lost.
dm_present:
	lea	(dm_m).l,a2			; a2: the front screen's tables, a3: the other's
	lea	DM_BUF(a2),a3
	btst	#7,($40a).w
	beq.s	.f
	exg	a2,a3
.f:	move.w	#200-1,d1
	move.w	(sky_e).l,d2			; d2: the sky's rows left
.row:	move.l	(a2),d5
	or.l	(a3),d5
	beq.w	.next
	move.l	DB_SRC(a2),d6
	beq.w	.buf				; (no source: the buffer's words)
	move.l	d5,d7
	and.l	DB_R(a2),d5			; the stale columns: the stage's words
	beq.w	.nost
	eor.l	d5,d7
	movem.l	a0/a2-a3,-(sp)
	move.l	DB_ALT(a2),d3			; d3: plane 0 for the screen: under a sky the exchanged one
	bne.s	.alt
	move.l	d6,d3
.alt:	movea.l	d6,a0				; a0: the row's source
	lea	(dm_cb).l,a6
	cmp.l	(a6)+,d5
	beq.s	.sr0
	bsr.w	dm_decode
.sr0:	btst	#0,d3				; (odd: a 520's sky, no plane 0 made for it: colours 0 and 1
	bne.w	.sxr				; exchanged as the stage's words are copied: src/wide.i)
.srun:	move.w	(a6)+,d4
	bmi.w	.sdone
	addq.l	#2,a6
	move.w	(a6)+,d0
	movea.l	d3,a2
	adda.w	d4,a2
	lea	(a0,d4.w),a3
	lea	BB_PS(a3),a3
	lea	BB_PS(a3),a4
	lsl.w	#2,d4
	lea	(a1,d4.w),a5
	jmp	.scp(pc,d0.w)
.scp:	rept	20
	move.w	(a2)+,(a5)+
	move.w	(a3)+,(a5)+
	move.w	(a4)+,(a5)+
	move.w	BB_PS-2(a4),(a5)+
	endr
	bra.w	.srun
.sdone:	movem.l	(sp)+,a0/a2-a3
.nost:	move.l	d7,d5
	beq.w	.next
.buf:	movem.l	a2-a3,-(sp)
	lea	(dm_ca).l,a6
	cmp.l	(a6)+,d5
	beq.s	.have
	bsr.w	dm_decode
.have:	tst.w	d2
	bne.w	.swr				; (a row under the sky: colours 0 and 1 exchanged)
.run:	move.w	(a6)+,d4
	bmi.w	.done
	addq.l	#2,a6
	move.w	(a6)+,d0
	lea	(a0,d4.w),a2			; the planes' words,
	lea	8000(a2),a3
	lea	8000(a3),a4
	lsl.w	#2,d4
	lea	(a1,d4.w),a5			; the ST's
	jmp	.cp(pc,d0.w)
.cp:	rept	20
	move.w	(a2)+,(a5)+
	move.w	(a3)+,(a5)+
	move.w	(a4)+,(a5)+
	move.w	8000-2(a4),(a5)+
	endr
	bra.w	.run
.swr:	move.w	(a6)+,d4
	bmi.w	.done
	move.w	(a6)+,d0
	addq.l	#2,a6
	lea	(a0,d4.w),a2
	lea	8000(a2),a3
	lea	8000(a3),a4
	lsl.w	#2,d4
	lea	(a1,d4.w),a5
	lsr.w	#1,d0				; (the run's columns less 1)
	neg.w	d0
	addi.w	#19,d0
.swc:	move.w	(a3)+,d3
	move.w	(a4)+,d4
	move.w	8000-2(a4),d5
	move.w	d3,d6
	or.w	d4,d6
	or.w	d5,d6
	not.w	d6
	move.w	(a2)+,d7
	eor.w	d6,d7
	move.w	d7,(a5)+
	move.w	d3,(a5)+
	move.w	d4,(a5)+
	move.w	d5,(a5)+
	dbf	d0,.swc
	bra.s	.swr
.sxr:	move.w	(a6)+,d4			; (a 520's sky: the stage's runs, plane 0 exchanged as copied)
	bmi.w	.sdone
	move.w	(a6)+,d0
	addq.l	#2,a6
	lea	(a0,d4.w),a2
	lea	BB_PS(a2),a3
	lea	BB_PS(a3),a4
	lsl.w	#2,d4
	lea	(a1,d4.w),a5
	lsr.w	#1,d0				; (the run's columns less 1)
	neg.w	d0
	addi.w	#19,d0
.sxc:	move.w	(a3)+,d3
	move.w	(a4)+,d4
	move.w	BB_PS-2(a4),d5
	move.w	d3,d6
	or.w	d4,d6
	or.w	d5,d6
	not.w	d6
	move.w	(a2)+,(a5)
	eor.w	d6,(a5)+
	move.w	d3,(a5)+
	move.w	d4,(a5)+
	move.w	d5,(a5)+
	dbf	d0,.sxc
	bra.s	.sxr
.done:	movem.l	(sp)+,a2-a3
.next:	tst.w	d2
	beq.s	.ns
	subq.w	#1,d2
.ns:	addq.l	#4,a2
	addq.l	#4,a3
	lea	40(a0),a0
	lea	160(a1),a1
	dbf	d1,.row
	rts

	ifd	DM_VERIFY
; A test build (build_st.py: ST_DEFS=DM_VERIFY=1), after each fight swap, every word of the screen. (1) The ST's
; screen against what it must show: the stage's word where the game's front screen is stale (plane 0 the row's
; DB_ALT under a sky), else the front screen's (on the sky's rows with colours 0 and 1 exchanged): a word that
; differs is a fault of kind 20 (d4: the column, d1: rows left): what the game drew without a mark would show.
; (2) The front screen against the stage, wherever it is not stale, the update marked nothing and nothing that
; stays is: a fault of kind 21: a picture's row merged from the wrong place, something drawn unmarked.
dm_verify:
	lea	(dm_m).l,a2
	movea.l	($408).w,a1
	btst	#7,($40a).w
	beq.s	.b
	lea	DM_BUF(a2),a2
.b:	movea.l	a2,a4				; a4: the front screen's tables
	movea.l	(scr_plain).l,a6		; a6: the ST's screen
	move.w	#200-1,d1
.r2:	moveq	#0,d7				; d7: the row's stale columns (with a source)
	suba.l	a0,a0
	suba.l	a5,a5
	move.l	DB_SRC(a2),d0
	beq.s	.ns
	movea.l	d0,a0
	lea	2*BB_PS(a0),a5
	move.l	DB_R(a2),d7
.ns:	move.l	d7,d5
	or.l	DB_N(a2),d5			; d5: where the front screen may differ from the stage
	move.w	#199,d6
	sub.w	d1,d6				; (the row)
	lea	DB_SLOT(a4),a3
	moveq	#DM_SLOTS-1,d3
.s2:	tst.b	(a3)
	beq.s	.sn2
	move.w	d6,d2
	sub.w	2(a3),d2
	bcs.s	.sn2
	cmp.w	4(a3),d2
	bcc.s	.sn2
	or.l	6(a3),d5
.sn2:	lea	DM_SLOT(a3),a3
	dbf	d3,.s2
	move.l	a4,-(sp)
	move.l	DB_ALT(a2),d0			; a4: plane 0 as the screen has it on a stale column
	bne.s	.va
	move.l	a0,d0
.va:	movea.l	d0,a4
	cmp.w	(sky_e).l,d6			; d0: ne on a row under the sky
	scs	d0
	movea.l	a1,a3
	moveq	#0,d4
.c2:	btst	d4,d7
	beq.s	.fromb
	move.l	a4,d2				; (1) a stale column: the stage's four words (plane 0: a 520's sky,
	btst	#0,d2				; an odd pointer: exchanged as dm_present copies it)
	beq.s	.pa
	move.w	BB_PS(a0),d2
	or.w	(a5),d2
	or.w	BB_PS(a5),d2
	not.w	d2
	move.w	(a0),d3
	eor.w	d3,d2
	bra.s	.pc
.pa:	move.w	(a4),d2
.pc:	cmp.w	(a6),d2
	bne.w	.bad
	move.w	BB_PS(a0),d2
	cmp.w	2(a6),d2
	bne.w	.bad
	move.w	(a5),d2
	cmp.w	4(a6),d2
	bne.w	.bad
	move.w	BB_PS(a5),d2
	cmp.w	6(a6),d2
	bne.w	.bad
	bra.s	.cn2
.fromb:	move.w	(a3),d2				; (1) else the front screen's
	tst.b	d0
	beq.s	.pl
	move.w	8000(a3),d3
	or.w	16000(a3),d3
	or.w	24000(a3),d3
	not.w	d3
	eor.w	d3,d2
.pl:	cmp.w	(a6),d2
	bne.w	.bad
	move.w	8000(a3),d2
	cmp.w	2(a6),d2
	bne.w	.bad
	move.w	16000(a3),d2
	cmp.w	4(a6),d2
	bne.w	.bad
	move.w	24000(a3),d2
	cmp.w	6(a6),d2
	bne.w	.bad
	move.l	a0,d2				; (2) (a row with its source)
	beq.s	.cn2
	btst	d4,d5
	bne.s	.cn2
	move.w	(a0),d2
	cmp.w	(a3),d2
	bne.s	.bad2
	move.w	BB_PS(a0),d2
	cmp.w	8000(a3),d2
	bne.s	.bad2
	move.w	(a5),d2
	cmp.w	16000(a3),d2
	bne.s	.bad2
	move.w	BB_PS(a5),d2
	cmp.w	24000(a3),d2
	bne.s	.bad2
.cn2:	addq.l	#2,a0
	addq.l	#2,a5
	addq.l	#2,a3
	addq.l	#2,a4
	addq.l	#8,a6
	addq.w	#1,d4
	cmpi.w	#20,d4
	bne.w	.c2
	movea.l	(sp)+,a4
	addq.l	#4,a2
	lea	40(a1),a1
	dbf	d1,.r2
	rts
.bad2:	move.w	#21,(crash_kind).l
	bra.s	.stop
.bad:	move.w	#20,(crash_kind).l
.stop:	movem.l	d0-d7/a0-a7,(crash_regs).l
	bra.w	halt
	endc

dm_ca:		ds.b	4+2*(3*10+1)		; a row's marks and their runs: the buffer's columns,
dm_cb:		ds.b	4+2*(3*10+1)		; the stage's
dm_ps:		dc.l	0			; the stage's bytes a plane (ST_BAND's)
dm_lo:		dc.l	$80000			; the lowest source ST_BAND was given: the stage's start
dm_valid:	dc.b	0,0			; ne: the buffer holds what its tables say
dm_armed:	dc.b	0			; ne: ST_BEGIN since the last swap
	even
dm_bs:		dcb.b	DM_BAND*DM_BANDS,0	; each ST_BAND call's as the ST's screen shows (in the kernel: ST_INVAL
						; clears them at every page)
		even
dm_bi:		dc.w	0			; this update's ST_BAND calls so far (x 8)
