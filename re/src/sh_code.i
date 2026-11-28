; sh_code.i - Shepski's resident code (the remaster). Until 2026-11-15 this was src/sh_legs.s: position-independent
; code assembled on its own and carried in his pictures' memory as a data block posing as his frame 31 (user
; 2026-11-12: his slot was full; 2026-11-13, 2026-11-15: out of there, "I'd like clean sprite sheets"). Now code
; of the game's, in song 1's place after fight_res.i (hkm.s), its symbols the game's; his frame 31 is free.
; His slot (shepski.i) calls:
;   shr_mv    his move records (sh_mv)
;   shr_bk    his bark's shake and daze (sh_bark)
;   shr_ai    his AI's reach for his own moves (sh_ai_lands: ai.i ai_lands for him)
;   shr_pass  the run under the legs: the other's near leg drawn over him (sh_post), by the table of
;             content/legs.txt (content/legs.py: ../build/sh_legs_tab.i)
;   shr_cut   the leg's mask (sh_draw: pack.i draw_frame_new through spec.i fs_draw)
; His bark's cooldown, once a word of the block (each side's region had its own), is his state's (spec.i
; sh_state: SH_BCOOL).
SH_LUNGE_REACH	equ	9			; his lunge's jaws past the dash bite's (frame 18's 120, frame 5's 111;
						; model/ai.py SH_LUNGE_REACH)
SH_BARK_DAZE	equ	12			; updates the other stands dazed by his bark
SH_SHAKE	equ	3			; wide.i shk_y: the thud from its third step (2, 0, 1, 0 rows up)

; d1 = his record's number (shepski.i SH_MV_*): a0 -> it (the turbo's, else the original's)
shr_mv:
	add.w	d1,d1
	tst.b	(turbo).l
	bne.b	.t
	addq.w	#1,d1
.t:	add.w	d1,d1
	lea	shr_mvtab(pc),a0
	adda.w	(a0,d1.w),a0
	rts
shr_mvtab:
	dc.w	shr_r0-shr_mvtab
	dc.w	shr_r1-shr_mvtab
	dc.w	shr_r2-shr_mvtab
	dc.w	shr_r3-shr_mvtab
	dc.w	shr_r4-shr_mvtab
	dc.w	shr_r5-shr_mvtab
	dc.w	shr_r6-shr_mvtab
	dc.w	shr_r7-shr_mvtab
	dc.w	shr_r8-shr_mvtab
	dc.w	shr_r9-shr_mvtab
	dc.w	shr_r10-shr_mvtab
	dc.w	shr_r11-shr_mvtab
	dc.w	shr_r12-shr_mvtab
	dc.w	shr_r13-shr_mvtab

