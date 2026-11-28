; brutus.i - Brutus's own code (the remaster; spec.i: the common layout, assembled by build.py for SPEC_A and
; SPEC_B): his charge (6c, user: as Honda's and Blanka's; a bull backs off before it charges; ENHANCED
; gameplay). Each update with back held adds its frames, up to 255; back let go for more than CHARGE_KEEP
; frames, the charge is lost; that wait stops while the player's fire is down or waiting (fire counts on its
; release, a strong one after 16 frames: the charge waits for the attack). Charged (CHARGE_FRAMES), fire +
; forward is the charge (EM_CHARGE: engine.i, its record; the trade and the strong blow's stop by the move,
; guard.i, blocks.i: Shepski's leap takes its id too). The counts resident (spec.i: charge_frames, the AI's
; and the trace's reading).
; His makeover (user 2026-11-10; GAMEPLAY ENHANCED; his pictures content/frames.txt [BRUTUS]): the
; charge his own record, the horns lowered first (frame 4: its wind-up, a tell) then his gallop's two strides
; (20, 21) rushing; back + fire the horn hook (24, in the spin kick's place: the spin kick's timing, no turn);
; down + fire the stomp (27, in the crouching punch's place: its timing, a spin kick's points); forward +
; fire in close, where its
; scoop lands (br_close), the horn toss (25 scooping, 26 flinging: the high kick's move and damage), its scoop
; landing knocks the other down (br_push: spec.i fs_down_go, as Sagan's slide); celebrating, his win's two
; pictures in turn (9, 17: the snort). The charge landed (hit or blocked), its rest his hook's picture (24) a
; moment, its follow-through (user: not galloping on the spot).

	include	"brutus_h.i"

	dc.w	CHAR_BRUTUS_			; his slot (spec.i FSX_*)
	bra.w	br_update
	bra.w	br_move
	bra.w	br_push
	dc.w	$b040,$4e75			; (hit)
	dc.w	$b040,$4e75			; (draw)
	dc.w	$b040,$4e75			; (recoil)
	bra.w	br_post
	bra.w	br_ai_lands
	bra.w	br_special
	dc.w	$b040,$4e75			; (fly)
	dc.w	$b040,$4e75			; (ai plan)

; engine.i engine_fighter, every update of a6 (a5 the other): anyone's daze first (spec.i fs_daze: ne, the
; update done), then the charge's count: eq (the engine goes on).
br_update:
	jsr	(fs_daze).l
	beq.b	.free
	rts
.free:	cmpi.w	#EN_FLOOR,$2(a6)		; celebrating (as engine.i engine_fighter): his win's
	bne.b	.nw				; two pictures in turn, every 8 updates (the snort)
	tst.w	$42(a6)
	beq.b	.nw
	subq.w	#1,$42(a6)
	move.w	#9,$4(a6)
	btst	#3,$43(a6)
	beq.b	.w
	move.w	#17,$4(a6)
.w:	andi.b	#$fb,ccr			; (ne: the update done)
	rts
.nw:	movem.l	d0-d1/a0-a1/a3,-(a7)
	bsr.w	br_state			; no move on the floor: the next one's record afresh
	tst.w	$20(a6)
	bne.b	.mv
	clr.l	BR_REC(a3)
	sf	BR_QK(a3)
.mv:	tst.b	BR_QK(a3)			; the quake: its slam's first update
	beq.b	.nq
	cmpi.w	#$1b,$4(a6)
	bne.b	.nq
	sf	BR_QK(a3)
	bsr.w	br_quake
.nq:	tst.w	BR_QC(a3)			; the quake's cooldown
	beq.b	.nc
	move.w	(tm_frames).l,d0
	sub.w	d0,BR_QC(a3)
	bcc.b	.nc
	clr.w	BR_QC(a3)
.nc:	bsr.w	br_hold
	tst.b	BR_SH(a3)			; a stomp's hold: back held not his charge's (user
	bne.w	.r				; 2026-11-13)
	cmpi.w	#EM_CHARGE,$20(a6)		; his charge's horns landed (hit or blocked): the rest of
	bne.b	.nh				; it his hook's follow-through (user 2026-11-10: not
	lea	(bx_landed).l,a1		; galloping on the spot): its record from its start
	cmpa.l	#D_002226,a6
	beq.b	.bl
	addq.l	#1,a1
.bl:	tst.b	(a1)
	beq.b	.nh
	lea	mv_chit_o(pc),a0
	tst.b	(turbo).l
	beq.b	.ct
	lea	BR_T(a0),a0
.ct:	cmpa.l	BR_REC(a3),a0
	beq.b	.nh
	move.l	a0,BR_REC(a3)
	clr.w	$22(a6)
	clr.w	$24(a6)
.nh:	lea	(charge_frames).l,a0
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
.r:	moveq	#0,d0				; (eq)
	movem.l	(a7)+,d0-d1/a0-a1/a3		; (movem keeps the flags)
	rts

; engine.i en_special, d4 = the move about to start (a6 Brutus): fire + forward, charged (ENHANCED gameplay):
; the charge (the charge used).
br_special:
	tst.w	(opt_gameplay).l
	beq.b	.r
	move.l	a3,-(a7)			; a stomp's hold (br_hold): its press the stomp, whatever
	bsr.w	br_state			; the stick now (2 buttons: fire 2's, his rearing or his
	tst.b	BR_SH(a3)			; stomp by his table), up held: nothing (user 2026-11-13: the hold
	beq.b	.nh				; cancelled; he does not jump)
	move.w	(opt_buttons).l,d0
	cmpa.l	#D_002226,a6
	beq.b	.bt
	move.w	(opt_buttons2).l,d0
.bt:	tst.w	d0
	beq.b	.one
	cmp.w	#EM_PUNCH,d4
	beq.b	.one
	cmp.w	#EM_CPUNCH,d4
	bne.b	.nh
.one:	sf	BR_SH(a3)
	moveq	#EM_CPUNCH,d4
	cmpi.b	#FIRE_STRONG,BR_HT(a3)		; held long enough: strong (its own count)
	bcs.b	.up
	move.w	#2,$a(a6)
.up:	btst	#3,$7(a6)
	beq.b	.nh
	moveq	#0,d4
.nh:	movea.l	(a7)+,a3
	cmp.w	#EM_KICK,d4
	bne.b	.r
	move.l	a0,-(a7)
	lea	(charge_frames).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.s
	addq.l	#2,a0
.s:	cmpi.w	#CHARGE_FRAMES,(a0)
	bcs.b	.x
	clr.w	(a0)
	moveq	#EM_CHARGE,d4
.x:	movea.l	(a7)+,a0
.r:	rts

; pack.i, after his picture (a6 Brutus; bob_x, bob_y its place on the screen): galloping (his charge's
; strides, 20 and 21), the dust his hind hooves kick up behind him (user 2026-11-10): a puff each stride,
; at his feet, BR_DUST_DX px behind his picture (br_dust.i: content/br_dust.py; his region full, so his slot's);
; and a hoof's clop as each stride starts (sounds.py: his own second, on the impacts' channel, the swing's
; priority; not sfxload.i sx_frames: once a move)
BR_DUST_DX	equ	32
br_post:
	movem.l	d0-d7/a0-a6,-(a7)
	bsr.w	br_state
	move.b	BR_LAST(a3),d1			; (his picture before)
	move.w	$4(a6),d0
	move.b	d0,BR_LAST(a3)
	cmpi.w	#EM_CHARGE,$20(a6)
	bne.w	.r
	sub.w	#$14,d0
	cmp.w	#1,d0
	bhi.w	.r
	cmp.b	$5(a6),d1			; a stride's start: its hoof
	beq.b	.nc
	move.w	d0,-(a7)
	moveq	#SX_OWN+1,d0
	cmpa.l	#D_002226,a6
	beq.b	.s1
	addq.w	#SX_OWN_N,d0
.s1:	jsr	(sx_play).l
	move.w	(a7)+,d0
.nc:	lea	br_dust(pc),a1			; 20's puff, 21's
	tst.w	d0
	beq.b	.p
	lea	BR_DUST_LEN(a1),a1
.p:	move.w	$4(a6),d0			; his picture's entry: W, H, its y offset
	lsl.w	#3,d0
	lea	(KWON_DIR+SLOT_TABLE).l,a4
	cmpa.l	#D_002226,a6
	beq.b	.d
	lea	(ENEMY_DIR+SLOT_TABLE).l,a4
.d:	adda.w	d0,a4
	move.w	(bob_y).l,d1			; its top: its bottom row on his feet' line
	add.w	4(a4),d1
	add.w	6(a4),d1
	sub.w	#BR_DUST_H,d1
	move.w	(bob_x).l,d2
	tst.w	$8(a6)
	bne.b	.left
	sub.w	#BR_DUST_DX,d2
	bra.b	.b
.left:	lea	2*BR_DUST_LEN(a1),a1		; facing left: mirrored, beyond his right edge
	move.w	2(a4),d0
	lsl.w	#4,d0
	add.w	d0,d2
	add.w	#BR_DUST_DX-16*BR_DUST_W,d2
.b:	move.w	d2,(bob_x).l
	move.w	d1,(bob_y).l
	move.w	#2*BR_DUST_W,(src_stride).l
	move.l	#2*BR_DUST_W*BR_DUST_H,(src_plane).l
	move.l	#8*BR_DUST_W*BR_DUST_H,(src_mask).l
	lea	br_ent(pc),a5
	jsr	(bob_blit_packed).l
.r:	movem.l	(a7)+,d0-d7/a0-a6
	rts
br_ent:	dc.w	0,BR_DUST_W,BR_DUST_H,0		; (its entry for bob_blit_packed: W at +2, H at +4)

; a6 = Brutus: a3 = his state
br_state:
	lea	(fs_state).l,a3
	cmpa.l	#D_002226,a6
	beq.b	.r
	lea	FS_SLEN(a3),a3
.r:	rts

; engine.i en_move, a2 the move's slot, a0 its record (the engine's): his own in its place (ENHANCED), as
; above; chosen at its start (BR_REC: en_move runs more than once a start)
br_move:
	tst.w	(opt_gameplay).l
	beq.w	.r
	movem.l	d0/a1/a3,-(a7)
	lea	$20(a6),a1
	cmpa.l	a1,a2
	bne.w	.x				; (no jump attack: he does not jump)
	bsr.w	br_state
	move.l	BR_REC(a3),d0
	beq.b	.ch
	bmi.w	.x				; (the engine's)
	movea.l	d0,a0
	bra.w	.x
.ch:	move.l	#-1,BR_REC(a3)
	move.w	(a2),d0
	movea.l	a0,a1				; (the engine's record: his punch's, his kick's out of
	lea	mv_bcharge_o(pc),a0		; reach: .xe; till 2026-11-15 the stomp's was left in a0
						; for them at this first look-up: en_start read its header)
	cmp.w	#EM_CHARGE,d0
	beq.b	.k
	lea	mv_hook_o(pc),a0
	cmp.w	#EM_SPINKICK,d0
	beq.b	.k
	lea	mv_stomp_o(pc),a0
	cmp.w	#EM_CPUNCH,d0
	bne.b	.ns
	move.w	#EM_SPINKICK,(a2)		; (the stomp: a spin kick's points, user 2026-11-10:
						; powered up; model 68.6 -> 68.8%, its net -0.06 -> +0.59)
	cmpi.b	#BR_QK_HOLD,BR_HT(a3)		; a player's, held 1 s: the quake (user 2026-11-13:
	bcs.b	.k				; fire held; 17 reared, a snort, half a second: the
	bsr.w	br_cpu				; tell; then the stomp: br_quake)
	bne.b	.k
	tst.w	BR_QC(a3)			; (its cooldown: a strong stomp meanwhile)
	bne.b	.k
	move.w	#BR_QK_COOL,BR_QC(a3)
	lea	mv_quake_o(pc),a0
	st	BR_QK(a3)
	move.w	d0,-(a7)
	moveq	#SX_OWN,d0			; (his own first: the snort)
	cmpa.l	#D_002226,a6
	beq.b	.sn
	addq.w	#SX_OWN_N,d0
