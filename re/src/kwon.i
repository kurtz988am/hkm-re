; kwon.i - Kwon's own (user 2026-11-09/10: the hero; Tiertex's pictures and moves kept, new ones added,
; GAMEPLAY ENHANCED only; AV builds). His slot (spec.i: the common layout, fs_*: assembled by build.py for
; SPEC_A and SPEC_B). His new pictures: content/frames.txt [KWON].
; Back + fire the back kick, dwit chagi (frame 17: the standing spin kick's timing, no turn, a high kick's
; damage); fire pressed strong the reverse punch, baro jireugi (28; light and medium the jab); forward +
; fire in close the elbow
; strike, dollyeo palkup chigi (29: where it lands, its boxes on the other; else the high kick); forward +
; fire in the air the jumping back kick, twio dwit chagi (24); fire alone in the air Tiertex's flying kick
; (frame 2, his kiai: the straight jump's; user 2026-11-10: the shorter reach on the straight one). Back held, then forward + fire (charged, as Brutus's charge: charge_frames) the
; 360 kick, twio dollyo chagi (the flying spin's damage, 4, its push half as much again: kw_push): a forward
; jump (the engine's) with its attack armed at once (kw_special), the
; 360's record (the tuck, 25 turned at the top, 26 coming down). Forward, then down + fire (KW_AXE_WIN) the axe kick,
; naeryeo chagi (20 raised, 21 the chop: a second blow, kw_update). Back pressed just before a blow it
; blocks (KW_TIMED), then fire (KW_WIN): the kihap counter, a push kick, ap chagi (27, strong, his kiai; user
; 2026-11-26: a standing block of a blow, not of a thrown one; round 3: a press within 0.3 s of the blow's
; contact at either pace, in the block's stun too, arms it, given as soon as he can act, kw_update KW_ARM; none
; for KW_CD after one; a charged forward + fire still the 360; the AI's Kwon too, kw_aiplan, by its accuracy; out
; of the kick's reach, a lunge in first: his walk's picture gliding till it reaches, for 0.3 s at most,
; kw_glide; the kick shown and not landed, out of reach: gliding in, kw_lglide; a block that opens no window
; shuts one still open; round 4, the guard cancel: a press in the window cuts the block's stun, the kick at once,
; but not a press of another move's, up or down held or forward charged: as anyone's press in a stun, kw_update).

	include	"kwon_h.i"
	include	"brutus_h.i"			; (CHARGE_FRAMES, CHARGE_KEEP: the 360's charge)

	dc.w	CHAR_KWON_			; his slot (spec.i: the common layout, FSX_*)
	bra.w	kw_update
	bra.w	kw_move
	bra.w	kw_push
	dc.w	$b040,$4e75			; (hit)
	dc.w	$b040,$4e75			; (draw)
	bra.w	kw_recoil
	dc.w	$b040,$4e75			; (post)
	bra.w	kw_ai_lands
	bra.w	kw_special
	dc.w	$b040,$4e75			; (fly)
	bra.w	kw_aiplan

; a6 = Kwon: a3 = his state
kw_state:
	lea	(fs_state).l,a3
	cmpa.l	#D_002226,a6
	beq.b	.r
	lea	FS_SLEN(a3),a3
.r:	rts

; engine.i engine_fighter, every update of a6: anyone's daze first (spec.i fs_daze: ne, the update done; his
; control taken, the user's rule: the counter's window shut, its arming gone, a press from it no new one
; after, KW_HLD); no move on the floor: the next one's record chosen afresh (KW_REC). The axe kick's chop
; shown: its blow may land again (the first's cooldown over: engine.i bx_land, tm_cool). The charge's count
; (the 360), the axe kick's window (forward let go), the counter's (a standing block's back pressed just in
; time: KW_TIMED; KW_WIN from the blow's contact, the first update the block shows, run down through its
; stun: user 2026-11-26, round 3; a block anew as its stun ends, his stun grown, KW_STN: a blow's lets it run,
; a thrown one's or a crouching one shuts it; shut by a hit, a fall or a new block that does not open it; none
; for KW_CD after a counter): a new press in it (fire down,
; waiting or decided now, not the update before: KW_HLD; at the contact, the update before's too, KW_PRV:
; the blow lands after both updates, a press read in its own update), blocking or free on the floor, arms the counter (KW_ARM 1; the
; computer's, kw_aicut), given as soon as he can act (fire_state 0, fire not masked: his fire now, strong;
; KW_ARM 2, taken by kw_special, else gone the next update; his press spent, kw_spend; KW_CANCEL, the guard
; cancel, user 2026-11-26, round 4: armed in the block, its stun cut, the kick at once, the stick let go and the
; charge spent, no window for KW_CD; not a press of another move, up or down held or forward charged (the 360):
; as anyone's press in a stun, not done after it; the arming gone with the window); KW_OPN, a window opened by this block, till he can act (the computer's: kw_aicut, kw_aiplan);
; the counter's lunge gliding (kw_lglide). Eq: the engine goes on.
kw_update:
	jsr	(fs_daze).l
	beq.b	.free
	movem.l	d0/a3,-(a7)			; (dazed, knocked down)
	bsr.b	kw_state
	clr.w	KW_CTR(a3)
	sf	KW_OPN(a3)
	sf	KW_ARM(a3)
	clr.w	KW_PRV(a3)			; (KW_PRV, KW_STN)
	bsr.w	kw_held
	sne	KW_HLD(a3)
	movem.l	(a7)+,d0/a3
	andi.b	#$fb,ccr			; (ne)
	rts
.free:	movem.l	d0-d2/a0-a1/a3,-(a7)
	bsr.b	kw_state
	cmpi.b	#2,KW_ARM(a3)			; (given, not taken: gone)
	bne.b	.ng
	sf	KW_ARM(a3)
.ng:	tst.w	$20(a6)
	bne.b	.j
	clr.l	KW_REC(a3)
	sf	KW_AXE2(a3)
.j:
	ifne	KW_LUNGE
	bsr.w	kw_lglide			; (the counter's lunge: its glide)
	endc
	cmpi.b	#1,KW_AXE2(a3)			; the axe kick's chop on: its blow anew, once
	bne.b	.na
	cmpi.w	#$15,$4(a6)
	bne.b	.na
	addq.b	#1,KW_AXE2(a3)
	lea	(bx_kwon).l,a1
	cmpa.l	#D_002226,a6
	beq.b	.bx
	lea	(bx_enemy).l,a1
.bx:	clr.w	(a1)
.na:	cmpi.w	#EN_FLOOR,$2(a6)		; on the floor, no jump under way: not the 360's
	bne.b	.ch
	tst.w	$1a(a6)
	bne.b	.ch
	tst.w	$2a(a6)
	bne.b	.ch
	sf	KW_360(a3)
.ch:	moveq	#2,d1				; back: left when he is left of the other
	tst.w	($45e).l
	beq.b	.b
	moveq	#1,d1
.b:	moveq	#3,d0				; forward held: the axe kick's window (its rest after; on
	sub.w	d1,d0				; hold with fire held: its strength's)
	and.w	$6(a6),d0
	beq.b	.nf
	move.w	#KW_AXE_WIN,KW_AXE(a3)
	bra.b	.cc
.nf:	bsr.w	kw_held
	bne.b	.cc
	move.w	(tm_frames).l,d0
	sub.w	d0,KW_AXE(a3)
	bcc.b	.cc
	clr.w	KW_AXE(a3)
.cc:	lea	(charge_frames).l,a0		; the charge's count (as Brutus's, brutus.i br_update)
	cmpa.l	#D_002226,a6
	beq.b	.s
	addq.l	#2,a0
.s:	move.w	$6(a6),d0
	and.w	d1,d0
	beq.b	.let
	move.w	(tm_frames).l,d0
	add.w	d0,(a0)
	cmpi.w	#255,(a0)
	bls.b	.k
	move.w	#255,(a0)
.k:	clr.w	4(a0)
	bra.b	.bk
.let:	bsr.w	kw_held				; fire down or waiting: on hold
	bne.b	.bk
	move.w	(tm_frames).l,d0
	add.w	d0,4(a0)
	cmpi.w	#CHARGE_KEEP,4(a0)
	bls.b	.bk
	clr.w	(a0)
.bk:	move.w	(tm_frames).l,d0		; (the cooldown after a counter)
	sub.w	d0,KW_CDN(a3)
	bcc.b	.cd
	clr.w	KW_CDN(a3)
.cd:	bsr.w	kw_held				; a new press: d1 (fire down, waiting or decided now:
	sne	d0				; a tap between two reads; not the update before)
	btst	#4,$7(a6)
	sne	d1
	or.b	d1,d0
	move.b	KW_HLD(a3),d1
	move.b	d0,KW_HLD(a3)
	not.b	d1
	and.b	d0,d1
	move.b	KW_PRV(a3),d2			; (the update before's: d2)
	move.b	d1,KW_PRV(a3)
	lea	(bk_pic).l,a1			; blocking (blocks.i): a new block, back pressed just
	cmpa.l	#D_002226,a6			; before it, opens the counter's window: standing (not
	beq.b	.bp				; the crouching block's picture), a blow's (the other's
	addq.l	#2,a1				; cooldown just begun, engine.i bx_land; user 2026-11-26:
						; not a thrown one's, bk_bottle); none in the cooldown
.bp:	move.b	KW_STN(a3),d0			; (his stun grown: a block anew, a blow's or a thrown
	move.b	$3f(a6),KW_STN(a3)		; one's landing as the last one's stun ended)
	tst.w	(a1)
	beq.b	.nb
	tst.b	KW_BLK(a3)
	beq.b	.nw
	cmp.b	$3f(a6),d0
	bcc.b	.ru				; (its stun: the window runs)
	cmpi.w	#BKC_FRAME,(a1)			; a block anew: a blow's lets the window run (a move's
	beq.b	.sh				; second blow), a thrown one's or a crouching one shuts it
	bsr.w	kw_blow
	beq.b	.ru
	bra.b	.sh
.nw:	st	KW_BLK(a3)			; the contact
	cmpi.w	#BKC_FRAME,(a1)			; (one that does not open it shuts a window still
	beq.b	.sh				; open: user 2026-11-26)
	tst.w	KW_CDN(a3)
	bne.b	.sh
	cmpi.w	#KW_TIMED,(a0)
	bhi.b	.sh
	bsr.w	kw_blow
	bne.b	.sh
	move.w	#KW_WIN,KW_CTR(a3)		; (from the contact, user 2026-11-26: round 3)
	st	KW_OPN(a3)
	sf	KW_ARM(a3)			; (a block anew: a press anew)
	or.b	d2,d1
	bra.b	.pr
.nb:	sf	KW_BLK(a3)			; (hit, falling or lying: shut)
	move.w	$3e(a6),d0
	or.w	$3c(a6),d0
	or.w	$40(a6),d0
	bne.b	.sh
.ru:	move.w	(tm_frames).l,d0
	sub.w	d0,KW_CTR(a3)
	bcc.b	.pr
	clr.w	KW_CTR(a3)
	bra.b	.pr
.sh:	clr.w	KW_CTR(a3)
	sf	KW_OPN(a3)
	sf	KW_ARM(a3)
.pr:
	ifne	KW_CANCEL
	bsr.w	kw_aicut			; (the computer's: its press, d1)
	tst.w	KW_CTR(a3)			; (shut or run out: the arming gone with it)
	bne.b	.wn
	sf	KW_ARM(a3)
.wn:
	endc
	moveq	#0,d0				; a new press in the window: armed, blocking (KW_CANCEL:
	tst.b	d1				; its stun cut) or free on the floor
	beq.b	.fs
	tst.w	KW_CTR(a3)
	beq.b	.fs
	st	d0
	tst.b	KW_BLK(a3)
	beq.b	.fs
	moveq	#0,d0
	ifne	KW_CANCEL
	moveq	#$c,d2				; (not the counter's press, round 4's critic: up or down
	cmpi.w	#CHARGE_FRAMES,(a0)		; held, or forward with the 360's charge: as anyone's in
	bcs.b	.t				; a stun, no cut; forward: right when he is left of the
	moveq	#$d,d2				; other)
	tst.w	($45e).l
	beq.b	.t
	moveq	#$e,d2
.t:	and.w	$6(a6),d2
	bne.b	.fs
	endc
	move.b	#1,KW_ARM(a3)
	ifne	KW_CANCEL
	clr.w	$3e(a6)				; (the stun, the block, its push: over; the stick let go
	clr.w	(a1)				; and the charge spent: the counter's, either button,
	andi.w	#$fff0,$6(a6)			; kw_special; none for KW_CD)
	clr.w	(a0)
	move.w	#KW_CD,KW_CDN(a3)
	lea	(push_left).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.pl
	addq.l	#2,a0
.pl:	clr.w	(a0)
	clr.w	8(a0)
	endc
.fs:	move.l	d4,-(a7)
	jsr	(fire_state).l			; d4
	tst.b	d0
	beq.b	.ag
	tst.w	d4
	bne.b	.ag
	jsr	(in_air).l
	bne.b	.ag
	move.b	#1,KW_ARM(a3)
.ag:	tst.w	d4				; armed, and he can act (fire not masked): his fire
	bne.b	.op				; now, strong (kw_special), his press spent
	cmpi.b	#1,KW_ARM(a3)
	bne.b	.on
	tst.w	$36(a6)
	bne.b	.on
	ori.w	#$10,$6(a6)
	move.w	#2,$a(a6)
	addq.b	#1,KW_ARM(a3)
	bsr.w	kw_spend
.on:	sf	KW_OPN(a3)			; (he can act: the computer's view of it over)
.op:	move.l	(a7)+,d4
.r:	movem.l	(a7)+,d0-d2/a0-a1/a3
	cmp.w	d0,d0				; (eq)
	rts

; kw_update: eq if the other's blow landed this update (its cooldown just begun: engine.i bx_land, tm_cool; not a
; thrown one's, blocks.i bk_bottle)
kw_blow:
	movem.l	d0/a0,-(a7)
	lea	(bx_enemy).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.o
	lea	(bx_kwon).l,a0
.o:	move.w	(tm_cool).l,d0
	cmp.w	(a0),d0
	movem.l	(a7)+,d0/a0			; (movem keeps the flags)
	rts

	ifne	KW_CANCEL
; kw_update (a3 his state, d1 his new press): the computer's Kwon (KW_ACC, kw_aiplan: user 2026-11-26, as a
; player would, by his skill), a window open, not yet decided (KW_OPN: in the block's stun): once his push kick
; lands from here (frame 27's box on the other, its lunge's KW_GLIDE_PX more: kw_prec's), by his accuracy (in
; 256, once a window): his press (d1 set: the guard cancel); else the window let go
kw_aicut:
	tst.b	KW_OPN(a3)
	beq.b	.r
	tst.w	KW_ACC(a3)
	beq.b	.r
	tst.w	KW_CTR(a3)
	beq.b	.r
	move.l	d0,-(a7)
	move.b	d1,d2
	moveq	#$1b,d0
	moveq	#KW_GLIDE_PX,d1
	bsr.w	kw_creach
	beq.b	.x
	sf	KW_OPN(a3)
	jsr	(L_0015d4).l
	andi.w	#$ff,d0
	cmp.w	KW_ACC(a3),d0
	scs	d2
	bcs.b	.x
	clr.w	KW_CTR(a3)
.x:	move.b	d2,d1
	move.l	(a7)+,d0
.r:	rts
	endc

	ifne	KW_LUNGE
; kw_update (a3 his state): the counter's (KW_REC its record), not reeling, falling or lying: the lunge in its
; first step, its glide (kw_glide); reached, the kick at once (its second step from this update: en_run shows
; it). The kick shown (27, the push kick's or the lunge's), its blow not landed (engine.i bx_landed), out of
; reach: gliding in (round 4's critic: slot 1's reach judged before the other's update, his picture changing,
; Brutus's horns drawn back)
kw_lglide:
	move.w	$3e(a6),d0
	or.w	$3c(a6),d0
	or.w	$40(a6),d0
	bne.b	.r
	move.l	KW_REC(a3),d0
	lea	mv_push_o(pc),a0
	bsr.w	kw_turbo
	cmp.l	a0,d0
	beq.b	.k
	lea	mv_lunge_o(pc),a0
	bsr.w	kw_turbo
	cmp.l	a0,d0
	bne.b	.r
	tst.w	$22(a6)
	bne.b	.k
	bsr.b	kw_glide
	beq.b	.r
	move.w	#1,$22(a6)
	clr.w	$24(a6)
.r:	rts
.k:	cmpi.w	#$1b,$4(a6)
	bne.b	.r
	lea	(bx_landed).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.l
	addq.l	#1,a0
.l:	tst.b	(a0)
	bne.b	.r
	moveq	#$1b,d0
	moveq	#0,d1
	bsr.w	kw_creach
	bne.b	.r				; (on into kw_glide)

; a6 = Kwon: an update of the counter's lunge (user 2026-11-26: the block's push had left the other out of
; the push kick's reach): KW_GLIDE walk steps towards him (engine.i en_rush's), each followed by the push
; kick's reach (kw_reach): ne where it reaches
kw_glide:
	movem.l	d0-d7/a0-a5,-(a7)
	moveq	#KW_GLIDE-1,d7
.st:	tst.w	($45e).l
	bne.b	.l
	jsr	(en_right).l
	bra.b	.n
.l:	jsr	(en_left).l
.n:	moveq	#$1b,d0
	moveq	#0,d1
	bsr.w	kw_creach
	dbne	d7,.st
	movem.l	(a7)+,d0-d7/a0-a5		; (movem keeps the flags)
	rts
	endc

; damage.i push_set, a6's blow landing on a5 (d0 the push): the axe kick's raised leg (its first blow,
; KW_AXE2 1) none, the chop to follow while close (user: two blows close); the 360's roundhouse half as
; much again (user 2026-11-10: a bit of a push as it lands, his landing less exposed: model 2.77 -> 2.42
; points taken after it)
kw_push:
	bsr.b	kw_axe1
	beq.b	.n
	moveq	#0,d0
	bra.b	.r
.n:	cmpi.w	#EM_FLYSPIN,$2a(a6)		; (the 360's: its leap's attack, KW_360)
	bne.b	.r
	move.l	a3,-(a7)
	bsr.w	kw_state
	tst.b	KW_360(a3)
	movea.l	(a7)+,a3			; (movea keeps the flags)
	beq.b	.r
	move.w	d0,-(a7)
	lsr.w	(a7)
	add.w	(a7)+,d0
.r:	cmp.w	d0,d0				; (eq)
	rts

; damage.i push_set, a6's blow landed: ne, no recoil (the axe kick's raised leg: the chop to follow)
kw_recoil:					; (on into kw_axe1)

; a6 = Kwon: ne if his blow is the axe kick's first (its raised leg, the chop to come)
kw_axe1:
	movem.l	d0/a3,-(a7)
	bsr.w	kw_state
	moveq	#0,d0
	cmpi.b	#1,KW_AXE2(a3)
	bne.b	.r
	cmpi.w	#$14,$4(a6)
	bne.b	.r
	moveq	#1,d0
.r:	tst.w	d0
	movem.l	(a7)+,d0/a3			; (movem keeps the flags)
	rts

; ai.i ai_lands (spec.i fs_lands; a6 me, the AI's), d0 = attack, d1 = his stance, d2 = distance: back + fire
; my back kick (frame 17's reach: ai_iv's $11), down + fire in the axe kick's window (KW_AXE) its raised
; leg's ($14): ne, decided (ai_flag set if it lands, d3 its ticks to the hit); else eq (ai.i's own). (The
; model: ai.py Know.lands, kw_bk / kw_axe.)
kw_ai_lands:
	tst.w	(opt_gameplay).l
	beq.b	.eq
	movem.l	d0/a0-a1/a3,-(a7)
	cmp.w	#EM_SPINKICK,d0
	bne.b	.na
	moveq	#5*2,d0
	bra.b	.iv
.na:	cmp.w	#EM_CPUNCH,d0
	bne.b	.no
	bsr.w	kw_state
	tst.w	KW_AXE(a3)
	beq.b	.no
	moveq	#6*2,d0
.iv:	add.w	d1,d0				; (by frame index and stance: lo, hi)
	lsl.w	#2,d0
	lea	(ai_iv).l,a0
	lea	(a0,d0.w),a1
	cmpi.w	#AI_NONE,(a1)
	beq.b	.ne
	cmp.w	2(a1),d2
	bgt.b	.ne
	moveq	#0,d3				; it lands (nearer: they push apart first)
	cmp.w	(a1),d2
	bge.b	.h
	moveq	#2,d3
.h:	st	(ai_flag).l
.ne:	movem.l	(a7)+,d0/a0-a1/a3
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	movem.l	(a7)+,d0/a0-a1/a3
.eq:	ori.b	#4,ccr				; (eq)
	rts

; a6 = Kwon: ne if his fire is down or waiting (a blow's strength by its hold: the move starts on its
; release): the player's buttons, slot 2's (player 2's, or the new AI's)
kw_held:
	cmpa.l	#D_002226,a6
	bne.b	.ai
	tst.b	(fire_down).l
	bne.b	.r
	tst.b	(fire2_down).l
	bne.b	.r
	tst.b	(fire_pend).l
	bne.b	.r
	tst.b	(fire2_pend).l
.r:	rts
.ai:	jmp	(slot2_held).l

; kw_update, a6 = Kwon, his counter given: his buttons' presses spent (one held: until let go; let go or
; waiting: forgotten): fire 1's and 2's (qol.i fire_frames), slot 2's (versus.i p2_frames, or the AI's one,
; ai_rec)
kw_spend:
	movem.l	d0/a0,-(a7)
	lea	(fire_frames).l,a0
	moveq	#1,d0
	cmpa.l	#D_002226,a6
	beq.b	.s
	lea	(p2_frames).l,a0
	cmpi.w	#GM_VERSUS,(game_mode).l
	beq.b	.s
	lea	(ai_rec).l,a0
	moveq	#0,d0
.s:	move.b	2(a0),5(a0)
	sf	4(a0)
	sf	6(a0)
	addq.l	#8,a0
	dbf	d0,.s
	movem.l	(a7)+,d0/a0
	rts

; engine.i en_special, d4 = the move about to start (a6 Kwon; ENHANCED gameplay): forward + fire charged,
; the 360 kick's leap (first: user 2026-11-26, a charged guard's block then forward + fire the 360; the
; counter's window shut), a forward jump as the engine starts one (engine.i .jside), its attack on (the
; flying spin's, EM_FLYSPIN: its damage, 4, and push; the 360's record, kw_move); d4 0, no move on the floor
; (the charge used). Else, the counter armed and given (kw_update KW_ARM), a standing blow is the kihap
; counter: the push kick (27, his kiai: content/sounds.py), strong, a high kick's (its push), its record kept
; (KW_REC); out of its reach but within KW_GLIDE_PX more, the lunge (mv_lunge: its glide first, kw_glide, the
; first now); then KW_CD without a window (any other move: the arming gone).
kw_special:
	tst.w	(opt_gameplay).l
	beq.w	.r
	movem.l	d0-d1/a0/a3,-(a7)
	bsr.w	kw_state
	cmp.w	#EM_KICK,d4
	bne.b	.nc
	lea	(charge_frames).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.s
	addq.l	#2,a0
.s:	cmpi.w	#CHARGE_FRAMES,(a0)
	bcc.b	.k360
.nc:	tst.b	KW_ARM(a3)			; (armed, given: the counter, else gone)
	beq.b	.x
	sf	KW_ARM(a3)
	cmp.w	#EM_SPINKICK,d4			; (punch, kick, back kick: EM_ 1-3)
	bhi.b	.x
	clr.w	KW_CTR(a3)
	move.w	#KW_CD,KW_CDN(a3)
	moveq	#EM_KICK,d4
	move.w	#2,$a(a6)			; (strong)
	ifne	KW_LUNGE
	bsr.w	kw_prec				; (or its lunge)
	else
	lea	mv_push_o(pc),a0
	endc
	bsr.w	kw_turbo
	move.l	a0,KW_REC(a3)
	bra.b	.x
.k360:	clr.w	(a0)
	clr.w	KW_CTR(a3)
	sf	KW_ARM(a3)
	st	KW_360(a3)
	moveq	#1,d1				; forward: right when he is left of the other
	tst.w	($45e).l
	beq.b	.f
	moveq	#2,d1
.f:	move.w	#1,$26(a6)
	jsr	(en_rise).l
	move.w	d1,$1c(a6)
	move.w	#1,$4(a6)
	move.w	#-1,$4e(a6)
	move.w	#EM_FLYSPIN,$2a(a6)		; (enhanced: en_air's jump; its attack on, as en_air
	clr.w	$2c(a6)				; starts one, one a jump)
	clr.w	$2e(a6)
	move.w	#1,$34(a6)
	clr.w	$32(a6)
	moveq	#0,d4
