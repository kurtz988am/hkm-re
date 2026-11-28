	ifne	OVL_PART
	even
; guard.i - the remaster's guard (user 2026-10-30: one rule for every blow, near or far), GAMEPLAY ENHANCED.
; While the other attacks (a blow, a jump attack, a rush: Brutus's charge, Shepski's dash; Helga's chain out) or
; Franz's bottle flies at him, a fighter holding back on the floor (free, not up, not firing: fire leaves the
; guard for an attack, user 2026-10-31) stands on guard: his block picture (down held: the crouch, or its
; crouching block's: blocks.i bk_cpic) instead of the walk back, until it is over; what lands is blocked by the
; rules as ever (blocks.i bk_land, bk_bottle; helga.i hg_blocks). As Street Fighter II. Not Shepski (he does
; not block), not Tiertex's AI. Brutus's back held still charges him (engine.i en_charge_count).

; engine.i engine_fighter, a6 (a5 the other): ne if on guard (the update done), else eq
bk_guard:
	movem.l	d0-d2/a0/a5,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.no
	tst.w	$20(a5)				; incoming: his move on the floor, his jump attack,
	bne.b	.in				; Helga's chain out, Franz's bottle at me
	tst.w	$2a(a5)
	bne.b	.in
	lea	(hg_state).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.h
	lea	HG_SLEN(a0),a0
.h:	cmpi.w	#1,HG_PHASE(a0)
	beq.b	.in
	tst.b	(fr_kind).l
	beq.w	.no
	tst.w	(D_002366+6).l
	beq.w	.no
	cmpa.l	(fr_target).l,a6
	bne.w	.no
.in:	movea.l	a6,a5				; (bk_slot: a5's)
	cmpa.l	#D_002226,a6
	beq.b	.p
	jsr	(dmg_tiertex).l
	bne.w	.no
.p:	lea	(slot_char).l,a0
	jsr	(bk_slot).l
	cmpi.w	#CHAR_SHEPSKI,(a0)
	beq.w	.no
	cmpi.w	#EN_FLOOR,$2(a6)
	bne.w	.no
	move.w	$20(a6),d0
	or.w	$1e(a6),d0
	or.w	$1a(a6),d0
	or.w	$3e(a6),d0
	bne.w	.no
	move.w	$6(a6),d0
	btst	#3,d0
	bne.w	.no
	btst	#4,d0				; (fire: out of his guard into an attack, user)
	bne.w	.no
	movea.l	4*4(a7),a5			; (the other)
	moveq	#1,d1				; back: away from him
	move.w	(a6),d2
	cmp.w	(a5),d2
	bhi.b	.b
	moveq	#2,d1
.b:	and.w	d0,d1
	beq.w	.no
	moveq	#$c,d2				; down held: the crouch, if it has one (or its
	btst	#2,d0				; crouching block's, as a blow's block: user)
	beq.b	.st
	moveq	#CAN_CROUCH,d0
	jsr	(en_can).l
	beq.b	.st
	movea.l	a6,a5
	jsr	(bk_cpic).l
	movea.l	4*4(a7),a5
	bra.b	.pk
.st:	moveq	#$f,d2				; standing: its block picture, if it has one
	lea	(KWON_DIR+SLOT_TABLE+BK_FRAME*8).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.k
	lea	(ENEMY_DIR+SLOT_TABLE+BK_FRAME*8).l,a0
.k:	tst.w	4(a0)
	beq.b	.pk
	moveq	#BK_FRAME,d2
.pk:	move.w	d2,$4(a6)			; (Brutus: back held, charging: his slot's update,
	movem.l	(a7)+,d0-d2/a0/a5		; brutus.i, before this)
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	movem.l	(a7)+,d0-d2/a0/a5
	ori.b	#4,ccr				; (eq)
	rts

; engine.i box_hits, both blows landing (a0, a1: Kwon's and the enemy's box states): one of them charging
; (Brutus's horns) and not the other: the other's blow lands, his horns not (user: a blow met at the same
; time always beats the charge; a strong one then stops it, blocks.i bk_charge_stop; a lighter one leaves
; it going, his horns able to land on a later update). ne, decided; eq, as ever.
bx_charge_trade:
	tst.w	(opt_gameplay).l
	beq.b	.no
	cmpi.w	#EM_CHARGE,(D_002226+$20).l
	beq.b	.k
	cmpi.w	#EM_CHARGE,(D_002276+$20).l
	bne.b	.no
	clr.w	4(a1)				; the enemy charging: Kwon's side's blow lands
	bra.b	.yes
.k:	cmpi.w	#EM_CHARGE,(D_002276+$20).l
	beq.b	.no				; (both charging: as ever)
	clr.w	4(a0)
.yes:	andi.b	#$fb,ccr			; (ne)
	rts
.no:	ori.b	#4,ccr				; (eq)
	rts
	endc
	ifne	RES_PART
	even

; a2 = a fighter: d0 = the lift (px) of its picture and boxes (pack.i draw_frame_new, engine.i bx_place):
; Shepski in his leaping bite's rush (mv_leap's step 1: the charge's move id), an arc by its tick (user: up
; to the leap's height and down: 14 .. 20 .. 14 px with the picture's own 8); latched, up to the victim's
; throat (.lt); else 0. All else kept.
sh_lift:
	moveq	#0,d0
	tst.w	(opt_gameplay).l
	beq.b	.r
	cmpi.w	#$14,$4(a2)			; (latched first: his move is still the leap's)
	beq.b	.lt
	cmpi.w	#EM_CHARGE,$20(a2)
	bne.b	.r
	cmpi.w	#1,$22(a2)
	bne.b	.r
	move.l	a0,-(a7)
	lea	(slot_char).l,a0
	cmpa.l	#D_002226,a2
	beq.b	.c
	addq.l	#2,a0
.c:	cmpi.w	#CHAR_SHEPSKI,(a0)
	movea.l	(a7)+,a0			; (movea keeps the flags)
	bne.b	.r
	move.w	$24(a2),d0
	cmp.w	#5,d0
	bls.b	.a
	moveq	#5,d0
.a:	move.b	sh_arc(pc,d0.w),d0
	ext.w	d0
.r:	rts
.lt:	movem.l	d1/a0,-(a7)			; latched (his frame 20, sh_state 1): his jaws at the
						; victim's throat, SH_THROAT under his stance's top			; (Brutus's: SH_BR_THROAT up, his head low), the
	lea	(sh_state+SH_PHASE).l,a0	; picture's jaws SH_JAWS up (user 2026-10-31: the
	cmpa.l	#D_002226,a2			; braced latch); never below the
	beq.b	.s				; floor
	lea	SH_LEN(a0),a0
.s:	cmpi.w	#1,(a0)
	bne.b	.x
	lea	(ENEMY_DIR+SLOT_TABLE+$f*8+4).l,a0
	move.w	(slot_char+2).l,d1
	cmpa.l	#D_002226,a2
	beq.b	.v
	lea	(KWON_DIR+SLOT_TABLE+$f*8+4).l,a0
	move.w	(slot_char).l,d1
.v:	move.w	(a0),d0
	sub.w	#SH_THROAT+SH_JAWS,d0
	cmp.w	#CHAR_BRUTUS,d1
	bne.b	.ck
	moveq	#SH_BR_THROAT-SH_JAWS,d0
.ck:	tst.w	d0
	bpl.b	.x
	moveq	#0,d0
.x:	movem.l	(a7)+,d1/a0
	rts
SH_THROAT	equ	18
SH_BR_THROAT	equ	36
sh_arc:		dc.b	6,8,11,12,10,6			; by the rush's tick
	even
	endc
