; spec.i - the remaster's fighters' own code (helga.i, shepski.i, maria.i; the others' to come): one slot a side at the
; overlay's area's end (SPEC_A: slot 1's fighter, SPEC_B: slot 2's), in a fight only: loaded after the
; fight's half (ovl.i ovl_fight: spec_in), gone with it (ovl_text: spec_out). build.py assembles each
; fighter's file for each slot against the main build's symbols, and holds the two to the same bytes: one
; packed file a fighter on the disk (2026-11-15; a file a side till then), key SPEC_TRACK + character, loaded
; into either slot. So in a fighter's file: the game's code and data by their address ("(name).l"), its own
; by the pc ("name(pc)", bra, bsr); never the other way (the build names the line).
; A slot, the common layout: the character (dc.w), then a bra.w per routine (FSX_*),
; each called for the fighter on that side (fs_*: by a6), its own copy (a mirror match: one each); a side
; without code: spec_eq (nothing; the update: anyone's daze, fs_daze); a routine its fighter has none of:
; spec_eq's two instructions in the entry itself (dc.w $b040,$4e75: cmp.w d0,d0, rts; a bra.w to spec_eq
; would differ by slot).
; Resident here too: the fighters' state (what others read: the AI, the guard, the trace), their constants,
; and what of theirs is not theirs alone (anyone's daze by her chain or Maria's kiss; the AI's reading of
; her lasso, Brutus's too; his charge's counts, charge_frames, engine.i).
						; (SPEC_A, SPEC_B: samples.i)

FSX_UPDATE	equ	2			; engine.i engine_fighter: ne, the update done (each
						; calls fs_daze where it goes: its order)
FSX_MOVE	equ	6			; engine.i en_move: a0 the move's record
FSX_PUSH	equ	10			; damage.i push_set: d0 the blow's push
FSX_HIT		equ	14			; slots.i fr_fly: its thrown object on a5 (Maria's lips)
FSX_DRAW	equ	18			; pack.i: the other's picture (a1; Maria's kiss's blush)
FSX_RECOIL	equ	22			; damage.i push_set: ne, no recoil (Shepski's dash-bite)
FSX_POST	equ	26			; pack.i: after its picture (Helga's chain)
FSX_LANDS	equ	30			; ai.i ai_lands: ne, decided (Helga's lasso)
FSX_SPECIAL	equ	34			; engine.i en_special: d4 the move about to start
						; (Brutus's charge)
FSX_FLY		equ	38			; slots.i fr_fly: a pass of its thrown object (Franz's
						; props), a1 = D_002366
FSX_AIPLAN	equ	42			; ai.i ai_plan_make (through ai_fz.i ai_fz_plan): ne, its
						; plan made (Sagan's run)
FS_TINT		equ	TL_MFMBUF+$1c40		; a stance or hit picture's tinted copy (Maria's blush, Franz's
						; soaking), past pack.i mir_pick's flipped picture (content/frames.py
						; MIR_MAX, TINT_MAX: 7,232 and 5,568 of the 12,800 bytes, checked)
FS_CHARS	equ	1<<0|1<<1|1<<2|1<<3|1<<4|1<<5|1<<6|1<<7|1<<8|1<<9|1<<10	; the characters with code of their own
						; (Igor, Shepski, Maria, Helga, Miguel, Brutus, Hans, Franz, Sagan, Merkeva)

	include	"helga_h.i"			; (their constants: also in their own files)
	include	"shepski_h.i"
	include	"maria_h.i"
	include	"igor_h.i"
	include	"franz_h.i"
	include	"sagan_h.i"
	include	"hans_h.i"
	include	"merkeva_h.i"
	include	"miguel_h.i"
	include	"kwon_h.i"

; ovl.i ovl_fight, the fight's half just in: each side's fighter's code into its slot (those with any:
; FS_CHARS).
spec_in:
	movem.l	d0-d2/a0,-(a7)
	moveq	#0,d2				; d2: the side
.side:	move.w	d2,d0
	add.w	d0,d0
	lea	(slot_char).l,a0
	move.w	(a0,d0.w),d1			; d1: its character
	lea	spec_char(pc),a0
	move.w	#-1,(a0,d0.w)
	tst.w	d1
	bmi.b	.next
	move.w	#FS_CHARS,d0
	btst	d1,d0
	beq.b	.next				; (no code of his own)
	move.w	d2,d0
	add.w	d0,d0
	move.w	d1,(a0,d0.w)
	lea	spec_entry(pc),a0
	move.l	#SPEC_A,(a0)
	tst.w	d2
	beq.b	.a
	move.l	#SPEC_B,(a0)
.a:	move.l	spec_delta(pc),d0		; (pfload.i: staged in the back screen)
	add.l	d0,(a0)
	add.w	#SPEC_TRACK,d1			; its key: SPEC_TRACK + character (one file, either slot)
	move.w	d1,8(a0)
	jsr	(disk_load).l
.next:	addq.w	#1,d2
	cmp.w	#2,d2
	bcs.b	.side
	lea	fs_state(pc),a0			; (the common layout's state, fs_kissed: fresh each
	moveq	#2*FS_SLEN/4-1,d0		; fight)
	clr.w	fs_kissed
	clr.l	fs_bkey
.fs:	clr.l	(a0)+
	dbf	d0,.fs
	bsr.w	fs_round
	movem.l	(a7)+,d0-d2/a0
	rts

; ovl.i ovl_text, the menus' half in: the slots gone.
spec_out:
	move.l	#-1,spec_char
	clr.w	fs_kissed			; (else a daze left by Esc sends the next pre-fight screen's
	rts					; draw into the slots' place, now the menus' code: fs_draw)

spec_char:	dc.w	-1,-1				; side 1's, 2's in their slots (-1: none)
spec_entry:	dc.l	0,SPEC_SIZE			; the load: slot, length, key (disk_load)
		dc.w	0
spec_delta:	dc.l	0				; added to the slot (pfload.i: staged)

; ---- anyone's knockdown (Igor's throw and flying scissor; user 2026-10-31) -----------------------------------
; Per side (fs_down): the phase, its updates left, the stick held: 1 gripped (held, his hit picture: the
; thrower closes in and grips, igor.i ig_update; a fresh press up or away slips it: fs_slip), 5 lifted (his stagger, user: as thrown; the thrower moves him), 2 falling (his
; stagger, knocked back a step an update), 3 lying, 4 rising (the stagger again: the fall backwards,
; user: no crouch for Brutus or Merkeva), then his stance. Down: no input, his stun held (no
; blow lands on him: engine.i bx_reaches; no push either way), his update done. His last point (the
; engine's fall, lying) ends it.
FD_FALL		equ	3			; updates falling
FD_LIE		equ	14			; lying (~0.8 s turbo)
FD_RISE		equ	4			; rising

fs_dslot:					; a6: a0 -> his (phase, updates left, the stick held)
	lea	fs_down(pc),a0
	cmpa.l	#D_002226,a6
	beq.b	.r
	addq.l	#6,a0
.r:	rts

; a6: ne if he is gripped (Igor's throw: fs_down phase 1)
fs_gripped:
	movem.l	d0/a0,-(a7)
	bsr.b	fs_dslot
	cmpi.w	#1,(a0)
	seq	d0
	tst.b	d0				; (ne: gripped)
	movem.l	(a7)+,d0/a0			; (movem keeps the flags)
	rts

; qol.i round_reset, spec_in: nobody down
fs_round:
	clr.w	(SHADOW).w			; (no shadow, its pass not under way: sh_res.i; the
						; ROM fills $200 on with its vectors at a reset)
	clr.l	fs_down
	clr.l	fs_down+4
	clr.l	fs_down+8
	lea	hg_state(pc),a0			; her lasso, its daze, his leap (one after the other), Brutus's
	moveq	#(sh_state+2*SH_LEN-hg_state)/4-1,d0	; charge: none (user 2026-11-11: a demo ended with
.c:	clr.l	(a0)+				; her lasso out; every later fight then on guard on
	dbf	d0,.c				; that side, the AI never attacking: guard.i, fs_hl)
	lea	(charge_frames).l,a0
	clr.l	(a0)+
	clr.l	(a0)
	rts

; a5 = the other (the victim), d0 = the phase to start (1 gripped, 5 lifted, 2 falling, 3 lying): his
; move, jump and push over, his daze too, on the floor (but gripped or lifted: where the thrower has him)
fs_down_go:
	movem.l	d0-d1/a0/a6,-(a7)
	movea.l	a5,a6
	bsr.w	fs_dslot
	move.w	d0,(a0)
	move.w	$6(a6),d1			; (the stick held now: fs_floor, a fresh press)
	andi.w	#$f,d1
	move.w	d1,4(a0)
	moveq	#0,d1
	move.b	fd_time(pc,d0.w),d1
	move.w	d1,2(a0)
	clr.l	$20(a6)				; his move, its recovery, his jump and its attack
	clr.w	$24(a6)
	clr.w	$1e(a6)
	clr.w	$1a(a6)
	clr.w	$1c(a6)
	clr.w	$26(a6)
	clr.l	$2a(a6)
	clr.w	$2e(a6)
	clr.w	$34(a6)
	clr.w	$10(a6)
	move.w	#2,$3e(a6)			; (held: no blow lands)
	lea	(push_left).l,a0		; no push
	cmpa.l	#D_002226,a6
	beq.b	.p
	addq.l	#2,a0
.p:	clr.w	(a0)
	clr.w	8(a0)
	lea	hg_daze(pc),a0			; a daze over
	cmpa.l	#D_002226,a6
	beq.b	.d
	addq.l	#2,a0
.d:	clr.w	(a0)
	cmp.w	#1,d0				; (gripped, lifted: where the thrower has him)
	beq.b	.r
	cmp.w	#5,d0
	beq.b	.r
	move.w	#EN_FLOOR,$2(a6)
.r:	movem.l	(a7)+,d0-d1/a0/a6
	rts
fd_time:	dc.b	0,IG_IN_T+IG_GRIP+2,FD_FALL,FD_LIE,FD_RISE,IG_FLY+2	; by phase (gripped: the
						; thrower's closing in and grip, a margin; lifted: his flight, a margin)
fd_next:	dc.b	0,0,3,4,0,3			; (a grip not followed by the lift: let go,
						; standing; user 2026-11-02: thrown ones dropped where
						; they stood, the thrower interrupted)
fd_frame:	dc.b	0,$10,7,8,7,7
	even

; a6 the fighter (from fs_daze): down: ne, his update done; else eq
fs_floor:
	movem.l	d0/a0,-(a7)
	bsr.w	fs_dslot
	move.w	(a0),d0
	beq.w	.eq
	tst.w	$3c(a6)				; his last point: the engine's fall
	bne.w	.end
	tst.w	$40(a6)
	bne.w	.end
	cmp.w	#1,d0				; gripped: a fresh press up or away slips it (user: by
	bne.b	.ng				; jumping or stepping off, not by a blow), acted on now
	bsr.w	fs_slip
	bne.w	.slip
.ng:	clr.w	$6(a6)				; no input; held
	move.w	#2,$3e(a6)
	move.b	fd_frame(pc,d0.w),d0
	ext.w	d0
	move.w	d0,$4(a6)
	cmpi.w	#1,(a0)				; (gripped, lifted: where the thrower has him)
	beq.b	.t
	cmpi.w	#5,(a0)
	beq.b	.t
	move.w	#EN_FLOOR,$2(a6)
	cmpi.w	#4,(a0)				; rising: his stagger's feet on the floor (its picture's
	bne.b	.nr				; y offset is the fall's, up to 32 px; user: feet in line
	bsr.w	fs_rise				; with Igor's)
.nr:	cmpi.w	#2,(a0)				; falling: knocked back
	bne.b	.t
	bsr.w	fs_fall
.t:	subq.w	#1,2(a0)
	bne.b	.ne
	move.w	(a0),d0
	move.l	a1,-(a7)
	lea	fd_next(pc),a1
	move.b	(a1,d0.w),d0
	movea.l	(a7)+,a1
	ext.w	d0
	move.w	d0,(a0)
	beq.b	.up
	move.l	a1,-(a7)
	lea	fd_time(pc),a1
	move.b	(a1,d0.w),d0
	movea.l	(a7)+,a1
	move.w	d0,2(a0)
	bra.b	.ne
.up:	clr.w	$3e(a6)				; up: his stance
	move.w	#$f,$4(a6)
	move.w	#EN_FLOOR,$2(a6)
.ne:	moveq	#1,d0
	bra.b	.r
.slip:	clr.l	(a0)				; free: the engine has his input
	clr.w	$3e(a6)
	move.w	#$f,$4(a6)
	bra.b	.eq
.end:	clr.l	(a0)
.eq:	moveq	#0,d0
.r:	movem.l	(a7)+,d0/a0			; (movem keeps the flags)
	rts
fs_down:	dc.w	0,0,0,0,0,0		; (Kwon's side, the enemy's: phase, updates left, the stick)

; a6 gripped, a0 his fs_down: ne if he presses up or away now, not held at the last update (4(a0))
fs_slip:
	movem.l	d0-d1,-(a7)
	move.w	$6(a6),d0
	andi.w	#$f,d0
	moveq	#8|2,d1				; up, away (facing right: left)
	tst.w	$8(a6)
	beq.b	.f
	moveq	#8|1,d1				; (facing left: right)
.f:	and.w	d0,d1
	move.w	4(a0),d0
	not.w	d0
	and.w	d0,d1				; (pressed now, not held before)
	move.w	$6(a6),d0
	andi.w	#$f,d0
	move.w	d0,4(a0)
	tst.w	d1
	movem.l	(a7)+,d0-d1			; (movem keeps the flags)
	rts

; a6: y lowered by his stagger picture's y offset (its slot's table: frame 7), its feet on the floor
fs_rise:
	movem.l	d0/a1,-(a7)
	lea	(KWON_DIR+SLOT_TABLE+7*8).l,a1
	cmpa.l	#D_002226,a6
	beq.b	.k
	lea	(ENEMY_DIR+SLOT_TABLE+7*8).l,a1
.k:	move.w	6(a1),d0
	add.w	d0,$2(a6)
	movem.l	(a7)+,d0/a1
	rts

; a6: falling, two walk steps away from the other, within the arena (resident: not engine.i en_back, in
; the fight's half; the menus' draw reaches here)
fs_fall:
	movem.l	d0-d1/a1,-(a7)
	lea	(D_002226).l,a1
	cmpa.l	a1,a6
	bne.b	.o
	lea	(D_002276).l,a1
.o:	bsr.b	fs_xget
	move.w	d1,d0
	exg	a1,a6
	bsr.b	fs_xget
	exg	a1,a6
	exg	d0,d1				; d1: his, d0: the other's
	cmp.w	d0,d1
	bcc.b	.rt
	sub.w	#2*EN_SPEED,d1
	bra.b	.st
.rt:	add.w	#2*EN_SPEED,d1
.st:	bsr.b	fs_xset
	movem.l	(a7)+,d0-d1/a1
	rts

; a6: d1 = his x in 1/16 px (turbo: +$4C; else his x units, 128 each)
fs_xget:
	tst.b	(turbo).l
	beq.b	.u
	move.w	$4c(a6),d1
	rts
.u:	move.w	$0(a6),d1
	lsl.w	#7,d1
	rts

; a6, d1 = his x in 1/16 px (his back edge): set, within the arena as engine.i en_limits has it for his
; side (wide.i ar_lim: to the right of the other, his width - 2 .. arena_w - 2 x units; to the left,
; 0 .. arena_w - his width; both on the screen)
fs_xset:
	movem.l	d0-d2/a1,-(a7)
	lea	(D_002226).l,a1
	cmpa.l	a1,a6
	bne.b	.o
	lea	(D_002276).l,a1
.o:	move.w	d1,d2
	asr.w	#7,d2
	cmp.w	$0(a1),d2
	sgt	d0				; (the side: wide.i ar_lim's limits)
	and.w	#1,d0
	move.w	d1,-(a7)
	move.l	d3,-(a7)
	move.w	$38(a6),d3
	jsr	(ar_lim).l
	move.l	(a7)+,d3
	move.w	d1,d0				; d0 lo, d2 hi
	move.w	(a7)+,d1
	cmp.w	d0,d1
	bge.b	.lo
	move.w	d0,d1
.lo:	cmp.w	d2,d1
	ble.b	.hi
	move.w	d2,d1
.hi:	move.w	d1,$4c(a6)
	lsr.w	#7,d1
	move.w	d1,$0(a6)
	movem.l	(a7)+,d0-d2/a1
	rts

; a6: d1 = his centre in 1/16 px (facing right, drawn from x; facing left, flipped, to x + 2 units: gameplay.i)
fs_cget:
	bsr.b	fs_xget
	move.l	d0,-(a7)
	bsr.b	fs_half
	add.w	d0,d1
	move.l	(a7)+,d0
	rts

; a6, d1 = his centre in 1/16 px: his x set from it (fs_xset), by his facing
fs_cset:
	movem.l	d0-d1,-(a7)
	bsr.b	fs_half
	sub.w	d0,d1
	bsr.b	fs_xset
	movem.l	(a7)+,d0-d1
	rts

fs_half:					; a6: d0 = his centre less his x (1/16 px): by his stance's
	movem.l	d1/a1,-(a7)			; half width, as jumps.i side_mid has the middles (the
	lea	(KWON_DIR+SLOT_TABLE+15*8+2).l,a1	; drawn width, his +8 facing (refreshed in his own
	move.w	($45e).l,d1			; update only: one behind after a swap) had the sides
	cmpa.l	#D_002226,a6			; swapped back and forth as Igor threw, user); facing
	beq.b	.k				; left by the side ($45E: Kwon right)
	lea	(ENEMY_DIR+SLOT_TABLE+15*8+2).l,a1
	eori.w	#1,d1
.k:	move.w	(a1),d0
	lsl.w	#7,d0
	tst.w	d1
	beq.b	.r
	neg.w	d0
	add.w	#16*16,d0
.r:	movem.l	(a7)+,d1/a1
	rts

; ---- anyone's daze (Helga's chain, Maria's kiss) ------------------------------------------------------------
; a6 the fighter, a5 the other (from its slot's update, or fs_update for one without): dazed: no input, his
; hit picture (Maria's kiss: his stance, blushing, maria.i mr_draw; Franz's splash: soaked, franz.i fz_draw), his update done (ne); his hit, fall or
; lying ends it; else eq.
fs_daze:
	bsr.w	fs_floor			; knocked down (igor.i): ne, his update done
	beq.b	.up
	rts
.up:	movem.l	d0-d3/a0-a2,-(a7)
	tst.w	(opt_gameplay).l
	beq.w	.eq
	lea	hg_daze(pc),a2
	cmpa.l	#D_002226,a6
	beq.b	.dz
	addq.l	#2,a2
.dz:	tst.w	(a2)
	beq.b	.eq
	move.w	$3e(a6),d0			; hit (her punish landed), falling or lying: over
	or.w	$3c(a6),d0
	or.w	$40(a6),d0
	bne.b	.dend
	subq.w	#1,(a2)
	clr.w	$6(a6)				; no input; his hit picture
	move.w	#$10,$4(a6)
	cmpi.w	#EN_FLOOR,$2(a6)		; (caught in the air: down to the floor, 8 px an
	beq.b	.fl				; update; user: not frozen there)
	addq.w	#8,$2(a6)
	cmpi.w	#EN_FLOOR,$2(a6)
	bls.b	.fl
	move.w	#EN_FLOOR,$2(a6)
.fl:	bsr.w	fs_kflag			; (Maria's kiss: his stance, blushing; Franz's splash:
	tst.b	(a0)				; his hit picture, soaked; over with it; Miguel's cape:
	beq.b	.nk				; his stance, or his crouch, $C0, if he was crouched)
	bpl.b	.sk
	move.w	#$f,$4(a6)
	cmpi.b	#MG_KF_LOW,(a0)
	bne.b	.k2
	move.w	#$c,$4(a6)
.k2:	cmpi.b	#MG_KF_RUN,(a0)			; (Brutus after the cape: his charge's picture as his
	bne.b	.sk				; block's, frame 18: no horns' box, user 2026-11-09)
	move.w	#$12,$4(a6)
.sk:	tst.w	(a2)
	bne.b	.nk
	sf	(a0)
.nk:	moveq	#1,d0
	bra.b	.r
.dend:	clr.w	(a2)
	bsr.w	fs_kflag
	sf	(a0)
.eq:	moveq	#0,d0
.r:	movem.l	(a7)+,d0-d3/a0-a2		; (movem keeps the flags)
	rts

; a6 = Helga (the AI's): ne if her lasso is free (not out, not cooling down)
hg_ai_free:
	move.l	a0,-(a7)
	lea	hg_state(pc),a0
	cmpa.l	#D_002226,a6
	beq.b	.s
	lea	HG_SLEN(a0),a0
.s:	tst.w	HG_COOL(a0)
	bne.b	.no
	tst.w	HG_PHASE(a0)
	bne.b	.no
	movea.l	(a7)+,a0
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	movea.l	(a7)+,a0
	ori.b	#4,ccr				; (eq)
	rts

; ai.i (its reading of the other, a6 the AI's fighter): her lasso out at me (within 240 px) is a threat,
; Brutus's charge too (a block, ai_block_opts); dazed by her chain, the other is open (any blow lands)
hg_ai_state:
	movem.l	d0/a0-a1,-(a7)
	lea	(D_002226).l,a1			; the other
	cmpa.l	a1,a6
	bne.b	.o
	lea	(D_002276).l,a1
.o:	lea	hg_state(pc),a0
	cmpa.l	#D_002226,a1
	beq.b	.s
	lea	HG_SLEN(a0),a0
.s:	cmpi.w	#EM_CHARGE,$20(a1)
	beq.b	.c
	cmpi.w	#1,HG_PHASE(a0)
	bne.b	.nt
.c:	cmpi.w	#240,(ai_dist).l
	bhi.b	.nt
	st	(ai_threat).l
.nt:	lea	hg_daze(pc),a0
	cmpa.l	#D_002226,a1
	beq.b	.d
	addq.l	#2,a0
.d:	tst.w	(a0)
	beq.b	.r
	st	(ai_oopen).l
.r:	movem.l	(a7)+,d0/a0-a1
	rts

hg_state:	dcb.w	2*HG_SLEN/2,0
hg_daze:	dc.w	0,0				; Kwon's side, the enemy's: dazed by her chain (ticks)

; ---- Shepski's (shepski.i) ----------------------------------------------------------------------------
sh_state:	dcb.w	2*SH_LEN/2,0

; hkm.s L_000a8e (a knockdown: the thrown object, D_002366, now its banner), in place of "jsr (sx_knock).l":
; the thrown object's kind cleared (slots.i fr_kind: else the last one's own kept flying and drawing it as his,
; Merkeva's missile over the banner, user 2026-11-07; Franz's, Maria's lips likewise), then the call.
fs_knock:
	clr.b	(fr_kind).l
	jmp	(sx_knock).l

; hkm.s L_00242e (the fight's drawing: the fighters, the sparks, the thrown object), in place of "tst.w
; ($448).l": the knockdown's banner (the thrown object, frame 6 or 7: hkm.s L_000a8e) drawn first, behind the
; fighters (user 2026-11-07: behind the winner; props.i thrown_pick then passes it by), then that test.
kd_first:
	jsr	(sh_frame).l			; (the thrown object's shadow first: sh_res.i)
	movem.l	d0-d7/a0-a6,-(a7)
	lea	(D_002366).l,a6
	tst.w	$6(a6)
	beq.b	.r
	cmpi.w	#6,$4(a6)
	bcs.b	.r
	cmpi.w	#7,$4(a6)
	bhi.b	.r
	lea	(cur_fx_frames).l,a0		; (as L_00244c sets them)
	lea	(frames_fx).l,a1
	move.l	a1,(a0)
	lea	($4e022).l,a1
	jsr	(draw_actor).l
.r:	movem.l	(a7)+,d0-d7/a0-a6
	tst.w	($448).l
	rts

; damage.i push_do, a hit's push (d0 its move, dmg_move's; a6 the attacker, a5 the other): a punch, standing
; or crouching (a blow with no move counts as one), landing, not blocked, on one on the floor, ends his move
; (user 2026-11-08: the punch a player's tool, a jab stopping a wind-up; a hit had only paused it; model:
; content.py land)
pn_stop:
	tst.b	(bk_now).l
	bne.b	.r
	cmp.w	#EM_PUNCH,d0
	beq.b	.p
	cmp.w	#EM_CPUNCH,d0
	bne.b	.r
.p:	cmpi.w	#EN_FLOOR,$2(a5)
	bne.b	.r
	clr.l	$20(a5)
	clr.w	$24(a5)
.r:	rts

; ---- the slots' routines (FSX_*): a6's side's, if its fighter has code (spec_char), else spec_eq (the
; update: fs_daze)
fs_update:	pea	(FSX_UPDATE).w
		bra.b	fs_go
fs_move:	pea	(FSX_MOVE).w
		bra.b	fs_go
fs_push:	pea	(FSX_PUSH).w
		bra.b	fs_go
fs_hit:		pea	(FSX_HIT).w
		bra.b	fs_go
fs_recoil:	pea	(FSX_RECOIL).w
		bra.b	fs_go
fs_post:	jsr	(fs_vpost).l			; (mg_res.i)
		pea	(FSX_POST).w
		bra.b	fs_go
fs_lands:	pea	(FSX_LANDS).w
		bra.b	fs_go
fs_special:	pea	(FSX_SPECIAL).w
		bra.b	fs_go
fs_aiplan:	pea	(FSX_AIPLAN).w
		bra.b	fs_go
fs_fly:		jsr	(sh_pass).l		; (the shadow's pass too, if any: sh_res.i)
		pea	(FSX_FLY).w
fs_go:		movem.l	d0-d1,-(a7)
		move.w	spec_char(pc),d0
		move.l	#SPEC_A,d1
		cmpa.l	#D_002226,a6
		beq.b	.s
		move.w	spec_char+2(pc),d0
		move.l	#SPEC_B,d1
.s:		tst.w	d0
		bmi.b	.no
		add.l	d1,8(a7)		; (the routine's offset: to its place in the slot)
		movem.l	(a7)+,d0-d1
		rts
.no:		cmpi.l	#FSX_UPDATE,8(a7)
		bne.b	.e
		move.l	#fs_daze,8(a7)
		bra.b	.x
.e:		move.l	#spec_eq,8(a7)
.x:		movem.l	(a7)+,d0-d1
		rts
fs_state:	dcb.b	2*FS_SLEN,0		; (Kwon's side, the enemy's: maria_h.i MR_*)
fs_kissed:	dc.b	0,0			; (Kwon's, the enemy's: dazed by Maria's kiss, -1; soaked
						; by Franz's splash, 1: the other side's slot tints him)
fs_bkey:	dc.l	0			; the block whose tinted copy is at FS_TINT (Maria's blush,
						; Franz's soaking: one buffer, maria.i, fz_res.i)

; qol.i fire_state, a6 a fighter: fs_held ne if his control is taken (user 2026-10-31: no press kept for
; after): Shepski latched, thrown off or under the legs (riding Brutus, jumping off him: not), Helga's lasso out, dazed (her
; chain, Maria's kiss); fs_own ne for his own move only (the latch, the lasso: a press held through it spent
; too; user: hers, not the dazed one's)
fs_own:	movem.l	d0-d1/a0,-(a7)
	moveq	#0,d1				; (the daze not counted)
	bra.b	fs_hl
fs_held:
	movem.l	d0-d1/a0,-(a7)
	moveq	#1,d1
fs_hl:	moveq	#0,d0
	cmpa.l	#D_002226,a6
	beq.b	.k
	moveq	#1,d0
.k:	lea	sh_state+SH_PHASE(pc),a0
	tst.w	d0
	beq.b	.s
	lea	SH_LEN(a0),a0
.s:	cmpi.w	#SH_RIDE,(a0)			; (riding Brutus, or off his back by a jump: his fire
	bcc.b	.f				; his own, his bark's, a jump attack's; user 2026-11-26,
						; shepski.i sh_ride, SH_JOFF)
	tst.w	(a0)
	bne.b	.y
.f:	lea	hg_state+HG_PHASE(pc),a0
	tst.w	d0
	beq.b	.h
	lea	HG_SLEN(a0),a0
.h:	tst.w	(a0)
	bne.b	.y
	tst.w	d1
	beq.b	.y				; (eq: free)
	lea	hg_daze(pc),a0
	add.w	d0,d0
	tst.w	(a0,d0.w)
.y:	movem.l	(a7)+,d0-d1/a0			; (movem keeps the flags)
	rts

; slots.i fr_fly, a pass of Maria's lips (a1 = D_002366): gliding to his mouth's height ($10, maria.i
; mr_throw) 3 px a pass ($12: the glide's height), undulating about it (fs_wave by its passes, $14; user
; 2026-11-03). Resident here: the samples' block's growth moves the overlay's area up.
fs_lips:
	move.l	a2,-(a7)
	move.w	$10(a1),d0
	sub.w	$12(a1),d0
	cmp.w	#3,d0
	ble.b	.lo
	moveq	#3,d0
.lo:	cmp.w	#-3,d0
	bge.b	.ad
	moveq	#-3,d0
.ad:	add.w	d0,$12(a1)
	addq.w	#1,$14(a1)
	move.w	$14(a1),d0
	andi.w	#7,d0
	lea	fs_wave(pc),a2
	move.b	(a2,d0.w),d0
	ext.w	d0
	add.w	$12(a1),d0
	move.w	d0,$2(a1)
	movea.l	(a7)+,a2
	rts
fs_wave:	dc.b	0,2,3,2,0,-2,-3,-2		; px about the glide
	even



; a6 = a fighter: a0 -> his fs_kissed
fs_kflag:	lea	fs_kissed(pc),a0
		cmpa.l	#D_002226,a6
		beq.b	.r
		addq.l	#1,a0
.r:		rts

; pack.i draw_frame_new, a6 a fighter, a1 the block it shows (d1 W, d2 H): dazed by Maria's kiss, the other
; side's slot (hers: maria.i mr_draw) may show another (a1); else as it is.
fs_draw:	move.l	a0,-(a7)
		bsr.b	fs_kflag
		tst.b	(a0)
		movea.l	(a7)+,a0
		bne.b	.k
		rts
.k:		pea	(FSX_DRAW).w
		move.l	d0,-(a7)
		move.l	#SPEC_B,d0
		cmpa.l	#D_002226,a6
		beq.b	.b
		move.l	#SPEC_A,d0
.b:		add.l	d0,4(a7)
		move.l	(a7)+,d0
		rts

spec_eq:	cmp.w	d0,d0			; (as moveq #0: eq, the rest clear)
		rts
