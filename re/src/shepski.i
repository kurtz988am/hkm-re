; shepski.i - Shepski's own moves (step 7, docs/step7_design.md; AV builds, the freed samples' block),
; GAMEPLAY ENHANCED.
; His rearing (frames 10 / 14: his punch, kick and back kick show it) hardly ever hit (user): its paws
; reached less far than his snout and only a tall fighter's head. Now (user, 1-4): he springs forward as
; he rears (the charge's rush: twice the walk until the blow lands), it comes out at once and recovers
; slowly (a counter, not to be spammed), its paws reach further and lower (content/boxes.txt,
; "remaster" lines), and it shoves hard (twice the blow's push).
; His sweep (down + forward + fire) is a dash-bite (user): from the flattened crouch, a gallop
; forward into a bite with the jaws ahead (frames $B, 21, 5), rushing until it lands, with the spin
; sweep's damage. Against spamming it (user): a standing guard blocks it too (blocks.i); landing, it
; pushes nothing, he does not step back but follows through into the victim's reach (sh_follow), and
; he recovers just after a light low answer lands, before a medium one; missed or blocked, a long
; recovery standing (his guard: in reach of anyone's low blows; high ones pass over him, as ever).
; His special (user): forward, forward + fire, a double tap (sh_motion, a generous window) is a
; leaping bite (frame 19, raised: in the air), rushing in, the charge's damage (Brutus's move id:
; Shepski has no charge); if it lands on a fighter on the floor and is not blocked, he latches on
; (sh_latch, frame 20 at the throat): the victim reels, not pushed, and takes SH_BITES_N chipping bites
; (a quarter of the leap's damage each, the spark and the sound), then throws him off: back to his side,
; flat (frame $B), the victim free a moment before him.
; His lunge-bite (user 2026-11-12): forward + fire (forward, forward + fire still the leap; back + fire the
; rearing): low and flat, rushing, the bite at the shins (frame 18), the spin kick's points (moves.txt
; [remaster] his high kick), a long recovery (model trial F: 47%, his AI's choices more varied).
; His second round (user 2026-11-12): down + back + fire (his spin sweep's input, the dash's twin until
; then) is a crouch counter-bite: flat at once (high blows pass over him), a snap at the ankles in place
; (frame 29), a sweep's damage and fall, a low blow (blocks.i: a crouching block only); back, back + fire
; (sh_motion: the leap's double tap, the other way) is his bark (frame 30): no damage, the other, on the
; floor within reach of his snout, startled (dazed a moment, his move over: spec.i fs_daze); a cooldown.
; His ride (user 2026-11-26: "Can Shepski jump on top of Brutus and ride him, say during a charge?"): his jump
; forward, no attack, onto Brutus's charge, coming down onto his back (sh_ride; user: "a little too easy to pull
; off": not straight, not back, from near his arc's top, a tighter window); he lands no blow, none lands on him;
; his buck and his horn hook throw him off with their damage (user: only those, his moves with a big movement);
; back, back + fire his bark (user: as on the floor, sh_motion; Brutus startled, he jumps off); a fresh up, his
; jump the stick's way from his back (user: "as if Brutus were merely ground": sh_update .jo); the computer's
; off as the charge is over; 3 s at most.

	include	"shepski_h.i"

; His slot (spec.i: assembled by build.py for SPEC_A and SPEC_B; the common layout, FSX_*). Its routines run for
; his side alone (spec.i fs_go by spec_char, spec_in's copy of slot_char): none tests his character (its five
; tests gone 2026-11-26, for the ride's room: none failed in 310,000 traced frames, either slot, a mirror match,
; demo fights).
	dc.w	CHAR_SHEPSKI_
	bra.w	sh_update
	bra.w	sh_move
	bra.w	sh_push
	dc.w	$b040,$4e75			; (hit)
	bra.w	sh_draw				; (draw: the other's, sh_post's leg)
	bra.w	sh_recoil
	bra.w	sh_post				; (post: the other's near leg over him)
	bra.w	sh_ai_lands			; (lands)
	bra.w	sh_special			; (special)
	bra.w	sh_late				; (fly: none of his; engine.i box_hits calls it, his ride)
	bra.w	sh_aiplan			; (ai plan: his bark's)

; engine.i en_move, a0 = the record of the move in slot a2: Shepski's rearing (his floor move a kick or
; a back kick) takes its own. (His jump attacks are dives, jumps.i en_dive: their records never run, so the
; back one's turn never shows; checked 2026-11-16, the user's "let's remove Shepski's airborne spin".)

sh_move:
	tst.w	(opt_gameplay).l
	beq.w	.r
	movem.l	d0-d2/a1,-(a7)
	lea	$20(a6),a1			; (the floor move's slot, not the jump attack's)
	cmpa.l	a1,a2
	bne.w	.x
	cmpi.w	#EM_KICK,(a2)			; forward + fire after forward, down: the leap
	bne.b	.nk
	bsr.w	sh_st
	cmpi.w	#$103,SH_STAGE(a1)		; (armed, forward: sh_motion)
	bne.b	.nk
	clr.w	SH_STAGE(a1)
	move.w	#EM_CHARGE,(a2)
.nk:	cmpi.w	#EM_CHARGE,(a2)
	bne.b	.nl
	moveq	#SH_MV_LEAP,d1
	bra.w	.mv
.nl:	cmpi.w	#EM_CPUNCH,(a2)			; his bark under way (its id: his crouching punch's,
	beq.b	.bark				; a move he has not)
	cmpi.w	#EM_SPINKICK,(a2)		; back + fire after back, back: the bark (user
	bne.b	.nr				; 2026-11-12), not cooling down
	bsr.w	sh_st
	cmpi.w	#$203,SH_STAGE(a1)		; (armed, back: sh_motion)
	bne.b	.nr
	tst.w	SH_BCOOL(a1)
	bne.b	.nr
	clr.w	SH_STAGE(a1)
	clr.w	SH_DHIT(a1)			; (sh_update: not barked yet)
	move.w	#EM_CPUNCH,(a2)
.bark:	moveq	#SH_MV_BARK,d1
	bra.b	.mv
.nr:	moveq	#SH_MV_LUNGE,d1			; forward + fire: the lunge-bite (user 2026-11-12)
	cmpi.w	#EM_KICK,(a2)
	beq.b	.mv
	moveq	#SH_MV_REAR,d1			; back + fire: the rearing
	cmpi.w	#EM_SPINKICK,(a2)
	beq.b	.mv
.dash:	cmpi.w	#EM_SWEEP,(a2)			; his sweeps: down + back + fire the counter-bite
	beq.b	.sw				; (EM_SWEEP: a sweep's damage and fall; user
	cmpi.w	#EM_SPINSWEEP,(a2)		; 2026-11-12), down + forward + fire the dash
	bne.b	.x				; (EM_SPINSWEEP: its damage, user: a little more,
.sw:	move.w	2(a2),d0			; as it is punished now)
	or.w	4(a2),d0
	bne.b	.uw
	move.w	$6(a6),d0			; a new one (en_move reads it twice in its first
	jsr	(en_rel).l			; update, its id switched by the first): the way
	move.w	#EM_SPINSWEEP,(a2)		; held
	subq.w	#2,d1
	bne.b	.d0
	move.w	#EM_SWEEP,(a2)
	bra.b	.snap
.uw:	cmpi.w	#EM_SWEEP,(a2)			; (under way: its id)
	beq.b	.snap
.d0:	cmpi.w	#EM_SPINSWEEP,(a2)
	bne.b	.x
.d:	bsr.w	sh_st				; landed (sh_push): the short recovery; a new one:
	move.w	2(a2),d0			; not yet
	or.w	4(a2),d0
	bne.b	.d2
	clr.w	SH_DHIT(a1)
	move.w	#-1,SH_T(a1)			; (a dash under way: sh_hop; the latch's count otherwise)
.d2:	moveq	#SH_MV_DASH,d1
	tst.w	SH_DHIT(a1)
	beq.b	.mv
	moveq	#SH_MV_DASHH,d1
	bra.b	.mv
.snap:	moveq	#SH_MV_SNAP,d1
.mv:	bsr.w	sh_mv
.x:	movem.l	(a7)+,d0-d2/a1
.r:	rts

; damage.i push_do, d0 = the walk steps of a blow's push, d4 = the move, a6 the attacker, a5 the other:
; Shepski's rearing shoves twice as far; his leap, landing (not blocked) on a fighter on the floor,
; pushes nothing: he latches on (sh_latch from his next update).
sh_push:
	cmp.w	#EM_CHARGE,d4
	bne.b	.nc
	tst.b	(bk_now).l			; (blocked: as any blow)
	bne.b	.r
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.b	.r
	move.l	a1,-(a7)
	bsr.w	sh_st
	move.l	#1<<16,SH_PHASE(a1)		; (SH_T 0)
	clr.w	SH_BITES(a1)
	movea.l	(a7)+,a1
	moveq	#0,d0				; no push
	rts
.nc:	cmp.w	#EM_SPINSWEEP,d4		; his dash-bite landing: no push, short recovery (his
	bne.b	.nd				; counter-bite, EM_SWEEP: a sweep's)
	tst.b	(bk_now).l
	bne.b	.r
	move.l	a1,-(a7)
	bsr.w	sh_st
	move.w	#1,SH_DHIT(a1)
	movea.l	(a7)+,a1
	moveq	#0,d0				; no push (sh_update: he follows through)
	rts
.nd:	cmp.w	#EM_SPINKICK,d4
	bhi.b	.r
	tst.w	d4
	beq.b	.r
	add.w	d0,d0
.r:	rts

; damage.i push_do, the attacker's recoil (d4 the move, a6 the attacker): eq for none, Shepski's
; dash-bite landing (he stays, in reach of the answer; his counter-bite, EM_SWEEP: as anyone's).
sh_recoil:
	cmp.w	#EM_SPINSWEEP,d4
	bne.b	.eq
	tst.b	(bk_now).l
	bne.b	.eq
	andi.b	#$fb,ccr			; (ne: none)
	rts
.eq:	cmp.w	d0,d0
	rts

SH_BITES_N	equ	3			; bites before he is thrown off (user)

; engine.i engine_fighter, every update of a6 (a5 the other, $45E: a6 on the right), GAMEPLAY ENHANCED:
; Shepski's motion and his latch. ne: the latch did his update (the engine does nothing more).
sh_update:
	movem.l	d0-d2/a0-a2,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.r				; (eq: the engine's update)
	bsr.w	sh_st
	movea.l	a1,a2
	bsr.w	sh_motion
	bsr.w	sh_hop
	cmpi.w	#1,SH_DHIT(a2)			; his dash-bite landed and over: he follows
	bne.b	.nf				; through, into her reach (once)
	tst.w	$20(a6)
	bne.b	.nf
	tst.w	$3e(a6)
	bne.b	.nf
	move.w	#2,SH_DHIT(a2)
	bsr.w	sh_follow
.nf:	tst.w	SH_BCOOL(a2)			; his bark's cooldown
	beq.b	.nc
	subq.w	#1,SH_BCOOL(a2)
.nc:	cmpi.w	#EM_CPUNCH,$20(a6)		; his bark (sh_move): its first update
	bne.b	.nb
	cmpi.w	#3,SH_DHIT(a2)
	beq.b	.nb
	move.w	#3,SH_DHIT(a2)
	move.w	#SH_BARK_COOL,SH_BCOOL(a2)
	bsr.w	sh_bark
.nb:	move.w	SH_PHASE(a2),d0			; (none: onto Brutus's charge?)
	beq.b	.rd
	subq.w	#SH_RIDE,d0			; (subq, addq: 4 bytes less than two cmp's; 2026-11-28)
	beq.b	.rd
	bhi.b	.jo				; (off his back: SH_JOFF)
	addq.w	#SH_RIDE-SH_UNDER,d0		; (under the legs, its turn: SH_UNDER on)
	bpl.b	.u
	bsr.w	sh_latch
	bra.b	.r
.u:	bsr.w	sh_under
	bra.b	.r
.rd:	bsr.w	sh_ride
	bpl.b	.r				; (mi: off his back by a jump, its first update)
; Off Brutus's back by a jump (user 2026-11-26: "as if Brutus were merely ground that Shepski stands on"): the
; engine's own update for me (engine_fighter's, past its fs_update call: as on the floor, his jumps, their
; pictures, a jump attack), his back's height (SH_T px) added to my y meanwhile; from his arc's top on, and
; falling, SH_JDY px less an update (his arcs: none left as they end on the floor, sh_ride's SH_RIDE_H; hit:
; held, hovering as the engine's own); none left, on till I touch down, then over: the engine's update. Off by
; himself (sh_rd .off: the bark's, 3 s's, the computer's backflip) here too, SH_T 0 from its start.
.jo:	bsr.w	sh_sk36				; (Brutus's no-blow count held till I land: sh_rd .sk)
	tst.w	SH_T(a2)			; none left: on till I touch down (ORIGINAL's arcs outlast it:
	bne.b	.ja				; headless 2026-11-27, the count ran out in the air)
	cmpi.w	#EN_FLOOR,$2(a6)
	bne.b	.j1
	clr.w	SH_PHASE(a2)			; (eq)
	bra.b	.r
.ja:	tst.w	$3c(a6)
	bne.b	.jd
	tst.w	$3e(a6)
	bne.b	.j1
	cmpi.w	#1,$1a(a6)			; (its top, or coming down)
	bhi.b	.j1
.jd:	subq.w	#SH_JDY,SH_T(a2)
.j1:	move.w	SH_T(a2),d0
	add.w	d0,$2(a6)			; (the engine's y)
	move.w	d0,-(a7)
	movea.l	26(a7),a0			; (engine_fighter's beq past the call: on, eq)
	cmp.w	d0,d0
	jsr	(a0)
	move.w	(a7)+,d0
	sub.w	d0,$2(a6)			; (drawn on his back's height)
	moveq	#1,d0				; (ne: done)
.r:	movem.l	(a7)+,d0-d2/a0-a2		; (movem keeps the flags)
	bne.b	.ne
	jmp	(fs_daze).l			; (then anyone's daze, spec.i: his order as ever)
.ne:	rts

; a6 Shepski, a2 his state (user 2026-11-12): his dash-bite over without landing (SH_T -1 from its start,
; sh_move; the move gone): his back jump at once in place of its recovery (hit and run; landed, his
; follow-through as before); in the air going back (his back jump, or the stick's) without a jump attack:
; the hop's pictures, springing (24) while rising, the backflip (25) coming down. ($45E: a6 on the right.)
sh_hop:
	cmpi.w	#EM_SPINSWEEP,$20(a6)		; (still dashing: his sweeps are spin sweeps, sh_move)
	beq.b	.air
	cmpi.w	#-1,SH_T(a2)
	bne.b	.air
	clr.w	SH_T(a2)
	tst.w	SH_DHIT(a2)
	bne.b	.air
	tst.w	$3e(a6)				; (hit meanwhile: no)
	bne.b	.air
	clr.w	$1e(a6)
	moveq	#2,d0				; back: left when he is left of the other
	tst.w	$8(a6)				; ($8: $45E, engine_fighter turned me so)
	beq.b	.b
	moveq	#1,d0
.b:	jsr	(en_rise).l			; (a jump's start, as engine.i's .jside: no roll, below)
	move.w	d0,$1c(a6)
	move.w	#-1,$4e(a6)
	moveq	#2,d0				; (its snarl: user 2026-11-12)
	bsr.w	sh_sound
.air:	tst.w	$2a(a6)
	bne.b	.r
	moveq	#2,d0
	tst.w	$8(a6)
	beq.b	.b2
	moveq	#1,d0
.b2:	cmp.w	$1c(a6),d0
	bne.b	.r
	tst.w	$1a(a6)
	bne.b	.up
	cmpi.w	#EN_FLOOR,$2(a6)
	beq.b	.r
	clr.w	$26(a6)				; (no roll: engine.i's alternating 0, 1)
	move.w	#$19,$4(a6)
	rts
.up:	clr.w	$26(a6)
	move.w	#$18,$4(a6)
.r:	rts

; Under the legs (user 2026-11-12: out of a corner; down + fire, his crouching punch no move of his, moves.txt
; [no move]): at twice the walk, the way he set off (the sides swap as he passes: jumps.i side_mid), his facing
; kept, the belly-low strides in turn (26, 27, every 2 updates; no body box: neither pushed, no blow on him), until
; past: his x SH_PAST px beyond the other's (clear of most blows as he turns: below), or a wall; then the turn (28, facing the other: user 2026-11-12) 2 updates (SH_UTURN - 1),
; a short recovery. The side held through the run (jumps.i side_mid: else, facing on, he was moved to where he
; would face back), then both turned about their middles. At most SH_UMAX updates; hit, it ends (the engine's reel). Its state in the latch's fields (SH_PHASE
; SH_UNDER, then the turn; SH_T its updates; SH_BITES the side he set off from, $45E's).
SH_USTEPS	equ	3			; walk steps an update (user 2026-11-12: 2 gave the other time to
						; chase him the way he ran)
SH_UMAX		equ	20
SH_PAST		equ	112			; (user 2026-11-12: 3 steps an update and 112 px: blows on him in the
						; turn and its recovery 2.3 -> 1.6 per 100 runs, once free 2.7 -> 0.6;
						; past 24 px, his turn and its recovery in
						; the other's reach, a blow in most runs from Igor, Brutus, Maria,
						; Merkeva, Miguel; past 80: about 1 in 7 at most, Brutus's charge;
						; model/under_probe.py; at most 20 updates, 288 px: Brutus, the widest, 237)
SH_UTURN	equ	3
; engine.i en_special, d4 = the move about to start (a6 Shepski): down + fire, the run (the engine then finds
; no such move: a crouch this update).
sh_special:
	cmp.w	#EM_CPUNCH,d4
	bne.b	.r
	tst.w	(opt_gameplay).l
	beq.b	.r
	movem.l	d0/a1,-(a7)
	bsr.b	sh_st
	move.l	#SH_UNDER<<16,SH_PHASE(a1)	; (SH_T 0)
	clr.w	SH_DHIT(a1)
	move.w	$8(a6),SH_BITES(a1)		; ($45E: engine_fighter turned me so)
	moveq	#1,d0				; (its growl: user 2026-11-12)
	bsr.b	sh_sound
	moveq	#0,d4				; (no move: the run; a crouch this update, as when the
	move.w	#$c,$4(a6)			; engine found none: hkm.s en_sub would put his punch
	movem.l	(a7)+,d0/a1			; in its place, user 2026-11-13)
.r:	rts

; a1 -> a6's state (sh_state)
sh_st:	lea	(sh_state).l,a1
	cmpa.w	#D_002226,a6
	beq.b	.r
	lea	SH_LEN(a1),a1
.r:	rts

; d0 = his own sound (content/sounds.py OWN's: 1 the growl, 2 the snarl): played (sfx.i sx_play: once, here, not
; by his pictures, sfxload.i sx_frames: the run's strides alternate, the hop's show on any back jump too)
sh_sound:
	add.w	#SX_OWN,d0
	cmpa.w	#D_002226,a6
	beq.b	.s
	addq.w	#SX_OWN_N,d0
.s:	jmp	(sx_play).l

; a6 Shepski (a5 the other, a2 his state), each update of the run: ne, his update done; eq when it ends
sh_under:
	move.w	$3e(a6),d0			; hit or falling: it ends, the engine's update
	or.w	$3c(a6),d0
	bne.w	.off
	addq.w	#1,SH_T(a2)
	cmpi.w	#SH_UNDER,SH_PHASE(a2)
	bne.b	.turn
	move.w	SH_BITES(a2),$8(a6)		; (facing the way he set off)
	bsr.w	sh_top				; (drawn after the other: his near leg over him, sh_post)
	moveq	#$1a,d0
	btst	#1,SH_T+1(a2)
	beq.b	.f
	moveq	#$1b,d0
.f:	move.w	d0,$4(a6)
	move.w	$4c(a6),-(a7)			; (where he was: a wall stops him, it ends)
	movem.l	d0-d7/a0-a5,-(a7)
	moveq	#SH_USTEPS-1,d7
.st:	tst.w	SH_BITES(a2)			; (from the left: rightwards)
	bne.b	.l
	jsr	(en_right).l
	bra.b	.n
.l:	jsr	(en_left).l
.n:	dbf	d7,.st
	movem.l	(a7)+,d0-d7/a0-a5
	move.w	(a7)+,d0
	cmp.w	$4c(a6),d0
	beq.b	.go
	move.w	$4c(a6),d0			; past (1/16 px, the way he runs)
	sub.w	$4c(a5),d0
	tst.w	SH_BITES(a2)
	beq.b	.p
	neg.w	d0
.p:	cmpi.w	#SH_PAST*16,d0
	bge.b	.go
	cmpi.w	#SH_UMAX,SH_T(a2)
	bcs.b	.ne
.go:	move.l	#(SH_UNDER+1)<<16,SH_PHASE(a2)	; (SH_T 0)
.ne:	moveq	#1,d0				; (ne)
	rts
.turn:	move.w	#$1c,$4(a6)
	cmpi.w	#SH_UTURN,SH_T(a2)
	bcs.b	.ne
	move.w	#2,$1e(a6)			; (a short recovery)
.off:	clr.l	SH_PHASE(a2)			; (and SH_T)
	clr.w	SH_DHIT(a2)
	moveq	#0,d0				; (eq)
	rts

; pack.i draw_frame_new, after his picture (a6 Shepski): under the legs (sh_under: drawn after the other), the
; other's near leg over him (user 2026-11-12): sh_code.i shr_pass (with content/legs.txt's table)
sh_post:
	movem.l	d0-d7/a0-a6,-(a7)
	lea	(sh_state).l,a2
	lea	(KWON_DIR).l,a3			; a3: his directory; for sh_code.i shr_pass: a4 the other's, a5
	lea	(ENEMY_DIR).l,a4		; the other, a1 his fs_kissed, d0 his character
	lea	(D_002276).w,a5
	lea	(fs_kissed+1).l,a1
	move.w	(slot_char+2).l,d0
	cmpa.w	#D_002226,a6
	beq.b	.s
	lea	SH_LEN(a2),a2
	exg	a3,a4
	lea	(D_002226).w,a5
	subq.l	#1,a1
	move.w	(slot_char).l,d0
.s:	cmpi.w	#SH_UNDER,SH_PHASE(a2)
	bne.b	.r
	movea.l	a1,a2
	jsr	(shr_pass).l			; (sh_code.i)
.r:	movem.l	(a7)+,d0-d7/a0-a6
	rts

; pack.i draw_frame_new through spec.i fs_draw (the other's fs_kissed set: sh_code.i), a6 the other, a1 the block
; he shows (d1 W, d2 H): its mask cut to his near leg (sh_code.i shr_cut)
sh_draw:
	jmp	(shr_cut).l			; (sh_code.i)

; a6's input, a2 its state: a way (forward or back, not down), then let go, then the same way again within
; SH_TIME each arms it (SH_STAGE's low byte 3, its high byte the way: 1 forward, 2 back; sh_move): forward the
; leap (forward + fire; user: a double tap, easier than forward, down, forward), back the bark (back + fire,
; user 2026-11-12); the window tm_rise + tm_2 updates (0.6 s): the first tap let go within it, the second
; taken while fire is held (user 2026-11-13: a walk, held, armed it).
sh_motion:
	move.w	$6(a6),d0
	jsr	(en_rel).l			; d1: 1 forward, 2 back
	moveq	#0,d2				; d2: 1 the tapped way (another restarts it), 2 down, 0 neither
	btst	#2,$7(a6)
	bne.b	.dn
	tst.w	d1
	beq.b	.go
	cmp.b	SH_STAGE(a2),d1
	beq.b	.w
	move.b	d1,SH_STAGE(a2)			; (another way, or the first tap: the motion from its
	clr.b	SH_STAGE+1(a2)			; start, that way)
.w:	moveq	#1,d2
	bra.b	.go
.dn:	moveq	#2,d2
.go:	move.w	(tm_rise).l,d1
	add.w	(tm_2).l,d1
	moveq	#0,d0
	move.b	SH_STAGE+1(a2),d0
	beq.b	.s0
	cmp.w	#2,d0
	bcs.b	.s1
	beq.b	.s2
	cmp.w	#3,d0
	bne.b	.s4
	btst	#4,$7(a6)			; armed: kept while the way and fire are held (fire is
	bne.b	.h3				; taken on its release: a strong one's hold; the
	bsr.b	sh_cpu				; computer's: the way alone), else until
	beq.b	.age
.h3:
	cmp.w	#1,d2				; it runs out (user 2026-11-13: kept while the way alone
	beq.b	.keep				; was held, a walk on kept it armed: forward + fire
	bra.b	.age				; seconds later a leap, not the lunge)
.s4:	tst.w	d2				; (the first tap held too long: forgotten when let go)
	bne.b	.r
	clr.w	SH_STAGE(a2)
	rts
.s0:	cmp.w	#1,d2
	bne.b	.r
	bra.b	.next
.s1:	tst.w	d2				; (let go)
	beq.b	.next
	cmp.w	#1,d2				; held: a tap, not a walk (user 2026-11-13): longer than
	bne.b	.age				; the window, it waits for the stick let go (stage 4;
	bsr.b	sh_cpu				; the computer's: kept, as ever)
	bne.b	.keep
	subq.w	#1,SH_TIME(a2)
	bhi.b	.r
	move.b	#4,SH_STAGE+1(a2)
	rts
.s2:	cmp.w	#1,d2				; (let go: the window runs on; user 2026-11-12: kept,
	beq.b	.next				; one tap armed the leap for good, his lunge on forward
.age:						; + fire after any walk a leap)
	subq.w	#1,SH_TIME(a2)
	bhi.b	.r
	clr.w	SH_STAGE(a2)
	rts
.next:	addq.b	#1,SH_STAGE+1(a2)
.keep:	move.w	d1,SH_TIME(a2)
.r:	rts

; ne if a6 is the computer's: a demo fight's either side, slot 2 but in versus (user 2026-11-13: its motions read
; as ever, its taps its plan's, timed; the stricter reading for the players: a walk is not a tap)
sh_cpu:
	tst.b	(demo_on).l
	bne.b	.r
	cmpa.w	#D_002226,a6
	beq.b	.r
	cmpi.w	#GM_VERSUS,(game_mode).l
.r:	rts

; a6 latched (a2 its state, a5 the victim): ne, his update done; eq when it ends with nothing done.
sh_latch:
	cmpi.w	#2,SH_PHASE(a2)
	bne.b	.lt
	move.w	#$b,$4(a6)			; thrown off: flat, flung back to his side
	cmpi.w	#EN_FLOOR,$2(a6)		; (off Brutus's back: coming down, SH_DROP px an update,
	beq.b	.fl				; on the floor in 4: sh_ride's SH_RIDE_H)
	addi.w	#SH_DROP,$2(a6)
	tst.w	$3c(a6)				; his last point gone (the unsaddling blow's): the engine's
	bne.b	.eq				; fall at once, coming down; on the floor, over (critique
.fl:	tst.w	$3c(a6)				; 2026-11-26: not flat, up, then the slow fall)
	bne.b	.go
	movem.l	d0-d7/a0-a5,-(a7)
	jsr	(en_back).l
	jsr	(en_back).l
	movem.l	(a7)+,d0-d7/a0-a5
	addq.w	#1,SH_T(a2)
	move.w	(tm_2).l,d0
	add.w	d0,d0
	cmp.w	SH_T(a2),d0
	bhi.b	.n1
	move.w	(tm_2).l,$1e(a6)		; landed: a moment's recovery (the victim's first), the latch
	bsr.b	.go				; over
.n1:	moveq	#1,d0
	rts
.lt:	move.w	$3c(a5),d0			; the victim falling or lying, or he is hit: let go
	or.w	$40(a5),d0
	or.w	$3e(a6),d0
	beq.b	.on
.go:	clr.w	SH_PHASE(a2)
	clr.l	$20(a6)
	clr.w	$24(a6)
.eq:	moveq	#0,d0
	rts
.on:	move.w	#$14,$4(a6)
	lea	(push_left).l,a0		; the victim not pushed, he not recoiling
	cmpa.w	#D_002226,a5
	beq.b	.v
	addq.l	#2,a0
.v:	clr.w	(a0)
	lea	(push_recoil).l,a0
	cmpa.w	#D_002226,a6
	beq.b	.a
	addq.l	#2,a0
.a:	clr.w	(a0)
	cmpi.w	#2,$3e(a5)			; the victim reeling while he hangs on
	bcc.b	.st
	move.w	#2,$3e(a5)
.st:	tst.w	SH_T(a2)			; his first update: the jaws onto the victim
	bne.b	.t
	tst.w	SH_BITES(a2)
	bne.b	.t
	bsr.w	sh_close
.t:	addq.w	#1,SH_T(a2)
	move.w	(tm_1).l,d0			; a bite every tm_1 + tm_2 updates (0.3 s)
	add.w	(tm_2).l,d0
	cmp.w	SH_T(a2),d0
	bhi.b	.ne
	clr.w	SH_T(a2)
	bsr.w	sh_bite
	addq.w	#1,SH_BITES(a2)
	cmpi.w	#SH_BITES_N,SH_BITES(a2)
	bcs.b	.ne
	move.w	#2,SH_PHASE(a2)			; thrown off: the victim free as he lands
	move.w	(tm_2).l,d0
	add.w	d0,d0
	move.w	d0,$3e(a5)
.ne:	moveq	#1,d0
	rts

; Riding Brutus (user 2026-11-26), a6 Shepski, a5 the other, a2 his state, from sh_update (SH_PHASE 0 or SH_RIDE):
; ne, his update done; mi, off by a jump (sh_update .jo, this update). $45E as slot 1's meanwhile (sh_kr: spec.i
; fs_cget, fs_cset read it so; in slot 2's update it is flipped, hkm.s L_002f88), d2 my side (1: I on his right).
SH_RIDE_MIN	equ	44			; px: my feet up at least, to get on (his back 51-58 galloping; my
						; forward arc's top 51: 3 of its updates coming down, user 2026-11-26)
SH_MOUNT_DX	equ	72			; px: my middle ahead of his at most (to his horns' tip, not their
						; reach: the user's tighter window; it was 130)
SH_RIDE_DX	equ	12			; px: my middle ahead of his, riding (sh_late: once both have moved; 12 at
						; least, the sides kept; critique 2026-11-26): the
						; ride's picture's hind legs on his withers by the neck, behind the horns
						; standing (2026-11-26, build/shepski_ride_pic/ride3/measure.py)
SH_ARC_TOP	equ	5			; my forward / back arc's top (moves.txt [jump]: 6 up): off by himself
SH_RIDE_H	equ	56			; px: my feet up getting off (4 x SH_DROP and 7 x SH_JDY: the thrown-off's
						; and a jump off's fall end on the floor; the engine's 8 px steps a back
						; jump's); riding, his picture's (sh_late .rh)
SH_RIDE_FR	equ	31			; my ride's picture (no boxes: content/boxes.txt)
SH_JDY		equ	8			; px an update less of his back's height, a jump off coming down (sh_update)
SH_DROP		equ	14			; px an update, thrown off his back
						; (Brutus's no-blow count once I am off his back: sh_rd .sk, from my landing
						; since 2026-11-27; until then 10 updates SMOOTHER, 14 ORIGINAL, from leaving)
sh_kr:	cmpa.w	#D_002226,a6
	beq.b	.r
	eori.w	#1,($45e).w
.r:	rts
sh_ride:
	move.w	$8(a6),d2			; (the side: $45E as engine_fighter turned me)
	bsr.b	sh_kr
	bsr.b	sh_rd
	bsr.b	sh_kr
	tst.w	d0
	rts
; Getting on (user 2026-11-26: "a little too easy to pull off"): Brutus in his charge (EM_CHARGE: the horns
; lowered, a stride), not reeling; I in the air, my jump towards him (forward: not straight, not back, away from
; the charge), from its top or coming down, no jump attack (none this jump: $34), not reeling, my feet
; SH_RIDE_MIN up, my middle SH_MOUNT_DX ahead of his at most: on (his back holds me; the jump's way and
; recovery over: a jump off as from the floor), the stick as it is (a fresh up gets me off), my snarl.
sh_rd:	tst.w	SH_PHASE(a2)
	bne.b	.on
	cmpi.w	#EM_CHARGE,$20(a5)
	bne.b	.no
	exg	a5,a6
	jsr	(en_char).l
	exg	a5,a6
	subq.w	#CHAR_BRUTUS_,d0		; (not a Shepski's leap, Kwon's charge: EM_CHARGE too)
	bne.b	.no
	moveq	#-1,d0				; (towards him: $1C d2 + 1, 1 right, 2 left)
	sub.w	d2,d0
	add.w	$1c(a6),d0
	or.w	$3e(a5),d0
	or.w	$3e(a6),d0
	or.w	$3c(a6),d0
	or.w	$1a(a6),d0
	or.w	$2a(a6),d0
	or.w	$34(a6),d0
	bne.b	.no
	cmpi.w	#EN_FLOOR-SH_RIDE_MIN,$2(a6)
	bhi.b	.no
	bsr.w	sh_mids
	sub.w	d0,d1
	bpl.b	.ab
	neg.w	d1
.ab:	cmp.w	#SH_MOUNT_DX*16,d1
	bls.b	.mt
.no:	moveq	#0,d0				; (eq: the engine's update)
	rts
.mt:	move.l	#SH_RIDE<<16,SH_PHASE(a2)	; (SH_T 0)
	move.w	$6(a6),SH_BITES(a2)
	clr.l	$1c(a6)				; ($1C, $1E)
	clr.w	$26(a6)
	move.w	#SH_RIDE_FR,$4(a6)
	moveq	#2,d0
	bsr.w	sh_sound
; Riding: his buck (frame 10, forward + fire) or his horn hook (24, back + fire) throws me off (his charge's never:
; its strides 4, 20, 21; its follow-through's 24 only once its horns landed, within the cooldown), not within his
; blow's cooldown: its damage as his boxes land it (engine.i bx_land, he the attacker), then the latch's thrown-off
; (sh_latch: flat, flung away, coming down; my last point gone, the engine's fall instead, coming down), I drawn
; over him until down. My feet SH_RIDE_H up meanwhile (getting off: as before; staying on, sh_late's).
.on:	move.w	#EN_FLOOR-SH_RIDE_H,$2(a6)
	move.w	$4(a5),d0
	move.l	#1<<$b|1<<$c|1<<$d,d1		; (his crouch: off, no blow, no damage; user 2026-11-26)
	btst	d0,d1
	bne.b	.cr
	move.l	#1<<$a|1<<$18,d1
	btst	d0,d1
	beq.b	.pin
	lea	(bx_kwon).l,a0			; (his blow's cooldown: engine.i box_hits)
	cmpa.w	#D_002226,a5
	beq.b	.k
	addq.l	#bx_enemy-bx_kwon,a0
.k:	tst.w	(a0)
	bne.b	.pin
	movem.l	d0-d7/a0-a6,-(a7)
	movea.l	a0,a4
	exg	a5,a6
	jsr	(bx_land).l
	movem.l	(a7)+,d0-d7/a0-a6
.cr:	move.l	#2<<16,SH_PHASE(a2)		; (SH_T 0)
	clr.w	$3e(a6)
	bsr.w	sh_top				; (drawn over him, thrown off his back: bx_land drew him on top)
	bra.b	.ne
;  Pinned: drawn after him; my place on his back once both of us have moved (sh_late).
.pin:	bsr.w	sh_top
; Off: 3 s at most (a knockdown's lying, either timing); the computer's as his move on the floor is over (his
; charge's recovery), barking first if it can; a player's back + fire after back, back (sh_motion's $203, as on
; the floor; user 2026-11-26) his bark (cooling down: nothing), a fresh up his jump, the stick's way, from his
; back (sh_update .jo: the engine's, a jump attack as in any).
	addq.w	#1,SH_T(a2)
	move.w	(tm_down).l,d0
	cmp.w	SH_T(a2),d0
	bls.b	.off
	bsr.w	sh_cpu
	bne.b	.cp
	move.w	$6(a6),d0
	btst	#4,d0				; (fire alone: user 2026-11-26, the motion's back, back + fire undone)
	beq.b	.nf
	tst.w	SH_BCOOL(a2)
	beq.b	.bark
.nf:	move.w	SH_BITES(a2),d1			; (the stick at the last update)
	move.w	d0,SH_BITES(a2)
	not.w	d1
	and.w	d1,d0
	btst	#3,d0
	bne.b	.jt
.ne:	moveq	#1,d0				; (ne)
	rts
.cp:	tst.w	$20(a5)
	bne.b	.ne
	tst.w	SH_BCOOL(a2)
	bne.b	.off
; My bark from his back (user 2026-11-26): he startled (the bark's daze, at once: no damage, his move over), I off.
.bark:	move.w	#SH_BARK_COOL,SH_BCOOL(a2)
	bsr.w	sh_bark				; (its sound, its shake)
	lea	(hg_daze).l,a0
	cmpa.w	#D_002226,a5
	beq.b	.dz
	addq.l	#2,a0
.dz:	move.w	#SH_BARK_DAZE,(a0)
	clr.w	$24(a5)
; Off by himself (3 s, the computer's, the bark's): my back jump from the arc's top, coming down, no attack ($34),
; the backflip at once (sh_hop's), as before round 2 (user 2026-11-26: the forward leap after the bark "doesn't
; leave him much time to react and in fact leaves Shepski vulnerable").
.off:	move.l	#SH_JOFF<<16,SH_PHASE(a2)	; (SH_T 0: sh_update .jo till I land, his count from
	move.w	#SH_ARC_TOP,$4e(a6)		; there; critique 2026-11-28: from leaving, SMOOTHER's 3
						; ran out mid-flip, his blow met me in the air)
	move.w	#1,$34(a6)
	move.w	#$19,$4(a6)
	moveq	#2,d0				; (back: 1 right, 2 left)
	sub.w	d2,d0
	move.w	d0,$1c(a6)
	moveq	#0,d0				; (eq: the engine's update: in the air)
	bra.b	.sk
; A fresh up: off by a jump, the stick's way. SH_JOFF, his back's height (+ SH_JDY: its first update takes it).
.jt:	move.l	#(SH_JOFF<<16)+SH_RIDE_H+SH_JDY,SH_PHASE(a2)
	moveq	#-1,d0				; (mi; on into .sk)
; Off his back, any way (user 2026-11-26, "the bull needs a moment to turn": the computer's horns met a forward jump
; off nearly always, in the air or as I landed): he shaken, his move cut (its recovery too: en_start set it), no blow
; of his for tm_frames updates (his fire masked: engine.i .idle counts it down; he walks, blocks, crouches). A jump
; off, and the backflip (.off), set it again each update till I land (sh_update .jo: sh_sk36), so its count runs
; from my landing (user 2026-11-27: "Shepski keeps being vulnerable to Brutus' horn hook as soon as he leaps from
; Brutus' back and lands"; "go ahead with counting from the landing, tuning the duration"). Tuned in the model (build/joff_land_2026-11-27, joff_trial.py, SMOOTHER's updates from the landing,
; forward / back / straight, Brutus's blow first): 3 updates, his lunge on landing 1/12/0%, running away 7/43/16%
; (the count from leaving, 10: 51/22/28%, 36/36/96%); 2: running 9/36/39%; 4: no better. ORIGINAL 5 (0.5 s): as
; the old count's 4 more there. (sh_ride tests d0; d1 free.)
.sk:	clr.l	$20(a5)
	clr.w	$1e(a5)
sh_sk36:
	move.w	(tm_frames).l,$36(a5)		; (3 SMOOTHER, 5 ORIGINAL)
	rts
; engine.i box_hits, once both fighters' updates are done (a6 Shepski riding: sh_state SH_RIDE; a5 the other;
; $45E as slot 1's; d0-d2 free): my place on his back as he is now, his move and his picture this update (in my
; own update, slot 1's first, they were a step behind: a gap under my paws for an update at each change of his
; picture, his rush in front of me; 2026-11-26). Pinned: my middle SH_RIDE_DX ahead of his on my side, from my
; landing on (the lead was halved to it, a scramble: its first update over another part of his back, a paw
; floating). (Facing him, as the engine turns me each update: a picture turned the way he runs is drawn elsewhere,
; its width - 16 px over; so the ride's own is drawn facing left.) My feet by his picture (.rh: each paw on his
; back, none floating).
sh_late:
	exg	a5,a6
	jsr	(fs_cget).l			; (d1: his middle)
	exg	a5,a6
	move.w	#SH_RIDE_DX*16,d0
	tst.w	$8(a6)				; (my side: 1, I on his right)
	bne.b	.c
	neg.w	d0
.c:	add.w	d0,d1
	jsr	(fs_cset).l
	move.w	$4(a5),d0
	move.b	.rh(pc,d0.w),d0			; (his frame < 256: the word's high byte 0)
	move.w	d0,$2(a6)
	rts
; My y riding by Brutus's frame (0-27: EN_FLOOR less my feet's height): the ride's picture, drawn mirrored SH_RIDE_DX
; ahead of his middle, each paw (its lowest pixel) on his picture's top there, the others sunk into him at most
; as his back's line has it (build/shepski_ride_pic/ride3/measure.py; model/content.py SH_RIDE_Y). His 19, 22, 23:
; none (the stance's); 26 (the toss's fling): its scoop never lands on me (no body box: brutus.i br_close), 25's.
.rh:	dc.b	128,128,128,128,131,128,124,119,148,125,127,146,146,146,123,128
	dc.b	128,125,130,128,137,136,128,128,136,135,135,132

; d1 = my middle, d0 = his (1/16 px: spec.i fs_cget)
sh_mids:
	exg	a5,a6
	jsr	(fs_cget).l
	exg	a5,a6
	move.w	d1,d0
	jmp	(fs_cget).l

; a6 on its latch frame: steps towards a5 until the jaws (its attack box) are on its body (a few at most).
sh_close:
	movem.l	d0-d7/a0-a5,-(a7)
	moveq	#10-1,d7
.l:	movea.l	a6,a2
	jsr	(bx_rec).l
	lea	8(a0),a1
	jsr	(bx_place).l
	beq.b	.r
	lea	(bx_a).l,a3
	movem.w	d0-d3,(a3)
	movea.l	a5,a2
	jsr	(bx_on_body).l
	bne.b	.in
	bsr.b	sh_step
	dbf	d7,.l
	bra.b	.r
.in:	moveq	#SH_DEEP-1,d7			; on his body: on past his guard's arms to the throat
.d:	bsr.b	sh_step				; (user: he bit the forearm)
	dbf	d7,.d
.r:	movem.l	(a7)+,d0-d7/a0-a5
	rts
; a6 a step towards the other (forward: $8, engine_fighter's facing): sh_close, sh_follow
sh_step:
	tst.w	$8(a6)
	bne.b	.lt
	jmp	(en_right).l
.lt:	jmp	(en_left).l
SH_DEEP		equ	2			; steps past the jaws' first touch

; a6's dash-bite landed (sh_update, his recovery's first update): shown in his guard, he steps in
; until it touches a5 (the bite's jaws reach 22-36 px past his guard's front: without it, nothing of
; a5's could answer).
sh_follow:
	movem.l	d0-d7/a0-a5,-(a7)
	move.w	#$f,$4(a6)
	moveq	#10-1,d7
.l:	jsr	(bx_touching).l
	bne.b	.r
	bsr.b	sh_step
	dbf	d7,.l
.r:	movem.l	(a7)+,d0-d7/a0-a5
	rts

; A latched bite (a6 on a5): the spark as a hit's (bx_land) showing the red pop (fx_pop.i pop_bite;
; a balloon's word over each bite was too much: the leap's hit keeps its own), the hit's sound, a
; quarter of the leap's
; damage (the chip's: damage.i dmg_apply; Tiertex's: the least), no push, he in front.
sh_bite:
	movem.l	d0-d7/a0-a6,-(a7)
	clr.w	$4a(a6)
	moveq	#0,d0
	cmpa.w	#D_002226,a6
	beq.b	.k
	moveq	#2,d0
.k:	move.w	d0,($464).w
	movem.l	a4-a6,-(a7)
	jsr	(L_003706).l			; (a0: the spark: the red pop, not a balloon)
	move.w	#10,$4(a0)
	movem.l	(a7),a4-a6
	movea.l	a6,a2				; at his jaws (user: the pop was off): his snout's tip,
	jsr	(sh_lift).l			; lifted to the throat (guard.i), the pop's 15 rows
	neg.w	d0				; about it
	add.w	#EN_FLOOR-SH_JAWS+8,d0
	move.w	d0,$2(a0)
	move.w	(a6),d0
	addq.w	#7,d0
	tst.w	$8(a6)				; (facing left: mirrored, from its other edge)
	beq.b	.px
	sub.w	#15,d0
.px:	move.w	d0,(a0)
	move.b	#2,(bk_chip).l
	moveq	#1,d0
	jsr	(damage).l
	sf	(bk_chip).l
	movem.l	(a7)+,a4-a6
	lea	(push_left).l,a0
	cmpa.w	#D_002226,a5
	beq.b	.v
	addq.l	#2,a0
.v:	clr.w	(a0)
	move.w	#$10,$4(a5)
	bsr.b	sh_top
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; a6 drawn after the other (hkm.s L_00242e: $448 0, slot 2 first): a bite, the run under the legs, the ride
sh_top:
	clr.w	($448).w
	cmpa.w	#D_002226,a6
	beq.b	.r
	move.w	#1,($448).w
.r:	rts

; His move records: sh_code.i's (the game's code since 2026-11-15), by number (each the turbo's,
; then the original's)
SH_MV_REAR	equ	0
SH_MV_DASH	equ	1			; (missed or blocked: its long recovery)
SH_MV_DASHH	equ	2			; (landed: its short one)
SH_MV_LEAP	equ	3
SH_MV_SNAP	equ	4
SH_MV_BARK	equ	5
SH_MV_LUNGE	equ	6

; d1 = his record's number (SH_MV_*): a0 -> it (the turbo's, else the original's)
sh_mv:
	jmp	(shr_mv).l			; (sh_code.i: his records, in the game's code since 2026-11-15)

; ---- the new AI (ai.i, the remaster): his dash, rearing and leap ---------------------------------------
; ai.i ai_lands (spec.i fs_lands, a6 Shepski): sh_code.i shr_ai
sh_ai_lands:
	jmp	(shr_ai).l

; ai.i ai_plan_make (ai_fz.i ai_fz_plan, spec.i fs_aiplan), d6 = the option, d5 its strength, d2 / d3 = forward /
; back: his bark's plan (A_BARK, offered by fight_res.i ai_bark): back, let go, then fire with back held and
; let go (sh_motion, as the leap's the other way); ne: made.
sh_aiplan:
	cmp.w	#A_BARK,d6
	bne.b	.eq
	move.w	d3,d0
	moveq	#0,d1
	jsr	(ai_step).l
	moveq	#0,d0
	jsr	(ai_step).l
	move.w	d3,d0
	move.w	d3,d1
	jsr	(ai_press).l
	moveq	#1,d0				; (ne)
	rts
.eq:	cmp.w	d0,d0
	rts


; a6 barking, its first update (a5 the other): the bark (his own sound 0); its shake and the other startled:
; sh_code.i shr_bk
SH_BARK_COOL	equ	48			; (~3 s turbo)
sh_bark:
	move.l	d0,-(a7)
	moveq	#0,d0
	bsr.w	sh_sound
	move.l	(a7)+,d0
	jmp	(shr_bk).l			; (sh_code.i)

