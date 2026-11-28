; starter.i - the round's starter (the remaster; user 2026-11-04): every round begins with the fighters in
; their stance, FIGHT! over them (the pre-fight screen's red letters, doubled: build.py starter_file) and the
; call (content/starter.py: an assertive "Fight!", Paula's channel 0), then, a beat later (ST_BEAT: song 1's,
; 8 rows at its speed 3), the fight released with the tune from its start: its downbeat the first blow's.
; - Armed by wide.i: stage_show (a fight's first round: st_fight on) and round_wide (each round after it,
;   while st_fight); taken by the next swap (fixes.i swap_pace): the round's first frame is drawn then.
; - starter_swap: FIGHT! onto that frame, shown (the swap's own steps), the music stopped (the pre-fight
;   jingle, or the round before's tune), the call, ST_BEAT frames waited, song 1 started; the screens'
;   pointers put back, so that the swap that called it shows the same frame again: the next pass draws
;   afresh, without the word, with the fighters free.
; - The music: not at the fight's start any more (hkm.s $934), nor restarted by the fight loop (L_000940:
;   st_music) while a starter is armed.
; - The file (build.py STARTER_TRACK, loaded by wide.i wide_load with each fight: the attract covers the
;   sound reserve with its title): the sample's length, FIGHT!'s block, the sample.

ST_FILE		equ	SND_BASE		; (memory.i: the 12 KB reserved for sound)
ST_PIC		equ	ST_FILE+4
ST_W		equ	8			; FIGHT!: words, rows (build.py starter_file)
ST_H		equ	28
ST_SAMPLE	equ	ST_PIC+5*2*ST_W*ST_H
	ifd	ST
ST_DMT		equ	ST_SAMPLE		; the ST: the kernel's change tables here (atari/src/st_dirty.i), in the
ST_DMT_END	equ	FX_DIR			; call's and the blows' sounds' place (none in the ST's file: build.py
	endc					; starter_file), to the effects' (memory.i)
