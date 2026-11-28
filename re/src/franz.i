; franz.i - Franz's own moves (user 2026-11-02: a beer-hall waiter who never touches anyone, his tray's drinks
; never spilt; AV builds), GAMEPLAY ENHANCED. His slot (spec.i: the common layout, fs_*: assembled by build.py
; for SPEC_A and SPEC_B). His pictures (content/frames.txt; user 2026-11-03: no punch, he touches no one):
; fire his towel snap (the punch's place and timing, frame 14: warding one off, a shove twice the
; punch's); fire + forward the waiter's wallet on its chain (frame 10, the longer reach: a light punch's worth
; whatever the press, little push, to keep one away); fire + back the tray smack (frame 20, dashing in:
; engine.i EN_RUSH; the high kick's damage, a big push); the third snap begun within MASH_T updates the beer
; splash (frame 21: a short splash that dazes, spec.i fs_daze, the dazed one soaked: fz_draw); fire + down +
; back the stein lob (frame 17: a Masskrug in an arc, onto jumpers and those coming in; medium or strong, one
; in the air taken down); down, then forward + fire a throw (the pointing arm, frame 3), straight, low
; enough to hit a standing Brutus, over any crouch: by the press, a beer mat, a Brezn or a bottle (the
; strongest); back held (as Brutus's charge: charge_frames, spec.i), then forward + fire the keg roll
; (frame 5: on the floor, taking down whoever it meets but a crouching block, or Merkeva's standing one,
; cleared by a jump). His props (props.i: the thrown object's frames) and their flights here (fz_fly, each
; pass: slots.i fr_fly). His side's tests "cmpa.w #D_002226": below $8000, the word sign-extended, the same
; test as cmpa.l's in 2 bytes fewer (his slot full; as ctl.i pl_cpu).

	include	"franz_h.i"
	include	"brutus_h.i"			; (CHARGE_FRAMES, CHARGE_KEEP: the keg's charge)
	include	"merkeva_h.i"			; (his character: the keg's block)

MASH_T		equ	25			; updates: three light snaps begun within them, the splash (a
						; punch takes ~6: three in a row ~1 s)
DN_T		equ	10			; updates: down held this lately, forward + fire a throw
FZ_COOL_T	equ	10			; passes between two of his throws (user: shorter than the
						; bottle's 15)
FZ_THROW_Y	equ	61			; a throw's bottom row above the floor: its box 63-71 (Brutus
						; standing 64, the highest crouch 62: content.py's boxes)
SPLASH_LIFE	equ	3			; passes the splash flies (16 px each)
PR_MAT		equ	0			; his props (build.py PROPS: frames, 4 a turn)
PR_BREZN	equ	4
PR_KRUG		equ	8
PR_KEG		equ	12
PR_SPLASH	equ	16			; (17: flipped, flying left)
PR_BOTTLE	equ	18			; (19: its tumble's other: Tiertex's fx 4, 5 once)

	dc.w	CHAR_FRANZ_			; his slot (spec.i: the common layout, FSX_*)
	bra.w	fz_update
	bra.w	fz_move
	bra.w	fz_push
	dc.w	$b040,$4e75			; (hit)
	bra.w	fz_draw
	dc.w	$b040,$4e75			; (recoil)
	dc.w	$b040,$4e75			; (post)
	bra.w	fz_ai_lands
	bra.w	fz_special
	bra.w	fz_fly
	dc.w	$b040,$4e75			; (ai plan)

; a6 = Franz: a2 = his state
fz_state:
	lea	(fs_state).l,a2
	cmpa.w	#D_002226,a6
	beq.b	.r
	lea	FS_SLEN(a2),a2
.r:	rts

; engine.i engine_fighter, every update of a6: anyone's daze or knockdown first (spec.i fs_daze: ne, the update
; done); then his windows (the snaps', down's) and the keg's charge (as Brutus's, brutus.i): eq.
fz_update:
	jsr	(fs_daze).l
	beq.b	.free
	rts
.free:	movem.l	d0-d1/a0/a2,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.r
	bsr.b	fz_state
	tst.w	$20(a6)				; no move: the next one the engine's again
	bne.b	.nb
	clr.w	FZ_MV(a2)
.nb:	tst.w	FZ_SCOOL(a2)			; (the splash's lock-out)
	beq.b	.sc
	subq.w	#1,FZ_SCOOL(a2)
.sc:	tst.w	FZ_MT(a2)
	beq.b	.nm
	subq.w	#1,FZ_MT(a2)
	bne.b	.nm
	clr.w	FZ_MASH(a2)
	clr.w	FZ_MW(a2)
.nm:	bsr.w	fz_mash
	btst	#2,$7(a6)			; down held: the throw's window open
	beq.b	.nd
	move.w	#DN_T,FZ_DN(a2)
	bra.b	.ch
.nd:	tst.w	FZ_DN(a2)
	beq.b	.ch
	subq.w	#1,FZ_DN(a2)
.ch:	lea	(charge_frames).l,a0		; the keg's charge (brutus.i br_update's)
	cmpa.w	#D_002226,a6
	beq.b	.s
	addq.l	#2,a0
.s:	moveq	#2,d1				; back: left when he is left of the other
	tst.w	($45e).l
	beq.b	.b
	moveq	#1,d1
.b:	move.w	$6(a6),d0
	and.w	d1,d0
	beq.b	.let
	move.w	(tm_frames).l,d0
	add.w	d0,(a0)
	cmpi.w	#255,(a0)
	bls.b	.k
	move.w	#255,(a0)
.k:	clr.w	4(a0)
	bra.b	.r
.let:	cmpa.w	#D_002226,a6			; the player's fire down or waiting: on hold
	bne.b	.ai
	tst.b	(fire_down).l
	bne.b	.r
	tst.b	(fire2_down).l
	bne.b	.r
	tst.b	(fire_pend).l
	bne.b	.r
	tst.b	(fire2_pend).l
	bne.b	.r
	bra.b	.age
.ai:	jsr	(slot2_held).l			; slot 2: player 2's button, or the new AI's
	bne.b	.r
.age:	move.w	(tm_frames).l,d0
	add.w	d0,4(a0)
	cmpi.w	#CHARGE_KEEP,4(a0)
	bls.b	.r
	clr.w	(a0)
.r:	moveq	#0,d0				; (eq)
	movem.l	(a7)+,d0-d1/a0/a2		; (movem keeps the flags)
	rts

; fz_update, a2 his state: presses kept for after while he punches (qol.i fire_waits: the player's; the AI
; decides when free) count with the punches begun in the window, standing fire only (the stick let go); the
; third cuts in (user 2026-11-03: not after the punches it waited for): the splash at once, his punch over,
; the kept press dropped.
fz_mash:
	movem.l	d0-d1/a0-a1,-(a7)
	lea	(fire_waits).l,a0
	cmpa.w	#D_002226,a6
	beq.b	.s
	addq.l	#1,a0
.s:	move.b	(a0),d0
	sf	(a0)
	tst.w	FZ_MT(a2)			; (the window: a punch begun)
	beq.w	.r
	tst.b	d0
	beq.w	.r
	move.w	$6(a6),d1
	and.w	#$f,d1
	bne.w	.r
	ext.w	d0
	add.w	d0,FZ_MW(a2)
	move.w	FZ_MASH(a2),d0
	add.w	FZ_MW(a2),d0
	cmp.w	#3,d0
	bcs.b	.r
	move.w	$3e(a6),d0			; hit, falling, lying, celebrating, in the air: no
	or.w	$3c(a6),d0
	or.w	$40(a6),d0
	or.w	$42(a6),d0
	bne.b	.r
	cmpi.w	#EN_FLOOR,$2(a6)
	bne.b	.r
	clr.l	FZ_MASH(a2)
	clr.w	FZ_MW(a2)
	moveq	#FR_SPLASH,d1
	bsr.w	fz_launch
	beq.b	.r				; (one flying: the punches go on)
	lea	(fire_frames+6).l,a0		; the kept press dropped
	cmpa.w	#D_002226,a6
	beq.b	.k
	lea	(p2_frames+6).l,a0
.k:	sf	(a0)
	move.w	#FZM_SPLASH,FZ_MV(a2)		; the splash's move, as engine.i en_start
	move.w	#EM_PUNCH,$20(a6)
	clr.l	$22(a6)
	lea	mv_splash_o(pc),a1
	tst.b	(turbo).l
	beq.b	.t
	lea	FZ_RT(a1),a1
.t:	move.b	1(a1),d0
	ext.w	d0
	move.w	d0,$1e(a6)
.r:	movem.l	(a7)+,d0-d1/a0-a1
	rts

; engine.i en_special, d4 the move about to start (a6 Franz): fire + forward, the keg (charged), a throw
; (down lately) or the wallet; fire + down + back, the stein lob (user 2026-11-02; fire + down + forward the
; crouching punch); fire + back, the tray smack; fire, the engine's punch (his towel snap's picture), the
; third quickly the beer splash. A thrown one already flying, or his cooldown: no throw, no keg, no lob (d4 0),
; a punch for the splash.
fz_special:
	tst.w	(opt_gameplay).l
	beq.w	.r
	movem.l	d0-d1/a0/a2,-(a7)
	bsr.w	fz_state
	cmp.w	#EM_PUNCH,d4			; another move: the splash's window closed
	beq.b	.pw
	clr.l	FZ_MASH(a2)
	clr.w	FZ_MW(a2)
.pw:	cmp.w	#EM_KICK,d4
	bne.b	.nk
	lea	(charge_frames).l,a0
	cmpa.w	#D_002226,a6
	beq.b	.c
	addq.l	#2,a0
.c:	cmpi.w	#CHARGE_FRAMES,(a0)
	bcs.b	.nc
	clr.w	(a0)				; the keg roll
	moveq	#FR_KEG,d1
	moveq	#FZM_KEG,d0
	bra.w	.go
.nc:	tst.w	FZ_DN(a2)			; a throw: by the press, a beer mat, a Brezn, a bottle
	beq.b	.sm
	clr.w	FZ_DN(a2)
	moveq	#FR_MAT,d1
	add.w	$a(a6),d1
	cmp.w	#FR_FBOT,d1
	bls.b	.th
	moveq	#FR_FBOT,d1
.th:	moveq	#FZM_THROW,d0
	bra.w	.go
.sm:	move.w	#FZM_WALLET,FZ_MV(a2)		; the wallet: a light punch's worth (its reach the
	moveq	#EM_PUNCH,d4			; point, not its blow)
	clr.w	$a(a6)
	bra.w	.x
.nk:	cmp.w	#EM_SWEEP,d4			; fire + down + forward: the crouching punch (the
	bne.b	.nw				; sweep's picture is the keg roll's)
	moveq	#EM_CPUNCH,d4
	bra.w	.x
.nw:	cmp.w	#EM_SPINSWEEP,d4		; fire + down + back: the stein lob (by the press)
	bne.b	.np
	move.w	$a(a6),FZ_LOBS(a2)
	moveq	#FR_LOB,d1
	moveq	#FZM_LOB,d0
	bra.b	.go
.np:	cmp.w	#EM_SPINKICK,d4			; fire + back: the tray smack (the high kick's damage:
	bne.b	.pu				; his record by FZ_MV, fz_move)
	moveq	#EM_KICK,d4
	move.w	#FZM_SMACK,FZ_MV(a2)
	bra.b	.x
.pu:	cmp.w	#EM_PUNCH,d4
	bne.b	.x
	tst.w	$a(a6)				; a light snap only (a quick tap; user 2026-11-03: three
	beq.b	.lt				; hard ones made a splash): a harder one starts afresh
	clr.l	FZ_MASH(a2)
	clr.w	FZ_MW(a2)
	bra.b	.x
.lt:	tst.w	FZ_SCOOL(a2)			; the splash's lock-out (user 2026-11-03: until his daze
	beq.b	.ct				; is over, or would have been): a snap, not counted
	clr.l	FZ_MASH(a2)
	clr.w	FZ_MW(a2)
	bra.w	.x
