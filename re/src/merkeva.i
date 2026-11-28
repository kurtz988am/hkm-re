; merkeva.i - Merkeva's own moves (user 2026-11-06: a commando with krav maga, agile for his size, brutal; AV
; builds), GAMEPLAY ENHANCED. His slot (spec.i: the common layout, fs_*: assembled by build.py for SPEC_A and
; SPEC_B). He never crouches (user: he lowers himself for no one): one standing block, back or down + back,
; stopping low blows too (blocks.i: the missile's case as a riot shield, frame 18).
; The missile (user: hard-hitting, slow to fire, no spam): down, then forward, then forward + fire (each a
; fresh press, within the window as Maria's kiss's: mk_update; user: not too easy to pull off), cooled down,
; the thrown object free: he aims (frame 20: the lighter the press, the shorter), fires (frame 21: the missile off his shoulder, the
; launch's sound: content/sounds.py SHOUTS) and stands; the missile (fr_kind FR_MISSILE, the thrown
; object; drawn by mk_post: frames 23 and 19's top, its flame in turn) flies from his launcher's muzzle
; MK_SPEED a pass on a straight line to the other's face as it stood then (user: aimed, Brutus and Shepski
; too), so a crouch ducks it and a jump clears it (from then on); on his body: blocked as a bottle (blocks.i
; bk_bottle: its push a block's), or Brutus's charge's points by the press (moves.txt [base] charge), its
; push doubled (mk_push), BOOM! (frame
; 19's bottom, MK_BOOM_T) and the boom; a strong press takes him down (spec.i fs_down_go). MK_COOL_T apart.
; Forward + fire in close his headbutt (frame 17, the high kick's points), else his high kick. Back + fire
; in close with his back to the wall (mk_cornered) his shove behind the riot shield (frame 18: a step in, a
; punch's points, the charge's push doubled, unblockable; user: off one who corners him, far enough for a
; missile), else his spin kick. His jump
; attack: forward a flying tackle (frame 2), straight up or back a jumping knee (frame 3: the engine's
; straight jump kick's record for the back one, whose would turn him: mk_move; straight up, he drifts
; forward a walk step an update while it lasts: mk_update; user, its reach).

	include	"merkeva_h.i"

MK_MUZZ_R	equ	5			; its x from his, facing right (x units: its nose at the muzzle)
MK_MUZZ_L	equ	-9			; ... facing left
MK_MUZZ_Y	equ	74			; its bottom above his feet, launched (px)
MK_FACE		equ	22			; its bottom under the other's stance's top (px): at his face

	dc.w	CHAR_MERKEVA_			; his slot (spec.i: the common layout, FSX_*)
	bra.w	mk_update
	bra.w	mk_move
	bra.w	mk_push
	dc.w	$b040,$4e75			; (hit)
	dc.w	$b040,$4e75			; (draw)
	dc.w	$b040,$4e75			; (recoil)
	bra.w	mk_post
	bra.w	mk_ai_lands
	bra.w	mk_special
	bra.w	mk_fly
	bra.w	mk_ai_plan

; a6 = Merkeva: a2 = his state
mk_state:
	lea	(fs_state).l,a2
	cmpa.l	#D_002226,a6
	beq.b	.r
	lea	FS_SLEN(a2),a2
.r:	rts

; a6 = Merkeva: a5 = the other
mk_other:
	lea	(D_002226).l,a5
	cmpa.l	a5,a6
	bne.b	.r
	lea	(D_002276).l,a5
.r:	rts

; engine.i engine_fighter, every update of a6: anyone's daze first (spec.i fs_daze: ne, the update done),
; then the straight knee's drift forward, the missile's motion (down, then forward: fresh presses, each within its window) and cooldown,
; BOOM!'s time: eq (the engine goes on).
mk_update:
	bsr.w	mk_cancel
	jsr	(fs_daze).l
	beq.b	.free
	rts
.free:	movem.l	d0-d3/a2,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.r
	bsr.b	mk_state
	cmpi.w	#EM_JKICK,$2a(a6)		; the straight jump's knee: a walk step forward an update
	bne.b	.nk				; while it lasts (user: its reach)
	tst.w	$1c(a6)
	bne.b	.nk
	cmpi.w	#EN_FLOOR,$2(a6)
	bcc.b	.nk
	movem.l	d0-d7/a0-a6,-(a7)
	tst.w	$8(a6)
	bne.b	.kl
	jsr	(en_right).l
	bra.b	.kd
.kl:	jsr	(en_left).l
.kd:	movem.l	(a7)+,d0-d7/a0-a6
.nk:	tst.w	$20(a6)				; no move: the next one his own again
	bne.b	.c
	clr.w	MK_MSL(a2)			; (MK_MSL, MK_HB)
	sf	MK_LN(a2)
.c:	tst.w	MK_COOL(a2)
	beq.b	.b
	subq.w	#1,MK_COOL(a2)
.b:	tst.b	MK_BOOM(a2)
	beq.b	.m
	subq.b	#1,MK_BOOM(a2)
.m:	moveq	#0,d1				; d1: down (bit 2), forward (bit 0) held now
	btst	#2,$7(a6)
	beq.b	.nd
	bset	#2,d1
.nd:	moveq	#0,d0				; forward: right facing right, else left
	tst.w	$8(a6)
	beq.b	.fr
	moveq	#1,d0
.fr:	btst	d0,$7(a6)
	beq.b	.nf
	bset	#0,d1
.nf:	move.b	MK_PREV(a2),d2
	move.b	d1,MK_PREV(a2)
	not.b	d2
	and.b	d1,d2				; d2: pressed now (not held the update before)
	move.w	MK_STAGE(a2),d0
	beq.b	.s0
	cmp.w	#1,d0
	beq.b	.s1
	bra.b	.age				; (2: armed, mk_move)
.s0:	btst	#2,d2				; down pressed: stage 1
	beq.b	.r
	move.w	#1,MK_STAGE(a2)
	bra.b	.win
.s1:	btst	#0,d2				; then forward pressed: armed
	beq.b	.age
	move.w	#2,MK_STAGE(a2)
.win:	move.w	(tm_rise).l,d3			; (the kiss's window: 2 tm_rise + tm_1, ~0.9 s)
	add.w	d3,d3
	add.w	(tm_1).l,d3
	move.w	d3,MK_TIME(a2)
	bra.b	.r
.age:	subq.w	#1,MK_TIME(a2)
	bhi.b	.r
	clr.w	MK_STAGE(a2)
.r:	movem.l	(a7)+,d0-d3/a2
	cmp.w	d0,d0				; (eq)
	rts

; mk_update, first: he is hit, dazed or down (user: a blow, or a dazing one, during the missile's build-up
; stops it): its motion lost (the press still charging, its aim shown: the move not yet on), and the
; missile not yet away the move over, nothing fired, no cooldown spent
mk_cancel:
	movem.l	d0/a0/a2,-(a7)
	bsr.w	mk_state
	move.w	$3e(a6),d0			; hit (his stun), falling, lying
	or.w	$3c(a6),d0
	or.w	$40(a6),d0
	lea	(hg_daze).l,a0			; dazed (Helga's chain, Maria's kiss, Franz's splash,
	cmpa.l	#D_002226,a6			; Hans's belch: spec.i fs_daze)
	beq.b	.d
	addq.l	#2,a0
.d:	or.w	(a0),d0
	move.l	a6,-(a7)
	jsr	(fs_dslot).l			; down (spec.i: thrown, falling, lying, rising)
	movea.l	(a7)+,a6
	or.w	(a0),d0
	tst.w	d0
	beq.b	.r
	clr.w	MK_STAGE(a2)
	tst.b	MK_MSL(a2)
	beq.b	.r
	tst.b	MK_LN(a2)
	bne.b	.r
	sf	MK_MSL(a2)
	clr.w	MK_COOL(a2)
	clr.l	$20(a6)				; (his move and its step over)
	clr.w	$24(a6)
.r:	movem.l	(a7)+,d0/a0/a2
	rts

; engine.i en_special, d4 the move about to start: down + forward + fire (a sweep: none of his) the missile
; if armed, else in close the headbutt (user: from the same distance as forward + fire's): his high kick's id
; (mk_move then picks)
mk_special:
	cmp.w	#EM_SWEEP,d4
	bne.b	.r
	tst.w	(opt_gameplay).l
	beq.b	.r
	move.l	a2,-(a7)
	bsr.w	mk_state
	cmpi.w	#2,MK_STAGE(a2)
	beq.b	.k
	bsr.w	mk_close
	beq.b	.x
.k:	moveq	#EM_KICK,d4
.x:	movea.l	(a7)+,a2
.r:	rts

; engine.i en_move, a2 the move's slot, a0 its record: his own: forward + fire (his high kick's input) the
; missile if armed, cooled down and the thrown object free (its launch at the fired picture's first update),
; else in close the headbutt (kept to its end: MK_MSL, MK_HB); in the air, back + fire the jumping knee.
mk_move:
	tst.w	(opt_gameplay).l
	beq.w	.r
	movem.l	d0/a1-a2,-(a7)
	lea	$20(a6),a1
	cmpa.l	a1,a2
	beq.b	.fl
	cmpi.w	#EM_FLYSPIN,(a2)		; the jump attack back: the straight one's record (the
	bne.w	.x				; knee; its own turns him)
	lea	(mv_jkick_o).l,a0
	tst.b	(turbo).l
	beq.w	.x
	lea	(mv_jkick_t).l,a0
	bra.w	.x
.fl:	bsr.w	mk_state			; (a1: the slot, a2: his state)
	cmpi.w	#EM_SPINKICK,(a1)
	beq.w	.sv
	cmpi.w	#EM_KICK,(a1)
	bne.w	.x
	move.w	2(a1),d0			; d0: 0 on its first update
	or.w	4(a1),d0
	bne.b	.on
	cmpi.w	#2,MK_STAGE(a2)			; armed: the missile
	bne.b	.hb
	clr.w	MK_STAGE(a2)
	tst.w	MK_COOL(a2)
	bne.b	.hb
	tst.w	(D_002366+6).w			; (the thrown object busy: a bottle, her lips)
	bne.b	.hb
	move.w	#MK_COOL_T,MK_COOL(a2)
	st	MK_MSL(a2)
	move.w	$a(a6),d0			; (its strength: the press's)
	move.b	d0,MK_STR(a2)
	jsr	(en_landed).l			; (a launch: no whiff, engine.i)
	bra.b	.on
.hb:	bsr.w	mk_close
	beq.b	.on
	move.b	#1,MK_HB(a2)
.on:	tst.b	MK_MSL(a2)
	beq.b	.nm
	cmpi.w	#1,2(a1)			; the fired picture: the missile away, once
	bne.b	.ms
	tst.b	MK_LN(a2)
	bne.b	.ms
	st	MK_LN(a2)
	bsr.w	mk_launch
.ms:	lea	mv_msl_o(pc),a0			; (by its strength: the lighter, the shorter its aim)
	moveq	#0,d0
	move.b	MK_STR(a2),d0
	mulu.w	#12,d0
	adda.w	d0,a0
	bra.b	.pick
.nm:	cmpi.b	#1,MK_HB(a2)
	bne.b	.x
	lea	mv_head_o(pc),a0
	bra.b	.pick
.sv:	move.w	2(a1),d0			; back + fire: in close, cornered, the shove (its first update), its
	or.w	4(a1),d0			; blow once, at its second step's first update
	bne.b	.so
	bsr.w	mk_close
	beq.b	.x
	bsr.w	mk_cornered
	beq.b	.x
	move.b	#2,MK_HB(a2)
.so:	cmpi.b	#2,MK_HB(a2)
	bne.b	.x
	cmpi.w	#1,2(a1)
	bne.b	.sr
	tst.b	MK_LN(a2)
	bne.b	.sr
	st	MK_LN(a2)
	bsr.w	mk_shove
.sr:	lea	mv_shove_o(pc),a0
.pick:	tst.b	(turbo).l			; (turbo: the record in ticks, MK_RT after it)
	beq.b	.x
	lea	MK_RT(a0),a0
.x:	movem.l	(a7)+,d0/a1-a2
.r:	rts

; a6 = Merkeva, a2 his state: the missile off his launcher (the thrown object, D_002366): its x at the muzzle,
; its bottom MK_MUZZ_Y up, aimed at the other's face as he stands (his stance's top less MK_FACE): MK_DY a
; pass to get there by the time it reaches him.
mk_launch:
	movem.l	d0-d3/a1/a5,-(a7)
	bsr.w	mk_other
	lea	(D_002366).w,a1
	jsr	(mk_smash).l			; (the thrown object taken since his aim began: pulverised,
	bne.w	.no				; mk_res.i; the knockdown's banner: no missile)
	move.l	a5,(fr_target).l
	move.b	#FR_MISSILE,(fr_kind).l
	move.w	(a6),d0
	moveq	#1,d1				; (its way: 1 right, 2 left)
	tst.w	$8(a6)
	bne.b	.l
	addq.w	#MK_MUZZ_R,d0
	bra.b	.x
.l:	moveq	#2,d1
	add.w	#MK_MUZZ_L,d0
.x:	move.w	d0,(a1)
	move.w	d1,$3e(a1)
	clr.w	$8(a1)
	clr.w	$10(a1)
	move.w	#$7fff,$6(a1)			; (alive till it hits or leaves: mk_fly)
	move.w	#PROP_FRAME+31,$4(a1)		; (no prop of that number: drawn by mk_post)
	move.w	$2(a6),d2			; its bottom: the muzzle's
	sub.w	#MK_MUZZ_Y,d2
	move.w	d2,$2(a1)
	lsl.w	#4,d2
	move.w	d2,MK_Y(a2)
	lea	(KWON_DIR+SLOT_TABLE+15*8).l,a0	; his face: his stance's top less MK_FACE
	cmpa.l	#D_002226,a5
	beq.b	.k
	lea	(ENEMY_DIR+SLOT_TABLE+15*8).l,a0
.k:	move.w	$2(a5),d3
	sub.w	4(a0),d3
	add.w	#MK_FACE,d3
	lsl.w	#4,d3
	sub.w	d2,d3				; d3: the rise, 1/16 px
	move.w	(a5),d0				; passes till it reaches him (his x: near enough)
	sub.w	(a1),d0
	bpl.b	.p
	neg.w	d0
.p:	ext.l	d0
	divu.w	#MK_SPEED,d0
	tst.w	d0
	bne.b	.d
	moveq	#1,d0
.d:	ext.l	d3
	divs.w	d0,d3
	move.w	d3,MK_DY(a2)
.no:	movem.l	(a7)+,d0-d3/a1/a5
	rts

; slots.i fr_fly (spec.i fs_fly: his kind, FR_MISSILE), a1 = the thrown object, a6 = Merkeva: a pass of his
; missile: MK_SPEED along, MK_DY towards his face; off the arena gone; on the other's body (falling, lying,
; celebrating: over him) blocked as a bottle (blocks.i bk_bottle: gone), or a hit.
mk_fly:
	movem.l	d0-d7/a0-a6,-(a7)
	cmpi.b	#FR_MISSILE,(fr_kind).l
	bne.w	.r
	bsr.w	mk_state
	moveq	#MK_SPEED,d1
	cmpi.w	#1,$3e(a1)
	beq.b	.m
	neg.w	d1
.m:	add.w	d1,(a1)
	addq.w	#1,$10(a1)
	move.w	(a1),d0
	cmp.w	#-6,d0
	blt.w	.gone
	cmp.w	(arena_w).l,d0
	bge.w	.gone
	move.w	MK_DY(a2),d0
	add.w	d0,MK_Y(a2)
	move.w	MK_Y(a2),d0
	asr.w	#4,d0
	move.w	d0,$2(a1)
	movea.l	(fr_target).l,a5
	move.w	$3c(a5),d0
	or.w	$40(a5),d0
	or.w	$42(a5),d0
	bne.w	.r
	lea	(bx_a).l,a3			; its box: its nose's half, 10 rows
	move.w	(a1),d0
	lsl.w	#3,d0
	moveq	#24,d1
	cmpi.w	#1,$3e(a1)
	beq.b	.bx
	moveq	#0,d1
.bx:	add.w	d1,d0
	move.w	d0,(a3)
	add.w	#24,d0
	move.w	d0,2(a3)
	move.w	$2(a1),d0
	sub.w	#12,d0
	move.w	d0,4(a3)
	add.w	#10,d0
	move.w	d0,6(a3)
	movea.l	a5,a2				; (bx_on_body: a2 the body's fighter)
	move.l	a1,-(a7)
	jsr	(fly_body).l			; (bx_on_body, but Miguel's dodge: fight_res.i)
	movem.l	(a7)+,a1			; (movem keeps the flags)
	beq.w	.r
	clr.w	$6(a1)				; a hit: gone
	bsr.w	mk_state
	move.w	(a1),d0				; BOOM! there (its middle on the nose)
	lsl.w	#3,d0
	cmpi.w	#1,$3e(a1)
	bne.b	.bl
	add.w	#24,d0
	bra.b	.bb
.bl:	sub.w	#16,d0
.bb:	move.w	d0,MK_BX(a2)
	move.w	$2(a1),d0
	sub.w	#20,d0
	move.w	d0,MK_BY(a2)
	jsr	(bk_bottle).l			; blocked (blocks.i): its chip; its push as a block's
	beq.b	.hit				; (mk_bpush); no BOOM!
	bsr.w	mk_bpush
	bra.b	.r
.hit:
	move.b	#MK_BOOM_T,MK_BOOM(a2)
	bsr.w	mk_damage
	moveq	#SX_OWN+1,d0			; the boom (his own sound 1), after the damage: in place
	cmpa.l	#D_002226,a6			; of its hit's sound (sfx.i: the same priority; user)
	beq.b	.sd
	addq.w	#SX_OWN_N,d0
.sd:	jsr	(sx_play).l
	cmpi.b	#2,MK_STR(a2)			; strong: down (spec.i), unless his last point
	bne.b	.r
	tst.w	$3c(a5)
	bne.b	.r
	moveq	#2,d0
	jsr	(fs_down_go).l
	bra.b	.r
.gone:	clr.w	$6(a1)
.r:	movem.l	(a7)+,d0-d7/a0-a6
	rts

; a6 = Merkeva, a5 the other: a blow of his by code (damage.i, as Igor's throw: igor.i ig_damage): d5 the move
; whose points it deals (0: none), d6 the one whose push (push_set; d4.b: under bk_now, a block's), d7 its
; strength
mk_blow:
	movem.l	d0-d7/a0-a6,-(a7)
	clr.w	$4a(a6)
	clr.w	($464).l
	cmpa.l	#D_002226,a6
	beq.b	.k
	move.w	#2,($464).l
.k:	move.w	$20(a6),-(a7)
	move.w	$a(a6),-(a7)
	move.w	d7,$a(a6)
	tst.w	d5
	beq.b	.p
	move.w	d5,$20(a6)
	moveq	#1,d0
	jsr	(damage).l
.p:	move.w	d6,$20(a6)
	move.b	d4,(bk_now).l
	jsr	(push_set).l
	sf	(bk_now).l
	move.w	(a7)+,$a(a6)
	move.w	(a7)+,$20(a6)
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; a6 = Merkeva, a5 the other, a2 his state: the missile's hit: Brutus's charge's points by its press, its push
; (doubled: mk_push); blocked (blocks.i bk_bottle: its chip, the block picture: mk_bpush), its push as a
; blocked blow's (blocks.i bk_land: push_set under bk_now, halved), the block picture kept (push_set's bk_hit
; clears it)
mk_damage:
	movem.l	d0-d1/d4-d7/a0/a3,-(a7)
	moveq	#EM_CHARGE,d5
	moveq	#0,d4
	bra.b	mk_dbp
mk_bpush:
	movem.l	d0-d1/d4-d7/a0/a3,-(a7)
	moveq	#0,d5
	st	d4
mk_dbp:	moveq	#EM_CHARGE,d6
	moveq	#0,d7
	move.b	MK_STR(a2),d7
	lea	(bk_pic).l,a3
	lea	(push_left).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.s
	addq.l	#2,a3
	addq.l	#2,a0
.s:	move.w	(a3),-(a7)
	bsr.w	mk_blow
	move.w	(a7)+,d7
	tst.b	d4
	beq.b	.r
	lsr.w	(a0)
	move.w	d7,(a3)
	move.w	d7,$4(a5)
.r:	bsr.b	mk_reel
	movem.l	(a7)+,d0-d1/d4-d7/a0/a3
	rts

; a5 = the other, pushed by a blow of his: his stun (his reel, or his block held) at least the push's length at
; its rate (damage.i push_do spreads it over the blow's stun, at most 3 walk steps an update, the rest lost:
; the shove moved him 32 px; user: far)
mk_reel:					; (d0-d1/a0 its callers')
	lea	(push_left).l,a0		; (push_rate 4 bytes on: engine.i)
	cmpa.l	#D_002226,a5
	beq.b	.s
	addq.l	#2,a0
.s:	move.w	4(a0),d1
	beq.b	.r
	moveq	#0,d0
	move.w	(a0),d0
	add.w	d1,d0
	subq.w	#1,d0
	divu.w	d1,d0
	cmp.w	$3e(a5),d0
	bls.b	.r
	move.w	d0,$3e(a5)
.r:	rts

; a6 = Merkeva, a2 his state: the shove's blow (user 2026-11-07: off one who corners him, far enough for a
; missile), if still in close and the other on his feet: a punch's points by the press, Brutus's charge's push
; doubled (mk_push), unblockable (a shove: as Igor's throw)
mk_shove:
	movem.l	d0-d1/d4-d7/a0/a5,-(a7)
	bsr.w	mk_other
	bsr.w	mk_close
	beq.b	.r
	move.w	$3c(a5),d0
	or.w	$40(a5),d0
	bne.b	.r
	jsr	(en_landed).l			; (no whiff, engine.i)
	moveq	#EM_PUNCH,d5
	moveq	#EM_CHARGE,d6
	move.w	$a(a6),d7
	moveq	#0,d4
	bsr.w	mk_blow
	bsr.b	mk_reel
.r:	movem.l	(a7)+,d0-d1/d4-d7/a0/a5
	rts

; damage.i push_do (spec.i fs_push), d0 the blow's push (walk steps), d4 its move: the charge's (his none:
; the shove's, the missile's; user 2026-11-07: both tuned up) doubled
mk_push:
	cmp.w	#EM_CHARGE,d4
	bne.b	.r
	add.w	d0,d0
.r:	rts

; a6 = Merkeva: ne if his back is within MK_CORNER px of the wall (engine.i en_limits, as ai.i ai_cornered;
; his side by his facing)
MK_CORNER	equ	24
mk_cornered:
	movem.l	d0-d4,-(a7)
	move.w	($45e).l,d4
	move.w	$8(a6),($45e).l			; (en_limits: $45E = a6 right of the other)
	jsr	(en_limits).l			; d1 = lo, d2 = hi (1/16 px)
	move.w	d4,($45e).l
	move.w	$4c(a6),d3			; his x (1/16 px)
	tst.b	(turbo).l
	bne.b	.t
	move.w	(a6),d3
	lsl.w	#7,d3
.t:	tst.w	$8(a6)
	bne.b	.rt
	sub.w	d1,d3				; px - lo
	bra.b	.c
.rt:	sub.w	d3,d2				; hi - px
	move.w	d2,d3
.c:	cmp.w	#MK_CORNER*16,d3
	sle	d0
	tst.b	d0
	movem.l	(a7)+,d0-d4			; (movem keeps the flags)
	rts

; a6 = Merkeva: ne if his headbutt would land from here (frame 17's boxes on the other's body: engine.i
; bx_touching)
mk_close:
	movem.l	d0-d7/a0-a6,-(a7)
	bsr.w	mk_other
	move.w	$4(a6),d7
	move.w	#$11,$4(a6)
	jsr	(bx_touching).l
	sne	d0
	move.w	d7,$4(a6)
	tst.b	d0
	movem.l	(a7)+,d0-d7/a0-a6		; (movem keeps the flags)
	rts

; pack.i draw_frame_new, a6 a fighter just drawn (spec.i fs_post): Merkeva's missile in flight (its two
; pictures in turn, as it faces) and BOOM! where it hit (MK_BOOM's time), as Hans's cloud (hans.i hn_post):
; his pictures, drawn after him.
mk_post:
	movem.l	d0-d7/a0-a6,-(a7)
	cmpa.l	#D_002226,a6
	beq.b	.k
	cmpa.l	#D_002276,a6
	bne.w	.r
.k:	jsr	(en_char).l
	cmp.w	#CHAR_MERKEVA_,d0
	bne.w	.r
	bsr.w	mk_state
	lea	(KWON_DIR).l,a3
	move.l	(slot_mofs).l,d6
	cmpa.l	#D_002226,a6
	beq.b	.s
	lea	(ENEMY_DIR).l,a3
	move.l	(slot_mofs+4).l,d6
.s:	lea	(D_002366).w,a1			; the missile: his, flying
	tst.w	$6(a1)
	beq.w	.boom
	cmpi.b	#FR_MISSILE,(fr_kind).l
	bne.w	.boom
	cmpa.l	(fr_target).l,a6
	beq.w	.boom
	moveq	#0,d4				; d4: the source's offset in its block (bytes)
	moveq	#MK_FRAME_A,d0
	btst	#0,$11(a1)			; (its flame: the passes in turn)
	beq.b	.fa
	moveq	#MK_FRAME_B,d0
.fa:	lea	mk_ent(pc),a5			; (its entry: W 3 words, 14 rows)
	move.w	#3,2(a5)
	move.w	#14,4(a5)
	move.w	d0,d1
	lsl.w	#3,d1
	lea	SLOT_TABLE(a3),a4		; (128 on: past an index's reach)
	adda.w	d1,a4
	tst.w	4(a4)
	beq.w	.boom
	lsl.w	#2,d0
	movea.l	(a3,d0.w),a0			; its block
	cmpi.w	#1,$3e(a1)			; flying left: its mirror (frame 19's: the missile at its
	beq.b	.src				; right, a word in)
	adda.l	d6,a0
	cmpi.w	#4*MK_FRAME_B,d0
	bne.b	.src
	moveq	#2,d4
.src:	move.w	(a1),d1				; its place: x (8-px units, its left), its bottom
	lsl.w	#3,d1
	move.w	$2(a1),d2
	sub.w	#13,d2
	bsr.w	mk_blit
.boom:	tst.b	MK_BOOM(a2)			; BOOM!: frame 19's rows 14-27, as drawn (no mirror)
	beq.b	.r
	lea	(SLOT_TABLE+MK_FRAME_B*8)(a3),a4
	tst.w	4(a4)
	beq.b	.r
	lea	mk_ent(pc),a5
	move.w	#4,2(a5)
	move.w	#14,4(a5)
	movea.l	MK_FRAME_B*4(a3),a0
	move.w	2(a4),d4			; (14 rows in: W words x 2 x 14)
	mulu.w	#2*14,d4
	move.w	MK_BX(a2),d1
	sub.w	#32,d1
	move.w	MK_BY(a2),d2
	bsr.w	mk_blit
.r:	movem.l	(a7)+,d0-d7/a0-a6
	rts

; a0 = a block of his (its entry a4: W, H for its layout), d4 = the part's offset in it (bytes), a5 = the
; part's entry (W, H), d1, d2 = its place (px, the world's: left, top): drawn (bob_blit_packed: clipped
; to the screen; the camera, the shake and the stage's rows, as the fighters')
mk_blit:
	movem.l	d0-d7/a0-a6,-(a7)
	sub.w	(view_x).l,d1
	move.w	d1,(bob_x).l
	sub.w	(view_y).l,d2
	move.w	d2,(bob_y).l
	jsr	(stage_dy).l
	sub.w	d0,(bob_y).l
	move.w	2(a4),d0			; the block's layout: its rows' stride, its planes
	add.w	d0,d0
	move.w	d0,(src_stride).l
	mulu.w	4(a4),d0
	move.l	d0,(src_plane).l
	lsl.l	#2,d0
	move.l	d0,(src_mask).l
	lea	(a0,d4.l),a1
	jsr	(bob_blit_packed).l
	movem.l	(a7)+,d0-d7/a0-a6
	rts
mk_ent:		dc.w	0,0,0,0			; (a part's entry for bob_blit_packed: W at +2, H at +4)

; ai.i ai_lands (d0 the attack, d1 the stance, d2 the distance; a6 me, the AI's): forward + fire my headbutt
; in close, my missile out of my high kick's reach (mk_ai_kick); back + fire in close my shove: ne, decided
; (ai_flag set, d3 ticks); else eq (ai.i's own: my high kick, my spin kick).
mk_ai_lands:
	tst.w	(opt_gameplay).l
	beq.b	.eq
	move.l	d0,-(a7)
	cmp.w	#EM_SPINKICK,d0
	beq.b	.sv
	cmp.w	#EM_KICK,d0
	bne.b	.no
	bsr.b	mk_ai_kick
	tst.w	d0
	bra.b	.d
.sv:	bsr.b	mk_ai_kick			; back + fire in close (the headbutt's reach), cornered:
	cmp.w	#1,d0				; the shove, after its step in
	bne.b	.no
	bsr.w	mk_cornered
	beq.b	.no
	moveq	#2,d3
	moveq	#1,d0
	bra.b	.d
.no:	moveq	#0,d0
.d:	movem.l	(a7)+,d0			; (movem keeps the flags)
	beq.b	.eq
	st	(ai_flag).l
	andi.b	#$fb,ccr			; (ne)
	rts
.eq:	ori.b	#4,ccr				; (eq)
	rts

; a6 me, d1 the stance, d2 the distance: d0 = what forward + fire is from here, d3 its ticks to the hit:
; 1 my headbutt (frame 17's reach, ai_iv's $11), 2 my missile (not where my high kick lands, ai_iv's $A: at
; a standing one from MK_AI_NEAR + 16 px a read of the press on (ai_rd: light 80, medium 128, strong 160 px;
; strong ones from 80 px were hit in their aim, 12% of what he took), cooled down, the thrown object free;
; its ticks MK_AI_T, the motion's: its aim and flight not counted, a blow from afar no risk as one in reach;
; counted, it was scored the least and seldom fired: model 44%; user 2026-11-07, top tier), else 0 (ai.i's:
; my high kick, or nothing). (The model: ai.py Know.mk_lands.)
MK_AI_T		equ	2
MK_AI_NEAR	equ	64
mk_ai_kick:
	movem.l	d1-d2/a0-a2,-(a7)
	lea	(ai_iv).l,a0			; by frame index and stance: lo, hi
	moveq	#5*2,d0				; ($11's: the headbutt's)
	add.w	d1,d0
	lsl.w	#2,d0
	lea	(a0,d0.w),a1
	cmpi.w	#AI_NONE,(a1)
	beq.b	.k
	cmp.w	2(a1),d2
	bgt.b	.k
	moveq	#0,d3				; it lands (nearer: they push apart first)
	cmp.w	(a1),d2
	bge.b	.h
	moveq	#2,d3
.h:	moveq	#1,d0
	bra.b	.r
.k:	move.w	d1,d0				; ($A's: the high kick's, index 1)
	addq.w	#1*2,d0
	lsl.w	#2,d0
	lea	(a0,d0.w),a1
	cmpi.w	#AI_NONE,(a1)
	beq.b	.m
	cmp.w	2(a1),d2
	ble.b	.no
.m:	tst.w	d1				; the missile: at a standing one, not from near (the
	bne.b	.no				; longer the press, the farther: his aim's exposure)
	move.w	(ai_rd).l,d0
	lsl.w	#4,d0
	add.w	#MK_AI_NEAR,d0
	cmp.w	d0,d2
	blt.b	.no
	bsr.w	mk_state
	tst.w	MK_COOL(a2)
	bne.b	.no
	tst.w	(D_002366+6).w
	bne.b	.no
	moveq	#MK_AI_T,d3
	moveq	#2,d0
	bra.b	.r
.no:	moveq	#0,d0
.r:	movem.l	(a7)+,d1-d2/a0-a2
	rts

; ai.i ai_plan_make (ai_fz.i ai_fz_plan, spec.i fs_aiplan; a6 me), d6 = the option, d5 = its strength:
; forward + fire my missile (mk_ai_kick, again at this strength's distance, as ai_attack_options took it) is
; the motion (down, then forward: mk_update), then the press with forward held: ne, made; else eq (the
; model: ai.py AI.attack_plan).
mk_ai_plan:
	movem.l	d0-d3,-(a7)
	tst.w	(opt_gameplay).l
	beq.b	.eq
	cmp.w	#EM_KICK,d6
	bne.b	.eq
	move.w	d5,d0
	jsr	(ai_reads).l			; (as ai_attack_options: its reads, its distance)
	move.w	d0,(ai_rd).l
	move.w	(ai_dist).l,d2
	cmp.w	#1,d0
	beq.b	.e
	cmp.w	(ai_touch).l,d2
	bge.b	.e
	move.w	(ai_touch).l,d2
.e:	move.w	(ai_stance).l,d1
	bsr.w	mk_ai_kick
	cmp.w	#2,d0
	bne.b	.eq
	moveq	#4,d0				; down,
	moveq	#0,d1
	jsr	(ai_step).l
	move.w	(ai_fwd).l,d0			; forward,
	jsr	(ai_step).l
	move.w	d0,d1				; the press with forward held
	jsr	(ai_press).l
	movem.l	(a7)+,d0-d3
	andi.b	#$fb,ccr			; (ne)
	rts
.eq:	movem.l	(a7)+,d0-d3
	ori.b	#4,ccr				; (eq)
	rts

; His moves' records (engine.i: steps, recovery, flags; per step frame, ticks, flags), passes then (MK_RT on)
; ticks: the missile by its press's strength, light to strong (aiming \3, \4, \5: the lighter the
; shorter, user; fired \6: slow; his recovery \2), the headbutt (\1, kept \2), the shove (the block's
; picture rushing in \1, kept \2, his recovery \2).
mk_moves	macro
mv_msl\7:	dc.b	2,\2,1<<EN_CLEARJ,0,	$14,\3,0,0,	$15,\6,0,0
	dc.b	2,\2,1<<EN_CLEARJ,0,	$14,\4,0,0,	$15,\6,0,0
	dc.b	2,\2,1<<EN_CLEARJ,0,	$14,\5,0,0,	$15,\6,0,0
mv_head\7:	dc.b	2,\1,1<<EN_CLEARJ,0,	$11,\1,0,0,	EN_KEEP,\2,0,0
mv_shove\7:	dc.b	2,\2,1<<EN_CLEARJ,0,	$12,\1,1<<EN_RUSH,0,	EN_KEEP,\2,0,0
	endm
	mk_moves	1,2,2,3,4,3,_o
MK_RT	equ	*-mv_msl_o
	mk_moves	2,3,3,5,7,5,_t
	even