.x:	movem.l	(a7)+,d0-d1/a0/a3
.r:	tst.w	d4
	rts

	ifne	KW_LUNGE
; kw_special: a0 = the counter's record, the push kick's; out of its reach, the lunge's (round 4's critic: out of
; its KW_GLIDE_PX too, its reach tested each update: Hans in the air from his elbow drop, landing in it), its
; first glide now (reached: the kick at once, the push kick's)
kw_prec:
	lea	mv_push_o(pc),a0
	moveq	#$1b,d0
	moveq	#0,d1
	bsr.w	kw_creach
	bne.b	.r
	bsr.w	kw_glide
	bne.b	.r
	lea	mv_lunge_o(pc),a0
.r:	rts
	endc

; ai.i ai_plan_make (ai_fz.i ai_fz_plan, spec.i fs_aiplan; a6 me), d6 = the option: my accuracy kept (KW_ACC:
; the computer plays me, kw_aicut; the attract's slot 1 too, its AI's own: demo.i dm_swap). KW_CANCEL (the guard
; cancel, round 4): my counter decided in the block's stun (kw_aicut); eq. Else my first plan once I can act after
; a block that opened my counter's window (kw_update KW_OPN: as a quick press in the block would have; user
; 2026-11-26, round 3), my push kick (27) landing on him as I see him (ai_dist, ai_stance: its interval, ai.i
; ai_interval; its lunge's KW_GLIDE_PX more): the counter armed (KW_ARM; given at once, kw_update), whatever the
; option, a plan of one idle step (user 2026-11-26: the computer's Kwon counters as a player would, by his skill:
; ai_acc in 256, once a window, else it is let go); not a thrown one's dodge (O_BLOCKKEG, O_JUMPKEG; the
; bottles', the jump-in's plans not through here): ne, made, ai_last the punch's; else eq (the model: ai.py
; KW_AI).
kw_aiplan:
	ifne	KW_CANCEL
	move.l	a3,-(a7)
	bsr.w	kw_state
	move.w	(ai_acc).l,KW_ACC(a3)
	movea.l	(a7)+,a3
	ori.b	#4,ccr				; (eq)
	rts
	else
	movem.l	d0-d6/a3,-(a7)
	bsr.w	kw_state
	tst.b	KW_OPN(a3)
	beq.w	.eq
	cmp.w	#O_BLOCKKEG,d6
	bcc.w	.eq
	sf	KW_OPN(a3)
	move.w	(ai_kchar).l,d0
	moveq	#$1b,d1
	move.w	(ai_ochar).l,d2
	moveq	#0,d3
	moveq	#$f,d4				; (his stance, or his crouch if he has one)
	tst.w	(ai_stance).l
	beq.b	.st
	tst.b	(ai_dcrouch).l
	beq.b	.st
	moveq	#$c,d4
