; damage.i - DIFFICULTY BALANCED's damage (step 6b, docs/step6_design.md): by the move and the
; attacker's character (its row of base points), the attack's strength, the character's strength and,
; for the computer, a rise with the opponent's place (content/moves.txt -> moves.i). DIFFICULTY
; TIERTEX (the hardest): Tiertex's L_0038d4 (the drawn width x a factor by $45C; the slot 1
; fighter's: the hold + 1). Apart from GAMEPLAY (user). Versus: BALANCED's for two players, whatever
; DIFFICULTY says (it is about the computer; Tiertex's is lopsided by slot).

DM_BOTTLE	equ	11			; (see below)
PUSH_RATE	equ	3			; walk steps a push takes an update at most			; dmg_base's last: Franz's thrown bottle (EM_CHARGE before it)

; bx_land (engine.i), in place of "jsr L_0038d4" (d0 = the drawn width - 4, for Tiertex's):
; a6 attacker, a5 the other.
damage:
	bsr.b	dmg_tiertex
	bne.w	L_0038da_t
	bsr.b	dmg_move
	bra.w	dmg_apply

dmg_tiertex:					; ne: Tiertex's damage (DIFFICULTY TIERTEX, not versus)
	cmpi.w	#GM_VERSUS,(game_mode).l
	beq.b	.r
	tst.w	(opt_difficulty).l
.r:	rts

; a6: d0 = the move its blow is (in the air its jump attack, else its move on the floor; none: a punch).
dmg_move:
	moveq	#0,d0
	cmpi.w	#EN_FLOOR,$2(a6)
	beq.b	.fl
	move.w	$2a(a6),d0
	bne.b	.r
.fl:	move.w	$20(a6),d0
	bne.b	.r
	moveq	#EM_PUNCH,d0
.r:	rts

; a6: d1 = its blow's strength (0 light, 1 medium, 2 strong: the player's as decided, the computer's
; medium with Tiertex's AI, the new one's as decided), d2 = its slot_char offset (0, 2).
dmg_strength:
	moveq	#2,d2
	moveq	#1,d1
	cmpa.l	#D_002226,a6
	beq.b	.p
	bsr.b	dmg_tiertex			; slot 2: the new AI presses as a player does (ai.i),
	bne.b	.r				; as player 2 does
	bra.b	.a
.p:	moveq	#0,d2
.a:
	move.w	$a(a6),d1
	cmp.w	#2,d1
	bls.b	.r
	moveq	#2,d1
.r:	rts

; bx_land (engine.i), in place of "move.w (tm_1).l,$3e(a5)": the blow's push back, a6 the attacker,
; a5 the other. TIERTEX: +$3E = tm_1 updates of hit, each a walk step back, as Tiertex's. ENHANCED:
; the push by the move and the strength (dmg_push, content/moves.txt [push]: steps of 8 px, each tm_1
; walk steps), but a short stun (user: no blow leaves the defender reeling until the attacker can
; strike again): tm_1 updates, tm_2 for a strong blow, the push spread over them (push_left / _rate,
; engine.i en_back_hit). A strong blow or an off-balance move (the sweeps, the charge) also costs the
; attacker a step back (user: he must step in again to follow up).
push_set:
	movem.l	d0-d4/a0,-(a7)
	bsr.b	dmg_move
	bra.b	push_do
push_bottle:					; fr_fly (slots.i): the same for Franz's bottle (no recoil)
	movem.l	d0-d4/a0,-(a7)
	moveq	#DM_BOTTLE,d0
push_do:
	tst.w	(opt_gameplay).l
	bne.b	.e
	ifnd	AV
	move.w	(tm_1).l,$3e(a5)		; Tiertex's
	else
	jsr	(sx_hit_t).l			; (and the hit's sound, sfx.i)
	nop
	endc
	bra.w	.r
.e:
	ifd	AV
	jsr	(bk_hit).l			; (a hit: not a block, blocks.i)
	jsr	(pn_stop).l			; (a punch landing ends his move: spec.i)
	endc
	move.w	d0,d4				; (the move)
	bsr.b	dmg_strength			; d1 = strength
	subq.w	#1,d0				; (move - 1) x 3 + strength, in words
	mulu.w	#3,d0
	add.w	d1,d0
	add.w	d0,d0
	lea	dmg_push(pc),a0
	move.w	(a0,d0.w),d0
	mulu.w	(tm_1).l,d0			; walk steps
	ifd	AV
	jsr	(fs_push).l			; (his slot's, spec.i: Shepski's rearing twice, Maria's
						; hip check whole even blocked)
	endc
	ifnd	AV
	move.w	(tm_1).l,d3			; the stun
	else
	jsr	(sx_hit).l			; (and the hit's sound by its strength, sfx.i)
	endc
	cmp.w	#2,d1
	bne.b	.st
	move.w	(tm_2).l,d3
	ifd	AV
	jsr	(shake_hit).l			; (a strong blow: the jolt, wide.i)
	endc
.st:	move.w	d3,$3e(a5)
	lea	(push_left).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.sl
	addq.l	#2,a0
.sl:	move.w	d0,(a0)				; the steps, the rate: ceil(steps / stun), at most
	add.w	d3,d0				; PUSH_RATE (user: the charge's flung its victim off
	subq.w	#1,d0				; before the contact was seen)
	ext.l	d0
	divu.w	d3,d0
	cmp.w	#PUSH_RATE,d0
	bls.b	.rt
	moveq	#PUSH_RATE,d0
.rt:	move.w	d0,4(a0)
	move.w	#1,8(a0)			; (a blow's push: en_back_hit)
	cmp.w	#DM_BOTTLE,d4			; the attacker's recoil
	beq.b	.r
	cmp.w	#2,d1
	beq.b	.rc
	cmp.w	#EM_SWEEP,d4
	beq.b	.rc
	cmp.w	#EM_SPINSWEEP,d4
	beq.b	.rc
	cmp.w	#EM_CHARGE,d4
	bne.b	.r
.rc:
	ifd	AV
	jsr	(fs_recoil).l			; (his slot's, spec.i: Shepski's dash-bite landing, none)
	bne.b	.r
	endc
	lea	(push_recoil).l,a0		; (taken in its next updates, engine.i engine_fighter:
	cmpa.l	#D_002226,a6			; the contact is drawn first)
	beq.b	.ra
	addq.l	#2,a0
.ra:	move.w	(tm_1).l,(a0)
.r:	movem.l	(a7)+,d0-d4/a0
	rts

; $38D4 (in place of "tst.w d0 / beq.w L_003924"): Tiertex's, or with BALANCED the thrown bottle
; (its only caller then: L_003e34, d0 = 2).
dmg_entry:
	tst.w	d0
	beq.b	.r
	bsr.w	dmg_tiertex
	bne.b	L_0038da_t
	moveq	#DM_BOTTLE,d0
	bra.b	dmg_apply
.r:	rts
L_0038da_t:
	tst.w	d0				; Tiertex's (d0 = 0: none)
	beq.b	.r
	jmp	(L_0038da).l
.r:	rts

; d0 = the move (1 .. DM_BOTTLE), a6 the attacker, a5 the other: base (the character's) x strength
; x character / 100, x the defender's toughness / 100 (the damage it takes: user), x the computer's
; rise at this place (the player: 100) / 10000, rounded, at least 1; taken as Tiertex's (L_00391a: a
; point at a time, the hit sound for slot 1's).
dmg_apply:
	movem.l	d1-d3/a0,-(a7)
	bsr.w	dmg_strength
	lea	(slot_char).l,a0
	move.w	(a0,d2.w),d3			; the attacker's character
	add.w	d0,d0
	move.w	d3,-(a7)
	mulu.w	#2*DM_BOTTLE,d3			; its row of base points
	add.w	d3,d0
	move.w	(a7)+,d3
	lea	dmg_base(pc),a0
	move.w	-2(a0,d0.w),d0
	add.w	d1,d1
	lea	dmg_str(pc),a0
	mulu.w	(a0,d1.w),d0
	add.w	d3,d3
	ifd	AV
	jsr	(dmg_charf).l			; x its character's strength (dmg_char; Hans's belch: 100:
	nop					; fight_res.i, the same 8 bytes)
	else
	lea	dmg_char(pc),a0
	mulu.w	(a0,d3.w),d0
	endc
	divu.w	#100,d0
	andi.l	#$ffff,d0
	move.w	d2,d3				; the defender (the other slot): its toughness
	eori.w	#2,d3
	lea	(slot_char).l,a0
	move.w	(a0,d3.w),d3
	add.w	d3,d3
	lea	dmg_tough(pc),a0
	mulu.w	(a0,d3.w),d0
	divu.w	#100,d0
	andi.l	#$ffff,d0
	move.w	#100,d1
	tst.w	d2
	beq.b	.l
	cmpi.w	#GM_VERSUS,(game_mode).l	; (versus: two players)
	ifnd	AV
	beq.b	.l
	else
	bcc.b	.l				; (the remaster: the attract's demo too, demo.i)
	endc
	move.w	($42e).l,d2			; the computer: its rise at this place
	cmp.w	#9,d2
	bls.b	.p
	moveq	#9,d2
.p:	add.w	d2,d2
	lea	dmg_level(pc),a0
	move.w	(a0,d2.w),d1
.l:	mulu.w	d1,d0
	add.l	#5000,d0
	divu.w	#10000,d0
	tst.w	d0
	bne.b	.n
	moveq	#1,d0
.n:
	ifd	AV
	moveq	#0,d1			; a blocked blow's chip: the damage halved bk_chip times (a
	move.b	(bk_chip).l,d1		; strong blow, a bite: a quarter; a bottle: a half; blocks.i)
	beq.b	.f
	lsr.w	d1,d0
	bne.b	.f
	moveq	#1,d0
.f:
	endc
	movem.l	(a7)+,d1-d3/a0
	jmp	(L_00391a).l

	include	"moves.i"			; the tables (generated from content/moves.txt)
	even
