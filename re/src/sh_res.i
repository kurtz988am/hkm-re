; sh_res.i - the thrown object's shadow (user 2026-11-09: Merkeva's missile meets what flies where and when
; they meet; Miguel's cape has its own, mk_res.i mg_ghost): resident, AV builds. The missile let go while
; another projectile flies (mk_res.i mk_smash): that one kept at SHADOW, its own flight on (swapped into
; the thrown object for its pass: sh_pass) and drawn (sh_frame), till the two meet (BOOM!, the missile
; on: sh_boom), it ends by itself (it hit, it left), or the missile does (it back in the thrown object).
; Maria's lips go through it (love conquers all). Cleared each round (spec.i fs_round).
SHADOW		equ	$200			; (user vectors, unused: none but the boot's copier, $100)
SH_ON		equ	SHADOW			; (byte) ne: a shadow
SH_BUSY		equ	SHADOW+1		; (byte) its pass under way (fs_fly again from it)
SH_KIND		equ	SHADOW+2		; (byte) its fr_kind
SH_TARGET	equ	SHADOW+4		; its fr_target
SH_OBJ		equ	SHADOW+8		; its D_002366
SHD_LEN		equ	$50
SH_MEET		equ	2			; x units: met (the missile 3 wide)
SH_MEET_Y	equ	16			; rows apart at most (Franz's lob over it: not met)

; mk_res.i mk_smash: the thrown object, as it is, into the shadow
sh_keep:
	movem.l	d0/a0-a1,-(a7)
	lea	(D_002366).l,a0
	lea	(SH_OBJ).w,a1
	moveq	#SHD_LEN/4-1,d0
.c:	move.l	(a0)+,(a1)+
	dbf	d0,.c
	move.b	(fr_kind).l,(SH_KIND).w
	move.l	(fr_target).l,(SH_TARGET).w
	st	(SH_ON).w
	movem.l	(a7)+,d0/a0-a1
	rts

; the thrown object and the shadow exchanged (its kind, its target with it)
sh_swap:
	movem.l	d0-d1/a0-a1,-(a7)
	lea	(D_002366).l,a0
	lea	(SH_OBJ).w,a1
	moveq	#SHD_LEN/4-1,d0
.c:	move.l	(a0),d1
	move.l	(a1),(a0)+
	move.l	d1,(a1)+
	dbf	d0,.c
	move.b	(fr_kind).l,d0
	move.b	(SH_KIND).w,(fr_kind).l
	move.b	d0,(SH_KIND).w
	move.l	(fr_target).l,d0
	move.l	(SH_TARGET).w,(fr_target).l
	move.l	d0,(SH_TARGET).w
	movem.l	(a7)+,d0-d1/a0-a1
	rts

; spec.i fs_fly, first (the missile's pass): met (its x within SH_MEET past the shadow's on the shadow's
; way, their heights within SH_MEET_Y): sh_boom; else the shadow's pass, swapped in (slots.i fr_fly, as
; L_003d98 calls it: its own code, the hit too); its life over then: gone.
sh_pass:
	tst.b	(SH_ON).w
	beq.w	.r0
	tst.b	(SH_BUSY).w
	bne.w	.r0
	movem.l	d0-d7/a0-a6,-(a7)
	st	(SH_BUSY).w
	cmpi.b	#FR_MISSILE,(fr_kind).l
	bne.b	.x
	cmpi.b	#FR_KISS,(SH_KIND).w
	beq.b	.fly
	lea	(D_002366).l,a1
	move.w	(a1),d0
	sub.w	(SH_OBJ).w,d0
	cmpi.w	#1,(SH_OBJ+$3e).w
	beq.b	.w
	neg.w	d0
.w:	cmp.w	#SH_MEET,d0
	bgt.b	.fly
	move.w	$2(a1),d0
	sub.w	(SH_OBJ+2).w,d0
	bpl.b	.h
	neg.w	d0
.h:	cmp.w	#SH_MEET_Y,d0
	bhi.b	.fly
	bsr.w	sh_boom
	bra.b	.off
.fly:	tst.w	(SH_OBJ+6).w
	beq.b	.off
	bsr.w	sh_swap
	lea	(D_002366).l,a1
	pea	.flown(pc)			; (fr_fly returns for its caller's caller)
	jsr	(fr_fly).l
.flown:	tst.w	(D_002366+6).l
	sne	d7
	bsr.w	sh_swap
	tst.b	d7
	bne.b	.x
.off:	sf	(SH_ON).w
.x:	sf	(SH_BUSY).w
	movem.l	(a7)+,d0-d7/a0-a6
.r0:	rts

; met: BOOM! on the shadow (Merkeva's: the missile's target's other), the boom; Franz's splash: his lock-out
; a daze's, as had it landed (fz_fly)
sh_boom:
	lea	(fs_state).l,a0			; a0: Merkeva's state, a2: the shadow's thrower's
	lea	FS_SLEN(a0),a2
	cmpi.l	#D_002226,(fr_target).l
	bne.b	.s
	exg	a0,a2
.s:	move.w	(SH_OBJ).w,d0
	lsl.w	#3,d0
	move.w	d0,MK_BX(a0)
	move.w	(SH_OBJ+2).w,d0
	sub.w	#20,d0
	move.w	d0,MK_BY(a0)
	move.b	#MK_BOOM_T,MK_BOOM(a0)
	cmpi.b	#FR_SPLASH,(SH_KIND).w
	bne.b	.b
	move.w	#SPLASH_DAZE,FZ_SCOOL(a2)
.b:	moveq	#SX_OWN+1,d0			; his boom (his own sound 1)
	cmpi.l	#D_002226,(fr_target).l
	bne.b	.p
	addq.w	#SX_OWN_N,d0
.p:	jmp	(sx_play).l

; spec.i kd_first (each frame's drawing, first): the shadow drawn as the thrown object is (L_0024a6: its
; life down a frame, thrown_pick, draw_actor), behind the fighters; the missile over (hit, left): the
; shadow the thrown object again if that is free, else gone.
sh_frame:
	tst.b	(SH_ON).w
	beq.b	.r0
	movem.l	d0-d7/a0-a6,-(a7)
	lea	(D_002366).l,a1
	cmpi.b	#FR_MISSILE,(fr_kind).l
	bne.b	.back
	tst.w	$6(a1)
	bne.b	.draw
.back:	tst.w	$6(a1)
	bne.b	.off
	bsr.w	sh_swap
.off:	sf	(SH_ON).w
	bra.b	.x
.draw:	lea	(SH_OBJ).w,a6
	tst.w	$6(a6)
	beq.b	.off
	subq.w	#1,$6(a6)
	lea	(cur_fx_frames).l,a0
	lea	($4e022).l,a1
	jsr	(thrown_pick).l
	bcc.b	.x
	jsr	(draw_actor).l
.x:	movem.l	(a7)+,d0-d7/a0-a6
.r0:	rts

; (ctl.i's, here for room: the box tables' area full with the packed files' table, 2026-11-12, Shepski's
; second part of new pictures)
; starter.i starter_swap, FIGHT! over: what the buttons did meanwhile forgotten, a press held through it
; ignored until let go (as a round's reset does: qol.i round_reset, versus.i slot2_round)
st_end:
	st	(fire_lock).l
	jsr	(fire_forget).l
	st	(p2_lock).l
	jmp	(p2_forget).l
