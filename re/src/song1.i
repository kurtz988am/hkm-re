; song1.i - song 1 in the remaster (user 2026-11-13: the variation on the fights' tune replaces it, the title's
; and the fights'; content/fight_variation.py): its patterns as half tracks, in song 1's place, after its
; header: then this.
; - The half tracks: its patterns' 32-row halves, each distinct one kept once (128 bytes), after a table of
;   each pattern's 8 (its two halves' 4 channels: words, offsets from the table, the replayer's pattern
;   pointer). The replayer's cell read (music_channel_row: mt_cell) finds a song 1 cell there; songs 2 and 3
;   as before.
; - The fights' version is the song as written: its swing (rows of 3 and 4 ticks: F on channel 0's every
;   row), its key, its lead (the korg, s_lead: sample 4) in its data. Song 4 (hkm.s L_00094a, starter.i) the
;   same, quieter (mt_vol, mt_cvol: the sounds over it, sfx.i). (Song 1 before, 2026-11-05: its fights'
;   version varied as read, mt_vary: "swing 3 4; transpose -2; slides ch1 half", the korg its lead.)
;   Each song sets its speed on its first row (F), so the swing's last speed does not outlive the song.

; hkm.s music_start, in place of "move.w d0,(music_song).l": song 1 in the fights' version; song 4 the same,
; quieter (the fights: the sounds over it, mt_vol).
mt_song:
	jsr	(mt_tempo).l			; (its tick's rate: ctl.i)
	sf	(sx_hush).l			; (a tune started: the round's end's silence over, sfx.i;
	sf	(sx_slow).l			; its slow motion too, sfxload.i)
	move.l	#s_strings6,(sample_ptr_list+10*4).l	; (samples 11 and 12 are the pre-fight jingle's own kick and
	move.l	#s_strings6,(sample_ptr_list+11*4).l	; chord, in the menus' half of the overlay: pfload.i jk_kick.
	cmpi.w	#2,d0				; music_start clears 4 bytes at every sample's pointer, so they point
	bne.b	.nj				; there only for the jingle and only with that half in; else to a pad)
	tst.b	(ovl_now).l
	bne.b	.nj
	move.l	#jk_kick,(sample_ptr_list+10*4).l
	move.l	#jk_open,(sample_ptr_list+11*4).l
