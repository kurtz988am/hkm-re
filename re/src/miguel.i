; miguel.i - Miguel's own (user 2026-11-08: a matador whose cape is a picture of its own; AV builds). His
; slot (spec.i: the common layout, fs_*: assembled by build.py for SPEC_A and SPEC_B). His pictures have no
; cape (content/frames.txt [MIGUEL]): while he holds it, mg_post draws it at his hand after his picture,
; each picture's own (frames 17, 24-30: cut from Tiertex's, body + cape his original), at its place
; (the table mg_capes: from the picture's left edge, its bottom row up; mirrored with him); the crouching
; thrust and the sweep lay it on the floor behind him (frame 31's rows MG_P_FLOOR on, unmirrored). His
; standing block with the cape held is his dodge (frame 20, a veronica): frames 18 and 20 swapped in his
; table while he holds it (mg_swap), so that blocks.i and guard.i show it as frame 18; without it, his
; sword parry. A new round (the knockdowns left, $434, changed): the cape back in his hand.
; The throw (GAMEPLAY ENHANCED; model/content.py mg_*): down, then forward (fresh presses, each within the
; window, as Merkeva's missile's: mg_update), then forward + fire (down + forward + fire too), the cape held
; and the thrown object free: frame 21, the cape away at its second step (mg_launch: fr_kind FR_CAPE, flown
; by mg_fly MG_SPEED a pass at the other's head, drawn by mg_post: frame 31's top rows). On his body:
; blocked (on his feet and free, back held, not up; not Shepski), it drops before his feet; else over his
; head, blinding him (anyone's daze, spec.i fs_daze, MG_BLIND updates: no input, his stance or his crouch;
; fs_kissed MG_KF: drawn through mg_draw, turned about his middle at random every MG_TURN updates, the cape
; over his head after his picture). Past him by MG_PAST px, or at the arena's edge: on the floor there. A
; blow of Miguel's on the blinded one takes it back (his sword: mg_push; on his back, a point more); his
; blinding over, it drops MG_ASIDE px before him. On the floor, walking over it picks it up (MG_PICK px
; from his middle); knocked down, he drops it.

	include	"miguel_h.i"

MG_FACE		equ	16			; its bottom under the other's stance's top (px): his head (24 caught Sagan's run;
						; Shepski standing, walking still caught: user 2026-11-09)
MG_PAST		equ	24			; px past his middle: it drops (ducked, jumped, missed)
MG_FRONT	equ	28			; px before his middle: blocked, it drops there
MG_ASIDE	equ	48			; px before his middle: his blinding over (out of his low reach)
MG_PICK		equ	16			; px from Miguel's middle to its: picked up
MG_BLIND	equ	25			; updates blinded (~1.5 s: a player's to use, user 2026-11-09)
MG_TURN_T	equ	5			; updates between his turns
MG_LURE_RUN	equ	20			; Brutus after the cape: updates running at most (2 walk steps each)
MG_LURE_GORE	equ	6			; ... goring it

	dc.w	CHAR_MIGUEL_			; his slot (spec.i: the common layout, FSX_*)
	bra.w	mg_update
	bra.w	mg_move
	bra.w	mg_push
	dc.w	$b040,$4e75			; (hit)
	bra.w	mg_draw
	dc.w	$b040,$4e75			; (recoil)
	bra.w	mg_post_s
	bra.w	mg_ai_lands_s
	bra.w	mg_special
	bra.w	mg_fly
	bra.w	mg_ai_plan_s

; a6 = Miguel: a5 = the other
mg_other:
	lea	(D_002226).l,a5
	cmpa.l	a5,a6
	bne.b	.r
	lea	(D_002276).l,a5
.r:	rts

; a6 = a fighter: ne if hit, falling, lying, dazed or down (spec.i)
mg_busy:
	movem.l	d0/a0,-(a7)
	move.w	$3e(a6),d0
	or.w	$3c(a6),d0
	or.w	$40(a6),d0
	lea	(hg_daze).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.d
	addq.l	#2,a0
.d:	or.w	(a0),d0
	move.l	a6,-(a7)
	jsr	(fs_dslot).l
	movea.l	(a7)+,a6
	or.w	(a0),d0
	tst.w	d0
	movem.l	(a7)+,d0/a0			; (movem keeps the flags)
	rts

; engine.i engine_fighter, every update of a6: anyone's daze first (spec.i fs_daze: ne, the update done);
; a new round: the cape in his hand; then (GAMEPLAY ENHANCED) the cape: dropped when he is down, picked up,
; off the blinded one's head when his daze is over, his turns; the throw's motion; his table's block
; pictures as the cape is (mg_swap): eq.
mg_update:
	bsr.w	mg_cancel
	jsr	(fs_daze).l
	beq.b	.free
	rts
.free:	movem.l	d0-d3/a0/a2/a5,-(a7)
	jsr	(mg_state).l
	move.l	($434).l,d0			; (both sides' knockdowns left)
	cmp.l	MG_ROUND(a2),d0
	beq.b	.go
	move.l	d0,MG_ROUND(a2)
	clr.b	MG_CAPE(a2)			; (MG_HELD)
.go:	cmpi.w	#9,$4(a6)			; his win (Tiertex's, the cape in hand): his own off the
	bne.b	.gp				; floor (user 2026-11-09: two capes)
	cmpi.b	#MG_FLOOR,MG_CAPE(a2)
	bne.b	.gp
	clr.b	MG_CAPE(a2)
.gp:	tst.w	(opt_gameplay).l
	beq.w	.sw
	bsr.w	mg_vault
	tst.w	$20(a6)				; no move: the next one his own
	bne.b	.mv
	sf	MG_THR(a2)
	sf	MG_LN(a2)
.mv:	move.b	MG_CAPE(a2),d0
	bne.b	.nh
	move.w	$3c(a6),d1			; held: falling or lying, dropped where he is
	or.w	$40(a6),d1
	move.l	a6,-(a7)
	jsr	(fs_dslot).l
	movea.l	(a7)+,a6
	or.w	(a0),d1
	beq.w	.m
	jsr	(mg_mid).l
	bra.w	.drop
.nh:	cmp.b	#MG_FLOOR,d0
	bne.b	.nf
	cmpi.w	#EN_FLOOR,$2(a6)		; on the floor: walked over, on his feet, picked up
	bne.w	.m
	bsr.w	mg_busy
	bne.w	.m
	jsr	(mg_mid).l
	sub.w	MG_CX(a2),d0
	bpl.b	.pp
	neg.w	d0
.pp:	cmp.w	#MG_PICK,d0
	bhi.w	.m
	clr.b	MG_CAPE(a2)
	bra.w	.m
.nf:	cmp.b	#MG_LURE,d0
	bne.b	.nl
	bsr.w	mg_lure
	bra.w	.m
.nl:	cmp.b	#MG_GHOST,d0			; Merkeva's missile on its way to it (mk_res.i)
	bne.b	.ng
	jsr	(mg_ghost).l
	bra.w	.m
.ng:	cmp.b	#MG_HEAD,d0
	bne.w	.m
	bsr.w	mg_other			; over his head: his daze over, it drops aside
	lea	(hg_daze).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.hd
	addq.l	#2,a0
.hd:	tst.w	(a0)
	bne.b	.tn
	move.l	a6,-(a7)
	movea.l	a5,a6
	jsr	(mg_mid).l
	movea.l	(a7)+,a6
	move.w	d0,d1
	jsr	(mg_mid).l
	moveq	#MG_ASIDE,d2
	bsr.w	mg_before
	bra.b	.drop
.tn:	subq.b	#1,MG_TT(a2)			; his turns, at random
	bhi.b	.m
	move.b	#MG_TURN_T,MG_TT(a2)
	movem.l	d1-d7/a0-a6,-(a7)
	jsr	(L_0015d4).l			; (the game's random numbers)
	movem.l	(a7)+,d1-d7/a0-a6
	andi.b	#1,d0
	move.b	d0,MG_TURN(a2)
	bra.b	.m
.drop:	move.w	d0,MG_CX(a2)			; d0: where (px)
	move.b	#MG_FLOOR,MG_CAPE(a2)
.m:	jsr	(ai_mk_fetch).l			; (the AI's: to his cape, mg_ai.i mg_ai_fetch; not under
						; Merkeva's fire: fight_res.i)
	moveq	#0,d1				; the motion: d1 down (bit 2), forward (bit 0) held now
	btst	#2,$7(a6)
	beq.b	.nd
	bset	#2,d1
.nd:	moveq	#0,d0				; forward: right facing right, else left
	tst.w	$8(a6)
	beq.b	.fr
	moveq	#1,d0
.fr:	btst	d0,$7(a6)
	beq.b	.nfw
	bset	#0,d1
.nfw:	move.b	MG_PREV(a2),d2
	move.b	d1,MG_PREV(a2)
	not.b	d2
	and.b	d1,d2				; d2: pressed now
	move.w	MG_STAGE(a2),d0
	beq.b	.s0
	cmp.w	#1,d0
	beq.b	.s1
	bra.b	.age				; (2: armed, mg_move)
.s0:	btst	#2,d2
	beq.b	.sw
	move.w	#1,MG_STAGE(a2)
	bra.b	.win
.s1:	btst	#0,d2
	beq.b	.age
	move.w	#2,MG_STAGE(a2)
.win:	move.w	(tm_rise).l,d3			; (the window: 2 tm_rise + tm_1, ~0.9 s)
	add.w	d3,d3
	add.w	(tm_1).l,d3
	move.w	d3,MG_TIME(a2)
	bra.b	.sw
.age:	subq.w	#1,MG_TIME(a2)
	bhi.b	.sw
	clr.w	MG_STAGE(a2)
.sw:	jsr	(mg_swap).l
	movem.l	(a7)+,d0-d3/a0/a2/a5
	cmp.w	d0,d0				; (eq)
	rts

; mg_update, a2 his state: the vault (user 2026-11-08: harmless; model mg_update): for his cape on the floor past
; the other (user 2026-11-09: else it cut his jump-ins), in a forward jump with no attack of it, the other on
; his feet touching him (their middles MG_VTOUCH px apart at most), he springs off him: his
; arc taken back to its rising place at his height (up to its top again), no attack after it, and passing
; over him (engine.i bx_cross: mg_vpass) till he lands; once a jump. Landed or hit: over.
mg_vault:
	movem.l	d0-d2/a0-a1/a5,-(a7)
	cmpi.w	#EN_FLOOR,$2(a6)
	beq.w	.off
	move.w	$3e(a6),d0
	or.w	$3c(a6),d0
	bne.w	.off
	tst.b	MG_VLT(a2)
	bne.w	.r
	tst.w	$2a(a6)				; (a jump attack: it lands or is pushed, as ever)
	bne.w	.r
	moveq	#1,d0				; forward: right facing right, else left
	tst.w	$8(a6)
	beq.b	.fw
	moveq	#2,d0
.fw:	cmp.w	$1c(a6),d0
	bne.w	.r
	bsr.w	mg_other
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.w	.r
	move.w	$3c(a5),d0
	or.w	$40(a5),d0
	bne.w	.r
	jsr	(mg_mid).l
	move.w	d0,d1
	move.l	a6,-(a7)
	movea.l	a5,a6
	jsr	(mg_mid).l
	movea.l	(a7)+,a6
	cmpi.b	#MG_FLOOR,MG_CAPE(a2)		; (only for his cape on the floor past him)
	bne.b	.r
	move.w	MG_CX(a2),d2
	cmp.w	d1,d0				; (d0: his middle, d1: Miguel's)
	bcs.b	.ol
	cmp.w	d0,d2				; he is right of Miguel: the cape further right
	bls.b	.r
	bra.b	.ok
.ol:	cmp.w	d0,d2				; left: the cape further left
	bcc.b	.r
.ok:	sub.w	d1,d0
	bpl.b	.p
	neg.w	d0
.p:	cmp.w	#MG_VTOUCH,d0
	bhi.b	.r
	jsr	(en_jtab).l			; (the remaster's arcs only: turbo, GAMEPLAY ENHANCED)
	beq.b	.r
	movea.l	4(a0),a1			; the forward arc: its rising place at his height
	moveq	#0,d1
	move.b	11(a0),d1			; (its updates up)
	subq.w	#1,d1
	move.w	#EN_FLOOR,d2
	sub.w	$2(a6),d2
	moveq	#0,d0
.k:	cmp.w	d1,d0
	bcc.b	.got
	cmp.b	(a1,d0.w),d2
	bls.b	.got
	addq.w	#1,d0
	bra.b	.k
.got:	move.w	d0,$4e(a6)
	sub.w	d0,d1
	move.w	d1,$1a(a6)			; (going up again to its top)
	move.w	#1,$34(a6)			; (no attack after it)
	st	MG_VLT(a2)
	bra.b	.r
.off:	sf	MG_VLT(a2)
.r:	movem.l	(a7)+,d0-d2/a0-a1/a5
	rts

; mg_update, a2 his state, the cape a lure: Brutus (his daze, mg_fly) turned away running after it, 2 walk steps
; an update (MG_LURE_RUN at most), then goring it (MG_LURE_GORE), then flinging it back over himself before
; him (MG_FRONT); his daze over before (a blow): left where it lies
mg_lure:
	movem.l	d0-d2/a0/a5-a6,-(a7)
	bsr.w	mg_other
	lea	(hg_daze).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.d
	addq.l	#2,a0
.d:	tst.w	(a0)
	beq.b	.left
	jsr	(mg_mid).l			; d1: Miguel's middle
	move.w	d0,d1
	movea.l	a5,a6
	jsr	(mg_mid).l			; d0: Brutus's
	cmpi.b	#1,MG_LP(a2)
	bne.b	.gore
	st	MG_TURN(a2)			; (turned away, drawn so: mg_draw)
	move.w	MG_CX(a2),d2
	sub.w	d0,d2
	bpl.b	.rt
	neg.w	d2
	cmp.w	#8,d2
	bls.b	.at
	jsr	(en_left).l
	jsr	(en_left).l
	bra.b	.run
.rt:	cmp.w	#8,d2
	bls.b	.at
	jsr	(en_right).l
	jsr	(en_right).l
.run:	subq.b	#1,MG_LT(a2)
	bne.b	.r
.at:	move.b	#2,MG_LP(a2)			; at it: goring it
	move.b	#MG_LURE_GORE,MG_LT(a2)
	bra.b	.r
.gore:	subq.b	#1,MG_LT(a2)
	bne.b	.r
	exg	d0,d1				; flung back before him
	moveq	#MG_FRONT,d2
	bsr.w	mg_before
	move.w	d0,MG_CX(a2)
	clr.w	(a0)				; (his daze, its picture over)
	jsr	(fs_kflag).l
	sf	(a0)
.left:	move.b	#MG_FLOOR,MG_CAPE(a2)
	sf	MG_LP(a2)
	sf	MG_TURN(a2)
.r:	movem.l	(a7)+,d0-d2/a0/a5-a6
	rts

; d0 = Miguel's middle, d1 = the other's, d2 = px: d0 = d2 px before the other's middle, on Miguel's side
mg_before:
	cmp.w	d1,d0
	bcc.b	.r
	neg.w	d2
.r:	add.w	d1,d2
	move.w	d2,d0
	rts

; mg_update, first: hit, dazed or down, the motion lost; the throw not yet away, its move over
mg_cancel:
	move.l	a2,-(a7)
	jsr	(mg_state).l
	bsr.w	mg_busy
	beq.b	.r
	clr.w	MG_STAGE(a2)
	tst.b	MG_THR(a2)
	beq.b	.r
	tst.b	MG_LN(a2)
	bne.b	.r
	sf	MG_THR(a2)
	clr.l	$20(a6)				; (his move and its step over)
	clr.w	$24(a6)
.r:	movea.l	(a7)+,a2
	rts

; engine.i en_special, d4 the move about to start: down + forward + fire (his sweep) armed: his high kick's
; (mg_move then throws)
mg_special:
	cmp.w	#EM_SWEEP,d4
	bne.b	.r
	tst.w	(opt_gameplay).l
	beq.b	.r
	move.l	a2,-(a7)
	jsr	(mg_state).l
	cmpi.w	#2,MG_STAGE(a2)
	bne.b	.x
	moveq	#EM_KICK,d4
.x:	movea.l	(a7)+,a2
.r:	rts

; engine.i en_move, a2 the move's slot, a0 its record: forward + fire (his lunge's input) armed, the cape
; held and the thrown object free: the throw (frame 21; the cape away at its second step's first update)
mg_move:
	tst.w	(opt_gameplay).l
	beq.w	.r
	movem.l	d0/a1-a2,-(a7)
	lea	$20(a6),a1
	cmpa.l	a1,a2
	bne.b	.x
	jsr	(mg_state).l			; (a1: the slot, a2: his state)
	cmpi.w	#EM_KICK,(a1)
	bne.b	.x
	move.w	2(a1),d0			; d0: 0 on its first update
	or.w	4(a1),d0
	bne.b	.on
	cmpi.w	#2,MG_STAGE(a2)
	bne.b	.on				; (en_move runs more than once a start: then MG_THR's; else
	clr.w	MG_STAGE(a2)			; the lunge's record, its blow: user 2026-11-09)
	tst.b	MG_CAPE(a2)
	bne.b	.x
	tst.w	(D_002366+6).l			; (the thrown object busy)
	bne.b	.x
	st	MG_THR(a2)
	sf	MG_LN(a2)
	jsr	(en_landed).l			; (a throw: no whiff, engine.i)
.on:	tst.b	MG_THR(a2)
	beq.b	.x
	cmpi.w	#1,2(a1)			; its second step: the cape away, once
	bne.b	.rec
	tst.b	MG_LN(a2)
	bne.b	.rec
	st	MG_LN(a2)
	tst.w	(D_002366+6).l			; (taken since his move's start, Merkeva's missile: the cape
	bne.w	.rec				; kept, the missile not wiped out; user 2026-11-09)
	bsr.w	mg_launch
.rec:	lea	mv_throw_o(pc),a0
	tst.b	(turbo).l
	beq.b	.x
	lea	mv_throw_t(pc),a0
.x:	movem.l	(a7)+,d0/a1-a2
.r:	rts

; a6 = Miguel, a2 his state: the cape off his hand (the thrown object, D_002366), its box ahead of him, its
; bottom MG_FACE under the other's stance's top
mg_launch:
	movem.l	d0-d2/a0-a1/a5,-(a7)
	bsr.w	mg_other
	lea	(D_002366).l,a1
	move.l	a5,(fr_target).l
	move.b	#FR_CAPE,(fr_kind).l
	move.b	#MG_FLY,MG_CAPE(a2)
	sf	MG_LP(a2)			; (Brutus: over his horns, a lure, mg_fly)
	lea	(slot_char).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.bc
	addq.l	#2,a0
.bc:	cmpi.w	#MG_BRUTUS,(a0)
	bne.b	.nb
	move.b	#-1,MG_LP(a2)
.nb:
	jsr	(mg_mid).l
	moveq	#1,d1				; (its way: 1 right, 2 left)
	addq.w	#8,d0
	tst.w	$8(a6)
	beq.b	.x
	moveq	#2,d1
	sub.w	#64,d0
.x:	asr.w	#3,d0
	move.w	d0,(a1)
	move.w	d1,$3e(a1)
	clr.w	$8(a1)
	clr.w	$10(a1)
	move.w	#$7fff,$6(a1)			; (alive till it lands: mg_fly)
	move.w	#PROP_FRAME+31,$4(a1)		; (no prop of that number: drawn by mg_post)
	lea	(KWON_DIR+SLOT_TABLE+15*8).l,a0	; his head: his stance's top less MG_FACE
	cmpa.l	#D_002226,a5
	beq.b	.k
	lea	(ENEMY_DIR+SLOT_TABLE+15*8).l,a0
.k:	move.w	#EN_FLOOR,d2
	sub.w	4(a0),d2
	add.w	#MG_FACE,d2
	move.w	d2,$2(a1)
	movem.l	(a7)+,d0-d2/a0-a1/a5
	rts

; slots.i fr_fly (spec.i fs_fly), a1 = the thrown object, a6 = Miguel: a pass of his cape: MG_SPEED along;
; past the other's middle by MG_PAST, or at the arena's edge, on the floor; on his body (not falling, lying,
; celebrating) blocked, or over his head.
mg_fly:
	movem.l	d0-d7/a0-a6,-(a7)
	cmpi.b	#FR_CAPE,(fr_kind).l
	bne.w	.r
	jsr	(mg_state).l
	movea.l	(fr_target).l,a5
	moveq	#MG_SPEED,d1
	cmpi.w	#1,$3e(a1)
	beq.b	.m
	neg.w	d1
.m:	add.w	d1,(a1)
	addq.w	#1,$10(a1)
	move.w	(a1),d3				; d3: its middle (px)
	lsl.w	#3,d3
	add.w	#24,d3
	move.l	a6,-(a7)
	movea.l	a5,a6
	jsr	(mg_mid).l				; d0: his
	movea.l	(a7)+,a6
	move.w	d3,d1
	sub.w	d0,d1
	cmpi.w	#1,$3e(a1)
	beq.b	.p
	neg.w	d1
.p:	cmp.w	#MG_PAST,d1
	bge.w	.land
	move.w	(a1),d1
	bmi.w	.land
	add.w	#6,d1
	cmp.w	(arena_w).l,d1
	bge.w	.land
	move.w	$3c(a5),d1
	or.w	$40(a5),d1
	or.w	$42(a5),d1
	bne.w	.r
	tst.b	MG_LP(a2)			; (Brutus's: over his horns)
	bne.w	.r
	lea	(bx_a).l,a3			; its box: the spread cloth, 48 x 24 above its bottom
	move.w	(a1),d1
	lsl.w	#3,d1
	move.w	d1,(a3)
	add.w	#48,d1
	move.w	d1,2(a3)
	move.w	$2(a1),d1
	move.w	d1,6(a3)
	sub.w	#24,d1
	move.w	d1,4(a3)
	movea.l	a5,a2				; (bx_on_body: a2 the body's fighter)
	move.l	a1,-(a7)
	jsr	(bx_on_body).l
	movem.l	(a7)+,a1			; (movem keeps the flags)
	beq.w	.r
	clr.w	$6(a1)				; on him: gone
	jsr	(mg_state).l
	bsr.w	mg_blocked
	beq.b	.blind
	move.w	d0,d1				; blocked: before his feet
	jsr	(mg_mid).l
	moveq	#MG_FRONT,d2
	bsr.w	mg_before
	bra.w	.floor
.blind:	move.b	#MG_HEAD,MG_CAPE(a2)		; over his head: blinded (anyone's daze)
	clr.l	$2a(a5)				; (his jump attack off, as maria.i's kiss and helga.i's lasso: user
						; 2026-11-17, Shepski blinded with one on stood idle for good, its
						; flag never cleared: his AI waited for it, Miguel's guard took it
						; for an attack and blocked on every back input)
	move.b	#MG_TURN_T,MG_TT(a2)
	sf	MG_TURN(a2)
	lea	(hg_daze).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.dz
	addq.l	#2,a0
.dz:	move.w	#MG_BLIND,(a0)
	clr.l	$20(a5)				; (his move over)
	clr.w	$24(a5)
	move.l	a6,-(a7)
	movea.l	a5,a6
	move.b	#MG_KF,d1		; (fs_kissed: crouched, he stays so)
	move.w	$4(a6),d0
	cmp.w	#BKC_FRAME,d0
	beq.b	.lo
	cmp.w	#$b,d0
	bcs.b	.hi
	cmp.w	#$d,d0
	bhi.b	.hi
.lo:	move.b	#MG_KF_LOW,d1
.hi:	jsr	(fs_kflag).l
	move.b	d1,(a0)
	movea.l	(a7)+,a6
	bra.b	.r
.land:	clr.w	$6(a1)				; missed: on the floor there
	move.w	d3,d0
	tst.b	MG_LP(a2)			; Brutus's, he on his feet and free: he cannot resist it
	beq.b	.floor
	sf	MG_LP(a2)
	move.w	d0,MG_CX(a2)
	exg	a5,a6
	bsr.w	mg_busy
	exg	a5,a6
	bne.b	.floor
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.b	.floor
	move.b	#MG_LURE,MG_CAPE(a2)
	move.b	#1,MG_LP(a2)
	move.b	#MG_LURE_RUN,MG_LT(a2)
	lea	(hg_daze).l,a0			; (anyone's daze: his update ours, mg_update)
	cmpa.l	#D_002226,a5
	beq.b	.ld
	addq.l	#2,a0
.ld:	move.w	#MG_LURE_RUN+MG_LURE_GORE+2,(a0)
	clr.l	$20(a5)
	clr.w	$24(a5)
	move.l	a6,-(a7)
	movea.l	a5,a6
	jsr	(fs_kflag).l
	move.b	#MG_KF_RUN,(a0)
	movea.l	(a7)+,a6
	bra.b	.r
.floor:	move.w	d0,MG_CX(a2)
	move.b	#MG_FLOOR,MG_CAPE(a2)
.r:	movem.l	(a7)+,d0-d7/a0-a6
	rts

; a6 = Miguel (the thrower), a5 = the other, his cape on him: ne if he blocks it (on his feet and free, not
; dazed, back held away from Miguel, not up; not Shepski, not Tiertex's AI: as blocks.i bk_bottle), d0 = his
; middle then; else eq
mg_blocked:
	movem.l	d1-d2/a0/a6,-(a7)
	tst.w	(opt_gameplay).l
	beq.b	.no
	cmpa.l	#D_002226,a5
	beq.b	.p
	jsr	(dmg_tiertex).l
	bne.b	.no
.p:	lea	(slot_char).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.c
	addq.l	#2,a0
.c:	cmpi.w	#CHAR_SHEPSKI,(a0)
	beq.b	.no
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.b	.no
	move.w	$20(a5),d0
	or.w	$1e(a5),d0
	or.w	$1a(a5),d0
	or.w	$3e(a5),d0
	bne.b	.no
	lea	(hg_daze).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.dz
	addq.l	#2,a0
.dz:	tst.w	(a0)
	bne.b	.no
	move.w	$6(a5),d0
	btst	#3,d0				; (up: a jump)
	bne.b	.no
	moveq	#1,d1				; back: away from Miguel
	move.w	(a5),d2
	cmp.w	(a6),d2
	bhi.b	.b
	moveq	#2,d1
.b:	and.w	d1,d0
	beq.b	.no
	movea.l	a5,a6
	jsr	(mg_mid).l
	movem.l	(a7)+,d1-d2/a0/a6
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	movem.l	(a7)+,d1-d2/a0/a6
	ori.b	#4,ccr				; (eq)
	rts

; damage.i push_set, a6's blow landing on a5 (d0 the push: kept): on the one his cape blinds, his sword takes
; it back (user 2026-11-08); his back turned, a point more (model: x 5/4)
mg_push:
	movem.l	d1/a0/a2,-(a7)
	jsr	(mg_state).l
	cmpi.b	#MG_LURE,MG_CAPE(a2)		; (Brutus after it: his back a point more; the blow ends
	bne.b	.hd				; it, spec.i fs_daze: mg_lure leaves it there)
	tst.b	MG_TURN(a2)
	beq.b	.r
	cmpi.w	#1,$46(a5)
	bls.b	.r
	subq.w	#1,$46(a5)
	bra.b	.r
.hd:	cmpi.b	#MG_HEAD,MG_CAPE(a2)
	bne.b	.r
	clr.b	MG_CAPE(a2)
	tst.b	MG_TURN(a2)
	beq.b	.nb
	cmpi.w	#1,$46(a5)
	bls.b	.nb
	subq.w	#1,$46(a5)
.nb:	lea	(hg_daze).l,a0			; (his daze over, fs_kissed too: fs_daze leaves it set
	cmpa.l	#D_002226,a5			; when the daze is cleared from outside)
	beq.b	.dz
	addq.l	#2,a0
.dz:	clr.w	(a0)
	exg	a5,a6
	jsr	(fs_kflag).l
	sf	(a0)
	exg	a5,a6
.r:	movem.l	(a7)+,d1/a0/a2
	rts

; pack.i draw_frame_new through spec.i fs_draw (fs_kissed set: MG_KF), a6 the one his cape blinds, a1 his
; block (d1 W, d2 H, d4 his mirror offset): turned away (MG_TURN), drawn the other way about his middle
; (his facing and x for the drawing: spec.i fs_vpost puts them back, fs_vturn); a1 = 0 (fs_vpost, after his
; picture): the cape over his head (frame 31's rows MG_P_HEAD on)
mg_draw:
	movem.l	d0-d7/a0/a2-a6,-(a7)
	lea	(fs_state).l,a2			; (Miguel's: the other side's state)
	cmpa.l	#D_002226,a6
	bne.b	.st
	lea	FS_SLEN(a2),a2
.st:	move.l	a1,d0
	beq.w	.head
	cmpi.b	#MG_LURE,MG_CAPE(a2)		; (Brutus after it: turned too)
	beq.b	.tn
	cmpi.b	#MG_HEAD,MG_CAPE(a2)
	bne.w	.r
.tn:
	tst.b	MG_TURN(a2)
	beq.w	.r
	jsr	(mg_dir).l				; (his directory: a3)
	move.w	SLOT_TABLE+15*8+2(a3),d5	; d5: the move (px): his stance's width less 16
	lsl.w	#4,d5
	sub.w	#16,d5
	tst.w	$8(a6)
	bne.b	.lf
	jsr	(mir_pick).l			; facing right: his mirror
	bra.b	.mv
.lf:	move.w	$4(a6),d0			; facing left: his block itself
	lsl.w	#2,d0
	movea.l	(a3,d0.w),a1
	neg.w	d5
.mv:	eori.w	#1,$8(a6)
	move.w	d5,d0
	asr.w	#3,d0
	add.w	d0,(a6)
	move.w	d5,d0
	lsl.w	#4,d0
	add.w	d0,$4c(a6)
	lea	(fs_vturn).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.v
	addq.l	#2,a0
.v:	move.w	d5,(a0)
	bra.w	.r				; (a1, not saved: his block as drawn)
.head:	cmpi.b	#MG_HEAD,MG_CAPE(a2)
	bne.w	.r
	jsr	(mg_mid).l			; d0: his middle (px, the world's)
	lea	(slot_char).l,a0		; his head's place from it (user 2026-11-09: Shepski's at
	cmpa.l	#D_002226,a6			; his front), as drawn: his facing, turned or not
	beq.b	.hc
	addq.l	#2,a0
.hc:	move.w	(a0),d1
	move.b	mg_heads(pc,d1.w),d1
	ext.w	d1
	tst.b	MG_TURN(a2)
	beq.b	.ht
	neg.w	d1
.ht:	tst.w	$8(a6)
	beq.b	.hf
	neg.w	d1
.hf:	add.w	d1,d0
	move.w	d0,d4
	movea.l	a6,a4
	bsr.w	mg_other_of			; a6: Miguel (his directory: the cape's)
	jsr	(mg_dir).l
	moveq	#MG_F_PROPS,d3
	moveq	#MG_P_HEAD,d7
	moveq	#MG_P_HEAD_H,d1
	jsr	(mg_part).l
	beq.b	.r
	move.w	d4,d2				; centred on his middle, its top above his picture's
	sub.w	#12,d2
	sub.w	(view_x).l,d2
	move.w	(bob_y).l,d1
	subq.w	#6,d1
	jsr	(mg_blit).l
.r:	movem.l	(a7)+,d0-d7/a0/a2-a6
	rts

mg_post_s:	jmp	(mg_post).l			; (resident: mg_res.i)
mg_ai_lands_s:	jmp	(mg_ai_lands).l			; (resident: mg_ai.i)
mg_ai_plan_s:	jmp	(mg_ai_plan).l

; each character's head: px ahead of his middle (his stance's, facing right: its top rows' 6 px wide or
; more, build/sheets), Kwon .. Merkeva
mg_heads:	dc.b	-3,-13,28,-6,-9,-10,6,1,7,-6,2
	even

; a4 = a fighter: a6 = the other
mg_other_of:
	lea	(D_002226).l,a6
	cmpa.l	a6,a4
	bne.b	.r
	lea	(D_002276).l,a6
.r:	rts

; His moves' records (engine.i: steps, recovery, flags; per step frame, ticks, flags), passes then ticks: the
; throw (frame 21: \1, then the cape away, \2; his recovery \3; model mg_throw: 2, 3, 3 ticks)
mg_moves	macro
mv_throw\4:	dc.b	2,\3,1<<EN_CLEARJ,0,	$15,\1,0,0,	$15,\2,0,0
	endm
	mg_moves	1,2,2,_o
	mg_moves	2,3,3,_t
	even
