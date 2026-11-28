; boxflip.i - the HUD's portraits face into the screen (the remaster; user 2026-11-14: the portraits redone,
; all facing right on the sheet, as the select screen shows them; in a fight the right side's mirrored, as
; its fighter). In song 1's place (the "Knockdown!" sample's room, hkm.s): hud.i's own area is full.

; hud.i hud_pack, in place of "jsr (box_addr).l": d1 = the side's character, d0 = its layout (1 the left
; side's, portrait left; 0 the right side's): a0 = its box in the sheet, the right side's portrait mirrored.
box_side:
	jsr	(box_addr).l
	tst.w	d0
	bne.b	.r
	bsr.b	box_flip
.r:	rts

; a0 = a box in the sheet (12 bytes x 32 rows, its planes $1F40 apart), its portrait right: the portrait's
; panel (columns 66-92) mirrored, pixel by pixel (a byte's bit: its number modulo 8). The sheet's box stays
; so: the fight's HUD is drawn from the packed copy, the sheet loaded again after it (hud_full).
box_flip:
	movem.l	d0-d7/a0-a1,-(a7)
	moveq	#4-1,d6
.pl:	movea.l	a0,a1
	moveq	#32-1,d5
.row:	moveq	#66,d1
	moveq	#92,d2
.px:	move.w	d1,d3
	lsr.w	#3,d3
	move.w	d1,d4
	not.w	d4
	move.w	d2,d0
	lsr.w	#3,d0
	move.w	d2,d7
	not.w	d7
	btst	d4,(a1,d3.w)
	beq.b	.l0
	btst	d7,(a1,d0.w)
	bne.b	.nx
	bset	d7,(a1,d0.w)
	bclr	d4,(a1,d3.w)
	bra.b	.nx
.l0:	btst	d7,(a1,d0.w)
	beq.b	.nx
	bclr	d7,(a1,d0.w)
	bset	d4,(a1,d3.w)
.nx:	addq.w	#1,d1
	subq.w	#1,d2
	cmp.w	d2,d1
	bcs.b	.px
	lea	40(a1),a1
	dbf	d5,.row
	lea	$1f40(a0),a0
	dbf	d6,.pl
	movem.l	(a7)+,d0-d7/a0-a1
	rts