.nj:	clr.l	(sx_echo_e).l			; (the beaten one's groan's echo over, sfxload.i sx_echo: its repeats
	clr.w	(sx_left).l			; play on channels 0 and 3, held as a sound's for the groan's length,
	clr.w	(sx_left+3*2).l			; half a second, from 9 and 18 frames after it. A win tune begun before
	move.w	#1,(D_0047e4+$14).l		; they end lost its first bass notes and its strings came in late: the
	move.w	#8,(D_0047e4+3*$1a+$14).l	; user 2026-11-17, "sometimes it seems to skip the first note or first
						; beat". The two channels the music's again with any tune's start)
; No channel remembers the tune before's last note. A channel a sound has held is handed back with its
; replayer state's loop, period and volume (sfx.i sx_vbl), and until the new tune's first note on it that state
; is the old tune's: after a jingle cut short (the loads quick: a later fight of a series, the files cached), its
; own kick's or chord's first word (a one-shot's loop), which lie in the menus' half: the fight's code by then.
; The second fight tune has nothing on channel 2 before its bar 7 (nor on 1 before its bar 3): the first swing
; or blow's sound over, Paula looped that word at the jingle's volume: a faint high tone under the first bars
; (user 2026-11-18, a gauntlet as Merkeva, two fights on tune3: "one of the Amiga's audio tracks played a faint
; hiss instead of whatever it was supposed to play ... only at the beginning of the fight, following the
; pre-fight screen and jingle"; emu/stale_note_check.py: AUD2LC jk_open, 1 word, volume 64, the word $0020).
; So at any tune's start each channel's state is a silent one: the pad's first word, no volume.
	movem.l	d1/a0,-(a7)
	lea	(D_0047e4).l,a0
	moveq	#4-1,d1
.ns:	move.l	#s_strings6,$a(a0)
	move.w	#1,$e(a0)
	clr.w	$12(a0)
	lea	$1a(a0),a0
	dbf	d1,.ns
	movem.l	(a7)+,d1/a0
	cmpi.w	#2,d0				; (song 2: steinway back first, sfxload.i)
	bne.b	.n
	jsr	(snd_reload).l
.n:	cmpi.w	#2,d0				; (song 2, the pre-fight jingle: 2 semitones down, user
	seq	mt_low				; 2026-11-06)
	cmpi.w	#1,d0
	seq	mt_trk				; (song 1: its tracks)
	sf	mt_quiet
	cmpi.w	#3,d0			; (song 3, the knockdown's: quieter, as under "Knockdown!" (user;
					; gone 2026-11-14): the winner's line plays over it)
	seq	mt_quiet
	cmpi.w	#4,d0
	bne.b	.s
	st	mt_trk
	st	mt_quiet
	moveq	#1,d0
.s:	move.w	d0,(music_song).l
	ifd	ST
	bsr.b	mt_ym
	endc
	rts

	ifd	ST
; the ST (user 2026-11-18): the song on the YM2149, its slots' instruments and its channels' voices
; (content/ym_arrange.py --tables, build/ym_songs.i; atari/src/st_ym.i): d0 the song (1-3; 0: none)
mt_ym:	movem.l	d0/a0-a4,-(a7)
	suba.l	a2,a2
	cmpi.w	#1,d0
	bne.b	.j
	lea	ym_s_remix(pc),a2		; (song 1: the fights' tune loaded, pfload.i mt_put)
	tst.b	mt_ind
	beq.b	.go
	lea	ym_s_fight2(pc),a2		; (the second: the ST original's tune, content/st_remix.py)
	bra.b	.go
.j:	cmpi.w	#2,d0
	bne.b	.w
	lea	ym_s_jingle(pc),a2
	bra.b	.go
.w:	cmpi.w	#3,d0
	bne.b	.go
	lea	ym_s_win(pc),a2
.go:	lea	(D_004860).l,a0
	lea	(cur_song).l,a1
	jsr	(ST_SONG).l
	movem.l	(a7)+,d0/a0-a4
	rts
	include	"../build/ym_songs.i"
	endc

; hkm.s music_stop, jumped to in place of "clr.w (music_playing).l": the music off but a sound's channels
; (sfx.i: their replayer state's DMA bit 0) left alone; back to music_stop's caller (its writes skipped).
mt_stop:
	clr.w	(music_playing).l
	movem.l	d0-d1/a0-a1,-(a7)
	lea	(D_0047e4).l,a0
	lea	(CHIPS+$a8).l,a1
	moveq	#0,d1
	moveq	#4-1,d0
.c:	tst.w	$14(a0)
	beq.b	.n
	or.w	$14(a0),d1
	clr.w	(a1)
.n:	lea	$1a(a0),a0
	lea	16(a1),a1
	dbf	d0,.c
	move.w	d1,(CHIPS+$96).l
	ifd	ST				; (the ST: its channels stopped on the YM, st_ym.i)
	move.w	d1,d0
	jsr	(ST_DMA).l
	endc
	movem.l	(a7)+,d0-d1/a0-a1
	rts

; hkm.s music_channel_row, in place of "move.l (a0,d1.w),(a6) / addq.l #4,d1": a0 the patterns, d1 the cell's
; offset in them (the pattern * $400 + the row * 16 + the channel * 4), the cell into (a6).
mt_cell:
	tst.b	$15(a6)				; (a sound on the channel: its writes aside, sfx.i)
	bne.b	.m
	lea	sx_regs,a5
.m:	tst.b	mt_trk
	bne.b	.t
	move.l	(a0,d1.w),(a6)
	tst.b	mt_low
	beq.b	.q
	move.l	d0,-(a7)
	bsr.w	mt_down
	move.l	(a7)+,d0
.q:	addq.l	#4,d1
	rts
.t:	movem.l	d0/d2,-(a7)
	move.w	d1,d0
	lsr.w	#7,d0
	andi.w	#$fffc,d0			; the pattern * 8 + the half * 4 ...
	move.w	d1,d2
	lsr.w	#2,d2
	andi.w	#3,d2				; ... + the channel: its half track
	add.w	d2,d0
	add.w	d0,d0
	move.w	(a0,d0.w),d0
	move.w	d1,d2
	andi.w	#$1f0,d2
	lsr.w	#2,d2				; + the row in the half * 4
	add.w	d2,d0
	move.l	(a0,d0.w),(a6)
	movem.l	(a7)+,d0/d2
	addq.l	#4,d1
	rts

; hkm.s music_channel_row, in place of "move.w $2(a3,d4.w),$12(a6)" (a note's sample: its volume): the
; fights' version MT_VOL / 64 as loud (user 2026-11-05: the music a little too loud for the sounds, sfx.i;
; its C: mt_cvol; its D, E slide from this).
MT_VOL		equ	48
mt_vol:
	move.w	2(a3,d4.w),$12(a6)
	tst.b	mt_quiet
	beq.b	.r
	move.w	d0,-(a7)
	move.w	$12(a6),d0
	mulu.w	#MT_VOL,d0
	lsr.w	#6,d0
	move.w	d0,$12(a6)
	move.w	(a7)+,d0
.r:	rts

; hkm.s music_channel_row's C effect, in place of "move.b $3(a6),$8(a5)" (d0 free): the volume, song 4's
; MT_VOL / 64 as loud as its samples' (mt_vol; song 1's variation sets volumes with C too)
mt_cvol:
	moveq	#0,d0
	move.b	3(a6),d0
	tst.b	mt_quiet
	beq.b	.w
	mulu.w	#MT_VOL,d0
	lsr.w	#6,d0
.w:	move.w	d0,8(a5)
	rts

; hkm.s music_channel_row, a looped sample (d3 its repeat start, not 0), in place of "move.l $4(a6),d2 / add.l
; d3,d2" (the loop's start): a repeat start of 4 is the pad music_start clears: the loop only, as before (the
; game's own looped samples). A longer one (user 2026-11-17: the second fight song's open chord, content/
; tune3_song.py open_loop): the sample from its start (its header's length: its start and its loop), then its
; loop, the rest of the row's work done here.
mt_loop:
	move.l	4(a6),d2
	add.l	d3,d2
	cmpi.w	#4,d3
	bls.b	.u
	move.l	d2,$a(a6)
	move.w	6(a3,d4.w),$e(a6)
	move.w	$12(a6),8(a5)
	addq.l	#4,a7
	jmp	(L_0046fe).l
.u:	rts

; hkm.s music_row's song end, in place of "clr.l (music_position).l" (d0, d1 free): the loop's start, the
; header's (byte 471: song 1's 2, past its guitarless intro; the second song's 1, past its drums; user
; 2026-11-13: content/fight_variation.py game_header)
mt_restart:
	moveq	#0,d0
	tst.b	mt_trk
	beq.b	.s
	move.b	(song_hkmone+471).l,d0
.s:	move.l	d0,(music_position).l
	rts

; the cell at (a6): its note 2 semitones down (the table's lowest kept; d0 free)
mt_down:
	move.w	(a6),d0
	beq.b	.c
	move.l	a1,-(a7)
	lea	(period_table).l,a1
.f:	cmp.w	(a1)+,d0
	beq.b	.g
	tst.w	(a1)				; (the table's end, its zeros: not the table's, kept)
	bne.b	.f
	bra.b	.k
.g:	subq.l	#6,a1				; (two entries before the match)
	cmpa.l	#period_table,a1
	bcc.b	.h
	lea	(period_table).l,a1
.h:	move.w	(a1),(a6)
.k:	movea.l	(a7)+,a1
.c:	rts

mt_trk:		dc.b	0			; ne: song 1 (its tracks)
mt_quiet:	dc.b	0			; ne: MT_VOL / 64 as loud (song 4)
mt_low:		dc.b	0			; ne: 2 semitones down (song 2)
mt_ind:		dc.b	0			; ne: the fights' second song in song 1's place (pfload.i mt_pick)
	even
s_lead:		incbin	"../build/song1_lead.bin"	; sample 4 in song 1 (content/song1.py)
LEAD_LEN	equ	*-s_lead			; (its header's length: hkm.s song_hkmone)
