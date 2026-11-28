; cue_size.i - hit cues by strength (the remaster, with extra RAM; user 2026-11-01's backlog, "Option 1 please"
; 2026-11-16): a light blow's BAM! POW! ZAP! UGH! (the fx frames 0-3) smaller, a strong one's bigger, the medium
; the sheet's own. Their pictures (assets/kit/fx/cue_sizes.py; content/cues.py --sizes: a table of 8, frame x 2
; + strong, each its block's offset (long), W (words), H (rows); then the blocks, 4 planes and the mask, as
; memory.i fx_pack's) in the extra RAM past the animation's room (stage_anim.i sa_room: CUE_ROOM more), loaded
; with the first fight (sa_load: cue_load). engine.i tk_spark notes the blow's strength (cue_note: damage.i
; dmg_strength, the hitter's); memory.i fx_draw has cue_size draw a cue of another size itself: copied into the
; track loader's buffer (chip RAM), in its tinted picture's part (spec.i FS_TINT, its key cleared: a tint is
; made again; the blitter waited for before the copy and after the blit), placed with its middle on the sheet's
; one's, drawn with its own W and H. A stock A500: no room, the
; sheet's size always.
CUE_ROOM	equ	$1a00			; (6.5 KB: the 8 blocks 5,980 bytes, unpacked in place)
CUE_KEY		equ	142*$1800+$200		; its file's key (build.py: the remaster, ANIM)

; engine.i tk_spark (a0: the spark, D_0022C6 on slot 2 for slot 1's blow, D_002316 on slot 1 for slot 2's).
cue_note:
	movem.l	d0-d2/a6,-(a7)
	lea	(D_002226).l,a6
	moveq	#0,d0
	cmpa.l	#D_0022c6,a0
	beq.b	.s
	lea	(D_002276).l,a6
	moveq	#1,d0
.s:	jsr	(dmg_strength).l		; (d1: 0 light, 1 medium, 2 strong)
	lea	cue_str(pc),a6
	move.b	d1,(a6,d0.w)
	movem.l	(a7)+,d0-d2/a6
	rts

; stage_anim.i sa_load, the block there (d1 = sa_buf): the sizes' file, once.
cue_load:
	tst.l	cue_at
	bne.b	.r
	movem.l	d1/a0-a1,-(a7)
	add.l	#ANIM_ROOM,d1
	lea	cue_entry(pc),a0
	move.l	d1,(a0)
	jsr	(disk_load_at).l
	lea	cue_at(pc),a1
	move.l	d1,(a1)
	movem.l	(a7)+,d1/a0-a1
.r:	rts

; memory.i fx_draw (a6 the fx actor, a5 its entry): ne if drawn here (a hit cue of a light or strong blow, the
; sizes loaded), else eq (fx_draw goes on).
cue_size:
	move.w	$4(a6),d0
	cmp.w	#4,d0
	bcc.w	.no
	move.l	cue_at(pc),d1
	beq.w	.no
	movem.l	d2-d5/a0-a2/a5,-(a7)
	movea.l	d1,a1				; a1: the file
	moveq	#0,d1
	cmpa.l	#D_0022c6,a6
	beq.b	.s
	moveq	#1,d1
.s:	lea	cue_str(pc),a0
	move.b	(a0,d1.w),d1
	subq.b	#1,d1
	beq.w	.med				; (medium: the sheet's)
	add.w	d0,d0				; (frame x 2, + 1 strong)
	tst.b	d1
	bmi.b	.l
	addq.w	#1,d0
.l:	lsl.w	#3,d0
	lea	(a1,d0.w),a0
	move.w	4(a0),d4			; d4: W, d5: H
	move.w	6(a0),d5
	adda.l	(a0),a1				; a1: its block in the extra RAM
	bsr.w	cue_wblit
	lea	(FS_TINT).l,a2			; copied into chip RAM: the buffer's tinted picture's part (not
	clr.l	(fs_bkey).l			; its first: pack.i mir_pick keeps a flipped picture there, and
	move.w	d4,d0				; Shepski's latch came out the cue's bytes, user 2026-11-17)
	mulu.w	d5,d0
	mulu.w	#5,d0				; (words: 4 planes and the mask)
	subq.w	#1,d0
.c:	move.w	(a1)+,(a2)+
	dbf	d0,.c
	lea	(FS_TINT).l,a1
	move.w	d4,d1				; as fx_draw, with its W and H
	add.w	d1,d1
	move.w	d1,(src_stride).l
	move.w	d1,$38(a6)
	mulu.w	d5,d1
	move.l	d1,(src_plane).l
	lsl.l	#2,d1
	move.l	d1,(src_mask).l
	move.w	$0(a6),d0			; x: the sheet's, less half its width more
	lsl.w	#3,d0
	move.w	$2(a5),d1
	tst.w	$8(a6)
	beq.b	.x
	addi.w	#$10,d0
	move.w	d1,d2
	lsl.w	#4,d2
	sub.w	d2,d0
.x:	sub.w	d4,d1
	lsl.w	#3,d1
	add.w	d1,d0
	sub.w	(view_x).l,d0
	move.w	d0,(bob_x).l
	move.w	$2(a6),d0			; y: its middle the sheet's
	sub.w	(view_y).l,d0
	move.w	$6(a5),d1
	add.w	$4(a5),d1
	sub.w	d1,d0
	move.w	d5,d1
	sub.w	$4(a5),d1
	asr.w	#1,d1
	sub.w	d1,d0
	move.w	d0,(bob_y).l
	lea	cue_ent(pc),a5			; its own W and H (the blit read the sheet's: a strong one cut to
	move.w	d4,2(a5)			; the medium's box, a light one read past its rows)
	move.w	d5,4(a5)
	jsr	(bob_blit_packed).l
	bsr.w	cue_wblit
	movem.l	(a7)+,d2-d5/a0-a2/a5
	moveq	#1,d0				; (ne: drawn)
	rts
.med:	movem.l	(a7)+,d2-d5/a0-a2/a5
.no:	moveq	#0,d0
	rts

cue_wblit:					; the blitter idle
	btst	#14,(CHIPS+2).l
.w:	btst	#14,(CHIPS+2).l
	bne.b	.w
	rts

cue_ent:	dc.w	0,0,0,0			; (the sized cue's entry for bob_blit_packed: W at +2, H at +4)
cue_at:		dc.l	0			; the sizes' file in the extra RAM (0: none)
cue_entry:	dc.l	0,CUE_ROOM,CUE_KEY	; its load (disk_load_at)
cue_str:	dc.b	1,1			; the last cue's blow's strength: slot 2's spark (slot 1's blow), slot 1's
	even
