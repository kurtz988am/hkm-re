	ifne	RES_PART
	even
; engine.i - data-driven fighter update (ENGINE builds: enhanced and up; test builds with
; build.py --define ENGINE). docs/moveset_design.md; the Python original is model/moveset.py
; (replays the reference trace identically).
; In place of L_00300a (one fighter's update, a6 = fighter, a5 = the other, $45E = a6 is to the
; right): the moves are data (move_table: steps of frame, ticks, flags), started from the input by
; dispatch_table and jump_attack_table. The fields the rest of the game reads keep their meaning:
; +0 x, +2 y, +4 frame, +6 input, +8 facing, +$1A rising, +$1C jump direction, +$26 roll, +$36
; fire mask, +$3C .. +$42 falling / hit / lying / celebrating, +$48 walk counter. The engine's own:
; +$1E recovery, +$20 / +$22 / +$24 the move on the floor (move 0: none, step, tick), +$28 a jump
; attack armed, +$2A / +$2C / +$2E the jump attack in progress or pending (its own slot: as in the
; original, a move on the floor does not cancel it). Hits,
; knockdowns, recharge, drawing and the steps (L_00350e / L_003534, with the enhanced arena) are
; the game's own routines, unchanged.
EN_FLOOR	equ	$bc
EN_ATTACK_H	equ	32			; where a jump attack shows (the apex of a straight jump)
; TICKS builds (the enhanced and up): the timing is an option (opt_timing: 0 original, 1 turbo),
; read at the start of every update (tick_pace): the durations (tm_*, from timing_orig /
; timing_turbo) and, where the code differs, the turbo flag. Turbo: 16.7 updates a second
; (model/ticks.py): durations in ticks of 3 frames (x 5/3, rounded); x in 1/16 px in +$4C (+0
; kept as x / 8 for the rest of the game, followed when others move it: tick_side), moved at the
; old speed (8 px a pass = 77/16 a tick) within the old limits; the jump an arc (jump_arc*, +$4E
; the place in it; +$1A still counts the rising updates left, as fire_input expects). The AI and
; the thrown object keep the old passes (tick_clock: 3 ticks in 5 start one).
EN_SPEED	equ	77			; turbo: walk, jump, knocked back: 1/16 px a tick
EN_WALK		equ	6			; turbo: the walk frame 2 ticks in 6 (user: 5 looked hurried)

; move record: steps.b, recovery.b, flags.b (bit 0 fire masked after it, bit 1 forgets the jump
; direction), pad; then per step: frame.b ($FF: keep the one shown), ticks.b, flags.b (bit 0:
; facing turned for this step), pad
EN_MASK		equ	0
EN_CLEARJ	equ	1
EN_TURN		equ	0
EN_RUSH		equ	1			; step flag: forward at twice the walk, until its hit lands
EN_KEEP		equ	$ff
	endc
	ifne	OVL_PART
	even

