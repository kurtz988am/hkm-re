; st_bob.i - a picture drawn through its mask into the game's screen (four bitplanes one after the other), by the
; processor: what hkm.s blit_bob and pack.i bob_blit_packed asked of the Amiga's blitter (four blits, a plane
; each), in one pass over the picture's rows: a column's mask word shifted once, then its four planes' words.
; As the blitter did it: the mask's first and last word of a row masked (d3, d2) before the shift, the bits
; shifted out of a word carried into the next, a row's last into the next row's first; a row reads the word after
; the picture's (the "extra" one, masked off: room for the shift); the screen's word = mask and picture, else
; what it was. A column with nothing of the mask in it (the word, and the one before it) is passed over.
;
; ST_BOB: a6 = the picture's first plane, a5 = its mask, a4 = the screen's first plane at the picture's place,
; d6 = words a row (the extra one with them), d7 = rows, d3 / d2 = the first and last words' masks, d0 = the
; picture's bytes a row, d1 = from a plane to the next; the game's bob_x's low 4 bits the shift. Jumped to from
; the game's routine: returns to its caller, all registers kept. ST_BLITB: blit_bob's (a sheet: rows of 40 bytes,
; planes $1F40 apart). The picture's place is marked (st_dirty.i).
; About 300 cycles a column drawn (16 pixels, four planes) and 10 more a bit shifted (8 at most: a shift over
; 8 goes the other way), 70 one passed over.
;
; A whole picture (the first word's mask all ones, the extra one's none, within its row: every one but those
; clipped at the screen's sides) goes row by row one of two ways (st_dirty.i): where nothing else that goes was drawn
; on the row's columns this update, and the row has its source in the stage, and nothing that stays is under the
; picture: "what it was" is read from the STAGE's words, not the buffer's, and every word of the row's columns
; is written: the row is put back and drawn in one go (what was marked to put back there is done). Else over
; the buffer, after what was to put back under it. The stage's planes are BB_PS bytes apart (wide.i WIDE_PS:
; ST_BAND refuses the first way for any other).

BB_PS		equ	12000
BB_ROWS		equ	0
BB_FWM		equ	2
BB_LWM		equ	4
BB_SMOD		equ	6
BB_DMOD		equ	8
BB_MID		equ	10
BB_LAST		equ	12
BB_NOSTG	equ	13
BB_SH		equ	14
BB_SCOL		equ	16
BB_COL2		equ	18
BB_PD		equ	20
BB_M		equ	24
BB_TROW		equ	28

