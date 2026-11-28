; igor.i - Igor's own moves (user 2026-10-31: Sambo and the rifle; AV builds), GAMEPLAY ENHANCED. His slot
; (spec.i: the common layout, fs_*: assembled by build.py for SPEC_A and SPEC_B). His pictures
; (content/frames.txt): forward + fire his rifle-butt strike (frame 10: his high kick's move, picture and
; damage), but in close, where it lands (ig_close), his headbutt (frame 20, the high kick's damage); his
; punch (Tiertex's raised rifle, frame 14) a bayonet lunge, stepping in (user: no reach); back +
; fire in close (IG_REACH past the headbutt's: the back walks him off, user; he steps in): the hip throw (frame 21; user: Street Fighter's throws, the classic answer to a blocker):
; the other over his back, landing behind him lying (spec.i fs_down_go: lying, then rising, the fall
; backwards); unblockable; not Brutus (half a ton of bull), nor one in the air, hit or down; IG_COOL_T
; updates apart; the spin kick's points, medium whatever the press. His jump attack (user: two pictures, a flying kick's time): a
; flying knee (frame 2), then a flying scissor (frame 17; 22 and 23 are the walk's), a light blow
; whatever the press: landing (not blocked), it takes the other down (falling, lying, rising).

	include	"igor_h.i"
	include	"brutus_h.i"

IG_COOL_T	equ	40			; updates between two throws
IG_REACH	equ	16			; px: the throw's reach past the headbutt's (the back pressed
						; for it walks him off; user: as Maria's backfist)

	dc.w	CHAR_IGOR_			; his slot (spec.i: the common layout, FSX_*)
	bra.w	ig_update
	bra.w	ig_move
	bra.w	ig_push
	dc.w	$b040,$4e75			; (hit)
	dc.w	$b040,$4e75			; (draw)
	dc.w	$b040,$4e75			; (recoil)
	dc.w	$b040,$4e75			; (post)
	bra.w	ig_ai_lands
	bra.w	ig_special
	dc.w	$b040,$4e75			; (fly)
	dc.w	$b040,$4e75			; (ai plan)

; a6 = Igor: a2 = his state
ig_state:
	lea	(fs_state).l,a2
	cmpa.l	#D_002226,a6
	beq.b	.r
	lea	FS_SLEN(a2),a2
.r:	rts

; a6 = Igor: a5 = the other
ig_other:
	lea	(D_002226).l,a5
	cmpa.l	a5,a6
	bne.b	.r
	lea	(D_002276).l,a5
.r:	rts

; engine.i engine_fighter, every update of a6 (a5 the other): anyone's daze or knockdown first (spec.i
; fs_daze: ne, the update done), then the throw's flight (the other over him: IG_FLY updates, an arc, then
; down behind him, lying) and its cooldown: eq (the engine goes on).
ig_update:
	jsr	(fs_daze).l
	beq.b	.free
	rts
.free:	movem.l	d0-d2/a2/a5,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.r
	bsr.b	ig_state
	tst.w	$20(a6)				; no move: the next one his own again
	bne.b	.mv
	clr.l	IG_THR(a2)			; (IG_THR, IG_HB)
.mv:	tst.w	IG_COOL(a2)
	beq.b	.c
	subq.w	#1,IG_COOL(a2)
.c:	move.w	IG_IN(a2),d0			; closing in or gripping: slipped (spec.i fs_slip),
	or.w	IG_GR(a2),d0			; a miss
	beq.b	.nin
	bsr.w	ig_other
	exg	a5,a6
	jsr	(fs_gripped).l
	exg	a5,a6
	bne.b	.held
	clr.w	IG_IN(a2)
	clr.w	IG_GR(a2)
	bra.w	.r
.held:	tst.w	IG_GR(a2)			; gripping: the lift when it is up
	beq.b	.cin
	subq.w	#1,IG_GR(a2)
	beq.b	.fly
	bra.w	.r
.cin:	bsr.w	ig_meet				; closing in: their bodies meet, or the last step: the
	bne.b	.go				; grip
	subq.w	#1,IG_IN(a2)
	beq.b	.go
	jsr	(fs_xget).l
	move.w	$0(a5),d0
	cmp.w	$0(a6),d0
	bcc.b	.rt
	sub.w	#12*16,d1
	bra.b	.st
.rt:	add.w	#12*16,d1
.st:	jsr	(fs_xset).l
	bra.w	.r
.go:	clr.w	IG_IN(a2)
	move.w	#IG_GRIP,IG_GR(a2)
	bra.w	.r
.fly:	bsr.w	ig_fly
	bra.w	.r
.nin:	move.w	IG_T(a2),d0
	beq.w	.r
	bsr.w	ig_other
	movem.l	a0/a6,-(a7)			; (the other no longer lifted, his phase over while
	movea.l	a5,a6				; Igor was stopped: no flight)
	jsr	(fs_dslot).l
	cmpi.w	#5,(a0)
	movem.l	(a7)+,a0/a6			; (movem keeps the flags)
	beq.b	.fl
	clr.w	IG_T(a2)
	bra.w	.r
.fl:
	addq.w	#1,IG_T(a2)
	cmp.w	#IG_FLY,d0
	bcc.b	.land
	move.w	IG_EX(a2),d1			; x: from IG_SX to IG_EX
	sub.w	IG_SX(a2),d1
	muls.w	d0,d1
	divs.w	#IG_FLY,d1
	add.w	IG_SX(a2),d1
	bsr.b	.x
	moveq	#0,d1
	move.b	ig_arc-1(pc,d0.w),d1
	move.w	#EN_FLOOR,d2
	sub.w	d1,d2
	move.w	d2,$2(a5)
	exg	a5,a6				; (lowered by his stagger's own raise: the same arc for
	jsr	(fs_rise).l			; everyone, spec.i)
	exg	a5,a6
	bra.b	.r
.land:	clr.w	IG_T(a2)
	move.w	IG_EX(a2),d1
	bsr.b	.x
	move.w	#EN_FLOOR,$2(a5)
	bsr.w	ig_damage
	tst.w	$3c(a5)				; his last point: the engine's fall (spec.i fs_floor
	bne.b	.r				; lets it be)
	moveq	#3,d0				; lying (spec.i)
	jsr	(fs_down_go).l
