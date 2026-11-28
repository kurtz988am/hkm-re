; mg_res.i - Miguel's resident part (miguel.i: his slot's room; user 2026-11-08): his drawing (the held cape,
; flying, on the floor: mg_post, through his slot's) and the helpers his slot calls (jsr). In the free area
; past the box tables (hkm.s), AV builds.

; a6 = Miguel: a2 = his state
mg_state:
	lea	(fs_state).l,a2
	cmpa.l	#D_002226,a6
	beq.b	.r
	lea	FS_SLEN(a2),a2
.r:	rts

; (mg_mid: jumps.i, by side_mid, in the overlay's fight half: 2026-11-12, the box tables' area full with
; Shepski's two new sounds' files)

; pack.i draw_frame_new, a6 a fighter just drawn (spec.i fs_post; bob_x, bob_y: his picture's place on the
; screen, as drawn): Miguel's: his cape flying (frame 31's top rows), on the floor (its floor rows), or held,
; the cape for his picture (mg_capes) at its place, mirrored with him (frame 31's floor rows not)
mg_post:
	movem.l	d0-d7/a0-a6,-(a7)
	cmpa.l	#D_002226,a6
	beq.b	.k
	cmpa.l	#D_002276,a6
	bne.w	.r
.k:	jsr	(en_char).l
	cmp.w	#CHAR_MIGUEL_,d0
	bne.w	.r
	bsr.w	mg_state
	bsr.w	mg_dir
	tst.w	SLOT_TABLE+MG_F_PROPS*8+4(a3)	; (his table not yet the remaster's, the round's very start:
	beq.w	.r				; frame 17 Tiertex's stance, drawn whole as his cape; user)
	move.b	MG_CAPE(a2),d0
	beq.w	.held
	moveq	#MG_F_PROPS,d3
	cmp.b	#MG_FLY,d0
	bne.b	.fl
	lea	(D_002366).l,a1			; flying: at the thrown object
	tst.w	$6(a1)
	beq.w	.r
	cmpi.b	#FR_CAPE,(fr_kind).l
	bne.w	.r
	move.w	(a1),d2
	lsl.w	#3,d2
	move.w	$2(a1),d4
	moveq	#MG_P_FLY,d7
	moveq	#MG_P_FLY_H,d1
	bra.b	.wd
.fl:	cmp.b	#MG_GHOST,d0			; on its way, the missile coming: its own place
	bne.b	.fh
	move.w	MG_CX(a2),d2
	lsl.w	#3,d2
	move.w	MG_TIME(a2),d4
	moveq	#MG_P_FLY,d7
	moveq	#MG_P_FLY_H,d1
	bra.b	.wd
.fh:	cmp.b	#MG_HEAD,d0
	beq.w	.r
	move.w	MG_CX(a2),d2			; on the floor: centred there
	sub.w	#24,d2
	move.w	#EN_FLOOR,d4
	moveq	#MG_P_FLOOR,d7
	moveq	#MG_P_FLOOR_H,d1
.wd:	bsr.w	mg_part				; (d2: its left, d4: its bottom, the world's)
	beq.w	.r
	sub.w	(view_x).l,d2
	move.w	d4,d1
	sub.w	4(a5),d1
	sub.w	(view_y).l,d1
	jsr	(stage_dy).l
	sub.w	d0,d1
	bsr.w	mg_blit
	bra.w	.r
.held:	move.w	$4(a6),d0			; his picture: its cape
	lea	(mg_capes).l,a0			; (mg_capes.i: in song 1's place, its room here taken)
.f:	move.b	(a0)+,d1
	bmi.w	.r
	cmp.b	d0,d1
	beq.b	.got
	addq.l	#5,a0
	bra.b	.f
.got:	moveq	#0,d3				; d3: the cape's frame, d4: its x, d5: its y
	move.b	(a0)+,d3
	move.b	(a0)+,d4
	ext.w	d4
	moveq	#0,d5
	move.b	(a0)+,d5
	lsl.w	#3,d0				; his picture's entry: W, H
	lea	SLOT_TABLE(a3),a4
	adda.w	d0,a4
	moveq	#0,d7				; d7: the part's first row in the cape's frame, d1: its rows
	move.b	(a0)+,d7			; (0: all of the frame; a frame holds one cape, or several one
	moveq	#0,d1				; under the other: frame 31's floor rows, the walk's two)
	move.b	(a0)+,d1
	bne.b	.e
	moveq	#-1,d1
.e:	bsr.w	mg_part				; a1: its block (rows on), a5: the part's entry
	beq.w	.r
	move.w	(bob_y).l,d1			; its top: his bottom row less y, less its height
	add.w	4(a4),d1
	sub.w	d5,d1
	sub.w	4(a5),d1
	move.w	(bob_x).l,d2
	tst.w	$8(a6)
	bne.b	.left
	add.w	d4,d2				; facing right: x from his left edge
	bra.b	.blit
.left:	move.w	2(a4),d0			; facing left: mirrored about his picture (its right edge,
	sub.w	2(a5),d0			; less x), its mirror
	lsl.w	#4,d0
	add.w	d0,d2
	sub.w	d4,d2
	cmp.w	#MG_F_PROPS,d3
	beq.b	.blit
	adda.l	d6,a1
.blit:	bsr.w	mg_blit
.r:	movem.l	(a7)+,d0-d7/a0-a6
	rts

; d3 = a frame, d7 = its part's first row, d1 = its rows (-1: all), a3 = the directory that holds it: a1 =
; its block from that row, a5 = the part's entry (W, H), its layout set (src_stride, src_plane, src_mask:
; the whole block's); eq if the frame has no picture
mg_part:
	movem.l	d0/d2/a4,-(a7)
	move.w	d3,d0
	lsl.w	#3,d0
	lea	SLOT_TABLE(a3),a4
	adda.w	d0,a4
	tst.w	4(a4)
	beq.b	.r
	lsr.w	#1,d0				; (its pointer: 4 x frame)
	movea.l	(a3,d0.w),a1
	move.w	2(a4),d0			; the block's layout
	add.w	d0,d0
	move.w	d0,(src_stride).l
	move.w	d0,d2				; (the part's offset: its first row's)
	mulu.w	d7,d2
	adda.l	d2,a1
	mulu.w	4(a4),d0
	move.l	d0,(src_plane).l
	lsl.l	#2,d0
	move.l	d0,(src_mask).l
	lea	mg_ent(pc),a5			; the part's entry
	move.w	2(a4),2(a5)
	move.w	4(a4),4(a5)
	tst.w	d1
	bmi.b	.all
	move.w	d1,4(a5)
.all:	moveq	#1,d0				; (ne)
.r:	movem.l	(a7)+,d0/d2/a4
	rts
mg_ent:		dc.w	0,0,0,0			; (a part's entry for bob_blit_packed: W at +2, H at +4)

; a1 = the source, a5 = its entry (its layout set), d2, d1 = its place on the screen (x, top): drawn
mg_blit:
	move.w	d2,(bob_x).l
	move.w	d1,(bob_y).l
	movem.l	d0-d7/a0-a6,-(a7)
	jsr	(bob_blit_packed).l
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; (mg_capes, his pictures' held capes: mg_capes.i)
	even


