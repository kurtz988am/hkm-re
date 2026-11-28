; ctl.i - the remaster's fire controls (user 2026-11-06: a direction-based attack wanted its direction given
; well before fire, so back + fire walked him away first). While a player holds fire, left and right do
; not walk (engine.i en_dispatch: pad_walk; the input itself as it is, so back held still blocks: user),
; and the last of them pressed while it is held picks the attack when it goes off, if none is held then
; (pad_latch); a fresh press forgets it. Both human players (versus.i pad_input); the AI's input is its
; own. In the free area after the box tables (hkm.s): resident, none of the overlay's room.

; versus.i pad_input's start (in place of "andi.w #$f,$6(a6)"), a6 the fighter, a1 his buttons (fire 1,
; fire 2 at +8), d5 his CONTROLS buttons setting: fire held, no walk; its direction latched
pad_hold:
	andi.w	#$f,$6(a6)			; (the replaced instruction)
	movem.l	d0/a0,-(a7)
	bsr.b	pad_slot
	tst.b	3(a1)				; a fresh press: the last direction forgotten
	beq.b	.np
	sf	(a0)
.np:	move.b	2(a1),d0			; held (2 buttons: either)
	tst.w	d5
	beq.b	.one
	or.b	10(a1),d0
.one:	move.b	d0,2(a0)			; (pad_walk)
	beq.b	.r
	move.w	$6(a6),d0
	andi.w	#3,d0
	beq.b	.r
	move.b	d0,(a0)
.r:	movem.l	(a7)+,d0/a0
	rts

; (versus.i pad_input's attack: fight_res.i pad_press, then pad_latch: every press, either button)

; a6: no left or right in his input now: the one latched while fire was held; forgotten
pad_latch:
	movem.l	d1/a0,-(a7)
	bsr.b	pad_slot
	move.w	$6(a6),d1
	andi.w	#3,d1
	bne.b	.c
	move.b	(a0),d1
	or.w	d1,$6(a6)
.c:	sf	(a0)
	movem.l	(a7)+,d1/a0
	rts

; engine.i en_dispatch's walk: a6: ne if his player holds fire (no walk)
pad_walk:
	move.l	a0,-(a7)
	bsr.b	pad_slot
	tst.b	2(a0)
	movea.l	(a7)+,a0			; (movea keeps the flags)
	rts

pad_slot:					; a6: a0 -> his latched direction (+2: fire held)
	lea	pad_lat(pc),a0
	cmpa.l	#D_002226,a6
	beq.b	.r
	addq.l	#1,a0
.r:	rts
pad_lat:	dc.b	0,0,0,0			; slot 1's, 2's direction; slot 1's, 2's fire held
	even

; a6: ne if the computer plays him (story, gauntlet: slot 2; versus: neither; the attract's demo: slot 1's AI
; taken for a player's, no room): hkm.s en_sub, engine.i en_air (user 2026-11-13: no dead inputs, a player's)
pl_cpu:	cmpa.w	#D_002226,a6
	beq.b	.r
	cmpi.w	#GM_VERSUS,(game_mode).l
.r:	rts

; gameplay.i's clamp (in place of "move.w $8(a6),d0": his facing as his side, as the engine sets it each
; update), a6 a fighter: d0 his side, 1 if he is to the right of the other: his facing, but in Hans's
; throw (it keeps his facing, hans.i: user 2026-11-06; the clamp had him across the screen) by their x's
en_side:
	move.w	$8(a6),d0
	movem.l	d1/a0-a1,-(a7)
	lea	(slot_char).l,a0
	lea	(fs_state).l,a1
	cmpa.l	#D_002226,a6
	beq.b	.k
	addq.l	#2,a0
	lea	FS_SLEN(a1),a1
.k:	cmpi.w	#7,(a0)				; (CHAR_HANS_: hans_h.i)
	bne.b	.r
	tst.b	8(a1)				; (HN_THR)
	beq.b	.r
	lea	(D_002226).l,a1
	cmpa.l	a1,a6
	bne.b	.o
	lea	(D_002276).l,a1
.o:	move.w	$0(a6),d1
	cmp.w	$0(a1),d1
	beq.b	.r
	sgt	d0
	andi.w	#1,d0
.r:	movem.l	(a7)+,d1/a0-a1
	rts