; His move records (as engine.i's: steps, recovery, flags; a step's frame, ticks, flags), each pair the turbo's
; (ticks) and the original's (passes), by SH_MV_* (shepski.i), found through shr_mvtab (shr_mv).
; 0 his rearing (back + fire): the rearing picture at once with a rush forward (two steps: the hop), held,
;   then a long recovery.
shr_r0:	dc.b	3,6,1<<EN_CLEARJ,0,	$a,1,1<<EN_RUSH,0,	$a,2,1<<EN_RUSH,0,	EN_KEEP,3,0,0
shr_r1:	dc.b	3,4,1<<EN_CLEARJ,0,	$a,1,1<<EN_RUSH,0,	$a,1,1<<EN_RUSH,0,	EN_KEEP,2,0,0
; 1, 2 his dash-bite: the crouch a moment, the gallop and the bite rushing (until it lands: 48 px at most), the
;   bite held, then his recovery: missed or blocked, long (1: 10 ticks, 6 passes); landed, short (2: 2, 1), over
;   just after the victim's light answer lands (dash_counter.py: a light crouching punch tapped as the stun ends
;   hits 12 frames after the dash's hit, a medium one 18, a strong one held from the hit 18 too, a strong one
;   after the stun 24): free at ~15 (user: light only, the victim can always poke then pull back; free at ~21
;   let a medium one through, and a strong one held through the stun).
shr_r2:	dc.b	4,10,1<<EN_MASK|1<<EN_CLEARJ,0,	$b,1,0,0,	$15,3,1<<EN_RUSH,0,	5,2,1<<EN_RUSH,0,	EN_KEEP,2,0,0
shr_r3:	dc.b	4,6,1<<EN_MASK|1<<EN_CLEARJ,0,	$b,1,0,0,	$15,2,1<<EN_RUSH,0,	5,1,1<<EN_RUSH,0,	EN_KEEP,1,0,0
shr_r4:	dc.b	4,2,1<<EN_MASK|1<<EN_CLEARJ,0,	$b,1,0,0,	$15,3,1<<EN_RUSH,0,	5,2,1<<EN_RUSH,0,	EN_KEEP,2,0,0
shr_r5:	dc.b	4,1,1<<EN_MASK|1<<EN_CLEARJ,0,	$b,1,0,0,	$15,2,1<<EN_RUSH,0,	5,1,1<<EN_RUSH,0,	EN_KEEP,1,0,0
; 3 his leap: the crouch a moment, the leap rushing (until it lands), down flat, a long recovery (a miss or a
;   block is punished; its recovery when it does not latch: 5 ticks, 3 passes; 15 tried, then back to 5 (user):
;   with the AIs' jump-ins fixed it made no difference, matrix.py 48.2 / 48.8 / 48.5% at 15 / 10 / 5)
shr_r6:	dc.b	3,5,1<<EN_MASK|1<<EN_CLEARJ,0,	$b,1,0,0,	$13,5,1<<EN_RUSH,0,	$b,3,0,0
shr_r7:	dc.b	3,3,1<<EN_MASK|1<<EN_CLEARJ,0,	$b,1,0,0,	$13,4,1<<EN_RUSH,0,	$b,2,0,0
; 4 his counter-bite (user 2026-11-12): flat a moment, the snap (frame 29) in place, held, a short recovery
shr_r8:	dc.b	3,6,1<<EN_MASK|1<<EN_CLEARJ,0,	$b,1,0,0,	$1d,3,0,0,	EN_KEEP,2,0,0
shr_r9:	dc.b	3,4,1<<EN_MASK|1<<EN_CLEARJ,0,	$b,1,0,0,	$1d,2,0,0,	EN_KEEP,1,0,0
; 5 his bark: its picture (frame 30) held, a short recovery (shepski.i sh_bark on its first update)
shr_r10:	dc.b	2,3,1<<EN_MASK|1<<EN_CLEARJ,0,	$1e,4,0,0,	EN_KEEP,2,0,0
shr_r11:	dc.b	2,2,1<<EN_MASK|1<<EN_CLEARJ,0,	$1e,3,0,0,	EN_KEEP,1,0,0
; 6 his lunge-bite (user 2026-11-12: forward + fire): low and flat, the bite (frame 18) rushing, held, a long
;   recovery (a miss punishable: model trial F, 8 ticks)
shr_r12:	dc.b	3,8,1<<EN_MASK|1<<EN_CLEARJ,0,	$12,2,1<<EN_RUSH,0,	$12,3,0,0,	EN_KEEP,2,0,0
shr_r13:	dc.b	3,5,1<<EN_MASK|1<<EN_CLEARJ,0,	$12,1,1<<EN_RUSH,0,	$12,2,0,0,	EN_KEEP,1,0,0

	even

; shepski.i sh_bark (a6 barking, its first update; a5 the other): the shake (a slight one, user 2026-11-12), and the other, on the floor within
; sh_bbox (his snout to 52 px past it, any height) and neither hit nor falling, startled: dazed SH_BARK_DAZE
; updates (spec.i fs_daze: no input, his hit picture; a blow ends it), his move over; no damage (user).
shr_bk:
	movem.l	d0-d7/a0-a5,-(a7)
	move.b	#SH_SHAKE,(shk_y).l		; (the shake: wide.i view_update, F2 on)
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.b	.r
	move.w	$3e(a5),d0
	or.w	$3c(a5),d0
	or.w	$40(a5),d0
	bne.b	.r
	movea.l	a6,a2
	lea	shr_bbox(pc),a1
	jsr	(bx_place).l
	beq.b	.r
	lea	(bx_a).l,a3
	movem.w	d0-d3,(a3)
	movea.l	a5,a2
	jsr	(bx_on_body).l
	beq.b	.r
	lea	(hg_daze).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.d
	addq.l	#2,a0
.d:	move.w	#SH_BARK_DAZE,(a0)
	clr.l	$20(a5)				; (his move, if any, over)
	clr.w	$24(a5)
.r:	movem.l	(a7)+,d0-d7/a0-a5
	rts
shr_bbox:	dc.b	80,140,-60,-1			; (his bark picture's snout ends at 88)
	even

; ai.i ai_lands (spec.i fs_lands, a6 Shepski) for his own (GAMEPLAY ENHANCED), d0 = attack, d1 = stance, d2 =
; distance: ne if it is his
; dash (EM_SWEEP: down + forward + fire), his lunge (EM_KICK: forward + fire, user 2026-11-12: the dash bite's
; interval, frame 5's jaws, SH_LUNGE_REACH px further, after 1-2 rush updates), his rearing (EM_SPINKICK) or his
; leap, ai_flag set if it lands, d3 = ticks to the hit; eq for any other (his counter-bite, EM_SPINSWEEP's input,
; in place: as anyone's, user 2026-11-12). The
; dash and the leap rush (two walk steps an update, as the charge) and hit when, after m steps, the distance is
; within the frame's interval (or up to 32 px nearer: they meet). The dash: its bite at updates 5, 6 after 4, 5
; steps (the original timing: 4 after 3); the leap: its frame from update 2, after 1 .. 4 steps (original 1 ..
; 3), the lunge's interval (frame 4) reaching 11 px further, at one standing only; 2 more updates for the
; stick's forward, forward; the rearing hops in, 3 rush updates.
shr_ai:
	movem.l	d0-d2/d4-d7/a0/a2,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.eq
	move.b	(turbo).l,d4
	move.w	d0,d7
	move.w	#2*EN_SPEED,d6			; a rush step: 2 walk steps
	tst.b	d4
	bne.b	.t
	move.w	#2*128,d6
.t:	cmp.w	#EM_SWEEP,d7
	beq.w	.dash
	cmp.w	#EM_KICK,d7
	beq.w	.lunge
	cmp.w	#EM_SPINKICK,d7
	beq.b	.rear
	cmp.w	#A_LEAP,d7
	bne.w	.eq
	tst.w	d1				; the leap: at one standing
	bne.w	.ne
	moveq	#EM_CPUNCH,d0
	bsr.w	.ivof
	cmpi.w	#AI_NONE,(a0)
	beq.w	.ne
	move.w	(a0),d5				; lo - 32, hi + 11 (x 16)
	sub.w	#32,d5
	lsl.w	#4,d5
	move.w	2(a0),d0
	add.w	#11,d0
	lsl.w	#4,d0
	lsl.w	#4,d2
	moveq	#1,d7				; steps
	moveq	#5,d1				; at most (original 4)
	tst.b	d4
	bne.b	.ll
	moveq	#4,d1
.ll:	sub.w	d6,d2
	cmp.w	d0,d2
	bgt.b	.ln
	cmp.w	d5,d2
	blt.w	.ne
	move.w	d7,d3				; update m + 1, and the 2 of the motion
	addq.w	#3,d3
	bsr.w	.flag
	bra.w	.ne
.ln:	addq.w	#1,d7
	cmp.w	d1,d7
	bls.b	.ll
	bra.w	.ne
.rear:	moveq	#EM_KICK,d0
	bsr.w	.ivof
	cmpi.w	#AI_NONE,(a0)
	beq.w	.ne
	move.w	(a0),d5				; lo - 32, hi (x 16)
	sub.w	#32,d5
	lsl.w	#4,d5
	move.w	2(a0),d0
	lsl.w	#4,d0
	lsl.w	#4,d2
	moveq	#1,d7
.rl:	sub.w	d6,d2
	cmp.w	d0,d2
	bgt.b	.rn
	cmp.w	d5,d2
	blt.w	.ne
	move.w	d7,d3
	bsr.w	.flag
	bra.w	.ne
.rn:	addq.w	#1,d7
	cmp.w	#3,d7
	bls.b	.rl
	bra.w	.ne
.lunge:	moveq	#EM_SWEEP,d0			; the dash bite's interval, its jaws further
	bsr.w	.ivof
	cmpi.w	#AI_NONE,(a0)
	beq.w	.ne
	move.w	(a0),d5				; lo - 32, hi + SH_LUNGE_REACH (x 16)
	sub.w	#32,d5
	lsl.w	#4,d5
	move.w	2(a0),d0
	add.w	#SH_LUNGE_REACH,d0
	lsl.w	#4,d0
	lsl.w	#4,d2
	moveq	#1,d7
.ul:	sub.w	d6,d2
	cmp.w	d0,d2
	bgt.b	.un
	cmp.w	d5,d2
	blt.w	.ne
	move.w	d7,d3
	bsr.w	.flag
	bra.w	.ne
.un:	addq.w	#1,d7
	cmp.w	#2,d7
	bls.b	.ul
	bra.w	.ne
.dash:	moveq	#EM_SWEEP,d0
	bsr.w	.ivof
	cmpi.w	#AI_NONE,(a0)
	beq.w	.ne
	move.w	(a0),d5
	sub.w	#32,d5
	lsl.w	#4,d5
	move.w	2(a0),d0
	lsl.w	#4,d0
	lsl.w	#4,d2
	moveq	#4,d7				; steps before the bite's first update
	moveq	#5,d1				; (original: 3, 3)
	tst.b	d4
	bne.b	.dw
	moveq	#3,d7
	moveq	#3,d1
.dw:	move.w	d7,d3				; the distance after 4 steps
	mulu.w	d6,d3
	sub.w	d3,d2
.dl:	cmp.w	d0,d2
	bgt.b	.dn
	cmp.w	d5,d2				; (nearer: already met, the bite at once)
	bge.b	.dy
	move.w	d5,d2
.dy:	move.w	d7,d3
	addq.w	#1,d3
	bsr.w	.flag
	bra.b	.ne
.dn:	sub.w	d6,d2
	addq.w	#1,d7
	cmp.w	d1,d7
	bls.b	.dl
.ne:	movem.l	(a7)+,d0-d2/d4-d7/a0/a2
	andi.b	#$fb,ccr			; (ne)
	rts
.eq:	movem.l	(a7)+,d0-d2/d4-d7/a0/a2
	ori.b	#4,ccr				; (eq)
	rts
.ivof:	jmp	(ai_ivof).l			; (d0, d1: a0)
.flag:	st	(ai_flag).l
	rts

shr_pass:
	lea	shr_legtab(pc),a0		; the table
	add.w	d0,d0
	move.w	(a0,d0.w),d0
	beq.b	.r
	lea	(a0,d0.w),a3			; his legs
	movea.l	a5,a6
.e:	move.b	(a3),d0
	bmi.b	.r				; ($FF: their end)
	cmp.b	$5(a6),d0
	bne.b	.n
	bsr.b	shr_legdraw
.n:	addq.l	#4,a3
	bra.b	.e
.r:	rts

; a6 the other, a3 his leg, a4 his directory, a2 his fs_kissed: his picture drawn again (draw_frame_new: his
; place, his slot's post), its mask cut to the leg (shr_cut: his fs_kissed 2, Shepski's slot's draw), then whole
shr_legdraw:
	movem.l	a2-a4/a6,-(a7)
	lea	shr_leg(pc),a0
	move.l	a3,(a0)+
	clr.l	(a0)				; (sh_lsrc: sh_cut's)
	move.b	(a2),-(a7)
	move.b	#2,(a2)
	moveq	#0,d0
	move.b	(a3),d0
	lsl.w	#3,d0
	lea	SLOT_TABLE(a4),a5		; his picture's entry
	adda.w	d0,a5
	jsr	(draw_frame_new).l
	move.b	(a7)+,d0
	movea.l	(a7),a2
	move.b	d0,(a2)
	lea	shr_leg(pc),a1
	clr.l	(a1)+
	move.l	(a1)+,d0
	beq.b	.x
	movea.l	d0,a0				; its mask made whole again: each word the OR of the
	move.w	(a1)+,d0			; 4 planes'
	mulu.w	(a1),d0				; (a plane's words)
	move.l	d0,d1
	add.l	d1,d1
	lea	(a0,d1.l),a1
	lea	(a1,d1.l),a2
	lea	(a2,d1.l),a3
	lea	(a3,d1.l),a4
	subq.w	#1,d0
.mk:	move.w	(a0)+,d2
	or.w	(a1)+,d2
	or.w	(a2)+,d2
	or.w	(a3)+,d2
	move.w	d2,(a4)+
	dbf	d0,.mk
.x:	movem.l	(a7)+,a2-a4/a6
	rts

shr_cut:
	movem.l	d0-d7/a0/a2-a3,-(a7)
	move.l	shr_leg(pc),d0
	beq.w	.r
	movea.l	d0,a2
	lea	shr_lsrc(pc),a0			; (the block: made whole again, sh_legdraw)
	move.l	a1,(a0)+
	move.w	d1,(a0)+
	move.w	d2,(a0)
	moveq	#0,d3
	move.b	1(a2),d3			; x0, x1
	moveq	#0,d4
	move.b	2(a2),d4
	moveq	#0,d6
	move.b	3(a2),d6			; top
	move.w	d1,d7
	add.w	d7,d7				; (a row's bytes)
	tst.w	$8(a6)				; facing left: its mirror's columns
	beq.b	.m
	move.w	d7,d5
	lsl.w	#3,d5				; (16 W)
	sub.w	d5,d3
	sub.w	d5,d4
	neg.w	d3
	neg.w	d4
	exg	d3,d4
.m:	move.w	d1,d0				; the mask, past the 4 planes
	mulu.w	d2,d0
	lsl.l	#3,d0
	lea	(a1,d0.l),a0
	moveq	#0,d5				; a word's first px
.w:	moveq	#-1,d0				; its columns of the leg
	move.w	d3,d1
	sub.w	d5,d1
	ble.b	.l
	lsr.w	d1,d0
.l:	move.w	d5,d1
	add.w	#16,d1
	sub.w	d4,d1
	ble.b	.h
	lsr.w	d1,d0
	lsl.w	d1,d0
.h:	movea.l	a0,a3
	move.w	d6,d1				; above the leg: none
	bra.b	.z1
.z:	clr.w	(a3)
	adda.w	d7,a3
.z1:	dbf	d1,.z
	move.w	d2,d1
	sub.w	d6,d1
	bra.b	.a1
.a:	and.w	d0,(a3)
	adda.w	d7,a3
.a1:	dbf	d1,.a
	addq.l	#2,a0
	add.w	#16,d5
	move.w	d7,d1
	lsl.w	#3,d1
	cmp.w	d1,d5
	bcs.b	.w
.r:	movem.l	(a7)+,d0-d7/a0/a2-a3
	rts

shr_leg:	dc.l	0			; the leg drawn (its entry), else 0
shr_lsrc:	dc.l	0			; its picture's block (sh_cut), W, H
		dc.w	0,0
	even

; The others' near legs (content/legs.txt): 11 words, each character's list's offset from here (0: none); entries
; frame, x0, x1 (px from the picture's left edge facing right, x1 not included), top (its first row); $FF their end
shr_legtab:
	include	"../build/sh_legs_tab.i"
	even
