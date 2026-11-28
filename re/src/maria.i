; maria.i - Maria's own moves (user 2026-10-31; AV builds), GAMEPLAY ENHANCED. Her slot (spec.i: the common
; layout, fs_*: assembled by build.py for SPEC_A and SPEC_B).
; Her side kick (her sweeps: down + forward + fire; down + back + fire, the spin sweep, is no move of hers:
; moves.txt [no move]): from her crouch a moment longer than anyone's sweep (user: the price of her reach),
; frame 5.
; Her spinning backfist (back + fire, user: a move of its own, no combination): a turn (her stance, facing
; away) stepping in (EN_RUSH: back held for it had taken her away, user), then the backfist (frame 17), the
; spin kick's damage and push.
; Her hip check (forward + fire where it lands: mr_close; her high kick is no use that close; user): a short
; shove with her hip (frame 20), the spin sweep's damage and its big push (moves.txt; user: it pushes him
; out to her kicking range; blocked, halved as any, user 2026-10-31: mashed, it undid every approach).
; Her blown kiss (down, down, back + fire; user: a double back tap took the backfist meant): frame 21, the
; lips from her mouth's height gliding to his (Brutus's too; Shepski's: straight, user) as Franz's bottles (slots.i fr_throw, fr_fly: FR_KISS; the fx
; sheet's frame 11: the lips, build.py); landing on a man, unblocked, he stands dazed MR_DAZE_T updates
; (as by Helga's chain: spec.i fs_daze; anyone's blow ends it), in his stance, blushing (user: the state
; shown; mr_draw), her lips on his face (FR_MARK, slots.i fr_fly); Shepski, Helga and Maria pay it no
; mind; ducked, jumped or blocked as a bottle; one at a time, MR_COOL_T updates apart.

	include	"maria_h.i"
	include	"helga_h.i"			; (their characters)
	include	"shepski_h.i"
	include	"brutus_h.i"

MR_DAZE_T	equ	16			; updates dazed by the kiss (~1 s turbo, user)
MR_COOL_T	equ	50			; updates between two kisses (user: a long cooldown)
MR_MOUTH	equ	22			; the lips' bottom: rows under his stance's top

	dc.w	CHAR_MARIA_			; her slot (spec.i: the common layout, FSX_*)
	bra.w	mr_update
	bra.w	mr_move
	dc.w	$b040,$4e75			; (push: as any; user 2026-10-31: a blocked hip
	bra.w	mr_hit				; check's halved too)
	bra.w	mr_draw
	dc.w	$b040,$4e75			; (recoil)
	dc.w	$b040,$4e75			; (post)
	bra.w	mr_ai_lands			; (lands)
	dc.w	$b040,$4e75			; (special)
	dc.w	$b040,$4e75			; (fly)
	dc.w	$b040,$4e75			; (ai plan)

; a6 = Maria: a2 = her state
mr_state:
	lea	(fs_state).l,a2
	cmpa.l	#D_002226,a6
	beq.b	.r
	lea	FS_SLEN(a2),a2
.r:	rts

; engine.i engine_fighter, every update of a6 (a5 the other): anyone's daze first (spec.i fs_daze: ne, the
; update done), then the kiss's motion (down, down) and cooldown: eq (the engine goes on).
mr_update:
	jsr	(fs_daze).l
	beq.b	.free
	rts
.free:	movem.l	d0-d2/a2,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.r
	bsr.b	mr_state
	tst.w	$20(a6)				; (no move: the next back + fire not the kiss yet)
	bne.b	.c
	clr.w	MR_KISS(a2)
.c:	tst.w	MR_COOL(a2)
	beq.b	.m
	subq.w	#1,MR_COOL(a2)
.m:	moveq	#0,d2				; down: d2 1 held, 2 pressed (not held the update
	btst	#2,$7(a6)			; before)
	beq.b	.up
	moveq	#1,d2
	tst.b	MR_PREV(a2)
	bne.b	.held
	moveq	#2,d2
.held:	st	MR_PREV(a2)
	bra.b	.go
.up:	sf	MR_PREV(a2)
.go:	move.w	MR_STAGE(a2),d0			; a tap of down (let go within tm_rise), a second
	beq.b	.s0				; press within the window (2 tm_rise + tm_1, ~0.9
	cmp.w	#2,d0				; s): armed for that window (stage 3: mr_move, back +
	bcs.b	.s1				; fire). User: easier than within 0.6 s; presses, not
	beq.b	.s2				; a crouch held, so crouching then a backfist stays
	bra.b	.age				; one (scratchpad kiss_input.py: kisses 95-100%,
.s0:	cmp.w	#2,d2				; backfists after a crouch or a block none)
	bne.b	.r
	move.w	#1,MR_STAGE(a2)
	move.w	(tm_rise).l,MR_TIME(a2)
	bra.b	.r
.s1:	tst.w	d2
	bne.b	.age
	move.w	#2,MR_STAGE(a2)
	bra.b	.win
.s2:	cmp.w	#2,d2
	bne.b	.age
	move.w	#3,MR_STAGE(a2)
.win:	move.w	(tm_rise).l,d1
	add.w	d1,d1
	add.w	(tm_1).l,d1
	move.w	d1,MR_TIME(a2)
	bra.b	.r
.age:	subq.w	#1,MR_TIME(a2)
	bhi.b	.r
	clr.w	MR_STAGE(a2)
.r:	movem.l	(a7)+,d0-d2/a2
	cmp.w	d0,d0				; (eq)
	rts

; engine.i en_move, a0 = the record of the move in slot a2 (a6 Maria): hers, as above.
mr_move:
	tst.w	(opt_gameplay).l
	beq.w	.r
	movem.l	d0/a1-a2,-(a7)
	lea	$20(a6),a1			; (the floor move's slot, not the jump attack's)
	cmpa.l	a1,a2
	bne.w	.x
	move.w	2(a2),d0			; d0: 0 on its first update
	or.w	4(a2),d0
	cmpi.w	#EM_KICK,(a2)			; close: the hip check
	bne.b	.nk
	tst.w	d0
	bne.w	.x
	bsr.w	mr_close
	beq.w	.x
	move.w	#EM_SPINSWEEP,(a2)
.nk:	cmpi.w	#EM_SPINSWEEP,(a2)
	bne.b	.ns
	lea	mv_hip_o(pc),a0
	bra.b	.pick
.ns:	cmpi.w	#EM_SWEEP,(a2)
	bne.b	.nw
	lea	mv_skick_o(pc),a0
	bra.b	.pick
.nw:	cmpi.w	#EM_SPINKICK,(a2)
	bne.b	.x
	movea.l	a2,a1
	bsr.w	mr_state
	tst.w	d0				; its start: the kiss if armed and cooled down (kept
	bne.b	.k				; to its end: en_move runs more than once a start)
	cmpi.w	#3,MR_STAGE(a2)
	bne.b	.k
	clr.w	MR_STAGE(a2)
	tst.w	MR_COOL(a2)
	bne.b	.k
	tst.w	(D_002366+6).l			; (the thrown object busy, a bottle or her lips: the
	bne.b	.k				; backfist, her rest not spent; user, against Franz)
	move.w	#MR_COOL_T,MR_COOL(a2)
	st	MR_KISS(a2)
	bsr.w	mr_throw
.k:	tst.w	MR_KISS(a2)
	movea.l	a1,a2
	bne.b	.ks
	lea	mv_bfist_o(pc),a0
	bra.b	.pick
.ks:	lea	mv_kiss_o(pc),a0
.pick:	tst.b	(turbo).l			; (turbo: the record in ticks, MR_T after it)
	beq.b	.x
	lea	MR_T(a0),a0
.x:	movem.l	(a7)+,d0/a1-a2
.r:	rts

; a6 = Maria: ne if the hip check would land from here (frame 20's boxes on the other's body: engine.i
; bx_touching; the walk stops her about there, user: in close, her high kick is no use)
mr_close:
	movem.l	d0-d7/a0-a6,-(a7)
	lea	(D_002226).l,a5
	cmpa.l	a5,a6
	bne.b	.o
	lea	(D_002276).l,a5
.o:	move.w	$4(a6),d7
	move.w	#$14,$4(a6)
	jsr	(bx_touching).l
	sne	d0
	move.w	d7,$4(a6)
	tst.b	d0
	movem.l	(a7)+,d0-d7/a0-a6		; (movem keeps the flags)
	rts

; a6 = Maria: the lips, towards the other's mouth, as Franz's bottle (slots.i fr_throw), fx frame 11;
; none if the thrown object is busy (a bottle, a banner).
mr_throw:
	movem.l	d0-d1/a0-a2,-(a7)
	lea	(D_002366).l,a1
	tst.w	$6(a1)
	bne.b	.r
	lea	(D_002276).l,a2
	cmpa.l	a2,a6
	bne.b	.o
	lea	(D_002226).l,a2
.o:	move.l	a2,(fr_target).l
	move.b	#FR_KISS,(fr_kind).l
	jsr	(en_landed).l			; (a throw: no whiff, engine.i)
	move.w	(a6),d0
	cmp.w	(a2),d0
	bcc.b	.l
	move.w	#1,$3e(a1)
	addq.w	#4,d0
	bra.b	.x
.l:	move.w	#2,$3e(a1)
	subq.w	#1,d0
.x:	move.w	d0,(a1)
	clr.w	$8(a1)
	move.w	(tm_thrown).l,$6(a1)
	move.w	#11,$4(a1)
	movea.l	a6,a0				; from her mouth (MR_MOUTH rows under her stance's
	bsr.b	mr_mouth			; top) ...
	move.w	d0,$2(a1)
	move.w	d0,$10(a1)
	move.w	d0,$12(a1)			; (their glide, undulating: slots.i fr_fly)
	clr.w	$14(a1)
	cmpi.w	#CHAR_SHEPSKI_,d1		; ... to his (user: Brutus's too, low; Shepski's:
	beq.b	.r				; straight), slots.i fr_fly
	movea.l	a2,a0
	bsr.b	mr_mouth
	move.w	d0,$10(a1)
.r:	movem.l	(a7)+,d0-d1/a0-a2
	rts

; a0 = a fighter: d0 = his mouth's y (MR_MOUTH rows under his stance's top), d1 = the other's character
mr_mouth:
	move.l	a3,-(a7)
	lea	(KWON_DIR+SLOT_TABLE+$f*8).l,a3
	move.w	(slot_char+2).l,d1
	cmpa.l	#D_002226,a0
	beq.b	.t
	lea	(ENEMY_DIR+SLOT_TABLE+$f*8).l,a3
	move.w	(slot_char).l,d1
