	ifne	OVL_PART
	even
; jumps.i - the remaster's own jumps (step 7, docs/step7_design.md; AV builds, the freed samples'
; block): each character's arcs, attack places, length, updates up and walk steps (content/moves.txt
; [jump] -> moves.i jump_tab), under GAMEPLAY ENHANCED in turbo; read by engine.i en_arc, en_landing,
; en_jump_x and the jump's start, and ai.i ai_arc. Under TIERTEX, or the original timing: today's jump.

; a6: ne and a0 = its character's jump_tab entry (moves.i: 16 bytes: the arcs, the attack places,
; the length, the updates up, the steps), in turbo under GAMEPLAY ENHANCED; else eq (today's jump).
en_jtab:
	tst.b	(turbo).l
	beq.b	.no
	tst.w	(opt_gameplay).l
	beq.b	.no
	move.l	d0,-(a7)
	jsr	(en_char).l
	lsl.w	#4,d0
	lea	(jump_tab).l,a0
	adda.w	d0,a0
	move.l	(a7)+,d0
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	ori.b	#4,ccr				; (eq)
	rts

en_rise:					; a6: a jump's updates going up, into +$1A
	move.l	a0,-(a7)
	bsr.b	en_jtab
	beq.b	.s
	move.l	d0,-(a7)
	moveq	#0,d0
	move.b	11(a0),d0
	move.w	d0,$1a(a6)
	move.l	(a7)+,d0
	bra.b	.x
.s:	move.w	(tm_rise).l,$1a(a6)
.x:	movea.l	(a7)+,a0
	rts
	endc
	ifne	RES_PART
	even

; A dive (moves.txt [jump]: its 4th number, the kind; user: Hans's fist-first dive, forward and down): the
; jump attack leaves the arc. Each update a forward step (en_jump_x) and DIVE_DY px down, its attack
; picture held (one hit, as any attack: hit_lock); on the floor, DIVE_REC updates of recovery. Kind 2, an
; elbow drop (user 2026-11-06: Hans's, on his side): straight down (no step), ELBOW_REC updates of
; recovery (user: he lands on his side too; 20 too long to play: 12, its victim lying 2, up first:
; hans.i HN_LIE; crouched through it, hans.i);
; a crouching block stops it too, its push then twice the blow's (blocks.i: a fighting chance, user).
DIVE_DY		equ	10
DIVE_FRAME	equ	2
DIVE_REC	equ	6
	ifd	AV
ELBOW_REC	equ	10			; (user 2026-11-13: 12 -> 9, then 10; with his strength 120 (moves.txt
	else					; [remaster]): model 24.8 -> 45.9% at 10, 50.8 at 9)
ELBOW_REC	equ	12
	endc
	endc
	ifne	OVL_PART
	even

en_dive_start:					; engine.i en_air, a jump attack just set: a dive?
	move.l	a0,-(a7)
	bsr.w	en_jtab
	beq.b	.r
	move.l	d0,-(a7)
	move.b	13(a0),d0			; (its kind)
	beq.b	.n
	bsr.w	dive_flag
	move.b	d0,(a0)
.n:	move.l	(a7)+,d0
.r:	movea.l	(a7)+,a0
	rts

; a6: eq if his dive is an elbow drop (kind 2: blocks.i)
dive_el:
	move.l	a0,-(a7)
	bsr.w	dive_flag
	cmpi.b	#2,(a0)
	movea.l	(a7)+,a0			; (movea keeps the flags)
	rts

; engine.i en_air, each update in the air: ne if a dive goes on (done here), else eq.
en_dive:
	move.l	a0,-(a7)
	bsr.b	dive_flag
	tst.b	(a0)
	beq.b	.no
	tst.w	$2a(a6)				; (its attack over, as when hit: no dive)
	bne.b	.on
	sf	(a0)
	bra.b	.no
.on:	clr.w	$1a(a6)				; (off the arc: no rising left, else it rose
	cmpi.b	#2,(a0)				; (an elbow drop: straight down)
	beq.b	.v
	jsr	(en_jump_x).l			; again once down)
.v:	addi.w	#DIVE_DY,$2(a6)
	cmpi.w	#EN_FLOOR,$2(a6)
	bcs.b	.air
	move.w	#EN_FLOOR,$2(a6)		; down: the recovery (the landing ends the attack)
	move.w	#DIVE_REC,$1e(a6)
	cmpi.b	#2,(a0)
	bne.b	.sf
	move.w	#ELBOW_REC,$1e(a6)
.sf:	sf	(a0)
	bra.b	.yes
.air:	move.w	#DIVE_FRAME,$4(a6)
	move.l	d0,-(a7)
	move.w	#EN_FLOOR,d0			; updates before the landing
	sub.w	$2(a6),d0
	ext.l	d0
	divu.w	#DIVE_DY,d0
	move.w	d0,$10(a6)
	subq.w	#3,d0				; 3 updates or more to the landing: frame 3 (user
	bcs.b	.f2				; 2026-11-13: Hans's roll into his elbow drop; Shepski's
	addq.w	#1,$4(a6)			; 3 his 2's picture)
.f2:	move.l	(a7)+,d0
.yes:	movea.l	(a7)+,a0
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	movea.l	(a7)+,a0
	ori.b	#4,ccr				; (eq)
	rts

dive_flag:					; a6: a0 -> its slot's dive flag
	lea	dive_on(pc),a0
	cmpa.w	#D_002226,a6
	beq.b	.r
	addq.l	#1,a0
.r:	rts
	endc
	ifne	RES_PART
	even
dive_on:	dc.b	0,0			; slot 1, slot 2: diving
	endc
	ifne	OVL_PART
	even
	even

; engine.i tick_side (turbo), GAMEPLAY ENHANCED: who is on the right by the fighters' middles, not by their
; backs (px: user, a jump landing past the other's middle did not cross: it had to clear the other's back,
; 80-100 px from touching, and a jump goes about 67; the landing's push then sent it back). A middle:
; the stance's (frame 15) half width ahead of px facing right; facing left (drawn from x + 16 - its
; width), the half width behind x + 16; the facing as the side says (not +8: a spin turns it a moment).
; Level: as it was. A fighter turned around by the change is mirrored about its middle, not about px + 8
; as drawing does: px moved by its width - 16 px, so its middle stays (else the turn moved the middle
; back across and the side flipped again every update: user, a flicker while jumping close). ne: $45E
; set (1: Kwon to the right); eq: the old rule's (TIERTEX). Held while a Brutus charges (side_held).
side_mid:
	movem.l	d0-d4/a0-a1,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.old
	moveq	#SH_UNDER,d0			; Shepski under the legs (shepski.i sh_under): the side
	cmp.w	(sh_state+SH_PHASE).l,d0	; held till he is past (facing on, he was moved to
	beq.b	.x				; where he would face back: a jump ahead); his turn
	cmp.w	(sh_state+SH_LEN+SH_PHASE).l,d0	; faces the other, both turned about their middles
	beq.b	.x
	move.w	($45e).w,d2			; the side so far (0: Kwon left, facing right)
	lea	(D_002226).w,a0
	lea	(KWON_DIR+SLOT_TABLE+15*8+2).l,a1
	move.w	d2,d3
	bsr.b	.mid
	move.w	d0,d1
	lea	(D_002276).w,a0
	lea	(ENEMY_DIR+SLOT_TABLE+15*8+2).l,a1
	move.w	d2,d3
	eori.w	#1,d3
	bsr.b	.mid
	cmp.w	d0,d1
	beq.b	.x				; (level: as it was)
	sgt	d4
	andi.w	#1,d4				; the side now
	cmp.w	d2,d4
	beq.b	.x
	bsr.b	side_held			; (a Brutus charging: held, crossed)
	beq.b	.x
	move.w	d4,($45e).w			; changed: both turn, about their middles
	lea	(D_002226).w,a0			; Kwon: facing left now if he is right
	lea	(KWON_DIR+SLOT_TABLE+15*8+2).l,a1
	move.w	d4,d3
	bsr.b	.turn
	lea	(D_002276).w,a0
	lea	(ENEMY_DIR+SLOT_TABLE+15*8+2).l,a1
	move.w	d4,d3
	eori.w	#1,d3
	bsr.b	.turn
.x:	movem.l	(a7)+,d0-d4/a0-a1
	andi.b	#$fb,ccr			; (ne)
	rts
.old:	movem.l	(a7)+,d0-d4/a0-a1
	ori.b	#4,ccr				; (eq)
	rts
.mid:	move.w	(a1),d0				; d3 = 1: facing left. Its stance's half width in
	lsl.w	#7,d0				; 1/16 px is W x 128
	tst.w	d3
	beq.b	.r
	neg.w	d0				; facing left: behind x + 16
	add.w	#16*16,d0
.r:	add.w	$4c(a0),d0
	rts
.turn:	move.w	(a1),d0				; d3 = 1: now facing left: px + (W x 16 - 16) px,
	lsl.w	#8,d0				; else px - that (1/16 px); x follows
	sub.w	#16*16,d0
	tst.w	d3
	bne.b	.t
	neg.w	d0
.t:	add.w	d0,$4c(a0)
	bpl.b	.p				; (never left of the screen: the clamp then
	clr.w	$4c(a0)				; does the rest)
.p:	move.w	$4c(a0),d0
	lsr.w	#7,d0
	move.w	d0,$0(a0)
	rts

; Called as the side would change (side_mid; side_orig, the original timing): eq if a Brutus (either slot) is in his
; charge (EM_CHARGE: the wind-up, the strides, a landed one's follow-through, brutus.i br_update), the side then
; held, crossed (side_x, blocks.i's: engine.i bx_settle, no body's push; user 2026-11-26: "Brutus is able to turn during a
; charge if the opponent appears behind him, either by jumping or via Shepski's crouched run"): his facing and his
; rush's way (engine.i engine_fighter, en_rush: by $45E) kept, the charge on its way, his horns before him; once it is
; over, both turn as ever. ne: the side changes.
side_held:
	cmpi.w	#EM_CHARGE,(D_002226+$20).w
	bne.b	.e
	cmpi.w	#CHAR_BRUTUS,(slot_char).l
	beq.b	.r
.e:	cmpi.w	#EM_CHARGE,(D_002276+$20).w
	bne.b	.r
	cmpi.w	#CHAR_BRUTUS,(slot_char+2).l
.r:	seq	(side_x).l			; (Scc keeps the flags)
	rts

; engine.i tick_side, the original timing (the remaster): $45E as L_002f68 (1: Kwon's x at the enemy's or right of
; it), held while a Brutus charges (side_held).
side_orig:
	lea	(D_002226).w,a6
	move.w	$0(a6),d0
	cmp.w	$50(a6),d0
	scc	d0
	andi.w	#1,d0
	cmp.w	($45e).w,d0
	beq.b	.r
	bsr.b	side_held
	beq.b	.r
	move.w	d0,($45e).w
.r:	rts

; (Miguel's, mg_res.i's: here for room, 2026-11-12, the box tables' area full with the packed files' table)
; a6 = a fighter: d0 = his middle (px, the world's: side_mid's, his stance's half width ahead of x)
mg_mid:
	movem.l	d1/d6/a3,-(a7)
	tst.b	(turbo).l
	beq.b	.o
	move.w	$4c(a6),d0
	lsr.w	#4,d0
	bra.b	.h
.o:	move.w	(a6),d0
	lsl.w	#3,d0
.h:	jsr	(mg_dir).l
	move.w	SLOT_TABLE+15*8+2(a3),d1	; his stance's half width: W words x 8
	lsl.w	#3,d1
	tst.w	$8(a6)
	beq.b	.r
	neg.w	d1
	add.w	#16,d1
.r:	add.w	d1,d0
	movem.l	(a7)+,d1/d6/a3
	rts
	endc