; a column: d7 = the word before and this one of the mask (masked). bcolr, bcoll: over the buffer (the shift 0-8
; to the right; 9-15: d0 holds 16 less the shift, to the left, the long's high word taken). scolr, scoll: over
; the stage's words (a6: its plane 1; the planes in the order 2, 3, 1, 0: a6 and a1 moved on by the last two)
bcolr	macro
	tst.l	d7
	beq.s	.sk\@
	lsr.l	d0,d7				; d7.w: where the picture goes
	swap	d2
	move.w	(a2)+,d2
	move.l	d2,d6
	lsr.l	d0,d6
	move.w	(a1),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d6,(a1)
	swap	d3
	move.w	(a3)+,d3
	move.l	d3,d6
	lsr.l	d0,d6
	move.w	8000(a1),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d6,8000(a1)
	swap	d4
	move.w	(a4)+,d4
	move.l	d4,d6
	lsr.l	d0,d6
	move.w	16000(a1),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d6,16000(a1)
	swap	d5
	move.w	(a5)+,d5
	move.l	d5,d6
	lsr.l	d0,d6
	move.w	24000(a1),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d6,24000(a1)
	addq.l	#2,a1
	bra.s	.dn\@
.sk\@:	addq.l	#2,a2
	addq.l	#2,a3
	addq.l	#2,a4
	addq.l	#2,a5
	addq.l	#2,a1
.dn\@:
	endm
bcoll	macro
	tst.l	d7
	beq.s	.sk\@
	lsl.l	d0,d7				; d7.w: where the picture goes
	swap	d7
	swap	d2
	move.w	(a2)+,d2
	move.l	d2,d6
	lsl.l	d0,d6
	swap	d6
	move.w	(a1),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d6,(a1)
	swap	d3
	move.w	(a3)+,d3
	move.l	d3,d6
	lsl.l	d0,d6
	swap	d6
	move.w	8000(a1),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d6,8000(a1)
	swap	d4
	move.w	(a4)+,d4
	move.l	d4,d6
	lsl.l	d0,d6
	swap	d6
	move.w	16000(a1),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d6,16000(a1)
	swap	d5
	move.w	(a5)+,d5
	move.l	d5,d6
	lsl.l	d0,d6
	swap	d6
	move.w	24000(a1),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d6,24000(a1)
	addq.l	#2,a1
	bra.s	.dn\@
.sk\@:	addq.l	#2,a2
	addq.l	#2,a3
	addq.l	#2,a4
	addq.l	#2,a5
	addq.l	#2,a1
.dn\@:
	endm
scolr	macro
	tst.l	d7
	beq.s	.sk\@
	lsr.l	d0,d7
	swap	d4
	move.w	(a4)+,d4
	move.l	d4,d6
	lsr.l	d0,d6
	move.w	BB_PS(a6),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d1,d6
	move.w	d6,16000(a1)
	swap	d5
	move.w	(a5)+,d5
	move.l	d5,d6
	lsr.l	d0,d6
	move.w	2*BB_PS(a6),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d1,d6
	move.w	d6,24000(a1)
	swap	d3
	move.w	(a3)+,d3
	move.l	d3,d6
	lsr.l	d0,d6
	move.w	(a6)+,d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d1,d6
	move.w	d6,8000(a1)
	swap	d2
	move.w	(a2)+,d2
	move.l	d2,d6
	lsr.l	d0,d6
	move.w	-BB_PS-2(a6),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d1,d6
	move.w	d6,(a1)+
	bra.s	.dn\@
.sk\@:	addq.l	#2,a2
	addq.l	#2,a3
	addq.l	#2,a4
	addq.l	#2,a5
	move.w	BB_PS(a6),16000(a1)
	move.w	2*BB_PS(a6),24000(a1)
	move.w	(a6)+,8000(a1)
	move.w	-BB_PS-2(a6),(a1)+
.dn\@:
	endm
scoll	macro
	tst.l	d7
	beq.s	.sk\@
	lsl.l	d0,d7
	swap	d7
	swap	d4
	move.w	(a4)+,d4
	move.l	d4,d6
	lsl.l	d0,d6
	swap	d6
	move.w	BB_PS(a6),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d1,d6
	move.w	d6,16000(a1)
	swap	d5
	move.w	(a5)+,d5
	move.l	d5,d6
	lsl.l	d0,d6
	swap	d6
	move.w	2*BB_PS(a6),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d1,d6
	move.w	d6,24000(a1)
	swap	d3
	move.w	(a3)+,d3
	move.l	d3,d6
	lsl.l	d0,d6
	swap	d6
	move.w	(a6)+,d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d1,d6
	move.w	d6,8000(a1)
	swap	d2
	move.w	(a2)+,d2
	move.l	d2,d6
	lsl.l	d0,d6
	swap	d6
	move.w	-BB_PS-2(a6),d1
	eor.w	d1,d6
	and.w	d7,d6
	eor.w	d1,d6
	move.w	d6,(a1)+
	bra.s	.dn\@
.sk\@:	addq.l	#2,a2
	addq.l	#2,a3
	addq.l	#2,a4
	addq.l	#2,a5
	move.w	BB_PS(a6),16000(a1)
	move.w	2*BB_PS(a6),24000(a1)
	move.w	(a6)+,8000(a1)
	move.w	-BB_PS-2(a6),(a1)+
.dn\@:
	endm

st_blitb:
	movem.l	d0-d7/a0-a6,-(sp)
	moveq	#40,d0
	move.l	#$1f40,d1
	bra.s	bob_go
st_bob:	movem.l	d0-d7/a0-a6,-(sp)
bob_go:	lea	-32(sp),sp				; (bb_vars's room: BB_* from sp)
	tst.w	d6
	ble.w	.out
	tst.w	d7
	ble.w	.out
	tst.b	(xr_on).l			; a 1040: a whole picture from the cache of shifted ones
	beq.s	.nx				; (st_xram.s xr_bob: Z drawn)
	jsr	(XRAM_AT).l
	beq.w	.out
.nx:
	movea.l	sp,a3				; (the variables on the stack: d16(sp), 4 cycles less than absolute)
	move.l	d1,BB_PD(a3)
	move.w	d7,BB_ROWS(a3)
	move.w	d3,BB_FWM(a3)
	move.w	d2,BB_LWM(a3)
	move.w	d6,d4
	add.w	d4,d4
	sub.w	d4,d0
	move.w	d0,BB_SMOD(a3)			; from a row's end to the next row's start: the picture's,
	moveq	#40,d0
	sub.w	d4,d0
	move.w	d0,BB_DMOD(a3)			; the screen's
	move.w	(BOB_X).l,d0
	andi.w	#15,d0				; d0: the shift (its high byte: the middle columns' count)
	move.w	d0,BB_SH(a3)
	sf	BB_LAST(a3)
	move.w	#-1,BB_MID(a3)
	cmpi.w	#1,d6
	bne.s	.two
	and.w	d2,d3				; (a row of one word: both masks on it)
	move.w	d3,BB_FWM(a3)
	bra.w	.set
.two:	st	BB_LAST(a3)
	move.w	d6,d4
	subq.w	#3,d4				; the middle columns less 1
	bmi.s	.whole
	lsl.w	#8,d4
	or.w	d0,d4
	move.w	d4,BB_MID(a3)
.whole:	cmpi.w	#-1,d3				; a whole picture, nothing static about it?
	bne.w	.set
	tst.w	d2
	bne.w	.set
	tst.b	(dm_static).l
	bne.w	.set
	tst.b	(dm_armed).l			; (and in a fight's update: else the tables say nothing)
	beq.w	.set
	movea.l	a4,a0
	bsr.w	dm_locate			; a2: the buffer's tables, d0: the column, d1: the row
	move.w	d0,d4
	add.w	d6,d4
	cmpi.w	#20,d4
	bhi.w	.clip				; (past the row's end: the general way)
	moveq	#1,d4
	lsl.l	d6,d4
	subq.l	#1,d4
	lsl.l	d0,d4				; d4: its columns
	move.l	d4,BB_M(sp)
	move.w	d1,d5
	add.w	d7,d5				; d5: its rows' end
	cmp.w	DB_RNG(a2),d1			; (the rows with something to put back next time)
	bge.s	.r0
	move.w	d1,DB_RNG(a2)
.r0:	cmp.w	DB_RNG+2(a2),d5
	ble.s	.r1
	move.w	d5,DB_RNG+2(a2)
.r1:	tst.b	DB_SMD(a2)			; (the rows' columns under the things that stay: made anew if one has
	beq.s	.sm				; changed)
	bsr.w	dm_sm
.sm:
	lsl.w	#2,d1
	lea	(a2,d1.w),a0
	move.l	a0,BB_TROW(sp)		; the tables' row,
	add.w	d0,d0
	move.w	d0,BB_COL2(sp)		; the column's bytes in a buffer's row,
	addi.w	#BB_PS,d0
	move.w	d0,BB_SCOL(sp)		; and in the stage's, from plane 0's row to plane 1's word
	movea.l	a5,a0				; a0: the mask
	movea.l	a4,a1				; a1: the screen
	movea.l	a6,a2				; a2-a5: the planes
	move.l	BB_PD(sp),d1
	lea	(a2,d1.l),a3
	lea	(a3,d1.l),a4
	lea	(a4,d1.l),a5
	moveq	#0,d2
	moveq	#0,d3
	moveq	#0,d4
	moveq	#0,d5
	move.w	BB_SH(sp),d0
	cmpi.b	#8,d0
	bls.s	.fdir
	moveq	#16,d1				; (9-15: to the left by 16 less it)
	sub.b	d0,d1
	move.b	d1,d0
.fdir:	move.w	#-1,BB_MID(sp)
	move.w	d6,d1
	subq.w	#3,d1
	bmi.s	.fgo
	lsl.w	#8,d1
	move.b	d0,d1
	move.w	d1,BB_MID(sp)
.fgo:	cmpi.w	#8,BB_SH(sp)
	bhi.w	.frowl
.frowr:	movea.l	BB_TROW(sp),a6
	addq.l	#4,BB_TROW(sp)
	move.l	BB_M(sp),d7
	move.l	DB_N(a6),d6			; (what this update has drawn so far: not DB_M, which a band's change
	or.l	DB_ST(a6),d6			; fills for its rows before anything is drawn; and what stays there)
	or.l	d7,(a6)
	or.l	d7,DB_N(a6)
	and.l	d7,d6
	bne.w	.fbufr				; (drawn there already this update: over the buffer)
	move.l	DB_SRC(a6),d6
	beq.w	.fbufr
	not.l	d7
	and.l	d7,DB_R(a6)			; (what was to put back there: this row does)
	movea.l	d6,a6
	adda.w	BB_SCOL(sp),a6		; a6: the stage's plane 1 at the row's first column
	moveq	#0,d7
	move.w	(a0),d7
	scolr
	move.w	BB_MID(sp),d1
	bmi.w	.slr
	move.w	d1,d0
.smr:	move.l	(a0),d7
	addq.l	#2,a0
	scolr
	subi.w	#$100,d0
	bcc.w	.smr
.slr:	move.w	(a0)+,d7
	swap	d7
	clr.w	d7
	scolr
	addq.l	#2,a0
	bra.w	.fnextr
.fbufr:	move.l	DB_R(a6),d6			; over the buffer: what is to put back under it, first
	and.l	BB_M(sp),d6
	beq.s	.fbr
	movem.l	d0/a2-a3,-(sp)
	movea.l	a6,a2
	move.l	d6,d0
	movea.l	a1,a3
	suba.w	BB_COL2+12(sp),a3
	bsr.w	dm_flush_row
	movem.l	(sp)+,d0/a2-a3
.fbr:
	moveq	#0,d7
	move.w	(a0),d7
	bcolr
	move.w	BB_MID(sp),d1
	bmi.w	.blr
	move.w	d1,d0
.bmr:	move.l	(a0),d7
	addq.l	#2,a0
	bcolr
	subi.w	#$100,d0
	bcc.w	.bmr
.blr:	move.w	(a0)+,d7
	swap	d7
	clr.w	d7
	bcolr
	addq.l	#2,a0
.fnextr:	move.w	BB_SMOD(sp),d1
	adda.w	d1,a0
	adda.w	d1,a2
	adda.w	d1,a3
	adda.w	d1,a4
	adda.w	d1,a5
	adda.w	BB_DMOD(sp),a1
	subq.w	#1,BB_ROWS(sp)
	bne.w	.frowr
	bra.w	.out
.frowl:	movea.l	BB_TROW(sp),a6
	addq.l	#4,BB_TROW(sp)
	move.l	BB_M(sp),d7
	move.l	DB_N(a6),d6			; (what this update has drawn so far: not DB_M, which a band's change
	or.l	DB_ST(a6),d6			; fills for its rows before anything is drawn; and what stays there)
	or.l	d7,(a6)
	or.l	d7,DB_N(a6)
	and.l	d7,d6
	bne.w	.fbufl				; (drawn there already this update: over the buffer)
	move.l	DB_SRC(a6),d6
	beq.w	.fbufl
	not.l	d7
	and.l	d7,DB_R(a6)			; (what was to put back there: this row does)
	movea.l	d6,a6
	adda.w	BB_SCOL(sp),a6		; a6: the stage's plane 1 at the row's first column
	moveq	#0,d7
	move.w	(a0),d7
	scoll
	move.w	BB_MID(sp),d1
	bmi.w	.sll
	move.w	d1,d0
.sml:	move.l	(a0),d7
	addq.l	#2,a0
	scoll
	subi.w	#$100,d0
	bcc.w	.sml
.sll:	move.w	(a0)+,d7
	swap	d7
	clr.w	d7
	scoll
	addq.l	#2,a0
	bra.w	.fnextl
.fbufl:	move.l	DB_R(a6),d6			; over the buffer: what is to put back under it, first
	and.l	BB_M(sp),d6
	beq.s	.fbl
	movem.l	d0/a2-a3,-(sp)
	movea.l	a6,a2
	move.l	d6,d0
	movea.l	a1,a3
	suba.w	BB_COL2+12(sp),a3
	bsr.w	dm_flush_row
	movem.l	(sp)+,d0/a2-a3
.fbl:
	moveq	#0,d7
	move.w	(a0),d7
	bcoll
	move.w	BB_MID(sp),d1
	bmi.w	.bll
	move.w	d1,d0
.bml:	move.l	(a0),d7
	addq.l	#2,a0
	bcoll
	subi.w	#$100,d0
	bcc.w	.bml
.bll:	move.w	(a0)+,d7
	swap	d7
	clr.w	d7
	bcoll
	addq.l	#2,a0
.fnextl:	move.w	BB_SMOD(sp),d1
	adda.w	d1,a0
	adda.w	d1,a2
	adda.w	d1,a3
	adda.w	d1,a4
	adda.w	d1,a5
	adda.w	BB_DMOD(sp),a1
	subq.w	#1,BB_ROWS(sp)
	bne.w	.frowl
	bra.w	.out

.clip:	move.w	BB_SH(sp),d0		; (dm_locate's registers back)
	move.l	BB_PD(sp),d1
.set:	movea.l	a4,a0				; any masks: the picture's place marked (and what was to put back
	move.w	d6,d2				; under it done)
	move.w	d7,d3
	movem.l	d0-d1/a4,-(sp)
	bsr.w	dm_mark_at
	movem.l	(sp)+,d0-d1/a4
	movea.l	a5,a0				; a0: the mask
	movea.l	a4,a1				; a1: the screen
	movea.l	a6,a2				; a2-a5: the planes
	lea	(a2,d1.l),a3
	lea	(a3,d1.l),a4
	lea	(a4,d1.l),a5
	suba.l	a6,a6				; a6.w: the mask's word before
	moveq	#0,d2
	moveq	#0,d3
	moveq	#0,d4
	moveq	#0,d5
	cmpi.b	#8,d0
	bhi.w	.left
.rowr:	move.w	a6,d7
	swap	d7
	move.w	(a0)+,d7
	and.w	BB_FWM(sp),d7
	movea.w	d7,a6
	bcolr
	move.w	BB_MID(sp),d1
	bmi.w	.lastr
	move.w	d1,d0
.midr:	move.w	a6,d7
	swap	d7
	move.w	(a0)+,d7
	movea.w	d7,a6
	bcolr
	subi.w	#$100,d0
	bcc.w	.midr
.lastr:	tst.b	BB_LAST(sp)
	beq.w	.eorr
	move.w	a6,d7
	swap	d7
	move.w	(a0)+,d7
	and.w	BB_LWM(sp),d7
	movea.w	d7,a6
	bcolr
.eorr:	move.w	BB_SMOD(sp),d1
	adda.w	d1,a0
	adda.w	d1,a2
	adda.w	d1,a3
	adda.w	d1,a4
	adda.w	d1,a5
	adda.w	BB_DMOD(sp),a1
	subq.w	#1,BB_ROWS(sp)
	bne.w	.rowr
	bra.w	.out
.left:	moveq	#16,d1				; (9-15: to the left by 16 less it)
	sub.b	d0,d1
	move.b	d1,d0
	move.w	BB_MID(sp),d1
	bmi.s	.lm
	move.b	d0,d1
	move.w	d1,BB_MID(sp)
.lm:
.rowl:	move.w	a6,d7
	swap	d7
	move.w	(a0)+,d7
	and.w	BB_FWM(sp),d7
	movea.w	d7,a6
	bcoll
	move.w	BB_MID(sp),d1
	bmi.w	.lastl
	move.w	d1,d0
.midl:	move.w	a6,d7
	swap	d7
	move.w	(a0)+,d7
	movea.w	d7,a6
	bcoll
	subi.w	#$100,d0
	bcc.w	.midl
.lastl:	tst.b	BB_LAST(sp)
	beq.w	.eorl
	move.w	a6,d7
	swap	d7
	move.w	(a0)+,d7
	and.w	BB_LWM(sp),d7
	movea.w	d7,a6
	bcoll
.eorl:	move.w	BB_SMOD(sp),d1
	adda.w	d1,a0
	adda.w	d1,a2
	adda.w	d1,a3
	adda.w	d1,a4
	adda.w	d1,a5
	adda.w	BB_DMOD(sp),a1
	subq.w	#1,BB_ROWS(sp)
	bne.w	.rowl
.out:	lea	32(sp),sp
	movem.l	(sp)+,d0-d7/a0-a6
	rts


; ST_SHADE: a fighter's shadow (wide.i shd_one: the blitter's four blits, a plane each, in one pass): his picture's
; mask's rows, one in so many from its last up, through a checkerboard, onto the screen in colour 1 (plane 0 set,
; the others cleared). a0 = the mask's first row read, a2 = the checkerboard's row, a4 = the screen's first plane
; there, d6 = words a row, d3 = rows, d5 = the shift, d7 = the last word's mask, d0 = the bytes from a mask's row
; back to the next one read, d1 = the checkerboard's bytes a row. As the blitter did it (the mask shifted right,
; its bits carried from word to word and row to row; the last word masked before the shift). All registers kept;
; its place marked.
st_shade:
	movem.l	d0-d7/a0-a6,-(sp)
	tst.w	d6
	ble.s	.out
	tst.w	d3
	ble.s	.out
	movem.l	d0-d1/a0/a2,-(sp)
	movea.l	a4,a0
	move.w	d6,d2
	bsr.w	dm_mark_at
	movem.l	(sp)+,d0-d1/a0/a2
	move.w	8+2(sp),d2			; (d2, d3 as they came: dm_mark_at used them)
	move.w	12+2(sp),d3
	movea.l	a4,a1				; a1: the screen
	add.w	d6,d0
	add.w	d6,d0
	movea.w	d0,a3				; a3: back from a mask's row's end to the next row read
	sub.w	d6,d1
	sub.w	d6,d1
	movea.w	d1,a5				; a5: on to the checkerboard's next row
	moveq	#40,d0
	sub.w	d6,d0
	sub.w	d6,d0
	movea.w	d0,a6				; a6: to the screen's
	moveq	#0,d2
	subq.w	#1,d3
.row:	move.w	d6,d1
	subq.w	#1,d1
.col:	swap	d2
	move.w	(a0)+,d2
	tst.w	d1
	bne.s	.nl
	and.w	d7,d2
.nl:	move.l	d2,d0
	lsr.l	d5,d0
	and.w	(a2)+,d0			; the shadow's pixels of this word
	beq.s	.none
	or.w	d0,(a1)
	not.w	d0
	and.w	d0,8000(a1)
	and.w	d0,16000(a1)
	and.w	d0,24000(a1)
.none:	addq.l	#2,a1
	dbf	d1,.col
	suba.w	a3,a0
	adda.w	a5,a2
	adda.w	a6,a1
	dbf	d3,.row
.out:	movem.l	(sp)+,d0-d7/a0-a6
	rts