ST_TRACK	equ	149			; (build.py STARTER_TRACK)
ST_PER		equ	322			; Paula's period (content/starter.py: 11,015 Hz)
ST_BEAT		equ	28			; frames from the call to the release: a beat of song 1
						; (8 rows: 28 ticks at 50 a second, song 1's; the industrial
						; song's 8 rows of 4 ticks at 57.14 the same: ctl.i mt_tempo)
						; (the fights' version, song1.i: 8 rows of 3 and 4 ticks)
						; (8 rows at speed 3; to follow the tune when it changes)
ST_X		equ	96			; the word's block (px, a word's edge: centred), its top
ST_Y		equ	50

; wide.i stage_show, the fight's palette set: the first round's starter armed, in a fight; the sky on.
st_show:
	st	st_pending
	st	st_fight
	jmp	(sky_on).l

; wide.i round_wide, a round set up: in a fight (a later round), its starter armed.
st_round:
	tst.b	st_fight
	beq.b	.r
	st	st_pending
.r:	rts

; wide.i wide_off (the fight over, or left): no starter; the sky off.
st_off:
	ifd	ANIM
	clr.l	(sa_at).l			; (the remaster, stage_anim.i: no patch written once the stage's place is another's)
	endc
	sf	st_fight
	sf	st_pending
	sf	(ft_in).l			; (ctl.i)
	jmp	(sky_off).l

; wide.i wide_load, the fight's files in: the starter's.
starter_load:
	ifd	ANIM
	jsr	(sa_load).l			; (the remaster, stage_anim.i: the stage's animation, with extra RAM)
	endc
	movem.l	d0-d1/a0-a1,-(a7)
	lea	st_entry(pc),a0
	jsr	(disk_load).l
	movem.l	(a7)+,d0-d1/a0-a1
	rts

; hkm.s L_000940 (in place of "tst.w (music_playing).l"): the flags of that test, but "playing" while a
; starter is armed (its call first, the tune on its beat).
st_music:
	tst.b	st_pending
	bne.b	.r
	tst.b	(sx_hush).l			; (and none after a round's final blow, to its knockdown:
	bne.b	.r				; sfx.i sx_hush)
	tst.w	(music_playing).l
.r:	rts

; fixes.i swap_pace, first: an armed starter (above); the registers kept.
starter_swap:
	tst.b	st_pending
	beq.w	.r
	sf	st_pending
	movem.l	d0-d7/a0-a6,-(a7)
	bsr.w	st_draw				; FIGHT! onto the round's first frame ...
	move.l	($404).l,d0			; ... shown, as swap_screens_wait_vbl shows it
	move.l	($408).l,($404).l
	move.l	d0,($408).l
	ifnd	ST
	move.l	(cop_b).l,d1
	cmp.l	#$78000,d0
	bne.b	.c
	move.l	(cop_a).l,d1
.c:	move.l	d1,($dff080).l
	else					; (the ST: the front screen copied to its own, st_abi.i)
	jsr	(ST_SWAP).l
	endc
	move.l	($440).l,($444).l
	move.w	#1,($414).l
.w1:	tst.w	($414).l
	bne.b	.w1
	jsr	(music_stop).l			; (the jingle, or the round before's tune)
	bsr.w	st_sound
	move.l	(vbl_count).l,d0		; a beat ...
	add.l	#ST_BEAT,d0
.w2:	cmp.l	(vbl_count).l,d0
	bgt.b	.w2
	moveq	#4,d0				; ... then the tune from its start (the fights' version)
	jsr	(music_start).l
	move.w	#1,(music_loop).l
	move.l	($404).l,d0			; the pointers back: the coming swap shows this frame
	move.l	($408).l,($404).l		; again, the next pass draws into the other
	move.l	d0,($408).l
	jsr	(st_end).l			; (presses made meanwhile forgotten: ctl.i)
	movem.l	(a7)+,d0-d7/a0-a6
.r:	rts

; FIGHT!'s block (4 planes, then the mask) onto the back screen at ST_X, ST_Y: A the mask, B a plane, C / D the
; screen (D = AB + A'C).
st_draw:
	lea	(CHIPS).l,a0
	move.w	#$8440,$96(a0)
	jsr	(blit_wait).l
	move.l	#-1,$44(a0)
	move.w	#$0fca,$40(a0)
	move.w	#0,$42(a0)
	move.w	#0,$64(a0)			; A, B: the block's rows; C, D: the screen's
	move.w	#0,$62(a0)
	move.w	#40-2*ST_W,$60(a0)
	move.w	#40-2*ST_W,$66(a0)
	movea.l	($404).l,a1
	lea	ST_Y*40+ST_X/8(a1),a1
	lea	(ST_PIC).l,a2
	moveq	#4-1,d0
.pl:	move.l	#ST_PIC+4*2*ST_W*ST_H,$50(a0)	; (the mask)
	move.l	a2,$4c(a0)
	move.l	a1,$48(a0)
	move.l	a1,$54(a0)
	move.w	#ST_H<<6|ST_W,$58(a0)
	BLIT
	jsr	(blit_wait).l
	lea	2*ST_W*ST_H(a2),a2
	lea	$1f40(a1),a1
	dbf	d0,.pl
	move.w	#$440,$96(a0)
	rts

; The call on channel 0 (the music stopped): its sample once, then a silent word repeated (Paula takes a
; new start and length at each repeat: written once the first is under way).
st_sound:
	ifd	ST				; (the ST: no "Fight!" yet)
	rts
	endc
	lea	($dff000).l,a0
	move.w	#$0001,$96(a0)
	move.l	#ST_SAMPLE,$a0(a0)
	move.w	(ST_FILE).l,d0
	lsr.w	#1,d0
	move.w	d0,$a4(a0)
	move.w	#ST_PER,$a6(a0)
	move.w	#64,$a8(a0)
	move.w	#$8201,$96(a0)
	move.w	6(a0),d0			; two lines on (VHPOSR's line): its start taken
	lsr.w	#8,d0
	addq.b	#2,d0
.l:	move.w	6(a0),d1
	lsr.w	#8,d1
	cmp.b	d0,d1
	bne.b	.l
	move.l	#st_quiet,$a0(a0)
	move.w	#1,$a4(a0)
	rts

st_entry:	dc.l	ST_FILE,STARTER_LEN	; dest, length (build.py), track
		dc.w	ST_TRACK
st_quiet:	dc.w	0			; (the call's end: silence)
st_pending:	dc.b	0			; ne: a round's starter armed (wide.i)
st_fight:	dc.b	0			; ne: in a fight (its later rounds arm it too)
	even
