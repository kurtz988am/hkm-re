; fight_res.i - the fights' code that waited for room (NOTES.md "Waiting for code room"; user 2026-11-15: "do
; it"), in the resident room song 1 and the Knockdown speech left (hkm.s), AV builds. Each is called from the
; fight's code by its absolute address, in the place of an instruction of the same length: the fight's half of
; the overlay and the fighters' slots are full.

FLY_BKC		equ	1<<CHAR_KWON_|1<<CHAR_IGOR_|1<<CHAR_MARIA_|1<<CHAR_MIGUEL_|1<<CHAR_HANS_|1<<CHAR_SAGAN_
						; (those whose picture 19, blocks.i BKC_FRAME, is a crouching block:
						; content/frames.txt; Shepski's is his leap, Helga's her kick)
FLY_TALL	equ	1<<CHAR_HANS_|1<<CHAR_BRUTUS_	; (tall crouched: Hans 64-70 px of his 84, Brutus 56 of his 64,
						; the missile's line 64-74 and 44-54 px above their feet)
; slots.i fr_fly, franz.i fz_fly, merkeva.i mk_fly, in place of their "jsr (bx_on_body).l" (bx_a = the thrown
; object's box, a2 = the one it flies at): ne if it is on his body, as bx_on_body; but Miguel standing on guard
; with the cape held dodges it (user 2026-11-13: "he would have loved Merkeva's missile flying past him"): eq,
; his dodge shown (frame BK_FRAME: his table's dodge while he holds the cape, mg_ai.i mg_swap), the object
; flying on: no chip, no stun, no BOOM. His guard as blocks.i bk_bottle's (on the floor, free, not dazed, back
; held away from the thrower, not up; not Tiertex's AI), standing (crouched: the sword's parry, bk_bottle as
; ever), the cape held (hkm.s bk_dodge's test). Franz's keg too (a standing block does not stop it; his dodge
; lets it roll by), and Maria's lips.
fly_body:
	cmpi.b	#FR_MISSILE,(fr_kind).l		; Merkeva's missile at one crouched (his picture $b - $d, or
	bne.b	.bd				; his crouching block's, FLY_BKC): over him (user 2026-11-15:
	movem.l	d0-d2/a6,-(a7)			; "make crouches duck missiles, unless some fighters are
	move.w	$4(a2),d1			; ostensibly tall even when crouched": till then its nose
	movea.l	a2,a6				; reached a wide crouch a pass before its line: Hans's at half
	jsr	(en_char).l			; the gaps from one side, Sagan's, Kwon's at some); Hans and
	cmp.w	#$b,d1				; Brutus, tall crouched (FLY_TALL: their crouch in its line):
	bcs.b	.nc				; as they stand
	cmp.w	#$d,d1
	bls.b	.cr
	cmp.w	#BKC_FRAME,d1
	bne.b	.nc
	move.w	#FLY_BKC,d2
	btst	d0,d2
	beq.b	.nc
.cr:	move.w	#FLY_TALL,d2
	btst	d0,d2
	bne.b	.tall
	movem.l	(a7)+,d0-d2/a6
	ori.b	#4,ccr				; (eq: over him)
	rts
.tall:	move.w	#$f,$4(a2)
	jsr	(bx_on_body).l
	sne	d0
	move.w	d1,$4(a2)
	tst.b	d0
	movem.l	(a7)+,d0-d2/a6			; (movem keeps the flags)
	beq.w	.r
	bra.b	.on
.nc:	movem.l	(a7)+,d0-d2/a6
.bd:	jsr	(bx_on_body).l
	beq.w	.r
.on:	movem.l	d0-d2/a0/a2/a5-a6,-(a7)
	movea.l	a2,a5				; a5: him
	tst.w	(opt_gameplay).l
	beq.w	.hit
	lea	(slot_char).l,a0
	lea	(hg_daze).l,a2			; (his side's daze)
	lea	(D_002276).l,a6			; a6: the thrower, the other one
	cmpa.l	#D_002226,a5
	beq.b	.s1
	addq.l	#2,a0
	addq.l	#2,a2
	lea	(D_002226).l,a6
	jsr	(dmg_tiertex).l			; (slot 2: not Tiertex's AI)
	bne.b	.hit
.s1:	cmpi.w	#CHAR_MIGUEL_,(a0)
	bne.b	.hit
	tst.w	(a2)
	bne.b	.hit
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.b	.hit
	move.w	$20(a5),d0
	or.w	$1e(a5),d0
	or.w	$1a(a5),d0
	or.w	$3e(a5),d0
	bne.b	.hit
	move.w	$6(a5),d0
	btst	#3,d0				; (up: a jump)
	bne.b	.hit
	moveq	#1,d1				; back: away from the thrower
	move.w	(a5),d2
	cmp.w	(a6),d2
	bhi.b	.b
	moveq	#2,d1
.b:	and.w	d1,d0
	beq.b	.hit
	move.w	$4(a5),d2			; standing (not his crouch's pictures, nor its parry's)
	cmp.w	#BKC_FRAME,d2
	beq.b	.hit
	cmp.w	#$b,d2
	bcs.b	.st
	cmp.w	#$d,d2
	bls.b	.hit
.st:	movea.l	a5,a6
	jsr	(mg_state).l			; (a2: his state)
	tst.b	MG_CAPE(a2)			; (MG_HELD)
	bne.b	.hit
	move.w	#BK_FRAME,$4(a5)		; his dodge shown
	movem.l	(a7)+,d0-d2/a0/a2/a5-a6
	ori.b	#4,ccr				; (eq: it flies on)
	rts
.hit:	movem.l	(a7)+,d0-d2/a0/a2/a5-a6
	andi.b	#$fb,ccr			; (ne)
.r:	rts

; damage.i dmg_apply, in place of its "lea dmg_char(pc),a0 / mulu.w (a0,d3.w),d0" (d0 = the blow's points by
; its strength, d3 = the attacker's character x 2, a6 the attacker): x his character's strength (moves.txt
; [character]); but Hans's belch (his frame $11): x 100 (user 2026-11-13: "a belch is gas, not muscle": the
; high kick's base points as they are, not x his 120; data alone could not: his high kick shares the line).
dmg_charf:
	cmp.w	#2*CHAR_HANS_,d3
	bne.b	.c
	cmpi.w	#$11,$4(a6)
	bne.b	.c
	mulu.w	#100,d0
	rts
.c:	lea	(dmg_char).l,a0
	mulu.w	(a0,d3.w),d0
	rts

; ai.i ai_other_options, in place of its "jsr (ai_fz_aa).l" (a6 me, the AI's; a5 the other; then ai_fz_aa, as
; ever): Shepski's bark offered (user 2026-11-15: his AI never barked; "yes to the wind-up version"): against a
; wind-up only, Brutus charging (Merkeva aiming his missile too, till the user's "ok" of 2026-11-15: gone), as
; he is now; the other on the
; floor in the bark's box (sh_code.i shr_bk's test), not in the air as seen, neither hit, falling, lying nor
; dazed already, the bark's cooldown over: AI_BARK points, the attack A_BARK (its plan: shepski.i sh_aiplan).
; Offered here, after the corners' and the dodges' options, where the model has it after the blocks': none of
; those between scores AI_BARK, so the three best are the same. The model: ai.py SH_BARK_AI, SH_BARK_WHEN
; 'windup'; content.py sh_bark_reaches.
; His ride (user 2026-11-26, shepski.i sh_ride) offered at the same charge, its cooldown none: his jump forward
; with no attack (O_JUMPOVER's plan) with Brutus's body in ai_mbox, none of it in ai_mnear (the user's harder
; mount, his forward jump coming down onto the back: from nearer, the horns on me before my jump's top; the
; model's probe: his body's nearest edge 144 .. 184 px from my x, a third of the tries on), AI_MOUNT points
; (user: both priorities tried, model/ai.py SH_MOUNT_AI; content.py sh_mount_reaches).
AI_BARK		equ	120
AI_MOUNT	equ	125
ai_bark:
	movem.l	d0-d7/a0-a5,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.no
	jsr	(en_char).l
	cmp.w	#CHAR_SHEPSKI_,d0
	bne.w	.no
	tst.b	(ai_oair).l
	bne.w	.no
	lea	(hg_daze).l,a2			; a2 -> the other's daze
	cmpa.l	#D_002226,a5
	beq.b	.o1
	addq.l	#2,a2
.o1:	exg	a5,a6
	jsr	(en_char).l
	exg	a5,a6
	cmp.w	#CHAR_BRUTUS_,d0		; Brutus charging (Merkeva's aim no longer: user 2026-11-15:
	bne.w	.no				; the bark came out after the launch and cost him the hit,
	cmpi.w	#EM_CHARGE,$20(a5)		; model/missile_probe.py)
	bne.w	.no
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.w	.no
	move.w	$3e(a5),d0
	or.w	$3c(a5),d0
	or.w	$40(a5),d0
	or.w	(a2),d0
	bne.b	.no
	lea	ai_mbox(pc),a1			; my ride
	bsr.b	.box
	beq.b	.nm
	lea	ai_mnear(pc),a1
	bsr.b	.box
	bne.b	.nm
	moveq	#AI_MOUNT,d0
	moveq	#O_JUMPOVER,d1
	bsr.b	.of
.nm:	lea	(sh_state).l,a0			; my bark's cooldown (spec.i sh_state)
	cmpa.l	#D_002226,a6
	beq.b	.b1
	lea	SH_LEN(a0),a0
.b1:	tst.w	SH_BCOOL(a0)
	bne.b	.no
	lea	ai_bbox(pc),a1
	bsr.b	.box
	beq.b	.no
	moveq	#AI_BARK,d0
	moveq	#A_BARK,d1
	bsr.b	.of
.no:	movem.l	(a7)+,d0-d7/a0-a5
	bra.w	ai_mk_opts			; (then Merkeva's missile's options, then ai_fz_aa)
.of:	moveq	#0,d2
	moveq	#0,d3
	jmp	(ai_offer).l
.box:	movea.l	a6,a2				; a1 a box of mine: ne if on his body
	jsr	(bx_place).l
	beq.b	.bx
	lea	(bx_a).l,a3
	movem.w	d0-d3,(a3)
	movea.l	a5,a2
	jmp	(bx_on_body).l
.bx:	rts
ai_bbox:	dc.b	80,140,-60,-1			; (sh_code.i shr_bbox)
ai_mbox:	dc.b	144,184,-40,-1
ai_mnear:	dc.b	0,143,-40,-1
	even

; ---- the AI against Merkeva's missile ----------------------------------------------------------------------
; User 2026-11-12 (in a gauntlet as Merkeva, fighters took it in the face 3-4 times running), 2026-11-15 ("wary
; after two hits"). Its light aim cannot be answered when seen (the hit about 5 updates after it begins, a
; reaction's time: model/missile_probe.py), only foreseen. Once AI_MK_HITS of his missiles have hit me in the
; fight (ai_mkhits, not blocked: ai_mk_tick), while he is out of both our reaches (the longer + AI_MK_FAR px,
; AI_MK_MIN at least) and can fire as I see him (his cooldown AI_MK_READY or less with nothing flying, or begun
; within my reaction + AI_MK_SEEN: a shot not seen yet), or his aim's or shot's picture is seen ($14, $15):
; a plan under way is dropped (ai_mk_drop); under his line (a crouch: all but Brutus, AI_MK_UNDER: the model's
; mk_under) or on guard (the retreat's back held: blocks.i bk_bottle), scored AI_MK (ai_mk_opts: the game's
; O_CROUCH, O_RETREAT, 4 updates); none of my blows, rushes or jumps meanwhile, my thrown ones and my lasso
; only; a jump-in, a charge or a leap from AI_MK_MIN px or more only after a shot of his (nothing flying, his
; cooldown over AI_MK_JUMP and at most MK_COOL_T - AI_MK_SHOT) (ai_mk_veto); Miguel's AI not to his cape
; (ai_mk_fetch). Hung on the AI's calls into ai_fz.i and mg_ai.i (the same lengths: the fight's half but for the
; two words). The model: ai.py MK_TELL .. MK_WARY, mk_ready, mk_tell, mk_under; the matrix: Merkeva 57.0 -> 56.8%
; (v Maria 22 -> 46, v Shepski 44 -> 23, v Hans 90 -> 76, v Brutus 12 -> 23: NOTES.md).
AI_MK		equ	60			; the option's score (ai.py MK_TELL, MK_GUARD)
AI_MK_HITS	equ	2			; (MK_WARY)
AI_MK_MIN	equ	80			; px (MK_NO_JUMP)
AI_MK_FAR	equ	8			; px (MK_FAR)
AI_MK_READY	equ	8			; updates (MK_GUARD_T)
AI_MK_SEEN	equ	2			; (MK_SEEN_T)
AI_MK_JUMP	equ	16			; (MK_NO_JUMP_T)
AI_MK_SHOT	equ	14			; (MK_SHOT_T)
AI_MK_UNDER	equ	$07ff&~(FLY_TALL|1<<CHAR_MERKEVA_)	; the characters whose crouch is under his line (fly_body)
AI_MK_PATIENCE	equ	12			; updates (MK_PATIENCE): he has been able to fire that long and has not:
						; no longer wary till his next shot, jump-ins, charges, leaps again
AI_MK_RUSH	equ	30			; (MK_RUSH) closing in worth this more while I am wary and he cannot fire

; ai.i ai_tick (in place of "jsr (ai_fz_tick).l"; a6 me, the AI's): his missile that flew at me an update
; ago is gone, my energy lower, no block of mine: one more that hit me; then ai_fz_tick
ai_mk_tick:
	movem.l	d0-d1/a0-a1,-(a7)
	lea	(ai_mkfly).l,a0
	move.w	(a0),d1
	clr.w	(a0)
	tst.w	(D_002366+6).l
	beq.b	.gone
	cmpi.b	#FR_MISSILE,(fr_kind).l
	bne.b	.r
	cmpa.l	(fr_target).l,a6
	bne.b	.r
	move.w	$46(a6),d0
	addq.w	#1,d0
	move.w	d0,(a0)
	bra.b	.r
.gone:	subq.w	#1,d1
	bmi.b	.r
	cmp.w	$46(a6),d1
	bls.b	.r
	lea	(bk_pic).l,a1
	cmpa.l	#D_002226,a6
	beq.b	.b
	addq.l	#2,a1
.b:	tst.w	(a1)
	bne.b	.r
	addq.w	#1,(ai_mkhits).l
.r:	lea	(ai_mkage).l,a0			; the updates he has been able to fire and has not
	cmpi.w	#CHAR_MERKEVA_,(ai_ochar).l
	bne.b	.a0
	bsr.w	ai_mk_cool
	tst.w	d0
	bne.b	.a0
	tst.w	(D_002366+6).l
	bne.b	.a0
	cmpi.w	#255,(a0)
	bcc.b	.ax
	addq.w	#1,(a0)
	bra.b	.ax
.a0:	clr.w	(a0)
.ax:	movem.l	(a7)+,d0-d1/a0-a1
	jmp	(ai_fz_tick).l

; ne if the other is Merkeva and I am wary of his launcher
ai_mk_on:
	cmpi.w	#CHAR_MERKEVA_,(ai_ochar).l
	bne.b	.no
	cmpi.w	#AI_MK_HITS,(ai_mkhits).l
	bcs.b	.no
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	ori.b	#4,ccr				; (eq)
	rts

; ne if his aim or his shot is seen: his picture $14 or $15, my reaction ago (as ai.i ai_seen's snapshot)
ai_mk_tell:
	movem.l	d0-d1/a0,-(a7)
	move.w	(ai_react).l,d0
	move.w	(ai_hn).l,d1
	subq.w	#1,d1
	bmi.b	.no
	cmp.w	d1,d0
	bls.b	.s
	move.w	d1,d0
.s:	jsr	(ai_snap).l
	moveq	#0,d0
	move.b	4(a0),d0
	sub.w	#$14,d0
	cmp.w	#1,d0
	bhi.b	.no
	movem.l	(a7)+,d0-d1/a0
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	movem.l	(a7)+,d0-d1/a0
	ori.b	#4,ccr				; (eq)
	rts

; d0 = his cooldown (a5 Merkeva: merkeva.i MK_COOL, updates)
ai_mk_cool:
	move.l	a0,-(a7)
	lea	(fs_state+MK_COOL).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.c
	lea	FS_SLEN(a0),a0
.c:	move.w	(a0),d0
	movea.l	(a7)+,a0
	rts

; d4 = the distance (px): ne if he is out of both our reaches and can fire as I see him
ai_mk_ready:
	movem.l	d0-d1,-(a7)
	move.w	(ai_reach).l,d0
	cmp.w	(ai_oreach).l,d0
	bge.b	.m
	move.w	(ai_oreach).l,d0
.m:	addq.w	#AI_MK_FAR,d0
	cmp.w	#AI_MK_MIN,d0
	bge.b	.f
	moveq	#AI_MK_MIN,d0
.f:	cmp.w	d0,d4
	blt.b	.no
	bsr.b	ai_mk_cool
	moveq	#MK_COOL_T-AI_MK_SEEN,d1
	sub.w	(ai_react).l,d1
	cmp.w	d1,d0
	bgt.b	.yes
	cmp.w	#AI_MK_READY,d0
	bgt.b	.no
	tst.w	(D_002366+6).l
	bne.b	.no
	cmpi.w	#AI_MK_PATIENCE,(ai_mkage).l	; (his shot held past my patience: not wary)
	bhi.b	.no
.yes:	movem.l	(a7)+,d0-d1
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	movem.l	(a7)+,d0-d1
	ori.b	#4,ccr				; (eq)
	rts

; d4 = the distance now (px; a6 me, a5 the other)
ai_mk_dnow:
	movem.l	d1/a1,-(a7)
	movea.l	a6,a1
	jsr	(ai_px).l
	move.w	d1,d4
	movea.l	a5,a1
	jsr	(ai_px).l
	sub.w	d1,d4
	bpl.b	.ab
	neg.w	d4
.ab:	lsr.w	#4,d4
	movem.l	(a7)+,d1/a1
	rts

; ai.i ai_decide, a plan under way (in place of "jsr (ai_fz_drop).l"): eq, the plan dropped: I am free, no
; press of mine under way, not under his line or on guard already (nor dodging a bottle), and his aim is seen
; or he can fire; else ai_fz_drop's
ai_mk_drop:
	movem.l	d0/d4,-(a7)
	bsr.w	ai_mk_on
	beq.b	.fz
	jsr	(ai_free).l
	bne.b	.fz
	tst.w	(ai_left).l
	bne.b	.fz
	move.b	(ai_last).l,d0
	cmp.b	#O_CROUCH,d0
	beq.b	.fz
	cmp.b	#O_RETREAT,d0
	beq.b	.fz
	cmp.b	#O_RETREAT6,d0
	beq.b	.fz
	cmp.b	#O_JUMPBOT,d0
	beq.b	.fz
	cmp.b	#O_DUCKBOT,d0
	beq.b	.fz
	cmp.b	#O_JUMPKEG,d0
	beq.b	.fz
	bsr.w	ai_mk_tell
	bne.b	.dr
	bsr.b	ai_mk_dnow
	bsr.w	ai_mk_ready
	beq.b	.fz
.dr:	clr.w	(ai_pn).l
	movem.l	(a7)+,d0/d4
	ori.b	#4,ccr				; (eq: dropped)
	rts
.fz:	movem.l	(a7)+,d0/d4
	jmp	(ai_fz_drop).l

; ai.i ai_attack_options (in place of "jsr (ai_fz_opts).l"), d6 the attack: ne, not now; else ai_fz_opts'
ai_mk_veto:
	movem.l	d0/d4,-(a7)
	bsr.w	ai_mk_on
	beq.b	.ok
	move.w	(ai_dist).l,d4
	bsr.w	ai_mk_ready			; he can fire: my thrown ones and my lasso only
	beq.b	.w
	cmp.w	#A_LASSO,d6
	beq.b	.w
	cmp.w	#A_KISS,d6
	beq.b	.w
	cmp.w	#A_BOTTLE_HI,d6
	beq.b	.w
	cmp.w	#A_BOTTLE_LO,d6
	beq.b	.w
	cmp.w	#A_FZTHROW,d6
	bcs.b	.skip
	cmp.w	#A_SPLASH,d6
	bls.b	.w
.skip:	movem.l	(a7)+,d0/d4
	andi.b	#$fb,ccr			; (ne: not now)
	rts
.w:	cmp.w	#A_JUMPIN,d6			; a jump-in, a charge, a leap from afar: after a shot of his
	beq.b	.j
	cmp.w	#A_CHARGE,d6
	beq.b	.j
	cmp.w	#A_LEAP,d6
	bne.b	.ok
.j:	cmp.w	#AI_MK_MIN,d4
	blt.b	.ok
	tst.w	(D_002366+6).l
	bne.b	.skip
	cmpi.w	#AI_MK_PATIENCE,(ai_mkage).l	; (or his shot held past my patience)
	bhi.b	.ok
	bsr.w	ai_mk_cool
	cmp.w	#AI_MK_JUMP,d0
	ble.b	.skip
	cmp.w	#MK_COOL_T-AI_MK_SHOT,d0
	bgt.b	.skip
.ok:	movem.l	(a7)+,d0/d4
	jmp	(ai_fz_opts).l

; ai.i ai_other_options, after ai_bark (d4 the distance as seen): under his line or on guard, offered; then
; ai_fz_aa, as ever
ai_mk_opts:
	movem.l	d0-d7/a0-a5,-(a7)
	bsr.w	ai_mk_on
	beq.b	.x
	bsr.w	ai_mk_tell
	bne.b	.of
	bsr.w	ai_mk_ready
	beq.b	.x
.of:	moveq	#O_CROUCH,d1
	move.w	(ai_kchar).l,d0
	move.w	#AI_MK_UNDER,d2
	btst	d0,d2
	bne.b	.go
	moveq	#O_RETREAT,d1
.go:	moveq	#AI_MK,d0
	moveq	#0,d2
	moveq	#0,d3
	jsr	(ai_offer).l
.x:	movem.l	(a7)+,d0-d7/a0-a5
	jmp	(ai_fz_aa).l

; ai.i ai_dodge, a thrown one of Franz's kinds or the missile seen (in place of "jsr (ai_fz_seen).l"; d5 its
; kind): the missile at one tall crouched (FLY_TALL: no ducking it): eq, not dodged; else ai_fz_seen
ai_mk_seen:
	cmp.w	#FR_MISSILE,d5
	bne.b	.fz
	movem.l	d0-d1,-(a7)
	move.w	(ai_kchar).l,d0
	move.w	#FLY_TALL,d1
	btst	d0,d1
	movem.l	(a7)+,d0-d1			; (movem keeps the flags)
	beq.b	.fz
	ori.b	#4,ccr				; (eq)
	rts
.fz:	jmp	(ai_fz_seen).l

; ai.i ai_other_options, the approach (d4 the distance as seen; user 2026-11-15: "it should take every idle
; time as an opportunity to either shorten the distance, or counter with a projectile"): ne if I am wary of
; his launcher and he cannot fire (not ready as I see him, no aim seen, nothing flying): closing in whatever his
; reach (ai_mk_rush), worth AI_MK_RUSH more (ai_mk_rushb: d0 the score)
ai_mk_rush:
	bsr.w	ai_mk_on
	beq.b	.r
	bsr.w	ai_mk_ready
	bne.b	.no
	bsr.w	ai_mk_tell
	bne.b	.no
	tst.w	(D_002366+6).l
	bne.b	.no
	andi.b	#$fb,ccr			; (ne)
.r:	rts
.no:	ori.b	#4,ccr				; (eq)
	rts
ai_mk_rushb:
	bsr.b	ai_mk_rush
	beq.b	.r
	add.w	#AI_MK_RUSH,d0
.r:	rts

; ai.i ai_other_options (in place of "bsr.w ai_recover"): no standing to refill when wary of his launcher
ai_mk_rest:
	bsr.w	ai_mk_on
	bne.b	.r
	jmp	(ai_recover).l
.r:	rts

; miguel.i mg_update (in place of "jsr (mg_ai_fetch).l"; a6 Miguel): not to his cape while Merkeva's aim is seen
; or he can fire at the wary AI; else mg_ai_fetch
ai_mk_fetch:
	movem.l	d4/a5,-(a7)
	lea	(D_002226).l,a5
	cmpa.l	a5,a6
	bne.b	.o
	lea	(D_002276).l,a5
.o:	bsr.w	ai_mk_on
	beq.b	.go
	bsr.w	ai_mk_tell
	bne.b	.no
	bsr.w	ai_mk_dnow
	bsr.w	ai_mk_ready
	beq.b	.go
.no:	movem.l	(a7)+,d4/a5
	rts
.go:	movem.l	(a7)+,d4/a5
	jmp	(mg_ai_fetch).l

; ai.i ai_lands' jump-in, in place of its "move.w #EN_SPEED,d6 / tst.b (turbo).l / bne / move.w #128,d6" (10
; bytes back to the fight's half): d6 = my jump's step an update (1/16 px): the walk step (the original
; timing's: 128), in turbo under GAMEPLAY ENHANCED x my character's walk steps an update (moves.txt [jump],
; jump_tab +12: Shepski's 2; ai_kchar as ai_arc's). Found 2026-11-15 by model/ai_check.py --enemy 1: the 68000
; counted one step for everyone, so his AI offered no jump-in where it lands and fired late where it did (the
; model: ai.py Know.jstep).
ai_jstep:
	move.w	#128,d6
	tst.b	(turbo).l
	beq.b	.r
	move.w	#EN_SPEED,d6
	tst.w	(opt_gameplay).l
	beq.b	.r
	movem.l	d0/a0,-(a7)
	move.w	(ai_kchar).l,d0
	lsl.w	#4,d0
	lea	(jump_tab).l,a0
	move.b	12(a0,d0.w),d0
	andi.w	#$ff,d0
	mulu.w	d0,d6
	movem.l	(a7)+,d0/a0
.r:	rts

; ---- two buttons: a fighter's moves by button ------------------------------------------------------------
; User 2026-10-31 ("map all the moves and specials to the 2-button layout. Both buttons will have to feel
; equally important"), 2026-11-13 (upper body fire 1, lower body fire 2; his exceptions), the sheet agreed
; 2026-11-15 (NOTES.md "The 2-button layout"). A 2-button player's press keeps its stick and its button
; (versus.i pad_input: pad_press): his motions and his slot's update read the stick as he holds it. When the
; press becomes a move (engine.i en_dispatch: pad_disp), his table gives the 1-button input in its place:
; pad_tab, a row a character: fire 1's six places of the stick (none, forward, back, down, down + forward,
; down + back), fire 2's six, then his record's field in fs_state + 1 (0: none). An entry: the 1-button
; input (PD_P fire .. PD_X down + back + fire: the engine's move, id = entry + 1, his slot's specials as
; ever), and for a move that shares its input with one of the other button's:
;   PD_NS  none of his slot's specials for this press (engine.i en_special: pad_special);
;   PD_NM  the engine's own record for this move, not his slot's (engine.i en_move: pad_move), unless his
;          special chose one already (his record's field set: Kwon's counter);
;   PD_Vx  his variant of this input only (his slot's own record, or its id changed, at the move's first
;          update), else the move x (his record's field cleared: chosen afresh; with PD_NM, the engine's own).
; In close (user 2026-11-15): a button alone gives its plain move; a direction with fire 1 the throw (Hans,
; Igor) or the elbow (Kwon: forward), with fire 2 the head's (Igor's, Merkeva's headbutt, Hans's belch) or
; Maria's hip check.
; pad_alt: an entry replaced while a state of his holds (a motion armed, a run's finisher).
; No dead inputs (user 2026-11-13, 2026-11-15: "replicate an existing one, even if it means taking it from the
; other button"): standing, a button's own basic move; crouched, the other button's for that place where the
; button has none. In the air either button: the jump attack by the jump's way, as with one button.
; The computer's and a 1-button player's presses: untouched (pad_live: 0).
PAD_BTN		equ	0			; (pad_st, a side's) his last press's button: 1, 2 (0: one button)
PAD_FL		equ	1			; this dispatch's move: bit 0 PD_NS, 1 PD_NM, 2 PD_Vx
PAD_FB		equ	2			; (PD_Vx) the move x
PAD_ID		equ	3			; the move the press gave (PD_NM: that one only)
PAD_REC		equ	4			; his record's field in fs_state + 1 (0: none)
PAD_LEN		equ	6
PD_P		equ	0			; fire: the punch
PD_K		equ	1			; forward + fire: the high kick
PD_S		equ	2			; back + fire: the spin kick
PD_C		equ	3			; down + fire: the crouching punch
PD_W		equ	4			; down + forward + fire: the sweep
PD_X		equ	5			; down + back + fire: the spin sweep
PD_NS		equ	8
PD_NM		equ	16
PD_VP		equ	(EM_PUNCH<<5)
PD_VS		equ	(EM_SPINKICK<<5)
PD_VK		equ	(EM_KICK<<5)
PD_VW		equ	(EM_SWEEP<<5)
PAD_ROW		equ	14
PD_AIR		equ	13			; (a row's last byte) his jump attacks by button: fire 1's id, fire 2's << 4 (0: by
						; the stick, as with one button)

pad_tab:
	; Kwon: the jab (strong: the reverse punch), forward in close the elbow, down the crouching punch /
	; the high kick (charged: the 360), back the back kick, down the sweeps, forward then down the axe kick
	; (pad_alt); the counter on either
	dc.b	PD_P,PD_K|PD_NS|PD_VP,PD_P,PD_C|PD_NM,PD_C|PD_NM,PD_C|PD_NM
	dc.b	PD_K|PD_NM,PD_K|PD_NM,PD_S,PD_W,PD_W,PD_X
	dc.b	KW_REC+1,0
	; Igor (user 2026-11-15): the butt strike (back: spinning), a direction in close the hip throw, down
	; the crouching strike / the bayonet lunge ("it's a knee blow"), a direction in close the headbutt,
	; down the stock's sweeps
	dc.b	PD_K|PD_NM,PD_S|PD_VK|PD_NM,PD_S,PD_C,PD_C,PD_C
	dc.b	PD_P,PD_K|PD_VP,PD_K|PD_VP,PD_W,PD_W,PD_X
	dc.b	0,0
	; Shepski: the paw, forward the lunge-bite (forward, forward: the leap: user 2026-11-15, fire 1's
	; again), down the counter-bite, down + forward the dash-bite / the rearing, down the run under the
	; legs, the bark (back, back)
	dc.b	PD_P,PD_K,PD_P,PD_X,PD_W,PD_X
	dc.b	PD_S,PD_S,PD_S,PD_C,PD_C,PD_C
	dc.b	0,0
	; Maria: the punch, back the backfist, the kiss (down, down, back), down the crouching punch / the
	; high kick, a direction in close the hip check, down the side kick
	dc.b	PD_P,PD_P,PD_S,PD_C,PD_C,PD_C
	dc.b	PD_K|PD_NM,PD_K,PD_K,PD_W,PD_W,PD_W
	dc.b	0,0
	; Helga: the punch (strong: the hammer), the lasso (forward, back: helga.i hg_start, fire 1's), down
	; the crouching punch / her kick, down the foot sweep; in the air fire 1 the stomp, fire 2 the knee,
	; whatever the jump (user 2026-11-15)
	dc.b	PD_P,PD_P,PD_P,PD_C,PD_C,PD_C
	dc.b	PD_K,PD_K,PD_K,PD_W,PD_W,PD_W
	dc.b	0,EM_FLYKICK<<4|EM_JKICK
	; Miguel: the sword's lunge, the cape's throw (down, forward, forward: user 2026-11-15, fire 1's
	; again; pad_alt: down + forward too), down the crouching thrust / the push kick, back the spin
	; kick, down the sweeps
	dc.b	PD_K,PD_K,PD_K,PD_C,PD_C,PD_C
	dc.b	PD_P,PD_P,PD_S,PD_W|PD_NS,PD_W|PD_NS,PD_X
	dc.b	0,0
	; Brutus: the horns: the hook, forward in close the toss, charged the charge / the hooves: the
	; rearing, forward the buck, down the stomp (held: the quake; brutus.i br_hold: fire 2's; fire 1
	; attacks meanwhile: pad_both1)
	dc.b	PD_S,PD_K|PD_VS,PD_S,PD_S,PD_S,PD_S
	dc.b	PD_P,PD_K|PD_NS|PD_NM,PD_P,PD_C,PD_C,PD_C
	dc.b	BR_REC+1,0
	; Hans: the punch, a direction in close the throw, down the crouching punch / the high kick, a
	; direction in close the belch, back the spin kick, down the shoulder ram
	dc.b	PD_P,PD_S|PD_VP,PD_S|PD_VP,PD_C,PD_C,PD_C
	dc.b	PD_K|PD_NM,PD_K,PD_K|PD_VS,PD_W,PD_W,PD_W
	dc.b	0,0
	; Franz: in his hands: the towel snap (mashed: the splash), back the tray smack, down the kneeling
	; snap / the stein lob (no direction: user 2026-11-15), forward the wallet (user: fire 2's), down then
	; forward the throw, charged the keg
	dc.b	PD_P,PD_P,PD_S,PD_C,PD_C,PD_C
	dc.b	PD_X,PD_K,PD_X,PD_X,PD_X,PD_X
	dc.b	0,0
	; Sagan: the punch, down the knife-hand, down + back the overhead / the high kick, back the spin
	; kick, down the slide; his run ended by fire 1 in the overhead, by fire 2 in the slide (pad_alt)
	dc.b	PD_P,PD_P,PD_P,PD_C,PD_C,PD_X
	dc.b	PD_K,PD_K,PD_S,PD_W,PD_W,PD_W
	dc.b	0,0
	; Merkeva (no crouch): the punch, back cornered the shove, the missile (down, forward, forward:
	; pad_alt) / the high kick, a direction in close the headbutt (user 2026-11-15: the head fire 2's),
	; back the spin kick; in the air fire 1 the tackle, fire 2 the knee (as Helga's: two jump attacks)
	dc.b	PD_P,PD_P,PD_S|PD_VP,PD_P,PD_P,PD_S|PD_VP
	dc.b	PD_K|PD_NM,PD_K,PD_K|PD_VS,PD_K|PD_NM,PD_K,PD_K|PD_VS
	dc.b	0,EM_JKICK<<4|EM_FLYKICK

; An entry replaced: the places (bit (button - 1) x 6 + the stick's place; bit 15: his word equal to the
; value, else not zero; bit 14: his word cleared; bit 13: his byte, not his word; bit 12: the entry kept, the
; word cleared only), his character, the entry, slot 1's word (at an even address), slot 2's from it, the
; value. The first that holds.
PA_F1		equ	0
PA_F2		equ	6
pad_alt:
	dc.w	(1<<(PA_F2+3))			; Kwon, fire 2 + down, forward let go just before (his axe
	dc.b	CHAR_KWON_,PD_C			; kick's window): the axe kick
	dc.l	fs_state+KW_AXE
	dc.w	FS_SLEN,0
	dc.w	$8000|(1<<(PA_F1+4))		; Miguel, fire 1 + down + forward, the throw armed: his sweep's
	dc.b	CHAR_MIGUEL_,PD_W		; input (miguel.i mg_special: the throw)
	dc.l	fs_state+MG_STAGE
	dc.w	FS_SLEN,2
	dc.w	$2000|($3f<<PA_F2)		; Brutus, fire 2, his stomp's hold (brutus.i br_hold): its press
	dc.b	CHAR_BRUTUS_,PD_C		; the stomp whatever the stick now (user 2026-11-13)
	dc.l	fs_state+BR_SH
	dc.w	FS_SLEN,0
	dc.w	(1<<(PA_F1+3))|(1<<(PA_F1+4))	; Sagan, his run's finisher (sagan.i sg_update): fire 1 the
	dc.b	CHAR_SAGAN_,PD_P		; overhead
	dc.l	fs_state+SG_FIN
	dc.w	FS_SLEN,0
	dc.w	(1<<(PA_F2+0))|(1<<(PA_F2+1))|(1<<(PA_F2+2))	; fire 2 the slide
	dc.b	CHAR_SAGAN_,PD_W
	dc.l	fs_state+SG_FIN
	dc.w	FS_SLEN,0
	dc.w	(1<<(PA_F1+1))|(1<<(PA_F1+4))	; Merkeva, fire 1 + forward: cooling down, his punch (armed or
	dc.b	CHAR_MERKEVA_,PD_P		; not: no headbutt of fire 1's in the missile's place)
	dc.l	fs_state+MK_COOL
	dc.w	FS_SLEN,0
	dc.w	$8000|(1<<(PA_F1+1))|(1<<(PA_F1+4))	; ... the missile armed: the missile (else his punch)
	dc.b	CHAR_MERKEVA_,PD_K|PD_VP
	dc.l	fs_state+MK_STAGE
	dc.w	FS_SLEN,2
	dc.w	$8000|$4000|$1000|($3f<<PA_F2)	; fire 2, the missile armed: the motion forgotten (no missile
	dc.b	CHAR_MERKEVA_,0			; of fire 2's: his kick, his headbutt)
	dc.l	fs_state+MK_STAGE
	dc.w	FS_SLEN,2
	dc.w	0
pad_st:	dcb.b	2*PAD_LEN,0
	even

; a6: a0 = his pad_st; ne if he is a player's with two buttons (not the attract's demo, whose slot 1 is the
; computer's)
pad_two:
	lea	pad_st(pc),a0
	cmpa.l	#D_002226,a6
	beq.b	.p1
	addq.l	#PAD_LEN,a0
	tst.b	(demo_on).l
	bne.b	.no
	cmpi.w	#GM_VERSUS,(game_mode).l
	bne.b	.no
	tst.w	(opt_buttons2).l
	rts
.p1:	tst.b	(demo_on).l
	bne.b	.no
	tst.w	(opt_buttons).l
	rts
.no:	cmp.w	d0,d0				; (eq)
	rts

; a6: a0 = his pad_st, d0 = his last press's button (1, 2) if he is a 2-button player, else 0; its flags
pad_live:
	moveq	#0,d0
	bsr.b	pad_two
	beq.b	.r
	move.b	PAD_BTN(a0),d0
.r:	tst.b	d0
	rts

; helga.i hg_start: ne if a6's press is a 2-button player's fire 2 (her lasso is fire 1's)
pad_is2:
	movem.l	d0/a0,-(a7)
	bsr.b	pad_live
	subq.b	#2,d0
	seq	d0
	tst.b	d0
	movem.l	(a7)+,d0/a0			; (movem keeps the flags)
	rts

; brutus.i br_hold, a1 = a6's fire 1's record (qol.i fire_frames, versus.i p2_frames): a 2-button player's:
; his fire 2's (the stomp and its hold are the hooves')
pad_rec2:
	move.l	a0,-(a7)
	bsr.b	pad_two
	beq.b	.r
	addq.l	#8,a1
.r:	movea.l	(a7)+,a0
	rts

; engine.i en_air (in place of "bsr.w en_rel / lea jump_attack_table(pc),a0": 2 bytes back), d0 the input (now
; or kept): d1 = its direction, a0 = the jump attacks by it (as replaced); a 2-button player whose row has
; PD_AIR: his button's jump attack whatever the jump (user 2026-11-15: Helga's stomp fire 1, her knee fire 2;
; "if there were more fighters with more than one aerial attack, we'd do the split just the same")
pad_air:
	jsr	(en_rel).l
	movem.l	d0/d3,-(a7)
	bsr.w	pad_live
	move.b	d0,d3
	beq.b	.as
	jsr	(en_char).l
	mulu.w	#PAD_ROW,d0
	lea	pad_tab(pc),a0
	move.b	PD_AIR(a0,d0.w),d0
	beq.b	.as
	subq.b	#1,d3
	beq.b	.b1
	lsr.b	#4,d0
.b1:	andi.b	#15,d0
	lea	pad_aid(pc),a0
	move.b	d0,(a0)
	moveq	#0,d1
	bra.b	.r
.as:	lea	(jump_attack_table).l,a0
.r:	movem.l	(a7)+,d0/d3
	rts
pad_aid:	dc.b	0,0

; qol.i fire_vbl, versus.i p2_vbl (in place of their "tst.w (opt_buttons).l", "(opt_buttons2).l"): ne if both
; buttons down spend both (two buttons); eq with one button, and while Brutus's stomp's hold is on on that
; side (user 2026-11-15: "when he is holding fire2 for the quake, he should still be able to attack with fire1,
; without that cancelling the quake hold. That is the whole point of preferring a 2-button layout")
pad_both1:
	tst.w	(opt_buttons).l
	beq.b	.r
	cmpi.w	#CHAR_BRUTUS_,(slot_char).l
	bne.b	.ne
	tst.b	(fs_state+BR_SH).l
	beq.b	.ne
	cmp.w	d0,d0				; (eq)
.r:	rts
.ne:	andi.b	#$fb,ccr			; (ne)
	rts
pad_both2:
	tst.w	(opt_buttons2).l
	beq.b	.r
	cmpi.w	#CHAR_BRUTUS_,(slot_char+2).l
	bne.b	.ne
	tst.b	(fs_state+FS_SLEN+BR_SH).l
	beq.b	.ne
	cmp.w	d0,d0				; (eq)
.r:	rts
.ne:	andi.b	#$fb,ccr			; (ne)
	rts

; versus.i pad_input's attack (in place of ctl.i pad_fire): d0 its strength, d1 its button (1, 2), d5 his
; CONTROLS buttons setting: the strength, the button kept (one button: 0), the direction latched while fire
; was held (ctl.i pad_latch: every press now, the stick no longer set by the button)
pad_press:
	move.w	d0,$a(a6)
	move.l	a0,-(a7)
	lea	pad_st(pc),a0
	cmpa.l	#D_002226,a6
	beq.b	.s
	addq.l	#PAD_LEN,a0
.s:	tst.w	d5
	bne.b	.two
	moveq	#0,d1
.two:	move.b	d1,PAD_BTN(a0)
	movea.l	(a7)+,a0
	jmp	(pad_latch).l

; engine.i en_dispatch's start (in place of "move.w $6(a6),d0 / bsr.w en_rel": 2 bytes back to the fight's
; half): a 2-button player's press on the floor (fire, not up): his input ($6) the 1-button one his table
; gives its button and stick, this move's flags set (else none); then as replaced: d0 = his input, d1 = its
; direction (en_rel; d2 used).
pad_disp:
	movem.l	d3-d5/a0-a2,-(a7)
	bsr.w	pad_live
	clr.b	PAD_FL(a0)
	tst.b	d0
	beq.w	.r
	move.w	$6(a6),d3
	btst	#4,d3
	beq.w	.r
	btst	#3,d3
	bne.w	.r
	moveq	#0,d4				; d4: its place in his row: (button - 1) x 6 + the stick's
	move.b	d0,d4
	subq.w	#1,d4
	mulu.w	#6,d4
	move.w	d3,d0
	jsr	(en_rel).l
	add.w	d1,d4
	btst	#2,d3
	beq.b	.nd
	addq.w	#3,d4
.nd:	jsr	(en_char).l
	move.w	d0,d5				; d5: his character
	mulu.w	#PAD_ROW,d0
	lea	pad_tab(pc),a1
	adda.w	d0,a1
	move.b	12(a1),PAD_REC(a0)
	move.b	(a1,d4.w),d3			; d3: the entry
	lea	pad_alt(pc),a1
.alt:	move.w	(a1),d0
	beq.b	.got
	btst	d4,d0
	beq.b	.nx
	cmp.b	2(a1),d5
	bne.b	.nx
	movea.l	4(a1),a2
	cmpa.l	#D_002226,a6
	beq.b	.s1
	adda.w	8(a1),a2
.s1:	move.w	(a2),d1
	btst	#13,d0
	beq.b	.wd
	lsr.w	#8,d1
.wd:	tst.w	d0
	bpl.b	.nz
	cmp.w	10(a1),d1
	bne.b	.nx
	bra.b	.hit
.nz:	tst.w	d1
	beq.b	.nx
.hit:	btst	#12,d0
	bne.b	.kp
	move.b	3(a1),d3
.kp:	btst	#14,d0
	beq.b	.got
	clr.w	(a2)
	bra.b	.got
.nx:	lea	12(a1),a1
	bra.b	.alt
.got:	moveq	#7,d0				; d0: its 1-button input (PD_P ..): the engine's move d0 + 1
	and.b	d3,d0
	move.b	d0,d1
	addq.b	#1,d1
	move.b	d1,PAD_ID(a0)
	moveq	#0,d1				; its flags, the move x
	move.b	d3,d1
	lsr.b	#5,d1
	move.b	d1,PAD_FB(a0)
	lsr.b	#3,d3
	andi.b	#3,d3
	tst.b	d1
	beq.b	.nv
	bset	#2,d3
.nv:	move.b	d3,PAD_FL(a0)
	moveq	#$10,d3				; d3: his input: fire, down, forward or back
	cmp.b	#PD_C,d0
	bcs.b	.st
	subq.b	#PD_C,d0
	addq.w	#4,d3
.st:	tst.b	d0
	beq.b	.set
	tst.w	($45e).l			; (forward: right, on the right left; engine.i en_rel)
	beq.b	.rt
	eori.b	#3,d0
.rt:	or.b	d0,d3
.set:	move.w	d3,$6(a6)
.r:	movem.l	(a7)+,d3-d5/a0-a2
	move.w	$6(a6),d0
	jmp	(en_rel).l

; engine.i en_special (in place of "jsr (fs_special).l"), d4 the move about to start: his slot's, but PD_NS
pad_special:
	move.l	a0,-(a7)
	lea	pad_st(pc),a0
	cmpa.l	#D_002226,a6
	beq.b	.s
	addq.l	#PAD_LEN,a0
.s:	btst	#0,PAD_FL(a0)
	movea.l	(a7)+,a0			; (movea keeps the flags)
	bne.b	.r
	jmp	(fs_special).l
.r:	rts

; engine.i en_move (in place of "jsr (fs_move).l"), a2 the move's slot, a0 its record (the engine's; d0 free):
; his slot's, but his move on the floor under PD_NM (the move the press gave: the engine's record, unless his
; special chose one) or PD_Vx (once, at its first update: his slot's own record or its id changed, his
; variant; else the move x, its record the engine's then his slot's)
pad_move:
	movem.l	d1/a1,-(a7)
	lea	pad_st(pc),a1
	cmpa.l	#D_002226,a6
	beq.b	.s
	addq.l	#PAD_LEN,a1
.s:	move.b	PAD_FL(a1),d1
	andi.b	#6,d1
	beq.w	.go
	move.l	a6,d0
	add.l	#$20,d0
	cmp.l	a2,d0
	bne.w	.go
	btst	#2,d1
	bne.b	.var
	moveq	#0,d0
	move.b	PAD_ID(a1),d0
	cmp.w	(a2),d0
	bne.w	.go
	bsr.w	pad_rec
	beq.b	.x
	tst.l	(a1)
	bgt.b	.go
.x:	movem.l	(a7)+,d1/a1
	rts
.var:	move.w	2(a2),d0
	or.w	4(a2),d0
	bne.b	.go
	bclr	#2,PAD_FL(a1)
	move.l	a0,-(a7)			; (the engine's record)
	move.w	(a2),-(a7)
	jsr	(fs_move).l			; his choice made; its first record may be another's
	move.w	(a7)+,d0			; (brutus.i br_move's .ch leaves his stomp's for his
	cmp.w	(a2),d0				; punch and kick: found 2026-11-15, emu/pad2_check.py), so
	bne.b	.own				; asked again, as the engine does (en_start, en_run)
	movea.l	(a7),a0
	jsr	(fs_move).l
	cmpa.l	(a7)+,a0
	bne.b	.x
	moveq	#0,d0
	move.b	PAD_FB(a1),d0
	move.w	d0,(a2)
	move.b	d0,PAD_ID(a1)			; (PD_NM with it: the move x the engine's own)
	andi.b	#2,PAD_FL(a1)
	move.w	d0,d1
	move.l	a1,-(a7)
	bsr.w	pad_rec
	beq.b	.nr
	clr.l	(a1)
.nr:	movea.l	(a7)+,a1
	lsl.w	#2,d1
	lea	(move_table-4).l,a0
	tst.b	(turbo).l
	beq.b	.o
	lea	(move_table_t-4).l,a0
.o:	movea.l	(a0,d1.w),a0
	btst	#1,PAD_FL(a1)
	bne.w	.x
.go:	movem.l	(a7)+,d1/a1
	jmp	(fs_move).l
.own:	addq.l	#4,a7				; (its id changed: his variant)
	bra.w	.x

; a1 = a6's pad_st: a1 = his record's field in fs_state (ne), or eq: he has none
pad_rec:
	moveq	#0,d0
	move.b	PAD_REC(a1),d0
	beq.b	.r
	lea	(fs_state-1).l,a1
	adda.w	d0,a1
	cmpa.l	#D_002226,a6
	beq.b	.s
	lea	FS_SLEN(a1),a1
.s:	moveq	#1,d0				; (ne)
.r:	rts