.t:	move.w	#EN_FLOOR+MR_MOUTH,d0
	sub.w	4(a3),d0
	movea.l	(a7)+,a3
	rts

; slots.i fr_fly, the lips (a1) on a5's body (a6 Maria): gone; a man not blocking them dazed.
mr_hit:
	movem.l	d0-d1/a0,-(a7)
	lea	(slot_char).l,a0		; (Shepski, Helga, Maria: no matter)
	cmpa.l	#D_002226,a5
	beq.b	.c
	addq.l	#2,a0
.c:	move.w	(a0),d0
	cmp.w	#CHAR_SHEPSKI_,d0
	beq.w	.r
	cmp.w	#CHAR_HELGA_,d0
	beq.w	.r
	cmp.w	#CHAR_MARIA_,d0
	beq.w	.r
	cmpi.w	#EN_FLOOR,$2(a5)		; blocked: on the floor and free, back held (away
	bne.b	.hit				; from her), not up (as blocks.i bk_bottle)
	move.w	$20(a5),d0
	or.w	$1e(a5),d0
	or.w	$1a(a5),d0
	or.w	$3e(a5),d0
	bne.b	.hit
	move.w	$6(a5),d0
	btst	#3,d0
	bne.b	.hit
	moveq	#1,d1
	move.w	(a5),d0
	cmp.w	(a6),d0
	bhi.b	.b
	moveq	#2,d1
