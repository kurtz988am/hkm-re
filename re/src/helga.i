; helga.i - Helga's own moves (the remaster: user 2026-10-30; AV builds), GAMEPLAY ENHANCED.
; Her knee guard (frame 18, the block: blocks.i stops low blows with it too) is her kick's wind-up (user):
; her kick (forward + fire, frame $A: the high front kick) shows it 2 ticks before the leg goes out,
; a heavier, slower kick than the others' (its damage, moves.txt; the hit: the boot, content/boxes.txt).
; Her chain lasso (user): forward, then back + fire (hg_motion, hg_start; back + fire alone: nothing, she
; has no spin kick):
; she casts (her punch's picture) and the chain flies out from her fist, mid to low (it catches crouchers
; and Shepski; one jumping low enough too, brought down to the floor, user), HG_STEP px a tick up to
; HG_RANGE. A block (back held on
; the floor, standing or crouching) stops it; landing, it pulls by itself (her pull, frame 20): the
; victim's move cut short, shown hit (his frame $10), dragged in until she touches him, then left dazed
; in front of her for HG_DAZE_T updates (no input, not stunned: hittable; a hit ends it): her blow, the
; player's choice (user: as Mortal Kombat's Scorpion);
; missed or blocked, the chain comes back and she recovers slowly. Once every HG_COOL_T updates (no spam).
; The chain: one ring (frame 21) every 4 px along it, from her fist to its tip (hg_draw).
; Her new moves (user 2026-11-10; GAMEPLAY ENHANCED; her pictures content/frames.txt): a strong
; punch (fire held) the hammer blow (26: the fists clasped high, a tell; 27: smashed down at her belt line;
; a strong punch's damage); down + forward + fire the foot sweep (5 = 24, crouched first); her straight jump's
; attack the air stomp (frame 3, held until she lands), landing HG_STOMP points more (the curb stomp's, user
; 2026-11-11: its knockdown and its own move dropped, he rose before it), never his last (hg_push).

	include	"helga_h.i"
	include	"shepski_h.i"			; (his character)

; Her slot (spec.i: assembled by build.py for SPEC_A and SPEC_B; the common layout, FSX_*):
	dc.w	CHAR_HELGA_
	bra.w	hg_update
	bra.w	hg_move
	bra.w	hg_push
	dc.w	$b040,$4e75			; (hit)
	dc.w	$b040,$4e75			; (draw)
	dc.w	$b040,$4e75			; (recoil)
	bra.w	hg_draw				; (post)
	bra.w	hg_ai_lands			; (lands)
	dc.w	$b040,$4e75			; (special)
	dc.w	$b040,$4e75			; (fly)
	dc.w	$b040,$4e75			; (ai plan)

; engine.i en_move, a0 = the record of the move in slot a2 (her floor move's): her own in its place, chosen at its
; start (HG_REC): her kick, the hammer blow (a strong punch), the foot sweep; in the air, the air stomp.
hg_move:
	tst.w	(opt_gameplay).l
	beq.w	.r
	movem.l	d0/a1/a3,-(a7)
	jsr	(en_char).l
	cmp.w	#CHAR_HELGA_,d0
	bne.w	.x
	lea	$20(a6),a1			; (the floor move's slot, else the jump attack's)
	cmpa.l	a1,a2
	beq.b	.fl
	cmpi.w	#EM_JKICK,(a2)			; her straight jump's attack: the air stomp, held to the
	bne.b	.x				; landing (the landing ends it)
	lea	mv_astomp_o(pc),a0
	bsr.b	.t
	bra.b	.x
.fl:	bsr.w	hg_fs
	move.l	HG_REC(a3),d0
	beq.b	.ch
	bmi.b	.x				; (the engine's)
	movea.l	d0,a0
	bra.b	.x
.ch:	move.l	#-1,HG_REC(a3)
	move.w	(a2),d0
	cmp.w	#EM_KICK,d0
	bne.b	.np
	lea	mv_hkick_o(pc),a0
	bra.b	.k
.np:	cmp.w	#EM_PUNCH,d0
	bne.b	.ns
	cmpi.w	#2,$a(a6)			; (strong)
	bne.b	.x
	lea	mv_hammer_o(pc),a0
	bra.b	.k
.ns:	cmp.w	#EM_SWEEP,d0
	bne.b	.x
	lea	mv_hsweep_o(pc),a0
.k:	bsr.b	.t
	move.l	a0,HG_REC(a3)
	bra.b	.x
.t:	tst.b	(turbo).l			; (turbo: the record in ticks, HG_TREC after it)
	beq.b	.o
	lea	HG_TREC(a0),a0
.o:	rts
.x:	movem.l	(a7)+,d0/a1/a3
.r:	rts

; her records (engine.i: steps, recovery, flags; per step frame, ticks, flags), the original timing's (1, 2:
; as the engine's moves) and turbo's (2, 3): her kick, the knee guard its wind-up; the hammer blow, the fists
; raised 2 passes (its tell), smashed, held; the foot sweep, crouched first (\5: its tell, 4 ticks: user 2026-11-11),
; a pass's recovery, on frame 5 (24's picture: a low blow, for the blocks and the AI); the air stomp, its picture held
; until the landing ends it (\4: longer than any jump; user 2026-11-11: her jump low, a stomp the whole way down)
hg_moves	macro
mv_hkick\3:	dc.b	3,\2,1<<EN_CLEARJ,0,	18,\1,0,0,	$a,\1,0,0,	EN_KEEP,\2,0,0
mv_hammer\3:	dc.b	3,\2,1<<EN_CLEARJ,0,	26,\2,0,0,	27,\1,0,0,	EN_KEEP,\2,0,0
mv_hsweep\3:	dc.b	3,\1,1<<EN_MASK,0,	12,\5,0,0,	5,\1,0,0,	EN_KEEP,\2,0,0
mv_astomp\3:	dc.b	1,0,0,0,	3,\4,0,0
	endm
	hg_moves	1,2,_o,16,2
HG_TREC	equ	*-mv_hkick_o
	hg_moves	2,3,_t,26,4
	even

; a6 = Helga: a3 = her state (fs_state's, per side)
hg_fs:
	lea	(fs_state).l,a3
	cmpa.l	#D_002226,a6
	beq.b	.r
	lea	FS_SLEN(a3),a3
.r:	rts

; a6 = Helga: a2 = her lasso's state (hg_state's, per side)
hg_st:
	lea	(hg_state).l,a2
	cmpa.l	#D_002226,a6
	beq.b	.r
	lea	HG_SLEN(a2),a2
.r:	rts

; damage.i push_set, a6 the attacker, a5 the other, d0 the push: her air stomp landing (frame 3 in the air, not
; blocked) grinds in HG_STOMP points more, the curb stomp's (user 2026-11-11: any, a strong one seldom made in
; her short jump), never his last ones
hg_push:
	cmpi.w	#3,$4(a6)
	bne.b	.r
	cmpi.w	#EN_FLOOR,$2(a6)
	beq.b	.r
	tst.b	(bk_now).l
	bne.b	.r
	cmpi.w	#HG_STOMP,$46(a5)
	bls.b	.r
	subq.w	#HG_STOMP,$46(a5)
.r:	rts

HG_LINK		equ	21			; the chain's picture (one ring, 4 x 3 in 16)
HG_LINKS	equ	8			; (the old strip's period)
HG_RING		equ	4			; a ring every 4 px along the chain (user)
HG_FIST_X	equ	72			; her fist in the cast (her punch: from her back edge, from her feet; its arm
						; 1 px longer: user 2026-11-11)
HG_FIST_Y	equ	-69
HG_PULL_X	equ	60			; her fists in the pull (frame 20)
HG_PULL_Y	equ	-63
HG_TIP_Y	equ	-28			; the tip's height (mid to low): its box 6 to 50 px up
HG_RANGE	equ	150			; px of chain at most
HG_STEP		equ	32			; px a tick out (user: fast; a power of 2: hg_ai_lands)
HG_STEP_SH	equ	5			; (log2 HG_STEP)
HG_BACK		equ	24			; px a tick coming back
HG_PULL		equ	2			; the victim's walk steps a tick, pulled in
HG_PULL_MAX	equ	16			; ticks of pulling at most
HG_MISS		equ	8			; her recovery, missed or blocked (ticks)
HG_COOL_T	equ	50			; ticks between two lassos (3 s)
HG_DAZE_T	equ	18			; ticks the victim stands dazed in front of her, hittable (user: time for a
						; strong blow, or a step and a medium one: ~1 s)
HG_DAZE_SH	equ	9			; Shepski's (he cannot block it: 18 gave her 89% of their fights in the
						; model, 8 56%, 9 74%; user 2026-10-31: 9, half everyone's)

; spec.i fs_update (engine.i engine_fighter: a6 the fighter, a5 the other), GAMEPLAY ENHANCED: anyone's
; daze first (spec.i fs_daze), then her lasso's motion, its cooldown; a lasso on: ne, her update done
; (hg_lasso); else eq. Dazed or down (fs_daze ne: her update not run, hg_lasso's own end test not reached):
; her lasso cut there and then, its cooldown kept (user 2026-11-26: the chain stayed out after she was
; stunned; it went on once she was free, a pull's victim caught again from wherever he stood). A plain hit:
; hg_lasso.
hg_update:
	jsr	(fs_daze).l
	bne.b	.dz
	tst.w	(opt_gameplay).l
	bne.b	.go
	rts
.dz:	movem.l	d0-d3/a0-a3,-(a7)
	bsr.b	hg_st
	clr.l	HG_PHASE(a2)			; (HG_PHASE, HG_T: no chain drawn, hg_draw)
	clr.l	HG_STAGE(a2)			; (HG_STAGE, HG_TIME: an armed motion runs out, as Merkeva's
						; mk_cancel: user's rule, not kept through a stun)
	moveq	#1,d0				; (ne: her update done)
	bra.b	.r
.go:	movem.l	d0-d3/a0-a3,-(a7)
	jsr	(en_char).l
	cmp.w	#CHAR_HELGA_,d0
	bne.b	.eq
	bsr.w	hg_fs				; no move on the floor: the next one's record afresh
	tst.w	$20(a6)
	bne.b	.mv
	clr.l	HG_REC(a3)
.mv:	bsr.b	hg_st
	tst.w	HG_COOL(a2)
	beq.b	.c
	subq.w	#1,HG_COOL(a2)
.c:	bsr.b	hg_motion
	tst.w	HG_PHASE(a2)
	bne.b	.on
	bsr.w	hg_start			; back + fire, armed: it starts
	beq.b	.eq
.on:	bsr.w	hg_lasso
	bra.b	.r
.eq:	moveq	#0,d0
.r:	movem.l	(a7)+,d0-d3/a0-a3		; (movem keeps the flags)
	rts

; a6's input, a2 its state: forward, then back within HG_TIME, arms the lasso (stage 2, hg_start: back +
; fire), kept while back and fire are held (fire is taken on its release); the window tm_rise + tm_2 updates.
; Forward held past it: a walk, not a tap, forgotten when it ends (stage 3). User 2026-11-13: forward held
; kept stage 1 and back held the armed one: a walk in, any back-off, then back + fire was a lasso.
hg_motion:
	move.w	$6(a6),d0
	jsr	(en_rel).l			; d1: 1 forward, 2 back
	move.w	(tm_rise).l,d0
	add.w	(tm_2).l,d0
	move.w	HG_STAGE(a2),d2
	beq.b	.s0
	cmp.w	#1,d2
	beq.b	.s1
	cmp.w	#3,d2
	beq.b	.s3
	cmp.w	#2,d1				; armed: while back and fire are held (the
	bne.b	.age				; computer's: back alone)
	btst	#4,$7(a6)
	bne.b	.keep
	bsr.w	hg_cpu
	bne.b	.keep
	bra.b	.age
.s3:	cmp.w	#1,d1				; (3: till forward ends)
	beq.b	.r
	clr.w	HG_STAGE(a2)
	rts
.s0:	cmp.w	#1,d1
	bne.b	.r
	bra.b	.next
.s1:	cmp.w	#2,d1
	beq.b	.next
	cmp.w	#1,d1
	bne.b	.age
	bsr.w	hg_cpu				; (the computer's: kept, as ever)
	bne.b	.keep
	subq.w	#1,HG_TIME(a2)			; forward held: its window runs, then a walk
	bhi.b	.r
	move.w	#3,HG_STAGE(a2)
	rts
.age:	subq.w	#1,HG_TIME(a2)
	bhi.b	.r
	clr.w	HG_STAGE(a2)
	rts
.next:	addq.w	#1,HG_STAGE(a2)
.keep:	move.w	d0,HG_TIME(a2)
.r:	rts

; ne if a6 is the computer's: a demo fight's either side, slot 2 but in versus (user 2026-11-13: its motions read
; as ever, its taps its plan's, timed; the stricter reading for the players: a walk is not a tap)
hg_cpu:
	tst.b	(demo_on).l
	bne.b	.r
	cmpa.l	#D_002226,a6
	beq.b	.r
	cmpi.w	#GM_VERSUS,(game_mode).l
.r:	rts

; a6's lasso (a2 its state): ne if it starts now: the motion armed, no cooldown, free on the floor, fire with
; back (not down: her crouching blows) this update. Her spin kick's move id carries its damage (damage.i
; dmg_move: the chip); she has no spin kick (user: content/moves.txt [no spin]).
hg_start:
	cmpi.w	#2,HG_STAGE(a2)
	bne.b	.no
	tst.w	HG_COOL(a2)
	bne.b	.no
	cmpi.w	#EN_FLOOR,$2(a6)
	bne.b	.no
	move.w	$20(a6),d0
	or.w	$1e(a6),d0
	or.w	$1a(a6),d0
	or.w	$3e(a6),d0
	bne.b	.no
	btst	#4,$7(a6)
	beq.b	.no
	jsr	(pad_is2).l			; (2 buttons: fire 1's; fire 2 + back her kick: fight_res.i
	bne.b	.no				; pad_tab, user 2026-11-15)
	btst	#2,$7(a6)
	bne.b	.no
	move.w	$6(a6),d0
	jsr	(en_rel).l
	cmp.w	#2,d1
	bne.b	.no
	clr.w	HG_STAGE(a2)
	move.w	#1,HG_PHASE(a2)
	clr.w	HG_T(a2)
	clr.w	HG_LEN(a2)
	move.w	#HG_COOL_T,HG_COOL(a2)
	move.w	#EM_SPINKICK,$20(a6)
	clr.l	$22(a6)
	clr.w	$6(a6)
	moveq	#1,d0
	rts
.no:	moveq	#0,d0
	rts

; a6 lassoing (a2 its state, a5 the other): ne, her update done.
hg_lasso:
	move.w	$3e(a6),d0			; she is hit, or the other falls or lies: it ends
	or.w	$3c(a5),d0
	or.w	$40(a5),d0
	beq.b	.on
	moveq	#1,d0
	bsr.w	hg_end
	moveq	#0,d0
	rts
.on:	addq.w	#1,HG_T(a2)
	move.w	HG_PHASE(a2),d0
	cmp.w	#2,d0
	beq.w	.pull
	bhi.w	.back
	move.w	#$e,$4(a6)			; the cast: the chain out
	add.w	#HG_STEP,HG_LEN(a2)
	cmpi.w	#HG_RANGE,HG_LEN(a2)
	bls.b	.tip
	move.w	#HG_RANGE,HG_LEN(a2)
.tip:	bsr.w	hg_tip				; its tip on the other's body?
	beq.b	.far
	bsr.w	hg_blocks
	bne.b	.ret
	bsr.w	hg_hit
	move.w	#2,HG_PHASE(a2)
	clr.w	HG_T(a2)
	bra.w	.ne
.far:	cmpi.w	#HG_RANGE,HG_LEN(a2)
	bcs.w	.ne
.ret:	move.w	#3,HG_PHASE(a2)			; missed or blocked: back
	bra.w	.ne
.pull:	move.w	#20,$4(a6)
	bsr.w	hg_hold				; the victim reeling, not pushed
	movem.l	d0-d7/a0-a6,-(a7)
	jsr	(bx_touching).l			; (a6 on a5)
	movem.l	(a7)+,d0-d7/a0-a6		; (movem keeps the flags)
	bne.b	.got
	cmpi.w	#HG_PULL_MAX,HG_T(a2)
	bcc.b	.got
	moveq	#HG_PULL-1,d3
.drag:	movem.l	d0-d7/a0-a6,-(a7)		; the victim a walk step towards her
	move.w	$4c(a5),d0
	exg	a5,a6
	cmp.w	$4c(a5),d0
	bhi.b	.lt
	jsr	(en_right).l
	bra.b	.dn
.lt:	jsr	(en_left).l
.dn:	movem.l	(a7)+,d0-d7/a0-a6
	dbf	d3,.drag
	bsr.w	hg_span				; the chain to him
	bra.w	.ne
.got:	clr.w	$3e(a5)				; in front of her, dazed a while: his input ignored,
	movem.l	a0-a1,-(a7)			; his hit picture, but no stun: a stunned one cannot be
	lea	(push_left).l,a0		; hit (engine.i bx_reaches), and her blow is the point
	cmpa.l	#D_002226,a5			; (user: Mortal Kombat's Scorpion)
	beq.b	.gv
	addq.l	#2,a0
.gv:	clr.w	(a0)
	clr.w	8(a0)
	lea	(hg_daze).l,a0
	lea	(slot_char).l,a1
	cmpa.l	#D_002226,a5
	beq.b	.gd
	addq.l	#2,a0
	addq.l	#2,a1
.gd:	move.w	#HG_DAZE_T,(a0)
	cmpi.w	#CHAR_SHEPSKI_,(a1)
	bne.b	.gs
	move.w	#HG_DAZE_SH,(a0)
.gs:	movem.l	(a7)+,a0-a1
	moveq	#1,d0
	bsr.b	hg_end
	bra.w	.ne
.back:	move.w	#$f,$4(a6)			; the chain coming back
	sub.w	#HG_BACK,HG_LEN(a2)
	bhi.w	.ne
	moveq	#HG_MISS,d0
	bsr.b	hg_end
.ne:	moveq	#1,d0
	rts

; the lasso over (a2 its state): no move, d0 updates of recovery
hg_end:
	clr.w	HG_PHASE(a2)
	clr.w	HG_LEN(a2)
	clr.l	$20(a6)
	clr.w	$24(a6)
	move.w	d0,$1e(a6)
	rts

; the victim (a5) held by the chain: reeling, not stepping back (its push on, none left: engine.i
; en_back_hit; it ends with the stun); she not recoiling
hg_hold:
	move.l	a0,-(a7)
	lea	(push_left).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.v
	addq.l	#2,a0
.v:	clr.w	(a0)
	move.w	#1,4(a0)
	move.w	#1,8(a0)
	lea	(push_recoil).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.a
	addq.l	#2,a0
.a:	clr.w	(a0)
	cmpi.w	#2,$3e(a5)
	bcc.b	.r
	move.w	#2,$3e(a5)
.r:	movea.l	(a7)+,a0
	rts

; a6's x on the screen (px): d0
hg_x:
	move.w	(a6),d0
	lsl.w	#3,d0
	tst.b	(turbo).l
	beq.b	.r
	move.w	$4c(a6),d0
	lsr.w	#4,d0
.r:	rts

; the chain's tip (a2 its state): bx_a its box (12 px, 6 to 50 px up from her feet), ne if on a5's body (in
; the air too, if he is that low: hg_hit brings him down)
hg_tip:
	movem.l	d0-d7/a0-a6,-(a7)
	bsr.b	hg_x
	tst.w	$8(a6)
	bne.b	.lf
	add.w	#HG_FIST_X,d0
	add.w	HG_LEN(a2),d0
	move.w	d0,d1
	sub.w	#12,d0
	bra.b	.y
.lf:	add.w	#16-HG_FIST_X,d0
	sub.w	HG_LEN(a2),d0
	move.w	d0,d1
	add.w	#12,d1
.y:	move.w	$2(a6),d2
	move.w	d2,d3
	sub.w	#50,d2
	subq.w	#6,d3
	lea	(bx_a).l,a3
	movem.w	d0-d3,(a3)
	movea.l	a5,a2
	jsr	(bx_on_body).l
	movem.l	(a7)+,d0-d7/a0-a6		; (movem keeps the flags)
	rts

; the chain to the victim being pulled (a2 its state): its length from her fists to his body's near side
hg_span:
	movem.l	d0-d1,-(a7)
	move.w	$4c(a5),d0
	sub.w	$4c(a6),d0
	bpl.b	.p
	neg.w	d0
.p:	lsr.w	#4,d0				; px between their x
	sub.w	#HG_PULL_X+16,d0
	bpl.b	.s
	moveq	#0,d0
.s:	move.w	d0,HG_LEN(a2)
	movem.l	(a7)+,d0-d1
	rts

; ne if a5 blocks the chain: on the floor, free, back held (away from her), not up; not Shepski (he does
; not block); not Tiertex's AI
hg_blocks:
	movem.l	d0-d1/a0,-(a7)
	cmpa.l	#D_002226,a5
	beq.b	.p
	jsr	(dmg_tiertex).l
	bne.b	.no
.p:	lea	(slot_char).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.c
	addq.l	#2,a0
.c:	cmpi.w	#CHAR_SHEPSKI_,(a0)
	beq.b	.no
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.b	.no
	move.w	$20(a5),d0
	or.w	$1e(a5),d0
	or.w	$1a(a5),d0
	bne.b	.no
	move.w	$6(a5),d0
	btst	#3,d0
	bne.b	.no
	moveq	#2,d1				; back: away from her
	move.w	$4c(a5),d0
	cmp.w	$4c(a6),d0
	bcs.b	.b
	moveq	#1,d1
.b:	and.w	$6(a5),d1
	bra.b	.r
.no:	moveq	#0,d1
.r:	movem.l	(a7)+,d0-d1/a0		; (movem keeps the flags)
	rts

; the chain lands on a5: the hit's spark and sound, a quarter of her spin kick's damage (the chip's)
hg_hit:
	movem.l	d0-d7/a0-a6,-(a7)
	clr.w	$4a(a6)
	clr.w	($464).l
	cmpa.l	#D_002226,a6
	beq.b	.k
	move.w	#2,($464).l
.k:	movem.l	a4-a6,-(a7)
	jsr	(L_003706).l			; (a0: the spark)
	movem.l	(a7),a4-a6
	move.b	#2,(bk_chip).l
	moveq	#1,d0
	jsr	(damage).l
	sf	(bk_chip).l
	movem.l	(a7)+,a4-a6
	bsr.w	hg_hold
	clr.l	$20(a5)				; his move, if any, ends (a hit only pauses it: he
	clr.w	$24(a5)				; would finish it at her when free); his hit picture
	clr.w	$1e(a5)				; at once
	move.w	#$10,$4(a5)
	cmpi.w	#EN_FLOOR,$2(a5)		; caught in the air (low): brought down, his jump
	beq.b	.fl				; and its attack over (user; a stun would hold him
	move.w	#EN_FLOOR,$2(a5)		; up there: engine.i, the hit's update)
	clr.w	$1a(a5)
	clr.w	$1c(a5)
	clr.w	$26(a5)
	clr.w	$28(a5)
	clr.w	$2a(a5)
	clr.w	$34(a5)
	clr.w	$4e(a5)
.fl:
	clr.w	($448).l
	cmpa.l	#D_002226,a6
	beq.b	.r
	move.w	#1,($448).l
.r:	movem.l	(a7)+,d0-d7/a0-a6
	rts

; pack.i draw_frame_new, a6 a fighter just drawn: Helga's chain, if out (a ring every HG_RING px from her fist
; to its tip, the tip at HG_TIP_Y)
hg_draw:
	movem.l	d0-d7/a0-a6,-(a7)
	cmpa.l	#D_002226,a6
	beq.b	.k
	cmpa.l	#D_002276,a6
	bne.w	.r
.k:	jsr	(en_char).l
	cmp.w	#CHAR_HELGA_,d0
	bne.w	.r
	lea	(hg_state).l,a2
	lea	(KWON_DIR).l,a3
	move.l	(slot_mofs).l,d6
	cmpa.l	#D_002226,a6
	beq.b	.s
	lea	HG_SLEN(a2),a2
	lea	(ENEMY_DIR).l,a3
	move.l	(slot_mofs+4).l,d6
.s:	tst.w	HG_PHASE(a2)
	beq.w	.r
	move.w	HG_LEN(a2),d7			; d7: the length
	beq.w	.r
	tst.w	(SLOT_TABLE+HG_LINK*8+4)(a3)	; (no link picture: nothing)
	beq.w	.r
	moveq	#HG_FIST_X,d4			; d4, d5: her fist
	moveq	#HG_FIST_Y,d5
	cmpi.w	#2,HG_PHASE(a2)
	bne.b	.f
	moveq	#HG_PULL_X,d4
	moveq	#HG_PULL_Y,d5
.f:	bsr.w	hg_x
	move.w	d0,d3				; d3: her x
	lea	hg_div(pc),a0			; (her own variables by the pc, the game's by their
	move.w	#HG_RANGE,(a0)			; address: her code the same bytes in either slot)
						; cast or coming back (user): level from her fist,
	cmpi.w	#2,HG_PHASE(a2)			; down to the tip's height only at its full length
	bne.b	.dv				; (a gentle slope); pulling: fist to tip
	move.w	d7,(a0)
.dv:	move.w	#HG_TIP_Y,d0			; rings every HG_RING px along the chain (user: the
	sub.w	d5,d0				; strips came apart cast steep): its length ~ the
	muls.w	d7,d0				; (the drop at this length)
	divs.w	hg_div(pc),d0
	move.w	d7,d1				; longer side + half the shorter (within 12%);
	cmp.w	d0,d1				; hg_n copies after the first, fist to tip
	bcc.b	.lg
	exg	d0,d1
.lg:	lsr.w	#1,d0
	add.w	d0,d1
	andi.l	#$ffff,d1			; (divu divides the whole long: its high word clear)
	divu.w	#HG_RING,d1
	bne.b	.n
	moveq	#1,d1
.n:	lea	hg_n(pc),a0
	move.w	d1,(a0)+
	clr.w	(a0)				; (hg_k)
	moveq	#0,d2				; d2: px along the chain (in x)
.link:	move.w	d5,d1				; the link's height: fist to tip
	move.w	#HG_TIP_Y,d0
	sub.w	d5,d0
	muls.w	d2,d0
	divs.w	hg_div(pc),d0
	add.w	d0,d1
	move.w	d4,d0				; the link's x
	add.w	d2,d0
	tst.w	$8(a6)
	beq.b	.rt
	neg.w	d0
.rt:	add.w	d3,d0
	sub.w	(view_x).l,d0			; (a wide stage's camera, the shake: wide.i)
	move.w	d0,(bob_x).l
	add.w	$2(a6),d1
	subq.w	#1,d1
	sub.w	(view_y).l,d1
	move.w	d1,(bob_y).l
	movem.l	d2-d7/a2-a3/a6,-(a7)
	jsr	(stage_dy).l
	sub.w	d0,(bob_y).l
	lea	(SLOT_TABLE+HG_LINK*8)(a3),a5
	movea.l	HG_LINK*4(a3),a1
	tst.w	$8(a6)
	beq.b	.src
	adda.l	d6,a1
.src:	move.w	$2(a5),d0			; the source layout for bob_blit_packed
	add.w	d0,d0
	move.w	d0,(src_stride).l
	mulu.w	$4(a5),d0
	move.l	d0,(src_plane).l
	lsl.l	#2,d0
	move.l	d0,(src_mask).l
	jsr	(bob_blit_packed).l
	movem.l	(a7)+,d2-d7/a2-a3/a6
	lea	hg_k(pc),a0			; the next ring: L x k / n
	addq.w	#1,(a0)
	move.w	(a0),d2
	cmp.w	hg_n(pc),d2
	bhi.b	.r
	mulu.w	d7,d2
	divu.w	hg_n(pc),d2
	bra.w	.link
.r:	movem.l	(a7)+,d0-d7/a0-a6
	rts
hg_n:		dc.w	0			; the chain's rings: after the first; the one drawn
hg_k:		dc.w	0
hg_div:		dc.w	HG_RANGE		; the slope's run: HG_RANGE cast, the length pulling

; ---- the new AI (ai.i, the remaster): her lasso ---------------------------------------------------------
; ai.i ai_lands, d0 = attack, d1 = stance, d2 = distance: ne if it is her lasso, (ai_flag) set if it lands,
; d3 = ticks to the hit; eq for any other (the model: Know.lands). The chain's tip (12 px, 6-50 px up) at
; HG_FIST_X + L meets a body box (bx0, bx1) when L + HG_FIST_X - 27 + bx0 <= dist <= L + HG_FIST_X - 17 + bx1
; (71: 44, 54): the first L (16 px a tick, at most HG_RANGE) that does, 2 ticks of the motion before.
hg_ai_lands:
	cmp.w	#EM_PUNCH,d0			; a strong punch: her hammer blow (hg_ai_ham)
	bne.b	.nh
	cmp.w	#2,d5				; (ai.i ai_decide: its strength)
	beq.w	hg_ai_ham
.nh:	cmp.w	#A_LASSO,d0
	beq.b	.me
	ori.b	#4,ccr				; (eq)
	rts
.me:	movem.l	d0-d2/d4-d7/a0,-(a7)
	sf	(ai_flag).l
	move.w	d2,d7				; d7: the distance
	move.w	d1,d4				; (the stance)
	moveq	#$f,d1
	tst.w	d4
	beq.b	.f
	moveq	#$c,d1
.f:	move.w	(ai_ochar).l,d0
	jsr	(ai_box).l			; a0: his body boxes
	move.w	#$7fff,d6			; d6: the least L that lands
	moveq	#2-1,d5
.b:	tst.b	1(a0)
	beq.b	.n
	cmpi.b	#-6,2(a0)			; by0 < -6 and by1 > -50: in the chain's height
	bge.b	.n
	cmpi.b	#-50,3(a0)
	ble.b	.n
	move.b	1(a0),d0			; L >= dist - 54 - bx1, a multiple of 16 (or HG_RANGE)
	ext.w	d0
	move.w	d7,d1
	sub.w	#HG_FIST_X-17,d1
	sub.w	d0,d1
	cmp.w	#HG_STEP,d1
	bge.b	.up
	moveq	#HG_STEP,d1
.up:	add.w	#HG_STEP-1,d1
	and.w	#-HG_STEP,d1
	cmp.w	#HG_RANGE,d1
	bls.b	.in
	cmp.w	#HG_RANGE+HG_STEP-1,d1		; (the last: HG_RANGE itself)
	bhi.b	.n
	move.w	#HG_RANGE,d1
.in:	move.b	(a0),d0				; and dist >= L + HG_FIST_X - 27 + bx0 (not past him)
	ext.w	d0
	add.w	d1,d0
	add.w	#HG_FIST_X-27,d0
	cmp.w	d0,d7
	blt.b	.n
	cmp.w	d6,d1
	bge.b	.n
	move.w	d1,d6
.n:	addq.l	#4,a0
	dbf	d5,.b
	cmp.w	#$7fff,d6
	beq.b	.r
	moveq	#(HG_RANGE+HG_STEP-1)/HG_STEP-1,d3	; ticks: L / HG_STEP + 2 (HG_RANGE: the
	cmp.w	#HG_RANGE,d6			; last place)
	beq.b	.t
	move.w	d6,d3
	lsr.w	#HG_STEP_SH,d3
	subq.w	#1,d3
.t:	addq.w	#3,d3
	st	(ai_flag).l
.r:	movem.l	(a7)+,d0-d2/d4-d7/a0
	andi.b	#$fb,ccr			; (ne)
	rts

; ai.i ai_lands (d0 = attack, d1 = stance, d2 = distance, d5 = strength), a strong punch: her hammer blow by its
; smash's reach (frame 27) and its wind-up (26, HG_HAM_T ticks before it; user 2026-11-11: the AI never threw
; it, a strong press scored as her punch's): ne, decided (ai_flag set if it lands, d3 ticks); as brutus.i
; br_ai_lands
HG_HAM_T	equ	3
hg_ai_ham:
	movem.l	d0-d2/d4-d6,-(a7)
	moveq	#$f,d4				; his stance, or his crouch (as ai.i ai_iv2)
	tst.w	d1
	beq.b	.st
	tst.b	(ai_dcrouch).l
	beq.b	.st
	moveq	#$c,d4
.st:	move.w	d2,-(a7)			; (the distance)
	moveq	#CHAR_HELGA_,d0
	moveq	#27,d1
	move.w	(ai_ochar).l,d2
	moveq	#0,d3
	jsr	(ai_interval).l			; d5 = lo (AI_NONE: none), d6 = hi
	move.w	(a7)+,d2
	cmp.w	#AI_NONE,d5
	beq.b	.ne
	cmp.w	d6,d2
	bgt.b	.ne
	moveq	#HG_HAM_T,d3			; it lands (nearer: they push apart first)
	cmp.w	d5,d2
	bge.b	.h
	moveq	#HG_HAM_T+2,d3
.h:	st	(ai_flag).l
.ne:	movem.l	(a7)+,d0-d2/d4-d6
	andi.b	#$fb,ccr			; (ne)
	rts
