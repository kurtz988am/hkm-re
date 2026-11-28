; ai_fz.i - the new AI's (ai.i) Franz (the remaster, GAMEPLAY ENHANCED; user 2026-11-03), resident: the fight's
; half has no room left (ovl_fight.i); called from ai.i, in a fight only (its variables in the overlay, reached
; by absolute addresses). The model: model/ai.py (kn.fz, Know.fz_lands, AI.dodge). His landing rules are in his
; slot (franz.i fz_ai_lands).

; ai_attack_options, d6 = an attack: ne if Franz cannot take it now (the model's kn.fz conditions): fire +
; forward is his keg if charged, a throw if down was held lately (not the smack then); the keg only charged,
; his throws and lob not from near; none with one flying, cooling down, in his AI's gap after a throw
; (AI_FZ_GAP), the keg not at one in the air; the splash not with one flying.
ai_fz_opts:
	movem.l	d0/a0,-(a7)
	cmpi.w	#CHAR_FRANZ,(ai_kchar).l
	bne.w	.ok
	tst.w	(opt_gameplay).l
	beq.b	.ok
	lea	(charge_frames+2).l,a0		; (slot 2's)
	cmp.w	#EM_KICK,d6
	bne.b	.nk
	cmpi.w	#CHARGE_FRAMES,(a0)
	bcc.b	.no
	tst.w	(fs_state+FS_SLEN+FZ_DN).l
	bne.b	.no
	bra.b	.ok
.nk:	cmp.w	#A_SPLASH,d6
	bne.b	.ns
	tst.w	(D_002366+6).l
	bne.b	.no
	tst.w	(fs_state+FS_SLEN+FZ_SCOOL).l	; (its lock-out, franz.i FZ_SCOOL)
	bne.b	.no
	bra.b	.ok
.ns:	cmp.w	#A_FZTHROW,d6
	bcs.b	.ok
	cmp.w	#A_KEG,d6
	bhi.b	.ok
	tst.w	(D_002366+6).l			; one flying, cooling down, the gap
	bne.b	.no
	tst.w	(fr_cool).l
	bne.b	.no
	tst.w	(ai_fzgap).l
	bne.b	.no
	cmp.w	#A_KEG,d6
	bne.b	.nt
	cmpi.w	#CHARGE_FRAMES,(a0)
	bcs.b	.no
	tst.b	(ai_oair).l
	bne.b	.no
	bra.b	.ok
.nt:	cmpi.w	#AI_CLOSE,(ai_dist).l
	bcs.b	.no
.ok:	movem.l	(a7)+,d0/a0
	ori.b	#4,ccr				; (eq)
	rts
.no:	movem.l	(a7)+,d0/a0
	andi.b	#$fb,ccr			; (ne)
	rts

; ai_v16_make, a1 = ai_v16 (user 2026-11-03: no punch of his): back + fire his tray smack, the high kick's;
; forward + fire his wallet, a light punch's (franz.i: whatever the press); fire his towel snap, the punch's,
; its push twice (fz_push); his throws and lob the bottle's by strength, the keg a medium one and half
; a strong smack's (a takedown); the splash the strong smack it sets up
ai_fz_v16:
	cmpi.w	#CHAR_FRANZ,(ai_kchar).l
	bne.b	.r
	tst.w	(opt_gameplay).l
	beq.b	.r
	move.l	((EM_KICK-1)*3)*2(a1),((EM_SPINKICK-1)*3)*2(a1)	; the smack
	move.w	((EM_KICK-1)*3+2)*2(a1),((EM_SPINKICK-1)*3+2)*2(a1)
	move.w	((EM_PUNCH-1)*3)*2(a1),d0	; the wallet
	move.w	d0,((EM_KICK-1)*3)*2(a1)
	move.w	d0,((EM_KICK-1)*3+1)*2(a1)
	move.w	d0,((EM_KICK-1)*3+2)*2(a1)
	lea	(dmg_push).l,a0			; the snap: + the punch's push x 32 / 5
	moveq	#3-1,d1
.sn:	move.w	((EM_PUNCH-1)*3)*2(a0),d0
	lsl.w	#5,d0
	ext.l	d0
	divu.w	#5,d0
	add.w	d0,((EM_PUNCH-1)*3)*2(a1)
	addq.l	#2,a0
	addq.l	#2,a1
	dbf	d1,.sn
	subq.l	#6,a1
	move.l	((A_BOTTLE_HI-1)*3)*2(a1),((A_FZTHROW-1)*3)*2(a1)
	move.w	((A_BOTTLE_HI-1)*3+2)*2(a1),((A_FZTHROW-1)*3+2)*2(a1)
	move.l	((A_BOTTLE_HI-1)*3)*2(a1),((A_LOB-1)*3)*2(a1)
	move.w	((A_BOTTLE_HI-1)*3+2)*2(a1),((A_LOB-1)*3+2)*2(a1)
	move.w	((EM_SPINKICK-1)*3+2)*2(a1),d0
	move.w	d0,((A_SPLASH-1)*3)*2(a1)
	lsr.w	#1,d0
	add.w	((A_BOTTLE_HI-1)*3+1)*2(a1),d0
	move.w	d0,((A_KEG-1)*3)*2(a1)
.r:	rts

; ai_other_options, d1 = my character, d4 = the distance: Franz backing off to charge his keg, far off (as
; Brutus); d1 kept
ai_fz_backoff:
	cmp.w	#CHAR_FRANZ,d1
	bne.b	.r
	tst.w	(opt_gameplay).l
	beq.b	.r
	lea	(charge_frames+2).l,a0
	cmpi.w	#CHARGE_FRAMES,(a0)
	bcc.b	.r
	cmp.w	#100,d4
	ble.b	.r
	tst.b	(ai_oair).l
	bne.b	.r
	move.w	(ai_bold).l,d0
	mulu.w	#77,d0
	lsr.l	#8,d0
	add.w	#AI_KEG_CHG,d0
	moveq	#O_BACKOFF,d1
	jsr	(ai_offer).l
	jsr	(ai_char_a6x).l
.r:	rts

; ai_plan_make, d6 = the option, d5 its strength, d4 its fire tick (a dodge's: its ticks), d2 / d3 = forward /
; back: Franz's plans, his keg's dodges; ne if made. First my slot's (spec.i fs_aiplan: Sagan's run).
ai_fz_plan:
	jsr	(fs_aiplan).l
	bne.w	.y
	cmp.w	#A_FZTHROW,d6			; his throw: down, crouched through the press, forward
	bne.b	.nft				; at its read (franz.i FZ_DN)
	moveq	#4,d0
	moveq	#0,d1
	jsr	(ai_step).l
	moveq	#4,d0
	move.w	d2,d1
	jsr	(ai_press).l
	bra.b	.y
.nft:	cmp.w	#A_KEG,d6			; his keg: back held (the charge kept), forward at its
	bne.b	.nkg				; read
	move.w	d3,d0
	move.w	d2,d1
	jsr	(ai_press).l
	bra.b	.y
.nkg:	cmp.w	#A_LOB,d6			; his lob: down + back + fire
	bne.b	.nlb
	moveq	#4,d0
	move.w	d3,d1
	or.w	d0,d1
	jsr	(ai_press).l
	bra.b	.y
.nlb:	cmp.w	#A_SPLASH,d6			; his splash: three quick taps (the third kept while
	bne.b	.nsp				; he punches: franz.i fz_mash)
	moveq	#3-1,d7
.sl:	moveq	#0,d0
	moveq	#2,d1
	jsr	(ai_step).l
	moveq	#0,d1
	jsr	(ai_step).l
	dbf	d7,.sl
	jsr	(ai_step).l
	bra.b	.y
.nsp:	cmp.w	#O_BLOCKKEG,d6			; the keg: a crouching block until it is there (down + back:
	bne.b	.nbk				; Merkeva's standing one) ...
	addq.w	#6-1,d4
	moveq	#4,d0
	or.w	d3,d0
	moveq	#0,d1
.bl:	jsr	(ai_step).l
	dbf	d4,.bl
	bra.b	.y
.nbk:	cmp.w	#O_JUMPKEG,d6			; ... or over it, towards him
	bne.b	.n
	moveq	#8,d0
	or.w	d2,d0
	moveq	#0,d1
	jsr	(ai_step).l
.y:	andi.b	#$fb,ccr			; (ne)
	rts
.n:	ori.b	#4,ccr				; (eq)
	rts

; ai_dodge, his thrown one seen (d5 its kind, FR_MAT on; d4 its x, d1 my px, d6 its y from the floor): d3 its
; ticks to me (to its contact: middles apart less both half widths, by its speed), d6 / d7 its box's rows;
; eq: not dodged (the lob)
ai_fz_seen:
	cmp.w	#FR_LOB,d5
	beq.b	.n
	add.w	#24,d1				; |its x + 10 - (my px + 24)| - 30 (at least 0) x 5
	add.w	#10,d4				; / (24 x its speed)
	sub.w	d1,d4
	bpl.b	.a
	neg.w	d4
.a:	sub.w	#30,d4
	bpl.b	.b
	moveq	#0,d4
.b:	mulu.w	#5,d4
	lea	ai_fzfly-FR_MAT*3(pc),a1
	move.w	d5,d0
	mulu.w	#3,d0
	adda.w	d0,a1
	moveq	#0,d0
	move.b	(a1)+,d0
	mulu.w	#24,d0
	divu.w	d0,d4
	move.w	d4,d3
	move.b	(a1)+,d0			; its box's rows from its y
	ext.w	d0
	move.w	d6,d7
	add.w	d0,d6
	move.b	(a1),d0
	ext.w	d0
	add.w	d0,d7
	andi.b	#$fb,ccr			; (ne)
	rts
.n:	ori.b	#4,ccr				; (eq)
	rts

; ai_dodge, his keg (or Miguel's cape, user 2026-11-09: no one blocked it) seen hitting me standing (d3 its
; ticks to me, as seen): a crouching block (the keg's only one but Merkeva's standing one: franz.i fz_fly, his
; down + back; the cape any block stops, miguel.i mg_blocked: the AI's plan the crouching one), as seen my
; reaction ago, else over it towards him: d1 = O_BLOCKKEG / O_JUMPKEG, d3 its ticks; eq: none
ai_fz_keg:
	move.w	d3,d4
	sub.w	(ai_react).l,d4
	moveq	#CAN_CROUCH,d0
	jsr	(en_can).l
	bne.b	.cr
	cmp.w	#FR_KEG,d5			; (Merkeva, who never crouches: the keg; the cape not, though his
						; block would stop it: Miguel's one answer to him, user 2026-11-26)
	bne.b	.j
	cmpi.w	#CHAR_MERKEVA,(ai_kchar).l
	bne.b	.j
.cr:	tst.w	(opt_gameplay).l
	beq.b	.j
	cmpi.w	#CHAR_SHEPSKI,(ai_kchar).l
	beq.b	.j
	cmp.w	#10,d4
	bgt.b	.j
	move.w	d4,d3
	bpl.b	.p
	moveq	#0,d3
.p:	moveq	#O_BLOCKKEG,d1
	bra.b	.y
.j:	cmp.w	#FR_CAPE,d5			; (the cape: never jumped into)
	beq.b	.n
	moveq	#CAN_JUMP,d0
	jsr	(en_can).l
	beq.b	.n
	cmp.w	#2,d4
	blt.b	.n
	cmp.w	#8,d4
	bgt.b	.n
	move.w	d4,d3
	moveq	#O_JUMPKEG,d1
.y:	andi.b	#$fb,ccr			; (ne)
	rts
.n:	ori.b	#4,ccr				; (eq)
	rts

ai_fzfly:	dc.b	3,-10,-2, 2,-14,-2, 2,-10,-2	; his by kind (FR_MAT ..): speed (x units a pass), its box's
		dc.b	2,-20,-2, 1,-18,0, 2,-28,2	; rows from its y (franz.i fz_speed, fz_boxes); then
		dc.b	MK_SPEED,-12,-2			; Merkeva's missile (FR_MISSILE: merkeva.i mk_fly; ducked)
		dc.b	2,-24,0				; Miguel's cape (FR_CAPE: miguel.i mg_fly; any block stops it)
	even

; ---- his AI's answers (user 2026-11-03; the model: ai.py FZ_AA, FZ_BACKOFF_DROP, FZ_JUMP_RECORD) ------------
AI_FZ_AA	equ	36			; a jumper coming in: the snap or the lob at him, its score
AI_JPAID	equ	25			; updates after his landing a jump-in of mine counts as lost if hit

; ai_tick, before ai_observe (a6 me, a5 him): my jump-in under way (ai_jopen 1 in the air, 2 landed: ai_jland
; updates since): won as he reels, lost as I do, nothing once AI_JPAID updates after the landing
ai_fz_tick:
	tst.b	(ai_jopen).l
	beq.b	.r
	tst.w	$3e(a5)
	beq.b	.nw
	tst.b	(ai_johit).l
	bne.b	.nw
	addq.w	#1,(ai_jwon).l
	bra.b	.c
.nw:	tst.w	$3e(a6)
	beq.b	.nl
	addq.w	#1,(ai_jlost).l
.c:	sf	(ai_jopen).l
	rts
.nl:	cmpi.b	#2,(ai_jopen).l
	bne.b	.f
	addq.w	#1,(ai_jland).l
.f:	cmpi.w	#EN_FLOOR,$2(a6)
	bne.b	.r
	tst.w	$1a(a6)
	bne.b	.r
	cmpi.b	#2,(ai_jopen).l
	beq.b	.p
	move.b	#2,(ai_jopen).l			; (landed now)
	clr.w	(ai_jland).l
	rts
.p:	cmpi.w	#AI_JPAID,(ai_jland).l
	bls.b	.r
	sf	(ai_jopen).l
.r:	rts

; ai_decide, the option just picked (ai_last): Franz's jump-in, its outcome followed (ai_fz_tick)
ai_fz_pick:
	cmpi.b	#A_JUMPIN,(ai_last).l
	bne.b	.r
	cmpi.w	#CHAR_FRANZ,(ai_kchar).l
	bne.b	.r
	tst.w	(opt_gameplay).l
	beq.b	.r
	move.b	#1,(ai_jopen).l
	tst.w	$3e(a5)
	sne	(ai_johit).l
.r:	rts

; ai_attack_options, d6 = an attack, d0 = its score so far: Franz's jump-in x its record this round
; ((won + 1) x 256 / (won + lost + 2) >> 7)
ai_fz_jrec:
	cmp.w	#A_JUMPIN,d6
	bne.b	.r
	cmpi.w	#CHAR_FRANZ,(ai_kchar).l
	bne.b	.r
	tst.w	(opt_gameplay).l
	beq.b	.r
	movem.l	d1-d2,-(a7)
	moveq	#0,d1
	move.w	(ai_jwon).l,d1
	addq.w	#1,d1
	lsl.l	#8,d1
	move.w	(ai_jwon).l,d2
	add.w	(ai_jlost).l,d2
	addq.w	#2,d2
	divu.w	d2,d1
	mulu.w	d1,d0
	lsr.l	#7,d0
	movem.l	(a7)+,d1-d2
.r:	rts

; ai_decide, a plan under way: Franz backing off to charge his keg, he seen in the air: the plan dropped (eq)
ai_fz_drop:
	cmpi.b	#O_BACKOFF,(ai_last).l
	bne.b	.n
	cmpi.w	#CHAR_FRANZ,(ai_kchar).l
	bne.b	.n
	movem.l	d0-d1/a0,-(a7)
	move.w	(ai_react).l,d0			; the snapshot seen
	move.w	(ai_hn).l,d1
	subq.w	#1,d1
	bmi.b	.k
	cmp.w	d1,d0
	bls.b	.s
	move.w	d1,d0
.s:	jsr	(ai_snap).l
	cmpi.w	#EN_FLOOR,2(a0)
	beq.b	.k
	clr.w	(ai_pn).l
	movem.l	(a7)+,d0-d1/a0
	ori.b	#4,ccr				; (eq: dropped)
	rts
.k:	movem.l	(a7)+,d0-d1/a0
.n:	andi.b	#$fb,ccr			; (ne)
	rts

; ai.i ai_block_opts (the remaster): ne if he is in the air coming at me: seen in the air, nearer (as seen my
; reaction ago) than 3 snapshots before, as ai_fz_aa reads a jumper (user 2026-11-10: the AI quicker to block
; a jump-in, by what it sees; the model: ai.py AIR_BLOCK 'toward', px_toward)
ai_toward:
	tst.b	(ai_oair).l
	beq.b	.r
	movem.l	d0-d3/a0-a1,-(a7)
	move.w	(ai_react).l,d0			; the snapshot seen (k) and 3 before it
	move.w	(ai_hn).l,d1
	subq.w	#1,d1
	cmp.w	d1,d0
	bls.b	.s
	move.w	d1,d0
.s:	move.w	d1,d2
	sub.w	d0,d2
	cmp.w	#3,d2
	blt.b	.no
	movea.l	a6,a1				; my px
	jsr	(ai_px).l
	lsr.w	#4,d1
	move.w	d1,d3
	jsr	(ai_snap).l
	move.w	(a0),d2				; |his px then - mine|
	sub.w	d3,d2
	bpl.b	.a
	neg.w	d2
.a:	addq.w	#3,d0
	jsr	(ai_snap).l
	move.w	(a0),d1				; |3 before - mine|
	sub.w	d3,d1
	bpl.b	.b
	neg.w	d1
.b:	cmp.w	d1,d2
	bge.b	.no
	movem.l	(a7)+,d0-d3/a0-a1
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	movem.l	(a7)+,d0-d3/a0-a1
.r:	ori.b	#4,ccr				; (eq)
	rts

; ai_other_options, d4 = the distance: Franz's answer to a jumper coming in (seen in the air, within 170 px,
; nearer than 3 snapshots before): near (his snap's reach + 32 px) the snap (fire, medium), else the lob
; (medium: a takedown) if one may fly. Helga's (user 2026-11-11: jump-ins most of what Franz and Merkeva land on
; her; model 59.2 -> 63.1%): within AI_HG_AA_D px, seen rising, her crouching punch at him (light: its fist
; 51-59 px up)
AI_HG_AA	equ	54			; (model ai.py HG_AA_SCORE: a block's 38 at her caution, and 20)
AI_HG_AA_D	equ	140
ai_fz_aa:
	tst.w	(opt_gameplay).l
	beq.w	.r
	tst.b	(ai_oair).l
	beq.w	.r
	cmpi.w	#CHAR_HELGA,(ai_kchar).l
	bne.b	.fz
	cmp.w	#AI_HG_AA_D,d4
	bgt.w	.r
	bra.b	.go
.fz:	cmpi.w	#CHAR_FRANZ,(ai_kchar).l
	bne.w	.r
	cmp.w	#170,d4
	bgt.w	.r
.go:	movem.l	d0-d3/a0-a1,-(a7)
	move.w	(ai_react).l,d0			; the snapshot seen (k) and 3 before it
	move.w	(ai_hn).l,d1
	subq.w	#1,d1
	cmp.w	d1,d0
	bls.b	.s
	move.w	d1,d0
.s:	move.w	d1,d2
	sub.w	d0,d2
	cmp.w	#3,d2
	blt.w	.x
	movea.l	a6,a1				; my px
	jsr	(ai_px).l
	lsr.w	#4,d1
	move.w	d1,d3
	jsr	(ai_snap).l
	move.w	(a0),d2				; |his px then - mine|
	sub.w	d3,d2
	bpl.b	.a
	neg.w	d2
.a:	addq.w	#3,d0
	jsr	(ai_snap).l
	move.w	(a0),d1				; |3 before - mine|
	sub.w	d3,d1
	bpl.b	.b
	neg.w	d1
.b:	cmp.w	d1,d2
	bge.b	.x
	cmpi.w	#CHAR_HELGA,(ai_kchar).l
	bne.b	.fzo
	move.w	2(a0),d3			; Helga: him seen rising (his y then above 3 before's; user
	subq.w	#3,d0				; 2026-11-11: else he lands before her blow, seen late)
	jsr	(ai_snap).l
	cmp.w	2(a0),d3
	bls.b	.x
	move.w	#AI_HG_AA,d0			; her crouching punch
	moveq	#EM_CPUNCH,d1
	moveq	#0,d2
	moveq	#0,d3
	jsr	(ai_offer).l
	bra.b	.x
.fzo:	lea	(ai_iv).l,a0			; his punch's (the snap's) reach, standing
	moveq	#0,d1
	cmpi.w	#AI_NONE,(a0)
	beq.b	.h
	move.w	2(a0),d1
.h:	add.w	#32,d1
	moveq	#AI_FZ_AA,d0
	moveq	#1,d2
	moveq	#0,d3
	cmp.w	d1,d4
	bgt.b	.lob
	moveq	#EM_PUNCH,d1
	jsr	(ai_offer).l
	bra.b	.x
.lob:	tst.w	(D_002366+6).l
	bne.b	.x
	tst.w	(fr_cool).l
	bne.b	.x
	moveq	#A_LOB,d1
	jsr	(ai_offer).l
.x:	movem.l	(a7)+,d0-d3/a0-a1
.r:	rts
