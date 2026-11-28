; versus.i - two players (6e, docs/step6_design.md): either slot's input stage, player 2's devices,
; versus mode's rules and its way round. Included in the freed samples' block (samples.i).
; Player 2: the keys W A S D, Left Alt (fire) and Left Shift (second fire); with CONTROLS PLAYER 2 USES
; KEYS OR JOYSTICK also a joystick in port 1 (the mouse port: not by default, since a mouse there
; reads as a stick held some way); its own CONTROLS buttons setting (opt_buttons2).
; Versus (game_mode GM_VERSUS): both pick on the select screen, one fight on player 2's character's
; stage (Kwon's: one of the five at random), rounds as KNOCKDOWNS says (CARRY OVER, meaningless for one
; fight: best of three). Both are players: DIFFICULTY BALANCED's damage without the computer's rise
; (DIFFICULTY is about the computer), and energy recharges only with the stick idle, slot 1's rule
; from the original, for both. After the fight: the select screen again, the winner announced on it.

KEY_LALT	equ	$64
KEY_LSHIFT	equ	$60
VS_HOLD		equ	40			; frames both picks stay shown before the fight

; ---- either slot's input stage ---------------------------------------------------------------
; a6 = the fighter, a1 = its buttons' records (fire 1, fire 2 at +8, as fire_frames), d5 = its
; CONTROLS buttons setting: fire as an event, at a strength (qol.i fire_input, the content's: see
; there). 2 buttons: fire 2's kick goes forward, or back if back is held (a spin); the remaster: each
; fighter's moves by button (fight_res.i pad_tab).
pad_input:
	movem.l	d1-d4/a0,-(a7)
	ifnd	AV
	andi.w	#$f,$6(a6)			; directions; fire as an event below
	else
	jsr	(pad_hold).l			; (the same; fire held: no walk, its direction latched:
	endc					; ctl.i)
	tst.w	$36(a6)				; fire masked this update (after an attack): later
	bne.w	.r
	jsr	(fire_state).l			; d4: can it act now?
	movea.l	a1,a0				; fire 1
	ifnd	AV
	tst.w	d5				; (2 buttons, in the air: fire 1 does nothing,
	beq.b	.d1				; so it is decided and dropped at once)
	jsr	(in_air).l
	beq.b	.d1
	moveq	#0,d4
	endc
.d1:	jsr	(fire_decide).l
	jsr	(fire_state).l
	tst.w	d0
	bmi.b	.f2
	ifd	AV
	moveq	#1,d1				; (the remaster, 2 buttons: the press as it is, its button
	bra.b	.fire				; kept: his move by his table, fight_res.i pad_disp; user
	else					; 2026-11-15; in the air either button the jump attack)
	tst.w	d5
	beq.b	.fire
	jsr	(in_air).l			; 2 buttons: a punch, on the floor
	bne.b	.f2
	andi.w	#4,$6(a6)			; (down kept: the crouching punch)
	bra.b	.fire
	endc
.f2:	lea	8(a1),a0			; fire 2
	tst.w	d5
	bne.b	.two
	sf	3(a0)				; 1 button: not used
	sf	4(a0)
	bra.b	.r
.two:	jsr	(fire_decide).l
	tst.w	d0
	bmi.b	.r
	ifd	AV
	moveq	#2,d1
	else
	jsr	(in_air).l			; a jump attack: the stick as it is
	bne.b	.fire
	move.w	$6(a6),d1			; on the floor: forward, or back if held (a spin);
	andi.w	#4,$6(a6)			; down kept (the sweeps)
	moveq	#1,d2				; forward: right, or left on the right
	move.w	($45e).l,d3			; ($45E: slot 1 is on the right)
	cmpa.l	#D_002276,a6
	bne.b	.sd
	eori.w	#1,d3
.sd:	tst.w	d3
	beq.b	.fw
	moveq	#2,d2
.fw:	move.w	d2,d3
	eori.w	#3,d3				; back
	and.w	d1,d3
	beq.b	.fwd
	move.w	d3,d2
.fwd:	or.w	d2,$6(a6)
	endc
.fire:
	ifnd	AV
	move.w	d0,$a(a6)			; strength: damage = +$A + 1
	else
	jsr	(pad_press).l			; (the same; its button kept, the direction latched while
	endc					; fire was held: fight_res.i, ctl.i pad_latch)
	ori.w	#$10,$6(a6)
.r:	movem.l	(a7)+,d1-d4/a0
	rts