.st:	jsr	(ai_interval).l			; d5 = lo (AI_NONE: none), d6 = hi
	cmp.w	#AI_NONE,d5
	beq.b	.let
	ifne	KW_LUNGE
	add.w	#KW_GLIDE_PX,d6			; (and its lunge's)
	endc
	cmp.w	(ai_dist).l,d6
	blt.b	.let
	jsr	(L_0015d4).l			; taken by my accuracy, as my picks (ai.i; user
	andi.w	#$ff,d0				; 2026-11-26: by the AI's skill), once a window: else
	cmp.w	(ai_acc).l,d0			; it is let go
	bcs.b	.go
.let:	clr.w	KW_CTR(a3)
	bra.b	.eq
.go:	move.b	#1,KW_ARM(a3)			; (armed: given now, kw_update)
	moveq	#0,d0				; (a plan of one idle step)
	moveq	#0,d1
	jsr	(ai_step).l
	move.b	#EM_PUNCH,(ai_last).l
	movem.l	(a7)+,d0-d6/a3
	andi.b	#$fb,ccr			; (ne)
	rts
.eq:	movem.l	(a7)+,d0-d6/a3
	ori.b	#4,ccr				; (eq)
	rts
	endc

; engine.i en_move, a2 the move's slot, a0 its record (the engine's): his own in its place, as above
kw_move:
	tst.w	(opt_gameplay).l
	beq.w	.r
	movem.l	d0-d1/a1/a3,-(a7)
	lea	$20(a6),a1
	cmpa.l	a1,a2
	beq.b	.fl
	cmpi.w	#EM_JKICK,(a2)			; in the air, fire alone: Tiertex's flying kick
	bne.b	.jf
	lea	mv_jfly_o(pc),a0
	bra.w	.t
