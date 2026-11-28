; hans.i - Hans's own moves (user 2026-11-06: a Ringer, a Bavarian folk wrestler, and a beer lover; AV
; builds), GAMEPLAY ENHANCED. His slot (spec.i: the common layout, fs_*: assembled by build.py for SPEC_A
; and SPEC_B). His pictures (content/frames.txt): back + fire in close his throw (user: Igor's, two
; pictures): the grab (frame 20) as he closes in and grips (a fresh press up or away slips it: his grab
; to its end, a miss), then the bridge (frame 21, "Hau ruck!": content/sounds.py SHOUTS) as the other
; flies over him, landing behind him lying (spec.i fs_down_go: lying, then rising); unblockable; not
; Brutus, nor one in the air, hit or down; IG_COOL_T updates apart; the spin kick's points, medium
; whatever the press. Forward + fire in close his beer belch (frame 17; user: some damage): the high
; kick's points, then, his stun over, the other dazed HN_DAZE updates. His jump attack the dive's
; (jumps.i), its picture an elbow drop (frame 2; user: falling on his side, all his weight on the elbow):
; landing (not blocked), it takes the other down (falling, lying, rising). His sweep a low shoulder ram
; (frame 5, the engine's sweep: under the high blows, its big push). The throw's machinery is Igor's
; (igor.i), its constants igor_h.i's.

	include	"hans_h.i"
	include	"igor_h.i"
	include	"brutus_h.i"

IG_COOL_T	equ	40			; updates between two throws
IG_REACH	equ	16			; px: the throw's reach past the belch's
HN_PAST		equ	48			; px the thrown one lands past his mirrored place (user: farther
						; is fine; there he overlapped Hans, who was shoved 48 px)

	dc.w	CHAR_HANS_			; his slot (spec.i: the common layout, FSX_*)
	bra.w	hn_update
	bra.w	hn_move
	bra.w	hn_push
	dc.w	$b040,$4e75			; (hit)
	dc.w	$b040,$4e75			; (draw)
	dc.w	$b040,$4e75			; (recoil)
	bra.w	hn_post
	bra.w	hn_ai_lands
	bra.w	hn_special
	dc.w	$b040,$4e75			; (fly)
	dc.w	$b040,$4e75			; (ai plan)

; a6 = Hans: a2 = his state
hn_state:
	lea	(fs_state).l,a2
	cmpa.l	#D_002226,a6
	beq.b	.r
	lea	FS_SLEN(a2),a2
.r:	rts

; a6 = Hans: a5 = the other
hn_other:
	lea	(D_002226).l,a5
	cmpa.l	a5,a6
	bne.b	.r
	lea	(D_002276).l,a5
.r:	rts

; engine.i engine_fighter, every update of a6 (a5 the other): anyone's daze or knockdown first (spec.i
; fs_daze: ne, the update done), then his belch's daze (the other's stun over), the throw's flight (the
; other over him: IG_FLY updates, an arc, then down behind him, lying) and its cooldown: eq (the engine
; goes on).
hn_update:
	jsr	(fs_daze).l
	beq.b	.free
	rts
.free:	movem.l	d0-d2/a0/a2/a5,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.r
	bsr.w	hn_state
	jsr	(dive_el).l			; his elbow drop (jumps.i): crouched through its recovery
	bne.b	.ne				; (user: the cue to its end; down held, engine.i .nomv)
	bset	#0,HN_ED(a2)
.ne:	btst	#0,HN_ED(a2)
	beq.b	.ny
	cmpi.w	#EN_FLOOR,$2(a6)
	bne.b	.ny
	tst.w	$1e(a6)
	bne.b	.cr
	bclr	#0,HN_ED(a2)
	bra.b	.ny
.cr:	bset	#2,$7(a6)
.ny:	btst	#1,HN_ED(a2)			; its victim: lying HN_LIE updates
	beq.b	.nl
	bsr.w	hn_other
	movem.l	a0/a6,-(a7)
	movea.l	a5,a6
	jsr	(fs_dslot).l
	move.w	(a0),d0
	cmp.w	#2,d0				; (falling: on to lying)
	beq.b	.lw
	bclr	#1,HN_ED(a2)
	cmp.w	#3,d0
	bne.b	.lw
	cmpi.w	#HN_LIE,2(a0)
	bls.b	.lw
	move.w	#HN_LIE,2(a0)