.ct:	tst.w	FZ_MT(a2)			; a punch: the window opens with the first
	bne.b	.w
	move.w	#MASH_T,FZ_MT(a2)
.w:	addq.w	#1,FZ_MASH(a2)
	clr.w	FZ_MW(a2)			; (a kept press, if any: this one)
	cmpi.w	#3,FZ_MASH(a2)
	bcs.b	.x
	clr.l	FZ_MASH(a2)
	moveq	#FR_SPLASH,d1
	bsr.w	fz_launch
	beq.b	.x				; (none: a punch)
	move.w	#FZM_SPLASH,FZ_MV(a2)
	bra.b	.x
.go:	bsr.w	fz_launch
	bne.b	.ok
	moveq	#0,d4				; (one flying, or cooling down: nothing)
	bra.b	.x
.ok:	move.w	d0,FZ_MV(a2)
.x:	movem.l	(a7)+,d0-d1/a0/a2
.r:	tst.w	d4
	rts

; a6 = Franz, d1 = the kind (FR_*): his thrown object, towards the other (slots.i: one at a time, D_002366);
; eq if one is already flying or he is cooling down.
fz_launch:
	movem.l	d0-d2/a0-a2,-(a7)
	lea	(D_002366).l,a1
	tst.w	$6(a1)
	bne.w	.busy
	cmp.b	#FR_SPLASH,d1			; (the splash: its lock-out, FZ_SCOOL, held while it
	bne.b	.cl				; flies: fz_fly)
	bsr.w	fz_state
	tst.w	FZ_SCOOL(a2)
	bne.w	.busy
	move.w	#255,FZ_SCOOL(a2)
	bra.b	.nc