; ---- player 2 --------------------------------------------------------------------------------
; d0 = player 2's stick now: bits 0-3 right, left, down, up, 4 fire (as $400), opposite directions
; cancelled (keys can give both). Port 1 as L_002146 last read it ($402).
p2_stick:
	movem.l	d1/a0-a1,-(a7)
	moveq	#0,d0
	lea	(keys_p2).l,a1
	jsr	(read_keys).l
	tst.w	(opt_p2port).l
	beq.b	.k
	or.w	($402).l,d0
.k:	move.w	d0,d1
	and.w	#3,d1
	cmp.w	#3,d1
	bne.b	.lr
	and.w	#~3,d0
.lr:	move.w	d0,d1
	and.w	#12,d1
	cmp.w	#12,d1
	bne.b	.ud
	and.w	#~12,d0
.ud:	movem.l	(a7)+,d1/a0-a1
	rts

; After L_002146: ne if player 1's fire is down, or (versus) player 2's (pre-fight and win screens:
; either one skips, user).
any_fire:
	btst	#4,($401).l
	bne.b	.r
	bra.b	p2_fire
.r:	rts

; ne if player 2's fire (either button) is down, in versus; else eq.
p2_fire:
	cmpi.w	#GM_VERSUS,(game_mode).l
	beq.b	.v
	ori.b	#4,ccr				; (not versus: eq)
	rts
.v:	movem.l	d0-d1,-(a7)
	bsr.b	p2_buttons
	or.b	d1,d0
	movem.l	(a7)+,d0-d1			; (movem keeps the flags: those of the or)
	rts

