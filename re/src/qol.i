; qol.i - quality-of-life features (QOL builds: hkm_plus, hkm_enhanced, hkm_remaster).
; P pause, Esc to title, keyboard control, Tiertex's debug mode (T-H-U-N-D-E) made usable
; with an enemy select. Assembled into the free gap after fixes.i; reached by jsr/jmp abs.

KEY_P		equ	$19			; raw key codes = indexes into the key table (D_0013de)
KEY_ESC		equ	$45
KEY_H		equ	$25			; (the remaster: the pause's clean view, hkm.s pause_view)

; Fight loop, in place of "tst.w ($418).l" at $A3A (a0 = key table). Must leave the flags
; of that tst for the following beq.
fight_keys:
	ifd	AV
	tst.b	(demo_on).l			; the attract's demo fight: its own (demo.i)
	beq.b	.pl
	jmp	(DM_PASS).l
.pl:
	endc
	tst.b	KEY_ESC(a0)
	bne.w	esc_to_title
	tst.b	KEY_P(a0)
	beq.b	.dbg
	bsr.w	pause_game
.dbg:	tst.w	($418).l			; Tiertex's debug mode on?
	beq.b	.done
	bsr.w	debug_enemy_select
.done:	tst.w	($418).l
	rts

; Debug mode: keys 1-9, 0 (raw $01-$0A, in keyboard order) choose enemy 1-10 (Igor .. Merkeva)
; and win the current fight the way Tiertex's Del key does. The enemy number ($42E) is left
; alone until the game moves on (next_enemy), so the HUD keeps showing the current fighter
; and nothing reads a table with a negative index. (Tiertex's unfinished select: unref_18fc.)
debug_enemy_select:
	movem.l	d0/a1,-(a7)
	moveq	#1,d0
.k:	tst.b	(a0,d0.w)
	bne.b	.hit
	addq.w	#1,d0
	cmp.w	#$0a,d0
	bls.b	.k
	bra.b	.out
.hit:	move.w	d0,-(a7)
.rel:	bsr.w	wait_vbl			; one choice per press: wait for the release
	move.w	(a7),d0
	tst.b	(a0,d0.w)
	bne.b	.rel
	move.w	(a7)+,d0
	subq.w	#1,d0				; key 1 -> enemy 0
	move.w	d0,debug_target
	move.w	#1,($436).l			; as Del: the enemy needs one more knockdown ...
	lea	(D_002226).l,a1
	ifnd	TICKS
	move.w	#$1e,$42(a1)			; ... and gets it
	move.w	#$1e,$90(a1)
	else
	move.w	(tm_down).l,$42(a1)		; ... and gets it (ticks: this timing's)
	move.w	(tm_down).l,$90(a1)
	endc
.out:	movem.l	(a7)+,d0/a1
	rts

; Fight won, in place of "addq.w #1,($42e).l" at $8C0: next enemy, or the debug choice.
; (Content: first the story page of the enemy just beaten; after Merkeva's, the ending.)
next_enemy:
	ifd	CONTENT
	jsr	(next_versus).l			; (versus: no return, versus.i)
	tst.w	(game_mode).l			; (gauntlet: no story pages)
	bne.b	.story
	move.w	($42e).l,d0
	moveq	#0,d1				; the next fight loads behind the page ...
	ifnd	AV
	cmpi.w	#9,d0
	bne.b	.page
	moveq	#1,d1				; ... except after Merkeva: held here, then the ending
	endc					; (the remaster: his page kept while the end screen's
.page:	jsr	(show_defeat).l			; picture loads: talk.i ending_go, endscr.i)
	cmpi.w	#9,d0
	bne.b	.story
	ifd	AV
	moveq	#11,d0
	jsr	(ending_go).l
	else
	moveq	#10,d0
	jsr	(show_defeat).l
	endc
.story:
	endc
	move.w	debug_target(pc),d0		; (d0 is reloaded by the next instruction)
	bmi.b	.inc
	move.w	d0,($42e).l
	move.w	#-1,debug_target
	rts
.inc:	addq.w	#1,($42e).l
	rts

debug_target:	dc.w	-1

; P: pause until P is pressed again; Esc quits. Music stops, the screen is dimmed. The remaster (user
; 2026-11-26): H switches the dim off and on (hkm.s pause_view, in Tiertex's F9 / F10 pause's room: that
; pause retired), and the buttons' presses in the pause are forgotten at its end (pv_resume).
pause_game:
	movem.l	d0-d2/a0-a2,-(a7)
	lea	(D_0013de).l,a2
	bsr.w	wait_p_released
	move.w	(music_playing).l,-(a7)
	clr.w	(music_playing).l		; music_vbl skips the replayer
	ifnd	ST
	move.w	($dff002).l,d2
	and.w	#$000f,d2			; audio channels that were playing
	move.w	#$000f,($dff096).l
	else					; (the ST: the YM held silent, atari/src/st_ym.i; the same 18 bytes)
	moveq	#0,d2
	jsr	(ST_PAUSE).l
	dcb.w	5,$4e71
	endc
	movea.l	($440).l,a0			; current palette (ST format, 0-7 per gun)
	lea	pause_palette(pc),a1
	moveq	#16-1,d0
.dim:	move.w	(a0)+,d1
	lsr.w	#1,d1
	and.w	#$0333,d1			; half brightness
	move.w	d1,(a1)+
	dbf	d0,.dim
	ifd	AV
	st	(sky_dim).l			; (sky.i: the sky's colours too)
	endc
	pea	pause_palette(pc)
	move.l	(a7)+,($444).l			; irq_level3 loads it at the next VBL
.wait:
	ifnd	AV
	bsr.w	wait_vbl
	else
	jsr	(pause_view).w			; (H: the dim off / on; then the frame's wait)
	endc
	tst.b	KEY_ESC(a2)
	bne.w	esc_to_title			; (stack is reset there)
	tst.b	KEY_P(a2)
	beq.b	.wait
	ifnd	AV
	bsr.w	wait_p_released
	else
	jsr	(pv_resume).w			; (the presses forgotten; P let go)
	endc
	move.l	($440).l,($444).l		; normal palette back
	ifd	AV
	sf	(sky_dim).l
	endc
	or.w	#$8000,d2
	ifnd	ST
	move.w	d2,($dff096).l			; audio DMA back on
	else
	jsr	(ST_PAUSE).l			; (the ST: the YM let go)
	endc
	move.w	(a7)+,(music_playing).l
	movem.l	(a7)+,d0-d2/a0-a2
	rts

wait_p_released:
.w:	bsr.w	wait_vbl
	tst.b	KEY_P(a2)
	bne.b	.w
	rts

; Esc: fade out with the game's own fade, stop the music, back to the title
; (same entry the game uses after a game over, which re-initialises a new game).
esc_to_title:
	jsr	(L_001ca8).l
	jsr	(music_stop).l
	lea	($7f8).w,a7
	ifd	AV
	jsr	(ovl_text).l			; (the menus' texts back: ovl.i)
	endc
	jmp	(L_00085c).l

pause_palette:	dcb.w	16,0


; ---- Keyboard control (alternative to the joystick, merged into the same input) ------------
; Called from the joystick reader L_002146 in place of its "or.w d1,($402).l" (port 1 fire).
; Player 1 = joystick port 2 OR keyboard (cursor keys, Right Alt = fire). Bits in $400:
; 0 right, 1 left, 2 down, 3 up, 4 fire - the same bits the joystick decoder produces.
; The game compares the input as whole values, so second fire (Right Shift) is kept apart
; in p1_fire2 for future use. Options (for a future options screen):
;   opt_keyboard: keyboard control on (default on)
;   opt_port1:    a joystick in port 1 also controls player 1 (default off: the mouse is
;                 usually there, and its counters would read as random directions)
input_merge:
	or.w	d1,($402).l			; the replaced instruction
	movem.l	d0-d1/a0-a1,-(a7)
	moveq	#0,d0
	tst.b	(opt_keyboard).l
	beq.b	.nokbd
	lea	keys_p1(pc),a1
	bsr.b	read_keys			; d0 = bits from the keyboard
.nokbd:	tst.b	(opt_port1).l
	beq.b	.noport1
	or.w	($402).l,d0			; port 1 joystick + fire
.noport1:
	move.w	d0,d1				; opposite directions cancel (a stick cannot
	and.w	#3,d1				; give both; keys can)
	cmp.w	#3,d1
	bne.b	.lr
	and.w	#~3,d0
.lr:	move.w	d0,d1
	and.w	#12,d1
	cmp.w	#12,d1
	bne.b	.ud
	and.w	#~12,d0
.ud:	or.w	d0,($400).l
	ifnd	AV
	tst.b	fire_lock			; fire held since the pre-fight screen appeared:
	beq.b	.free				; ignored until released (no punch at fight start)
	btst	#4,($401).l
	bne.b	.mask
	sf	fire_lock
	bra.b	.free
.mask:	bclr	#4,($401).l
.free:
	endc
	moveq	#0,d1				; second fire, kept apart
	tst.b	(opt_keyboard).l
	beq.b	.f2
	lea	(D_0013de).l,a0
	tst.b	KEY_RSHIFT(a0)
	sne	d1
.f2:	move.b	d1,p1_fire2
	ifd	AV
; The remaster (2026-11-26): the lock let go only once both buttons are up (fire_vbl forgets the second's
; presses meanwhile too): a second button held through a pause, FIGHT! or a round's reset kicked as
; soon as fire 1 was up (2 buttons). d1 = Right Shift.
	tst.b	fire_lock
	beq.b	.free
	bclr	#4,($401).l			; fire 1 masked (ne: it was held, still locked)
	bne.b	.free
	ifnd	ST
	btst	#6,($dff016).l			; POTINP DATRY: the stick's second button (active low;
	seq	d0				; POTGO: fire_vbl)
	else
	btst	#6,(ST_JOY1).l			; (the ST: an STE's pad's B, as in fire_vbl)
	sne	d0
	endc
	or.b	d0,d1
	bne.b	.free
	sf	fire_lock			; both up: let go
.free:
	endc
	movem.l	(a7)+,d0-d1/a0-a1
	rts

; a1 -> table of {key code.b, bit.b}, ended by $ff. Returns d0 with the bits of held keys.
read_keys:
	lea	(D_0013de).l,a0
.next:	moveq	#0,d1
	move.b	(a1)+,d1
	cmp.b	#$ff,d1
	beq.b	.end
	tst.b	(a0,d1.w)
	beq.b	.up
	move.b	(a1),d1
	bset	d1,d0
.up:	addq.l	#1,a1
	bra.b	.next
.end:	rts

KEY_RSHIFT	equ	$61
keys_p1:	dc.b	$4e,0, $4f,1, $4d,2, $4c,3	; cursor right, left, down, up
		dc.b	$65,4				; Right Alt: fire
		dc.b	$ff
keys_p2:	dc.b	$22,0, $20,1, $21,2, $11,3	; for a future 2-player mode: D, A, S, W
		dc.b	$64,4				; Left Alt: fire
		dc.b	$ff
opt_keyboard:	dc.b	1
opt_port1:	dc.b	0
p1_fire2:	dc.b	0
	even


; ---- Kwon's fire: no lost taps (content: strength by hold) ----------------------------------
; The fight reads the joystick once per pass (5 frames), and L_002eba turns fire into an event
; on its release; a tap pressed and released between two reads was never seen. fire_vbl follows
; the button every frame (its press and release moments, and how many frames it is held).
; fire_input is Kwon's input each pass (in place of "move.w ($400).l,$6(a6) / bsr.w L_002eba",
; a6 = Kwon). Plus: a press the pass read missed (a whole tap between reads) becomes the release
; L_002eba expects (a quick tap: +$A = 2). Content: the attack's strength is how long fire is
; held, as on a pressure pad: released before FIRE_MEDIUM frames light (1 damage), before
; FIRE_STRONG medium (2); held FIRE_STRONG frames, the strong attack (3) goes off by itself and
; that press is spent (the release is ignored). In a jump a press still held goes off when the
; jump is about to end (fire_deadline), at the strength held so far. A decision falling on a pass
; where fire is masked after an attack (+$36) waits for the next pass. Damage = +$A + 1
; (L_0038d4). Content: both fire buttons, each its own strength (CONTROLS, opt_buttons).
; Presses made before the fight (pre-fight screen: fire_lock; prefight_wait) are forgotten.
FIRE_MEDIUM	equ	8			; frames held: light below, medium from here
FIRE_STRONG	equ	16			; ... strong, and fired without waiting for the release
FIRE_TAP_STRONG	equ	5			; GAMEPLAY TIERTEX, the original's: released within a pass
FIRE_TAP_MEDIUM	equ	10			; (5 frames) strong, within two medium, later light

fire_vbl:
	ifd	SLOTS
	jsr	(ai_vbl).l			; the AI's button (ai.i), whatever the player's lock
	jsr	(p2_vbl).l			; versus: player 2's buttons (versus.i)
	endc
	tst.b	fire_lock			; fire held since the pre-fight screen: ignored,
	bne.w	.reset				; and nothing remembered
	movem.l	d0/a0,-(a7)
	ifd	AV
	tst.b	(demo_on).l			; the attract's demo fight: slot 1's AI's button
	beq.b	.st				; (demo.i)
	jsr	(DM_VBL).l
	bra.b	.k1
.st:
	endc
	ifnd	ST
	btst	#7,($bfe001).l			; port 2 fire (active low)
	seq	d0
	else					; (the ST: port 1's button, the keyboard's processor's report)
	btst	#7,(ST_JOY1).l
	sne	d0
	endc
	tst.b	(opt_keyboard).l
	beq.b	.k1
	tst.b	(D_0013de+$65).l		; Right Alt (keyboard fire)
	beq.b	.k1
	st	d0
.k1:	lea	fire_frames(pc),a0
	bsr.w	fire_track
	ifd	CONTENT
	ifnd	ST
	move.w	#$c000,($dff034).l		; POTGO: port 2's pin 9 an input, pulled up
	btst	#6,($dff016).l			; POTINP DATRY: its second button (active low)
	seq	d0
	else					; (the ST's joystick has one button; an STE's joypad's B: bit 6, the
	btst	#6,(ST_JOY1).l			; kernel's jag_read; the same 18 bytes)
	sne	d0
	dcb.w	4,$4e71
	endc
	tst.b	(opt_keyboard).l
	beq.b	.k2
	tst.b	(D_0013de+KEY_RSHIFT).l		; Right Shift (keyboard second fire)
	beq.b	.k2
	st	d0
.k2:	lea	fire2_frames(pc),a0
	bsr.w	fire_track
	ifnd	AV
	tst.w	(opt_buttons).l			; 2 buttons both down: neither attacks (both
	else					; spent until released; kept for a two-button
	jsr	(pad_both1).l			; move; the remaster: not in Brutus's stomp's hold:
	endc					; fight_res.i)
	beq.b	.one
	tst.b	fire_down			; move)
	beq.b	.one
	tst.b	fire2_down
	beq.b	.one
	st	fire_done
	st	fire2_done
	sf	fire_pend
	sf	fire2_pend
	sf	fire_release
	sf	fire2_release
.one:
	endc
	movem.l	(a7)+,d0/a0
	rts
.reset:	sf	fire_down
	ifd	CONTENT
	sf	fire2_down
	endc
fire_forget:					; (also from prefight_wait)
	sf	fire_press
	sf	fire_release
	sf	fire_done
	ifd	CONTENT
	sf	fire_pend
	sf	fire2_press
	sf	fire2_release
	sf	fire2_done
	sf	fire2_pend
	endc
	rts

; a0 = a button's state (as fire_frames: frames held.w, down, press, release, done), d0.b = held:
; its press and release moments, and how many frames it is held.
fire_track:
	tst.b	d0
	beq.b	.up
	tst.b	2(a0)
	bne.b	.held
	st	2(a0)				; pressed
	st	3(a0)
	clr.w	(a0)
.held:	addq.w	#1,(a0)
	rts
.up:	tst.b	2(a0)
	beq.b	.r
	sf	2(a0)				; released
	st	4(a0)
.r:	rts

fire_input:
	ifd	AV
	tst.b	(demo_on).l			; the attract's demo fight: slot 1's AI (demo.i)
	beq.b	.pl
	jmp	(DM_P1).l
.pl:
	endc
	move.w	($400).l,$6(a6)			; the replaced instruction
	ifnd	CONTENT
	tst.b	fire_press
	beq.b	.go
	btst	#4,$7(a6)			; held now: this read sees it
	bne.b	.go
	tst.w	$c(a6)				; its press was seen: the release counts as ever
	bne.b	.go
	move.w	#1,$c(a6)			; a whole tap since the last read: pressed ...
	move.w	#2,$a(a6)			; ... (a quick one) and now released
.go:	sf	fire_press
	sf	fire_release
	jmp	(L_002eba).l			; (it returns to the fight loop)
	else
; Content: fire as an event, at a strength (fire_decide). CONTROLS (opt_buttons): 1 button, the
; stick picks the attack as always; 2 buttons, fire 1 punches (crouching with down; nothing in
; the air: no jump punch frames yet), fire 2 kicks (the high kick, back: the spin kick, down: the
; sweeps; in the air the jump attacks, by the stick). The work is either slot's (versus.i pad_input,
; also player 2's).
	movem.l	d5/a1,-(a7)
	lea	fire_frames(pc),a1
	move.w	(opt_buttons).l,d5
	jsr	(pad_input).l
	movem.l	(a7)+,d5/a1
	rts

; a0 = a button's state, a6 = Kwon, d4 = fire_state: d0 = the strength of an attack decided now
; (0 light, 1 medium, 2 strong), or -1. Released: by how long it was held; held FIRE_STRONG
; frames: strong, and that press is spent; held when a jump is about to end (fire_deadline): at
; the strength so far. Tiertex's gameplay: the original's policy, the quicker the tap the stronger
; (FIRE_TAP_*: +$A counted down a pass at a time while held), and a hold never fires by itself
; (only its release, or the jump's deadline). Enhanced gameplay: decided only when Kwon can act (d4 = 0): while he is
; busy with his own move a hold keeps counting, and a release waits (6(a0), the strength + 1)
; for the input buffer's time (tm_buf updates, 7(a0): an attack tapped early in a long move is
; dropped, so tapping on does not chain them); hit, falling, lying or celebrating (d4 = 2),
; what waited is forgotten.
fire_decide:
	moveq	#-1,d0
	tst.b	6(a0)				; a waiting release: its time runs out
	beq.b	.age
	subq.b	#1,7(a0)
	bne.b	.age
	sf	6(a0)
.age:	cmp.w	#2,d4
	ifnd	AV
	bne.b	.np
	sf	6(a0)
	else
	bcs.b	.np
	sf	6(a0)
	cmp.w	#3,d4				; his own move taking his control (fire_state): a press
	bne.b	.np				; held through it is spent too, until let go (user 2026-10-31:
	tst.b	2(a0)				; no low punch at once after her lasso's pull: reflexes)
	beq.b	.np
	st	5(a0)
	endc
.np:	tst.b	d4
	bne.b	.wait
	tst.b	6(a0)				; free: a release that waited
	beq.b	.wait
	moveq	#0,d0
	move.b	6(a0),d0
	subq.w	#1,d0
	sf	6(a0)
	bra.w	.clr
.wait:	tst.b	5(a0)				; strong attack done: until this press ends
	beq.b	.free
	tst.b	2(a0)
	bne.w	.clr
	sf	5(a0)
	bra.w	.clr
.free:	move.w	(a0),d1
	tst.b	4(a0)				; released since the last read: light / medium
	bne.b	.rel
	tst.b	2(a0)
	beq.b	.clr
	tst.b	d4				; (busy: the hold goes on counting)
	bne.b	.clr
	tst.w	(opt_gameplay).l		; (Tiertex's: a hold waits for its release)
	beq.b	.dl
	cmp.w	#FIRE_STRONG,d1			; held: strong once the deadline is reached
	bcc.b	.strng
.dl:	bsr.w	fire_deadline
	beq.b	.clr
	st	5(a0)
	bra.b	.rel
.strng:	st	5(a0)
	moveq	#2,d0
	bra.b	.clr
.rel:	tst.w	(opt_gameplay).l
	beq.b	.tap
	moveq	#0,d0
	cmp.w	#FIRE_MEDIUM,d1
	bcs.b	.got
	moveq	#1,d0
	cmp.w	#FIRE_STRONG,d1
	bcs.b	.got
	moveq	#2,d0
	bra.b	.got
.tap:	moveq	#2,d0				; Tiertex's: a quick tap the strongest
	cmp.w	#FIRE_TAP_STRONG,d1
	bcs.b	.got
	moveq	#1,d0
	cmp.w	#FIRE_TAP_MEDIUM,d1
	bcs.b	.got
	moveq	#0,d0
.got:	tst.b	d4				; busy: it waits
	beq.b	.clr
	ifd	AV
	bsr.b	fire_kept
	endc
	addq.b	#1,d0
	move.b	d0,6(a0)
	move.b	(tm_buf+1).l,7(a0)
	addq.b	#1,7(a0)			; (counted down from the next update)
	moveq	#-1,d0
.clr:	sf	3(a0)
	sf	4(a0)
	rts

	ifd	AV
; fire_decide, a0 a button's record, d0 its strength: a light release kept for later, counted (fire_waits:
; fire 1's, slot 1's or slot 2's, versus player 2's or the AI's; franz.i fz_update: three punches quickly, the splash at once)
fire_kept:
	tst.b	d0				; (a light one only, d0 its strength: user 2026-11-03,
	bne.b	.x				; three hard snaps made a splash)
	move.l	a1,-(a7)
	lea	fire_waits(pc),a1
	cmpa.l	#fire_frames,a0
	beq.b	.c
	addq.l	#1,a1
	cmpa.l	#p2_frames,a0
	beq.b	.c
	cmpa.l	#ai_rec,a0			; (or the AI's: ai.i ai_input)
	bne.b	.r
.c:	addq.b	#1,(a1)
.r:	movea.l	(a7)+,a1
.x:	rts
fire_waits:	dc.b	0,0
	endc

; a6 = Kwon: d4 = 0 if he can act on fire now, 1 busy with his own move (on the floor: a move, its
; recovery; in a jump: its attack used), 2 hit, falling, lying or celebrating (the remaster: or his
; control taken, spec.i fs_held: dazed; user 2026-10-31: a press then is forgotten, not done after; the
; stick still counts, a charge), 3 (the remaster) his own move taking it (spec.i fs_own: latching,
; lassoing): forgotten too, and a press held through it spent until let go (user: hers, not the dazed
; one's). Tiertex's gameplay: always 0 (as before).
fire_state:
	moveq	#0,d4
	tst.w	(opt_gameplay).l
	beq.b	.r
	moveq	#2,d4
	move.w	$3e(a6),d2
	or.w	$3c(a6),d2
	or.w	$40(a6),d2
	or.w	$42(a6),d2
	bne.b	.r
	ifd	AV
	moveq	#3,d4
	jsr	(fs_own).l			; (his own latch, her lasso: a held press spent)
	bne.b	.r
	moveq	#2,d4
	jsr	(fs_held).l
	bne.b	.r
	endc
	moveq	#1,d4
	bsr.b	in_air
	beq.b	.floor
	tst.w	$34(a6)
	bne.b	.r
	tst.w	$2a(a6)
	bne.b	.r
	moveq	#0,d4
	rts
.floor:	tst.w	$20(a6)
	bne.b	.r
	tst.w	$1e(a6)
	bne.b	.r
	moveq	#0,d4
.r:	rts

; a6: ne if a press still held must go off now, in a jump. Enhanced gameplay (opt_gameplay): the
; jump's attack not yet gone off, and its landing (+$10, engine.i en_landing) within 2 passes;
; Tiertex's: the jump's last rising pass (the only ones that took a jump attack).
fire_deadline:
	tst.w	(opt_gameplay).l
	beq.b	.tiertex
	bsr.b	in_air
	beq.b	.no
	tst.w	$34(a6)
	bne.b	.no
	move.w	$10(a6),d2
	cmp.w	(tm_2).l,d2
	bhi.b	.no
	moveq	#1,d2
	rts
.tiertex:
	cmpi.w	#1,$1a(a6)
	bne.b	.no
	moveq	#1,d2
	rts
.no:	moveq	#0,d2
	rts

in_air:						; a6: ne if in a jump
	tst.w	$1a(a6)
	bne.b	.r
	cmpi.w	#$bc,$2(a6)
.r:	rts
	endc

fire_frames:	dc.w	0			; fire 1: frames held, down, press, release, done,
fire_down:	dc.b	0			; pending (content: a strength + 1 waiting for Kwon)
fire_press:	dc.b	0
fire_release:	dc.b	0
fire_done:	dc.b	0
fire_pend:	dc.b	0,0
	ifd	CONTENT
fire2_frames:	dc.w	0			; fire 2 (the same)
fire2_down:	dc.b	0
fire2_press:	dc.b	0
fire2_release:	dc.b	0
fire2_done:	dc.b	0
fire2_pend:	dc.b	0,0
	endc
	even


; Fighters' reset (L_002f06: the start of every fight and of each round after a knockdown, in
; place of "lea D_002226(pc),a0 / move.w #$9f,d0"): presses remembered while the game was not
; reading the stick (the KNOCKDOWN banner) are forgotten, and fire held into the round is
; ignored until released, as after the pre-fight screen (user report: a punch at a round start).
round_reset:
	st	fire_lock
	bsr.w	fire_forget
	ifd	AV
	jsr	(fs_round).l			; nobody down (spec.i: Igor's throw, scissor)
	clr.l	(pad_lat).l			; no fire held, no direction latched (ctl.i)
	endc
	ifd	SLOTS
	jsr	(slot2_round).l			; slot 2 starts the round afresh (versus.i)
	endc
	lea	(D_002226).l,a0			; the replaced instructions
	move.w	#$9f,d0
	rts


; ---- Fire skips the pre-fight screen ---------------------------------------------------------
; The pre-fight screen (STRONG / TIRED / WEAK, the knockdowns needed) waits only for its jingle
; to end: "tst.w (music_playing).l / bne" at $1FDE; the fight's sheets are loaded before it.
; A fire press ends the jingle there, and the fight starts once fire is released, so that Kwon
; does not punch at once. Fire held from the title or the menu is ignored until released
; (fire_lock, in input_merge): it neither skips the screen nor punches when the fight begins.
prefight_shown:					; $1FC8, in place of "move.w #0,($68002).l"
	move.w	#PF_BG,($68002).l		; (the remaster's: blue, hkm.s PF_BG; user 2026-11-26)
	st	fire_lock
	ifd	AV
	st	(pf_todo).l			; (the fight's loads during it: pfload.i)
	sf	(pf_did).l
	endc
	rts

prefight_wait:					; $1FDE, in place of "tst.w (music_playing).l"
	ifd	AV
	jsr	(pf_load).l			; (its first pass: the fight's loads, pfload.i)
	endc
	movem.l	d0-d7/a0-a6,-(a7)
	jsr	(L_002146).l			; joystick (and keyboard) -> $400
	ifnd	CONTENT
	btst	#4,($401).l
	else
	jsr	(any_fire).l			; content: versus, either player's (versus.i)
	endc
	beq.b	.done
	ifnd	CONTENT
	jsr	(music_stop).l			; skip: the jingle ends ...
	else
	jsr	(prefight_skip).l		; skip: the jingle (and the text, talk.i) ends ...
	endc
.rel:	bsr.w	wait_vbl			; ... and the fight starts once fire is released
	jsr	(L_002146).l
	ifnd	CONTENT
	btst	#4,($401).l
	else
	jsr	(any_fire).l
	endc
	bne.b	.rel
.done:	bsr.w	fire_forget			; presses on this screen do not carry into the fight
	movem.l	(a7)+,d0-d7/a0-a6
	ifnd	CONTENT
	tst.w	(music_playing).l		; the replaced instruction (flags for its bne)
	else
	jsr	(prefight_more).l		; content: also while the text streams (talk.i)
	ifd	AV
	bne.b	.stay
	jsr	(pf_place).l			; (the loop's end: the fight's code into place, pfload.i)
.stay:
	endc
	endc
	rts

fire_lock:	dc.b	0
	even


; ---- One hit per attack (and, content: no pushing by a fighter on the floor) ----------------
; Measured (A500, Maria): an attack frame shown for several passes connected on consecutive
; passes (3 hits from one crouching punch: 47 -> 17 energy), because a hit marks the defender
; for one pass only; Kwon's hits were spaced by a 5-pass cooldown ($46E) the enemy's lacked.
; Now an attacker that has connected (hit_lock) cannot connect again until it shows a frame
; that is not an attack frame (2-5, $A, $E), or turns (a spinning kick may hit on both sides).
; A blocked repeat is a miss: the overlapping attacker steps back, as it did before.
; Content builds also skip the overlap check while either fighter is falling or lying (no hit is
; possible on those frames anyway), so a fighter on the floor no longer pushes the other away.
ATTACK_FRAMES	equ	(1<<2)|(1<<3)|(1<<4)|(1<<5)|(1<<$a)|(1<<$e)

; L_003598 (a6 attacker, a5 defender), in place of "tst.w $3e(a5) / bne.w L_001e2e".
	ifnd	AV				; (the remaster: never reached, BOXES: engine.i box_hits; tools_dead.py)
hit_entry:
	movem.l	d0-d1/a0,-(a7)
	bsr.b	hit_lock_of			; a0 -> the attacker's lock
	tst.w	(a0)
	beq.b	.down
	move.w	$4(a6),d0			; still attacking, same facing?
	move.l	#ATTACK_FRAMES,d1
	cmp.w	#32,d0
	bcc.b	.free
	btst	d0,d1
	beq.b	.free
	move.w	$8(a6),d0
	addq.w	#1,d0
	cmp.w	(a0),d0
	beq.b	.down
.free:	clr.w	(a0)
.down:	move.w	$3e(a5),d0			; the replaced test: the defender hit this pass
	ifd	CONTENT
	or.w	$3c(a5),d0			; either fighter falling or lying: nothing
	or.w	$40(a5),d0
	or.w	$3c(a6),d0
	or.w	$40(a6),d0
	endc
	movem.l	(a7)+,d0-d1/a0
	bne.b	.skip
	rts
.skip:	addq.l	#4,a7				; return from L_003598
	rts
	endc

; L_003676 (is the attacker's frame an attack that reaches the defender's frame?), in place of
; "clr.w d7 / lea D_00384a(pc),a0": an attacker that has already connected misses.
hit_check:
	bsr.b	hit_lock_of
	tst.w	(a0)
	bne.b	.miss
	clr.w	d7				; the replaced instructions
	lea	(D_00384a).l,a0
	rts
.miss:	addq.l	#4,a7				; return from L_003676 as its L_0037e4 does
	andi.w	#0,d0
	rts

; L_003640 (a hit registered), in place of "move.w $38(a6),d0 / subi.w #4,d0": lock the
; attacker, with its facing.
hit_mark:
	move.l	a0,-(a7)
	bsr.b	hit_lock_of
	move.w	$8(a6),(a0)
	addq.w	#1,(a0)
	movea.l	(a7)+,a0
	move.w	$38(a6),d0			; the replaced instructions
	subi.w	#4,d0
	rts

hit_lock_of:					; a6 = fighter: a0 -> its lock (0 = free, else facing + 1)
	lea	hit_lock(pc),a0
	cmpa.l	#D_002226,a6
	beq.b	.k
	addq.l	#2,a0
.k:	rts

hit_lock:	dc.w	0,0			; Kwon, enemy


; ---- Title cycle hooks -------------------------------------------------------------------
; In place of the title routine's first instruction, "tst.w (music_playing).l" (flags kept).
title_enter:
	ifd	AV
	jsr	(av_attract).l			; the title and the fx sheet back (memory.i)
	endc
	move.w	#-1,debug_target		; no pending debug jump into a new game
	ifd	CONTENT
	bsr.w	select_first_page		; content.i: the cycle's first page (credits, or the
						; scores for a name entry)
	endc
	tst.w	(music_playing).l
	rts

; Scores page scroll step, in place of "move.l #$4e002,($440).l" before its swap.
page_step:
	move.l	#$4e002,($440).l		; the replaced instruction
	movem.l	d0-d7/a0-a6,-(a7)
	jsr	(L_000d4c).l			; Tiertex's T-H-U-N-D-E check, as the title loop does
	ifd	CONTENT
	bsr.w	step_prompt			; content.i: blinking prompt
	endc
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; Scores page pause (from tick_hiscore).
page_pause:
	movem.l	d0-d7/a0-a6,-(a7)
	jsr	(L_000d4c).l			; T-H-U-N-D-E works on this page too
	ifd	CONTENT
	bsr.w	pause_prompt			; content.i: blinking prompt
	endc
	movem.l	(a7)+,d0-d7/a0-a6
	rts

	include	"pack.i"			; packed fighter frames