.r:	movem.l	(a7)+,d0-d2/a2/a5
	cmp.w	d0,d0				; (eq)
	rts
.x:	bsr.b	ig_kr
	exg	a5,a6				; (spec.i: his centre there, within the arena)
	jsr	(fs_cset).l
	exg	a5,a6
; a6 = Igor, in his update: $45E flipped if he is slot 2's, and back. In his update it is a6's side (hkm.s
; L_002f88); spec.i fs_cget, fs_cset read it as slot 1's: from slot 2, the computer's side in the story and
; the gauntlet, both centres were mirrored and the thrown one landed 96 px off (headless 2026-11-27; as
; shepski.i sh_kr)
ig_kr:	cmpa.w	#D_002226,a6
	beq.b	.r
	eori.w	#1,($45e).w
.r:	rts
ig_arc:		dc.b	14,28,34,28,14		; px up, the flight's updates 1 .. IG_FLY - 1
	even

; a6 = Igor, a5 the other, a2 his state: the throw starts: the other held (spec.i: gripped); Igor closes
; in (ig_update: 12 px an update till their bodies meet, IG_IN_T at most; user: not from too far), grips
; him IG_GRIP updates (a fresh press up or away slips it: a miss, his pose to its end), then he
; flies to the other side of him (his centre mirrored about Igor's; kept within the arena as he flies)
ig_grab:
	move.w	#IG_IN_T,IG_IN(a2)		; (ig_update: in to him, then the flight)
	jsr	(en_landed).l			; (a throw: no whiff, engine.i)
	move.l	d0,-(a7)
	moveq	#1,d0				; thrown (spec.i: held, the thrower moves him)
	jsr	(fs_down_go).l
	move.l	(a7)+,d0
	rts

; a6 = Igor, a5 the other, a2 his state: the flight starts: from his centre to it mirrored about Igor's
ig_fly:
	movem.l	d0-d1,-(a7)
	clr.w	IG_IN(a2)
	move.w	#1,IG_T(a2)
	bsr.b	ig_kr				; ($45E as slot 1's)
	jsr	(fs_cget).l			; (spec.i: centres, 1/16 px, either timing)
	move.w	d1,d0
	add.w	d0,d0				; 2 x Igor's
	exg	a5,a6
	jsr	(fs_cget).l
	exg	a5,a6
	bsr.b	ig_kr
	move.w	d1,IG_SX(a2)
	sub.w	d1,d0				; his, mirrored about Igor's (spec.i fs_cset: within
	move.w	d0,IG_EX(a2)			; the arena)
	moveq	#5,d0				; lifted (spec.i: his stagger, user), its feet on the
	jsr	(fs_down_go).l			; floor (its raise undone) till the arc lifts him
	move.w	#EN_FLOOR,$2(a5)
	exg	a5,a6
	jsr	(fs_rise).l
	exg	a5,a6
	movem.l	(a7)+,d0-d1
	rts

; a6 = Igor, a5 the other: the throw's landing, the spin kick's points at medium strength (damage.i),
; its sound
ig_damage:
	movem.l	d0-d7/a0-a6,-(a7)
	clr.w	$4a(a6)
	clr.w	($464).l
	cmpa.l	#D_002226,a6
	beq.b	.k
	move.w	#2,($464).l
.k:	move.w	$20(a6),-(a7)
	move.w	$a(a6),-(a7)
	move.w	#EM_SPINKICK,$20(a6)
	move.w	#1,$a(a6)			; (medium whatever the press: a takedown, user)
	moveq	#1,d0
	jsr	(damage).l
	move.w	(a7)+,$a(a6)
	move.w	(a7)+,$20(a6)
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; a6 = Igor: ne if his headbutt would land from here (frame 20's boxes on the other's body: engine.i
; bx_touching); his throw's reach too
ig_close:
	movem.l	d0-d7/a0-a6,-(a7)
	bsr.w	ig_other
	move.w	$4(a6),d7
	move.w	#20,$4(a6)
	jsr	(bx_touching).l
	sne	d0
	move.w	d7,$4(a6)
	tst.b	d0
	movem.l	(a7)+,d0-d7/a0-a6		; (movem keeps the flags)
	rts

; a6 = Igor: ne if their bodies meet (frame 21's boxes on him: his throw's closing in)
ig_meet:
	movem.l	d0-d7/a0-a6,-(a7)
	bsr.w	ig_other
	move.w	$4(a6),d7
	move.w	#21,$4(a6)
	jsr	(bx_touching).l
	sne	d0
	move.w	d7,$4(a6)
	tst.b	d0
	movem.l	(a7)+,d0-d7/a0-a6		; (movem keeps the flags)
	rts

; a6 = Igor: ne if his throw reaches him: his headbutt's boxes on him from IG_REACH px nearer (ig_close),
; as he is now and as he will be held (spec.i fd_frame: $10; user 2026-11-26: a crouching block's
; picture reached past it, the grip short of him)
ig_reach:
	movem.l	d0-d1/a5,-(a7)
	bsr.w	ig_other
	move.w	$0(a6),-(a7)
	move.w	$4c(a6),-(a7)
	jsr	(fs_xget).l
	move.w	$0(a5),d0
	cmp.w	$0(a6),d0
	bcc.b	.rt
	sub.w	#IG_REACH*16,d1
	bra.b	.s
.rt:	add.w	#IG_REACH*16,d1
.s:	move.w	d1,$4c(a6)
	asr.w	#7,d1
	move.w	d1,$0(a6)
	bsr.w	ig_close
	sne	d0
	beq.b	.no
	move.w	$4(a5),-(a7)
	move.w	#$10,$4(a5)
	bsr.w	ig_close
	sne	d0
	move.w	(a7)+,$4(a5)
.no:	move.w	(a7)+,$4c(a6)
	move.w	(a7)+,$0(a6)
	tst.b	d0
	movem.l	(a7)+,d0-d1/a5			; (movem keeps the flags)
	rts

; a5 = the other: ne if he can be thrown: on the floor, not hit, falling, lying, celebrating or down
; (spec.i fs_down), not in a move of his own (user 2026-11-02: Franz thrown in his towel snap), not Brutus
ig_throwable:
	movem.l	d0/a0/a6,-(a7)
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.b	.no
	move.w	$3e(a5),d0
	or.w	$3c(a5),d0
	or.w	$40(a5),d0
	or.w	$42(a5),d0
	or.w	$1a(a5),d0			; (going up in a jump)
	or.w	$20(a5),d0			; (in a move)
	bne.b	.no
	movea.l	a5,a6
	jsr	(en_char).l
	cmp.w	#CHAR_BRUTUS_,d0
	beq.b	.no
	movem.l	(a7)+,d0/a0/a6
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	movem.l	(a7)+,d0/a0/a6
	ori.b	#4,ccr				; (eq)
	rts

; engine.i en_special, d4 the move about to start: back + fire in close (his spin kick's input: no
; spin kick of his), the other throwable, cooled down: the throw (a punch's id, IG_THR: its record)
ig_special:
	cmp.w	#EM_SPINKICK,d4
	bne.b	.r
	tst.w	(opt_gameplay).l
	beq.b	.r
	movem.l	a2/a5,-(a7)
	bsr.w	ig_state
	tst.w	IG_COOL(a2)
	bne.b	.x
	move.w	IG_T(a2),d0
	or.w	IG_IN(a2),d0
	or.w	IG_GR(a2),d0
	bne.b	.x
	bsr.w	ig_other
	bsr.w	ig_throwable
	beq.b	.x
	bsr.w	ig_reach
	beq.b	.x
	move.w	#-1,IG_THR(a2)
	move.w	#IG_COOL_T,IG_COOL(a2)
	bsr.w	ig_grab
	moveq	#EM_PUNCH,d4
.x:	movem.l	(a7)+,a2/a5
.r:	rts

; engine.i en_move, a2 the move's slot, a0 its record: his own records: the throw, the headbutt (his
; high kick's start in close: kept to its end, IG_HB; en_move runs more than once a start), the jump
; attack (knee, then scissor)
ig_move:
	tst.w	(opt_gameplay).l
	beq.b	.r
	movem.l	d0/a1-a2,-(a7)
	lea	$20(a6),a1
	cmpa.l	a1,a2
	beq.b	.fl
	tst.w	2(a2)				; the jump attack: past the knee, the scissor: a light
	beq.b	.jk				; blow whatever the press (user: a takedown, not damage)
	clr.w	$a(a6)
.jk:	lea	mv_jsc_o(pc),a0
	bra.b	.pick
.fl:	bsr.w	ig_state			; (a1: the slot, a2: his state)
	tst.w	IG_THR(a2)
	beq.b	.nt
	lea	mv_throw_o(pc),a0
	bra.b	.pick
.nt:	cmpi.w	#EM_PUNCH,(a1)			; his punch (Tiertex's raised rifle): a bayonet lunge,
	bne.b	.nj				; stepping in (EN_RUSH; user: no reach)
	lea	mv_jab_o(pc),a0
	bra.b	.pick
.nj:	cmpi.w	#EM_KICK,(a1)
	bne.b	.x
	move.w	2(a1),d0			; d0: 0 on its first update
	or.w	4(a1),d0
	bne.b	.hb
	bsr.w	ig_close
	beq.b	.hb
	move.w	#-1,IG_HB(a2)
.hb:	tst.w	IG_HB(a2)
	beq.b	.x
	lea	mv_head_o(pc),a0
.pick:	tst.b	(turbo).l			; (turbo: the record in ticks, IG_RT after it)
	beq.b	.x
	lea	IG_RT(a0),a0
.x:	movem.l	(a7)+,d0/a1-a2
.r:	rts

; damage.i push_set, a6 the attacker, a5 the other, d0 the push: his scissor landing (not blocked, not
; his last point) takes him down: falling, lying, rising (spec.i), no push
ig_push:
	cmpi.w	#$11,$4(a6)
	bne.b	.r
	tst.b	(bk_now).l
	bne.b	.r
	tst.w	$3c(a5)
	bne.b	.r
	moveq	#2,d0				; falling (spec.i)
	jsr	(fs_down_go).l
	moveq	#0,d0
.r:	rts

; ai.i ai_lands (d0 the attack, d1 the stance, d2 the distance; a6 me, the AI's): forward + fire in close
; my headbutt (frame 20's reach, ai_iv's $14: it lands), else ai.i's own (my butt strike); my throw in
; close (IG_REACH past the headbutt's), if I can throw him (cooled down, he throwable); my punch's lunge
; (2 walk steps an update, 2 updates): ne, decided (ai_flag if it lands, d3 ticks);
; else eq (the model: ai.py Know.ig_lands)
ig_ai_lands:
	movem.l	d0-d2/d4-d7/a0-a2/a5,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.eq
	move.w	d0,d7
	lea	(ai_iv).l,a0			; by frame index and stance: lo, hi
	moveq	#6*2,d0				; ($14's: the headbutt's)
	add.w	d1,d0
	lsl.w	#2,d0
	lea	(a0,d0.w),a1
	cmp.w	#EM_KICK,d7
	bne.b	.nk
	cmpi.w	#AI_NONE,(a1)
	beq.w	.eq
	cmp.w	2(a1),d2
	bgt.w	.eq
	moveq	#0,d3				; close: the headbutt lands
	cmp.w	(a1),d2
	bge.b	.f
	moveq	#2,d3
.f:	st	(ai_flag).l
	bra.w	.ne
.nk:	cmp.w	#EM_PUNCH,d7			; the lunge: 2 walk steps an update, 2 updates
	bne.b	.np				; (maria.i's backfist)
	move.w	d1,d0				; ($E's: index 0)
	lsl.w	#2,d0
	lea	(a0,d0.w),a1
	cmpi.w	#AI_NONE,(a1)
	beq.w	.ne
	move.w	d2,d0
	sub.w	#4*EN_SPEED/16,d0
	tst.b	(turbo).l
	bne.b	.pt
	move.w	d2,d0
	sub.w	#16,d0
.pt:	cmp.w	2(a1),d0
	bgt.w	.ne
	moveq	#2,d3
	st	(ai_flag).l
	bra.w	.ne
.np:	cmp.w	#A_THROW,d7
	bne.w	.eq
	bsr.w	ig_state
	tst.w	IG_COOL(a2)
	bne.w	.ne
	move.w	IG_T(a2),d0
	or.w	IG_IN(a2),d0
	or.w	IG_GR(a2),d0
	bne.w	.ne
	bsr.w	ig_other
	bsr.w	ig_throwable
	beq.w	.ne
	cmpi.w	#AI_NONE,(a1)
	beq.w	.ne
	move.w	2(a1),d0			; (its reach: IG_REACH past the headbutt's, on him as he is and
	cmp.w	6*2*4+2(a0),d0			; as he will be held, ig_reach: his stance's, its boxes his
	ble.b	.h				; held picture's)
	move.w	6*2*4+2(a0),d0
.h:	add.w	#IG_REACH,d0
	cmp.w	d0,d2
	bgt.w	.ne
	moveq	#0,d3
	st	(ai_flag).l
.ne:	movem.l	(a7)+,d0-d2/d4-d7/a0-a2/a5
	andi.b	#$fb,ccr			; (ne)
	rts
.eq:	movem.l	(a7)+,d0-d2/d4-d7/a0-a2/a5
	ori.b	#4,ccr				; (eq)
	rts

; His moves' records (engine.i: steps, recovery, flags; per step frame, ticks, flags), passes then
; (IG_RT on) ticks: \1 / \2 = 1 / 2 passes; the throw's picture through the flight (IG_FLY updates,
; either timing); the jump attack two pictures (user: a flying kick's time, the knee long enough to be
; seen: turbo a tick over it): the knee \5, the scissor \6, then his jump picture; his punch a lunge (the
; punch's timing, its picture stepping in at twice the walk till it lands: engine.i EN_RUSH).
ig_moves	macro
mv_head\4:	dc.b	2,\1,1<<EN_CLEARJ,0,	$14,\1,0,0,	EN_KEEP,\2,0,0
mv_throw\4:	dc.b	2,\2,1<<EN_CLEARJ,0,	$15,IG_IN_T+IG_GRIP+IG_FLY,0,0,	EN_KEEP,\2,0,0
mv_jsc\4:	dc.b	3,0,0,0,	2,\5,0,0,	$11,\6,0,0,	0,\1,0,0
mv_jab\4:	dc.b	2,\1,0,0,	$e,\1,1<<EN_RUSH,0,	EN_KEEP,\2,0,0
	endm
	ig_moves	1,2,3,_o,1,1
IG_RT	equ	*-mv_head_o
	ig_moves	2,3,5,_t,2,2
	even