; d0.b = player 2's fire held, d1.b = its second fire held (now: the keys, port 1).
p2_buttons:
	moveq	#0,d0
	moveq	#0,d1
	tst.w	(opt_p2port).l
	beq.b	.keys
	ifnd	ST
	btst	#6,($bfe001).l			; port 1 fire (active low)
	seq	d0
	move.w	#$cc00,($dff034).l		; POTGO: both ports' pin 9 inputs, pulled up
	btst	#2,($dff016).l			; POTINP DATLY: port 1's second button (active low)
	seq	d1
	else					; (the ST: port 0's button; an STE's joypad B's second, bit 6; the same
	btst	#7,(ST_JOY0).l			; 28 bytes)
	sne	d0
	btst	#6,(ST_JOY0).l
	sne	d1
	dcb.w	4,$4e71
	endc
.keys:	tst.b	(D_0013de+KEY_LALT).l
	beq.b	.k1
	st	d0
.k1:	tst.b	(D_0013de+KEY_LSHIFT).l
	beq.b	.k2
	st	d1
.k2:	rts

; fire_vbl (each frame), versus: player 2's buttons, followed as player 1's are (qol.i fire_vbl):
; fire held into a round (p2_lock, set by its reset) is ignored until released.
p2_vbl:
	cmpi.w	#GM_VERSUS,(game_mode).l
	bne.b	.r
	movem.l	d0-d1/a0,-(a7)
	bsr.b	p2_buttons
	tst.b	p2_lock
	beq.b	.track
	ifnd	AV
	tst.b	d0
	else					; (the remaster, 2026-11-26: let go only once both
	or.b	d1,d0				; buttons are up, as qol.i input_merge's fire_lock)
	endc
	bne.b	.lock
	sf	p2_lock
.lock:	sf	p2_frames+2
	sf	p2_frames+8+2
	bsr.b	p2_forget
	bra.b	.x
.track:	lea	p2_frames(pc),a0
	jsr	(fire_track).l
	move.b	d1,d0
	lea	8(a0),a0
	jsr	(fire_track).l
	ifnd	AV
	tst.w	(opt_buttons2).l		; 2 buttons both down: neither attacks (both
	else					; spent until released; the remaster: not in Brutus's
	jsr	(pad_both2).l			; stomp's hold: fight_res.i)
	endc
	beq.b	.x
	tst.b	p2_frames+2
	beq.b	.x
	tst.b	p2_frames+8+2
	beq.b	.x
	st	p2_frames+5
	st	p2_frames+8+5
	sf	p2_frames+6
	sf	p2_frames+8+6
	sf	p2_frames+4
	sf	p2_frames+8+4
.x:	movem.l	(a7)+,d0-d1/a0
.r:	rts

p2_forget:					; presses and releases not yet taken: forgotten
	sf	p2_frames+3
	sf	p2_frames+4
	sf	p2_frames+5
	sf	p2_frames+6
	sf	p2_frames+8+3
	sf	p2_frames+8+4
	sf	p2_frames+8+5
	sf	p2_frames+8+6
	rts

; qol.i round_reset (every fight's and round's start): slot 2 starts the round afresh, the AI's or
; player 2's.
slot2_round:
	ifnd	AV
	jsr	(ai_round).l
	else
	jsr	(ovl_ai_round).l		; (only with the fight's code in: ovl.i)
	endc
	st	p2_lock
	bra.b	p2_forget

; engine.i tick_ai: slot 2's input, here (ne) or Tiertex's AI's (eq: a6 / a5 set for it).
slot2_tick:
	lea	(D_002276).l,a6
	lea	(D_002226).l,a5
	cmpi.w	#GM_VERSUS,(game_mode).l
	beq.b	.p2
	tst.w	(opt_difficulty).l		; BALANCED: the new AI, every update (ai.i)
	bne.b	.no
	jsr	(ai_tick).l
	bra.b	.yes
.p2:	movem.l	d0-d5/a0-a1,-(a7)		; versus: player 2's stick and buttons
	bsr.w	p2_stick
	move.w	d0,$6(a6)
	lea	p2_frames(pc),a1
	move.w	(opt_buttons2).l,d5
	bsr.w	pad_input
	movem.l	(a7)+,d0-d5/a0-a1
.yes:	andi.b	#$fb,ccr			; (ne)
	rts
.no:	ori.b	#4,ccr				; (eq)
	rts

; engine.i en_charge_count (Brutus's charge waits for the attack): ne while slot 2's button is down,
; waiting, or (the AI's) still to be pressed.
slot2_held:
	cmpi.w	#GM_VERSUS,(game_mode).l
	beq.b	.p2
	tst.w	(opt_difficulty).l
	bne.b	.no
	jmp	(ai_held).l
.p2:	move.b	p2_frames+2(pc),d0
	or.b	p2_frames+8+2(pc),d0
	or.b	p2_frames+6(pc),d0
	or.b	p2_frames+8+6(pc),d0
	rts
.no:	ori.b	#4,ccr
	rts

; ---- versus's rules --------------------------------------------------------------------------
; menu.i recharge_gate (LIFEBAR RECHARGE BALANCED, the default, and versus always; the return to
; L_000b38 dropped): the same rule for both, each by itself (user: whatever the other does). A
; fighter's energy +1 every tm_recharge updates it stays idle (stick and button let go, no move or
; its recovery, on the floor, not reeling, falling, down or celebrating; its count starts again when
; it is not).
recharge_even:
	addq.l	#4,a7				; (it returns from L_000b38 itself)
	movem.l	d0/a1,-(a7)
	lea	(D_002226).l,a0
	lea	rc_count(pc),a1
	bsr.b	.one
	lea	(D_002276).l,a0
	addq.l	#2,a1
	bsr.b	.one
	movem.l	(a7)+,d0/a1
	rts
.one:	bsr.b	.idle
	bne.b	.no
	addq.w	#1,(a1)
	move.w	(a1),d0
	cmp.w	(tm_recharge).l,d0
	bcs.b	.r
	clr.w	(a1)
	cmpi.w	#$2f,$46(a0)
	bcc.b	.r
	addq.w	#1,$46(a0)
.r:	rts
.no:	clr.w	(a1)
	rts
.idle:	tst.w	$6(a0)				; eq: idle
	bne.b	.i
	tst.w	$20(a0)
	bne.b	.i
	tst.w	$1e(a0)
	bne.b	.i
	tst.w	$1a(a0)
	bne.b	.i
	cmpi.w	#EN_FLOOR,$2(a0)
	bne.b	.i
	tst.w	$3c(a0)
	bne.b	.i
	tst.w	$3e(a0)
	bne.b	.i
	tst.w	$40(a0)
	bne.b	.i
	tst.w	$42(a0)
.i:	rts

; ---- versus's way round ----------------------------------------------------------------------
; The menu's START VERSUS MODE (menu.i attract_menu), and after each fight: both pick (select.i,
; the winner announced if there was a fight, until a press or a few seconds: user). d0 = 0: go, -1:
; back to the menu.
versus_pick:
	movem.l	d1/d3/a0-a1,-(a7)
	lea	txt_vs_choose(pc),a0
	moveq	#15,d3
	suba.l	a1,a1				; (no title after it)
	move.w	vs_winner(pc),d0
	bmi.b	.sel
	movea.l	a0,a1				; a result: then the choice again
	lea	txt_vs_p1wins(pc),a0		; the winner, in its cursor's colour
	moveq	#SEL_COLOUR,d3
	tst.w	d0
	beq.b	.sel
	lea	txt_vs_p2wins(pc),a0
	moveq	#SEL_COLOUR2,d3
.sel:	moveq	#2,d0
	jsr	(char_select).l
	tst.w	d0
	bmi.b	.x
	move.w	d0,vs_chars
	move.w	d1,vs_chars+2
	move.l	(vbl_count).l,d1		; Kwon's stage, if he is player 2's: one of the
	andi.l	#$ffff,d1			; five, by the time the picks took
	divu.w	#5,d1
	swap	d1
	move.w	d1,(gt_kwon_stage).l
	moveq	#0,d0
.x:	move.w	#-1,vs_winner
	movem.l	(a7)+,d1/d3/a0-a1
	tst.w	d0
	rts

; The fight is over (next_enemy: slot 1 won; hkm.s L_0008e0, fight_lost: slot 1 lost, or the line-up
; beaten). Versus: the winner's page, the select screen again, then the next fight or the menu (not
; returning: the game's loop from the top). Gauntlet: the win scene (talk.i), and a gauntlet won,
; its ending.
next_versus:					; qol.i next_enemy
	cmpi.w	#GM_VERSUS,(game_mode).l
	beq.b	.won
	cmpi.w	#GM_GAUNTLET,(game_mode).l
	bne.b	.r
	moveq	#0,d0
	cmpi.w	#9,($42e).l			; the last fight: the win scene, the ending
	bcs.b	.next
	ifd	AV
	moveq	#0,d1				; (kept on display while the end screen's picture loads:
	else					; endscr.i fades it)
	moveq	#1,d1
	endc
	bsr.w	win_scene
	bra.w	ending_page
.next:	moveq	#0,d1				; else the win scene, kept through the next load
	bra.w	win_scene
.r:	rts
.won:	moveq	#0,d0
	bra.b	versus_over
fight_lost:					; hkm.s L_0008e0 (also the story's end)
	cmpi.w	#GM_VERSUS,(game_mode).l
	beq.b	.lost
	ifnd	AV
	cmpi.w	#GM_GAUNTLET,(game_mode).l	; gauntlet, lost: the win scene
	bne.b	.go
	tst.w	(D_002226+$40).l
	beq.b	.go
	moveq	#1,d0
	moveq	#1,d1
	bsr.w	win_scene
	else					; the remaster: story and gauntlet, lost: the win scene,
	jsr	(lost_scene).l			; a continue or not (talk.i, cont.i)
	endc
.go:	jsr	(L_000eac).l			; the replaced instructions
	jsr	(hs_record).l			; (and the new score's mode: content.i)
	jmp	(L_00085c).l
.lost:	moveq	#1,d0
versus_over:
	lea	($7f8).l,a7			; (the stack as the game's loop has it)
	move.w	d0,vs_winner
	moveq	#1,d1				; the win scene (talk.i), faded out
	bsr.w	win_scene
	bsr.w	versus_pick
	bmi.b	.menu
	st	vs_again			; a rematch: the stage as it is (stage_reset)
	lea	(D_000842).l,a0			; as attract_menu's way out
	move.b	#$30,(a0)+
	jmp	(game_begin).l
.menu:	jsr	(attract_menu).l
	jmp	(game_begin).l

; hkm.s $898 (a game's start, in place of "move.w #$63,($44a).l": no stage loaded): a versus
; rematch keeps the stage in memory (L_00197c loads it only if another; user: a quick rematch).
stage_reset:
	tst.b	vs_again
	bne.b	.keep
	move.w	#$63,($44a).l
.keep:	sf	vs_again
	rts

txt_vs_choose:	dc.b	'CHOOSE YOUR FIGHTERS',0
txt_vs_p1wins:	dc.b	'PLAYER 1 WINS',0
txt_vs_p2wins:	dc.b	'PLAYER 2 WINS',0
	even
p2_frames:	dcb.b	16,0			; player 2's buttons (as fire_frames, fire2_frames)
	ifnd	AV
vs_chars:	dc.w	0,1			; versus: the characters picked (slot 1, slot 2)
	else
vs_chars:	dc.w	0,2			; (the remaster: the select screen's first cursors too)
	endc
vs_winner:	dc.w	-1			; the last fight's winner (0, 1), -1: none
p2_lock:	dc.b	0
vs_again:	dc.b	0			; versus_over: a rematch starts
	even
rc_count:	dc.w	0,0			; recharge_even: each one's idle updates
	even
