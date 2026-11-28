; st_ym.i - the game's sound on the YM2149 (user 2026-11-18: "Please carry on with the ST implementation"; the plan:
; the tunes on the YM, the sounds as noise and tone). The game's replayer and sounds run as on the Amiga, their
; Paula writes to the chips' stand-in (ST_CHIPS + $A0: each channel's 16 bytes: its place (long), length (words),
; period, volume); each channel's DMA switched on or off comes here (ST_DMA). Each frame (ym_frame, from st_frame)
; each channel is played on, as Paula would (its place by the period, its run's end: the registers' place and
; length again, a loop), and the four are turned into the YM's eleven registers by the instruments' tables
; (content/ym_arrange.py --tables: build/st/ym_inst.i; its previews make the same):
; - a channel's sample: the song's slot whose start is the nearest below its place (ST_SONG: the replayer's
;   pointers and its header's lengths, read when a note starts): its instrument; a sound comes by its number
;   (ST_SFX: sfx.i sx_start; no sample of the Amiga's is in memory on the ST);
; - a TONE: period * K / 256 the YM's tone period, its level the sample's own at its place (by 64 bytes) + the
;   instrument's gain + the channel's volume (ym_vol); a CHORD: K, K7, K12 by the frame (root, fifth, octave);
;   a DRUM (and every sound): a program a frame (tone period, noise period, level), on a voice of its own;
;- the voices: each channel's own (the song's map); a drum takes a voice for its rows (ym_drum: a tune's drum its
;   channel's own if free or its own drum's; else a voice with no note on it, the quietest; a sound's never taken
;   by a tune's drum, a sound taking a tune's drum's before a note's); a note struck on a voice ends another
;   channel's tune drum there (ym_start); a voice without a drum, its loudest tone. (User 2026-11-19, of the
;   previews: notes "vanish and reappear intermittently": the drums took the leads' voices between short notes,
;   the next note held off by them; content/ym_arrange.py render_regs the same.)