.cl:
	tst.w	(fr_cool).l
	bne.w	.busy
	move.w	#FZ_COOL_T,(fr_cool).l
.nc:	lea	(D_002276).l,a2
	cmpa.l	a2,a6
	bne.b	.o
	lea	(D_002226).l,a2
.o:	move.l	a2,(fr_target).l
	move.b	d1,(fr_kind).l
	jsr	(fz_thrown).l			; (its whiff: spared if it lands in time, fz_res.i)
	lea	fz_hand-FR_MAT(pc),a0		; from his hand in its picture (user: the keg where his
	moveq	#0,d2				; arm is), towards the other
	move.b	(a0,d1.w),d2
	move.w	(a6),d0
	cmp.w	(a2),d0
	bcc.b	.l
	lsl.w	#3,d0				; (px: his back edge)
	move.w	#1,$3e(a1)
	add.w	d2,d0
	bra.b	.x
.l:	lsl.w	#3,d0
	move.w	#2,$3e(a1)			; facing left: drawn flipped, to his x + 16 px
	add.w	#16,d0
	sub.w	d2,d0
	lea	fz_wide-FR_MAT(pc),a0
	move.b	(a0,d1.w),d2
	sub.w	d2,d0
.x:	asr.w	#3,d0
	bpl.b	.x0
	moveq	#0,d0
.x0:	move.w	d0,(a1)
	clr.w	$8(a1)
	clr.w	$10(a1)				; (its passes flown)
	move.w	#255,$6(a1)			; (its own end: fz_fly)
	moveq	#0,d2				; its first frame: a prop of his side's
	cmpa.w	#D_002226,a6
	beq.b	.sd
	moveq	#32,d2
.sd:	add.w	#PROP_FRAME,d2
	move.w	#EN_FLOOR-FZ_THROW_Y,d0		; its height
	cmp.b	#FR_MAT,d1			; (PR_MAT: the first)
	beq.b	.set
.k1:	cmp.b	#FR_BREZN,d1
	bne.b	.k2
	add.w	#PR_BREZN,d2
	bra.b	.set
.k2:	cmp.b	#FR_FBOT,d1
	bne.b	.k3
	add.w	#PR_BOTTLE,d2			; (the bottle: its two, in turn: fz_fly)
	bra.b	.set
.k3:	move.w	#EN_FLOOR-72,d0			; (from his hand up)
	cmp.b	#FR_LOB,d1
	bne.b	.k4
	add.w	#PR_KRUG,d2
	bra.b	.set
.k4:	move.w	#EN_FLOOR,d0
	cmp.b	#FR_KEG,d1
	bne.b	.k5
	add.w	#PR_KEG,d2
	bra.b	.set
.k5:	move.w	#EN_FLOOR-58,d0			; the splash, from his chalice (its mouth ~64 px up)
	add.w	#PR_SPLASH,d2
	cmpi.w	#2,$3e(a1)
	bne.b	.set
	addq.w	#1,d2
.set:	move.w	d0,$2(a1)
	move.w	d2,$4(a1)
	moveq	#1,d0
	bra.b	.r
.busy:	moveq	#0,d0
.r:	movem.l	(a7)+,d0-d2/a0-a2		; (movem keeps the flags)
	rts

; engine.i en_move, a2 the move's slot, a0 its record: his own (FZ_MV) on the floor; in a jump his towel
; snap whichever the attack (frames 2 / 3: user 2026-11-02, no spinning one).
fz_move:
	tst.w	(opt_gameplay).l
	beq.b	.r
	movem.l	d0/a1-a2,-(a7)
	lea	$20(a6),a1
	cmpa.l	a1,a2
	beq.b	.fl
	lea	mv_jsnap_o(pc),a0
	bra.b	.pk
.fl:	bsr.w	fz_state
	move.w	FZ_MV(a2),d0
	beq.b	.x
	subq.w	#1,d0
	mulu.w	#12,d0
	lea	mv_smack_o(pc),a0
	adda.w	d0,a0
.pk:	tst.b	(turbo).l			; (turbo: the records in ticks, FZ_RT on)
	beq.b	.x
	lea	FZ_RT(a0),a0
.x:	movem.l	(a7)+,d0/a1-a2
.r:	rts

; damage.i push_set, a6 the attacker, a5 the other, d0 the push: his tray smack's and his towel snap's
; doubled (user 2026-11-03: the snap wards one off, a move to gain distance; three times was too much)
fz_push:
	cmpi.w	#$14,$4(a6)
	beq.b	.d
	cmpi.w	#$e,$4(a6)
	bne.b	.r
.d:	add.w	d0,d0
.r:	rts

; spec.i fs_draw: a6 soaked by his splash (resident: fz_res.i fz_soak; his slot is full)
fz_draw:
	jmp	(fz_soak).l

; slots.i fr_fly, a pass of his thrown object (a1 = D_002366, a6 = Franz): it flies (its kind's way: straight,
; an arc, along the floor; the props turning a quarter a pass), leaves the arena or ends (the lob on the
; floor, the splash short), or meets the other's body (his boxes: engine.i bx_on_body): the hit, its damage
; by the kind (a throw by its weight, the thrower's strength: dmg_strength) unless blocked (blocks.i
; bk_bottle; the keg only by a crouching block, or Merkeva's standing one): the splash dazes, no damage
; (spec.i), the keg takes him down.
fz_fly:
	movem.l	d0-d7/a0-a6,-(a7)
	moveq	#0,d7
	move.b	(fr_kind).l,d7			; d7: the kind
	moveq	#2,d1				; d1: its speed (x units a pass)
	cmp.b	#FR_MAT,d7
	bne.b	.sp
	moveq	#3,d1				; (a beer mat: quicker)
.sp:	cmp.b	#FR_KEG,d7
	bne.b	.sp1
	moveq	#1,d1				; (the keg: slower, a jump clears it)
.sp1:	cmpi.w	#1,$3e(a1)
	beq.b	.m
	neg.w	d1
.m:	add.w	d1,(a1)
	addq.w	#1,$10(a1)			; its passes
	move.w	(a1),d0				; off the arena: gone
	bmi.w	.gone
	cmp.w	(arena_w).l,d0
	bcc.w	.gone
	cmp.b	#FR_FBOT,d7			; its picture: the bottle's two (PR_BOTTLE), a prop's next quarter
	bne.b	.tn
	eori.w	#1,$4(a1)
	bra.b	.y
.tn:	cmp.b	#FR_SPLASH,d7
	beq.b	.y
	move.w	$4(a1),d0
	moveq	#3,d2
	and.w	d0,d2
	sub.w	d2,d0
	addq.w	#1,d2
	tst.w	d1
	bpl.b	.tr
	subq.w	#2,d2
.tr:	and.w	#3,d2
	add.w	d2,d0
	move.w	d0,$4(a1)
.y:	cmp.b	#FR_LOB,d7			; the lob: its arc, then gone on the floor
	bne.b	.ns
	move.w	$10(a1),d0
	cmp.w	#LOB_N,d0
	bcc.w	.gone
	lea	fz_arc-1(pc),a0
	moveq	#0,d2
	move.b	(a0,d0.w),d2
	move.w	#EN_FLOOR,d0
	sub.w	d2,d0
	move.w	d0,$2(a1)
	bra.b	.hit
.ns:	cmp.b	#FR_SPLASH,d7			; the splash: short
	bne.b	.hit
	cmpi.w	#SPLASH_LIFE,$10(a1)
	bhi.w	.gone
.hit:	movea.l	(fr_target).l,a2
	move.w	$3c(a2),d0			; falling, lying or celebrating: over him
	or.w	$40(a2),d0
	or.w	$42(a2),d0
	bne.w	.r
	lea	(bx_a).l,a3			; its box: by the kind
	lea	fz_boxes-8(pc),a0
	move.w	d7,d0
	sub.w	#FR_MAT-1,d0
	lsl.w	#3,d0
	adda.w	d0,a0				; (x0, x1 from its x; y0, y1 from its y)
	move.w	(a1),d0
	lsl.w	#3,d0
	move.w	d0,d1
	add.w	(a0)+,d0
	add.w	(a0)+,d1
	move.w	d0,(a3)
	move.w	d1,2(a3)
	move.w	$2(a1),d0
	move.w	d0,d1
	add.w	(a0)+,d0
	add.w	(a0)+,d1
	move.w	d0,4(a3)
	move.w	d1,6(a3)
	move.l	a1,-(a7)
	jsr	(fly_body).l			; (bx_on_body, but Miguel's dodge: fight_res.i; it uses a1)
	movem.l	(a7)+,a1			; (movem keeps the flags)
	beq.w	.r
	clr.w	$6(a1)				; a hit: it is gone
	movea.l	a2,a5				; (a5 him, a6 Franz)
	cmp.b	#FR_KEG,d7			; the keg: blocked only crouching, but by Merkeva standing (he
	bne.b	.bk				; never crouches: his one block, back or down + back, bk_bottle's
	exg	a5,a6				; test; user 2026-11-26: he tripped on it blocking)
	jsr	(en_char).l
	exg	a5,a6
	cmp.w	#CHAR_MERKEVA_,d0
	beq.b	.bk
	move.w	$4(a5),d0
	cmp.w	#BKC_FRAME,d0
	beq.b	.bk
	cmp.w	#$b,d0
	bcs.b	.nb
	cmp.w	#$d,d0
	bhi.b	.nb
.bk:	jsr	(bk_bottle).l			; blocked (blocks.i): a chip, no more
	beq.b	.nb
	st	d6				; (the pop: blocked, fz_res.i)
	jsr	(fz_pop).l
	bra.w	.r
.nb:	cmp.b	#FR_SPLASH,d7			; the splash: a daze, no damage (its hit would end
	beq.b	.sz				; the daze at once, spec.i fs_daze: as Maria's kiss)
	move.w	$a(a6),-(a7)			; its weight as the thrower's strength
	lea	fz_weight-FR_MAT(pc),a0
	moveq	#0,d0
	move.b	(a0,d7.w),d0
	moveq	#0,d6				; d6: a lob's takedown (medium or strong, one in the air)
	cmp.b	#FR_LOB,d7
	bne.b	.wt
	bsr.w	fz_state
	move.w	FZ_LOBS(a2),d0			; (the lob's: its press)
	beq.b	.wt
	cmpi.w	#EN_FLOOR,$2(a5)
	sne	d6
.wt:	move.w	d0,$a(a6)
	jsr	(push_bottle).l			; its push back (damage.i)
	clr.w	($464).l			; (who attacks: Tiertex's damage)
	cmpa.w	#D_002226,a6
	beq.b	.d
	move.w	#2,($464).l
.d:	moveq	#2,d0
	jsr	(L_0038d4).l
	move.w	(a7)+,$a(a6)
	move.b	d6,-(a7)			; (the pop: landed; d6 the lob's takedown)
	sf	d6
	jsr	(fz_pop).l
	move.b	(a7)+,d6
	bra.b	.nz
.sz:	clr.w	$3e(a5)				; his stun over (the snaps' before it: a hit ends a
	lea	(hg_daze).l,a0			; daze, spec.i fs_daze), dazed (Helga's chain's)
	cmpa.w	#D_002226,a5
	beq.b	.dz
	addq.l	#2,a0
.dz:	move.w	#SPLASH_DAZE,(a0)
	lea	(fs_kissed).l,a0		; (soaked: his slot tints him, fz_draw)
	cmpa.w	#D_002226,a5
	beq.b	.dk
	addq.l	#1,a0
.dk:	move.b	#1,(a0)
	jsr	(fz_cue).l			; (its cue: "SPLASH", props.i)
	clr.l	$20(a5)				; (his move, if any, over; his jump: down to the
	clr.w	$24(a5)				; floor, as the kiss, maria.i)
	bra.w	.r
.nz:	tst.b	d6				; (the lob's takedown, as the keg's)
	bne.b	.kd
	cmp.b	#FR_KEG,d7			; the keg: down (falling, lying, rising: spec.i), but
	bne.b	.r				; on his last point the engine's fall
.kd:	tst.w	$3c(a5)
	bne.b	.r
	moveq	#2,d0
	jsr	(fs_down_go).l
	bra.b	.r
.gone:	clr.w	$6(a1)
.r:	cmp.b	#FR_SPLASH,d7			; the splash over (on him, blocked or not): the lock-out a
	bne.b	.rr				; daze's length from now (as his daze, had it landed)
	tst.w	(D_002366+6).l
	bne.b	.rr
	bsr.w	fz_state
	move.w	#SPLASH_DAZE,FZ_SCOOL(a2)
.rr:	movem.l	(a7)+,d0-d7/a0-a6
	rts

; ai.i ai_lands (spec.i fs_lands, a6 Franz the AI's), d0 = attack, d1 = his stance, d2 = distance, d5 = the
; strength: ne if his to decide (the model: Know.fz_lands), ai_flag set if it lands, d3 = updates to the hit.
; The tray smack dashing in (frame $14's interval, ai_iv's: 3 rush updates of 2 walk steps); his thrown ones
; from his hand (fz_hand), each pass their box on his body (ai_box) at this distance: a throw straight (its
; kind by the strength), the lob along its arc, the keg on the floor, the splash 3 passes from his stein, only
; where its punches land (a close combo); a pass 5/3 updates (turbo).
fz_ai_lands:
	movem.l	d0-d2/d4-d7/a0-a2,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.eq
	move.w	d0,d7
	lea	(ai_iv).l,a0			; by frame index and stance: lo, hi
	cmp.w	#EM_SPINKICK,d7			; (fire + back: the tray smack)
	bne.b	.np
	moveq	#6*2,d0				; (the smack's, $14)
	add.w	d1,d0
	lsl.w	#2,d0
	lea	(a0,d0.w),a1
	cmpi.w	#AI_NONE,(a1)
	beq.w	.ne
	move.w	2(a1),d4			; hi x 16
	lsl.w	#4,d4
	move.w	(a1),d6				; (lo - 32) x 16
	sub.w	#32,d6
	lsl.w	#4,d6
	lsl.w	#4,d2				; dist x 16
	move.w	#2*EN_SPEED,d0			; a rush step: 2 walk steps
	tst.b	(turbo).l
	bne.b	.kt
	move.w	#2*128,d0
.kt:	moveq	#1,d3
.kl:	sub.w	d0,d2
	cmp.w	d4,d2
	ble.b	.kh
	addq.w	#1,d3
	cmp.w	#3,d3
	bls.b	.kl
	bra.w	.ne
.kh:	cmp.w	d6,d2
	blt.w	.ne
	bra.w	.yes
.np:	moveq	#0,d6				; d6: his thrown one (FR_* - FR_MAT)
	cmp.w	#A_FZTHROW,d7
	bne.b	.n1
	move.w	d5,d6
	bra.b	.k
.n1:	moveq	#FR_LOB-FR_MAT,d6
	cmp.w	#A_LOB,d7
	beq.b	.k
	moveq	#FR_KEG-FR_MAT,d6
	cmp.w	#A_KEG,d7
	beq.b	.k
	moveq	#FR_SPLASH-FR_MAT,d6
	cmp.w	#A_SPLASH,d7
	bne.w	.eq
	moveq	#0*2,d0				; the splash: where his punch ($E) lands
	add.w	d1,d0
	lsl.w	#2,d0
	cmpi.w	#AI_NONE,(a0,d0.w)
	beq.w	.ne
	cmp.w	2(a0,d0.w),d2
	bgt.w	.ne
.k:	moveq	#$f,d0				; his body (standing, or his crouch)
	tst.w	d1
	beq.b	.st
	tst.b	(ai_dcrouch).l
	beq.b	.st
	moveq	#$c,d0
.st:	move.w	d0,d1
	move.w	(ai_ochar).l,d0
	jsr	(ai_box).l			; a0 -> his boxes
	movea.l	a0,a1
	lea	fz_boxes(pc),a2			; its box
	move.w	d6,d0
	lsl.w	#3,d0
	adda.w	d0,a2
	moveq	#0,d4				; d4: its x (px from my back edge)
	lea	fz_hand(pc),a0
	move.b	(a0,d6.w),d4
	moveq	#-FZ_THROW_Y,d5			; d5: its y (from the floor)
	moveq	#40,d7				; d7: its passes at most
	cmp.w	#FR_LOB-FR_MAT,d6
	bne.b	.y1
	moveq	#-72,d5
	moveq	#LOB_N-1,d7
.y1:	cmp.w	#FR_KEG-FR_MAT,d6
	bne.b	.y2
	moveq	#0,d5
.y2:	cmp.w	#FR_SPLASH-FR_MAT,d6
	bne.b	.y3
	moveq	#-58,d5
	moveq	#SPLASH_LIFE,d7
.y3:	moveq	#0,d3				; d3: the pass
.ps:	addq.w	#1,d3
	cmp.w	d7,d3
	bhi.w	.ne
	lea	fz_speed(pc),a0
	moveq	#0,d0
	move.b	(a0,d6.w),d0
	lsl.w	#3,d0
	add.w	d0,d4
	cmp.w	#FR_LOB-FR_MAT,d6
	bne.b	.nl
	lea	fz_arc-1(pc),a0
	moveq	#0,d5
	move.b	(a0,d3.w),d5
	neg.w	d5
.nl:	movea.l	a1,a0				; his two body boxes
.bb:	tst.b	1(a0)
	beq.b	.bn
	move.b	3(a0),d1			; y + by0 < c1
	ext.w	d1
	move.w	d5,d0
	add.w	4(a2),d0
	cmp.w	d1,d0
	bge.b	.bn
	move.b	2(a0),d1			; c0 < y + by1
	ext.w	d1
	move.w	d5,d0
	add.w	6(a2),d0
	cmp.w	d0,d1
	bge.b	.bn
	moveq	#0,d0				; x + bx0 + b0 - 15 <= dist <= x + bx1 + b1 - 17
	move.b	(a0),d0
	add.w	(a2),d0
	add.w	d4,d0
	sub.w	#15,d0
	cmp.w	d0,d2
	blt.b	.bn
	moveq	#0,d0
	move.b	1(a0),d0
	add.w	2(a2),d0
	add.w	d4,d0
	sub.w	#17,d0
	cmp.w	d0,d2
	ble.b	.hit
.bn:	addq.l	#4,a0
	move.l	a1,d1
	addq.l	#8,d1
	cmpa.l	d1,a0
	bcs.b	.bb
	move.w	d2,d0				; past him: no more
	add.w	#64,d0
	cmp.w	d0,d4
	bgt.w	.ne
	bra.w	.ps
.hit:	cmp.w	#FR_SPLASH-FR_MAT,d6		; a thrown one: its motion's tick, not its flight (user
	beq.b	.sp				; 2026-11-07, as Merkeva's missile: scored by its
	moveq	#1,d3				; flight, far ones were the least of his options)
	bra.b	.yes
.sp:	tst.b	(turbo).l			; the splash, a close combo's end: the passes' updates
	beq.b	.ho
	mulu.w	#5,d3
	divu.w	#3,d3
	addq.w	#2,d3
	bra.b	.yes
.ho:	addq.w	#1,d3
.yes:	st	(ai_flag).l
.ne:	movem.l	(a7)+,d0-d2/d4-d7/a0-a2
	andi.b	#$fb,ccr			; (ne)
	rts
.eq:	movem.l	(a7)+,d0-d2/d4-d7/a0-a2
	ori.b	#4,ccr				; (eq)
	rts

LOB_N		equ	9			; the lob's passes (fz_arc), then the floor
fz_arc:		dc.b	72,88,98,102,98,88,72,50,22	; px up, the lob's passes 1 .. LOB_N
fz_weight:	dc.b	0,1,2,2,1,0		; the strength its hit counts as: mat, Brezn, bottle,
						; Masskrug, keg, splash
fz_hand:	dc.b	84,84,84,59,68,98	; px from his back edge to the hand (its picture's,
						; facing right: frames 10, 17, 5, 21)
fz_wide:	dc.b	16,19,16,18,20,26	; px: its width (facing left: left of the hand)
fz_speed:	dc.b	3,2,2,2,1,2		; x units a pass (fz_fly)
	even
fz_boxes:	dc.w	2,14,-10,-2		; its box: x0, x1 (px from x * 8), y0, y1 (rows from y):
		dc.w	1,17,-14,-2		; mat, Brezn, bottle, Masskrug, keg, splash
		dc.w	2,14,-10,-2
		dc.w	1,17,-20,-2
		dc.w	1,19,-18,0
		dc.w	0,24,-28,2			; (the splash: 56-86 px up, Brutus's head too)

; His moves' records (engine.i: steps, recovery, flags; per step frame, ticks, flags), passes then (FZ_RT on)
; ticks, in FZM_* order: the tray smack dashing in (EN_RUSH, as Igor's lunge), the splash, the lob, a throw,
; the keg roll (his throws' pictures: their projectiles leave at the start, fz_launch), the wallet (the high
; kick's timing); then the jump's towel snap (the flying kick's timing, unturned).
fz_moves	macro
mv_smack\3:	dc.b	2,\2,0,0,	$14,\2,1<<EN_RUSH,0,	EN_KEEP,\1,0,0
mv_splash\3:	dc.b	2,\1,0,0,	$15,\2,0,0,	EN_KEEP,\1,0,0
mv_lob\3:	dc.b	2,\1,0,0,	$11,\2,0,0,	EN_KEEP,\1,0,0
mv_throw\3:	dc.b	2,\1,0,0,	3,\2,0,0,	EN_KEEP,\1,0,0
mv_keg\3:	dc.b	2,\1,0,0,	5,\2,0,0,	EN_KEEP,\1,0,0
mv_wallet\3:	dc.b	2,\2,1<<EN_CLEARJ,0,	$a,\1,0,0,	EN_KEEP,\2,0,0
mv_jsnap\3:	dc.b	2,0,0,0,	2,\2,0,0,	0,\1,0,0
	endm
	fz_moves	1,2,_o
FZ_RT	equ	*-mv_smack_o
	fz_moves	2,3,_t
	even