.jf:	lea	mv_jback_o(pc),a0
	cmpi.w	#EM_FLYKICK,(a2)		; forward + fire: the jumping back kick
	beq.w	.t
	cmpi.w	#EM_FLYSPIN,(a2)		; the 360 in its leap (else back + fire: the engine's)
	bne.w	.x
	bsr.w	kw_state
	tst.b	KW_360(a3)
	beq.w	.x
	lea	mv_360_o(pc),a0
	bra.b	.t
.fl:	bsr.w	kw_state			; on the floor: its record chosen at its start
	move.l	KW_REC(a3),d0
	beq.b	.ch
	bmi.b	.x				; (the engine's)
	movea.l	d0,a0
	bra.b	.x
.ch:	move.l	#-1,KW_REC(a3)
	move.w	(a2),d0
	cmp.w	#EM_CPUNCH,d0			; down + fire, forward let go just before: the
	bne.b	.na				; axe kick
	tst.w	KW_AXE(a3)
	beq.b	.x
	lea	mv_axe_o(pc),a0
	move.b	#1,KW_AXE2(a3)
	bra.b	.k
.na:	cmp.w	#EM_SPINKICK,d0
	bne.b	.np
	move.w	#EM_KICK,(a2)			; (counted a high kick: its damage and push, user
	lea	mv_bkick_o(pc),a0		; 2026-11-10: the spin kick's 4 took him to 60%)
	bra.b	.k
.np:	cmp.w	#EM_PUNCH,d0
	bne.b	.nk
	cmpi.w	#2,$a(a6)			; (strong)
	bne.b	.x
	lea	mv_rpunch_o(pc),a0
	bra.b	.k
.nk:	cmp.w	#EM_KICK,d0
	bne.b	.x
	bsr.b	kw_close
	beq.b	.x
	lea	mv_elbow_o(pc),a0
.k:	bsr.b	kw_turbo
	move.l	a0,KW_REC(a3)
	bra.b	.x
.t:	bsr.b	kw_turbo
.x:	movem.l	(a7)+,d0-d1/a1/a3
.r:	rts

kw_turbo:
	tst.b	(turbo).l			; (turbo: the record in ticks, KW_T after it)
	beq.b	.to
	lea	KW_T(a0),a0
.to:	rts

	ifne	KW_LUNGE
; the counter's reach (kw_prec, kw_glide, kw_aicut): kw_reach's, d1 less the other's recoil still to come
; (engine.i en_recoil, push_recoil: walk steps, one an update; turbo's 77/16 px, the original's 8): where he
; will be as the kick shows (user 2026-11-26, round 4: the guard cancel's kick, in reach as it started, missed a
; Brutus still recoiling, slot 1's above all: his update after mine; there a walk step more, round 4's critic: his
; own move's step or picture)
kw_creach:
	movem.l	d0/a0,-(a7)
	lea	(push_recoil).l,a0
	moveq	#0,d0
	cmpa.l	#D_002226,a6
	bne.b	.o
	addq.l	#2,a0
	moveq	#1,d0
.o:	add.w	(a0),d0
	tst.b	(turbo).l
	beq.b	.p
	mulu.w	#77,d0
	lsr.w	#4,d0
	bra.b	.s
.p:	lsl.w	#3,d0
.s:	sub.w	d0,d1
	movem.l	(a7)+,d0/a0
	bra.w	kw_reach
	endc

; a6 = Kwon: ne if the elbow would land from here: frame 29's attack box on the other's body, as engine.i
; bx_reaches tests a blow (user 2026-11-10: it never hit Shepski: its body boxes touching had chosen it, the
; blow head-high over his back). kw_reach: d0 the frame, its box d1 px longer forward (the counter's lunge)
kw_close:
	moveq	#$1d,d0
	moveq	#0,d1
kw_reach:
	movem.l	d0-d7/a0-a6,-(a7)
	lea	(D_002226).l,a5
	cmpa.l	a5,a6
	bne.b	.o
	lea	(D_002276).l,a5
.o:	move.w	$4(a6),d7
	move.w	d0,$4(a6)
	move.w	d1,d6
	movea.l	a6,a2
	jsr	(bx_rec).l
	lea	8(a0),a1			; (the attack box)
	jsr	(bx_place).l
	beq.b	.n
	tst.w	$8(a6)				; (forward: right facing right)
	bne.b	.lf
	add.w	d6,d1
	bra.b	.a
.lf:	sub.w	d6,d0
.a:	lea	(bx_a).l,a3
	movem.w	d0-d3,(a3)
	movea.l	a5,a2
	jsr	(bx_on_body).l
.n:	sne	d0
	move.w	d7,$4(a6)
	tst.b	d0
	movem.l	(a7)+,d0-d7/a0-a6		; (movem keeps the flags)
	rts

; his records (engine.i: steps, recovery, flags; per step frame, ticks, flags), the original timing's
; (1, 2: as the engine's moves) and turbo's (2, 3); \4 the 360's tuck before its turn (user 2026-11-10: the
; roundhouse coming down, rising it missed close and passed over the low ones far); \5 the counter's lunge's glide
; (his walk's picture, 6: kw_glide each update, the kick at once where it reaches; user 2026-11-26)
kw_moves	macro
mv_bkick\3:	dc.b	3,\2,1<<EN_CLEARJ,0,	$11,\1,0,0,	EN_KEEP,\1,0,0,	EN_KEEP,\2,0,0
mv_rpunch\3:	dc.b	2,\2,0,0,	$1c,\1,0,0,	EN_KEEP,\2,0,0
mv_elbow\3:	dc.b	2,\2,1<<EN_CLEARJ,0,	$1d,\1,0,0,	EN_KEEP,\2,0,0
mv_jback\3:	dc.b	2,0,0,0,	$18,\2,0,0,	0,\1,0,0
mv_jfly\3:	dc.b	2,0,0,0,	2,\2,0,0,	0,\1,0,0
mv_axe\3:	dc.b	3,\2,1<<EN_CLEARJ,0,	$14,\1,0,0,	$15,\1,0,0,	EN_KEEP,\2,0,0
mv_push\3:	dc.b	2,\2,1<<EN_CLEARJ,0,	$1b,\1,0,0,	EN_KEEP,\2,0,0
	ifne	KW_LUNGE
mv_lunge\3:	dc.b	3,\2,1<<EN_CLEARJ,0,	6,\5,0,0,	$1b,\1,0,0,	EN_KEEP,\2,0,0
	endc
mv_360\3:	dc.b	4,0,0,0,	0,\4,0,0,	$19,\2,1<<EN_TURN,0,	$1a,\2,0,0,	0,1,0,0
	endm
	kw_moves	1,2,_o,4,KW_GLIDE_O
KW_T	equ	*-mv_bkick_o
	kw_moves	2,3,_t,6,KW_GLIDE_T
	even
