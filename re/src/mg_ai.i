; mg_ai.i - Miguel's AI (miguel.i through his slot's FSX_LANDS / FSX_AIPLAN; model/ai.py mg_lands, the fetch;
; user 2026-11-08), resident (the content area: his slot's room), AV builds. Forward + fire his lunge in its
; reach, else his cape (at a standing one from MG_AI_NEAR + 16 px a read of the press on, held, the thrown
; object free; never at Igor: model MG_SHY, he ducks it and sweeps him fetching it); its ticks the motion's.
; His cape on the floor: walking to it (or a forward jump, past the other: his vault) while the other does
; not attack him nor stands in his reach (or is helpless).

MG_AI_T		equ	2			; the throw's ticks: the motion's (as Merkeva's missile)
MG_AI_NEAR	equ	64			; px: the cape from this on (+ 16 a read of the press)
MG_IGOR		equ	1			; (slot_char's: Igor)

; ai.i ai_lands (d0 the attack, d1 the stance, d2 the distance; a6 me, the AI's): forward + fire my cape out
; of my lunge's reach: ne, decided (ai_flag set, d3 ticks); else eq (ai.i's own: my lunge)
mg_ai_lands:
	tst.w	(opt_gameplay).l
	beq.b	.eq
	cmp.w	#EM_KICK,d0
	bne.b	.eq
	move.l	d0,-(a7)
	bsr.b	mg_ai_kick
	tst.w	d0
	movem.l	(a7)+,d0			; (movem keeps the flags)
	beq.b	.eq
	st	(ai_flag).l
	andi.b	#$fb,ccr			; (ne)
	rts
.eq:	ori.b	#4,ccr				; (eq)
	rts

; a6 me, d1 the stance, d2 the distance: d0 = 2 and d3 = its ticks if forward + fire is my cape from here,
; else 0 (my lunge, or nothing)
mg_ai_kick:
	movem.l	d1-d2/a0-a2,-(a7)
	lea	(ai_iv).l,a0			; ($A's interval, index 1, by stance: lo, hi)
	move.w	d1,d0
	addq.w	#1*2,d0
	lsl.w	#2,d0
	lea	(a0,d0.w),a1
	cmpi.w	#AI_NONE,(a1)
	beq.b	.c
	cmp.w	2(a1),d2
	ble.b	.no				; (in its reach: my lunge)
.c:	tst.w	d1				; at a standing one, not from near
	bne.b	.no
	move.w	(ai_rd).l,d0
	lsl.w	#4,d0
	add.w	#MG_AI_NEAR,d0
	cmp.w	d0,d2
	blt.b	.no
	bsr.w	mg_state
	tst.b	MG_CAPE(a2)			; (held)
	bne.b	.no
	tst.w	(D_002366+6).l			; (the thrown object free)
	bne.b	.no
	lea	(slot_char).l,a0		; (not at Igor)
	cmpa.l	#D_002226,a6
	bne.b	.o
	addq.l	#2,a0
.o:	cmpi.w	#MG_IGOR,(a0)
	beq.b	.no
	moveq	#MG_AI_T,d3
	moveq	#2,d0
	bra.b	.r
.no:	moveq	#0,d0
.r:	movem.l	(a7)+,d1-d2/a0-a2
	rts

; ai.i ai_plan_make (ai_fz.i ai_fz_plan, spec.i fs_aiplan; a6 me), d6 = the option, d5 = its strength: forward
; + fire my cape (mg_ai_kick, again at this strength's distance): down, forward, then the press with forward
; held: ne (made); else eq
mg_ai_plan:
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
	bsr.w	mg_ai_kick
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

; miguel.i mg_update (a6 Miguel, a2 his state): the AI's Miguel (slot 2, not versus, BALANCED), on his feet and
; free, his cape on the floor, the other not attacking him nor in his reach (or helpless): his stick to it (a
; forward jump close to the other when it lies past him: his vault, mg_vault); else as the AI chose
mg_ai_fetch:
	movem.l	d0-d3/a5,-(a7)
	cmpa.l	#D_002276,a6
	beq.b	.s2
	tst.b	(demo_on).l			; (the attract's demo fight: slot 1's too, demo.i)
	beq.w	.r
.s2:
	cmpi.w	#GM_VERSUS,(game_mode).l
	beq.w	.r
	tst.w	(opt_difficulty).l
	bne.w	.r
	cmpi.b	#MG_FLOOR,MG_CAPE(a2)
	bne.w	.r
	cmpi.w	#EN_FLOOR,$2(a6)
	bne.w	.r
	tst.w	$20(a6)
	bne.w	.r
	lea	(D_002226).l,a5			; the other
	jsr	(mg_mid).l			; d1: my middle, d0: his
	move.w	d0,d1
	move.l	a6,-(a7)
	movea.l	a5,a6
	jsr	(mg_mid).l
	movea.l	(a7)+,a6
	move.w	$3e(a5),d2			; helpless (hit, falling, lying, dazed): go
	or.w	$3c(a5),d2
	or.w	$40(a5),d2
	or.w	(hg_daze).l,d2
	bne.b	.go
	move.w	$20(a5),d2			; attacking: no
	or.w	$2a(a5),d2
	bne.b	.r
	move.w	d0,d2				; in his reach: no
	sub.w	d1,d2
	bpl.b	.p
	neg.w	d2
.p:	move.w	(ai_oreach).l,d3
	cmpi.w	#AI_NONE,d3
	beq.b	.go
	add.w	#16,d3
	cmp.w	d3,d2
	bls.b	.r
.go:	move.w	MG_CX(a2),d2
	moveq	#1,d3				; d3: towards the cape (1 right, 2 left)
	cmp.w	d1,d2
	bhi.b	.t
	moveq	#2,d3
.t:	cmp.w	d1,d0				; past him (the other between)?
	bcs.b	.ol
	cmp.w	d0,d2
	bls.b	.st
	bra.b	.past
.ol:	cmp.w	d0,d2
	bcc.b	.st
.past:	sub.w	d1,d0				; close: a forward jump (his vault)
	bpl.b	.q
	neg.w	d0
.q:	cmp.w	#MG_VTOUCH,d0
	bhi.b	.st
	bset	#3,d3
.st:	move.w	d3,$6(a6)
.r:	movem.l	(a7)+,d0-d3/a5
	rts

; pack.i draw_frame_new, a6 just drawn (spec.i fs_post, first): blinded by Miguel's cape (fs_kissed MG_KF, MG_KF_LOW:
; miguel.i mg_draw), his picture turned about his middle for the drawing undone (fs_vturn: the px moved), then
; the cape drawn over his head (the other side's slot, FSX_DRAW, a1 = 0: after)
fs_vpost:
	movem.l	d0-d1/a0-a1,-(a7)
	lea	fs_vturn(pc),a0
	cmpa.l	#D_002226,a6
	beq.b	.s
	addq.l	#2,a0
.s:	move.w	(a0),d0
	beq.b	.c
	clr.w	(a0)
	eori.w	#1,$8(a6)
	move.w	d0,d1
	asr.w	#3,d1
	sub.w	d1,(a6)
	lsl.w	#4,d0
	sub.w	d0,$4c(a6)
.c:	jsr	(fs_kflag).l
	move.b	(a0),d0
	andi.b	#$ff-(MG_KF_LOW-MG_KF),d0
	cmpi.b	#MG_KF,d0
	bne.b	.p
	suba.l	a1,a1
	jsr	(fs_draw).l
.p:	lea	(spec_char).l,a0		; no slot of his yet (the pre-fight screen: pfload.i loads them
	cmpa.l	#D_002226,a6			; after it), Miguel's held cape all the same (user 2026-11-09),
	beq.b	.sc				; his state anew (fs_state is cleared as the slots load)
	addq.l	#2,a0
.sc:	tst.w	(a0)
	bpl.b	.r
	jsr	(en_char).l
	cmp.w	#CHAR_MIGUEL_,d0
	bne.b	.r
	move.l	a2,-(a7)
	jsr	(mg_state).l
	clr.b	MG_CAPE(a2)			; (MG_HELD)
	movea.l	(a7)+,a2
	jsr	(mg_post).l
.r:	movem.l	(a7)+,d0-d1/a0-a1
	rts
fs_vturn:	dc.w	0,0			; (each side's: miguel.i mg_draw)

; engine.i bx_cross, first: a Miguel vaulting off the other (miguel.i mg_vault): ne, d4 = 1 (they pass, as both
; in the air do); else eq (d4 kept)
mg_vpass:
	movem.l	d0/a0-a1,-(a7)
	lea	(slot_char).l,a0
	lea	(fs_state+MG_VLT).l,a1
	moveq	#2-1,d0
.s:	cmpi.w	#CHAR_MIGUEL_,(a0)+
	bne.b	.n
	tst.b	(a1)
	bne.b	.y
.n:	lea	FS_SLEN(a1),a1
	dbf	d0,.s
	movem.l	(a7)+,d0/a0-a1
	ori.b	#4,ccr				; (eq)
	rts
.y:	moveq	#1,d4
	movem.l	(a7)+,d0/a0-a1
	andi.b	#$fb,ccr			; (ne)
	rts

; (moved from mg_res.i, 2026-11-10: the free area past the box tables full, the packed files' table grown)
; a6 = Miguel, a2 = his state: frames 18 and 20 swapped in his table (directory, entry, boxes) while he
; holds the cape (his dodge shown for a block, blocks.i / guard.i BK_FRAME), back when he does not
mg_swap:
	movem.l	d0-d1/d6/a0-a1/a3,-(a7)
	bsr.b	mg_dir				; (below; short: the content area is full)
	move.l	BK_FRAME*4(a3),d1		; swapped now? Read off the table itself: frame 18's block is the
	cmp.l	MG_DODGE*4(a3),d1		; earlier of the two in his sheet, so its pointer the lower one unless
	shi	d1				; they are exchanged. (MG_SWAP said so till 2026-11-17: his state is
	tst.b	MG_CAPE(a2)			; cleared with every fight, spec.i spec_in, but his pictures stay
	seq	d0				; loaded from one fight of a game to the next: after a fight ended
	cmp.b	d1,d0				; cape in hand the table was exchanged and the flag clear, and the
	beq.b	.r				; next fight had the two the wrong way round: the user's "dodges using
						; his parry frame when he actually has the cape". d0: want, held.
						; MG_SWAP is no longer written: no room, and nothing reads it)
	lea	BK_FRAME*4(a3),a0		; the directory's pointers
	lea	MG_DODGE*4(a3),a1
	moveq	#4/2-1,d1
	bsr.b	.x
	lea	SLOT_TABLE(a3),a0		; the entries (8 bytes)
	lea	MG_DODGE*8(a0),a1
	lea	BK_FRAME*8(a0),a0
	moveq	#8/2-1,d1
	bsr.b	.x
	lea	SLOT_BOXES(a3),a0		; the boxes (BX_REC)
	lea	MG_DODGE*BX_REC(a0),a1
	lea	BK_FRAME*BX_REC(a0),a0
	moveq	#BX_REC/2-1,d1
	bsr.b	.x
.r:	movem.l	(a7)+,d0-d1/d6/a0-a1/a3
	rts
.x:	move.w	(a0),d0				; (d1 + 1 words exchanged)
	move.w	(a1),(a0)+
	move.w	d0,(a1)+
	dbf	d1,.x
	rts

; a6 = a fighter: a3 = his slot's directory, d6 = its mirror offset (mg_res.i's; here, the content area:
; 2026-11-10, the box tables' area full with Helga's "Hebbes!" packed file's entry)
mg_dir:
	lea	(KWON_DIR).l,a3
	move.l	(slot_mofs).l,d6
	cmpa.l	#D_002226,a6
	beq.b	.r
	lea	(ENEMY_DIR).l,a3
	move.l	(slot_mofs+4).l,d6
.r:	rts
