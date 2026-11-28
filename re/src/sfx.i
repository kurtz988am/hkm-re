; sfx.i - the remaster's sound effects (user 2026-11-05; content/sounds.py, assets/sound/sx_*.raw): a sound
; takes one of Paula's channels from the music for its length (docs/memory_plan.md, Sound): the impacts
; channel 2 (song 1's drums), the voices channel 1 (its lead; build.py VOICE_CH: on 0, the funbass, the mix
; was worse, user 2026-11-13). While a sound holds a channel, its replayer state's DMA bit (+$14) is
; 0 and its register writes go to sx_regs (song1.i mt_cell, sx_tick), so the replayer neither restarts nor
; retunes it; sx_vbl hands it back after the sound, its note resumed (2026-11-13: silent till the next before).
; - Where: in the sound reserve after the starter's FIGHT! (8.3 kHz; build.py starter_file: loaded with it,
;   SX_AT and the lengths its defines). "Knockdown!" (11 kHz, 7,048 bytes here, in song 1's freed place, over
;   song 3's start on channel 3; assets/sound/sx_knockdown.raw) gone, user 2026-11-14: it did not blend with
;   the tune, its bytes the code's room.
; - When: a hit (damage.i push_do: the strong blow's heavy, the others one hit; Tiertex's gameplay: the hit),
;   a block (blocks.i bk_pop), a fall (wide.i: a fighter newly on his back, the knockdown's thud).
SX_HIT		equ	0			; sounds: sx_tab's entries
SX_HEAVY	equ	1
SX_BLOCK	equ	2
SX_FALL		equ	3
SX_SWING	equ	4			; (samples.i, as each fight's: sfxload.i)
SX_GROAN	equ	5			; each fight's (sfxload.i): side 1's groan, side 2's,
SX_OWN		equ	7			; then side 1's own sounds, side 2's (SX_OWN_N each:
SX_OWN_N	equ	3			; content/sounds.py OWN's order)
SX_SHATTER	equ	2			; a bottle's: Franz's own third (sounds.py OWN; sx_hit)
SX_COOL		equ	50			; frames before a side's own sound again (sfxload.i)
SX_FILE		equ	ST_FILE+SX_AT		; (starter.i ST_FILE: the starter's file, the sounds after it)

; A sound's priority (user 2026-11-05: the hits are the player's cues, not to be cut short by a swing or a
; fall): on a channel still sounding, one of a lower priority is not played. 3 the blows' cues (a hit, a
; block, a bottle, Franz's splash, Merkeva's boom) and the groans (user: to be heard), 2 a fall, the other
; voices, Merkeva's launch, 1 the swing.
sx_entry	macro				; start, length (bytes), period, channel, priority
	dc.l	\1
	dc.w	\2/2,\3,(\5<<8)|\4,(\2*50*\3)/3546895+2	; (words; frames held: its length, 2 more)
	endm
sx_tab:	sx_entry	SX_FILE,SX_HIT_LEN,428,2,3
	sx_entry	SX_FILE+SX_HIT_LEN,SX_HEAVY_LEN,428,2,3
	sx_entry	SX_FILE+SX_HIT_LEN+SX_HEAVY_LEN,SX_BLOCK_LEN,428,2,3
	sx_entry	SX_FILE+SX_HIT_LEN+SX_HEAVY_LEN+SX_BLOCK_LEN,SX_FALL_LEN,428,2,2
	sx_entry	s_swing,SX_SWING_LEN,428,2,1
	dcb.b	(2+2*SX_OWN_N)*12,0		; (each fight's: sfxload.i snd_load)

; d0 = the sound: on its channel at once (main code, not the VBL's).
sx_play:
	tst.b	(demo_on).l			; (the attract's demo fight: silent, demo.i)
	bne.b	.q
	movem.l	d0-d2/a0-a2,-(a7)
	cmp.w	#SX_OWN+2*SX_OWN_N,d0		; (none past the table)
	bcc.w	.r
	mulu.w	#12,d0
	lea	sx_tab(pc),a0
	adda.w	d0,a0
	tst.w	4(a0)				; (none: each fight's not loaded)
	beq.w	.r
	moveq	#0,d1
	move.b	9(a0),d1			; the channel
	move.w	d1,d0				; (still sounding something more important: not now)
	add.w	d0,d0
	lea	sx_left(pc),a1
	tst.w	(a1,d0.w)
	beq.b	.ok
	lea	sx_pri(pc),a1
	move.b	(a1,d1.w),d0
	cmp.b	8(a0),d0
	bhi.w	.r
.ok:	lea	sx_pri(pc),a1
	move.b	8(a0),(a1,d1.w)
	moveq	#64,d0
	bsr.b	sx_start
.r:	movem.l	(a7)+,d0-d2/a0-a2
.q:	rts

; a0 a sound's entry on channel d1 at volume d0 (sx_play; the groan's echo from the VBL, sfxload.i).
sx_start:
	ifd	ST				; (the ST, user 2026-11-18, the 520's memory: no sample in memory; the
	movem.l	d0-d2/a0-a1,-(a7)		; sound by its number on the YM, atari/src/st_ym.i; the channel
	lea	sx_left(pc),a1			; counted busy for its frames, for sx_play's priorities, but the
	move.w	d1,d2				; tune not held off it)
	add.w	d2,d2
	move.w	10(a0),(a1,d2.w)
	move.l	a0,d2
	sub.l	#sx_tab,d2
	divu.w	#12,d2
	cmpi.w	#YM_SFX_N,d2
	bcc.b	.x
	lea	(ym_s_sfx).l,a1
	move.b	(a1,d2.w),d2
	jsr	(ST_SFX).l
.x:	movem.l	(a7)+,d0-d2/a0-a1
	rts
	endc
	movem.l	d0-d3/a0-a2,-(a7)
	move.w	d0,d3
	moveq	#1,d2
	lsl.w	d1,d2				; its DMA bit
	move.w	d1,d0
	mulu.w	#$1a,d0
	lea	(D_0047e4).l,a1
	clr.w	$14(a1,d0.w)			; (its replayer state's: the music leaves it alone)
	lsl.w	#4,d1
	lea	(CHIPS+$a0).l,a2
	adda.w	d1,a2				; its registers
	lsr.w	#3,d1
	lea	sx_left(pc),a1
	move.w	10(a0),(a1,d1.w)
	move.w	d2,(CHIPS+$96).l		; off a moment ...
	ifd	ST				; (the ST: the YM's channel, atari/src/st_ym.i)
	move.w	d2,d0
	jsr	(ST_DMA).l
	endc
	bsr.b	sx_wait
	move.l	(a0),(a2)
	move.w	4(a0),4(a2)
	move.w	6(a0),6(a2)
	move.w	d3,8(a2)
	ori.w	#$8000,d2
	move.w	d2,(CHIPS+$96).l		; ... on: its start taken, then silence after it
	ifd	ST
	move.w	d2,d0
	jsr	(ST_DMA).l
	endc
	bsr.b	sx_wait
	move.l	#sx_quiet,(a2)
	move.w	#1,4(a2)
	movem.l	(a7)+,d0-d3/a0-a2
	rts
sx_wait:
	move.l	d0,-(a7)
	jsr	(music_dma_wait).l
	move.l	(a7)+,d0
	rts

; hkm.s music_vbl, in place of "tst.w (music_playing).l" (the registers saved): a channel's sound over,
; the channel back to the music, its note resumed (user 2026-11-13: the lead's long notes were silent after
; a voice till the next): Paula given the note's loop (its replayer state's: +$a, +$e; a one-shot's is a
; silent word), its period as slid (+$16) and its volume (+$12).
sx_vbl:
	lea	sx_left(pc),a0
	lea	(D_0047e4).l,a1			; each channel
	lea	(CHIPS+$a0).l,a2
	moveq	#1,d1
.c:	tst.w	(a0)
	beq.b	.n
	subq.w	#1,(a0)
	bne.b	.n
	move.w	d1,$14(a1)
	tst.w	(music_playing).l
	beq.b	.n
	move.l	$a(a1),(a2)
	move.w	$e(a1),4(a2)
	move.w	$16(a1),6(a2)
	move.w	$12(a1),8(a2)
.n:	addq.l	#2,a0
	lea	$1a(a1),a1
	lea	16(a2),a2
	add.w	d1,d1
	cmp.w	#16,d1
	bne.b	.c
	lea	sx_cool(pc),a0			; (each side's own sounds: sfxload.i)
	tst.b	(a0)
	beq.b	.k
	subq.b	#1,(a0)
.k:	tst.b	1(a0)
	beq.b	.k2
	subq.b	#1,1(a0)
.k2:	jsr	(sx_echo).l			; (the groan's echo: sfxload.i)
	tst.w	(music_playing).l
	rts

; hkm.s L_0043ac (a tick's effects), in place of "tst.w $18(a6) / beq.b L_0043ce": a held channel's writes
; to sx_regs.
sx_tick:
	tst.b	$15(a6)
	bne.b	.m
	lea	sx_regs,a5
.m:	tst.w	$18(a6)
	bne.b	.r
	move.l	#L_0043ce,(a7)
.r:	rts

; (the triggers' hooks: sfxload.i, by the pool: room)

sx_left:	dcb.w	4,0			; frames each channel is held still
sx_cool:	dc.b	0,0			; each side's own sounds' wait (frames)
sx_pri:		dc.b	0,0,0,0			; each channel's sound's priority
sx_hush:	dc.b	0			; ne: the round's final blow to the knockdown, no tune
	even
sx_regs:	dcb.b	16,0			; (a held channel's replayer writes)
sx_quiet:	dc.w	0			; (silence, looped after a sound)