YC_ON		equ	0			; ne: the channel's DMA on
YC_INST		equ	1			; its instrument
YC_SFX		equ	2			; ne: a sound's
YC_VOICE	equ	3			; its voice in the song ($ff: none)
YC_OFF		equ	4			; its run's start from the sample's (bytes)
YC_POS		equ	8			; its place in the run (1/16 bytes)
YC_LEN		equ	12			; the run's length (1/16 bytes)
YC_SIZE		equ	16
YD_ROW		equ	0			; a voice's drum: its row (0: none)
YD_LEFT		equ	4			; rows left
YD_VOL		equ	6			; levels added
YD_CH		equ	8			; its channel
YD_SFX		equ	9			; ne: a sound's
YD_LAYER	equ	10			; ne: over the note struck with it (the song's ym_layer): that
						; note's tone, the drum's noise, the louder level
YD_NEW		equ	11			; ne: struck this frame (a note struck with it leaves it be)
YD_SIZE		equ	12
YM_AUD		equ	chips+$a0		; Paula's channels' stand-in (st_blit.i's block)
YM_STEP		equ	3546895*16/50		; a frame's bytes at period 1, in 1/16 bytes (/ the period)

; the YM silent, its ports output (bit 6: port A, the drive's lines; 7: port B, the printer's)
ym_init:
	movem.l	d0-d1,-(sp)
	moveq	#13,d0
.r:	move.b	d0,($ffff8800).w
	moveq	#0,d1
	cmpi.b	#7,d0				; (the port registers 14, 15 not touched)
	bne.s	.w
	moveq	#-1,d1
.w:	move.b	d1,($ffff8802).w
	dbf	d0,.r
	movem.l	(sp)+,d0-d1
	rts

; ST_DMA: d0 = a DMACON word (bit 15: on, else off; bits 0-3: the channels). On: each channel starts its sample
; from the place and length in its registers. All registers kept.
st_dma:	move.w	sr,-(sp)			; (not under ym_frame: the frame's interrupt held off; the MFP's
	ori.w	#$0500,sr			; not: the raster list's)
	movem.l	d0-d7/a0-a4,-(sp)
	lea	(ym_ch).l,a0
	lea	(YM_AUD).l,a1
	moveq	#0,d1
.c:	btst	d1,d0
	beq.s	.n
	tst.w	d0
	bmi.s	.on
	sf	YC_ON(a0)
	bsr.w	ym_kill
	bra.s	.n
.on:	move.w	d0,-(sp)			; (the word: ym_start's own use of d0)
	bsr.s	ym_start
	move.w	(sp)+,d0
.n:	lea	YC_SIZE(a0),a0
	lea	16(a1),a1
	addq.w	#1,d1
	cmpi.w	#4,d1
	bne.s	.c
	movem.l	(sp)+,d0-d7/a0-a4
	move.w	(sp)+,sr
	rts

; a0 a channel, a1 its registers, d1 its number: a note (or a sound) starts
ym_start:
	st	YC_ON(a0)
	bsr.w	ym_kill				; (its drum before, if any)
	bsr.w	ym_run
	moveq	#0,d2
	move.b	YC_INST(a0),d2
	lsl.w	#4,d2
	lea	(ym_inst).l,a2
	adda.w	d2,a2
	cmpi.b	#3,(a2)				; a drum: a voice for its rows
	bne.s	.tone
	moveq	#0,d0
	move.w	8(a1),d0			; (its volume, its channel's voice)
	move.b	YC_VOICE(a0),d3
	moveq	#0,d5				; (a tune's)
	bsr.w	ym_drum
.r:	rts
.tone:	tst.b	YC_INST(a0)			; a note (not a pad's silence, not a sound's): another channel's
	beq.s	.r				; tune drum on its voice ends
	tst.b	YC_SFX(a0)
	bne.s	.r
	moveq	#0,d3
	move.b	YC_VOICE(a0),d3
	bmi.s	.r				; ($ff: no voice)
	lea	(ym_struck).l,a3		; (struck this frame: a drum with it may layer, ym_drum)
	st	(a3,d3.w)
	move.w	d3,d4				; (the voice)
	mulu.w	#YD_SIZE,d3
	lea	(ym_dr).l,a3
	adda.w	d3,a3
	tst.l	YD_ROW(a3)
	beq.s	.r
	tst.b	YD_SFX(a3)
	bne.s	.r
	tst.b	YD_NEW(a3)			; (a drum struck this same frame on its own voice keeps it)
	beq.s	.k
	moveq	#0,d2
	move.b	YD_CH(a3),d2
	lsl.w	#4,d2				; (YC_SIZE)
	lea	(ym_ch+YC_VOICE).l,a2
	cmp.b	(a2,d2.w),d4
	beq.s	.r
.k:	cmp.b	YD_CH(a3),d1
	beq.s	.r
	clr.l	YD_ROW(a3)
	rts

; a0 a channel, a1 its registers: a run from the registers' place and length (a note's start, a loop)
ym_run:
	moveq	#0,d3
	move.w	4(a1),d3
	add.l	d3,d3
	lsl.l	#4,d3
	move.l	d3,YC_LEN(a0)
	clr.l	YC_POS(a0)
	move.l	(a1),d2
; d2 a place: its sample's instrument (the song's slot with the nearest start below it, or a sound's)
ym_find:
	clr.b	YC_INST(a0)
	sf	YC_SFX(a0)
	clr.l	YC_OFF(a0)
	cmpi.l	#2*16,YC_LEN(a0)		; (a word looped: a pad's silence, sx_quiet)
	bls.w	.r
	move.l	(ym_song).l,d4
	beq.s	.sx
	movea.l	(ym_ptrs).l,a2
	movea.l	(ym_hdr).l,a3
	move.l	(a3),d0
	beq.s	.sx				; (no header yet: the first song's start)
	movea.l	d0,a3
	lea	20+22(a3),a3			; (slot 1's length, words)
	moveq	#-1,d3				; (the nearest: its offset)
	moveq	#-1,d5				; (its slot)
	moveq	#0,d6
.s:	move.l	d2,d7
	sub.l	(a2)+,d7
	bcs.s	.sn
	cmp.l	d3,d7
	bcc.s	.sn				; (not nearer)
	moveq	#0,d0
	move.w	(a3),d0
	add.l	d0,d0
	cmp.l	d0,d7
	bcc.s	.sn				; (past its end)
	move.l	d7,d3
	move.w	d6,d5
.sn:	lea	30(a3),a3
	addq.w	#1,d6
	cmpi.w	#15,d6
	bne.s	.s
	tst.w	d5
	bmi.s	.sx
	movea.l	d4,a3
	move.b	(a3,d5.w),YC_INST(a0)
	move.l	d3,YC_OFF(a0)
	rts
.sx:
.r:	rts

; a2 a drum's instrument, d0 = its volume (0-64), d1 its channel, d3.b the channel's voice ($ff none), d5.b ne a
; sound's: a voice for the program's rows. A tune's drum: its channel's own voice if free or its own drum's (0);
; else by a score: the level a frame ago, doubled, 1 if not the channel's own, 20 if a channel's note is on it
; (ym_busy), 50 if another channel's tune drum is (a sound: 10, taken before a note's), 200 if a sound's is (a
; sound: 100); the lowest. Uses d0, d2, d4-d7, a3, a4.
ym_drum:
	cmpi.w	#64,d0
	bls.s	.v
	moveq	#64,d0
.v:	lea	(ym_vol).l,a3			; its volume's levels, the instrument's gain
	move.b	(a3,d0.w),d0
	ext.w	d0
	move.b	1(a2),d2
	ext.w	d2
	add.w	d2,d0
	cmpi.w	#-15,d0				; (unheard: no voice taken: song 2's silent drum run)
	ble.w	.r
	moveq	#-1,d4				; the best: its score
	moveq	#0,d6				; and voice
	lea	(ym_dr).l,a3
	moveq	#0,d2
.v0:	moveq	#0,d7
	lea	(ym_last).l,a4
	move.b	(a4,d2.w),d7
	add.w	d7,d7
	tst.l	YD_ROW(a3)
	beq.s	.mine
	cmp.b	YD_CH(a3),d1
	beq.s	.mine
	tst.b	YD_SFX(a3)
	beq.s	.t
	tst.b	d5
	bne.s	.s2
	addi.w	#200,d7				; (a sound's: not for a tune's drum)
	bra.s	.f
.s2:	addi.w	#100,d7
	bra.s	.f
.t:	tst.b	d5
	bne.s	.t2
	addi.w	#50,d7				; (another channel's tune drum: the others first)
	bra.s	.f
.t2:	addi.w	#10,d7				; (a sound: a tune drum's voice before a note's)
	bra.s	.f
.mine:	tst.b	d5				; (free, or this channel's own drum: a tune's drum on its own
	bne.s	.f				; voice at once; the song's bit 1, a note struck on it this frame
	cmp.b	d3,d2				; by a channel before it: as the others, a free one first: the
	bne.s	.f				; jingle's last chord, user 2026-11-19)
	btst	#1,(ym_layer).l
	beq.s	.m0
	lea	(ym_struck).l,a4
	tst.b	(a4,d2.w)
	bne.s	.f
.m0:	moveq	#0,d7
	bra.s	.o
.f:	bsr.w	ym_busy
	beq.s	.nb
	addi.w	#20,d7				; (a channel's note on it: the free ones first)
.nb:	cmp.b	d3,d2
	beq.s	.o
	addq.w	#1,d7
.o:	cmp.w	d4,d7
	bcc.s	.vn
	move.w	d7,d4
	move.w	d2,d6
.vn:	lea	YD_SIZE(a3),a3
	addq.w	#1,d2
	cmpi.w	#3,d2
	bne.w	.v0
	cmpi.w	#200,d4
	bcc.s	.r				; (all three a sound's)
	move.w	d6,d2				; (the voice)
	mulu.w	#YD_SIZE,d6
	lea	(ym_dr).l,a3
	adda.w	d6,a3
	move.l	10(a2),YD_ROW(a3)		; (the program, its rows)
	move.w	8(a2),YD_LEFT(a3)
	move.w	d0,YD_VOL(a3)
	move.b	d1,YD_CH(a3)
	move.b	d5,YD_SFX(a3)
	st	YD_NEW(a3)
	sf	YD_LAYER(a3)
	tst.b	d5				; a tune's drum, the song's layering on, a note struck on the
	bne.s	.r				; voice this frame: over it
	btst	#0,(ym_layer).l
	beq.s	.r
	lea	(ym_struck).l,a4
	tst.b	(a4,d2.w)
	beq.s	.r
	st	YD_LAYER(a3)
.r:	rts

; d2 a voice: ne if a channel's note is on it (a tone's or a chord's, playing: not a pad's silence, not a sound's)
ym_busy:
	movem.l	d0-d1/a0-a1,-(sp)
	lea	(ym_ch).l,a0
	moveq	#4-1,d1
.c:	tst.b	YC_ON(a0)
	beq.s	.n
	tst.b	YC_SFX(a0)
	bne.s	.n
	cmp.b	YC_VOICE(a0),d2
	bne.s	.n
	moveq	#0,d0
	move.b	YC_INST(a0),d0
	beq.s	.n
	lsl.w	#4,d0
	lea	(ym_inst).l,a1
	move.b	(a1,d0.w),d0			; (its kind: 1 a tone, 2 a chord)
	subq.b	#1,d0
	cmpi.b	#2,d0
	bcs.s	.y
.n:	lea	YC_SIZE(a0),a0
	dbf	d1,.c
	moveq	#0,d0				; (eq: none)
	movem.l	(sp)+,d0-d1/a0-a1
	rts
.y:	moveq	#1,d0				; (ne)
	movem.l	(sp)+,d0-d1/a0-a1
	rts

; ST_SFX: a sound (sfx.i sx_start): d0 = its volume (0-64), d1 = its channel (its voice first), d2 = its
; instrument (content/ym_arrange.py SFX). All registers kept.
st_sfx:	move.w	sr,-(sp)
	ori.w	#$0500,sr
	movem.l	d0-d7/a2-a4,-(sp)
	andi.w	#$ff,d2
	cmpi.w	#YM_INSTS,d2
	bcc.s	.r
	lsl.w	#4,d2
	lea	(ym_inst).l,a2
	adda.w	d2,a2
	cmpi.b	#3,(a2)				; (a drum's program only)
	bne.s	.r
	andi.w	#$ff,d0
	andi.w	#3,d1
	lea	(ym_ch+YC_VOICE).l,a3
	move.w	d1,d3
	lsl.w	#4,d3
	move.b	(a3,d3.w),d3
	moveq	#-1,d5
	bsr.w	ym_drum
.r:	movem.l	(sp)+,d0-d7/a2-a4
	move.w	(sp)+,sr
	rts

; d1 a channel: its drum stopped (its DMA off, or a new note)
ym_kill:
	movem.l	d0/a3,-(sp)
	lea	(ym_dr).l,a3
	moveq	#3-1,d0
.k:	tst.l	YD_ROW(a3)
	beq.s	.n
	tst.b	YD_SFX(a3)			; (a sound's: not the channel's tune's to stop)
	bne.s	.n
	cmp.b	YD_CH(a3),d1
	bne.s	.n
	clr.l	YD_ROW(a3)
.n:	lea	YD_SIZE(a3),a3
	dbf	d0,.k
	movem.l	(sp)+,d0/a3
	rts

; ST_SONG: a0 = the replayer's sample pointers (15 longs), a1 = where the song's header's address is, a2 = the
; song's table (15 slots' instruments, then each channel's voice; 0: no tune). All registers kept.
st_song:
	move.w	sr,-(sp)
	ori.w	#$0500,sr
	sf	(ym_held).l			; (a song: the pause over, as when Esc leaves it for the title: qol.i)
	ifd	YM_LOG
	clr.l	(ym_logs).l
	endc
	move.l	a0,(ym_ptrs).l
	move.l	a1,(ym_hdr).l
	move.l	a2,(ym_song).l
	sf	(ym_layer).l			; (the song's table's byte 19: its drums layered)
	sf	(ym_vib).l			; (the vibrato from the song's start)
	move.l	a2,-(sp)
	tst.l	(sp)+
	beq.s	.nl
	move.b	19(a2),(ym_layer).l
.nl:
	movem.l	d0-d1/a0/a2,-(sp)
	lea	(ym_ch+YC_VOICE).l,a0
	moveq	#4-1,d0
.v:	st	(a0)
	move.l	a2,d1
	beq.s	.n
	move.b	15(a2),(a0)
	addq.l	#1,a2
.n:	lea	YC_SIZE(a0),a0
	dbf	d0,.v
	movem.l	(sp)+,d0-d1/a0/a2
	move.w	(sp)+,sr
	rts

; ST_PAUSE: the sound held (silent, nothing played on), or let go. All registers kept.
st_pause:
	not.b	(ym_held).l
	beq.s	.r
	movem.l	d0,-(sp)
	moveq	#10,d0				; (the three levels 0)
.l:	move.b	d0,($ffff8800).w
	clr.b	($ffff8802).w
	subq.b	#1,d0
	cmpi.b	#8,d0
	bcc.s	.l
	movem.l	(sp)+,d0
.r:	rts

; Each frame (st_frame): the channels played on, the voices made, the YM's registers written.
ym_frame:
	tst.b	(ym_held).l
	bne.w	.held
	movem.l	d0-d7/a0-a5,-(sp)
	addq.b	#1,(ym_vib).l			; (the vibrato's step: 0-7, from the song's start)
	andi.b	#7,(ym_vib).l
	addq.b	#1,(ym_arp).l			; (a chord's step: root, fifth, octave)
	cmpi.b	#3,(ym_arp).l
	bcs.s	.a
	clr.b	(ym_arp).l
.a:	lea	(ym_tone).l,a5			; each voice's loudest tone: its level (-1: none), its period
	move.l	#$ffff0000,(a5)
	move.l	#$ffff0000,4(a5)
	move.l	#$ffff0000,8(a5)
	lea	(ym_ch).l,a0
	lea	(YM_AUD).l,a1
	moveq	#0,d1
.c:	tst.b	YC_ON(a0)
	beq.w	.cn
	moveq	#0,d6
	move.w	6(a1),d6			; the period
	cmpi.w	#113,d6
	bcc.s	.p
	moveq	#113,d6
.p:	moveq	#0,d2
	move.b	YC_INST(a0),d2
	lsl.w	#4,d2
	lea	(ym_inst).l,a2
	adda.w	d2,a2
	move.b	(a2),d2				; a tone or a chord, with a voice: its level here
	beq.w	.adv
	cmpi.b	#3,d2
	beq.w	.adv
	moveq	#0,d3
	move.b	YC_VOICE(a0),d3
	bmi.w	.adv				; ($ff: none)
	move.l	YC_POS(a0),d4
	lsr.l	#4,d4
	add.l	YC_OFF(a0),d4
	lsr.l	#6,d4				; its place by 64 bytes
	moveq	#0,d5
	move.w	8(a2),d5			; (the table's rows)
	subq.w	#1,d5
	cmp.l	d5,d4
	bls.s	.e
	move.l	d5,d4
.e:	movea.l	10(a2),a3
	move.b	(a3,d4.w),d4
	ext.w	d4
	move.b	1(a2),d5
	ext.w	d5
	add.w	d5,d4
	moveq	#0,d5
	move.w	8(a1),d5
	cmpi.w	#64,d5
	bls.s	.vo
	moveq	#64,d5
.vo:	lea	(ym_vol).l,a3
	move.b	(a3,d5.w),d5
	ext.w	d5
	add.w	d5,d4				; d4: its level
	ble.s	.adv
	add.w	d3,d3
	add.w	d3,d3
	cmp.w	(a5,d3.w),d4
	ble.s	.adv				; (a louder one on the voice)
	move.w	d4,(a5,d3.w)
	move.w	2(a2),d5			; K (a chord: by the step)
	cmpi.b	#2,d2
	bne.s	.k
	moveq	#0,d4
	move.b	(ym_arp).l,d4
	add.w	d4,d4
	move.w	2(a2,d4.w),d5
.k:	mulu.w	d6,d5
	lsr.l	#8,d5
.fold:	cmpi.l	#4095,d5
	bls.s	.fd
	lsr.l	#1,d5
	bra.s	.fold
.fd:	tst.w	14(a2)				; (vibrato: the instrument's last word, content/ym_arrange.py
	beq.s	.fv				; VIB: the period plus period * ym_vtab's step / 128, rounded)
	moveq	#0,d2
	move.b	(ym_vib).l,d2
	lea	(ym_vtab).l,a3
	move.b	(a3,d2.w),d2
	ext.w	d2
	move.w	d5,d4
	muls.w	d2,d4				; (period * step / 128, rounded: B5's 127 too)
	addi.l	#64,d4
	asr.l	#7,d4
	add.w	d4,d5
.fv:	move.w	d5,2(a5,d3.w)
.adv:	move.w	d1,d4				; on by a frame's bytes: YM_STEP / the period, kept for the
	lsl.w	#2,d4				; channel till its period changes (a division 140 cycles a
	lea	(ym_stp).l,a3			; channel a frame: 2026-11-19, the speed)
	cmp.w	(a3,d4.w),d6
	beq.s	.st
	move.w	d6,(a3,d4.w)
	move.l	#YM_STEP,d2
	divu.w	d6,d2
	move.w	d2,2(a3,d4.w)
.st:	moveq	#0,d2
	move.w	2(a3,d4.w),d2
	add.l	d2,YC_POS(a0)
	move.l	YC_POS(a0),d2
	cmp.l	YC_LEN(a0),d2
	bcs.s	.cn
	bsr.w	ym_run				; the run's end: the registers' place and length again
.cn:	lea	YC_SIZE(a0),a0
	lea	16(a1),a1
	addq.w	#1,d1
	cmpi.w	#4,d1
	bne.w	.c
; the voices: a drum's row, else the loudest tone
	lea	(ym_regs).l,a4			; (tone periods 0-5, noise 6, mixer 7, levels 8-10)
	lea	(ym_dr).l,a3
	moveq	#0,d7				; (the mixer's on bits)
	moveq	#0,d6				; (the noise period: 0 none)
	moveq	#0,d1
.vc:	moveq	#0,d0				; (its level)
	move.l	YD_ROW(a3),d2
	beq.w	.tn
	movea.l	d2,a2
	tst.b	YD_LAYER(a3)
	beq.s	.dr
	tst.w	(a5)				; layered, the note still on: its tone, the drum's noise, the
	bmi.s	.dr				; louder level
	move.w	2(a5),d2
	move.b	d2,(a4)
	lsr.w	#8,d2
	move.b	d2,1(a4)
	bset	d1,d7
	addq.l	#2,a2				; (the drum's tone period not used)
	bra.s	.nt
.dr:	move.w	(a2)+,d2			; tone period
	beq.s	.nt
	move.b	d2,(a4)
	lsr.w	#8,d2
	move.b	d2,1(a4)
	bset	d1,d7
.nt:	move.b	(a2)+,d2			; noise period
	beq.s	.nn
	move.b	d2,d6
	addq.w	#3,d1
	bset	d1,d7
	subq.w	#3,d1
.nn:	move.b	(a2)+,d0
	ext.w	d0
	add.w	YD_VOL(a3),d0
	tst.b	YD_LAYER(a3)
	beq.s	.nl
	tst.w	(a5)
	bmi.s	.nl
	cmp.w	(a5),d0				; (the note's level if louder)
	bge.s	.nl
	move.w	(a5),d0
.nl:	sf	YD_NEW(a3)
	move.l	a2,YD_ROW(a3)
	subq.w	#1,YD_LEFT(a3)
	bne.s	.lv
	clr.l	YD_ROW(a3)
	bra.s	.lv
.tn:	move.w	(a5),d0				; the loudest tone
	bmi.s	.z
	move.w	2(a5),d2
	move.b	d2,(a4)
	lsr.w	#8,d2
	move.b	d2,1(a4)
	bset	d1,d7
.lv:	tst.w	d0
	bpl.s	.l1
.z:	moveq	#0,d0
.l1:	cmpi.w	#15,d0
	bls.s	.l2
	moveq	#15,d0
.l2:	lea	(ym_regs+8).l,a2
	move.b	d0,(a2,d1.w)
	lea	(ym_last).l,a2
	move.b	d0,(a2,d1.w)
	addq.l	#2,a4
	addq.l	#4,a5
	lea	YD_SIZE(a3),a3
	addq.w	#1,d1
	cmpi.w	#3,d1
	bne.w	.vc
	clr.b	(ym_struck).l			; (struck this frame: gone; bytes: an odd place)
	clr.b	(ym_struck+1).l
	clr.b	(ym_struck+2).l
	lea	(ym_regs).l,a4
	tst.b	d6
	beq.s	.nz
	move.b	d6,6(a4)
.nz:	not.b	d7
	ori.b	#$c0,d7				; (ports A and B output)
	move.b	d7,7(a4)
	moveq	#0,d0				; the registers 0-10
.wr:	move.b	d0,($ffff8800).w
	move.b	(a4)+,($ffff8802).w
	addq.b	#1,d0
	cmpi.b	#11,d0
	bne.s	.wr
	ifd	YM_LOG				; (a test build: each frame's registers at $F0000 on, 16 bytes
	lea	(ym_regs).l,a4			; a frame, 2,048 frames round (on a 1 MB machine $F8000 on is
	move.w	(ym_logn).l,d0			; cleared: 2026-11-19); bytes 12-15 the frames since the last
	andi.w	#$7ff,d0			; song's start, byte 11 its low byte)
	lsl.w	#4,d0
	lea	($f0000).l,a2
	adda.w	d0,a2
	move.l	(a4)+,(a2)+
	move.l	(a4)+,(a2)+
	move.l	(a4)+,(a2)+
	move.l	(ym_logs).l,(a2)
	subq.l	#4,a2
	move.b	(ym_logs+3).l,3(a2)
	addq.w	#1,(ym_logn).l
	addq.l	#1,(ym_logs).l
	endc
	movem.l	(sp)+,d0-d7/a0-a5
.held:	rts

ym_ch:		dcb.b	4*YC_SIZE,0
ym_stp:		dcb.w	4*2,0			; each channel's period and its step (ym_frame)
ym_dr:		dcb.b	3*YD_SIZE,0
ym_tone:	dcb.w	3*2,0			; (ym_frame: each voice's loudest tone, its level and period)
ym_regs:	dcb.b	12,0			; (the registers 0-10 as written)
ym_last:	dcb.b	3,0			; each voice's level, the last frame
ym_struck:	dcb.b	3,0			; each voice: a note struck on it this frame (ym_start)
ym_layer:	dc.b	0			; the song's: bit 0 its drums layer over a note struck with them, bit 1
						; a drum struck with a note on its voice takes a free one first
ym_vib:		dc.b	0			; the vibrato's step (0-7)
ym_vtab:	dc.b	-1,-2,-1,0,1,2,1,0		; its period / 128 multiples (content/ym_arrange.py VTAB)
ym_arp:		dc.b	0
ym_held:	dc.b	0
		even
ym_song:	dc.l	0			; ST_SONG's
ym_ptrs:	dc.l	0
ym_hdr:		dc.l	0
	ifd	YM_LOG
ym_logn:	dc.w	0			; (frames logged)
ym_logs:	dc.l	0			; (since the last song's start)
	endc

	include	"../../build/st/ym_inst.i"
