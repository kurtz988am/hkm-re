; mk_res.i - Merkeva's resident part (the content area: his slot's room), AV builds.

; merkeva.i mk_launch (a1 the thrown object, a2 his state, a6 Merkeva): the missile away, the thrown object
; taken since his aim began (one at a time: his missile is the only throw let go so late; user 2026-11-09):
; ne for the knockdown's banner (Tiertex's kind: no missile); else eq, the missile in its place. Maria's
; lips on a face just go; any other projectile flies on till the missile meets it (user 2026-11-09: BOOM!
; there): Miguel's cape drawn by his side (MG_GHOST: mg_ghost, below), the others as the thrown object's
; shadow (sh_res.i).
mk_smash:
	movem.l	d0/a0,-(a7)
	tst.w	$6(a1)
	beq.w	.eq
	move.b	(fr_kind).l,d0
	beq.w	.ne				; (the banner)
	cmp.b	#FR_MARK,d0
	beq.b	.eq
	cmp.b	#FR_CAPE,d0			; Miguel's cape: on its way still, till the missile meets
	bne.b	.sp				; it (mg_ghost: BOOM! there)
	lea	(fs_state).l,a0			; (Miguel the other side)
	cmpa.l	#D_002226,a6
	bne.b	.g
	lea	FS_SLEN(a0),a0
.g:	move.b	#MG_GHOST,MG_CAPE(a0)
	move.w	(a1),MG_CX(a0)
	move.w	$2(a1),MG_TIME(a0)
	move.b	$3f(a1),MG_LT(a0)
	bra.b	.eq
.sp:	jsr	(sh_keep).l			; any other: kept flying (sh_res.i), the missile in its place
.eq:	movem.l	(a7)+,d0/a0
	ori.b	#4,ccr				; (eq)
	rts
.ne:	movem.l	(a7)+,d0/a0
	andi.b	#$fb,ccr			; (ne)
	rts

; miguel.i mg_update (a6 Miguel, a2 his state: MG_GHOST, mk_smash): his cape on its way (MG_SPEED a pass);
; the missile past its middle by MG_MEET: BOOM! there (Merkeva's, his state's), the boom, and the cape gone
; till the next knockdown (MG_FLY, no object of his); the missile gone first (it left, it hit): gone too.
MG_MEET		equ	5			; x units (the cape 6 wide)
mg_ghost:
	movem.l	d0-d1/a0-a1,-(a7)
	moveq	#MG_SPEED,d0
	cmpi.b	#1,MG_LT(a2)
	beq.b	.m
	neg.w	d0
.m:	add.w	d0,MG_CX(a2)
	lea	(D_002366).l,a1
	tst.w	$6(a1)
	beq.b	.gone
	cmpi.b	#FR_MISSILE,(fr_kind).l
	bne.b	.gone
	move.w	(a1),d1				; its x less the cape's, on the cape's way
	sub.w	MG_CX(a2),d1
	cmpi.b	#1,MG_LT(a2)
	beq.b	.w
	neg.w	d1
.w:	cmp.w	#MG_MEET,d1
	bgt.b	.x
	lea	(fs_state+FS_SLEN).l,a0		; met: Merkeva's BOOM! there (the other side)
	cmpa.l	#D_002226,a6
	beq.b	.o
	lea	(fs_state).l,a0
.o:	move.w	MG_CX(a2),d0
	lsl.w	#3,d0
	move.w	d0,MK_BX(a0)
	move.w	MG_TIME(a2),d0
	sub.w	#20,d0
	move.w	d0,MK_BY(a0)
	move.b	#MK_BOOM_T,MK_BOOM(a0)
	moveq	#SX_OWN+1,d0			; his boom (his own sound 1)
	cmpa.l	#D_002226,a6
	bne.b	.s
	addq.w	#SX_OWN_N,d0
.s:	jsr	(sx_play).l
.gone:	move.b	#MG_FLY,MG_CAPE(a2)
.x:	movem.l	(a7)+,d0-d1/a0-a1
	rts
