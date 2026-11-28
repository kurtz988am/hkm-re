; st_xram.s - what a 1040's extra memory carries (user 2026-11-19, the speed plan: "Please go by this plan": the
; 1040 picture cache). Assembled at XRAM_AT by atari/build_st.py --game, its bytes in the game's image where the
; ST's screen will be (src/samples.i st_screen: zeros), copied up by the kernel at its start on a machine with 1 MB
; or more (boot2.s: xr_on), before that screen is cleared.
;
; xr_bob, from st_bob.i bob_go (its registers as ST_BOB has them): a whole picture in a fight's update (its first
; word's mask all ones, the extra word's none, nothing static drawn, the tables armed, within the row) drawn from a
; cache of pictures already shifted: each entry a picture at a shift, its rows' columns as five words (the mask's
; inverse, then the four planes already masked): a column is (what was there AND the inverse) OR the plane, no
; shift, no carry (about 160 cycles against 300). The row as bob_go draws it, its tables' marks the same: over the
; stage's words where the row has its source there and nothing else was drawn on it this update, else over the
; buffer after what was to put back under it (dm_flush_row). Returns Z set if drawn, else (not a picture it takes:
; Z clear) the kernel draws it as before. Every register kept.
; The cache: XR_IDX entries (the picture's plane 0 and mask, its words a row and rows, its shift: its key), their
; columns in a ring from xr_pool to POOL_END (a new one's place taken from whatever was there). Emptied after any
; disk read (the kernel's fd_count: a fighter's frames loaded or mirrored in place) and never given a picture in the
; disk buffer (TL_MFMBUF: pack.i mir_pick mirrors a frame there in turn with others). In a fight with the joystick
; moving, 83% of pictures were found (a simulation of the draws logged in Hatari, 2026-11-19).

XR_IDX		equ	64
XI_PIC		equ	0			; the picture's plane 0 (0: an empty entry)
XI_MASK		equ	4
XI_W		equ	8			; words a row (the extra one with them)
XI_H		equ	10			; rows
XI_SH		equ	12			; the shift
XI_DATA		equ	14			; its columns
XI_SIZE		equ	18			; their bytes
XI_LEN		equ	22
DB_M		equ	0			; (st_dirty.i's tables: a row's longs)
BB_PS		equ	12000			; (the stage's planes apart: st_bob.i)
; the registers saved at entry (movem.l d0-d7/a0-a6): their places
S_D0		equ	0
S_D1		equ	4
XR_UP		equ	4+14*4+4+4+12		; (from xr_make's stack, its a0 pushed, to them: its 14 registers,
						; the returns to xr_find and xr_bob, xr_bob's d0-d1/a2)

	ifnd	WIDE_PIX			; (the m5 test's build: none of the game's places; never run there)
WIDE_PIX	equ	0
VIEW_X		equ	0
FX_PAR		equ	0
PAR_NOW		equ	0
FLAT_BAND	equ	0
SKY_STATE	equ	0
SKY_DIM		equ	0
SKY_HAVE	equ	0
SKY_AT		equ	0
VBL_COUNT	equ	0
DM_M		equ	0
DM_BUF		equ	0
ALT_AT		equ	0
DB_SLOT		equ	0
DM_SLOT		equ	10
DM_SLOTS	equ	4
SCR_PLAIN	equ	0
DB_ALT		equ	0
DM_VALID	equ	0
FX_FINE		equ	0
DB_BK		equ	0
DM_BAND		equ	12
DM_BANDS	equ	8
DM_BS		equ	0
SKY_ROWS	equ	0
FINE_AT		equ	0
KERNEL_AT	equ	0
	endc

	org	XRAM_AT
	bra.w	xr_bob				; (st_bob.i bob_go)
	bra.w	xr_patch			; (ST_XPATCH, src/st_abi.i)
	bra.w	xr_sky				; (ST_XSKY)
	bra.w	xr_stage			; (ST_XSTAGE)
	bra.w	xr_rider			; (ST_XRIDER)
	bra.w	xr_xride			; (ST_XRIDE)

xr_bob:	movem.l	d0-d7/a0-a6,-(sp)
	cmpi.w	#-1,d3				; a whole picture in a fight's update, nothing static
	bne.w	.no
	tst.w	d2
	bne.w	.no
	cmpi.w	#2,d6
	bcs.w	.no
	tst.b	(DM_STATIC).l
	bne.w	.no
	tst.b	(DM_ARMED).l
	beq.w	.no
	cmpi.l	#$1f40,d1			; (a fighter's packed frame: not a sheet's picture, ST_BLITB)
	beq.w	.no
	cmpa.l	#TL_MFMBUF,a6			; (not one flipped into the disk buffer)
	bcs.s	.p1
	cmpa.l	#TL_MFMBUF+TL_MFMLEN,a6
	bcs.w	.no
.p1:	movea.l	a4,a0
	jsr	(DM_LOCATE).l			; a2: the buffer's tables, d0: the column, d1: the row
	move.w	d0,d4
	add.w	d6,d4
	cmpi.w	#20,d4
	bhi.w	.no				; (past the row's end: the kernel's way)
	movem.l	d0-d1/a2,-(sp)
	bsr.w	xr_find				; a0: its entry, found or made
	movem.l	(sp)+,d0-d1/a2
	movea.l	XI_DATA(a0),a0			; a0: its columns
	moveq	#1,d2
	lsl.l	d6,d2
	subq.l	#1,d2
	lsl.l	d0,d2				; d2: its columns in the tables
	move.w	d1,d5
	add.w	d7,d5				; (its rows' end)
	cmp.w	DB_RNG(a2),d1			; (the rows with something to put back next time)
	bge.s	.r0
	move.w	d1,DB_RNG(a2)
.r0:	cmp.w	DB_RNG+2(a2),d5
	ble.s	.r1
	move.w	d5,DB_RNG+2(a2)
.r1:	tst.b	DB_SMD(a2)
	beq.s	.sm
	movem.l	d0-d2/a0/a2,-(sp)
	jsr	(DM_SM).l
	movem.l	(sp)+,d0-d2/a0/a2
.sm:	lsl.w	#2,d1
	adda.w	d1,a2				; a2: the tables' row
	add.w	d0,d0
	movea.w	d0,a5				; a5: the column's bytes in a buffer's row
	move.w	d0,d5
	addi.w	#BB_PS,d5			; d5: in the stage's, from plane 0's row to plane 1's word
	movea.l	a4,a1				; a1: the screen
	moveq	#40,d0
	sub.w	d6,d0
	sub.w	d6,d0
	movea.w	d0,a6				; a6: from a row's end to the next
	move.w	d6,d3
	subq.w	#1,d3				; d3: columns less 1
	move.w	d7,d4
	subq.w	#1,d4				; d4: rows less 1
.row:	move.l	DB_N(a2),d6			; (as bob_go .frowr: drawn here this update, what stays)
	or.l	DB_ST(a2),d6
	or.l	d2,DB_M(a2)
	or.l	d2,DB_N(a2)
	and.l	d2,d6
	bne.s	.buf
	move.l	DB_SRC(a2),d6
	beq.s	.buf
	move.l	d2,d1
	not.l	d1
	and.l	d1,DB_R(a2)			; (what was to put back here: this row does)
	movea.l	d6,a3
	adda.w	d5,a3				; a3: the stage's plane 1 at the row's first column
	move.w	d3,d0
.sc:	move.w	(a0)+,d7			; the stage's words, the picture over them
	move.w	-BB_PS(a3),d1
	and.w	d7,d1
	or.w	(a0)+,d1
	move.w	d1,(a1)
	move.w	(a3)+,d1
	and.w	d7,d1
	or.w	(a0)+,d1
	move.w	d1,8000(a1)
	move.w	BB_PS-2(a3),d1
	and.w	d7,d1
	or.w	(a0)+,d1
	move.w	d1,16000(a1)
	move.w	2*BB_PS-2(a3),d1
	and.w	d7,d1
	or.w	(a0)+,d1
	move.w	d1,24000(a1)
	addq.l	#2,a1
	dbf	d0,.sc
	bra.s	.next
.buf:	move.l	DB_R(a2),d6			; over the buffer: what is to put back under it, first
	and.l	d2,d6
	beq.s	.bb
	movem.l	d0/a2-a3,-(sp)
	move.l	d6,d0
	movea.l	a1,a3
	suba.w	a5,a3
	jsr	(DM_FLUSH_ROW).l
	movem.l	(sp)+,d0/a2-a3
.bb:	move.w	d3,d0
.bc:	move.w	(a0)+,d7
	move.w	(a1),d1
	and.w	d7,d1
	or.w	(a0)+,d1
	move.w	d1,(a1)
	move.w	8000(a1),d1
	and.w	d7,d1
	or.w	(a0)+,d1
	move.w	d1,8000(a1)
	move.w	16000(a1),d1
	and.w	d7,d1
	or.w	(a0)+,d1
	move.w	d1,16000(a1)
	move.w	24000(a1),d1
	and.w	d7,d1
	or.w	(a0)+,d1
	move.w	d1,24000(a1)
	addq.l	#2,a1
	dbf	d0,.bc
.next:	adda.w	a6,a1
	addq.l	#4,a2
	dbf	d4,.row
	movem.l	(sp)+,d0-d7/a0-a6
	ori.b	#4,ccr				; (Z: drawn)
	rts
.no:	movem.l	(sp)+,d0-d7/a0-a6
	andi.b	#$fb,ccr			; (Z clear)
	rts

; The entry for a6 (plane 0), a5 (mask), d6 words a row, d7 rows, the shift (bob_x's low 4 bits): found, or made
; (its columns shifted now from the picture: the registers saved at xr_bob's entry give its bytes a row, S_D0, and
; from a plane to the next, S_D1). a0: the entry. Uses d0-d1, a2.
xr_find:
	move.l	(FD_COUNT).l,d0			; (a disk read since: all gone)
	cmp.l	xr_rd(pc),d0
	beq.s	.f
	move.l	d0,xr_rd
	lea	xr_idx(pc),a0
	moveq	#XR_IDX-1,d1
.cl:	clr.l	(a0)
	lea	XI_LEN(a0),a0
	dbf	d1,.cl
	move.l	#xr_pool,xr_ring
.f:	move.w	(BOB_X).l,d0
	andi.w	#15,d0
	lea	xr_idx(pc),a0
	moveq	#XR_IDX-1,d1
.fi:	cmpa.l	(a0),a6
	bne.s	.fn
	cmpa.l	XI_MASK(a0),a5
	bne.s	.fn
	cmp.w	XI_W(a0),d6
	bne.s	.fn
	cmp.w	XI_H(a0),d7
	bne.s	.fn
	cmp.w	XI_SH(a0),d0
	beq.s	.r
.fn:	lea	XI_LEN(a0),a0
	dbf	d1,.fi
	bsr.s	xr_make
.r:	rts

; a new entry (a0 back): its place in the ring, the entries it overlaps emptied, its columns made
xr_make:
	movem.l	d0-d7/a1-a6,-(sp)
	move.w	d0,d5				; d5: the shift
	move.w	d6,d1
	mulu.w	d7,d1
	mulu.w	#10,d1				; d1: its bytes
	movea.l	xr_ring(pc),a1
	lea	(a1,d1.l),a2
	cmpa.l	#POOL_END,a2
	bls.s	.in
	lea	xr_pool,a1			; (round to the ring's start)
	lea	(a1,d1.l),a2
.in:	lea	xr_idx(pc),a0			; the entries under it: emptied
	moveq	#XR_IDX-1,d2
.ov:	tst.l	(a0)
	beq.s	.ovn
	movea.l	XI_DATA(a0),a3
	cmpa.l	a2,a3
	bcc.s	.ovn
	adda.l	XI_SIZE(a0),a3
	cmpa.l	a1,a3
	bls.s	.ovn
	clr.l	(a0)
.ovn:	lea	XI_LEN(a0),a0
	dbf	d2,.ov
	move.l	a2,xr_ring
	move.w	xr_next(pc),d2			; its entry: the next in turn
	addq.w	#1,xr_next
	andi.w	#XR_IDX-1,xr_next
	mulu.w	#XI_LEN,d2
	lea	xr_idx(pc),a0
	adda.w	d2,a0
	move.l	a6,(a0)
	move.l	a5,XI_MASK(a0)
	move.w	d6,XI_W(a0)
	move.w	d7,XI_H(a0)
	move.w	d5,XI_SH(a0)
	move.l	a1,XI_DATA(a0)
	move.l	d1,XI_SIZE(a0)
	move.l	a0,-(sp)
; its columns: each row's d6 words shifted right by the shift (a word gets the bits of the one before it: the
; mask's first word nothing, its extra one none), five words a column: the mask's inverse, the planes masked
	move.l	XR_UP+S_D1(sp),d1		; (xr_bob's saved d1: a plane to the next)
	movea.l	a5,a2
	movea.l	a6,a3
	lea	(a3,d1.l),a4
	lea	(a4,d1.l),a5
	lea	(a5,d1.l),a6
	move.l	XR_UP+S_D0(sp),d1		; its bytes a row
	sub.w	d6,d1
	sub.w	d6,d1
	move.w	d1,-(sp)			; (the rows' modulo: 4(sp))
	move.w	d6,d1
	subq.w	#2,d1
	move.w	d1,-(sp)			; (the columns before the extra one, less 1: 2(sp))
	move.w	d7,-(sp)			; (rows left: (sp))
	moveq	#0,d0
	move.w	d5,d0				; d0: the shift
.mr:	moveq	#0,d2
	moveq	#0,d3
	moveq	#0,d4
	moveq	#0,d5
	moveq	#0,d1
	swap	d0
	move.w	2(sp),d0			; (its high word the columns' count: lsr.l takes the low 6 bits)
	swap	d0
.mc:	swap	d2
	move.w	(a2)+,d2
	bsr.s	.col
	subi.l	#$10000,d0
	bcc.s	.mc
	swap	d2				; the extra word: its mask none
	clr.w	d2
	addq.l	#2,a2
	bsr.s	.col
	move.w	4(sp),d7
	adda.w	d7,a2
	adda.w	d7,a3
	adda.w	d7,a4
	adda.w	d7,a5
	adda.w	d7,a6
	subq.w	#1,(sp)
	bne.s	.mr
	addq.l	#6,sp
	movea.l	(sp)+,a0
	movem.l	(sp)+,d0-d7/a1-a6
	rts
; a column: d2 = the mask's word before and this one; the planes' in d3, d4, d5, d1 (each its word before)
.col:	move.l	d2,d7
	lsr.l	d0,d7				; d7.w: the mask here
	move.w	d7,d6
	not.w	d6
	move.w	d6,(a1)+
	swap	d3
	move.w	(a3)+,d3
	move.l	d3,d6
	lsr.l	d0,d6
	and.w	d7,d6
	move.w	d6,(a1)+
	swap	d4
	move.w	(a4)+,d4
	move.l	d4,d6
	lsr.l	d0,d6
	and.w	d7,d6
	move.w	d6,(a1)+
	swap	d5
	move.w	(a5)+,d5
	move.l	d5,d6
	lsr.l	d0,d6
	and.w	d7,d6
	move.w	d6,(a1)+
	swap	d1
	move.w	(a6)+,d1
	move.l	d1,d6
	lsr.l	d0,d6
	and.w	d7,d6
	move.w	d6,(a1)+
	rts

; ---- A 1040's stage animations, clouds and fliers (user 2026-11-19, the speed plan's step 3) ----
; The stage's rows are the screen's (the ST's view has no rows of its own but the shake's, which makes everything
; whole: src/wide.i stage_restore): a change to the stage's pixels shows where a buffer's row has its source in
; that row of the stage (DB_SRC). A clean copy of the sky's rows (XS_CLEAN: the stage and its animations, no clouds)
; is what a cloud is drawn over and what its old place is put back from.
ALT_ROWS	equ	120			; (boot2.s: the sky's plane 0 for the screen, ST_ALT's rows)
CL_PS		equ	BB_PS			; (the clean copy: the stage's layout, its 48,000 bytes at the cache's
XS_CLEAN	equ	POOL_END		; pool's end, below ST_FINE's copies; all of its rows: a rider's too)
DM_FULL		equ	$000fffff

; xr_patch (ST_XPATCH; src/stage_anim.i: a patch's new frame, the rider moved): a0 = the first word changed in the
; stage's plane 0, d0 = words a row, d1 = rows. Noted for xr_sky (a cloud over it drawn again), its sky rows into
; the clean copy, then shown (xr_show). All registers kept.
xr_patch:
	movem.l	d0-d7/a0-a6,-(sp)
	tst.b	(DM_ARMED).l			; (a fight's update only)
	beq.s	.out
	bsr.w	xr_fine
	movem.l	(sp),d0-d7/a0-a6
	bsr.w	xr_rect
	bne.s	.out
	bsr.w	xr_clean
	bsr.w	xr_repaint
	bsr.w	xr_show
.out:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; d0-d3 as xr_show's (a patch's new frame, the rider: the stage there as the clean copy): each object drawn there
; drawn again within it at once, in their order, at its place as drawn (user 2026-11-19, of clouds disappearing:
; one under a change waited for its whole drawing, a big one's past the update's spare time for seconds; a cross's
; glint left a hole in it). d0-d3 kept; d4-d7, a0-a6 lost.
xr_repaint:
	movem.l	d0-d3,-(sp)
	move.w	d3,(xp_c0).l
	add.w	d0,d3
	subq.w	#1,d3
	move.w	d3,(xp_c1).l
	move.w	d2,(xp_r0).l
	add.w	d1,d2
	move.w	d2,(xp_r1).l
	lea	xs_obj(pc),a3
	move.w	xs_n(pc),d7
	subq.w	#1,d7
	bmi.s	.r
.o:	move.w	XO_PC0(a3),d0			; (drawn, and meeting it)
	cmp.w	XO_PC1(a3),d0
	bgt.s	.n
	cmp.w	(xp_c1).l,d0
	bgt.s	.n
	move.w	XO_PC1(a3),d0
	cmp.w	(xp_c0).l,d0
	blt.s	.n
	movea.l	XO_REC(a3),a4
	move.w	OB_ROW(a4),d0
	cmp.w	(xp_r1).l,d0
	bge.s	.n
	add.w	OB_H(a4),d0
	cmp.w	(xp_r0).l,d0
	ble.s	.n
	lea	xs_tmp(pc),a0			; (as drawn: its place, frame and columns as the new ones)
	movea.l	a3,a1
	moveq	#XO_LEN/2-1,d0
.c:	move.w	(a1)+,(a0)+
	dbf	d0,.c
	lea	xs_tmp(pc),a0
	move.l	XO_PX(a3),XO_NX(a0)
	move.l	XO_PC0(a3),XO_NC0(a0)
	movem.l	d7/a3,-(sp)
	movea.l	a0,a3
	bsr.w	xs_paint
	movem.l	(sp)+,d7/a3
.n:	lea	XO_LEN(a3),a3
	dbf	d7,.o
.r:	clr.w	(xp_c0).l			; (the clip open again)
	move.w	#29,(xp_c1).l
	clr.w	(xp_r0).l
	move.w	#200,(xp_r1).l
	movem.l	(sp)+,d0-d3
	rts

; a0 = a word in the stage's plane 0: d2 = its row, d3 = its column, Z set; Z clear: not in the stage's plane 0.
xr_rect:
	move.l	a0,d2
	subi.l	#WIDE_PIX,d2
	cmpi.l	#BB_PS,d2
	bcc.s	.no
	divu	#60,d2
	move.l	d2,d3
	clr.w	d3
	swap	d3
	lsr.w	#1,d3
	andi.l	#$ffff,d2
	ori.b	#4,ccr
	rts
.no:	andi.b	#$fb,ccr
	rts

; d0 = words, d1 = rows, d2 = first row, d3 = first column (the stage's): under the sky its plane 0 for the screen
; made again (xr_alt), then marked in both of the game's buffers (xr_mk). d0-d3 kept; d4-d7, a0-a5 lost.
xr_show:
	bsr.w	xr_alt
	bsr.w	xr_phase
	movea.l	#DM_M,a2
	move.l	#DM_BUF,(xm_oth).l		; (from its tables to the other's)
	btst	#7,($406).w			; (the back buffer, $404: $78000's tables the second)
	beq.s	.b0
	lea	DM_BUF(a2),a2
	neg.l	(xm_oth).l
.b0:	moveq	#1,d4
	bsr.s	xr_mk				; the one about to be shown
	movea.l	#DM_M,a2
	moveq	#0,d5
	btst	#7,($406).w
	bne.s	.b1
	lea	DM_BUF(a2),a2
	moveq	#1,d5
.b1:	lea	(DM_VALID).l,a3			; the other, if its content is known
	tst.b	(a3,d5.w)
	bne.s	.b2
	rts
.b2:	moveq	#0,d4

; a2 = a buffer's tables, d4 = ne: the one about to be shown (this update's, before its swap), d0-d3 as xr_show's.
; Each row whose source is that row of the stage's plane 0 (the window's column from its offset): the columns
; the change covers there. The buffer about to be shown: from the stage at its swap (stale and marked) where it
; holds nothing of its own (drawn this update, or a thing that stays), else stale from its next update on (DB_N:
; a thing that stays then drawn again, st_dirty.i st_begin); the other: stale. d0-d3 kept; d5-d7, a3-a5 lost.
xr_mk:
	movem.l	d0-d3,-(sp)
	tst.w	d4
	beq.s	.n0
	tst.b	DB_SMD(a2)			; (the things that stay's columns, DB_ST, made again first)
	beq.s	.n0
	movem.l	d0-d2/a0-a1,-(sp)
	jsr	(DM_SM).l
	movem.l	(sp)+,d0-d2/a0-a1
.n0:	lea	DB_SLOT(a2),a6			; (xm_ce: the rows down to which a thing that stays covers, xr_cov)
	moveq	#DM_SLOTS-1,d5
	moveq	#0,d7
.ce:	tst.b	(a6)
	beq.s	.cn
	tst.b	1(a6)
	beq.s	.cn
	move.w	2(a6),d0
	add.w	4(a6),d0
	cmp.w	d0,d7
	bge.s	.cn
	move.w	d0,d7
.cn:	lea	DM_SLOT(a6),a6
	dbf	d5,.ce
	move.w	d7,(xm_ce).l
	movem.l	(sp),d0-d3
	move.w	d1,d7
	subq.w	#1,d7
	bmi.w	.r
	move.w	d2,d5
	lsl.w	#2,d5
	lea	(a2,d5.w),a3			; a3: the first row's longs
	move.w	d2,d5
	mulu	#60,d5
	movea.l	#WIDE_PIX,a4
	adda.l	d5,a4				; a4: the stage's row (plane 0, column 0)
	movea.w	d2,a5				; a5: the row
	moveq	#1,d6
	lsl.l	d0,d6
	subq.l	#1,d6				; d6: its columns from bit 0
.row:	cmpa.w	#200,a5
	bcc.w	.r
	move.l	DB_SRC(a3),d5
	sub.l	a4,d5				; the row's source from the stage's row: its window's column x 2
	cmpi.l	#60,d5
	bcs.s	.p0
	tst.b	(xs_phok).l			; (none; or a shifted copy's, F4: kept by xr_phase, a word of it
	beq.w	.nx				; the stage's and the next one's: one column more on the left)
	subi.l	#FINE_AT-WIDE_PIX,d5
	bmi.w	.nx
.pm:	cmpi.l	#4*BB_PS,d5
	bcs.s	.pq
	subi.l	#4*BB_PS,d5
	bra.s	.pm
.pq:	cmpi.l	#60,d5
	bcc.w	.nx
	lsr.w	#1,d5
	move.w	d3,d1
	subq.w	#1,d1
	sub.w	d5,d1
	move.l	d6,d0
	add.l	d0,d0
	addq.l	#1,d0
	bra.s	.p1
.p0:	lsr.w	#1,d5
	move.w	d3,d1
	sub.w	d5,d1				; d1: the change's first column on the screen
	move.l	d6,d0
.p1:	tst.w	d1
	bmi.s	.lf
	cmpi.w	#20,d1
	bge.w	.nx
	lsl.l	d1,d0
	bra.s	.cm
.lf:	neg.w	d1
	lsr.l	d1,d0
.cm:	andi.l	#DM_FULL,d0
	beq.s	.nx
	cmpa.w	(xm_ce).l,a5
	bcc.s	.nc
	bsr.w	xr_cov
	beq.s	.nx
.nc:
	tst.w	d4
	bne.s	.back
	or.l	d0,DB_R(a3)
	bra.s	.nx
.back:	move.l	(xm_oth).l,d1			; where the ST's screen shows the stage (neither buffer's marks,
	move.l	(a3,d1.l),d1			; nothing that stays): copied there now, the buffer stale there
	or.l	DB_M(a3),d1			; (else the swaps would copy it, twice: measured 2026-11-19, the
	or.l	DB_ST(a3),d1			; next update's time)
	not.l	d1
	and.l	d0,d1
	beq.s	.hd
	bsr.w	xr_direct
	or.l	d1,DB_R(a3)
	eor.l	d1,d0
	beq.s	.nx
.hd:	move.l	DB_R(a3),d1			; what the buffer holds of its own there
	not.l	d1
	and.l	DB_M(a3),d1
	or.l	DB_ST(a3),d1
	move.l	d1,d2
	and.l	d0,d2				; d2: from its next update on
	not.l	d1
	and.l	d1,d0				; d0: from the stage at the swap
	or.l	d0,DB_R(a3)
	or.l	d0,DB_M(a3)
	tst.l	d2
	beq.s	.nx
	or.l	d2,DB_N(a3)
	move.w	a5,d1				; (the rows DB_N has marks in)
	cmp.w	DB_RNG(a2),d1
	bge.s	.g0
	move.w	d1,DB_RNG(a2)
.g0:	addq.w	#1,d1
	cmp.w	DB_RNG+2(a2),d1
	ble.s	.nx
	move.w	d1,DB_RNG+2(a2)
.nx:	lea	60(a4),a4
	addq.l	#4,a3
	addq.w	#1,a5
	dbf	d7,.row
.r:	movem.l	(sp)+,d0-d3
	rts

; d1 = columns of the row a5 (a3: its longs in the tables of the buffer about to be shown, whose source is the
; ST's screen's) where the ST's screen shows the stage: copied there from the stage (plane 0 under the sky the
; row's DB_ALT). All registers kept.
xr_direct:
	movem.l	d0-d1/a0-a2/a6,-(sp)
	movea.l	DB_SRC(a3),a0			; a0: the row's column 0 in the stage
	movea.l	DB_ALT(a3),a1			; a1: its plane 0 for the screen
	move.l	a1,d0
	bne.s	.a
	movea.l	a0,a1
.a:	movea.l	(SCR_PLAIN).l,a2
	move.w	a5,d0
	mulu	#160,d0
	adda.l	d0,a2				; a2: the ST's row
.c:	moveq	#15,d0				; (four columns at a time where none is to copy)
	and.b	d1,d0
	bne.s	.one
	lsr.l	#4,d1
	addq.l	#8,a0
	addq.l	#8,a1
	lea	32(a2),a2
	bra.s	.c
.one:	lsr.l	#1,d1
	bcc.s	.n
	move.w	(a1),(a2)
	lea	BB_PS(a0),a6
	move.w	(a6),2(a2)
	move.w	BB_PS(a6),4(a2)
	move.w	2*BB_PS(a6),6(a2)
	tst.l	d1
	beq.s	.x
.n:	addq.l	#2,a0
	addq.l	#2,a1
	addq.l	#8,a2
	bra.s	.one
.x:	movem.l	(sp)+,d0-d1/a0-a2/a6
	rts

; d0 = columns of the row a5 (a2: its buffer's tables): less those under a thing that stays and covers its whole
; rectangle (a HUD box: nothing under it shows; else, a cloud passing behind one, the box drawn again each time in
; both buffers: measured 2026-11-19, more than the clouds themselves); eq: none left. d1-d2, a6 lost.
xr_cov:
	lea	DB_SLOT(a2),a6
	moveq	#DM_SLOTS-1,d2
.s:	tst.b	(a6)
	beq.s	.n
	tst.b	1(a6)
	beq.s	.n
	move.w	a5,d1
	sub.w	2(a6),d1
	bcs.s	.n
	cmp.w	4(a6),d1
	bcc.s	.n
	move.l	6(a6),d1
	not.l	d1
	and.l	d1,d0
.n:	lea	DM_SLOT(a6),a6
	dbf	d2,.s
	tst.l	d0
	rts

; d0-d3 as xr_show's: the rows under the sky (ALT_ROWS) of the stage's plane 0 for the screen (boot2.s
; st_skyplane: the bit turned where the three other planes are clear) made again there. d0-d3 kept; d4-d7, a0-a2
; lost.
xr_alt:
	movem.l	d0-d3,-(sp)
	move.w	#ALT_ROWS,d7
	bsr.w	xr_rows				; d4: rows less 1 (mi: none), d5: the first word's offset, d6: a row's rest
	bmi.s	.r
	movea.l	#WIDE_PIX,a0
	adda.l	d5,a0
	movea.l	#ALT_AT,a1
	adda.l	d5,a1
	lea	2*BB_PS(a0),a2
	subq.w	#1,d0
.row:	move.w	d0,d7
.w:	move.w	BB_PS(a0),d1
	or.w	(a2)+,d1
	or.w	BB_PS-2(a2),d1
	not.w	d1
	move.w	(a0)+,d2
	eor.w	d2,d1
	move.w	d1,(a1)+
	dbf	d7,.w
	adda.w	d6,a0
	adda.w	d6,a1
	adda.w	d6,a2
	dbf	d4,.row
.r:	movem.l	(sp)+,d0-d3
	rts

; d0-d3 as xr_show's: with the 4-pixel camera steps on (F4: src/wide.i fx_fine; xs_phok) the stage's three copies
; 4, 8 and 12 pixels on (FINE_AT: boot2.s st_phases, a word the stage's and the next one's shifted) and their sky
; planes (ALT_AT + ALT_STRIDE each: st_skyplane) made again from the stage there: one column more on the left
; (user 2026-11-19: "clouds disappearing for several frames and then reappearing: what was especially true when
; enabling smooth scrolling by pressing F4": the copies, made at the stage's load, had none; a band in a copy
; showed neither its clouds nor its animations). d0-d3 kept; d4-d7, a0-a4 lost.
ALT_STRIDE	equ	ALT_ROWS*60
xr_phase:
	tst.b	(xs_phok).l
	beq.w	.r0
	movem.l	d0-d3,-(sp)
	move.w	d3,d4				; d4: the first column (one more on the left)
	subq.w	#1,d4
	bpl.s	.c0
	moveq	#0,d4
.c0:	move.w	d3,d5				; d5: words less 1
	add.w	d0,d5
	subq.w	#1,d5
	cmpi.w	#29,d5
	ble.s	.c1
	moveq	#29,d5
.c1:	sub.w	d4,d5
	bmi.w	.r
	move.w	d2,d6				; d6: rows less 1
	add.w	d1,d6
	cmpi.w	#200,d6
	bls.s	.h
	move.w	#200,d6
.h:	sub.w	d2,d6
	subq.w	#1,d6
	bmi.w	.r
	move.w	d2,d7
	mulu	#60,d7
	add.w	d4,d7
	add.w	d4,d7
	move.l	d7,(xph_off).l			; (the first word's offset in a plane)
	moveq	#60-2,d4
	sub.w	d5,d4
	sub.w	d5,d4				; d4: from a row's last word to the next row's first
	movea.l	#WIDE_PIX,a2
	adda.l	d7,a2
	movea.l	#FINE_AT,a3
	adda.l	d7,a3
	moveq	#4,d1				; d1: the shift (the copies one after the other, a plane after another)
.ph:	movea.l	a2,a4
	moveq	#4-1,d3
.pl:	movea.l	a4,a0
	movea.l	a3,a1
	move.w	d6,d2
.row:	move.w	d5,d0
.w:	move.l	(a0),d7
	addq.l	#2,a0
	lsl.l	d1,d7
	swap	d7
	move.w	d7,(a1)+
	dbf	d0,.w
	adda.w	d4,a0
	adda.w	d4,a1
	dbf	d2,.row
	adda.l	#BB_PS,a4
	adda.l	#BB_PS,a3
	dbf	d3,.pl
	addq.w	#4,d1
	cmpi.w	#16,d1
	bne.s	.ph
	move.w	2*4+2(sp),d2			; their sky planes: the rows under ALT_ROWS
	move.w	d2,d6
	add.w	4+2(sp),d6
	cmpi.w	#ALT_ROWS,d6
	bls.s	.ah
	move.w	#ALT_ROWS,d6
.ah:	sub.w	d2,d6
	subq.w	#1,d6
	bmi.s	.r
	movea.l	#FINE_AT,a4
	adda.l	(xph_off).l,a4
	movea.l	#ALT_AT+ALT_STRIDE,a3
	adda.l	(xph_off).l,a3
	moveq	#3-1,d3
.ap:	movea.l	a4,a0
	movea.l	a3,a1
	lea	2*BB_PS(a0),a2
	move.w	d6,d2
.ar:	move.w	d5,d0
.aw:	move.w	BB_PS(a0),d7
	or.w	(a2)+,d7
	or.w	BB_PS-2(a2),d7
	not.w	d7
	move.w	(a0)+,d1
	eor.w	d1,d7
	move.w	d7,(a1)+
	dbf	d0,.aw
	adda.w	d4,a0
	adda.w	d4,a1
	adda.w	d4,a2
	dbf	d2,.ar
	adda.l	#4*BB_PS,a4
	adda.l	#ALT_STRIDE,a3
	dbf	d3,.ap
.r:	movem.l	(sp)+,d0-d3
.r0:	rts

; At an armed entry (xr_patch, xr_sky): the 4-pixel steps' state. Off: the copies not kept (xs_phok off: they go
; stale). On, not kept: made again whole from the stage (boot2.s ST_PHASES, ST_SKYPLANE: about 18 frames, once,
; when F4 is pressed or a stage loaded with it on), the screens' content forgotten (ST_INVAL: copied whole at the
; next update), then kept. d0-d1, a0 lost.
xr_fine:
	tst.b	(FX_FINE).l
	bne.s	.on
	sf	(xs_phok).l
	rts
.on:	tst.b	(xs_phok).l
	bne.s	.r
	bsr.s	xr_regen
	movea.l	#DM_M+DB_BK,a0			; every band copied again whole by the next updates (each buffer's
	moveq	#DM_BAND*DM_BANDS/2-1,d0	; records of its bands, and the ST's screen's), from the copies made
.b0:	move.w	#-1,(a0)+			; again: not ST_INVAL, which ended this update's marks (its swap a
	dbf	d0,.b0				; whole copy of the game's front screen, which a fight does not keep
	movea.l	#DM_M+DM_BUF+DB_BK,a0		; whole: corrupted frames; user 2026-11-19, smooth scrolling on)
	moveq	#DM_BAND*DM_BANDS/2-1,d0
.b1:	move.w	#-1,(a0)+
	dbf	d0,.b1
	movea.l	#DM_BS,a0
	moveq	#DM_BAND*DM_BANDS/2-1,d0
.b2:	move.w	#-1,(a0)+
	dbf	d0,.b2
.r:	rts

; The shifted copies and their sky planes made again whole from the stage (boot2.s ST_PHASES, ST_SKYPLANE: about 18
; frames), kept from now on. d0, a0 lost.
xr_regen:
	movea.l	#WIDE_PIX,a0
	jsr	(KERNEL_AT+$6c).l		; (ST_PHASES)
	move.w	(SKY_ROWS).l,d0
	beq.s	.ns
	jsr	(KERNEL_AT+$70).l		; (ST_SKYPLANE)
.ns:	st	(xs_phok).l
	rts

; d0-d3 as xr_show's, d7 = the rows' limit: d4 = their rows above it less 1 (mi: none), d5 = the first word's offset
; in a plane, d6 = from a row's last word to the next row's first (bytes).
xr_rows:
	move.w	d2,d4
	add.w	d1,d4
	cmp.w	d7,d4
	bls.s	.a
	move.w	d7,d4
.a:	sub.w	d2,d4
	subq.w	#1,d4
	move.w	d2,d5
	mulu	#60,d5
	add.w	d3,d5
	add.w	d3,d5
	moveq	#60,d6
	sub.w	d0,d6
	sub.w	d0,d6
	tst.w	d4
	rts

; d0-d3 as xr_show's: their rows from the stage into the clean copy. d0-d3 kept; d4-d7, a0-a3 lost.
xr_clean:
	movem.l	d0-d3,-(sp)
	move.w	#200,d7
	bsr.s	xr_rows
	bmi.s	.r
	subq.w	#1,d0
	movea.l	#WIDE_PIX,a2
	adda.l	d5,a2
	movea.l	#XS_CLEAN,a3
	adda.l	d5,a3
	moveq	#4-1,d3
.pl:	movea.l	a2,a0
	movea.l	a3,a1
	move.w	d4,d2
.row:	move.w	d0,d7
.w:	move.w	(a0)+,(a1)+
	dbf	d7,.w
	adda.w	d6,a0
	adda.w	d6,a1
	dbf	d2,.row
	adda.l	#BB_PS,a2
	adda.l	#CL_PS,a3
	dbf	d3,.pl
.r:	movem.l	(sp)+,d0-d3
	rts

; d0-d3 as xr_show's: noted (xs_tl, for xr_sky: a cloud or flier drawn there is drawn again over the change). All
; registers kept but a0.
XS_TMAX		equ	16
xr_touch:
	lea	xs_tn(pc),a0
	cmpi.w	#XS_TMAX,(a0)
	bcs.s	.k
	st	xs_tall-xs_tn(a0)		; (more: all of them drawn again)
	rts
.k:	move.l	d4,-(sp)
	move.w	(a0),d4
	addq.w	#1,(a0)
	lsl.w	#3,d4
	lea	xs_tl-xs_tn(a0,d4.w),a0
	move.w	d2,(a0)+			; its first row, rows, first column, last
	move.w	d1,(a0)+
	move.w	d3,(a0)+
	move.w	d3,d4
	add.w	d0,d4
	subq.w	#1,d4
	move.w	d4,(a0)
	move.l	(sp)+,d4
	rts

; ---- the sky's clouds and fliers (user 2026-11-19: "Clouds and fliers"; the Amiga's are hardware sprites behind
; the picture, sky.i): each drawn into the stage's sky rows where the clean copy has colour 0 (the sky's), in
; front of those before it, its pixels in the stage's palette (build.py sky_block: the nearest of the fight's
; colours 2-15 to its own). Placed as the Amiga places its sprites, x in a sky of 512 px drifting (1/16 px a frame,
; still in the pause; a flier in a loop of 1,024, in view while in the first 512), but in the stage: it scrolls
; with the sky's band (5/8 of the camera's speed, not its own 1/8 or 2/8: user 2026-11-19, of clouds drawn again at
; every step of the camera and late), the wrap where no window reaches (XS_SKYK, XS_SKYL). One drawn again only when
; its place or its frame changed, or something was put back or changed under it: its old place put back from the
; clean copy (and with it any other one there, drawn again too), then drawn at its new place, both shown
; (xr_show).
OB_ROW		equ	0			; (an object's record in the sky block: build.py sky_block, st)
OB_X		equ	2
OB_SPD		equ	4
OB_DR		equ	6			; (bit 15: a flier; 14: flying left)
OB_W		equ	8			; (its picture's words a row)
OB_H		equ	10
OB_NF		equ	12			; (its frames)
OB_DAT		equ	14			; (from the block: its frames' rows, each column's two bits as two words)
OB_FLAP		equ	16			; (from the block, or 0: its frames' step, its sequence's length, the sequence)
OB_C12		equ	18			; (its colours 1 and 2, then 3: bytes)
OB_C3		equ	20
OB_LEN		equ	22
XO_REC		equ	0			; (its state, xs_obj: its record; its frames as drawn: a row five arrays
XO_PIC		equ	4			; of its words with a zero word either side: the mask, the four planes)
XO_RB		equ	8			; (a row's bytes, an array's, a frame's)
XO_CS		equ	10
XO_FB		equ	12
XO_PX		equ	14			; drawn: x in the stage (XS_NONE: not), its frame, its columns
XO_PF		equ	16
XO_PC0		equ	18
XO_PC1		equ	20
XO_NX		equ	22			; this update's
XO_NF		equ	24
XO_NC0		equ	26
XO_NC1		equ	28
XO_U0		equ	30			; (both places' columns)
XO_U1		equ	32
XO_DIRTY	equ	34
XO_PEND		equ	36			; (a change noted under it: to draw again)
XO_G		equ	38			; (this time: 1 in the group being made, 2 drawn)
XO_D		equ	40			; (a cloud's drift as drawn, px; this update's)
XO_DN		equ	42
XO_LEN		equ	44
XS_MAX		equ	8
XS_NONE		equ	$8000
XS_PICS		equ	$6000			; (the frames as drawn, at XS_PICS_AT: above the animation's file, st_abi.i
XS_PICS_AT	equ	$f2000			; ST_ANIM; Amsterdam's rider's 12,000 bytes)

; xr_stage (ST_XSTAGE; stage_anim.i sa_load: the stage just loaded): the clean copy of its sky's rows, its objects
; (none drawn), their frames as drawn. All registers kept.
xr_stage:
	movem.l	d0-d7/a0-a6,-(sp)
	sf	(xs_phok).l			; (the shifted copies: made by wide.i before the animation's patches
	clr.w	xs_n				; were made whole: made again at the first update with F4 on)
	clr.w	xs_rr
	move.w	#XS_NONE,xs_rx			; (no rider till xr_rider)
	clr.l	xs_rbase
	move.l	#XS_PICS_AT,xs_pnext
	clr.w	xs_tn
	sf	xs_tall
	move.l	(VBL_COUNT).l,xs_vbl
	movea.l	#WIDE_PIX,a0
	movea.l	#XS_CLEAN,a1
	moveq	#4-1,d1
.p:	move.w	#CL_PS/4-1,d0
	movea.l	a0,a2
.c:	move.l	(a2)+,(a1)+
	dbf	d0,.c
	adda.l	#BB_PS,a0
	dbf	d1,.p
	tst.b	(SKY_HAVE).l
	beq.w	.out
	lea	(SKY_AT).l,a0			; past the sky's steps and its end, an ST's and an STE's (build.py
	moveq	#2-1,d1				; sky_block): the objects
.tb:	move.w	(a0)+,d0
	lsl.w	#2,d0
	lea	2(a0,d0.w),a0
	dbf	d1,.tb
	move.w	(a0)+,d7
	cmpi.w	#XS_MAX,d7
	bls.s	.k
	moveq	#XS_MAX,d7
.k:	lea	xs_obj(pc),a3
	movea.l	#XS_PICS_AT,a5
	bra.w	.on
.o:	movea.l	a0,a4
	lea	OB_LEN(a0),a0
	move.l	a4,XO_REC(a3)
	move.w	#XS_NONE,XO_PX(a3)		; (none drawn)
	clr.w	XO_PF(a3)
	clr.w	XO_PEND(a3)
	move.w	#1,XO_PC0(a3)
	clr.w	XO_PC1(a3)
	move.w	OB_W(a4),d0
	addq.w	#2,d0
	add.w	d0,d0
	move.w	d0,XO_CS(a3)
	mulu	#5,d0
	move.w	d0,XO_RB(a3)
	mulu	OB_H(a4),d0
	move.w	d0,XO_FB(a3)
	mulu	OB_NF(a4),d0
	lea	(a5,d0.l),a6
	cmpa.l	#XS_PICS_AT+XS_PICS,a6
	bhi.w	.out				; (no room: the objects so far)
	move.l	a5,XO_PIC(a3)
	movem.l	d7/a0/a3,-(sp)
	movea.l	#SKY_AT,a1
	adda.w	OB_DAT(a4),a1			; a1: its two bits a column
	move.w	OB_H(a4),d6
	mulu	OB_NF(a4),d6
	subq.w	#1,d6
.fr:	move.w	XO_RB(a3),d0			; a row: its arrays cleared (their zero words either side)
	lsr.w	#1,d0
	subq.w	#1,d0
	movea.l	a5,a2
.z:	clr.w	(a2)+
	dbf	d0,.z
	lea	2(a5),a2			; a2: the mask's first word
	move.w	OB_W(a4),d4
	subq.w	#1,d4
.col:	move.w	(a1)+,d0			; its bits 0 and 1
	move.w	(a1)+,d1
	move.w	d0,d2
	or.w	d1,d2
	move.w	d2,(a2)				; the mask
	move.w	d0,d2
	and.w	d1,d2				; d2: colour 3's pixels
	eor.w	d2,d0				; d0: colour 1's
	eor.w	d2,d1				; d1: colour 2's
	moveq	#0,d3				; each plane: the pixels of its colours with that bit
	movea.l	a2,a6
.pl:	adda.w	XO_CS(a3),a6
	moveq	#0,d5
	btst	d3,OB_C12(a4)
	beq.s	.b1
	or.w	d0,d5
.b1:	btst	d3,OB_C12+1(a4)
	beq.s	.b2
	or.w	d1,d5
.b2:	btst	d3,OB_C3(a4)
	beq.s	.b3
	or.w	d2,d5
.b3:	move.w	d5,(a6)
	addq.w	#1,d3
	cmpi.w	#4,d3
	bne.s	.pl
	addq.l	#2,a2
	dbf	d4,.col
	adda.w	XO_RB(a3),a5
	dbf	d6,.fr
	movem.l	(sp)+,d7/a0/a3
	move.l	a5,xs_pnext
	addq.w	#1,xs_n
	lea	XO_LEN(a3),a3
.on:	dbf	d7,.o
.out:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; xr_rider (ST_XRIDER; stage_anim.i sa_load, the stage's animation's file in at a0): its rider (content/stage_anim.py:
; Moscow's parade, Amsterdam's cyclist, Korea's dust), if any, one more object, drawn in front of the stage (its
; record made here, xs_rrec: OB_DR's bit 13), from the place and frame sa_ride gives each update (ST_XRIDE); its
; frames (both ways' if it turns) as drawn. The Amiga draws it through the blitter, put back from the pixels it
; covered (measured 2026-11-19 through the blitter's stand-in: 160,000 cycles a move of Moscow's parade); here by
; the processor, put back from the clean copy (a patch under it, Amsterdam's canal, drawn under it again). All
; registers kept.
XS_RMAX		equ	64			; (measured 2026-11-19: Moscow's parade, 96 x 31, a move about 90,000 cycles
						; by the processor, 11.1 updates a second against 12.0 without; Amsterdam's
						; cyclist, 64 x 50, more; Korea's dust, 48 x 10, kept)
R_ROW		equ	0			; (its record in the file: stage_anim.i's R_ names)
R_N		equ	10
R_RIGHT		equ	12
R_LEFT		equ	14
R_H		equ	16
R_W		equ	34
xr_rider:
	movem.l	d0-d7/a0-a6,-(sp)
	movea.l	a0,a6				; a6: the file
	moveq	#0,d0
	move.w	(a6),d0
	lsl.w	#4,d0
	moveq	#0,d1
	move.w	2(a6,d0.l),d1			; its rider's record (0: none)
	beq.w	.out
	lea	(a6,d1.l),a1			; a1: the record
	move.w	R_W(a1),d0			; (a small one only: XS_RMAX rows' columns)
	addq.w	#1,d0
	mulu	R_H(a1),d0
	cmpi.w	#XS_RMAX,d0
	bhi.w	.out
	move.w	xs_n(pc),d7
	cmpi.w	#XS_MAX,d7
	bcc.w	.out
	mulu	#XO_LEN,d7
	lea	xs_obj(pc),a3
	adda.l	d7,a3				; a3: its state
	lea	xs_rrec(pc),a4			; a4: its record
	move.w	R_ROW(a1),OB_ROW(a4)
	move.w	#$2000,OB_DR(a4)
	move.w	R_W(a1),OB_W(a4)
	move.w	R_H(a1),OB_H(a4)
	move.w	R_N(a1),d0
	move.w	R_RIGHT(a1),d1
	move.w	R_LEFT(a1),d2
	cmp.w	d1,d2
	beq.s	.one
	add.w	d0,d0				; (both ways: the lower's frames, then the other's)
	cmp.w	d1,d2
	bcc.s	.one
	move.w	d2,d1
.one:	move.w	d0,OB_NF(a4)
	moveq	#0,d2
	move.w	d1,d2
	lea	(a6,d2.l),a1			; a1: the frames
	move.l	a1,xs_rbase
	move.w	OB_W(a4),d0
	mulu	OB_H(a4),d0
	mulu	#10,d0
	move.w	d0,xs_rfb			; (a frame's bytes in the file)
	move.l	a4,XO_REC(a3)
	move.w	#XS_NONE,XO_PX(a3)
	clr.w	XO_PF(a3)
	clr.w	XO_PEND(a3)
	move.w	#1,XO_PC0(a3)
	clr.w	XO_PC1(a3)
	move.w	OB_W(a4),d0
	addq.w	#2,d0
	add.w	d0,d0
	move.w	d0,XO_CS(a3)
	mulu	#5,d0
	move.w	d0,XO_RB(a3)
	mulu	OB_H(a4),d0
	move.w	d0,XO_FB(a3)
	mulu	OB_NF(a4),d0
	movea.l	xs_pnext(pc),a5
	lea	(a5,d0.l),a2
	cmpa.l	#XS_PICS_AT+XS_PICS,a2
	bhi.s	.none				; (no room: no rider)
	move.l	a5,XO_PIC(a3)
	move.w	OB_H(a4),d6			; each row: the mask's words, then each plane's, into five arrays with
	mulu	OB_NF(a4),d6			; a zero word either side
	subq.w	#1,d6
.fr:	move.w	XO_RB(a3),d0
	lsr.w	#1,d0
	subq.w	#1,d0
	movea.l	a5,a2
.z:	clr.w	(a2)+
	dbf	d0,.z
	lea	2(a5),a2
	moveq	#5-1,d3
.cp:	movea.l	a2,a0
	move.w	OB_W(a4),d4
	subq.w	#1,d4
.w:	move.w	(a1)+,(a0)+
	dbf	d4,.w
	adda.w	XO_CS(a3),a2
	dbf	d3,.cp
	adda.w	XO_RB(a3),a5
	dbf	d6,.fr
	move.l	a5,xs_pnext
	addq.w	#1,xs_n
.out:	tst.b	(FX_FINE).l			; (the 4-pixel steps on: the shifted copies made again now, the
	beq.s	.x				; patches made whole, at the load, not in the fight's first update)
	bsr.w	xr_regen
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
.none:	clr.l	xs_rbase
	bra.s	.out

; xr_xride (ST_XRIDE; stage_anim.i sa_ride, each update): d0 = the rider's x in the stage ($8000: not shown; drawn on
; 4 pixels), a0 = its frame in the file: noted for xr_sky. All registers kept.
xr_xride:
	move.l	d0,-(sp)
	tst.l	xs_rbase
	beq.s	.r
	cmpi.w	#XS_NONE,d0
	beq.s	.n
	andi.w	#-4,d0
	move.w	d0,xs_rx
	move.l	a0,d0
	sub.l	xs_rbase(pc),d0
	divu	xs_rfb(pc),d0
	move.w	d0,xs_rf
	bra.s	.r
.n:	move.w	d0,xs_rx
.r:	move.l	(sp)+,d0
	rts

; xr_sky (ST_XSKY; stage_anim.i sa_tick: the update's spare time, after the patches), d0.w = the display lines left
; before the update's frame: the changes noted under an object make it one to draw again (XO_PEND, kept till it is);
; with XS_MINL lines at least, each object placed; then, in turn from the one after the last drawn, each one to
; draw again with the ones that meet it (its group: putting back one's old place takes whatever is there) put
; back, drawn, shown, while their work's estimate (XS_K1 cycles a row's column, XS_K2 a row) fits both in those
; lines (512 cycles each) and in XS_CAP (what it adds to the swaps' copies: user 2026-11-19, the pace first; a
; group past them waits). All registers kept.
XS_K1		equ	1450			; (a row's column: drawn 490 cycles, put back 150, plane 0 for the screen 90,
						; copied to the ST's screen 290: measured 2026-11-19, Moscow)
XS_K2		equ	2000			; (a row: the marks in both buffers and the rest)
XS_K1F		equ	XS_K1+800		; (F4: the three shifted copies and their sky planes made again too,
						; xr_phase: estimated, 12 words and 3 by about 50 cycles)
XS_PCR		equ	320			; (rows' columns at most an update: the swaps' copies, 60 cycles each)
XS_MINL		equ	24
XS_C0		equ	1			; (the stage's columns drawn in: 0 and 29 in no window, 16 to 447 px;
XS_C1		equ	28			; a shifted copy's word at 29 the next row's first's too)
XS_SKYK		equ	24			; (the Amiga's sky of 512 px in the stage: x + XS_SKYK, wrapped, less
XS_SKYL		equ	56			; XS_SKYL: the wrap past both edges no window reaches, 16 and 448, for
						; an object of 64 px at most; about where the Amiga's are with the
						; camera centred)
xr_sky:
	movem.l	d0-d7/a0-a6,-(sp)
	move.w	d0,xs_left
	cmpi.b	#2,(SKY_STATE).l		; (the sky shown: not its fade)
	bne.w	.out
	tst.b	(DM_ARMED).l
	beq.w	.out
	bsr.w	xr_fine
	move.w	#XS_K1,xs_k1
	tst.b	(xs_phok).l
	beq.s	.k1
	move.w	#XS_K1F,xs_k1			; (F4: the shifted copies too)
.k1:	move.w	xs_n(pc),d7
	beq.w	.out
	move.l	(VBL_COUNT).l,d0		; the clock: the frames since the last time (still in the pause)
	move.l	d0,d1
	sub.l	xs_vbl(pc),d1
	move.l	d0,xs_vbl
	tst.b	(SKY_DIM).l
	bne.s	.ck
	add.w	d1,xs_t
.ck:	bsr.w	xs_touched			; (the changes noted: their objects to draw again)
	clr.w	xs_tn
	sf	xs_tall
	cmpi.w	#XS_MINL,xs_left
	blt.w	.out
	lea	xs_obj(pc),a3			; each one's place now
	move.w	xs_n(pc),d7
	subq.w	#1,d7
.ob:	movea.l	XO_REC(a3),a4
	clr.w	XO_DIRTY(a3)
	move.w	OB_DR(a4),d2
	btst	#13,d2
	beq.s	.sk
	move.w	xs_rx(pc),d0			; a rider: its place as sa_ride gave it, within the stage's 30 words
	cmpi.w	#XS_NONE,d0
	beq.w	.none
	move.w	d0,XO_NX(a3)
	asr.w	#4,d0
	move.w	d0,d1
	add.w	OB_W(a4),d1
	cmpi.w	#XS_C0,d0
	bge.s	.r0
	moveq	#XS_C0,d0
.r0:	cmpi.w	#XS_C1,d1
	ble.s	.r1
	moveq	#XS_C1,d1
.r1:	cmp.w	d0,d1
	blt.w	.none
	move.w	d0,XO_NC0(a3)
	move.w	d1,XO_NC1(a3)
	move.w	xs_rf(pc),XO_NF(a3)
	bra.w	.cmp
.sk:	move.w	d2,d1
	andi.w	#$3fff,d1
	mulu.w	xs_t(pc),d1
	lsr.l	#4,d1				; d1: its drift (px)
	tst.w	d2				; a cloud: one step (4 px) on from where it was drawn at most, a
	bmi.s	.dn				; drawing late its drift slower, not a jump (a big one is drawn
	move.w	XO_PC0(a3),d0			; again in a quiet update only)
	cmp.w	XO_PC1(a3),d0
	bgt.s	.dn				; (not drawn: at once)
	move.w	XO_D(a3),d0
	addq.w	#4,d0
	cmp.w	d0,d1
	bls.s	.dn
	sub.w	XO_D(a3),d1
	bmi.s	.dw				; (the clock round: at once)
	move.w	d0,d1
	bra.s	.dn
.dw:	add.w	XO_D(a3),d1
.dn:	move.w	d1,XO_DN(a3)
	move.w	OB_X(a4),d0
	tst.w	d2
	bpl.s	.cl
	btst	#14,d2				; a flier
	beq.s	.rt
	neg.w	d1
.rt:	add.w	d1,d0
	andi.w	#1023,d0
	cmpi.w	#512,d0
	bcc.w	.none				; (out of the sky)
	bra.s	.cm
.cl:	add.w	d1,d0
.cm:	addi.w	#XS_SKYK,d0			; x in the stage: fixed there, the sky's band's scroll its own
	andi.w	#511,d0				; (user 2026-11-19: clouds "disappearing for several frames and
	subi.w	#XS_SKYL,d0			; then reappearing": at their own speed (1/8, 2/8 of the camera's),
	andi.w	#-2,d0				; every step of the camera moved each in the stage, a big one past
	tst.w	d2				; the update's spare time for seconds; now drawn again as it drifts
	bmi.s	.q				; only; by 2 pixels, a cloud by 4)
	andi.w	#-4,d0
.q:	move.w	d0,XO_NX(a3)
	asr.w	#4,d0				; its columns: its words and the shift's, within the stage (not the
	move.w	d0,d1				; window: the camera's steps draw nothing again)
	add.w	OB_W(a4),d1
	cmpi.w	#XS_C0,d0
	bge.s	.c2
	moveq	#XS_C0,d0
.c2:	cmpi.w	#XS_C1,d1
	ble.s	.c3
	moveq	#XS_C1,d1
.c3:	cmp.w	d0,d1
	blt.s	.none
	move.w	d0,XO_NC0(a3)
	move.w	d1,XO_NC1(a3)
	moveq	#0,d0				; its frame: a flier's, every STEP frames the next of its sequence
	move.w	OB_FLAP(a4),d1
	beq.s	.fr
	movea.l	#SKY_AT,a5
	adda.w	d1,a5
	moveq	#0,d2
	move.w	xs_t(pc),d2
	divu	(a5),d2
	andi.l	#$ffff,d2
	divu	2(a5),d2
	swap	d2
	move.b	4(a5,d2.w),d0
.fr:	move.w	d0,XO_NF(a3)
	bra.s	.cmp
.none:	move.w	#XS_NONE,XO_NX(a3)
	clr.w	XO_NF(a3)
	move.w	#1,XO_NC0(a3)
	clr.w	XO_NC1(a3)
.cmp:	move.w	XO_NX(a3),d0			; changed: to draw again
	cmp.w	XO_PX(a3),d0
	bne.s	.d
	move.w	XO_NF(a3),d0
	cmp.w	XO_PF(a3),d0
	bne.s	.d
	move.l	XO_NC0(a3),d0
	cmp.l	XO_PC0(a3),d0
	beq.s	.u
.d:	move.w	#1,XO_DIRTY(a3)
.u:	tst.w	XO_PEND(a3)
	beq.s	.u0
	move.w	#1,XO_DIRTY(a3)
.u0:	move.w	XO_PC0(a3),d0			; both places' columns
	move.w	XO_PC1(a3),d1
	cmp.w	d0,d1
	bge.s	.u1
	move.w	XO_NC0(a3),d0			; (not drawn: the new place's)
	move.w	XO_NC1(a3),d1
	bra.s	.u3
.u1:	move.w	XO_NC0(a3),d2
	cmp.w	XO_NC1(a3),d2
	bgt.s	.u3				; (not to be drawn: the old place's)
	cmp.w	d2,d0
	ble.s	.u2
	move.w	d2,d0
.u2:	move.w	XO_NC1(a3),d2
	cmp.w	d2,d1
	bge.s	.u3
	move.w	d2,d1
.u3:	move.w	d0,XO_U0(a3)
	move.w	d1,XO_U1(a3)
	lea	XO_LEN(a3),a3
	dbf	d7,.ob
	moveq	#0,d6				; d6: the work's estimate so far (cycles)
	move.w	xs_left(pc),d5
	mulu	#512,d5				; d5: the most it may take
	clr.w	xs_pcr				; (the rows' columns shown so far)
	lea	xs_obj(pc),a3
	move.w	xs_n(pc),d7
	subq.w	#1,d7
.cg:	clr.w	XO_G(a3)
	lea	XO_LEN(a3),a3
	dbf	d7,.cg
	move.w	xs_rr(pc),d4			; d4: the one to begin with, d3: those left to look at
	move.w	xs_n(pc),d3
	subq.w	#1,d3
.gr:	cmp.w	xs_n(pc),d4
	bcs.s	.g0
	moveq	#0,d4
.g0:	move.w	d4,d0
	mulu	#XO_LEN,d0
	lea	xs_obj(pc),a3
	adda.l	d0,a3
	tst.w	XO_DIRTY(a3)
	beq.w	.gn
	tst.w	XO_G(a3)
	bne.w	.gn
	move.w	#1,XO_G(a3)			; its group: it, and those meeting one in it (not drawn yet)
	bsr.w	xs_group
	bsr.w	xs_cost				; d0: the group's estimate, d1: its rows' columns
	add.w	xs_pcr(pc),d1
	cmpi.w	#XS_PCR,d1
	bhi.s	.gx				; (past what the swaps may copy more: not now)
	add.l	d6,d0
	cmp.l	d5,d0
	bhi.s	.gx				; (past what is left: not now)
	move.l	d0,d6
	move.w	d1,xs_pcr
	movem.l	d3-d6,-(sp)
	bsr.w	xs_do				; put back, drawn, shown
	movem.l	(sp)+,d3-d6
	move.w	d4,d0
	addq.w	#1,d0
	move.w	d0,xs_rr
	bra.s	.gn
.gx:	bsr.w	xs_ungroup
.gn:	addq.w	#1,d4
	dbf	d3,.gr
.out:	clr.w	xs_tn
	sf	xs_tall
	ifd	XS_VERIFY
	bsr.w	xs_verify
	bsr.w	xs_lags
	endc
.skip:	movem.l	(sp)+,d0-d7/a0-a6
	rts

	ifd	XS_VERIFY
; (the test build's) each object in view not drawn at its place this update (changed, a change under it, not
; drawn: its group past the time or the copies' cap): its updates waiting so far; xs_lmax the most, xs_l4 the
; updates in which one had waited 4 or more (a third of a second), xs_lu the updates looked at, xs_lp the waits
; of a change under it (a patch, the rider: it partly put back).
xs_lags:
	addq.l	#1,xs_lu
	lea	xs_obj(pc),a3
	lea	xs_lag(pc),a4
	move.w	xs_n(pc),d7
	subq.w	#1,d7
	bmi.s	.r
	moveq	#0,d6
.o:	cmpi.w	#XS_NONE,XO_NX(a3)
	beq.s	.z
	cmpi.w	#2,XO_G(a3)
	beq.s	.z
	tst.w	XO_DIRTY(a3)
	beq.s	.z
	tst.w	XO_PEND(a3)
	beq.s	.np
	addq.l	#1,xs_lp
.np:	addq.w	#1,(a4)
	move.w	(a4),d0
	cmp.w	xs_lmax(pc),d0
	bls.s	.m
	move.w	d0,xs_lmax
.m:	cmpi.w	#4,d0
	bcs.s	.n
	moveq	#1,d6
	bra.s	.n
.z:	clr.w	(a4)
.n:	addq.l	#2,a4
	lea	XO_LEN(a3),a3
	dbf	d7,.o
	tst.w	d6
	beq.s	.r
	addq.l	#1,xs_l4
.r:	rts
xs_lag:		dcb.w	XS_MAX,0
xs_lmax:	dc.w	0
xs_lu:		dc.l	0
xs_l4:		dc.l	0
xs_lp:		dc.l	0
	endc

	ifd	XS_VERIFY
; A test build (ST_DEFS="XS_VERIFY=1"): every 16th call with the shifted copies kept, each of their words against
; the stage's (a word and the next, shifted), their sky planes against theirs: xs_vn counts the checks, xs_vb the
; words that differ, xs_vo the first one's offset from FINE_AT (ALT_AT's: $80000000 on), xs_vt the frame then.
xs_verify:
	tst.b	(xs_phok).l
	beq.w	.r
	addq.w	#1,xs_vc16
	moveq	#15,d0
	and.w	xs_vc16(pc),d0
	bne.w	.r
	addq.l	#1,xs_vn
	movea.l	#WIDE_PIX,a0
	movea.l	#FINE_AT,a1
	moveq	#4,d1
.ph:	movea.l	a0,a2
	move.w	#4*200*30-1,d2
.w:	move.l	(a2),d0
	addq.l	#2,a2
	lsl.l	d1,d0
	swap	d0
	cmp.w	(a1)+,d0
	beq.s	.ok
	bsr.s	.bad
.ok:	dbf	d2,.w
	addq.w	#4,d1
	cmpi.w	#16,d1
	bne.s	.ph
	move.w	(SKY_ROWS).l,d3			; the sky planes
	beq.s	.r
	mulu	#30,d3
	subq.w	#1,d3
	movea.l	#FINE_AT,a0
	movea.l	#ALT_AT+ALT_STRIDE,a1
	moveq	#3-1,d4
.ap:	movea.l	a0,a3
	movea.l	a1,a4
	lea	2*BB_PS(a3),a2
	move.w	d3,d2
.aw:	move.w	BB_PS(a3),d0
	or.w	(a2)+,d0
	or.w	BB_PS-2(a2),d0
	not.w	d0
	move.w	(a3)+,d1
	eor.w	d1,d0
	cmp.w	(a4)+,d0
	beq.s	.ao
	movem.l	a1,-(sp)
	movea.l	a4,a1
	suba.l	#ALT_AT-$80000000-FINE_AT,a1
	bsr.s	.bad
	movem.l	(sp)+,a1
.ao:	dbf	d2,.aw
	adda.l	#4*BB_PS,a0
	adda.l	#ALT_STRIDE,a1
	dbf	d4,.ap
.r:	rts
.bad:	tst.l	xs_vb
	bne.s	.b1
	move.l	a1,d0
	subi.l	#FINE_AT+2,d0
	move.l	d0,xs_vo
	move.l	(VBL_COUNT).l,xs_vt
.b1:	addq.l	#1,xs_vb
	rts
xs_vc16:	dc.w	0
xs_vn:		dc.l	0
xs_vb:		dc.l	0
xs_vo:		dc.l	0
xs_vt:		dc.l	0
	endc

; Each drawn object under a change noted (xr_touch): to draw again (XO_PEND).
xs_touched:
	lea	xs_obj(pc),a3
	move.w	xs_n(pc),d7
	subq.w	#1,d7
	bmi.s	.r
.o:	move.w	XO_PC0(a3),d4
	move.w	XO_PC1(a3),d5
	cmp.w	d4,d5
	blt.s	.n				; (not drawn)
	tst.b	(xs_tall).l
	bne.s	.y
	movea.l	XO_REC(a3),a4
	move.w	OB_ROW(a4),d2
	move.w	d2,d3
	add.w	OB_H(a4),d3			; d2 .. d3: its rows
	lea	xs_tl(pc),a0
	move.w	xs_tn(pc),d6
	bra.s	.tn
.t:	move.w	(a0)+,d0			; its rows: d0 .. d0 + (a0)
	move.w	(a0)+,d1
	add.w	d0,d1
	cmp.w	d3,d0
	bge.s	.tc
	cmp.w	d1,d2
	bge.s	.tc
	cmp.w	(a0),d5				; its columns: (a0) .. 2(a0)
	blt.s	.tc
	cmp.w	2(a0),d4
	bgt.s	.tc
.y:	move.w	#1,XO_PEND(a3)
	bra.s	.n
.tc:	addq.l	#4,a0
.tn:	dbf	d6,.t
.n:	lea	XO_LEN(a3),a3
	dbf	d7,.o
.r:	rts

; The group being made (XO_G = 1): every object meeting one in it (its rows, both places' columns; not already
; drawn this time, XO_G = 2) put in it, till none more. d0-d2, d7, a1-a2, a4-a5 lost.
xs_group:
.again:	moveq	#0,d1				; (d1: one added)
	lea	xs_obj(pc),a5
	move.w	xs_n(pc),d7
	subq.w	#1,d7
.i:	tst.w	XO_G(a5)
	bne.s	.in
	move.w	XO_U0(a5),d0
	cmp.w	XO_U1(a5),d0
	bgt.s	.in
	movea.l	XO_REC(a5),a4
	lea	xs_obj(pc),a1
	move.w	xs_n(pc),d2
	subq.w	#1,d2
.j:	cmpi.w	#1,XO_G(a1)
	bne.s	.jn
	bsr.s	xs_meet
	beq.s	.jn
	move.w	#1,XO_G(a5)
	moveq	#1,d1
	bra.s	.in
.jn:	lea	XO_LEN(a1),a1
	dbf	d2,.j
.in:	lea	XO_LEN(a5),a5
	dbf	d7,.i
	tst.w	d1
	bne.s	.again
	rts

; a5, a4 = an object's state and record, a1 = another's state: ne if they meet (rows, both places' columns). d0 and
; a2 lost.
xs_meet:
	move.w	XO_U0(a1),d0
	cmp.w	XO_U1(a1),d0
	bgt.s	.no
	cmp.w	XO_U1(a5),d0
	bgt.s	.no
	move.w	XO_U1(a1),d0
	cmp.w	XO_U0(a5),d0
	blt.s	.no
	movea.l	XO_REC(a1),a2
	move.w	OB_ROW(a2),d0
	add.w	OB_H(a2),d0
	cmp.w	OB_ROW(a4),d0
	ble.s	.no
	move.w	OB_ROW(a4),d0
	add.w	OB_H(a4),d0
	cmp.w	OB_ROW(a2),d0
	ble.s	.no
	andi.b	#$fb,ccr
	rts
.no:	ori.b	#4,ccr
	rts

; The group's (XO_G = 1) estimate in d0 (cycles), its rows' columns in d1. d2, d7, a3-a4 lost.
xs_cost:
	moveq	#0,d0
	moveq	#0,d1
	lea	xs_obj(pc),a3
	move.w	xs_n(pc),d7
	subq.w	#1,d7
.o:	cmpi.w	#1,XO_G(a3)
	bne.s	.n
	movea.l	XO_REC(a3),a4
	move.w	XO_U1(a3),d2
	sub.w	XO_U0(a3),d2
	bmi.s	.n
	addq.w	#1,d2
	move.w	d2,-(sp)
	mulu	OB_H(a4),d2
	add.w	d2,d1
	move.w	(sp)+,d2
	mulu	xs_k1(pc),d2
	addi.l	#XS_K2,d2
	mulu	OB_H(a4),d2			; (under 65,536 a row)
	add.l	d2,d0
.n:	lea	XO_LEN(a3),a3
	dbf	d7,.o
	rts

; The group (XO_G = 1) not now: out of it again. d7, a3 lost.
xs_ungroup:
	lea	xs_obj(pc),a3
	move.w	xs_n(pc),d7
	subq.w	#1,d7
.o:	cmpi.w	#1,XO_G(a3)
	bne.s	.n
	clr.w	XO_G(a3)
.n:	lea	XO_LEN(a3),a3
	dbf	d7,.o
	rts

; The group (XO_G = 1): each one's old place put back, then each drawn at its new place, in order, both places
; shown; drawn (XO_G = 2), nothing pending. d0-d7, a0-a6 lost.
xs_do:
	lea	xs_obj(pc),a3
	move.w	xs_n(pc),d7
	subq.w	#1,d7
.pb:	cmpi.w	#1,XO_G(a3)
	bne.s	.pn
	bsr.w	xs_back
.pn:	lea	XO_LEN(a3),a3
	dbf	d7,.pb
	lea	xs_obj(pc),a3
	move.w	xs_n(pc),d7
	subq.w	#1,d7
.dr:	cmpi.w	#1,XO_G(a3)
	bne.s	.dn
	movea.l	XO_REC(a3),a4
	move.w	XO_NC0(a3),d0
	cmp.w	XO_NC1(a3),d0
	bgt.s	.ds
	bsr.w	xs_paint
.ds:	move.w	XO_U0(a3),d3			; shown: both places
	move.w	XO_U1(a3),d0
	sub.w	d3,d0
	bmi.s	.dk
	addq.w	#1,d0
	move.w	OB_H(a4),d1
	move.w	OB_ROW(a4),d2
	movem.l	d7/a3-a4,-(sp)
	bsr.w	xr_show
	movem.l	(sp)+,d7/a3-a4
.dk:	move.l	XO_NX(a3),XO_PX(a3)		; (x and frame, the columns, the drift: drawn)
	move.l	XO_NC0(a3),XO_PC0(a3)
	move.w	XO_DN(a3),XO_D(a3)
	move.w	#2,XO_G(a3)
	clr.w	XO_PEND(a3)
.dn:	lea	XO_LEN(a3),a3
	dbf	d7,.dr
	rts

; a3 an object's state: its old place (if drawn) put back from the clean copy. d0-d6, a0-a2, a4 lost.
xs_back:
	move.w	XO_PC0(a3),d3
	move.w	XO_PC1(a3),d0
	sub.w	d3,d0
	bmi.s	.r
	addq.w	#1,d0				; d0: words, d3: first column
	movea.l	XO_REC(a3),a4
	move.w	OB_H(a4),d1
	move.w	OB_ROW(a4),d2
	move.w	d7,-(sp)
	move.w	#200,d7
	bsr.w	xr_rows
	move.w	(sp)+,d7
	tst.w	d4
	bmi.s	.r
	subq.w	#1,d0
	movea.l	#XS_CLEAN,a2
	adda.l	d5,a2
	movea.l	#WIDE_PIX,a4
	adda.l	d5,a4
	moveq	#4-1,d3
.pl:	movea.l	a2,a0
	movea.l	a4,a1
	move.w	d4,d2
.row:	move.w	d0,d1
.w:	move.w	(a0)+,(a1)+
	dbf	d1,.w
	adda.w	d6,a0
	adda.w	d6,a1
	dbf	d2,.row
	adda.l	#CL_PS,a2
	adda.l	#BB_PS,a4
	dbf	d3,.pl
.r:	rts

; a3 an object's state, a4 its record: drawn at its new place (XO_NX, its frame, its columns) into the stage: over
; the clean copy's colour 0, in front of what is there. d0-d6, a0-a2, a5-a6 lost.
xs_paint:
	movem.l	d7/a3-a4,-(sp)
	move.w	XO_NX(a3),d0
	moveq	#15,d5
	and.w	d0,d5				; d5: the shift
	asr.w	#4,d0				; d0: its picture's first column in the stage
	move.w	XO_NC0(a3),d1			; (its columns, within the clip: xr_repaint's)
	cmp.w	(xp_c0).l,d1
	bge.s	.k0
	move.w	(xp_c0).l,d1
.k0:	move.w	XO_NC1(a3),d2
	cmp.w	(xp_c1).l,d2
	ble.s	.k1
	move.w	(xp_c1).l,d2
.k1:	sub.w	d1,d2
	bmi.w	.x
	move.w	d2,(xp_n).l			; (columns less 1)
	move.w	d1,d2
	sub.w	d0,d2
	add.w	d2,d2				; (its picture's column there, bytes: the long at an array's word
	move.w	OB_ROW(a4),d3			; before it)
	move.w	d3,d7				; its rows in the stage, within the clip
	add.w	OB_H(a4),d7
	cmpi.w	#200,d7
	bls.s	.h
	move.w	#200,d7
.h:	cmp.w	(xp_r1).l,d7
	ble.s	.h1
	move.w	(xp_r1).l,d7
.h1:	moveq	#0,d4
	move.w	(xp_r0).l,d4
	sub.w	d3,d4
	bpl.s	.h2
	moveq	#0,d4
.h2:	add.w	d4,d3				; d3: the first row drawn, d4: the picture's rows before it
	sub.w	d3,d7
	subq.w	#1,d7
	bmi.w	.x
	move.w	d3,d6
	mulu	#60,d6
	add.w	d1,d6
	add.w	d1,d6
	move.l	d6,(xp_s).l			; (the row's first word's offset in a plane)
	movea.l	XO_PIC(a3),a2
	move.w	XO_NF(a3),d6
	mulu	XO_FB(a3),d6
	adda.l	d6,a2
	adda.w	d2,a2
	mulu	XO_RB(a3),d4
	adda.l	d4,a2
	move.l	a2,(xp_p).l			; (the row's mask array at that column)
	move.w	XO_CS(a3),(xp_cs).l
	move.w	XO_RB(a3),(xp_rb).l
	btst	#5,OB_DR(a4)			; (bit 13: a rider)
	sne	(xp_fr).l
	move.l	#3*BB_PS,d4
.row:	move.l	(xp_s).l,d0
	movea.l	#WIDE_PIX,a0
	adda.l	d0,a0
	movea.l	#XS_CLEAN,a1
	adda.l	d0,a1
	movea.l	(xp_p).l,a2
	move.w	(xp_cs).l,d0
	lea	(a2,d0.w),a3			; a2-a6: the mask's array, the four planes'
	lea	(a3,d0.w),a4
	lea	(a4,d0.w),a5
	lea	(a5,d0.w),a6
	move.w	(xp_n).l,d3
	tst.b	(xp_fr).l			; (a rider: in front of the stage, no colour 0 to look for)
	bne.s	.fc
.col:	move.l	(a2),d0
	lsr.l	d5,d0				; the mask's word
	move.w	(a1),d6				; the clean copy's colour 0 there
	or.w	CL_PS(a1),d6
	or.w	2*CL_PS(a1),d6
	or.w	(a1,d4.l),d6
	not.w	d6
	and.w	d6,d0
	bne.s	.dc
.nc:	addq.l	#2,a0
	addq.l	#2,a1
	addq.l	#2,a2
	addq.l	#2,a3
	addq.l	#2,a4
	addq.l	#2,a5
	addq.l	#2,a6
	dbf	d3,.col
	bra.s	.rn
.fc:	move.l	(a2),d0
	lsr.l	d5,d0
	bne.s	.dc
	addq.l	#2,a0
	addq.l	#2,a1
	addq.l	#2,a2
	addq.l	#2,a3
	addq.l	#2,a4
	addq.l	#2,a5
	addq.l	#2,a6
	dbf	d3,.fc
	bra.s	.rn
.dc:
	move.w	d0,d1
	not.w	d1				; d1: the rest
	move.l	(a3),d2
	lsr.l	d5,d2
	and.w	d0,d2
	and.w	d1,(a0)
	or.w	d2,(a0)
	move.l	(a4),d2
	lsr.l	d5,d2
	and.w	d0,d2
	and.w	d1,BB_PS(a0)
	or.w	d2,BB_PS(a0)
	move.l	(a5),d2
	lsr.l	d5,d2
	and.w	d0,d2
	and.w	d1,2*BB_PS(a0)
	or.w	d2,2*BB_PS(a0)
	move.l	(a6),d2
	lsr.l	d5,d2
	and.w	d0,d2
	and.w	d1,(a0,d4.l)
	or.w	d2,(a0,d4.l)
	addq.l	#2,a0
	addq.l	#2,a1
	addq.l	#2,a2
	addq.l	#2,a3
	addq.l	#2,a4
	addq.l	#2,a5
	addq.l	#2,a6
	subq.w	#1,d3
	bmi.s	.rn
	tst.b	(xp_fr).l
	bne.s	.fc
	bra.w	.col
.rn:	addi.l	#60,(xp_s).l
	move.w	(xp_rb).l,d0
	ext.l	d0
	add.l	d0,(xp_p).l
	dbf	d7,.row
.x:	movem.l	(sp)+,d7/a3-a4
	rts

xm_ce:		dc.w	0
xm_oth:		dc.l	0
xp_fr:		dc.b	0
		even
xp_s:		dc.l	0
xp_p:		dc.l	0
xp_n:		dc.w	0
xp_cs:		dc.w	0
xp_rb:		dc.w	0
xp_c0:		dc.w	0			; (xs_paint's clip: columns, rows from, to)
xp_c1:		dc.w	29
xp_r0:		dc.w	0
xp_r1:		dc.w	200
xs_tmp:		dcb.b	XO_LEN,0		; (xr_repaint: an object as drawn)
		even
xs_vbl:		dc.l	0
xph_off:	dc.l	0
xs_k1:		dc.w	XS_K1
xs_phok:	dc.b	0			; ne: the shifted copies kept (F4 on; xr_fine)
		even
xs_left:	dc.w	0
xs_t:		dc.w	0
xs_n:		dc.w	0
xs_tn:		dc.w	0
xs_rr:		dc.w	0
xs_pcr:		dc.w	0
xs_rx:		dc.w	XS_NONE			; (the rider's place and frame: ST_XRIDE)
xs_rf:		dc.w	0
xs_rfb:		dc.w	0
xs_rbase:	dc.l	0
xs_rrec:	dcb.b	OB_LEN,0
		even
xs_tall:	dc.b	0
		even
xs_tl:		dcb.b	XS_TMAX*8,0
xs_obj:		dcb.b	XS_MAX*XO_LEN,0
xs_pnext:	dc.l	0			; (the next frames' place: a rider's after the sky's)
		even

xr_next:	dc.w	0
xr_rd:		dc.l	-1
xr_ring:	dc.l	xr_pool
xr_idx:		dcb.b	XR_IDX*XI_LEN,0
		even
xr_pool:
XR_LEN		equ	*-XRAM_AT
	ifgt	xr_pool-POOL_END+32768
	fail	"st_xram.s: no room for the cache's pool"
	endc
