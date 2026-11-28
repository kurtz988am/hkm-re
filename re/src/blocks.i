; blocks.i - blocking (step 7, docs/step7_design.md section 10; AV builds, the freed samples' block),
; GAMEPLAY ENHANCED. Back held (away from the attacker) on the floor and free when a blow lands blocks it:
; standing, any but the low ones (the attacker's frames 4, 5; Helga's knee guard, the remaster's frame 18:
; those too, user: her thigh shields her low; Shepski's dash-bite low too, but for Brutus); crouching (its crouch picture shown), any
; from the floor (a jump attack: standing only). No hit, no spark; light and medium blows no damage,
; strong ones a quarter (chip: damage.i dmg_apply); half the blow's push back, its stun, its recoil (damage.i
; push_set), the block picture (frame BK_FRAME, standing: the stance until it has one; crouching: the
; crouch, or BKC_FRAME for those with one) through the stun (engine.i engine_fighter: bk_reel). Tiertex's AI does not block (DIFFICULTY
; TIERTEX: the original challenge), nor does Shepski (user). Brutus's back held to block also charges
; him (engine.i en_charge_count): a block, then the charge (user: his horns, the hardest part of him).

BK_FRAME	equ	18
BK_ANY		equ	1<<4|1<<10|1<<6		; standing blocks that stop low blows too (bit = character: Helga,
					; Merkeva, Brutus: user 2026-11-10, his shoulder; ai.i AI_ANY)
BKC_FRAME	equ	19			; a crouching block's own picture (user: Maria's), for the
	ifnd	AV
BKC_CHARS	equ	1<<3|1<<1|1<<8|1<<9|1<<7|1<<0	; characters in BKC_CHARS (bit = character: Maria, Igor,
					; Franz, Sagan, Hans; Kwon, user 2026-11-10: his new one)
	else