.b:	and.w	$6(a5),d1
	bne.w	.r
.hit:	lea	(hg_daze).l,a0			; dazed (spec.i hg_update: no input, his stance,
	cmpa.l	#D_002226,a5			; hittable; a hit ends it)
	beq.b	.d
	addq.l	#2,a0
.d:	move.w	#MR_DAZE_T,(a0)
	lea	(fs_kissed).l,a0		; (kissed: blushing, mr_draw)
	cmpa.l	#D_002226,a5
	beq.b	.f
	addq.l	#1,a0
.f:	st	(a0)
	clr.l	$20(a5)				; (his move, if any, over; his jump, if any: he
	clr.w	$24(a5)				; drops to the floor, spec.i fs_daze)
	cmpi.w	#EN_FLOOR,$2(a5)
	beq.b	.gd
	clr.w	$1a(a5)
	clr.w	$1c(a5)
	clr.w	$26(a5)
	clr.w	$28(a5)
	clr.l	$2a(a5)
	clr.w	$2e(a5)
	clr.w	$4e(a5)
.gd:
	move.b	#FR_MARK,(fr_kind).l		; the lips stay, on his face: their bottom MR_MOUTH
	move.w	(tm_thrown).l,$6(a1)		; rows under his stance's top (slots.i fr_fly)
	move.w	#11,$4(a1)
	moveq	#1,d0				; (a step on, onto his face)
	cmpi.w	#1,$3e(a1)
	beq.b	.x
	moveq	#-1,d0
.x:	add.w	d0,(a1)
	lea	(KWON_DIR+SLOT_TABLE+$f*8).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.t
	lea	(ENEMY_DIR+SLOT_TABLE+$f*8).l,a0
.t:	move.w	#EN_FLOOR+MR_MOUTH,d0
	sub.w	4(a0),d0
	move.w	d0,$2(a1)
.r:	movem.l	(a7)+,d0-d1/a0
	rts

; spec.i fs_draw: a6 dazed by her kiss, a1 the block he shows (his stance; facing left, its mirror), d1 W,
; d2 H: every other 4 updates of the daze, blushing: his skin's light tones (6, 7) pink (10; Brutus, black:
; his coat's highlights, 14 and 13, dark red, 5), worked a word at a time on the planes (6, 7: plane 3
; clear, 2 and 1 set; 10: planes 3 and 1), into the track loader's buffer past pack.i mir_pick's (idle in
; a fight: MR_BLUSH), kept for the next draws (spec.i fs_bkey: Franz's soaking uses the buffer too).
MR_BLUSH	equ	FS_TINT			; (spec.i: past pack.i mir_pick's flipped picture)
mr_draw:
	movem.l	d0-d7/a0/a2-a5,-(a7)
	lea	(hg_daze).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.s
	addq.l	#2,a0
.s:	move.w	(a0),d0
	btst	#2,d0
	beq.w	.r
	cmpa.l	(fs_bkey).l,a1
	beq.w	.got
	move.l	a1,(fs_bkey).l
	move.w	d1,d5				; words a plane
	mulu.w	d2,d5
	move.l	d5,d6
	add.l	d6,d6				; (bytes)
	move.l	#MR_BLUSH,d7			; d7: the copy's offset from the block
	sub.l	a1,d7
	movea.l	a1,a0				; planes 0 .. 3
	lea	(a0,d6.l),a3
	lea	(a3,d6.l),a4
	lea	(a4,d6.l),a5
	subq.w	#1,d5
	move.w	d5,d6
	lea	(slot_char).l,a2		; Brutus (black: no skin to blush): his coat's
	cmpa.l	#D_002226,a6			; highlights (14, 13) dark red (5; user)
	beq.b	.c
	addq.l	#2,a2
.c:	cmpi.w	#CHAR_BRUTUS_,(a2)
	beq.b	.wb
.w:	move.w	(a3),d1
	move.w	(a4),d2
	move.w	(a5),d3
	move.w	d3,d4				; d4: his light skin (6, 7)
	not.w	d4
	and.w	d1,d4
	and.w	d2,d4
	move.w	d1,(a3,d7.l)
	or.w	d4,d3
	move.w	d3,(a5,d7.l)
	not.w	d4
	and.w	d4,d2
	move.w	d2,(a4,d7.l)
	move.w	(a0),d0
	and.w	d4,d0
	move.w	d0,(a0,d7.l)
	addq.l	#2,a0
	addq.l	#2,a3
	addq.l	#2,a4
	addq.l	#2,a5
	dbf	d5,.w
	bra.b	.mk
.wb:	move.w	(a0),d0				; (14, 13: planes 3 and 2 set, 1 and 0 apart;
	move.w	(a3),d1				; 5: planes 2 and 0)
	move.w	(a4),d2
	move.w	(a5),d3
	move.w	d1,d4
	eor.w	d0,d4
	and.w	d2,d4
	and.w	d3,d4
	or.w	d4,d0
	move.w	d0,(a0,d7.l)
	move.w	d2,(a4,d7.l)
	not.w	d4
	and.w	d4,d1
	move.w	d1,(a3,d7.l)
	and.w	d4,d3
	move.w	d3,(a5,d7.l)
	addq.l	#2,a0
	addq.l	#2,a3
	addq.l	#2,a4
	addq.l	#2,a5
	dbf	d5,.wb
.mk:	move.w	(a5),(a5,d7.l)			; the mask as it is
	addq.l	#2,a5
	dbf	d6,.mk
.got:	lea	(MR_BLUSH).l,a1
.r:	movem.l	(a7)+,d0-d7/a0/a2-a5
	rts

MR_AI_T		equ	4			; her kiss's ticks for the AI: down, let go, down, let go (the model: ai.py)
; ---- the new AI (ai.i, the remaster): her moves ------------------------------------------------------
; ai.i ai_lands (spec.i fs_lands, a6 Maria), d0 = attack, d1 = his stance, d2 = distance: ne if hers to
; decide, ai_flag set if it lands, d3 = updates to the hit; eq for the others (the model: Know.mr_lands).
; Forward + fire: her hip check where it lands (ai_iv's $14), else her high kick (ai.i, as any); her
; backfist ($11) after its turn's rush; her side kick (frame 5) after its crouch (MR_SKICK_T); her kiss at
; his mouth, 16 px a pass, not at one crouching, near (AI_CLOSE), immune, while it rests or one flies.
MR_SKICK_T	equ	3			; (her side kick's crouch first, updates)
mr_ai_lands:
	movem.l	d0-d2/d4-d7/a0-a2,-(a7)		; (a2 too: mr_state's; ai.i ai_attack_options walks its
						; list with it: her jump-in after the kiss was skipped)
	tst.w	(opt_gameplay).l
	beq.w	.eq
	move.w	d0,d7
	lea	(ai_iv).l,a0			; by frame index and stance: lo, hi
	moveq	#6*2,d0				; (the hip check's, $14)
	add.w	d1,d0
	lsl.w	#2,d0
	lea	(a0,d0.w),a1
	cmp.w	#EM_KICK,d7
	bne.b	.nk
	cmpi.w	#AI_NONE,(a1)			; close: the hip check, not the kick
	beq.w	.eq
	cmp.w	2(a1),d2
	bgt.w	.eq
	bra.w	.ne
.nk:	cmp.w	#A_HIP,d7
	bne.b	.nh
	cmpi.w	#AI_NONE,(a1)
	beq.w	.ne
	cmp.w	2(a1),d2
	bgt.w	.ne
	moveq	#0,d3
	cmp.w	(a1),d2
	bge.b	.hf
	moveq	#2,d3
.hf:	st	(ai_flag).l
	bra.w	.ne
.nh:	cmp.w	#EM_SPINKICK,d7			; the backfist: the turn rushes 2 walk steps an update
	bne.b	.nb
	moveq	#5*2,d0
	add.w	d1,d0
	lsl.w	#2,d0
	lea	(a0,d0.w),a1
	cmpi.w	#AI_NONE,(a1)
	beq.w	.ne
	move.w	d2,d0
	sub.w	#4*EN_SPEED/16,d0
	tst.b	(turbo).l
	bne.b	.bt
	move.w	d2,d0
	sub.w	#16,d0
.bt:	cmp.w	2(a1),d0
	bgt.w	.ne
	moveq	#2,d3
	st	(ai_flag).l
	bra.w	.ne
.nb:	cmp.w	#EM_SWEEP,d7			; the side kick: its crouch first
	bne.b	.nw
	moveq	#3*2,d0
	add.w	d1,d0
	lsl.w	#2,d0
	lea	(a0,d0.w),a1
	cmpi.w	#AI_NONE,(a1)
	beq.w	.ne
	cmp.w	2(a1),d2
	bgt.w	.ne
	moveq	#MR_SKICK_T,d3
	cmp.w	(a1),d2
	bge.b	.wf
	addq.w	#2,d3
.wf:	st	(ai_flag).l
	bra.w	.ne
.nw:	cmp.w	#A_KISS,d7
	bne.w	.eq
	tst.w	d1				; (not at one crouching: over him)
	bne.w	.ne
	cmp.w	#AI_CLOSE,d2
	bcs.w	.ne
	tst.w	(D_002366+6).l			; (one flying)
	bne.w	.ne
	bsr.w	mr_state
	tst.w	MR_COOL(a2)			; (resting)
	bne.w	.ne
	move.w	(slot_char+2).l,d0		; (him: immune)
	cmpa.l	#D_002226,a6
	beq.b	.o
	move.w	(slot_char).l,d0
.o:	cmp.w	#CHAR_SHEPSKI_,d0
	beq.b	.ne
	cmp.w	#CHAR_HELGA_,d0
	beq.b	.ne
	cmp.w	#CHAR_MARIA_,d0
	beq.b	.ne
	moveq	#MR_AI_T,d3			; its motion's ticks, not its flight (user 2026-11-07, as
	st	(ai_flag).l			; Merkeva's missile: far kisses were the least scored)
.ne:	movem.l	(a7)+,d0-d2/d4-d7/a0-a2
	andi.b	#$fb,ccr			; (ne)
	rts
.eq:	movem.l	(a7)+,d0-d2/d4-d7/a0-a2
	ori.b	#4,ccr				; (eq)
	rts

; Her moves' records (engine.i: steps, recovery, flags; per step frame, ticks, flags), passes then
; (MR_T on) ticks: \1 / \2 = 1 / 2 passes, \3: her side kick's crouch (others' sweeps: none).
mr_moves	macro
mv_skick\4:	dc.b	3,0,1<<EN_MASK,0,	$c,\3,0,0,	5,\1,0,0,	EN_KEEP,\2,0,0
mv_bfist\4:	dc.b	3,\2,1<<EN_CLEARJ,0,	$f,\1,1<<EN_TURN|1<<EN_RUSH,0,	$11,\1,0,0,	EN_KEEP,\2,0,0
mv_hip\4:	dc.b	2,\1,1<<EN_CLEARJ,0,	$14,\1,0,0,	EN_KEEP,\2,0,0
mv_kiss\4:	dc.b	2,\2,1<<EN_CLEARJ,0,	$15,\2,0,0,	EN_KEEP,\2,0,0
	endm
	mr_moves	1,2,2,_o
MR_T	equ	*-mv_skick_o
	mr_moves	2,3,3,_t
	even