.lw:	movem.l	(a7)+,a0/a6
.nl:	tst.b	HN_DZ(a2)			; the belch landed: the daze once his stun is over
	beq.b	.nd				; (spec.i fs_daze: a hit ends one)
	bsr.w	hn_other
	move.w	$3c(a5),d0			; (falling or lying: none)
	or.w	$40(a5),d0
	bne.b	.dx
	tst.w	$3e(a5)
	bne.b	.nd
	lea	(hg_daze).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.dk
	addq.l	#2,a0
.dk:	move.w	#HN_DAZE,(a0)
	clr.l	$20(a5)				; (his move, if any, over: as Franz's splash)
	clr.w	$24(a5)
.dx:	sf	HN_DZ(a2)
.nd:	tst.w	$20(a6)				; no move: the next one his own again
	bne.b	.mv
	tst.b	HN_THR(a2)			; his throw over: the side changed, he turns now (the
	beq.b	.nt				; engine's facing), about his middle (as jumps.i side_mid)
	move.w	($45e).w,d0			; his side (1: right of the other; in his update a6's,
	addq.b	#1,d0				; either slot: hkm.s L_002f88)
	cmp.b	HN_THR(a2),d0
	beq.b	.nt
	subq.b	#1,d0
	bsr.w	hn_turn
.nt:	clr.w	HN_THR(a2)			; (HN_THR, HN_BR)
	sf	HN_BL(a2)
.mv:	move.b	HN_THR(a2),d0			; the throw: his facing as it began (user: the bridge not
	beq.b	.cl				; flipped as the other passes over him; he turns once out
	subq.b	#1,d0				; of it)
	ext.w	d0
	move.w	d0,$8(a6)
	move.w	($45e).w,d0			; the side changed (the other over him): the engine's turn
	addq.b	#1,d0				; about his middle undone (jumps.i side_mid: px moved by
	cmp.b	HN_TN(a2),d0			; his width - 16 px; user: he jumped across, back at the
	beq.b	.fr				; end)
	move.b	d0,HN_TN(a2)
	subq.b	#1,d0
	eori.b	#1,d0
	bsr.w	hn_turn
.fr:
	clr.w	($448).l			; (drawn in front of the other: user; $448 as a blow's,
	cmpa.l	#D_002226,a6			; engine.i bx_land)
	beq.b	.cl
	move.w	#1,($448).l
.cl:	tst.w	IG_COOL(a2)
	beq.b	.c
	subq.w	#1,IG_COOL(a2)
.c:	move.w	IG_IN(a2),d0			; closing in or gripping: slipped (spec.i fs_slip),
	or.w	IG_GR(a2),d0			; a miss
	beq.b	.nin
	bsr.w	hn_other
	exg	a5,a6
	jsr	(fs_gripped).l
	exg	a5,a6
	bne.b	.held
	clr.w	IG_IN(a2)
	clr.w	IG_GR(a2)
	bra.w	.r
.held:	tst.w	IG_GR(a2)			; gripping: the lift when it is up
	beq.b	.cin
	subq.w	#1,IG_GR(a2)
	beq.b	.fly
	bra.w	.r
.cin:	bsr.w	hn_meet				; closing in: their bodies meet, or the last step: the
	bne.b	.go				; grip
	subq.w	#1,IG_IN(a2)
	beq.b	.go
	jsr	(fs_xget).l
	move.w	$0(a5),d0
	cmp.w	$0(a6),d0
	bcc.b	.rt
	sub.w	#12*16,d1
	bra.b	.st
.rt:	add.w	#12*16,d1
.st:	jsr	(fs_xset).l
	bra.w	.r
.go:	clr.w	IG_IN(a2)
	move.w	#IG_GRIP,IG_GR(a2)
	bra.w	.r
.fly:	bsr.w	hn_fly
	bra.w	.r
.nin:	move.w	IG_T(a2),d0
	beq.w	.r
	bsr.w	hn_other
	movem.l	a0/a6,-(a7)			; (the other no longer lifted, his phase over while
	movea.l	a5,a6				; Hans was stopped: no flight)
	jsr	(fs_dslot).l
	cmpi.w	#5,(a0)
	movem.l	(a7)+,a0/a6			; (movem keeps the flags)
	beq.b	.fl
	clr.w	IG_T(a2)
	bra.w	.r
.fl:
	addq.w	#1,IG_T(a2)
	cmp.w	#IG_FLY,d0
	bcc.b	.land
	move.w	IG_EX(a2),d1			; x: from IG_SX to IG_EX
	sub.w	IG_SX(a2),d1
	muls.w	d0,d1
	divs.w	#IG_FLY,d1
	add.w	IG_SX(a2),d1
	bsr.b	.x
	moveq	#0,d1
	move.b	hn_arc-1(pc,d0.w),d1
	move.w	#EN_FLOOR,d2
	sub.w	d1,d2
	move.w	d2,$2(a5)
	exg	a5,a6				; (lowered by his stagger's own raise: the same arc for
	jsr	(fs_rise).l			; everyone, spec.i)
	exg	a5,a6
	bra.b	.r
.land:	clr.w	IG_T(a2)
	move.w	IG_EX(a2),d1
	bsr.b	.x
	move.w	#EN_FLOOR,$2(a5)
	bsr.w	hn_damage
	tst.w	$3c(a5)				; his last point: the engine's fall (spec.i fs_floor
	bne.b	.r				; lets it be)
	moveq	#3,d0				; lying (spec.i)
	jsr	(fs_down_go).l
.r:	movem.l	(a7)+,d0-d2/a0/a2/a5
	cmp.w	d0,d0				; (eq)
	rts
.x:	bsr.b	hn_kr
	exg	a5,a6				; (spec.i: his centre there, within the arena)
	jsr	(fs_cset).l
	exg	a5,a6
; a6 = Hans, in his update: $45E flipped if he is slot 2's, and back. In his update it is a6's side (hkm.s
; L_002f88: his side, hn_update); spec.i fs_cget, fs_cset read it as slot 1's: from slot 2, the computer's
; side, both centres were mirrored (the thrown one 96 px off) and his turn undone at the wrong side (80 px;
; headless 2026-11-27; as igor.i ig_kr, shepski.i sh_kr)
hn_kr:	cmpa.w	#D_002226,a6
	beq.b	.r
	eori.w	#1,($45e).w
.r:	rts
hn_arc:		dc.b	14,28,34,28,14		; px up, the flight's updates 1 .. IG_FLY - 1 (Igor's)
	even

; a6 = Hans, d0 = a side: his px moved as jumps.i side_mid turns him to it (turbo: his stance's width - 16
; px, right if he now faces left, else left), so his middle stays; within the arena (spec.i fs_xset)
hn_turn:
	tst.b	(turbo).l
	beq.b	.r
	movem.l	d0-d2/a1,-(a7)
	lea	(KWON_DIR+SLOT_TABLE+15*8+2).l,a1
	cmpa.l	#D_002226,a6
	beq.b	.k
	lea	(ENEMY_DIR+SLOT_TABLE+15*8+2).l,a1
.k:	move.w	(a1),d2
	lsl.w	#8,d2
	sub.w	#16*16,d2
	tst.b	d0
	bne.b	.p
	neg.w	d2
.p:	jsr	(fs_xget).l
	add.w	d2,d1
	jsr	(fs_xset).l
	movem.l	(a7)+,d0-d2/a1
.r:	rts

; a6 = Hans, a5 the other, a2 his state: the throw starts: the other held (spec.i: gripped); Hans closes
; in (hn_update: 12 px an update till their bodies meet, IG_IN_T at most), grips him IG_GRIP updates (a
; fresh press up or away slips it: a miss, his grab to its end), then he flies over him to his other
; side (his centre mirrored about Hans's; kept within the arena as he flies)
hn_grab:
	move.w	#IG_IN_T,IG_IN(a2)		; (hn_update: in to him, then the flight)
	jsr	(en_landed).l			; (a throw: no whiff, engine.i)
	move.l	d0,-(a7)
	moveq	#1,d0				; thrown (spec.i: held, the thrower moves him)
	jsr	(fs_down_go).l
	move.l	(a7)+,d0
	rts

; a6 = Hans, a5 the other, a2 his state: the flight starts (the bridge: his picture, hn_move): from his
; centre to it mirrored about Hans's, HN_PAST px farther
hn_fly:
	movem.l	d0-d2,-(a7)
	clr.w	IG_IN(a2)
	move.w	#1,IG_T(a2)
	st	HN_BR(a2)
	bsr.w	hn_kr				; ($45E as slot 1's)
	jsr	(fs_cget).l			; (spec.i: centres, 1/16 px, either timing)
	move.w	d1,d2				; (Hans's)
	move.w	d1,d0
	add.w	d0,d0				; 2 x Hans's
	exg	a5,a6
	jsr	(fs_cget).l
	exg	a5,a6
	bsr.w	hn_kr
	move.w	d1,IG_SX(a2)
	sub.w	d1,d0				; his, mirrored about Hans's (spec.i fs_cset: within
	cmp.w	d2,d0				; the arena), farther
	bge.b	.rt
	sub.w	#HN_PAST*16,d0
	bra.b	.ex
.rt:	add.w	#HN_PAST*16,d0
.ex:	move.w	d0,IG_EX(a2)
	moveq	#5,d0				; lifted (spec.i: his stagger), its feet on the floor
	jsr	(fs_down_go).l			; (its raise undone) till the arc lifts him
	move.w	#EN_FLOOR,$2(a5)
	exg	a5,a6
	jsr	(fs_rise).l
	exg	a5,a6
	movem.l	(a7)+,d0-d2
	rts

; a6 = Hans, a5 the other: the throw's landing, the spin kick's points at medium strength (damage.i),
; its sound
hn_damage:
	movem.l	d0-d7/a0-a6,-(a7)
	clr.w	$4a(a6)
	clr.w	($464).l
	cmpa.l	#D_002226,a6
	beq.b	.k
	move.w	#2,($464).l
.k:	move.w	$20(a6),-(a7)
	move.w	$a(a6),-(a7)
	move.w	#EM_SPINKICK,$20(a6)
	move.w	#1,$a(a6)			; (medium whatever the press, as Igor's)
	moveq	#1,d0
	jsr	(damage).l
	move.w	(a7)+,$a(a6)
	move.w	(a7)+,$20(a6)
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; a6 = Hans: ne if his belch would land from here (frame 17's boxes on the other's body: engine.i
; bx_touching); his throw's reach too
hn_close:
	moveq	#$11,d0
	bra.b	hn_boxes

; a6 = Hans: ne if their bodies meet (frame 20's boxes on him: his throw's closing in)
hn_meet:
	moveq	#$14,d0
hn_boxes:
	movem.l	d0-d7/a0-a6,-(a7)
	bsr.w	hn_other
	move.w	$4(a6),d7
	move.w	d0,$4(a6)
	jsr	(bx_touching).l
	sne	d0
	move.w	d7,$4(a6)
	tst.b	d0
	movem.l	(a7)+,d0-d7/a0-a6		; (movem keeps the flags)
	rts

; a6 = Hans: ne if his throw reaches him: his belch's boxes on him from IG_REACH px nearer (hn_close), as
; he is now and as he will be held (spec.i fd_frame: $10; user 2026-11-26: a crouching block's picture
; reached 36 px past it, the closing in stopped short of him, the lift a gap off his hands)
hn_reach:
	movem.l	d0-d1/a5,-(a7)
	bsr.w	hn_other
	move.w	$0(a6),-(a7)
	move.w	$4c(a6),-(a7)
	jsr	(fs_xget).l
	move.w	$0(a5),d0
	cmp.w	$0(a6),d0
	bcc.b	.rt
	sub.w	#IG_REACH*16,d1
	bra.b	.s
.rt:	add.w	#IG_REACH*16,d1
.s:	move.w	d1,$4c(a6)
	asr.w	#7,d1
	move.w	d1,$0(a6)
	bsr.w	hn_close
	sne	d0
	beq.b	.no
	move.w	$4(a5),-(a7)
	move.w	#$10,$4(a5)
	bsr.w	hn_close
	sne	d0
	move.w	(a7)+,$4(a5)
.no:	move.w	(a7)+,$4c(a6)
	move.w	(a7)+,$0(a6)
	tst.b	d0
	movem.l	(a7)+,d0-d1/a5			; (movem keeps the flags)
	rts

; a5 = the other: ne if he can be thrown: on the floor, not hit, falling, lying, celebrating or down
; (spec.i fs_down), not in a move of his own, not Brutus (igor.i ig_throwable's)
hn_throwable:
	movem.l	d0/a0/a6,-(a7)
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.b	.no
	move.w	$3e(a5),d0
	or.w	$3c(a5),d0
	or.w	$40(a5),d0
	or.w	$42(a5),d0
	or.w	$1a(a5),d0			; (going up in a jump)
	or.w	$20(a5),d0			; (in a move)
	bne.b	.no
	movea.l	a5,a6
	jsr	(en_char).l
	cmp.w	#CHAR_BRUTUS_,d0
	beq.b	.no
	movem.l	(a7)+,d0/a0/a6
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	movem.l	(a7)+,d0/a0/a6
	ori.b	#4,ccr				; (eq)
	rts

; engine.i en_special, d4 the move about to start: back + fire in close (his spin kick's input; out of
; reach his spin kick), the other throwable, cooled down: the throw (a punch's id, HN_THR: its record)
hn_special:
	cmp.w	#EM_SPINKICK,d4
	bne.b	.r
	tst.w	(opt_gameplay).l
	beq.b	.r
	movem.l	a2/a5,-(a7)
	bsr.w	hn_state
	tst.w	IG_COOL(a2)
	bne.b	.x
	move.w	IG_T(a2),d0
	or.w	IG_IN(a2),d0
	or.w	IG_GR(a2),d0
	bne.b	.x
	bsr.w	hn_other
	bsr.w	hn_throwable
	beq.b	.x
	bsr.w	hn_reach
	beq.b	.x
	move.b	$9(a6),d0			; (his facing + 1: hn_update keeps it; his side so far)
	addq.b	#1,d0
	move.b	d0,HN_THR(a2)
	move.b	d0,HN_TN(a2)
	move.w	#IG_COOL_T,IG_COOL(a2)
	bsr.w	hn_grab
	moveq	#EM_PUNCH,d4
.x:	movem.l	(a7)+,a2/a5
.r:	rts

; engine.i en_move, a2 the move's slot, a0 its record: his own records on the floor (his jump attack the
; engine's, the dive: jumps.i): the throw (the grab, the lift, the bridge: by IG_T), the belch (his high
; kick's start in close: kept to its end, HN_BL; en_move runs every update)
hn_move:
	tst.w	(opt_gameplay).l
	beq.b	.r
	movem.l	d0/a1-a2,-(a7)
	lea	$20(a6),a1
	cmpa.l	a1,a2
	bne.b	.x
	bsr.w	hn_state			; (a1: the slot, a2: his state)
	tst.b	HN_THR(a2)
	beq.b	.nt
	lea	mv_grab_o(pc),a0
	tst.b	HN_BR(a2)
	beq.b	.pick
	move.w	IG_T(a2),d0			; the flight's first update the grab still (the other at his
	subq.w	#1,d0				; hands: the lift's feet 20 px behind the grab's), then the lift
	beq.b	.pick				; (the other rising: user 2026-11-13), then the bridge, held
	lea	mv_lift_o(pc),a0		; from the landing (IG_T 0) till he recovers (user 2026-11-26:
	cmp.w	#HN_LIFT_T-1,d0			; not the lift again, nobody in his arms)
	bcs.b	.pick
	lea	mv_bridge_o(pc),a0
	bra.b	.pick
.nt:	cmpi.w	#EM_KICK,(a1)
	bne.b	.x
	move.w	2(a1),d0			; d0: 0 on its first update
	or.w	4(a1),d0
	bne.b	.bl
	bsr.w	hn_close
	beq.b	.bl
	st	HN_BL(a2)
.bl:	tst.b	HN_BL(a2)
	beq.b	.x
	lea	mv_belch_o(pc),a0
.pick:	tst.b	(turbo).l			; (turbo: the record in ticks, HN_RT after it)
	beq.b	.x
	lea	HN_RT(a0),a0
.x:	movem.l	(a7)+,d0/a1-a2
.r:	rts

; damage.i push_set, a6 the attacker, a5 the other, d0 the push: a blow of his landing, not blocked: the
; elbow drop (the dive's picture, frames 2, 3; not his last point) takes him down: falling, lying,
; rising (spec.i), no push; the belch dazes him once his stun is over (hn_update)
hn_push:
	tst.b	(bk_now).l
	bne.b	.r
	cmpi.w	#$11,$4(a6)
	bne.b	.ne
	move.l	a2,-(a7)
	bsr.w	hn_state
	st	HN_DZ(a2)
	bset	#2,HN_ED(a2)			; (its cloud on him: hn_post)
	movea.l	(a7)+,a2
	rts
.ne:	cmpi.w	#2,$4(a6)
	beq.b	.ed
	cmpi.w	#3,$4(a6)
	bne.b	.r
.ed:	tst.w	$3c(a5)
	bne.b	.r
	moveq	#2,d0				; falling (spec.i), a short lie (hn_update)
	jsr	(fs_down_go).l
	move.l	a2,-(a7)
	bsr.w	hn_state
	bset	#1,HN_ED(a2)
	movea.l	(a7)+,a2
	moveq	#0,d0
.r:	rts

; pack.i draw_frame_new, a6 a fighter just drawn (spec.i fs_post): Hans's belch's cloud (frame 23, as
; Helga's chain's ring: user 2026-11-06, the daze's cue): in his belch, before his mouth; landed, over the
; other's face from the hit till his daze is over (the stun first: HN_DZ); drawn after Hans (in front: he struck last,
; $448; user: over the face, not behind it, both seen), on the screen
hn_post:
	movem.l	d0-d7/a0-a6,-(a7)
	cmpa.l	#D_002226,a6
	beq.b	.k
	cmpa.l	#D_002276,a6
	bne.w	.r
.k:	jsr	(en_char).l
	cmp.w	#CHAR_HANS_,d0
	bne.w	.r
	bsr.w	hn_state
	lea	(KWON_DIR).l,a3
	move.l	(slot_mofs).l,d6
	cmpa.l	#D_002226,a6
	beq.b	.s
	lea	(ENEMY_DIR).l,a3
	move.l	(slot_mofs+4).l,d6
.s:	lea	(SLOT_TABLE+HN_CLOUD*8)(a3),a4	; (no cloud picture: nothing)
	tst.w	4(a4)
	beq.w	.r
	move.w	2(a4),d7			; d7: its width, px
	lsl.w	#4,d7
	btst	#2,HN_ED(a2)			; landed: on the other at once (user 2026-11-15: through
	bne.b	.dz				; his belch's pose it hung over the other's head)
	cmpi.w	#$11,$4(a6)			; his belch, not landed: before his mouth
	bne.w	.r
	jsr	(fs_cget).l
	asr.w	#4,d1
	tst.w	$8(a6)
	bne.b	.bl
	add.w	#HN_CX,d1
	bra.b	.by
.bl:	sub.w	#HN_CX,d1
	sub.w	d7,d1
.by:	move.w	$2(a6),d2
	sub.w	#HN_CY,d2
	sub.w	4(a4),d2
	bra.b	.draw
.dz:	bsr.w	hn_other
	lea	(hg_daze).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.dg
	addq.l	#2,a0
.dg:	tst.b	HN_DZ(a2)			; (his stun first, then the daze)
	bne.b	.on
	tst.w	(a0)
	bne.b	.on
	bclr	#2,HN_ED(a2)
	bra.w	.r
.on:	exg	a5,a6
	jsr	(fs_cget).l
	exg	a5,a6
	asr.w	#4,d1
	move.w	d7,d0				; centred on him
	lsr.w	#1,d0
	sub.w	d0,d1
	lea	(KWON_DIR+SLOT_TABLE+15*8).l,a0	; its top over his stance's
	cmpa.l	#D_002226,a5
	beq.b	.vh
	lea	(ENEMY_DIR+SLOT_TABLE+15*8).l,a0
.vh:	move.w	$2(a5),d2
	sub.w	4(a0),d2
	sub.w	#HN_CFACE,d2
.draw:	sub.w	(view_x).l,d1			; (a wide stage's camera, the shake: wide.i; on the
	bpl.b	.x0				; screen)
	moveq	#0,d1
.x0:	move.w	#320,d0
	sub.w	d7,d0
	cmp.w	d0,d1
	ble.b	.x1
	move.w	d0,d1
.x1:	move.w	d1,(bob_x).l
	sub.w	(view_y).l,d2
	move.w	d2,(bob_y).l
	jsr	(stage_dy).l
	sub.w	d0,(bob_y).l
	movea.l	a4,a5
	movea.l	HN_CLOUD*4(a3),a1
	tst.w	$8(a6)				; (his facing: its mirror)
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
.r:	movem.l	(a7)+,d0-d7/a0-a6
	rts

; ai.i ai_lands (d0 the attack, d1 the stance, d2 the distance; a6 me, the AI's): forward + fire in close
; my belch (frame 17's reach, ai_iv's $11: it lands), else ai.i's own (my high kick); my throw in close
; (IG_REACH past the belch's), if I can throw him (cooled down, he throwable): ne, decided (ai_flag if
; it lands, d3 ticks); else eq (the model: ai.py Know.hn_lands)
hn_ai_lands:
	movem.l	d0-d2/d4-d7/a0-a2/a5,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.eq
	move.w	d0,d7
	lea	(ai_iv).l,a0			; by frame index and stance: lo, hi
	moveq	#5*2,d0				; ($11's: the belch's)
	add.w	d1,d0
	lsl.w	#2,d0
	lea	(a0,d0.w),a1
	cmp.w	#EM_KICK,d7
	bne.b	.nk
	cmpi.w	#AI_NONE,(a1)
	beq.w	.eq
	cmp.w	2(a1),d2
	bgt.w	.eq
	moveq	#0,d3				; close: the belch lands
	cmp.w	(a1),d2
	bge.b	.f
	moveq	#2,d3
.f:	st	(ai_flag).l
	bra.b	.ne
.nk:	cmp.w	#A_THROW,d7
	bne.b	.eq
	bsr.w	hn_state
	tst.w	IG_COOL(a2)
	bne.b	.ne
	move.w	IG_T(a2),d0
	or.w	IG_IN(a2),d0
	or.w	IG_GR(a2),d0
	bne.b	.ne
	bsr.w	hn_other
	bsr.w	hn_throwable
	beq.b	.ne
	cmpi.w	#AI_NONE,(a1)
	beq.b	.ne
	move.w	2(a1),d0			; (its reach: IG_REACH past the belch's, on him as he is and
	cmp.w	5*2*4+2(a0),d0			; as he will be held, hn_reach: his stance's, its boxes his
	ble.b	.h				; held picture's)
	move.w	5*2*4+2(a0),d0
.h:	add.w	#IG_REACH,d0
	cmp.w	d0,d2
	bgt.b	.ne
	moveq	#0,d3
	st	(ai_flag).l
.ne:	movem.l	(a7)+,d0-d2/d4-d7/a0-a2/a5
	andi.b	#$fb,ccr			; (ne)
	rts
.eq:	movem.l	(a7)+,d0-d2/d4-d7/a0-a2/a5
	ori.b	#4,ccr				; (eq)
	rts

; His moves' records (engine.i: steps, recovery, flags; per step frame, ticks, flags), passes then
; (HN_RT on) ticks: \1 / \2 = 1 / 2 passes; the belch's picture \2 (the cloud seen); the throw's three
; pictures (the grab, the lift, the bridge: hn_move by the throw's phase) through its closing in, grip
; and flight (either timing).
hn_moves	macro
mv_belch\3:	dc.b	2,\1,1<<EN_CLEARJ,0,	$11,\2,0,0,	EN_KEEP,\2,0,0
mv_grab\3:	dc.b	2,\2,1<<EN_CLEARJ,0,	$14,IG_IN_T+IG_GRIP+IG_FLY,0,0,	EN_KEEP,\2,0,0
mv_bridge\3:	dc.b	2,\2,1<<EN_CLEARJ,0,	$15,IG_IN_T+IG_GRIP+IG_FLY,0,0,	EN_KEEP,\2,0,0
mv_lift\3:	dc.b	2,\2,1<<EN_CLEARJ,0,	$18,IG_IN_T+IG_GRIP+IG_FLY,0,0,	EN_KEEP,\2,0,0
	endm
	hn_moves	1,2,_o
HN_RT	equ	*-mv_belch_o
	hn_moves	2,3,_t
	even
