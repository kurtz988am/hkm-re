; sagan.i - Sagan's own moves (user 2026-11-04: karate adapted to Tahtib, his body as the sticks; short,
; and using it; AV builds), GAMEPLAY ENHANCED. His slot (spec.i: the common layout, fs_*: assembled by
; build.py for SPEC_A and SPEC_B). His pictures (content/frames.txt):
; - his crouch (11-13) and its block (19); down + fire the rising knife-hand (his crouching punch's move
;   and damage, the anti-air): its record shows frame 17 (frame 4's picture), so that it is no low blow
;   (blocks.i: frames 4, 5 are; ai.i reads them so too);
; - down + forward + fire the slide (frame 5, the sweep's move and damage): from the crouch, rushing low
;   until it lands; a crouching guard alone stops it (a low blow); landing, not blocked, it takes the other
;   down (spec.i fs_down_go: falling, lying, rising), no push, no recoil, a short recovery; missed or
;   blocked, a long one;
; - down + back + fire the overhead (the spin sweep's move and damage; user: his spin kick stays): its
;   wind-up (frame 20, the fist raised, no box: a step in, rushing), the blow (frame 23, down onto the
;   head: a crouching guard does not stop it, blocks.i);
; - the run (user: forward, forward and held): strides 21 / 3, two walk steps an update while forward is
;   held, at most 6 x tm_2 updates, both strides at least; low (high blows and thrown objects pass over
;   his boxes); any fire ends it in a finisher (user): fire, forward + fire the overhead carried by the
;   run (no wind-up, the blow rushing until it lands), down (+ forward) + fire the slide (no crouch first,
;   user 2026-11-05: down + forward keeps him running; down alone stops him crouched, fire within tm_2
;   updates the run's slide); let go, a short recovery in his stance. The double tap a quick one (user: back,
;   forward, back, forward ran him): forward tapped, the stick let go (neutral), forward again, each
;   within tm_rise updates; any other direction forgets it. His strides frames 21 and 3 (22, 23 are the
;   walk's, frames.i wk_turbo; 3 his jump kick's, which he has none of).

	include	"sagan_h.i"

	dc.w	CHAR_SAGAN_			; his slot (spec.i: the common layout, FSX_*)
	bra.w	sg_update
	bra.w	sg_move
	bra.w	sg_push
	dc.w	$b040,$4e75			; (hit)
	dc.w	$b040,$4e75			; (draw)
	bra.w	sg_recoil
	dc.w	$b040,$4e75			; (post)
	bra.w	sg_ai_lands
	dc.w	$b040,$4e75			; (special)
	dc.w	$b040,$4e75			; (fly)
	bra.w	sg_ai_plan

; a6 = Sagan: a2 = his state
sg_state:
	lea	(fs_state).l,a2
	cmpa.l	#D_002226,a6
	beq.b	.r
	lea	FS_SLEN(a2),a2
.r:	rts

; a6: eq if on the floor and free (no move, recovery, jump; not hit, falling, lying, celebrating)
sg_free:
	cmpi.w	#EN_FLOOR,$2(a6)
	bne.b	.r
	move.w	$20(a6),d0
	or.w	$1e(a6),d0
	or.w	$1a(a6),d0
	or.w	$3e(a6),d0
	or.w	$3c(a6),d0
	or.w	$40(a6),d0
	or.w	$42(a6),d0
.r:	rts

; engine.i engine_fighter, every update of a6: anyone's daze or knockdown first (spec.i fs_daze: ne, the
; update done), then the run: ne, the update done (a stride); eq, the engine goes on (a finisher's fire
; dispatched by it this update, sg_move).
sg_update:
	jsr	(fs_daze).l
	beq.w	.free
	rts
.free:	movem.l	d0-d2/a2,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.eq
	bsr.w	sg_state
	tst.w	$20(a6)				; no move: the next one no finisher
	bne.w	.mv
	clr.w	SG_FIN(a2)
.mv:	tst.w	SG_RUN(a2)
	bne.w	.run
	tst.w	SG_SLW(a2)			; the run's slide window: fire, its finisher
	beq.w	.nw
	subq.w	#1,SG_SLW(a2)
	btst	#4,$7(a6)
	beq.w	.nw
	clr.w	SG_SLW(a2)
	bra.w	.fin
.nw:	bsr.w	sg_motion
	cmpi.w	#3,SG_STAGE(a2)			; the double tap: the run, if he is free (else
	bne.w	.eq				; forgotten)
	clr.w	SG_STAGE(a2)
	bsr.w	sg_free
	bne.w	.eq
	bra.w	.stride
.run:	bsr.w	sg_free				; hit (or stopped): the run over
	bne.w	.stop
	btst	#4,$7(a6)			; fire: the finisher
	bne.w	.fin
	btst	#3,$7(a6)			; (up: let go)
	bne.w	.let
	move.w	$6(a6),d0
	jsr	(en_rel).l			; d1: 1 forward (down with it: running on)
	cmp.w	#1,d1
	beq.w	.fwd
	btst	#2,$7(a6)			; down alone: stopped, crouched, the slide's window
	beq.w	.let
	clr.w	SG_RUN(a2)
	move.w	(tm_2).l,SG_SLW(a2)
	move.w	#$c,$4(a6)
	bra.w	.ne
.fwd:	move.w	(tm_2).l,d0			; its cap
	mulu.w	#6,d0
	cmp.w	SG_RUN(a2),d0
	bls.w	.end
	bra.w	.stride
.let:	move.w	(tm_2).l,d0			; (at least both strides)
	cmp.w	SG_RUN(a2),d0
	bhi.w	.stride
.end:	clr.w	SG_RUN(a2)
	move.w	(tm_1).l,$1e(a6)		; a short recovery
	move.w	#$f,$4(a6)
	bra.w	.ne
.fin:	clr.w	SG_RUN(a2)
	move.w	#-1,SG_FIN(a2)
	bra.w	.eq
.stop:	clr.w	SG_RUN(a2)
	bra.w	.eq
.stride:
	addq.w	#1,SG_RUN(a2)
	move.w	SG_RUN(a2),d0
	tst.b	(turbo).l			; (turbo: a stride every 2 ticks)
	beq.w	.o
	lsr.w	#1,d0
.o:	moveq	#$15,d1
	btst	#0,d0
	bne.w	.s
	moveq	#3,d1
.s:	move.w	d1,$4(a6)
	jsr	(en_rush).l
.ne:	moveq	#1,d0
	bra.w	.x
.eq:	moveq	#0,d0
.x:	movem.l	(a7)+,d0-d2/a2			; (movem keeps the flags)
	rts

; a6's input, a2 its state: forward alone tapped (stage 1), the stick let go (neutral: stage 2), forward
; again (stage 3, the run), each within tm_rise updates (any other direction: forgotten; forward held past it:
; a walk, not a tap, forgotten when it ends, stage 4: user 2026-11-13, a walk, a stop, a walk on ran).
sg_motion:
	move.w	$6(a6),d0
	jsr	(en_rel).l			; d1: 1 forward
	moveq	#0,d2				; d2: 0 neutral, 1 forward alone, 2 anything else
	move.w	$6(a6),d0
	andi.w	#$f,d0
	beq.b	.go
	moveq	#2,d2
	cmp.w	#1,d1
	bne.b	.go
	andi.w	#$c,d0
	bne.b	.go
	moveq	#1,d2
.go:	move.w	SG_STAGE(a2),d0
	beq.b	.s0
	cmp.w	#2,d0
	bcs.b	.s1
	beq.b	.s2
	cmp.w	#4,d0
	bne.b	.r
	cmp.w	#1,d2				; (4: till forward alone ends)
	beq.b	.r
	bra.b	.off
.s0:	cmp.w	#1,d2
	bne.b	.r
	bra.b	.next
.s1:	tst.w	d2				; let go: the second tap's window
	beq.b	.next
	cmp.w	#1,d2				; forward still held: its window runs, then
	bne.b	.off				; a walk (stage 4; the computer's: forgotten
	bsr.w	sg_cpu				; then, as ever)
	bne.b	.age
	subq.w	#1,SG_TIME(a2)
	bhi.b	.r
	move.w	#4,SG_STAGE(a2)
	rts
.s2:	cmp.w	#1,d2
	beq.b	.arm
	tst.w	d2
	bne.b	.off
.age:	subq.w	#1,SG_TIME(a2)
	bhi.b	.r
.off:	clr.w	SG_STAGE(a2)
	rts
.next:	addq.w	#1,SG_STAGE(a2)
	move.w	(tm_rise).l,SG_TIME(a2)
.r:	rts
.arm:	move.w	#3,SG_STAGE(a2)
	rts

; ne if a6 is the computer's: a demo fight's either side, slot 2 but in versus (user 2026-11-13: its motions read
; as ever, its taps its plan's, timed; the stricter reading for the players: a walk is not a tap)
sg_cpu:
	tst.b	(demo_on).l
	bne.b	.r
	cmpa.l	#D_002226,a6
	beq.b	.r
	cmpi.w	#GM_VERSUS,(game_mode).l
.r:	rts

; engine.i en_move, a0 = the record of the move in slot a2: his own records (above); the run's finishers
; take the slide's move and, for the overhead, the jump kick's (his none: 3 points, its push; his standing
; overhead the spin sweep's 4).
sg_move:
	tst.w	(opt_gameplay).l
	beq.w	.r
	movem.l	d0/a1-a2,-(a7)
	lea	$20(a6),a1
	cmpa.l	a1,a2
	bne.w	.x
	bsr.w	sg_state			; (a1: the slot, a2: his state)
	move.w	2(a1),d0			; its first update: not landed yet
	or.w	4(a1),d0
	bne.b	.k
	clr.w	SG_DHIT(a2)
.k:	tst.w	SG_FIN(a2)			; the run's finishers: fire (+ forward) the overhead,
	beq.b	.nf				; down (+ forward) + fire the slide
	cmpi.w	#EM_PUNCH,(a1)
	beq.b	.fo
	cmpi.w	#EM_KICK,(a1)
	beq.b	.fo
	cmpi.w	#EM_SPINSWEEP,(a1)		; (the overhead's own input too: the run's, as before)
	beq.b	.fo
	cmpi.w	#EM_CPUNCH,(a1)
	bne.b	.nf
	move.w	#EM_SWEEP,(a1)
	bra.b	.nf
.fo:	move.w	#EM_JKICK,(a1)			; (the jump kick's move, his none: its damage 3, push 1 2 3;
.nf:	cmpi.w	#EM_CPUNCH,(a1)			; user 2026-11-10: the price of rushing under high blows)
	bne.b	.ncp
	lea	mv_knife_o(pc),a0
	bra.b	.pick
.ncp:	cmpi.w	#EM_SWEEP,(a1)
	bne.b	.nsl
	tst.w	SG_FIN(a2)			; (the run's: no crouch first)
	bne.b	.rs
	lea	mv_slide_o(pc),a0
	tst.w	SG_DHIT(a2)
	beq.b	.pick
	lea	mv_slideh_o(pc),a0
	bra.b	.pick
.rs:	lea	mv_rslide_o(pc),a0
	tst.w	SG_DHIT(a2)
	beq.b	.pick
	lea	mv_rslideh_o(pc),a0
	bra.b	.pick
.nsl:	cmpi.w	#EM_JKICK,(a1)			; the run's overhead
	bne.b	.nro
	lea	mv_rover_o(pc),a0
	bra.b	.pick
.nro:	cmpi.w	#EM_SPINSWEEP,(a1)
	bne.b	.x
	lea	mv_over_o(pc),a0
.pick:	tst.b	(turbo).l			; (turbo: the record in ticks, SG_RT after it)
	beq.b	.x
	lea	SG_RT(a0),a0
.x:	movem.l	(a7)+,d0/a1-a2
.r:	rts

; damage.i push_set, a6 the attacker, a5 the other, d0 the push, d4 the move: his slide landing (not
; blocked, not the other's last point) takes him down (spec.i: falling, lying, rising), no push
sg_push:
	cmp.w	#EM_SWEEP,d4
	bne.b	.r
	tst.b	(bk_now).l
	bne.b	.r
	tst.w	$3c(a5)
	bne.b	.r
	move.l	a2,-(a7)
	bsr.w	sg_state
	move.w	#1,SG_DHIT(a2)
	movea.l	(a7)+,a2
	moveq	#2,d0				; falling (spec.i)
	jsr	(fs_down_go).l
	moveq	#0,d0
.r:	rts

; damage.i push_set, the attacker's recoil (d4 the move, a6 the attacker): eq for none, his slide landing
; (he lies where it took him).
sg_recoil:
	cmp.w	#EM_SWEEP,d4
	bne.b	.eq
	tst.b	(bk_now).l
	bne.b	.eq
	andi.b	#$fb,ccr			; (ne: none)
	rts
.eq:	cmp.w	d0,d0
	rts

; ---- the new AI (ai.i, the remaster): his overhead and slide, from the run ----------------------------
; ai.i ai_lands (spec.i fs_lands, a6 Sagan), d0 = attack, d1 = stance, d2 = distance: ne if it is his
; overhead (the spin sweep) or his slide (the sweep), ai_flag set if it lands, d3 = ticks to the hit; eq
; for any other. A step: 2 walk steps (a rush or a stride: an update; turbo: a tick). The overhead: frame
; 23's interval (not in ai_iv: ai.i ai_interval, on his stance or crouch as ai_iv2 takes them), up to 32 px
; nearer (they meet); the slide: the sweep's, any nearer. First as it is: the overhead after the
; wind-up's step (turbo 2, original 1), the blow the next; the slide after the crouch (2, 1), 1 .. 3 rush
; steps (1 .. 2). Else from the run (SG_AIK, for the plan: sg_ai_plan): the double tap (a walk step, a
; pause), k + 1 strides (k 0 .. SG_AI_KMAX) and the press's reads (ai_rd) less one, then the run's
; finisher rushing 1 .. 3 steps (original 1 .. 2), the ticks 2 + k + 1 + m; only at one open
; (ai_oopen), with a thrown object flying, or out of his reach (ai_threat clear; the model: ai.py
; Know.sg_lands).
sg_ai_lands:
	movem.l	d0-d2/d4-d7/a0/a2,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.eq
	cmp.w	#EM_SWEEP,d0
	beq.b	.ok
	cmp.w	#EM_SPINSWEEP,d0
	bne.w	.eq
.ok:	bsr.w	sg_state
	clr.w	SG_AIK(a2)
	move.w	#2*EN_SPEED,d7			; a step (1/16 px)
	tst.b	(turbo).l
	bne.b	.t
	move.w	#2*128,d7
.t:	lsl.w	#4,d2				; (the distance in 1/16 px)
	bsr.w	sg_iv				; d5, d6: lo - 32, hi (x 16; d5 AI_NONE: none)
	cmp.w	#AI_NONE,d5
	beq.w	.ne
	moveq	#2,d4				; the wind-up's or the crouch's ticks (original 1)
	tst.b	(turbo).l
	bne.b	.w
	moveq	#1,d4
.w:	cmp.w	#EM_SWEEP,d0
	beq.b	.sl
	move.w	d2,d1				; the overhead as it is: after the wind-up's step(s)
	move.w	d4,d3
	mulu.w	d7,d3
	sub.w	d3,d1
	move.w	d4,d3
	bsr.w	.blow				; (d1: the distance then, d3: the ticks so far)
	bne.w	.yes
	bra.b	.run
.sl:	move.w	d2,d1				; the slide as it is: after the crouch, rushing
	move.w	d4,d3
	bsr.w	.rush
	bne.w	.yes
.run:	tst.b	(ai_oopen).l			; the run only at one open, under a thrown one, or from
	bne.b	.r0				; out of his reach (user 2026-11-05: it ran into blows)
	tst.w	(D_002366+6).l
	bne.b	.r0
	tst.b	(ai_threat).l
	bne.w	.ne
.r0:	moveq	#0,d4				; k: the run's strides less one
.rk:	move.w	d2,d1				; the distance at the finisher's start: a walk step,
	move.w	d7,d3				; k + 1 + reads - 1 strides
	lsr.w	#1,d3
	sub.w	d3,d1
	move.w	d4,d3
	add.w	(ai_rd).l,d3
	mulu.w	d7,d3
	sub.w	d3,d1
	move.w	d4,d3				; (the ticks so far: 2 + k + 1)
	addq.w	#3,d3
	cmp.w	#EM_SWEEP,d0
	beq.b	.rs
	bsr.w	.rush1				; the run's overhead rushing until it lands
	bra.b	.rt
.rs:	bsr.w	.rush				; the run's slide
.rt:	bne.b	.rf
	addq.w	#1,d4
	cmp.w	#SG_AI_KMAX,d4
	bls.b	.rk
	bra.w	.ne
.rf:	addq.w	#1,d4				; (found: k + 1 for the plan)
	move.w	d4,SG_AIK(a2)
.yes:	st	(ai_flag).l
.ne:	movem.l	(a7)+,d0-d2/d4-d7/a0/a2
	andi.b	#$fb,ccr			; (ne)
	rts
.eq:	movem.l	(a7)+,d0-d2/d4-d7/a0/a2
	ori.b	#4,ccr				; (eq)
	rts
; (d1 the distance, d3 the ticks so far): the blow at once: ne (d3 + 1) if lo - 32 <= d1 <= hi
.blow:	cmp.w	d6,d1
	bgt.b	.no
	cmp.w	d5,d1
	blt.b	.no
	addq.w	#1,d3
	bra.b	.hit
; rushing 1 .. 3 steps (original 1 .. 2), the slide's rule: ne (d3 + m) when d1 - m steps <= hi
.rush:	movem.l	d4,-(a7)
	moveq	#3,d4
	tst.b	(turbo).l
	bne.b	.ru
	moveq	#2,d4
.ru:	addq.w	#1,d3
	sub.w	d7,d1
	cmp.w	d6,d1
	ble.b	.rh
	subq.w	#1,d4
	bne.b	.ru
	movem.l	(a7)+,d4
	bra.b	.no
.rh:	movem.l	(a7)+,d4
	bra.b	.hit
; likewise, the overhead's rule (lo - 32 <= d1 - m steps <= hi)
.rush1:	movem.l	d4,-(a7)
	moveq	#3,d4
	tst.b	(turbo).l
	bne.b	.r1
	moveq	#2,d4
.r1:	addq.w	#1,d3
	sub.w	d7,d1
	cmp.w	d6,d1
	bgt.b	.r2
	cmp.w	d5,d1
	blt.b	.r3
	movem.l	(a7)+,d4
	bra.b	.hit
.r2:	subq.w	#1,d4
	bne.b	.r1
.r3:	movem.l	(a7)+,d4
.no:	cmp.w	d0,d0				; (eq)
	rts
.hit:	moveq	#1,d1				; (ne; d1 done with)
	rts

; d0 = the attack (sweep, spin sweep), d1 = his stance: d5 = lo - 32, d6 = hi (x 16), d5 AI_NONE for none.
; The overhead: frame 23 on his stance or crouch (ai.i ai_interval); the slide: the sweep's (ai_ivof).
sg_iv:
	movem.l	d0-d4/a0,-(a7)
	cmp.w	#EM_SWEEP,d0
	beq.b	.sw
	moveq	#$f,d4				; his stance, or his crouch
	tst.w	d1
	beq.b	.st
	tst.b	(ai_dcrouch).l
	beq.b	.st
	moveq	#$c,d4
.st:	moveq	#CHAR_SAGAN_,d0
	moveq	#$17,d1
	move.w	(ai_ochar).l,d2
	moveq	#0,d3
	jsr	(ai_interval).l			; d5 = lo (AI_NONE: none), d6 = hi
	bra.b	.x
.sw:	jsr	(ai_ivof).l
	move.w	(a0),d5
	move.w	2(a0),d6
.x:	cmp.w	#AI_NONE,d5
	beq.b	.r
	sub.w	#32,d5
	lsl.w	#4,d5
	lsl.w	#4,d6
.r:	movem.l	(a7)+,d0-d4/a0
	rts

; ai.i ai_plan_make (ai_fz.i ai_fz_plan, spec.i fs_aiplan; a6 me), d6 = the option, d5 = its strength:
; my overhead or slide from the run (sg_ai_lands, again at this strength's reads and its distance, as
; ai_attack_options took them: SG_AIK) is the double tap (forward, let go), the run (forward held,
; SG_AIK steps), the press with forward (the overhead) or down + forward (the slide) held: ne, made;
; else eq (the model: ai.py AI.attack_plan).
sg_ai_plan:
	movem.l	d0-d4/d7/a2,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.eq
	cmp.w	#EM_SWEEP,d6
	beq.b	.go
	cmp.w	#EM_SPINSWEEP,d6
	bne.w	.eq
.go:	move.w	d5,d0
	jsr	(ai_reads).l			; (as ai_attack_options: its reads, its distance)
	move.w	d0,(ai_rd).l
	move.w	(ai_dist).l,d2
	cmp.w	#1,d0
	beq.b	.e
	cmp.w	(ai_touch).l,d2
	bge.b	.e
	move.w	(ai_touch).l,d2
.e:	move.w	d6,d0
	move.w	(ai_stance).l,d1
	bsr.w	sg_ai_lands
	bsr.w	sg_state
	move.w	SG_AIK(a2),d7
	beq.b	.eq
	move.w	(ai_fwd).l,d2
	move.w	d2,d0				; forward,
	moveq	#0,d1
	jsr	(ai_step).l
	moveq	#0,d0				; let go,
	jsr	(ai_step).l
	subq.w	#1,d7
.rl:	move.w	d2,d0				; forward held: the run
	jsr	(ai_step).l
	dbf	d7,.rl
	move.w	d2,d0				; the press: forward (the overhead), down + forward (the
	cmp.w	#EM_SWEEP,d6			; slide) held
	bne.b	.p
	ori.w	#4,d0
.p:	move.w	d0,d1
	jsr	(ai_press).l
	movem.l	(a7)+,d0-d4/d7/a2
	andi.b	#$fb,ccr			; (ne)
	rts
.eq:	movem.l	(a7)+,d0-d4/d7/a2
	ori.b	#4,ccr				; (eq)
	rts

; His records (engine.i en_run: steps, the recovery; \1, \2, \3: 1, 2, 3 passes in this timing's updates).
sg_moves	macro
mv_knife\4:	dc.b	2,0,1<<EN_MASK,0,	$11,\1,0,0,	EN_KEEP,\2,0,0
mv_over\4:	dc.b	3,\2,1<<EN_MASK|1<<EN_CLEARJ,0,	$14,\1,1<<EN_RUSH,0,	$17,\1,0,0,	EN_KEEP,\2,0,0
mv_rover\4:	dc.b	2,\2,1<<EN_MASK|1<<EN_CLEARJ,0,	$17,\2,1<<EN_RUSH,0,	EN_KEEP,\2,0,0
mv_slide\4:	dc.b	3,\3,1<<EN_MASK|1<<EN_CLEARJ,0,	$c,\1,0,0,	5,\2,1<<EN_RUSH,0,	EN_KEEP,\2,0,0
mv_slideh\4:	dc.b	3,\1,1<<EN_MASK|1<<EN_CLEARJ,0,	$c,\1,0,0,	5,\2,1<<EN_RUSH,0,	EN_KEEP,\2,0,0
mv_rslide\4:	dc.b	2,\3,1<<EN_MASK|1<<EN_CLEARJ,0,	5,\2,1<<EN_RUSH,0,	EN_KEEP,\2,0,0
mv_rslideh\4:	dc.b	2,\1,1<<EN_MASK|1<<EN_CLEARJ,0,	5,\2,1<<EN_RUSH,0,	EN_KEEP,\2,0,0
	endm
	sg_moves	1,2,3,_o
SG_RT	equ	*-mv_knife_o
	sg_moves	2,3,5,_t
	even
