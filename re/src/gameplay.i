; gameplay.i - fight changes (CONTENT builds). Included by content.i.
; Fighter structures: Kwon D_002226, enemy D_002276 ($50 bytes each): +0 x (8-pixel units: the
; fighter's back edge), +2 y (feet; $BC = floor), +4 frame, +8 facing (1 = flipped, facing
; left), +$38 width of the frame last drawn (in x units: 2 per 16-pixel word), +$3C falling,
; +$3E hit this pass, +$40 lying. A frame is drawn from 8x to 8x + 16w unflipped, from
; 8x + 16 - 16w to 8x + 16 flipped (draw_frame). $45E: the fighter being updated is to the
; right of the other (it faces left).

; ---- Full-width arena -------------------------------------------------------------------------
; The original kept backs within x 8..31 (64 and 56 pixels short of the screen edges): room for
; any frame up to 80 pixels to turn round without leaving the screen. Now a fighter walks until
; its back (or, walking forwards, its front) meets the screen edge, and fight_clamp keeps every
; frame, after any turn, inside the screen. The four step limits of L_00350e / L_003534, each
; in place of a "cmpi.w #n,$0(a6)", leave the flags for the original's branch.
arena_back_right:				; $3518, facing left, stepping right (back): was 31
	ifnd	AV
	cmpi.w	#38,$0(a6)			; bcc: no step at 38 (right edge at 320)
	rts
	else					; the remaster: at the arena's edge or as far from
	movem.l	d0-d3,-(a7)			; the other as the screen allows (wide.i ar_lim)
	moveq	#1,d0
	move.w	$38(a6),d3
	jsr	(ar_lim).l
	asr.w	#7,d2
	move.w	$0(a6),d0
	cmp.w	d2,d0
	movem.l	(a7)+,d0-d3
	rts
	endc
arena_front_right:				; $3528, facing right, stepping right: was 29
	move.l	d0,-(a7)			; bcs: step while the front stays on screen
	move.w	$0(a6),d0			; (x + width < 40)
	add.w	$38(a6),d0
	ifnd	AV
	cmp.w	#40,d0
	else
	cmp.w	(arena_w).l,d0			; (the remaster: the arena's, wide.i)
	endc
	movem.l	(a7)+,d0			; (movem keeps the flags)
	rts
arena_back_left:				; $353E, facing right, stepping left (back): was 9
	ifnd	AV
	cmpi.w	#1,$0(a6)			; bcs: no step at 0
	rts
	else					; the remaster: as arena_back_right
	movem.l	d0-d3,-(a7)
	moveq	#0,d0
	move.w	$38(a6),d3
	jsr	(ar_lim).l
	add.w	#127,d1
	asr.w	#7,d1
	addq.w	#1,d1
	move.w	$0(a6),d0
	cmp.w	d1,d0
	movem.l	(a7)+,d0-d3
	rts
	endc
arena_front_left:				; $354E, facing left, stepping left: was 11
	move.l	d0,-(a7)			; bcc: step while the front stays on screen
	move.w	$0(a6),d0			; (x + 1 >= width)
	addq.w	#1,d0
	cmp.w	$38(a6),d0
	movem.l	(a7)+,d0
	rts

; End of the fighters' update (L_002f92, $2FF4, in place of "lea D_002226(pc),a6 / move.w
; $0(a6),d0"): each fighter, and each hit spark on display, back inside the screen for the
; frame it is about to show, with its facing for this pass (a turn moves the frame to the other
; side of x).
; Exception: a fighter facing away from the other one (only ever mid-spin, e.g. a spinning kick
; turned towards the wall) is left where it is and its frame runs off the screen edge, clipped
; by blit_bob (Tiertex's left / right clipping: first- and last-word masks), instead of the
; fighter being pushed off the wall.
fight_clamp:
	movem.l	d0-d3/a0-a1/a6,-(a7)
	lea	(D_002226).l,a6
	movea.l	(cur_player_frames).l,a0
	move.w	($45e).l,d2			; facing the enemy: 1 if right of it (here $45E
	bsr.b	.fighter			; is Kwon's view, as set by L_002f68)
	lea	(D_002276).l,a6
	movea.l	(cur_enemy_frames).l,a0
	move.w	($45e).l,d2
	eori.w	#1,d2
	bsr.b	.fighter
	lea	(D_0022c6).l,a6			; hit sparks (never flipped)
	bsr.b	.spark
	lea	(D_002316).l,a6
	bsr.b	.spark
	movem.l	(a7)+,d0-d3/a0-a1/a6
	lea	(D_002226).l,a6			; the replaced instructions
	move.w	$0(a6),d0
	rts
.fighter:
	cmp.w	$8(a6),d2			; facing the other fighter: clamp; turned away (only
	beq.b	.clamp				; ever mid-spin, attack or not): may clip
	rts
.spark:	tst.w	$6(a6)				; on display?
	beq.b	.r
	lea	(frames_fx).l,a0
.clamp:	move.w	$4(a6),d0			; the frame draw_actor will show
	cmp.w	#$12,d0
	bcc.b	.r
	lsl.w	#3,d0
	tst.w	(a0,d0.w)			; (an empty entry: draw_actor shows frame $10)
	bne.b	.w
	move.w	#$10*8,d0
.w:	move.w	2(a0,d0.w),d1			; width in words
	add.w	d1,d1				; ... in x units
	ifd	AV
	cmpa.l	#D_0022c6,a6			; the remaster: a fighter within the arena and on the
	beq.b	.sp				; screen with the other (wide.i ar_lim)
	cmpa.l	#D_002316,a6
	beq.b	.sp
	jsr	(en_side).l			; (his side by the x's, not his facing: Hans's throw keeps
	move.w	d1,d3				; it, hans.i)
	jsr	(ar_lim).l
	add.w	#127,d1
	asr.w	#7,d1
	asr.w	#7,d2
	move.w	d2,d3
	move.w	d1,d2
	bra.b	.lim
.sp:	moveq	#0,d2				; a spark: within the arena
	move.w	(arena_w).l,d3
	sub.w	d1,d3
	else
	moveq	#0,d2				; lo, hi: facing right
	moveq	#40,d3
	sub.w	d1,d3
	tst.w	$8(a6)
	beq.b	.lim
	move.w	d1,d2				; facing left
	subq.w	#2,d2
	moveq	#38,d3
	endc
.lim:	cmp.w	d2,d3				; (a frame wider than the screen: leave it)
	blt.b	.r
	move.w	$0(a6),d0
	cmp.w	d2,d0
	bge.b	.hi
	move.w	d2,$0(a6)
.hi:	cmp.w	d3,d0
	ble.b	.r
	move.w	d3,$0(a6)
.r:	rts