engine_fighter:
	ifnd	AV
	tst.w	$3c(a5)				; the other falling or lying: no input
	bne.b	.noin
	tst.w	$40(a5)
	beq.b	.face
	else
	jsr	(en_noin).l			; (the same, and none before the round's FIGHT!: ctl.i)
	beq.b	.face
	endc
.noin:	clr.w	$6(a6)
.face:	move.w	($45e).l,$8(a6)
	ifd	AV
	jsr	(fs_update).l			; his slot's (spec.i: Helga's lasso, Shepski's leap and
	beq.b	.nfs				; latch, Maria's kiss), anyone's daze: ne, his update
	rts
.nfs:	jsr	(bk_guard).l			; on guard against a bottle (blocks.i): ne, the update
	beq.b	.ngd
	rts
.ngd:
	endc
	ifd	SLOTS
	ifnd	AV
	bsr.w	en_charge_count			; Brutus: back held charges him (6c; the remaster: his
	endc					; slot's update, brutus.i)
	bsr.w	en_recoil			; a blow's recoil (damage.i push_do)
	endc
	ifd	TICKS
	tst.w	(opt_gameplay).l		; enhanced: a fire input kept (en_take)
	beq.b	.nbuf
	btst	#4,$7(a6)
	beq.b	.age
	move.w	$6(a6),$30(a6)
	move.w	(tm_buf).l,$32(a6)
	bra.b	.nbuf
.age:	tst.w	$32(a6)
	beq.b	.nbuf
	subq.w	#1,$32(a6)
.nbuf:
	endc
	cmpi.w	#EN_FLOOR,$2(a6)		; celebrating
	bne.b	.nwin
	tst.w	$42(a6)
	beq.b	.nwin
	subq.w	#1,$42(a6)
	move.w	#9,$4(a6)
	rts
.nwin:	tst.w	$3c(a6)				; falling
	beq.b	.nfall
	subq.w	#1,$3c(a6)
	bne.b	.fl
	move.w	(tm_down).l,$40(a6)
	move.w	(tm_down).l,$42(a5)
	clr.w	$3e(a6)
.fl:	move.w	#7,$4(a6)
	bra.w	en_back
.nfall:	tst.w	$3e(a6)				; hit
	beq.b	.nhit
	subq.w	#1,$3e(a6)
	cmpi.w	#EN_FLOOR,$2(a6)
	ifnd	SLOTS
	bne.w	en_back
	move.w	#$10,$4(a6)
	bra.w	en_back
	else
	bne.w	en_back_hit
	ifnd	AV
	move.w	#$10,$4(a6)
	else
	jsr	(bk_reel).l			; (or blocking: blocks.i)
	endc
	bra.w	en_back_hit
	endc
.nhit:	tst.w	$40(a6)				; lying
	beq.b	.ndown
	subq.w	#1,$40(a6)
	move.w	#8,$4(a6)
	move.w	#EN_FLOOR,$2(a6)
	rts
.ndown:	tst.w	$26(a6)				; jump forward / back: the frames alternate
	beq.b	.nroll
	addq.w	#1,$26(a6)
	move.w	$26(a6),d0
	ifd	TICKS
	tst.b	(turbo).l
	beq.b	.r0
	lsr.w	#1,d0				; (turbo: every 2 ticks)
.r0:
	endc
	andi.w	#1,d0
	move.w	d0,$4(a6)
.nroll:
	ifd	TICKS
	tst.w	(opt_gameplay).l		; enhanced: the jump (en_air)
	beq.b	.tair
	tst.w	$1a(a6)
	bne.w	en_air
	cmpi.w	#EN_FLOOR,$2(a6)
	bne.w	en_air
.tair:
	endc
	tst.w	$1a(a6)				; jump: going up
	beq.b	.nrise
	subq.w	#1,$1a(a6)
	bsr.w	en_arm
	ifd	TICKS
	tst.b	(turbo).l
	bne.b	.rt
	endc
	jsr	(L_0034f0).l
	jsr	(L_00355a).l
	tst.w	$1c(a6)				; (forward / back: twice as fast)
	beq.b	.r1
	jsr	(L_00355a).l
	ifd	TICKS
	bra.b	.r1
.rt:	bsr.w	en_jump_x			; turbo: along the arc
	addq.w	#1,$4e(a6)
	bsr.w	en_arc_y
	endc
.r1:	move.w	(tm_2).l,$1e(a6)
	rts
; A jump attack runs only at the attack height on a jump frame (0 / 1): a jump forward / back
; keeps showing them, so its attack plays out hovering; a straight jump's shows one update a
; jump and stays pending, carrying on at the next straight jump's top (the original's quirk).
.nrise:
	ifd	TICKS
	tst.b	(turbo).l
	bne.b	.nrt
	endc
	move.w	$2(a6),d0
	add.w	#EN_ATTACK_H,d0
	cmp.w	#EN_FLOOR,d0
	bne.b	.nja
	ifd	TICKS
	bra.b	.atk
.nrt:	cmpi.w	#EN_FLOOR,$2(a6)		; turbo: at the arc's attack place
	beq.b	.nja
	bsr.w	en_arc
	cmp.w	$4e(a6),d0
	bne.b	.nja
.atk:
	endc
	cmpi.w	#1,$4(a6)
	bhi.b	.nja
	tst.w	$28(a6)
	bne.b	.jnew
	tst.w	$2a(a6)
	beq.b	.nja
	bra.b	.jrun
.jnew:	move.w	$28(a6),$2a(a6)			; a newly armed one replaces a pending one
	clr.w	$2c(a6)
	clr.w	$2e(a6)
	clr.w	$28(a6)
.jrun:	lea	$2a(a6),a2			; (the jump attack's slot)
	bsr.w	en_run
	move.w	(tm_1).l,$1e(a6)
	rts
.nja:	cmpi.w	#EN_FLOOR,$2(a6)		; coming down
	beq.b	.floor
	ifd	TICKS
	tst.b	(turbo).l
	bne.b	.dt
	endc
	jsr	(L_0034f0).l
	jsr	(L_00356a).l
	tst.w	$1c(a6)
	beq.b	.r2
	jsr	(L_00356a).l
.r2:	rts
	ifd	TICKS
.dt:	bsr.w	en_jump_x			; turbo: along the arc (it ends on the floor)
	addq.w	#1,$4e(a6)
	bra.w	en_arc_y
	endc
.floor:	clr.w	$26(a6)
	tst.w	$20(a6)				; a move on the floor
	beq.b	.nomv
	lea	$20(a6),a2
	bra.w	en_run
.nomv:	tst.w	$1e(a6)				; recovery: guard, input ignored
	beq.b	.idle
	subq.w	#1,$1e(a6)
	ifd	AV
	btst	#2,$7(a6)			; the remaster: down held, crouched (user 2026-11-02: no
	beq.b	.rs				; standing up a moment between crouching moves)
	bsr.w	en_can_crouch
	beq.b	.rs
	move.w	#$c,$4(a6)
	rts
.rs:
	endc
	move.w	#$f,$4(a6)
	rts
.idle:	move.w	#$f,$4(a6)			; free: the input decides
	tst.w	$36(a6)
	beq.b	.take
	subq.w	#1,$36(a6)
	andi.w	#$f,$6(a6)
	bra.b	en_dispatch
.take:
	ifd	TICKS
	tst.w	(opt_gameplay).l		; enhanced: this update's fire, or a kept one
	beq.b	en_dispatch
	btst	#4,$7(a6)
	beq.b	.kept
	clr.w	$32(a6)
	bra.b	en_dispatch
.kept:	tst.w	$32(a6)
	beq.b	en_dispatch
	move.w	$30(a6),$6(a6)
	clr.w	$32(a6)
	endc
						; (on into en_dispatch)
; d1 = 0 (no direction), 1 forward, 2 back (relative to facing)
en_dispatch:
	ifnd	AV
	move.w	$6(a6),d0
	bsr.w	en_rel
	else
	jsr	(pad_disp).l			; (the same; a 2-button player's press: the 1-button input his
	endc					; table gives its button: fight_res.i)
	lea	dispatch_table(pc),a0
.find:	move.w	(a0)+,d2			; input code, direction, move
	bmi.b	.moves
	move.b	(a0)+,d3
	move.b	(a0)+,d4
	cmp.w	d2,d0
	bne.b	.find
	tst.b	d3
	beq.b	.go
	cmp.b	d3,d1
	bne.b	.find
.go:	ext.w	d4
	ifd	AV
	bsr.w	en_fresh			; (its blow met nothing yet: en_whiff; before the specials,
	endc					; whose throws set it: igor.i ig_grab, maria.i, franz.i)
	ifd	SLOTS
	bsr.w	en_special			; Franz's throws (6c)
	beq.w	.cr
	movem.w	d0,-(a7)
	move.w	d4,d0				; a move without its picture: nothing (char_can)
	bsr.w	en_can
	movem.w	(a7)+,d0			; (movem keeps the flags)
	ifnd	AV
	beq.w	.cr
	else
	bne.b	.can				; (the remaster: another move of his in its place, user
	jsr	(en_sub).w			; 2026-11-13: no dead inputs; hkm.s; none: the stick as
	bpl.b	.go				; without fire)
	bra.b	.moves
.can:
	endc
	endc
	bra.w	en_start
.moves:	cmp.w	#1,d0				; walk
	beq.b	.walk
	cmp.w	#2,d0
	beq.b	.walk
	move.w	d0,d2
	andi.w	#$f,d2
	cmp.w	#8,d2				; jumps
	bcs.b	.nj
	cmp.w	#$a,d2
	bhi.b	.nj
	ifd	SLOTS
	bsr.w	en_no_jump			; (a character without jump pictures)
	bne.w	.cr
	endc
	cmp.w	#8,d2
	beq.w	.jup
	cmp.w	#9,d2
	beq.w	.jright
	bra.w	.jleft
.nj:
	cmp.w	#4,d0				; crouch
	beq.w	.crouch
	cmp.w	#5,d0
	beq.w	.cr5
	cmp.w	#6,d0
	beq.w	.cr6
	rts
.walk:
	ifd	AV
	jsr	(pad_walk).l			; (fire held: no walk; user 2026-11-06, ctl.i)
	beq.b	.wk
	rts
.wk:
	endc
	move.w	d0,-(a7)
	ifd	TICKS
	tst.b	(turbo).l
	bne.b	.wt
	endc
	jsr	(L_00357c).l
	ifd	TICKS
	bra.b	.wc
.wt:	subq.w	#1,$48(a6)			; turbo: the walk frame 2 ticks in EN_WALK
	ifnd	AV
	cmpi.w	#1,$48(a6)
	bhi.b	.nwf
	move.w	#6,$4(a6)
	else
	jsr	(wk_turbo).l			; (the remaster: a second walk frame, frames.i)
	endc
.nwf:	tst.w	$48(a6)
	bne.b	.wc
	move.w	#EN_WALK,$48(a6)
.wc:
	endc
	cmpi.w	#1,(a7)+
	beq.w	en_right
	bra.w	en_left
.jup:
	ifnd	AV
	move.w	(tm_rise).l,$1a(a6)
	else
	jsr	(en_rise).l
	endc
	clr.w	$1c(a6)
	clr.w	$4(a6)
	ifd	TICKS
	move.w	#-1,$4e(a6)
	endc
	rts
.jright:
	moveq	#1,d2
	bra.b	.jside
.jleft:	moveq	#2,d2
.jside:	move.w	#1,$26(a6)
	ifnd	AV
	move.w	(tm_rise).l,$1a(a6)
	else
	jsr	(en_rise).l
	endc
	move.w	d2,$1c(a6)
	move.w	#1,$4(a6)
	ifd	TICKS
	move.w	#-1,$4e(a6)
	endc
	rts
.crouch:
	ifd	SLOTS
	bsr.w	en_can_crouch
	beq.b	.cr
	endc
	move.w	#$c,$4(a6)
	rts
.cr5:
	ifd	SLOTS
	bsr.w	en_can_crouch
	beq.b	.cr
	endc
	move.w	#$d,$4(a6)			; down + right
	tst.w	($45e).l
	beq.b	.crp
	move.w	#$b,$4(a6)
.crp:
	ifd	SLOTS
	bsr.w	en_crouch_pic
	endc
.cr:	rts
.cr6:
	ifd	SLOTS
	bsr.w	en_can_crouch
	beq.b	.cr
	endc
	move.w	#$b,$4(a6)			; down + left
	tst.w	($45e).l
	beq.b	.crp
	move.w	#$d,$4(a6)
	bra.b	.crp

; d0 = input: d1 = 1 forward, 2 back, 0 no horizontal direction (right is forward on the left)
en_rel:	moveq	#0,d1
	move.w	d0,d2
	andi.w	#3,d2
	beq.b	.r
	moveq	#1,d1				; forward ...
	btst	#0,d2				; (right, also with left: as the original tests it)
	beq.b	.left
	tst.w	($45e).l
	beq.b	.r
	moveq	#2,d1
	rts
.left:	tst.w	($45e).l
	bne.b	.r
	moveq	#2,d1
.r:	rts

; Rising: fire arms a jump attack (jump_attack_table: none / forward / back).
en_arm:	cmpi.w	#1,$4(a6)
	bhi.b	.r
	btst	#4,$7(a6)
	beq.b	.r
	move.w	$6(a6),d0
	bsr.w	en_rel
	lea	jump_attack_table(pc),a0
	move.b	(a0,d1.w),d1
	ext.w	d1
	ifd	SLOTS
	move.w	d1,d0				; without its picture: not armed
	bsr.w	en_can
	beq.b	.r
	endc
	move.w	d1,$28(a6)
.r:	rts

; d4 = move: start it on the floor; its first update is this one.
en_start:
	lea	$20(a6),a2
	move.w	d4,(a2)
	clr.w	2(a2)
	clr.w	4(a2)
	bsr.w	en_move
	btst	#EN_CLEARJ,2(a0)
	beq.b	.nj
	clr.w	$1c(a6)
.nj:	move.b	1(a0),d0
	beq.b	en_run
	ext.w	d0
	move.w	d0,$1e(a6)
						; (on into en_run)
; a2 = a move slot (+0 move, +2 step, +4 tick): one update of it, its step's frame (unless kept)
; and facing, then on.
en_run:	bsr.w	en_move
	move.w	2(a2),d0
	lsl.w	#2,d0
	lea	4(a0,d0.w),a1			; the step
	btst	#EN_MASK,2(a0)			; fire masked during it (not on its first update)
	beq.b	.nm
	tst.w	2(a2)
	bne.b	.ms
	tst.w	4(a2)
	beq.b	.nm
.ms:	move.w	(tm_1).l,$36(a6)
.nm:	moveq	#0,d0
	move.b	(a1),d0
	cmp.b	#EN_KEEP,d0
	beq.b	.keep
	move.w	d0,$4(a6)
.keep:	btst	#EN_TURN,2(a1)
	beq.b	.nt
	eori.w	#1,$8(a6)
.nt:
	ifd	SLOTS
	btst	#EN_RUSH,2(a1)
	beq.b	.nr
	bsr.w	en_rush
	beq.b	.nr
	moveq	#0,d0				; its hit landed: the step ends now
	move.b	1(a1),d0
	subq.w	#1,d0
	move.w	d0,4(a2)
.nr:
	endc
	addq.w	#1,4(a2)
	moveq	#0,d0
	move.b	1(a1),d0			; ticks
	cmp.w	4(a2),d0
	bhi.b	.r
	clr.w	4(a2)
	addq.w	#1,2(a2)
	moveq	#0,d0
	move.b	(a0),d0				; steps
	cmp.w	2(a2),d0
	bhi.b	.r
	clr.w	(a2)				; done
	clr.w	2(a2)
	move.b	1(a0),d0
	beq.b	.nrec
	ext.w	d0
	move.w	d0,$1e(a6)
.nrec:
	ifd	AV
	bsr.w	en_whiff
	endc
	btst	#EN_MASK,2(a0)
	beq.b	.r
	move.w	(tm_1).l,$36(a6)
.r:	rts

	ifd	AV
; The remaster, ENHANCED (user 2026-10-31: mashing at nothing no longer safe): a move on the floor whose blow
; met nothing (no hit, no block, no throw) recovers tm_2 updates longer. a6's bx_landed: en_fresh clears it
; (en_dispatch, a move about to start), en_landed sets it (bx_land; slots.i fr_throw, maria.i mr_throw, igor.i
; ig_grab), en_whiff reads it (en_run, the move done, a2 its slot).
en_landed:
	move.l	a0,-(a7)
	bsr.b	en_lflag
	st	(a0)
	movea.l	(a7)+,a0
	rts
en_fresh:
	move.l	a0,-(a7)
	bsr.b	en_lflag
	sf	(a0)
	sf	2(a0)				; (a thrown one landing now too late: fz_res.i fz_intime)
	movea.l	(a7)+,a0
	rts
en_whiff:
	movem.l	d0/a0,-(a7)
	tst.w	(opt_gameplay).l
	beq.b	.r
	lea	$20(a6),a0
	cmpa.l	a0,a2
	bne.b	.r
	bsr.b	en_lflag
	tst.b	(a0)
	bne.b	.r
	move.w	(tm_2).l,d0
	add.w	d0,$1e(a6)
.r:	movem.l	(a7)+,d0/a0
	rts
en_lflag:					; a0 -> a6's bx_landed
	lea	(bx_landed).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.r
	addq.l	#1,a0
.r:	rts
	endc

en_move:					; a0 = the record of the move in slot a2
	move.w	(a2),d0
	lsl.w	#2,d0
	lea	move_table-4(pc),a0
	ifd	TICKS
	tst.b	(turbo).l
	beq.b	.o
	lea	move_table_t-4(pc),a0		; (turbo: in ticks)
.o:
	endc
	movea.l	(a0,d0.w),a0
	ifd	AV
	jsr	(pad_move).l			; his slot's (spec.i fs_move: Shepski's rearing, Helga's kick,
						; Maria's moves): their own
	endc
	rts

	endc
	ifd	SLOTS
	ifne	OVL_PART
	even
; Reeling from a blow: a step back; if the wall stops it, the attacker (a5) takes the step instead
; (corner rule 1, docs/step6_design.md; SF2's: a cornered fighter cannot be pinned there by blow
; after blow). GAMEPLAY ENHANCED; TIERTEX as before.
en_back_hit:
	movem.l	d2/a0,-(a7)
	lea	push_left(pc),a0
	cmpa.l	#D_002226,a6
	beq.b	.s
	addq.l	#2,a0
.s:	tst.w	8(a0)				; a blow's push (damage.i push_do): its rate
	bne.b	.m
	bsr.b	en_back_step			; else one step an update (Tiertex's)
	bra.b	.e
.m:	move.w	4(a0),d2
	cmp.w	(a0),d2
	bls.b	.k
	move.w	(a0),d2
.k:	sub.w	d2,(a0)
	bra.b	.z
.l:	bsr.b	en_back_step
.z:	dbf	d2,.l
.e:	tst.w	$3e(a6)				; the stun over: the push with it
	bne.b	.r
	clr.w	8(a0)
.r:	movem.l	(a7)+,d2/a0
	rts
	endc
	ifne	RES_PART
	even
push_left:	dc.w	0,0			; a blow's push, slot 1 / 2: steps left, the rate, on
push_rate:	dc.w	0,0
push_mode:	dc.w	0,0
push_recoil:	dc.w	0,0			; the attacker's recoil: walk steps left, one an update
	endc
	ifne	OVL_PART
	even

en_recoil:
	movem.l	d0/a0,-(a7)
	lea	push_recoil(pc),a0
	cmpa.l	#D_002226,a6
	beq.b	.s
	addq.l	#2,a0
.s:	tst.w	(a0)
	beq.b	.r
	subq.w	#1,(a0)
	bsr.w	en_back
.r:	movem.l	(a7)+,d0/a0
	rts

en_back_step:
	movem.l	d0-d2/a5,-(a7)			; (x kept in d2: en_back loads d0 with the step, so
	move.w	$0(a6),d2			; the corner's pass never ran until 2026-10-30)
	move.w	$4c(a6),d1
	bsr.b	en_back
	tst.w	(opt_gameplay).l
	beq.b	.r
	cmp.w	$0(a6),d2
	bne.b	.r
	cmp.w	$4c(a6),d1
	bne.b	.r
	exg	a5,a6				; the attacker steps back from the other side
	eori.w	#1,($45e).l
	bsr.b	en_back
	eori.w	#1,($45e).l
	exg	a5,a6
.r:	movem.l	(a7)+,d0-d2/a5
	rts
	endc
	endc
	ifne	OVL_PART
	even

en_back:					; knocked back: away from the other
	tst.w	($45e).l
	bne.b	en_right
en_left:
	ifd	TICKS
	tst.b	(turbo).l
	bne.b	.t
	endc
	jmp	(L_003534).l
	ifd	TICKS
.t:	move.w	#-EN_SPEED,d0			; turbo: in 1/16 px
	bra.b	en_px
	endc
en_right:
	ifd	TICKS
	tst.b	(turbo).l
	bne.b	.t
	endc
	jmp	(L_00350e).l
	endc
	ifd	TICKS
	ifne	OVL_PART
	even
.t:	move.w	#EN_SPEED,d0
						; (on into en_px)
; d0 = 1/16 px (signed): a6 moved, within its limits (en_limits); +0 follows.
en_px:
	movem.l	d1-d3,-(a7)
	bsr.b	en_limits
	move.w	$4c(a6),d3
	tst.w	d0
	bmi.b	.left
	cmp.w	d2,d3
	bge.b	.set
	add.w	d0,d3
	cmp.w	d2,d3
	ble.b	.set
	move.w	d2,d3
	bra.b	.set
.left:	cmp.w	d1,d3
	ble.b	.set
	add.w	d0,d3
	cmp.w	d1,d3
	bge.b	.set
	move.w	d1,d3
.set:	move.w	d3,$4c(a6)
	lsr.w	#7,d3
	move.w	d3,$0(a6)
	movem.l	(a7)+,d1-d3
	rts

; a6, $45E = a6 is to the right: d1 / d2 = the lowest / highest x a step can reach (1/16 px):
; the limits of L_00350e / L_003534 (content: the full-width arena's, gameplay.i).
en_limits:
	tst.w	($45e).l
	ifnd	CONTENT
	beq.b	.l
	move.w	#$a*128,d1
	move.w	#$1f*128,d2
	rts
.l:	move.w	#8*128,d1
	move.w	#$1d*128,d2
	rts
	else
	ifd	AV				; the remaster: the arena's, both on the screen
	movem.l	d0/d3,-(a7)			; (wide.i)
	sne	d0
	and.w	#1,d0
	move.w	$38(a6),d3
	jsr	(ar_lim).l
	movem.l	(a7)+,d0/d3
	rts
	else
	beq.b	.l
	move.w	$38(a6),d1			; on the right: down to the width - 2 (the front on
	subq.w	#2,d1				; screen), up to 38 (the back at the edge)
	lsl.w	#7,d1
	move.w	#38*128,d2
	rts
.l:	moveq	#0,d1				; on the left: down to 0, up to 40 - the width
	moveq	#40,d2
	sub.w	$38(a6),d2
	lsl.w	#7,d2
	rts
	endc
	endc

; Enhanced gameplay (opt_gameplay; model/moveset.py Engine.air): in a jump, fire (now or kept)
; sets off its attack at once, one a jump; the jump goes on meanwhile (no hover) and the landing
; ends an attack still on. +$10: updates left before the landing (fire_input sets off a fire
; still held before it).
en_air:	move.w	$6(a6),d0			; fire now, or kept
	btst	#4,d0
	bne.b	.f
	tst.w	$32(a6)
	beq.b	.go
	move.w	$30(a6),d0
	btst	#4,d0
	beq.b	.go
.f:	tst.w	$2a(a6)				; one a jump
	bne.b	.go
	tst.w	$34(a6)
	bne.b	.go
	ifnd	AV
	bsr.w	en_rel				; its kind by the stick: none, forward, back
	lea	jump_attack_table(pc),a0
	else
	jsr	(pad_air).l			; (the same; two buttons: Helga's, Merkeva's by the button:
	endc					; fight_res.i)
	move.b	(a0,d1.w),d1
	ext.w	d1
	ifd	SLOTS
	move.w	d1,d0				; without its picture: the fire is spent
	bsr.w	en_can
	bne.b	.can
	ifd	AV
	moveq	#EM_FLYKICK,d1			; (the remaster, a player's: the forward one's, user
	jsr	(pl_cpu).l			; 2026-11-13: no dead inputs: Miguel's, Sagan's straight,
	beq.b	.can				; Helga's back; the computer's spent as ever: ctl.i)
	endc
	clr.w	$32(a6)
	bra.b	.go
.can:
	endc
	move.w	d1,$2a(a6)
	clr.w	$2c(a6)
	clr.w	$2e(a6)
	move.w	#1,$34(a6)
	clr.w	$32(a6)
	ifd	AV
	jsr	(en_dive_start).l		; (the remaster: a dive, jumps.i)
	endc
.go:
	ifd	AV
	jsr	(en_dive).l			; diving: done here
	bne.b	.land
	endc
	tst.w	$1a(a6)
	beq.b	.down
	subq.w	#1,$1a(a6)			; going up
	bsr.w	en_jump_x
	bsr.w	en_up
	move.w	(tm_2).l,$1e(a6)
	bra.b	.atk
.down:	bsr.w	en_jump_x			; coming down
	bsr.w	en_down
.atk:	tst.w	$2a(a6)
	beq.b	.land
	lea	$2a(a6),a2
	bsr.w	en_run
.land:	cmpi.w	#EN_FLOOR,$2(a6)
	bne.b	en_landing
	clr.w	$2a(a6)				; landed: an attack still on ends
	clr.w	$2c(a6)
	clr.w	$2e(a6)
	clr.w	$34(a6)
	clr.w	$10(a6)
	rts

; +$10 = updates before the landing (turbo: the arc's end; original: up 2 x the rising left, then
; down the height at 8 / 16 px an update).
en_landing:
	tst.b	(turbo).l
	beq.b	.o
	moveq	#13,d0
	ifd	AV
	move.l	a0,-(a7)			; (the remaster: its own arc's length)
	jsr	(en_jtab).l
	beq.b	.l
	moveq	#0,d0
	move.b	10(a0),d0
	subq.w	#1,d0
.l:	movea.l	(a7)+,a0
	endc
	sub.w	$4e(a6),d0
	move.w	d0,$10(a6)
	rts
.o:	move.w	#EN_FLOOR,d0
	sub.w	$2(a6),d0
	lsr.w	#3,d0				; the height in 8 px
	tst.w	$1c(a6)
	beq.b	.s
	lsr.w	#1,d0				; (forward / back: 16 px an update)
.s:	add.w	$1a(a6),d0
	add.w	$1a(a6),d0
	move.w	d0,$10(a6)
	rts

en_up:	tst.b	(turbo).l			; a jump's update up / down: turbo the arc,
	bne.b	.t				; original 8 px (forward / back 16)
	jsr	(L_00355a).l
	tst.w	$1c(a6)
	beq.b	.r
	jsr	(L_00355a).l
.r:	rts
.t:	addq.w	#1,$4e(a6)
	bra.w	en_arc_y
en_down:
	tst.b	(turbo).l
	bne.b	.t
	jsr	(L_00356a).l
	tst.w	$1c(a6)
	beq.b	.r
	jsr	(L_00356a).l
.r:	rts
.t:	addq.w	#1,$4e(a6)
	bra.w	en_arc_y

	endc
	ifd	SLOTS
	ifne	OVL_PART
	even
; a6: ne if its character does not jump. Tiertex's AI jumps only with Maria, Miguel and Sagan
; (D_003960 / D_003976), the only enemies with jump pictures: the others' frames 0 and 1 are their
; stance. Now that anyone can be played, they keep to that (user; Brutus: a rushing charge, 6c).
en_no_jump:
	move.l	d0,-(a7)
	moveq	#CAN_JUMP,d0
	bsr.w	en_can
	seq	d0
	tst.b	d0
	movem.l	(a7)+,d0			; (movem keeps the flags)
	rts

; a6, d0 = a capability (EM_* or CAN_*): ne if its character has the picture for it (char_can,
; generated with the damage tables: a move whose frame is the stance's does nothing; user, 6c).
en_can:
	movem.l	d0-d1/a0,-(a7)
	move.w	(slot_char).l,d1
	cmpa.l	#D_002226,a6
	beq.b	.c
	move.w	(slot_char+2).l,d1
.c:	add.w	d1,d1
	lea	(char_can).l,a0
	ifd	AV
	tst.w	(opt_gameplay).l		; the remaster, ENHANCED: its new frames too (user:
	beq.b	.t				; under TIERTEX, Tiertex's jumpers only)
	lea	(char_can_av).l,a0
.t:
	endc
	move.w	(a0,d1.w),d1
	btst	d0,d1
	movem.l	(a7)+,d0-d1/a0
	rts

; d4 = a move on the floor: Franz's high kick and sweep, which he has no pictures for, are his
; throws (user, 6c): a bottle at head height, shown with his punch's picture, or along the floor,
; with his crouching punch's (slots.i fr_throw). d4 = the move to show; eq: nothing (a bottle is
; already flying).
en_special:
	movem.l	d0-d1,-(a7)
	ifnd	AV
	bsr.w	en_char
	cmp.w	#CHAR_BRUTUS,d0
	bne.b	.fr
	cmpi.w	#EM_KICK,d4			; Brutus: fire + forward, charged: the charge
	bne.b	.ne
	bsr.w	en_charged
	beq.b	.ne
	moveq	#EM_CHARGE,d4
	bra.b	.ne
	else
	jsr	(pad_special).l			; his slot's (spec.i fs_special: Brutus's charge, brutus.i; Franz's
	bra.b	.ne				; throws, franz.i): d4
	endc
.fr:	moveq	#FR_HIGH,d1
	moveq	#EM_PUNCH,d0
	cmpi.w	#EM_KICK,d4
	beq.b	.k
	moveq	#FR_LOW,d1
	moveq	#EM_CPUNCH,d0
	cmpi.w	#EM_SWEEP,d4
	bne.b	.ne
.k:	move.l	d0,-(a7)
	bsr.w	en_char
	cmp.w	#CHAR_FRANZ,d0
	movem.l	(a7)+,d0			; (movem keeps the flags)
	bne.b	.ne
	jsr	(fr_throw).l
	beq.b	.r
	move.w	d0,d4
.ne:	tst.w	d4				; (ne: d4 is a move)
.r:	movem.l	(a7)+,d0-d1
	rts
	endc
	ifne	RES_PART
	even

en_char:					; d0 = a6's character
	move.w	(slot_char).l,d0
	cmpa.l	#D_002226,a6
	beq.b	.r
	move.w	(slot_char+2).l,d0
.r:	rts

; Brutus's charge (6c, user: as Honda's and Blanka's; a bull backs off before it charges; ENHANCED
; gameplay): each update with back held adds its frames, up to 255; back let go for more than
; CHARGE_KEEP frames, the charge is lost; that wait stops while the player's fire is down or waiting
; (fire counts on its release, a strong one after 16 frames: the charge waits for the attack).
; charge_frames / charge_keep: slot 1, slot 2.
	ifnd	AV				; (the remaster: brutus.i br_update)
en_charge_count:
	movem.l	d0-d1/a0,-(a7)
	bsr.b	en_char
	cmp.w	#CHAR_BRUTUS,d0
	bne.w	.r
	lea	charge_frames(pc),a0
	cmpa.l	#D_002226,a6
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
.let:	cmpa.l	#D_002226,a6			; the player's fire down or waiting: on hold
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
	bne.b	.r				; (versus.i)
.age:	move.w	(tm_frames).l,d0
	add.w	d0,4(a0)
	cmpi.w	#CHARGE_KEEP,4(a0)
	bls.b	.r
	clr.w	(a0)
.r:	movem.l	(a7)+,d0-d1/a0
	rts
	endc
	endc
	ifne	OVL_PART
	even

	ifnd	AV				; (the remaster: brutus.i br_special)
; a6 = Brutus: ne if he is charged (the charge is used), ENHANCED gameplay only.
en_charged:
	movem.l	d0/a0,-(a7)
	moveq	#0,d0
	tst.w	(opt_gameplay).l
	beq.b	.r
	lea	charge_frames(pc),a0
	cmpa.l	#D_002226,a6
	beq.b	.s
	addq.l	#2,a0
.s:	cmpi.w	#CHARGE_FRAMES,(a0)
	bcs.b	.r
	clr.w	(a0)
	moveq	#1,d0
.r:	tst.w	d0
	movem.l	(a7)+,d0/a0
	rts
	endc
	endc
	ifne	RES_PART
	even
charge_frames:	dc.w	0,0
charge_keep:	dc.w	0,0
	endc
	ifne	OVL_PART
	even

; a6 rushes (EN_RUSH): ne if its hit has landed (its box cooldown runs), else two walk steps on
; towards the other.
en_rush:
	movem.l	d0-d7/a0-a5,-(a7)
	lea	bx_kwon(pc),a0
	cmpa.l	#D_002226,a6
	beq.b	.c
	lea	bx_enemy(pc),a0
.c:	tst.w	(a0)
	bne.b	.hit
	moveq	#2-1,d7
.st:	tst.w	($45e).l
	bne.b	.l
	bsr.w	en_right
	bra.b	.n
.l:	bsr.w	en_left
.n:	dbf	d7,.st
	moveq	#0,d0
	bra.b	.r
.hit:	moveq	#1,d0
.r:	movem.l	(a7)+,d0-d7/a0-a5		; (movem keeps the flags)
	rts

en_can_crouch:					; ne if a6's character crouches
	move.l	d0,-(a7)
	moveq	#CAN_CROUCH,d0
	bsr.w	en_can
	movem.l	(a7)+,d0
	rts

; A crouch's frame ($B / $D, down + a direction) without its own picture: the plain crouch ($C).
en_crouch_pic:
	move.l	d0,-(a7)
	moveq	#CAN_CROUCH_B,d0
	cmpi.w	#$b,$4(a6)
	beq.b	.t
	moveq	#CAN_CROUCH_D,d0
.t:	bsr.w	en_can
	bne.b	.r
	move.w	#$c,$4(a6)
.r:	move.l	(a7)+,d0
	rts
	endc
	endc
	ifne	OVL_PART
	even

en_jump_x:					; a jump's step: right, left or none (+$1C)
	ifd	AV
	move.l	a0,-(a7)			; (the remaster: its own steps, 1 or 2)
	jsr	(en_jtab).l
	beq.b	.one
	cmpi.b	#2,12(a0)
	bcs.b	.one
	movea.l	(a7)+,a0
	bsr.b	en_jump_step
	bra.b	en_jump_step
.one:	movea.l	(a7)+,a0
	endc
en_jump_step:
	cmpi.w	#1,$1c(a6)
	beq.w	en_right
	cmpi.w	#2,$1c(a6)
	beq.w	en_left
	rts

; a0 = the jump's arc (straight, or forward / back), d0 = the place its jump attack shows at (the
; remaster, GAMEPLAY ENHANCED: the character's, moves.txt [jump]).
en_arc:
	ifd	AV
	jsr	(en_jtab).l
	beq.b	.std
	moveq	#0,d0
	tst.w	$1c(a6)
	bne.b	.af
	move.b	8(a0),d0
	movea.l	(a0),a0
	rts
.af:	move.b	9(a0),d0
	movea.l	4(a0),a0
	rts
.std:
	endc
	lea	jump_arc0(pc),a0
	moveq	#EN_ATK0,d0
	tst.w	$1c(a6)
	beq.b	.r
	lea	jump_arc1(pc),a0
	moveq	#EN_ATK1,d0
.r:	rts

en_arc_y:					; y from the arc at +$4E
	bsr.b	en_arc
	move.w	$4e(a6),d0
	moveq	#0,d1
	move.b	(a0,d0.w),d1
	move.w	#EN_FLOOR,d0
	sub.w	d1,d0
	move.w	d0,$2(a6)
	rts
	endc
	ifne	RES_PART
	even

; Heights above the floor, tick by tick (model/ticks.py JUMPS): up EN_RISE ticks to the old
; heights (32 px straight, 64 forward / back), as many down, ending on the floor; EN_ATK*: where
; a jump attack shows (hovering), the first place at or below the old attack height after the top.
EN_ATK0		equ	6
EN_ATK1		equ	11
	endc
	ifne	OVL_PART
	even
jump_arc0:	dc.b	8,16,22,26,29,31,32,31,29,26,22,16,8,0
jump_arc1:	dc.b	17,31,43,52,59,63,64,63,59,52,43,31,17,0
	even

; ---- the timing option (TICKS) -------------------------------------------------------------
; Fight loop ($962, in place of "move.w #FIGHT_FRAMES,(frames_per_pass).l"): the timing for this
; update (opt_timing: tm_*, turbo) and its length.
tick_pace:
	movem.l	d0/a0-a1,-(a7)
	lea	timing_orig(pc),a0
	sf	turbo
	tst.w	(opt_timing).l
	beq.b	.o
	lea	timing_turbo(pc),a0
	st	turbo
.o:	lea	tm(pc),a1
	moveq	#TM_N-1,d0
.c:	move.w	(a0)+,(a1)+
	dbf	d0,.c
	move.w	(tm_frames).l,(frames_per_pass).l
	ifd	ST				; (the ST: its drawing takes about 3.7 frames an update, st_abi.i: 4 at
	ifnd	ST_PACE3			; least, an even pace: 12.5 updates a second, the user's "if the
	cmpi.w	#4,(frames_per_pass).l		; difference turns out to be excessive, we bring it down to 12.5";
	scs	(ai_tp).l			; test builds, atari/emu/ai_same.py: ST_PACE3 the Amiga's 3, Hatari's
	bcc.b	.st				; processor at 32 MHz to keep it; AI_OLD the AI's button every frame,
	move.w	#4,(frames_per_pass).l		; as before 2026-11-19; ai_tp: a frame added, the AI's button not to
.st:						; count it, ai_res_code.i)
	endc
	endc
	movem.l	(a7)+,d0/a0-a1
	rts

; Fight loop ($96A, in place of the $468 count): turbo, a tick; 3 in 5 start an old pass
; (pass_tick), on which the AI decides, the thrown object moves and the throw cooldown ($468)
; counts. Original: every update is a pass.
tick_clock:
	st	pass_tick
	tst.b	turbo
	beq.b	.cool
	sf	pass_tick
	addq.w	#3,(tick_phase).l
	cmpi.w	#5,(tick_phase).l
	bcs.b	.r
	subq.w	#5,(tick_phase).l
	st	pass_tick
.cool:
	ifd	SLOTS
	tst.w	(fr_cool).l			; Franz's throws (slots.i)
	beq.b	.fc
	subq.w	#1,(fr_cool).l
.fc:
	endc
	tst.w	($468).l
	beq.b	.r
	subq.w	#1,($468).l
.r:	rts

tick_ai:					; L_003a26: the AI, on the old passes; between them
	ifd	TRACE				; (the remaster's trace: then the bot and a record,
	ifd	AV				; trace.i)
	bsr.b	.go
	jmp	(trace_tick).l
.go:
	endc
	endc
	ifd	SLOTS
	jsr	(slot2_tick).l			; versus: player 2; BALANCED: the new AI, every
	beq.b	.tiertex			; update (versus.i, ai.i)
	rts
.tiertex:
	endc
	tst.b	pass_tick			; its directions are held, its fire is gone
	bne.b	.ai
	andi.w	#$f,($2276+6).l
	rts
.ai:	lea	(D_002276).l,a6			; the replaced instructions
	lea	(D_002226).l,a5
	jmp	(L_003a2e).l

tick_thrown:					; L_003d98: the thrown object, on the old passes
	tst.b	pass_tick
	beq.b	.r
	lea	(D_002366).l,a1			; the replaced instructions
	tst.w	$6(a1)
	beq.b	.r
	jmp	(L_003da6).l
.r:	rts

; L_002f68: $45E = Kwon is right of the enemy (or at the same x); turbo: by the pixel positions,
; each first following its x where something else moved it (a round's reset, the arena clamp).
tick_side:
	ifd	AV
	sf	(side_x).l			; (the remaster: not crossed in a charge till found so, jumps.i
	endc					; side_held)
	tst.b	turbo
	bne.b	.t
	ifnd	AV
	clr.w	($45e).l			; original: as L_002f68
	lea	(D_002226).l,a6
	move.w	$0(a6),d0
	cmp.w	$50(a6),d0
	bcs.b	.r
	move.w	#1,($45e).l
	rts
	else
	bra.w	side_orig			; (the same, held while a Brutus charges: jumps.i)
	endc
.t:	lea	(D_002276).l,a6
	bsr.b	.sync
	lea	(D_002226).l,a6
	bsr.b	.sync
	ifd	AV
	jsr	(side_mid).l			; the remaster: by their middles (jumps.i)
	bne.b	.r
	endc
	clr.w	($45e).l
	move.w	$4c(a6),d0
	cmp.w	($2276+$4c).l,d0
	bcs.b	.r
	move.w	#1,($45e).l
.r:	rts
.sync:	move.w	$4c(a6),d0
	lsr.w	#7,d0
	cmp.w	$0(a6),d0
	beq.b	.s
	move.w	$0(a6),d0
	lsl.w	#7,d0
	move.w	d0,$4c(a6)
.s:	rts

; The game's own counts of passes (hkm.s, at their sites in place of an instruction of the same
; size): this timing's (tm_*), with the flags or effect the instruction had.
tk_end40:					; $9C4 "cmpi.w #$14,$40(a0)": the round ends (lying)
	move.l	d0,-(a7)
	move.w	$40(a0),d0
	cmp.w	(tm_end).l,d0
	movem.l	(a7)+,d0			; (movem keeps the flags)
	rts
tk_end42:					; $9F6 "cmpi.w #$14,$42(a0)": (celebrating)
	move.l	d0,-(a7)
	move.w	$42(a0),d0
	cmp.w	(tm_end).l,d0
	movem.l	(a7)+,d0
	rts
tk_down_a1:					; $A58 "move.w #$1e,$42(a1) / move.w #$1e,$90(a1)"
	move.w	(tm_down).l,$42(a1)
	move.w	(tm_down).l,$90(a1)
	rts
tk_down_a0:					; $A7C, the same with a0
	move.w	(tm_down).l,$42(a0)
	move.w	(tm_down).l,$90(a0)
	rts
tk_recharge:					; $B68 "cmpi.w #8,(D_000b36).l"
	move.l	d0,-(a7)
	move.w	(D_000b36).l,d0
	cmp.w	(tm_recharge).l,d0
	movem.l	(a7)+,d0
	rts
tk_spark:					; $375C / $37D4 "move.w #4,$6(a0)"
	move.w	(tm_spark).l,$6(a0)
	ifd	ANIM
	jmp	(cue_note).l			; (its blow's strength: cue_size.i)
	endc
	rts
tk_fall:					; $3958 "move.w #8,$3c(a5)"
	ifnd	AV
	move.w	(tm_fall).l,$3c(a5)
	else
	tst.b	(demo_on).l			; (the attract's demo fight: silent, its tune going on: demo.i)
	bne.b	.d
	jsr	(sx_reel).l			; (and the beaten one's groan: sfxload.i)
	rts
.d:	move.w	(tm_fall).l,$3c(a5)
	endc
	rts
tk_thrown:					; $3D44 "move.w #$14,$6(a1)"
	move.w	(tm_thrown).l,$6(a1)
	ifd	SLOTS
	clr.b	(fr_kind).l			; (the AI's throw: Tiertex's flight, slots.i)
	endc
	rts
	endc
	ifne	RES_PART
	even

tick_phase:	dc.w	2			; (the first tick starts a pass)
pass_tick:	dc.b	0
turbo:		dc.b	0			; this update's timing (opt_timing)
	even
; tm_*, as timing_orig / timing_turbo: 1 pass, 2 passes, rising, lying / celebrating, the hit
; cooldown, the round end, recharge, a spark, falling, a thrown object, the input buffer, the
; update's frames
timing_orig:	dc.w	1,2,4,$1e,5,$14,8,4,8,$14,2,FIGHT_FRAMES
timing_turbo:	dc.w	2,3,7,50,8,33,13,7,13,33,3,3
	ifnd	CONTENT
opt_timing:	dc.w	TIMING_DEFAULT		; (test builds; content: the options, menu.i)
opt_gameplay:	dc.w	GAMEPLAY_DEFAULT	; 0 Tiertex's, 1 enhanced (step 5)
	endc
	endc
	endc
	ifne	RES_PART
	even

; Durations in this timing's updates (original values; TICKS: set by tick_pace).
tm:
tm_1:		dc.w	1			; 1 pass
tm_2:		dc.w	2			; 2 passes
tm_rise:	dc.w	4			; a jump going up
tm_down:	dc.w	$1e			; lying, the winner celebrating
tm_cool:	dc.w	5			; after a hit, no other
tm_end:		dc.w	$14			; the round ends when lying / celebrating drops below it
tm_recharge:	dc.w	8			; energy +1 every ...
tm_spark:	dc.w	4			; a hit spark on display
tm_fall:	dc.w	8			; falling after the last energy point
tm_thrown:	dc.w	$14			; a thrown object's timer
tm_buf:		dc.w	2			; (enhanced) a fire input kept
tm_frames:	dc.w	FIGHT_FRAMES		; video frames an update
TM_N		equ	(*-tm)/2

; ---- the move set (faithful: Tiertex's moves, model/moveset.py MOVES) ------------------------------
EM_PUNCH	equ	1
EM_KICK		equ	2
EM_SPINKICK	equ	3
EM_CPUNCH	equ	4
EM_SWEEP	equ	5
EM_SPINSWEEP	equ	6
EM_JKICK	equ	7			; jump attacks
EM_FLYKICK	equ	8
EM_FLYSPIN	equ	9
EM_CHARGE	equ	10			; Brutus's (6c)
CAN_CROUCH	equ	11			; char_can's other bits (the moves': EM_*)
CAN_CROUCH_B	equ	12
CAN_CROUCH_D	equ	13
CAN_JUMP	equ	14
	include	"brutus_h.i"			; (Brutus's charge: CHARGE_FRAMES, CHARGE_KEEP)
	endc
	ifnd	MOVES_MACRO			; (the remaster: defined by its first part)
MOVES_MACRO	equ	1

; \1: label suffix, \2 / \3: 1 / 2 passes in this timing's updates, \4: Brutus's charge (8 passes)
moves	macro
mv_punch\1:	dc.b	2,\2,0,0,	$e,\2,0,0,	EN_KEEP,\3,0,0
mv_kick\1:	dc.b	2,\3,1<<EN_CLEARJ,0,	$a,\2,0,0,	EN_KEEP,\3,0,0
mv_spinkick\1:	dc.b	3,\3,1<<EN_CLEARJ,0,	$a,\2,0,0,	EN_KEEP,\2,1<<EN_TURN,0,	EN_KEEP,\3,0,0
mv_cpunch\1:	dc.b	2,0,1<<EN_MASK,0,	4,\2,0,0,	EN_KEEP,\3,0,0
mv_sweep\1:	dc.b	2,0,1<<EN_MASK,0,	5,\2,0,0,	EN_KEEP,\3,0,0
mv_spinsweep\1:	dc.b	3,0,1<<EN_MASK,0,	5,\2,0,0,	EN_KEEP,\2,1<<EN_TURN,0,	EN_KEEP,\2,0,0
mv_jkick\1:	dc.b	2,0,0,0,	3,\3,0,0,	0,\2,0,0
mv_flykick\1:	dc.b	2,0,0,0,	2,\3,0,0,	0,\2,0,0
mv_flyspin\1:	dc.b	3,0,0,0,	2,\2,1<<EN_TURN,0,	2,\2,0,0,	0,\2,0,0
mv_charge\1:	dc.b	2,\3,1<<EN_MASK,0,	4,\4,1<<EN_RUSH,0,	EN_KEEP,\3,0,0
	even
	endm
	endc
	ifne	RES_PART
	even

move_table:
	dc.l	mv_punch_o,mv_kick_o,mv_spinkick_o,mv_cpunch_o,mv_sweep_o,mv_spinsweep_o
	dc.l	mv_jkick_o,mv_flykick_o,mv_flyspin_o,mv_charge_o
	moves	_o,1,2,8
	ifd	TICKS
move_table_t:					; turbo: in ticks (x 5/3: 1 pass = 2, 2 = 3)
	dc.l	mv_punch_t,mv_kick_t,mv_spinkick_t,mv_cpunch_t,mv_sweep_t,mv_spinsweep_t
	dc.l	mv_jkick_t,mv_flykick_t,mv_flyspin_t,mv_charge_t
	moves	_t,2,3,13
	endc

; input on the floor: code.w, direction.b (0 any, 1 forward, 2 back), move.b; -1 = end
dispatch_table:
	dc.w	$10
	dc.b	0,EM_PUNCH
	dc.w	$11
	dc.b	1,EM_KICK
	dc.w	$11
	dc.b	2,EM_SPINKICK
	dc.w	$12
	dc.b	1,EM_KICK
	dc.w	$12
	dc.b	2,EM_SPINKICK
	dc.w	$14
	dc.b	0,EM_CPUNCH
	dc.w	$15
	dc.b	1,EM_SWEEP
	dc.w	$15
	dc.b	2,EM_SPINSWEEP
	dc.w	$16
	dc.b	1,EM_SWEEP
	dc.w	$16
	dc.b	2,EM_SPINSWEEP
	dc.w	-1
; fire in a jump, by direction: none, forward, back
jump_attack_table:
	dc.b	EM_JKICK,EM_FLYKICK,EM_FLYSPIN
	even

	endc
	ifd	BOXES
	ifne	RES_PART
	even
; ---- hits by boxes (BOXES builds: enhanced and up; model/moveset.py Engine.hits_by_boxes) -----------
; In place of L_003598, the hit check after each fighter's update (a6 = attacker, a5 = the other,
; $45E = a6 is to the right, $464 = 0 / 2: Kwon / the enemy attacks): after Kwon's update nothing;
; after the enemy's, both hits at once. A hit is the attacker's attack box on one of the other's
; body boxes (box_tables, boxes_data.i), placed as draw_frame places the frame: the same reach from
; either side. Both landing: whoever's attack showed first wins; both from the same update: a clash,
; neither hits and both are pushed back. After a hit the attacker lands no other for tm_cool updates
; (the original's $46E, Kwon's only). Boxes touching without a hit push the fighter back, as the
; original's frame boxes do (not while hit, falling, lying or jumping over). The spark, the damage
; and the steps are the game's own (L_003706, L_0038d4, L_00350e / L_003534).

BX_REC		equ	12			; per frame: body, second body, attack (x0, x1, y0, y1)
BX_FIGHTER	equ	18*BX_REC
	endc
	ifne	OVL_PART
	even

box_hits:
	cmpa.l	#D_002226,a6
	bne.b	.both
	rts
.both:	movem.l	d0-d7/a0-a6,-(a7)
	ifd	AV
	lea	(sh_state+SH_PHASE).l,a0	; Shepski riding Brutus: his place on the back now
	lea	(D_002226).l,a6			; that both have moved (shepski.i sh_late, his
	lea	(D_002276).l,a5			; slot's otherwise unused fly entry; in his own
	lea	(SPEC_A+FSX_FLY).l,a1		; update, slot 1's, a step behind the other's)
	cmpi.w	#SH_RIDE,(a0)
	beq.b	.rd
	exg	a5,a6
	lea	(SPEC_B+FSX_FLY).l,a1
	cmpi.w	#SH_RIDE,SH_LEN(a0)
	bne.b	.nr
.rd:	eori.w	#1,($45e).l			; ($45E as slot 1's: spec.i fs_cget, fs_cset)
	jsr	(a1)
	eori.w	#1,($45e).l
.nr:
	endc
	move.w	($45e).l,-(a7)			; (restored: L_002f88 flips it next)
	move.w	($464).l,-(a7)
	move.w	($45e).l,d0
	eori.w	#1,d0
	move.w	d0,(bx_side).l
	addq.w	#1,(bx_pass).l			; (0: no attack shown)
	bne.b	.p
	addq.w	#1,(bx_pass).l
.p:	lea	(D_002226).l,a6
	lea	bx_kwon(pc),a4
	bsr.w	bx_tick
	lea	(D_002276).l,a6
	lea	bx_enemy(pc),a4
	bsr.w	bx_tick
	lea	(D_002226).l,a6			; who reaches whom
	lea	(D_002276).l,a5
	lea	bx_kwon(pc),a4
	bsr.w	bx_reaches
	exg	a5,a6
	lea	bx_enemy(pc),a4
	bsr.w	bx_reaches
	lea	bx_kwon(pc),a0
	lea	bx_enemy(pc),a1
	move.w	4(a0),d0			; both: who started first
	and.w	4(a1),d0
	beq.b	.one
	ifd	AV
	jsr	(bx_charge_trade).l		; (one of them charging: the other's blow, guard.i)
	bne.b	.one
	endc
	move.w	2(a0),d0
	cmp.w	2(a1),d0
	bne.b	.first
	lea	(D_002226).l,a6			; a clash
	bsr.w	bx_back
	lea	(D_002276).l,a6
	bsr.w	bx_back
	bra.b	.done
.first:	bcs.b	.kfirst
	clr.w	4(a0)
	bra.b	.one
.kfirst:
	clr.w	4(a1)
.one:	move.w	4(a0),d0
	or.w	4(a1),d0
	move.w	d0,(bx_any).l
	lea	(D_002226).l,a6
	lea	(D_002276).l,a5
	lea	bx_kwon(pc),a4
	bsr.w	bx_settle
	exg	a5,a6
	lea	bx_enemy(pc),a4
	bsr.w	bx_settle
.done:	move.w	(a7)+,($464).l
	move.w	(a7)+,($45e).l
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; a6 = fighter, a4 = its state: the cooldown runs down; the update its attack box appeared
bx_tick:
	tst.w	(a4)
	beq.b	.c
	subq.w	#1,(a4)
.c:	movea.l	a6,a2
	bsr.w	bx_rec
	tst.b	9(a0)
	bne.b	.atk
	clr.w	2(a4)
	rts
.atk:	tst.w	2(a4)
	bne.b	.r
	move.w	(bx_pass).l,2(a4)
.r:	rts

; a6 = attacker, a5 = the other, a4 = the attacker's state: 4(a4) = 1 if its attack lands
bx_reaches:
	clr.w	4(a4)
	tst.w	(a4)				; cooling down
	bne.b	.r
	move.w	$3e(a5),d0			; the other hit, falling, lying, celebrating, jumping over
	or.w	$3c(a5),d0
	or.w	$40(a5),d0
	or.w	$42(a5),d0
	bne.b	.r
	movea.l	a5,a2
	ifd	AV
	tst.w	(opt_gameplay).l		; the remaster, ENHANCED: one jumping forward / back is
	bne.b	.air				; hit in the air as anyone, by whatever reaches him
	endc					; (user: one rule; Tiertex's roll passed under every
	bsr.w	bx_rolling			; blow; it still passes, not pushed)
	bne.b	.r
.air:	movea.l	a6,a2
	bsr.w	bx_rec
	lea	8(a0),a1			; the attack box
	bsr.w	bx_place
	beq.b	.r
	lea	bx_a(pc),a3
	movem.w	d0-d3,(a3)
	movea.l	a5,a2
	bsr.w	bx_on_body
	beq.b	.r
	move.w	#1,4(a4)
.r:	rts

; a6 = attacker, a5 = the other, a4 = the attacker's state: its hit, or a push if they touch
bx_settle:
	tst.w	4(a4)
	bne.w	bx_land
	tst.w	(bx_any).l
	bne.b	.r
	ifd	AV
	tst.b	(side_x).l			; (crossed in Brutus's charge, the side held: no push, else
	bne.b	.r				; back across him: jumps.i side_held)
	endc
	movea.l	a6,a2
	bsr.w	bx_still
	bne.b	.r
	movea.l	a5,a2
	bsr.w	bx_still
	bne.b	.r
	bsr.w	bx_touching
	bne.w	bx_back
.r:	rts

bx_land:
	ifd	AV
	bsr.w	en_landed			; (no whiff: en_whiff)
	cmpi.w	#EN_FLOOR,$2(a6)		; (in the air: his jump attack landed, bx_cross)
	beq.b	.gnd
	lea	(bx_airhit).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.ah
	addq.l	#1,a0
.ah:	st	(a0)
.gnd:
	endc
	lea	(D_00384a).l,a0			; the attack's index (the spark's height), as L_003676
	moveq	#0,d7
.find:	move.w	(a0,d7.w),d0
	cmp.w	$4(a6),d0
	beq.b	.got
	cmp.w	#$ff,d0
	beq.b	.none
	addq.w	#2,d7
	bra.b	.find
.none:	moveq	#0,d7
.got:	move.w	d7,$4a(a6)
	ifd	AV
	jsr	(bk_land).l			; blocked (blocks.i)
	bne.w	.air
	endc
	clr.w	($464).l			; who attacks (the spark, the damage)
	cmpa.l	#D_002226,a6
	beq.b	.k
	move.w	#2,($464).l
.k:	movem.l	a4-a6,-(a7)
	jsr	(L_003706).l			; the spark, by the other's frame as hit
	movem.l	(a7),a4-a6
	move.w	$38(a6),d0			; the damage: the drawn width - 4 (x the factor), or the hold
	subq.w	#4,d0
	ifnd	SLOTS
	jsr	(L_0038d4).l
	else
	jsr	(damage).l			; (enhanced: by the move, damage.i)
	endc
	movem.l	(a7)+,a4-a6
	ifnd	SLOTS
	move.w	(tm_1).l,$3e(a5)		; hit (its next updates: the step back)
	else
	jsr	(push_set).l			; hit: its push back, by the blow (damage.i)
	endc
	ifd	AV
	jsr	(bk_charge_stop).l		; (a strong blow stops Brutus's charge: blocks.i)
	endc
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.b	.air
	move.w	#$10,$4(a5)			; shown at once
.air:	move.w	(tm_cool).l,(a4)
	clr.w	($448).l
	cmpa.l	#D_002226,a6
	beq.b	.r
	move.w	#1,($448).l
.r:	rts

bx_back:					; a6 pushed back, away from the other
	move.w	(bx_side).l,d0
	cmpa.l	#D_002226,a6
	beq.b	.k
	eori.w	#1,d0
.k:	move.w	d0,($45e).l
	bra.w	en_back

; a2 = fighter: ne if it is hit, falling, lying or jumping over (no push either way)
bx_still:
	move.w	$3e(a2),d4
	or.w	$3c(a2),d4
	or.w	$40(a2),d4
	ifnd	AV
	beq.b	bx_rolling
	else
	bne.b	.r
	tst.w	(opt_gameplay).l		; the remaster, ENHANCED: a jumper whose body touches the
	beq.b	bx_rolling			; other's is pushed as anyone (user: only one high enough
	bsr.b	bx_cross			; leaps over: Shepski over one crouching); but both in
	bne.b	.r				; the air pass (bx_cross); (eq)
	moveq	#0,d4
.r:
	endc
	rts
	ifd	AV
; ne (d4 1) if both are in the air and neither's jump attack has landed this jump (user 2026-10-31: they may
; pass, swapping sides; one landing a blow, or on the floor: pushed as ever). Each one's bx_airhit (set by
; bx_land) cleared when he is on the floor.
bx_cross:
	jsr	(mg_vpass).l			; (Miguel's vault: over him, ne, d4 1: mg_res.i)
	beq.b	.cr
	rts
.cr:	move.l	a0,-(a7)
	lea	(bx_airhit).l,a0
	moveq	#0,d4
	cmpi.w	#EN_FLOOR,(D_002226+2).l
	bne.b	.k
	sf	(a0)
	moveq	#1,d4
.k:	cmpi.w	#EN_FLOOR,(D_002276+2).l
	bne.b	.e
	sf	1(a0)
	moveq	#1,d4
.e:	tst.w	d4				; (one on the floor: pushed)
	bne.b	.no
	tst.w	(a0)
	bne.b	.no
	moveq	#1,d4
	bra.b	.r
.no:	moveq	#0,d4
.r:	movea.l	(a7)+,a0
	tst.w	d4
	rts
	endc

; a2 = fighter: ne if it is jumping forward / back on a jump frame (passes over: the original's +$3A)
bx_rolling:
	tst.w	$1c(a2)
	beq.b	.no
	cmpi.w	#1,$4(a2)
	bhi.b	.no
	moveq	#1,d4
	rts
.no:	moveq	#0,d4
	rts

; a6, a5: ne if any of a6's boxes is on one of a5's body boxes
bx_touching:
	movea.l	a6,a2
	bsr.w	bx_rec
	moveq	#3-1,d6
.box:	movea.l	a0,a1
	movea.l	a6,a2
	bsr.w	bx_place
	beq.b	.next
	lea	bx_a(pc),a3
	movem.w	d0-d3,(a3)
	movea.l	a5,a2
	bsr.w	bx_on_body
	bne.b	.r
.next:	addq.l	#4,a0
	dbf	d6,.box
	moveq	#0,d4
.r:	rts

; bx_a = a placed box, a2 = fighter: ne if it is on one of a2's body boxes (a0 kept)
bx_on_body:
	move.l	a0,-(a7)
	bsr.w	bx_rec
	movea.l	a0,a1
	bsr.w	bx_place
	beq.b	.second
	bsr.w	bx_meets
	bne.b	.r
.second:
	lea	4(a0),a1
	bsr.w	bx_place
	beq.b	.r
	bsr.w	bx_meets
.r:	movea.l	(a7)+,a0
	rts

; d0-d3 = a placed box: ne if it overlaps bx_a
bx_meets:
	lea	bx_a(pc),a3
	cmp.w	(a3),d1
	ble.b	.no
	cmp.w	2(a3),d0
	bge.b	.no
	cmp.w	4(a3),d3
	ble.b	.no
	cmp.w	6(a3),d2
	bge.b	.no
	moveq	#1,d4
	rts
.no:	moveq	#0,d4
	rts

; a2 = fighter, a1 = one of its boxes: d0-d3 = x0, x1, y0, y1 on the screen (eq: no such box).
; Facing right from x * 8; facing left mirrored, the back edge at x * 8 + 16.
bx_place:
	moveq	#0,d1
	move.b	1(a1),d1
	beq.b	.r
	moveq	#0,d0
	move.b	(a1),d0
	tst.w	$8(a2)
	beq.b	.right
	moveq	#16,d2
	sub.w	d1,d2
	moveq	#16,d1
	sub.w	d0,d1
	move.w	d2,d0
.right:	move.w	(a2),d2
	lsl.w	#3,d2
	ifd	TICKS
	tst.b	(turbo).l
	beq.b	.x
	move.w	$4c(a2),d2			; (turbo: x in 1/16 px)
	lsr.w	#4,d2
.x:
	endc
	add.w	d2,d0
	add.w	d2,d1
	move.b	2(a1),d2
	ext.w	d2
	add.w	$2(a2),d2
	move.b	3(a1),d3
	ext.w	d3
	add.w	$2(a2),d3
	ifd	AV
	move.w	d0,-(a7)			; (Shepski's leap: its arc, guard.i)
	jsr	(sh_lift).l
	sub.w	d0,d2
	sub.w	d0,d3
	move.w	(a7)+,d0
	endc
	moveq	#1,d4
.r:	rts

; a2 = fighter: a0 -> its record in box_tables for the frame it shows (past the table: frame 16's;
; the remaster: in its slot's area, pack.i SLOT_BOXES)
bx_rec:
	ifd	AV
	lea	(KWON_DIR+SLOT_BOXES).l,a0
	cmpa.l	#D_002226,a2
	beq.b	.k
	lea	(ENEMY_DIR+SLOT_BOXES).l,a0
	bra.b	.k
	endc
	lea	(box_tables).l,a0
	ifnd	SLOTS
	cmpa.l	#D_002226,a2
	beq.b	.k
	move.w	($42e).l,d0
	addq.w	#1,d0
	else
	move.w	(slot_char).l,d0		; slots: the slot's character (slots.i)
	cmpa.l	#D_002226,a2
	beq.b	.c
	move.w	(slot_char+2).l,d0
.c:
	endc
	mulu.w	#BX_FIGHTER,d0
	adda.l	d0,a0
.k:	move.w	$4(a2),d0
	cmp.w	#FRAMES_MAX,d0
	bcs.b	.f
	moveq	#16,d0
.f:	mulu.w	#BX_REC,d0
	adda.l	d0,a0
	rts
	endc
	ifne	RES_PART
	even

bx_kwon:	dc.w	0,0,0			; cooldown, the update its attack appeared, lands
bx_enemy:	dc.w	0,0,0
bx_side:	dc.w	0			; Kwon is to the right
bx_pass:	dc.w	0
bx_any:		dc.w	0
bx_a:		dc.w	0,0,0,0
	ifd	AV
bx_airhit:	dc.b	0,0			; Kwon's, the enemy's: his jump attack landed this jump
bx_landed:	dc.b	0,0			; ... his floor move's blow landed (hit or blocked) or he
						; threw (en_whiff)
bx_wpend:	dc.b	0,0			; ... his thrown one flies, his whiff spared if it lands
						; in time (fz_res.i fz_intime; bx_landed + 2)
	endc
	endc
	endc