.sn:	jsr	(sx_play).l
	move.w	(a7)+,d0
	bra.b	.k
.ns:
	cmp.w	#EM_KICK,d0
	bne.b	.xe
	bsr.w	br_close
	beq.b	.xe
	lea	mv_toss_o(pc),a0
.k:	tst.b	(turbo).l			; (turbo: the record in ticks, BR_T after it)
	beq.b	.o
	lea	BR_T(a0),a0
.o:	move.l	a0,BR_REC(a3)
.x:	movem.l	(a7)+,d0/a1/a3
.r:	rts
.xe:	movea.l	a1,a0
	bra.b	.x

; br_update, a player's (a3 his state): fire (2 buttons: fire 2) pressed with down, a stomp's hold (BR_SH, till br_special takes
; its press; a fresh press decides again): while it is held he walks (user 2026-11-13: ctl.i pad_walk's fire
; held cleared; its latched direction no matter: the press the stomp's) and back is not his charge's
br_hold:
	bsr.w	br_cpu
	bne.b	.r
	lea	(fire_frames).l,a1		; fire 1's state (+2: held)
	cmpa.l	#D_002226,a6
	beq.b	.s
	lea	(p2_frames).l,a1
.s:	jsr	(pad_rec2).l			; (2 buttons: fire 2's, the hooves': fight_res.i pad_tab)
	move.b	2(a1),d0
	move.b	BR_FB(a3),d1
	move.b	d0,BR_FB(a3)
	tst.b	d0
	beq.b	.r
	tst.b	d1
	bne.b	.h
	btst	#2,$7(a6)			; a fresh press: with down, a stomp's hold
	sne	BR_SH(a3)
	sf	BR_HT(a3)
.h:	tst.b	BR_SH(a3)
	beq.b	.r
	moveq	#0,d1				; its frames (br_special: strong from FIRE_STRONG)
	move.b	BR_HT(a3),d1
	add.w	(tm_frames).l,d1
	cmp.w	#255,d1
	bls.b	.t
	move.w	#255,d1
.t:	move.b	d1,BR_HT(a3)
	cmpi.w	#BR_HOLD_CAP,(a1)		; the engine's count under strong: fired on its release
	bls.b	.w				; only (user 2026-11-13: it went off as down was let
	move.w	#BR_HOLD_CAP,(a1)		; go, the crouch over)
.w:	jsr	(pad_slot).l
	sf	2(a0)
.r:	rts

; br_update, the quake's slam (a6 Brutus, a5 the other; user 2026-11-13): the screen shaken, and the other, on the
; floor (no jump under way, not falling nor lying), anywhere on it, BR_QK_PTS less (a cheap blow, his body not
; on him: little, but more than the lifebar's recharge; never his last); a jump clears it, a block does not
br_quake:
	move.b	#BR_QK_SHAKE,(shk_y).l
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.b	.r
	tst.w	$1a(a5)
	bne.b	.r
	move.w	$3c(a5),d0
	or.w	$40(a5),d0
	bne.b	.r
	move.w	$46(a5),d0			; BR_QK_PTS less, never his last
	cmp.w	#1,d0
	bls.b	.r
	subq.w	#BR_QK_PTS,d0
	cmp.w	#1,d0
	bge.b	.s
	moveq	#1,d0
.s:	move.w	d0,$46(a5)
.r:	rts

; ne if a6 is the computer's: a demo fight's either side, slot 2 but in versus (its strong stomp a stomp: the
; quake the players'; the AI's options have no room for it)
br_cpu:
	tst.b	(demo_on).l
	bne.b	.r
	cmpa.l	#D_002226,a6
	beq.b	.r
	cmpi.w	#GM_VERSUS,(game_mode).l
.r:	rts

; ai.i ai_lands (spec.i fs_lands; a6 me, the AI's), d0 = attack, d1 = his stance, d2 = distance: back + fire
; my horn hook (frame 24's reach), down + fire my stomp (27's), measured as ai.i's own (ai_interval, on his
; stance or crouch): ne, decided (ai_flag set if it lands, d3 its ticks to the hit); else eq (ai.i's own: the
; charge by frame 4's horns, the strides' as far). (The model: ai.py Know, BR_FRAME.)
br_ai_lands:
	tst.w	(opt_gameplay).l
	beq.b	.eq
	movem.l	d0-d2/d4-d6,-(a7)
	moveq	#$18,d5				; (its frame)
	cmp.w	#EM_SPINKICK,d0
	beq.b	.f
	moveq	#$1b,d5
	cmp.w	#EM_CPUNCH,d0
	bne.b	.no
.f:	moveq	#$f,d4				; his stance, or his crouch (as ai.i ai_iv2)
	tst.w	d1
	beq.b	.st
	tst.b	(ai_dcrouch).l
	beq.b	.st
	moveq	#$c,d4
.st:	move.w	d2,-(a7)			; (the distance)
	moveq	#CHAR_BRUTUS_,d0
	move.w	d5,d1
	move.w	(ai_ochar).l,d2
	moveq	#0,d3
	jsr	(ai_interval).l			; d5 = lo (AI_NONE: none), d6 = hi
	move.w	(a7)+,d2
	cmp.w	#AI_NONE,d5
	beq.b	.ne
	cmp.w	d6,d2
	bgt.b	.ne
	moveq	#0,d3				; it lands (nearer: they push apart first)
	cmp.w	d5,d2
	bge.b	.h
	moveq	#2,d3
.h:	st	(ai_flag).l
.ne:	movem.l	(a7)+,d0-d2/d4-d6
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	movem.l	(a7)+,d0-d2/d4-d6
.eq:	ori.b	#4,ccr				; (eq)
	rts

; a6 = Brutus: ne if the toss's scoop would land from here: frame 25's attack box on the other's body (as
; engine.i bx_reaches tests a blow)
br_close:
	movem.l	d0-d7/a0-a6,-(a7)
	lea	(D_002226).l,a5
	cmpa.l	a5,a6
	bne.b	.o
	lea	(D_002276).l,a5
.o:	move.w	$4(a6),d7
	move.w	#$19,$4(a6)
	movea.l	a6,a2
	jsr	(bx_rec).l
	lea	8(a0),a1			; (the attack box)
	jsr	(bx_place).l
	beq.b	.n
	lea	(bx_a).l,a3
	movem.w	d0-d3,(a3)
	movea.l	a5,a2
	jsr	(bx_on_body).l
.n:	sne	d0
	move.w	d7,$4(a6)
	tst.b	d0
	movem.l	(a7)+,d0-d7/a0-a6		; (movem keeps the flags)
	rts

; damage.i push_set, a6 the attacker, a5 the other, d0 the push: the toss's scoop landing (not blocked, not
; the other's last point) knocks him down (spec.i fs_down_go: falling, lying, rising), no push
br_push:
	cmpi.w	#$19,$4(a6)
	bne.b	.r
	tst.b	(bk_now).l
	bne.b	.r
	tst.w	$3c(a5)
	bne.b	.r
	moveq	#2,d0				; falling (spec.i)
	jsr	(fs_down_go).l
	moveq	#0,d0
.r:	rts

; his records (engine.i: steps, recovery, flags; per step frame, ticks, flags), the original timing's (1, 2:
; as the engine's moves) and turbo's (2, 3): the charge's rush in five strides (user 2026-11-10: a little
; longer; 10 passes, 15 ticks; model 67.4 -> 70.9%: Franz, Kwon), its wind-up 2 passes (user 2026-11-10: the
; tell; its 5 points kept: model 74.1 -> 68.6%)
br_moves	macro				; (\4: the quake's tell, half a second: 5 passes, 8 ticks)
mv_bcharge\3:	dc.b	7,\2,1<<EN_MASK,0,	4,\2,0,0,	$14,\2,1<<EN_RUSH,0,	$15,\2,1<<EN_RUSH,0
	dc.b	$14,\2,1<<EN_RUSH,0,	$15,\2,1<<EN_RUSH,0,	$14,\2,1<<EN_RUSH,0,	EN_KEEP,\2,0,0
mv_hook\3:	dc.b	3,\2,1<<EN_CLEARJ,0,	$18,\1,0,0,	EN_KEEP,\1,0,0,	EN_KEEP,\2,0,0
mv_stomp\3:	dc.b	2,0,1<<EN_MASK,0,	$1b,\1,0,0,	EN_KEEP,\2,0,0
mv_toss\3:	dc.b	3,\2,1<<EN_CLEARJ,0,	$19,\1,0,0,	$1a,\2,0,0,	EN_KEEP,\1,0,0
mv_chit\3:	dc.b	2,\2,1<<EN_MASK,0,	$18,\1,0,0,	EN_KEEP,\1,0,0	; (the charge landed: within the
						; blow's cooldown, tm_cool, no second)
mv_quake\3:	dc.b	3,\2,1<<EN_MASK,0,	$11,\4,0,0,	$1b,\1,0,0,	EN_KEEP,\2,0,0
	endm
	br_moves	1,2,_o,5
BR_T	equ	*-mv_bcharge_o
	br_moves	2,3,_t,8
	even

	include	"br_dust.i"