BKC_CHARS	equ	1<<3|1<<1|1<<8|1<<9|1<<7|1<<0|1<<5	; (the remaster: Miguel's crouching parry too, his
					; frame 19 since 2026-11-08, the model's BKC_CHARS: blocks.i missed it, 2026-11-12)
	endc

; engine.i bx_land (a6 the attacker, a5 the other, a4 the attacker's state, its blow landing): ne if a5
; blocks it (done here), else eq.
bk_land:
	movem.l	d0-d2/a0,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.no
	cmpa.l	#D_002226,a5			; slot 2: not Tiertex's AI
	beq.b	.p
	jsr	(dmg_tiertex).l
	bne.w	.no
.p:	lea	(slot_char).l,a0		; Shepski does not block (user: a dog; his agility and
	cmpa.l	#D_002226,a5			; lean body instead, his flat crouch to come)
	beq.b	.c
	addq.l	#2,a0
.c:	cmpi.w	#CHAR_SHEPSKI,(a0)
	beq.w	.no
	cmpi.w	#EN_FLOOR,$2(a5)		; on the floor and free
	bne.w	.no
	move.w	$20(a5),d0
	or.w	$1e(a5),d0
	or.w	$1a(a5),d0
	bne.w	.no
	move.w	(bx_side).l,d0			; back: left when it is left of the attacker
	cmpa.l	#D_002226,a5
	beq.b	.s
	eori.w	#1,d0
.s:	moveq	#2,d1
	tst.w	d0
	beq.b	.b
	moveq	#1,d1
.b:	move.w	$6(a5),d0
	btst	#3,d0				; (up: a jump)
	bne.w	.no
	and.w	d1,d0
	beq.w	.no
	move.w	$4(a5),d2			; crouching: the crouch picture shown (or its crouching
	cmp.w	#BKC_FRAME,d2			; block's, on guard: guard.i; user: Shepski's dash-bite
	beq.b	.cr				; took Maria crouched)
	cmp.w	#$b,d2
	bcs.b	.st
	cmp.w	#$d,d2
	bhi.b	.st
.cr:	cmpi.w	#EN_FLOOR,$2(a6)		; (not a jump attack, but an elbow drop: jumps.i)
	beq.b	.cf
	jsr	(dive_el).l
	bne.w	.no
.cf:
	cmpi.w	#$17,$4(a6)			; (nor an overhead: Sagan's, sagan.i)
	beq.w	.no
	bsr.w	bk_cpic
	bra.b	.yes
.st:	cmpi.w	#EN_FLOOR,$2(a6)		; standing: not a low blow
	bne.b	.pic
	move.w	(a0),d0				; (but Helga's knee guard, Merkeva's riot shield, Brutus's
	move.w	#BK_ANY,d1			; shoulder: any, user; he never crouches, Merkeva)
	btst	d0,d1
	bne.b	.pic
	cmpi.w	#EM_CHARGE,$20(a6)		; (Brutus's charge shows frame 4: not low, user)
	beq.b	.pic
	cmpi.w	#4,$4(a6)
	beq.w	.no
	ifd	AV
	cmpi.w	#$1d,$4(a6)			; (Shepski's counter-bite, frame 29: low, a crouching
	bne.b	.n29				; block only, user 2026-11-12)
	jsr	(en_char).l
	cmp.w	#CHAR_SHEPSKI,d0
	beq.w	.no
.n29:
	endc
	cmpi.w	#5,$4(a6)
	bne.b	.pic
	jsr	(en_char).l			; (Shepski's dash-bite: a crouching block only, user
	cmp.w	#CHAR_SHEPSKI,d0		; 2026-10-31, as for any low blow; but Brutus's horns
	bne.w	.no				; down stop it standing, as Helga's knee guard does)
	cmpi.w	#CHAR_BRUTUS,(a0)
	bne.w	.no
.pic:	moveq	#$f,d2				; its block picture, if it has one
	lea	(KWON_DIR+SLOT_TABLE+BK_FRAME*8).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.k
	lea	(ENEMY_DIR+SLOT_TABLE+BK_FRAME*8).l,a0
.k:	tst.w	4(a0)
	beq.b	.yes
	moveq	#BK_FRAME,d2
.yes:	movem.l	d2/a4-a6,-(a7)
	ifd	AV
	jsr	(bk_dodge).l			; (Miguel's dodge: a plain miss, hkm.s; else dmg_strength)
	else
	jsr	(dmg_strength).l		; a strong blow: the chip
	endc
	cmp.w	#2,d1
	bne.b	.nc
	move.b	#2,bk_chip			; (a quarter)
	jsr	(dmg_move).l
	jsr	(dmg_apply).l
	sf	bk_chip
.nc:	movem.l	(a7),d2/a4-a6
	st	bk_now
	jsr	(push_set).l			; its push, stun and recoil: the push halved
	sf	bk_now
	lea	(push_left).l,a0
	bsr.w	bk_slot
	lsr.w	(a0)
	jsr	(dive_el).l			; (an elbow drop's: twice the blow's, jumps.i)
	bne.b	.ph
	lsl.w	(a0)
	lsl.w	(a0)
.ph:
	jsr	(dmg_strength).l		; the block picture held a while, by the blow's strength
	add.w	d1,d1				; (a block stun, user: it showed 2-3 ticks; in the
	lea	bk_stun_t(pc),a0		; model it changes no one's chances)
	tst.b	(turbo).l
	bne.b	.bs
	lea	bk_stun_o(pc),a0
.bs:	move.w	(a0,d1.w),d1
	cmp.w	$3e(a5),d1
	bls.b	.bn
	move.w	d1,$3e(a5)
.bn:	movem.l	(a7)+,d2/a4-a6
	lea	bk_pic(pc),a0
	bsr.w	bk_slot
	move.w	d2,(a0)
	move.w	d2,$4(a5)			; shown at once
	bsr.b	bk_pop
	movem.l	(a7)+,d0-d2/a0
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	movem.l	(a7)+,d0-d2/a0
	ori.b	#4,ccr				; (eq)
	rts

; A blocked blow's pop (user: no text, a small pop): a spark as a hit's (L_003706: its height), placed
; where the blow meets the block, showing fx 8, or 9 for a strong blow (memory.i fx_pop); the random seed ($460) as it was (the
; balloon's pick of a word would draw a number: the model's sequence kept).
bk_pop:
	movem.l	d0-d7/a0-a6,-(a7)
	move.w	($460).l,-(a7)
	ifnd	AV
	clr.w	($464).l			; who attacks (as bx_land sets it)
	else
	jsr	(sx_block).l			; (and the block's sound, sfx.i)
	endc
	cmpa.l	#D_002226,a6
	beq.b	.k
	move.w	#2,($464).l
.k:	jsr	(L_003706).l			; a0: the spark it set (its height: the blow's)
	movea.l	a0,a4
	movea.l	a6,a2				; where the blow meets the block (user: at the
	jsr	(bx_rec).l			; forearms, not out at the attacker's fist): the
	lea	8(a0),a1			; defender's body box edge facing the attacker (his
	jsr	(bx_place).l			; block picture's), 4 px out; the attack's tip if
	move.w	d0,d6				; it stops short of it
	move.w	d1,d7				; (d6, d7: the attack box's x0, x1; bx_place sets d4)
	movea.l	a5,a2
	jsr	(bx_rec).l
	movea.l	a0,a1
	jsr	(bx_place).l			; (d0, d1: the defender's body box)
	cmp.w	d0,d6
	bge.b	.left
	cmp.w	d7,d0				; the attacker on the left: the body's left edge,
	ble.b	.l1				; or the attack's tip short of it
	move.w	d7,d0
.l1:	subq.w	#4,d0
	bra.b	.at
.left:	move.w	d1,d0				; the attacker on the right: the body's right edge
	cmp.w	d6,d0
	bge.b	.r1
	move.w	d6,d0
.r1:	addq.w	#4,d0
.at:	subq.w	#8,d0				; (the pop's 16 px centred on it)
	bpl.b	.x
	moveq	#0,d0
.x:	lsr.w	#3,d0				; (8-px units, as the fx are placed)
	movea.l	a4,a0
	move.w	d0,$0(a0)
	move.w	#8,$4(a0)
	jsr	(dmg_strength).l
	cmp.w	#2,d1
	bne.b	.s
	move.w	#9,$4(a0)
.s:	move.w	(a7)+,($460).l
	movem.l	(a7)+,d0-d7/a0-a6
	rts

bk_cpic:					; d2 = the crouch picture: a5's crouching block's
	movem.l	d0-d1/a0,-(a7)			; instead, if it has one (BKC_CHARS)
	lea	(slot_char).l,a0
	bsr.b	bk_slot
	move.w	(a0),d0
	move.w	#BKC_CHARS,d1
	btst	d0,d1
	beq.b	.r
	moveq	#BKC_FRAME,d2
.r:	movem.l	(a7)+,d0-d1/a0
	rts
bk_slot:					; a0 -> slot 1's word: a5's
	cmpa.l	#D_002226,a5
	beq.b	.r
	addq.l	#2,a0
.r:	rts

; engine.i engine_fighter, a6 reeling on the floor (its stun counted down): its picture, the block's or
; the hit's ($10).
bk_reel:
	movem.l	a0/a5,-(a7)
	movea.l	a6,a5
	lea	bk_pic(pc),a0
	bsr.w	bk_slot
	move.w	#$10,$4(a6)
	tst.w	(a0)
	beq.b	.r
	move.w	(a0),$4(a6)
	tst.w	$3e(a6)				; (the stun over: the block with it)
	bne.b	.r
	clr.w	(a0)
.r:	movem.l	(a7)+,a0/a5
	rts

; damage.i push_do, a5 hit: not blocking
bk_hit:
	move.l	a0,-(a7)
	lea	bk_pic(pc),a0
	bsr.w	bk_slot
	clr.w	(a0)
	movea.l	(a7)+,a0
	rts

bk_pic:		dc.w	0,0			; slot 1, 2: blocking, its picture (0: not)
bk_now:		dc.b	0			; (push_set for a block: shepski.i sh_push)
bk_chip:	dc.b	0			; dmg_apply: a quarter (a blocked strong blow)
side_x:		dc.b	0			; ne: the sides crossed in Brutus's charge, held (jumps.i side_held;
	even					; engine.i tick_side clears it each update, bx_settle: no body's push)

; engine.i bx_land, a6's blow landing on a5: a strong one stops a5's charge in its tracks (user: Brutus's
; charge is hard to stop, but a heavy counter blow before his horns land does; a lighter one only pauses
; it, as any hit pauses a move; Helga's lasso ends it too: helga.i hg_hit)
bk_charge_stop:
	movem.l	d0-d2,-(a7)
	cmpi.w	#EM_CHARGE,$20(a5)
	bne.b	.r
	jsr	(dmg_strength).l		; d1: a6's blow's strength
	cmp.w	#2,d1
	bne.b	.r
	clr.l	$20(a5)
	clr.w	$24(a5)
.r:	movem.l	(a7)+,d0-d2
	rts
bk_stun_t:	dc.w	4,5,6				; the block stun (updates: turbo ticks / passes), light,
bk_stun_o:	dc.w	2,3,4				; medium, strong

; slots.i fr_fly, Franz's bottle (thrown by a6) meeting a5: ne if a5 blocks it, done here (user: projectiles
; blockable too): on the floor and free, back held (away from the thrower), not up; not Shepski (he does
; not block), not Tiertex's AI. The bottle shatters as on a hit; its chip, no push; the block picture
; (standing: frame 18, or the stance; crouching: the crouch) for a medium blow's block stun. Else eq.
bk_bottle:
	movem.l	d0-d2/a0,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.no
	cmpa.l	#D_002226,a5
	beq.b	.p
	jsr	(dmg_tiertex).l
	bne.w	.no
.p:	lea	(slot_char).l,a0
	bsr.w	bk_slot
	cmpi.w	#CHAR_SHEPSKI,(a0)
	beq.w	.no
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.w	.no
	move.w	$20(a5),d0
	or.w	$1e(a5),d0
	or.w	$1a(a5),d0
	or.w	$3e(a5),d0
	bne.w	.no
	lea	(hg_daze).l,a0			; (dazed: helpless, whatever his input reads;
	cmpa.l	#D_002226,a5			; user 2026-11-03: a dazed Igor blocked the splash)
	beq.b	.dz
	addq.l	#2,a0
.dz:	tst.w	(a0)
	bne.w	.no
	move.w	$6(a5),d0
	btst	#3,d0				; (up: a jump)
	bne.w	.no
	moveq	#1,d1				; back: away from the thrower
	move.w	(a5),d2
	cmp.w	(a6),d2
	bhi.b	.b
	moveq	#2,d1
.b:	and.w	d1,d0
	beq.w	.no
	move.w	$4(a5),d2			; crouching: the crouch picture (or its crouching
	cmp.w	#BKC_FRAME,d2			; block's, on guard)
	beq.b	.cr
	cmp.w	#$b,d2
	bcs.b	.st
	cmp.w	#$d,d2
	bhi.b	.st
.cr:	bsr.w	bk_cpic
	bra.b	.pk
.st:	moveq	#$f,d2				; standing: its block picture, if it has one
	lea	(KWON_DIR+SLOT_TABLE+BK_FRAME*8).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.k
	lea	(ENEMY_DIR+SLOT_TABLE+BK_FRAME*8).l,a0
.k:	tst.w	4(a0)
	beq.b	.pk
	moveq	#BK_FRAME,d2
.pk:	lea	bk_pic(pc),a0
	bsr.w	bk_slot
	move.w	d2,(a0)
	move.w	d2,$4(a5)
	movem.l	d0-d7/a0-a6,-(a7)		; its chip (user: some damage, as the throw's strength
	move.b	#1,(bk_chip).l			; goes): a half (dmg_apply), at least a point
	moveq	#DM_BOTTLE,d0
	jsr	(dmg_apply).l
	sf	(bk_chip).l
	movem.l	(a7)+,d0-d7/a0-a6
	move.w	bk_stun_t+2(pc),d0		; a medium blow's block stun
	tst.b	(turbo).l
	bne.b	.t
	move.w	bk_stun_o+2(pc),d0
.t:	move.w	d0,$3e(a5)
	movem.l	(a7)+,d0-d2/a0
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	movem.l	(a7)+,d0-d2/a0
	ori.b	#4,ccr				; (eq)
	rts