; engine.i engine_fighter's start (a6 the fighter, a5 the other): ne if he takes no input this update: the
; other falling or lying (Tiertex's), or the round's starter still to come (starter.i st_pending: user
; 2026-11-06, a move pressed at a round's start showed under its FIGHT!)
en_noin:
	bsr.b	sx_free
	tst.b	(st_pending).l
	bne.b	.r
	tst.w	$3c(a5)
	bne.b	.r
	tst.w	$40(a5)
.r:	rts

; en_noin, a6 a fighter, each update: in no move nor jump attack, his own sound may play again (sx_once)
sx_free:
	movem.l	d0/a0,-(a7)
	move.w	$20(a6),d0
	or.w	$2a(a6),d0
	bne.b	.r
	lea	sx_mv(pc),a0
	cmpa.l	#D_002226,a6
	beq.b	.c
	addq.l	#1,a0
.c:	sf	(a0)
.r:	movem.l	(a7)+,d0/a0
	rts

; sfxload.i sx_frames, his own sound due (a0 the fighter, d2 his side): ne if not now: its wait running
; (sfx.i sx_cool), or one played in this move or jump attack already (user 2026-11-06: Kwon's kiai at each
; turn of his flying spin; anyone's); else eq, this move's marked (none: a run's strides, Sagan's)
sx_once:
	movem.l	d0/a1,-(a7)
	lea	(sx_cool).l,a1
	tst.b	(a1,d2.w)
	bne.b	.r
	lea	sx_mv(pc),a1
	move.w	$20(a0),d0
	or.w	$2a(a0),d0
	beq.b	.e
	tst.b	(a1,d2.w)
	bne.b	.r
	st	(a1,d2.w)
.e:	cmp.w	d0,d0
.r:	movem.l	(a7)+,d0/a1			; (movem keeps the flags)
	rts
sx_mv:		dc.b	0,0			; each side's own sound played in this move
	even

; pack.i stage_dy, d0 the stage's drawing offset (rows up; off a fight 0): in a fight (ft_in: from the round's start, wide.i
; round_wide, past the pre-fight screen, user: its text over a story's Igor's head; its first frame, under
; FIGHT!, too: hkm.s draws it at $918, before stage_show's st_fight) FT_RAISE more (user 2026-11-06: the new stages' deep
; pavements had them near the bottom; the shadows, sparks, thrown things, chain and cloud with them)
FT_RAISE	equ	8			; rows up
FT_DOWN		equ	6			; the downed picture: that much of it undone (dn_raise)
ft_raise:
	tst.b	(ft_in).l
	beq.b	.o
	add.w	#FT_RAISE,d0
	rts
.o:	moveq	#0,d0				; off a fight (the pre-fight and win screens): none, nor
	rts					; the stage's (user 2026-11-08: Amsterdam's 9 up there)

; pack.i draw_frame_new, a fighter's place set (bob_y): the downed picture (8) FT_DOWN rows lower than the
; others' raise (user 2026-11-06: raised, it lay on the far pavement)
ft_in:		dc.b	0			; ne: in a fight (wide.i round_wide; starter.i st_off)
	even
dn_raise:
	tst.b	(ft_in).l
	beq.b	.r
	cmpi.w	#8,$4(a6)
	bne.b	.r
	addq.w	#FT_DOWN,(bob_y).l
.r:	rts

; (st_end: sh_res.i, the content area's end: room for the packed files' table, 2026-11-12)

; ---- the tune's tempo (user 2026-11-06: the fights' tune a little faster, not as fast as the original) ----
; The replayer's tick (hkm.s music_tick) by CIA-B's timer B (timer A: trace.i's), its rate by the song,
; not the VBL's 50 a second: the timer's interrupt (level 6, irq6_av) requests a copper one (level 3,
; irq3_av), which ticks: the VBL's level, so neither cuts into the other (the sounds' code, sfx.i, as
; before); the VBL keeps the rest (sx_vbl, its handover). Not in TRACE builds (the VBL's tick).
MT_NORM		equ	14188			; E-clock ticks (709,379 a second) a tick: 50 a second
						; (song 4, the fights': its header's, bytes 18-19: song 1's 14,188,
						; 50 a second again, user 2026-11-13; the rock tune's the same,
						; rows of 7 ticks; the industrial song's was 12,414, 57.14, rows
						; of 4: a beat of 28 frames each; fight_variation.py game_header)

; song1.i mt_song, d0 the song: its tick's rate; the first time, the interrupts in place
mt_tempo:
	ifnd	TRACE
	ifnd	ST				; (the ST: no tune yet; its tick will be an MFP timer's)
	movem.l	d0-d1,-(a7)
	tst.b	mt_cia
	bne.b	.s
	st	mt_cia
	move.l	#irq6_av,($78).l
	move.l	#irq3_av,($6c).l		; (level 3 first here: hkm.s irq_level3 for the VBL)
	move.b	#$7f,($bfdd00).l		; CIA-B: none of its interrupts, the pending read
	tst.b	($bfdd00).l
	move.w	#$a010,($dff09a).l		; INTENA: EXTER (level 6), COPER (level 3)
.s:	move.w	#MT_NORM,d1
	cmpi.w	#4,d0
	bne.b	.p
	move.w	(song_hkmone+18).l,d1		; (song 4: the song in song 1's place, pfload.i mt_pick)
.p:	move.b	#0,($bfdf00).l			; timer B stopped, its period, started (continuous,
	move.b	d1,($bfd600).l			; reloaded)
	lsr.w	#8,d1
	move.b	d1,($bfd700).l
	move.b	#$11,($bfdf00).l
	move.b	#$82,($bfdd00).l		; its interrupt on
	movem.l	(a7)+,d0-d1
	endc
	endc
	rts

	ifnd	TRACE
; level 6 (CIA-B's timer B): the tick asked for at level 3
irq6_av:
	tst.b	($bfdd00).l			; (read: acknowledged)
	move.w	#$8010,($dff09c).l		; COPER: irq3_av
	move.w	#$2000,($dff09c).l		; (EXTER done)
	rte

; level 3: COPER, the tune's tick (irq6_av); else the VBL's (hkm.s irq_level3; its addresses Tiertex's)
irq3_av:
	btst	#4,($dff01f).l
	bne.b	.t
	jmp	(irq_level3).l
.t:	move.w	#$10,($dff09c).l
	movem.l	d0-d7/a0-a6,-(a7)
	tst.w	(music_playing).l
	beq.b	.x
	jsr	(music_tick).l
.x:	movem.l	(a7)+,d0-d7/a0-a6
	rte
	endc
mt_cia:		dc.b	0			; ne: the timer's interrupts in place
	even
