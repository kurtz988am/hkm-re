; st_blit.i - the Amiga's blitter stood in for by the processor, for the game's routines that program it (pack.i
; bob_blit_packed, hud.i hud_blit, wide.i stage_restore and shd_one, starter.i st_draw, stage_anim.i sa_ride):
; on the ST their base register holds ST_CHIPS (src/st_abi.i), a block of memory in the chips' place: what they
; write to the blitter's registers stays there, the "busy" bit they wait on reads 0, and after the write to
; BLTSIZE they call ST_BLIT, which does the blit from those registers. The blits the game makes: ascending, no
; fill, no line; A alone to D ($09F0: a copy, shifted or not), or A, B, C and D by any minterm ($CA the cookie
; cut, $2A and $EA the shadows': their own short ways; any other by its eight terms). As the blitter does it: A's
; first and last word of a row masked before the shift, the bits shifted out of a word carried into the next,
; across the rows too; the modulos signed; the pointers left where the blit ended. Any other use: an illegal
; instruction (the fault's record says where).
; All registers kept. A whole word copy costs 20 cycles a word, a shifted one about 60, a cookie cut or a shadow's
; about 100: for what is small or seldom (the fighters' pictures have their own routine, st_bob.i; the stage's
; copy is st_dirty.i's).
BL_WORDS	equ	$f0			; (the block's unused words: a row's words less 1, the rows left)
BL_ROWS		equ	$f2
BL_SLOW		equ	$fe			; (a byte, ne: every A B C D blit by its eight terms: a test's reference)

st_blit:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	(chips).l,a6
	move.w	$58(a6),d7
	moveq	#$3f,d6
	and.w	d7,d6				; words a row (0: 64)
	bne.s	.w
	moveq	#64,d6
.w:	lsr.w	#6,d7				; rows (0: 1,024)
	bne.s	.h
	move.w	#1024,d7
.h:	subq.w	#1,d6
	move.w	d6,BL_WORDS(a6)
	move.w	d7,BL_ROWS(a6)
	move.l	$54(a6),d0			; into one of the game's screens: its place marked (st_dirty.i)
	cmpi.l	#$70000,d0
	bcs.s	.nm
	cmpi.l	#$80000,d0
	bcc.s	.nm
	movem.l	d6-d7/a6,-(sp)
	movea.l	d0,a0
	move.w	d6,d2
	addq.w	#1,d2
	move.w	d7,d3
	move.w	d2,d1				; (rows upwards, a negative modulo: from its last row)
	add.w	d1,d1
	add.w	$66(a6),d1
	bpl.s	.dn
	move.w	d3,d1
	subq.w	#1,d1
	mulu	#40,d1
	suba.l	d1,a0
.dn:	bsr.w	dm_mark_at
	movem.l	(sp)+,d6-d7/a6
.nm:	movea.l	$50(a6),a0			; A, B, C, D
	movea.l	$4c(a6),a1
	movea.l	$48(a6),a2
	movea.l	$54(a6),a3
	move.w	$40(a6),d5
	move.w	d5,d4
	rol.w	#4,d5
	andi.w	#15,d5				; d5: A's shift
	btst	#1,$43(a6)			; (descending: never asked for)
	bne.w	.bad
	andi.w	#$0fff,d4
	cmpi.w	#$09f0,d4
	beq.s	.copy
	move.w	d4,d0
	andi.w	#$0f00,d0
	cmpi.w	#$0f00,d0
	beq.w	.abcd
.bad:	illegal

; A to D
.copy:	tst.w	d5
	bne.s	.cs
	cmpi.l	#-1,$44(a6)
	bne.s	.cs
.cr:	move.w	d6,d4				; whole words
.cw:	move.w	(a0)+,(a3)+
	dbf	d4,.cw
	adda.w	$64(a6),a0
	adda.w	$66(a6),a3
	subq.w	#1,d7
	bne.s	.cr
	bra.w	.done
.cs:	moveq	#0,d0				; shifted or masked (d0: the word before in its high half)
.csr:	move.w	d6,d4
	swap	d0
	move.w	(a0)+,d0
	and.w	$44(a6),d0
	bra.s	.csi
.csw:	swap	d0
	move.w	(a0)+,d0
.csi:	tst.w	d4
	bne.s	.csm
	and.w	$46(a6),d0
.csm:	move.l	d0,d2
	lsr.l	d5,d2
	move.w	d2,(a3)+
	dbf	d4,.csw
	adda.w	$64(a6),a0
	adda.w	$66(a6),a3
	subq.w	#1,d7
	bne.s	.csr
	bra.w	.done

; A, B, C to D (d2 = A, d3 = B, d7 = C: d2 = D): the three minterms the game uses each in its own loop; any other
; (or all, when the byte at BL_SLOW is set: a test's reference) by its eight terms
.abcd:	move.w	$42(a6),d6
	rol.w	#4,d6
	andi.w	#15,d6				; d6: B's shift
	moveq	#0,d0
	moveq	#0,d1
	tst.b	BL_SLOW(a6)
	bne.w	.lgen
	cmpi.b	#$ca,d4
	beq.s	.lcut
	cmpi.b	#$2a,d4
	beq.w	.lclr
	cmpi.b	#$ea,d4
	beq.w	.lset
	bra.w	.lgen
blabcd	macro
.ar\@:	move.w	BL_WORDS(a6),d4
	swap	d0
	move.w	(a0)+,d0
	and.w	$44(a6),d0
	bra.s	.ai\@
.aw\@:	swap	d0
	move.w	(a0)+,d0
.ai\@:	tst.w	d4
	bne.s	.am\@
	and.w	$46(a6),d0
.am\@:	move.l	d0,d2
	lsr.l	d5,d2
	swap	d1
	move.w	(a1)+,d1
	move.l	d1,d3
	lsr.l	d6,d3
	move.w	(a2)+,d7
	\1
	move.w	d2,(a3)+
	dbf	d4,.aw\@
	adda.w	$64(a6),a0
	adda.w	$62(a6),a1
	adda.w	$60(a6),a2
	adda.w	$66(a6),a3
	subq.w	#1,BL_ROWS(a6)
	bne.s	.ar\@
	endm
blcut	macro					; AB + A'C: ((B ^ C) & A) ^ C
	eor.w	d7,d3
	and.w	d3,d2
	eor.w	d7,d2
	endm
blclr	macro					; C & ~(AB)
	and.w	d3,d2
	not.w	d2
	and.w	d7,d2
	endm
blset	macro					; C | AB
	and.w	d3,d2
	or.w	d7,d2
	endm
blgen	macro
	bsr.w	.gen
	endm
.lcut:	blabcd	blcut
	bra.w	.done
.lclr:	blabcd	blclr
	bra.w	.done
.lset:	blabcd	blset
	bra.w	.done
.lgen:	blabcd	blgen
.done:	move.l	a0,$50(a6)
	move.l	a1,$4c(a6)
	move.l	a2,$48(a6)
	move.l	a3,$54(a6)
	movem.l	(sp)+,d0-d7/a0-a6
	rts

.gen:	movem.l	d0-d1/d4-d6,-(sp)		; any minterm: its eight terms (bit: A x 4 + B x 2 + C)
	move.b	$41(a6),d6
	moveq	#0,d0
	moveq	#7,d1
.g:	btst	d1,d6
	beq.s	.gn
	move.w	d2,d4
	btst	#2,d1
	bne.s	.ga
	not.w	d4
.ga:	move.w	d3,d5
	btst	#1,d1
	bne.s	.gb
	not.w	d5
.gb:	and.w	d5,d4
	move.w	d7,d5
	btst	#0,d1
	bne.s	.gc
	not.w	d5
.gc:	and.w	d5,d4
	or.w	d4,d0
.gn:	dbf	d1,.g
	move.w	d0,d2
	movem.l	(sp)+,d0-d1/d4-d6
	rts
