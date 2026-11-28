; sfxload.i - each fight's own sounds (the remaster; user 2026-11-05; content/sounds.py, build.py snd_files):
; both fighters' groans (male, female, Brutus's bull, Shepski's dog: played as one reels, beaten) and their
; own sounds (sfx.i SX_OWN: shouts, words, Merkeva's launch and boom, Franz's splash), loaded during the
; pre-fight screen into snd_pool and, for the heavier pairings, on into steinway's place past it (samples.i).
; - Order: side 1's groan, side 2's if another, side 1's own, side 2's if another character (build.py
;   snd_check: every pairing fits, the most and what is staged).
; - Steinway's place: song 2, the pre-fight jingle, plays steinway while these load, so what lands there is
;   loaded into the back screen past the staged overlay (pfload.i) and copied in at the wait's end
;   (snd_place, pfload.i pf_place); steinway is loaded again when song 2 is next started (song1.i mt_song:
;   snd_reload).
; - A file: its count (word), per sound its length (words), period, channel and frames held (sx_tab's), then
;   the samples.
SND_STAGE	equ	$8000-(OVL_END-OVL_AREA)-64	; the back screen's room past the staged overlay
SND_SLACK	equ	32			; a packed file's unpacking: past its end (build.py
						; snd_check: at most this)
SND_GAP		equ	16			; ... and before its start (one packed larger than it is):
						; a gap before each file

; pfload.i pf_load, in place of "jsr (props_load).l": the props, then these.
snd_props:
	jsr	(props_load).l
	ifd	ST
; the ST (the 520's memory: no sample of the Amiga's in memory; the YM plays each sound by its number, sfx.i
; sx_start): each side's entries as its files would make them, from their headers (build/snd_st.i: build.py
; snd_syms), nothing loaded; a sound the character has not: its length 0.
snd_load:
	movem.l	d0-d3/a0-a1,-(a7)
	lea	(sx_tab+SX_GROAN*12).l,a0
	moveq	#2+2*SX_OWN_N-1,d0
.cl:	clr.w	4(a0)
	lea	12(a0),a0
	dbf	d0,.cl
	moveq	#0,d2				; d2: the side
.side:	move.w	d2,d0
	add.w	d0,d0
	lea	(slot_char).l,a0
	move.w	(a0,d0.w),d3			; d3: its character
	bmi.b	.next
	lea	snd_groan_of(pc),a0		; its groan
	moveq	#0,d0
	move.b	(a0,d3.w),d0
	lsl.w	#3,d0
	lea	snd_st_groan(pc),a1
	adda.w	d0,a1
	move.w	d2,d0
	add.w	#SX_GROAN,d0
	bsr.b	.set
	moveq	#0,d1				; its own
.own:	move.w	d3,d0
	mulu.w	#SX_OWN_N,d0
	add.w	d1,d0
	lsl.w	#3,d0
	lea	snd_st_own(pc),a1
	adda.w	d0,a1
	move.w	d2,d0
	mulu.w	#SX_OWN_N,d0
	add.w	d1,d0
	add.w	#SX_OWN,d0
	bsr.b	.set
	addq.w	#1,d1
	cmp.w	#SX_OWN_N,d1
	bcs.b	.own
.next:	addq.w	#1,d2
	cmp.w	#2,d2
	bcs.b	.side
	movem.l	(a7)+,d0-d3/a0-a1
	rts
.set:	mulu.w	#12,d0				; d0 an entry, a1 its file's sound: its length, period, channel and
	lea	(sx_tab).l,a0			; priority, frames (its place: none)
	adda.w	d0,a0
	clr.l	(a0)+
	move.l	(a1)+,(a0)+
	move.l	(a1),(a0)
	rts
	include	"../build/snd_st.i"
	else
snd_load:
	movem.l	d0-d7/a0-a4,-(a7)
	lea	(sx_tab+SX_GROAN*12).l,a0	; (none yet: their lengths 0)
	moveq	#2+2*SX_OWN_N-1,d0
.cl:	clr.w	4(a0)
	lea	12(a0),a0
	dbf	d0,.cl
	lea	snd_pool+SND_GAP,a3		; a3: where the next file goes
	clr.l	snd_staged
	moveq	#0,d2				; d2: the side
.side:	move.w	d2,d0
	add.w	d0,d0
	lea	(slot_char).l,a0
	move.w	(a0,d0.w),d3			; d3: its character
	bmi.w	.next
	lea	snd_groan_of(pc),a0		; its groan
	moveq	#0,d4
	move.b	(a0,d3.w),d4
	tst.w	d2
	beq.b	.g
	move.w	(slot_char).l,d0		; (side 2: side 1's the same: shared)
	bmi.b	.g
	cmp.b	(a0,d0.w),d4
	bne.b	.g
	lea	(sx_tab+SX_GROAN*12).l,a0
	move.l	(a0)+,8(a0)
	move.l	(a0)+,8(a0)
	move.l	(a0)+,8(a0)
	bra.b	.own
.g:	move.w	d4,d0
	add.w	d0,d0
	lea	snd_groan_len(pc),a0
	move.w	(a0,d0.w),d5
	add.w	#16,d4				; (its key)
	lsl.w	#8,d4
	add.l	#SND_TRACK*$1800,d4
	move.w	d2,d6
	add.w	#SX_GROAN,d6
	bsr.w	snd_file
.own:	tst.w	d2
	beq.b	.o
	cmp.w	(slot_char).l,d3		; (side 2, side 1's character: shared)
	bne.b	.o
	lea	(sx_tab+SX_OWN*12).l,a0
	moveq	#SX_OWN_N*3-1,d0
.cp:	move.l	(a0),SX_OWN_N*12(a0)
	addq.l	#4,a0
	dbf	d0,.cp
	bra.b	.next
.o:	moveq	#0,d7				; each of his own sounds: a file of its own (the
.ok:	move.w	d3,d0				; one staged at the pool's end: one sound, no more)
	mulu.w	#SX_OWN_N,d0
	add.w	d7,d0
	moveq	#0,d4
	move.w	d0,d4
	lsl.w	#6,d4				; (its key: SND_OWN_TRACK x $1800 + 64 x (3 x
	add.l	#SND_OWN_TRACK*$1800,d4		; character + k))
	add.w	d0,d0
	lea	snd_own_len(pc),a0
	move.w	(a0,d0.w),d5
	beq.b	.nk
	move.w	d2,d6				; (its entry: SX_OWN + side x SX_OWN_N + k)
	mulu.w	#SX_OWN_N,d6
	add.w	#SX_OWN,d6
	add.w	d7,d6
	bsr.w	snd_file
.nk:	addq.w	#1,d7
	cmp.w	#SX_OWN_N,d7
	bcs.b	.ok
.next:	addq.w	#1,d2
	cmp.w	#2,d2
	bcs.w	.side
	movem.l	(a7)+,d0-d7/a0-a4
	rts

; a file (key d4, d5 bytes) to a3, its sounds into sx_tab from entry d6; a3 past it.
; Past snd_pool: into the back screen (staged); past steinway's place: not loaded.
snd_file:
	move.l	a3,d0
	add.l	d5,d0
	cmp.l	#s_steinway+SW_LEN,d0
	bhi.w	.r				; (no room: build.py's check)
	movea.l	a3,a4				; a4: where it is loaded
	add.l	#SND_SLACK,d0			; (direct: unpacked clear of steinway's place)
	cmp.l	#s_steinway,d0
	bls.b	.ld
	tst.l	snd_staged			; (the first staged: its place)
	bne.b	.st
	move.l	a3,snd_staged
.st:	move.l	a3,d0
	sub.l	snd_staged(pc),d0
	movea.l	($404).l,a4
	adda.l	#OVL_END-OVL_AREA+64,a4
	adda.l	d0,a4
.ld:	lea	snd_entry(pc),a0
	move.l	a4,(a0)
	moveq	#0,d0
	move.w	d5,d0
	move.l	d0,4(a0)
	move.l	d4,8(a0)
	jsr	(disk_load_at).l
	move.w	(a4)+,d1			; its sounds
	beq.b	.e
	move.w	d1,d0
	lsl.w	#3,d0
	lea	2(a3,d0.w),a1			; a1: the first one's samples (where they will be)
	mulu.w	#12,d6
	lea	(sx_tab).l,a0
	adda.w	d6,a0
	subq.w	#1,d1
.s:	move.l	a1,(a0)+
	move.w	(a4),d0
	add.w	d0,d0
	adda.w	d0,a1
	move.l	(a4)+,(a0)+			; (its length, period, channel, frames)
	move.l	(a4)+,(a0)+
	dbf	d1,.s
.e:	adda.w	d5,a3
	lea	SND_GAP(a3),a3
.r:	rts
	endc

; pfload.i pf_place, in place of "st (ovl_now).l": the staged part into steinway's place (song 2 done);
; steinway to be loaded again.
snd_ovl:
	cmpi.w	#2,(music_song).l		; (the jingle, if it still plays, stopped: its own kick and chord
	bne.b	.jk				; were in the menus' half, pfload.i jk_kick, which the fight's has just
	jsr	(music_stop).l			; taken; a channel goes on looping the first word of a sample that has
.jk:	st	(ovl_now).l			; ended, and that word is code now)
snd_place:
	move.l	snd_staged(pc),d0
	beq.b	.r
	movem.l	d0/a0-a1,-(a7)
	movea.l	d0,a1
	movea.l	($404).l,a0
	adda.l	#OVL_END-OVL_AREA+64,a0
	move.l	#s_steinway+SW_LEN,d0
	sub.l	a1,d0
	lsr.l	#1,d0
	subq.l	#1,d0
.c:	move.w	(a0)+,(a1)+
	dbf	d0,.c
	st	snd_gone
	move.l	#s_strings6,(sample_ptr_7).l	; (music_start clears 4 bytes at each pointer: a pad)
	clr.l	snd_staged
	movem.l	(a7)+,d0/a0-a1
.r:	rts

; song1.i mt_song, song 2 to start: steinway back first, if a fight's sounds took its place.
snd_reload:
	ifd	ST				; (the ST: no steinway's sample)
	rts
	endc
	tst.b	snd_gone
	beq.b	.r
	sf	snd_gone
	move.l	a0,-(a7)
	lea	snd_sw(pc),a0
	jsr	(disk_load_at).l
	move.l	#s_steinway,(sample_ptr_7).l
	movea.l	(a7)+,a0
.r:	rts

; engine.i tk_fall, in place of "move.w (tm_fall).l,$3c(a5)": a5 beaten (his energy gone), reeling: the
; music stops (a sound's channel spared: song1.i mt_stop), his groan (user 2026-11-05: the round's end).
; The fall in slow motion (user: as Street Fighter's; the groan as it is): sx_slow until he lands (sx_win;
; fixes.i swap_pace: SX_SLOW times the frames an update). The groan's echo (user: if there is room: none
; needed): the tune silent, channels 0 and 3 replay it, later and quieter (sx_echo).
SX_SLOW		equ	3
ECHO_T1		equ	9			; frames after the groan: its first repeat, its volume
ECHO_V1		equ	24
ECHO_T2		equ	18			; the second
ECHO_V2		equ	10
sx_reel:
	move.w	(tm_fall).l,$3c(a5)
	jsr	(music_stop).l
	st	(sx_hush).l			; (the fight's loop restarts a stopped tune: not until
	st	sx_slow				; the knockdown's, starter.i st_music, song1.i mt_song)
	movem.l	d0/a0,-(a7)
	moveq	#SX_GROAN,d0
	cmpa.l	#D_002226,a5
	beq.b	.p
	addq.w	#1,d0
.p:	jsr	(sx_play).l
	mulu.w	#12,d0				; (its echo)
	lea	(sx_tab).l,a0
	adda.w	d0,a0
	clr.w	sx_echo_t
	move.l	a0,sx_echo_e
	movem.l	(a7)+,d0/a0
	rts

; sfx.i sx_vbl, each frame: the groan's echo, its repeats on channels 0 and 3 (held as a sound's).
sx_echo:
	move.l	sx_echo_e(pc),d0
	beq.b	.r
	movem.l	d0-d1/a0-a1,-(a7)
	movea.l	d0,a0
	addq.w	#1,sx_echo_t
	move.w	sx_echo_t(pc),d0
	moveq	#0,d1
	cmp.w	#ECHO_T1,d0
	beq.b	.tap
	cmp.w	#ECHO_T2,d0
	bne.b	.x
	clr.l	sx_echo_e
	moveq	#3,d1
.tap:	tst.w	4(a0)				; (no groan loaded)
	beq.b	.x
	lea	(sx_left).l,a1
	move.w	d1,d0
	add.w	d0,d0
	move.w	10(a0),(a1,d0.w)
	lea	(sx_pri).l,a1
	move.b	#2,(a1,d1.w)
	moveq	#ECHO_V1,d0
	tst.w	d1
	beq.b	.v
	moveq	#ECHO_V2,d0
.v:	jsr	(sx_start).l
.x:	movem.l	(a7)+,d0-d1/a0-a1
.r:	rts

; wide.i view_update, each update: a fighter's picture changed, its sounds (content/sounds.py SHOUTS: by
; the frame, the move too where given (his jump attack's while one is on, else his move's), the first
; entry that matches; past them the stock attacks' frames
; swing): the swing on channel 2, his own on 1 (not again for SX_COOL frames: a run's strides).
sx_frames:
	movem.l	d0-d3/a0-a1,-(a7)
	lea	(D_002226).l,a0
	moveq	#0,d2
	bsr.b	.one
	lea	(D_002276).l,a0
	moveq	#1,d2
	bsr.b	.one
	movem.l	(a7)+,d0-d3/a0-a1
	rts
.one:	lea	sx_last(pc),a1
	move.w	4(a0),d0			; his frame: changed?
	cmp.b	(a1,d2.w),d0
	beq.b	.rr
	move.b	d0,(a1,d2.w)
	move.w	d2,d1
	add.w	d1,d1
	lea	(slot_char).l,a1
	move.w	(a1,d1.w),d1			; his character
	bmi.b	.rr
	lea	snd_shouts(pc),a1		; (its offset a byte: build.py snd_syms)
	move.b	(a1,d1.w),d1
	adda.w	d1,a1
.f:	tst.b	(a1)				; ($FF ends: frames are below $80)
	bmi.b	.def
	cmp.b	(a1),d0
	bne.b	.nx
	move.b	1(a1),d3			; (his move too? his jump attack's while one is on, +$2A:
	beq.b	.hit				; user 2026-11-10, Kwon's kiai on his flying spin, not
	tst.w	$2a(a0)				; the straight jump's kick, the same picture)
	beq.b	.fl
	cmp.b	$2b(a0),d3
	bra.b	.mt
.fl:	cmp.b	$21(a0),d3
.mt:	bne.b	.nx
.hit:	move.b	2(a1),d3
	bra.b	.play
.rr:	rts
.nx:	addq.l	#3,a1
	bra.b	.f
.def:	moveq	#0,d3				; the stock attacks' frames: the swing
	lea	snd_swing_fr(pc),a1
.d:	move.b	(a1)+,d1
	bmi.b	.play
	cmp.b	d1,d0
	bne.b	.d
	moveq	#1,d3
.play:	btst	#0,d3
	beq.b	.ns
	moveq	#SX_SWING,d0
	jsr	(sx_play).l
.ns:	lsr.b	#4,d3				; his own: its index + 1
	beq.b	.r
	jsr	(sx_once).l			; (not again in this move, ctl.i; its wait)
	bne.b	.r
	lea	(sx_cool).l,a1
	move.b	#SX_COOL,(a1,d2.w)
	subq.b	#1,d3
	andi.w	#$f,d3				; (its index: the byte only)
	move.w	d2,d0
	mulu.w	#SX_OWN_N,d0
	add.w	d3,d0
	add.w	#SX_OWN,d0
	jsr	(sx_play).l
.r:	rts

; sfx.i sx_fall, a0 newly on his back: beaten (his knockdown's count, $40, running), the winner's line
; (sounds.py WIN: Helga's "Kneel!", Franz's "Prost!", Igor's "Davai!").
sx_win:
	tst.w	$40(a0)
	beq.b	.r
	sf	sx_slow				; (landed: the slow motion over)
	movem.l	d0-d1/a1,-(a7)
	moveq	#1,d1				; the winner's side
	cmpa.l	#D_002226,a0
	beq.b	.s
	moveq	#0,d1
.s:	move.w	d1,d0
	add.w	d0,d0
	lea	(slot_char).l,a1
	move.w	(a1,d0.w),d0
	bmi.b	.x
	lea	snd_win(pc),a1
	move.b	(a1,d0.w),d0
	beq.b	.x
	subq.b	#1,d0
	ext.w	d0
	mulu.w	#SX_OWN_N,d1
	add.w	d1,d0
	add.w	#SX_OWN,d0
	jsr	(sx_play).l
.x:	movem.l	(a7)+,d0-d1/a1
.r:	rts

; damage.i push_do (enhanced), in place of "move.w (tm_1).l,d3": d1 the blow's strength.
sx_hit:
	move.w	(tm_1).l,d3
	move.l	d0,-(a7)
	moveq	#SX_HIT,d0
	cmp.w	#2,d1
	bne.b	.b
	moveq	#SX_HEAVY,d0
.b:	cmp.w	#11,d4				; (d4 the move: damage.i DM_BOTTLE, a bottle shatters; fr_kind:
	bne.b	.p				; Tiertex's bottles, Franz's)
	cmpi.b	#FR_LOW,(fr_kind).l
	bls.b	.s
	cmpi.b	#FR_FBOT,(fr_kind).l
	bne.b	.p
.s:	moveq	#SX_OWN+SX_SHATTER,d0		; (Franz's, the attacker's side's own)
	cmpa.l	#D_002226,a6
	beq.b	.p
	addq.w	#SX_OWN_N,d0
.p:	jsr	(sx_play).l
	move.l	(a7)+,d0
	rts

; damage.i push_do (Tiertex's gameplay), in place of "move.w (tm_1).l,$3e(a5)".
sx_hit_t:
	move.w	(tm_1).l,$3e(a5)
	move.l	d0,-(a7)
	moveq	#SX_HIT,d0
	bra.b	sx_go

; blocks.i bk_pop, in place of "clr.w ($464).l".
sx_block:
	clr.w	($464).l
	move.l	d0,-(a7)
	moveq	#SX_BLOCK,d0
	bra.b	sx_go

; wide.i view_update (.lie), in place of "move.b #1,shk_y": a fighter newly on his back.
sx_fall:
	move.b	#1,(shk_y).l
	move.l	d0,-(a7)
	moveq	#SX_FALL,d0
	jsr	(sx_play).l
	jsr	(sx_win).l			; (beaten: the winner's line, sfxload.i)
	move.l	(a7)+,d0
	rts

; hkm.s L_000a8e (a knockdown, song 3 started), in place of "clr.w (music_loop).l" ("Knockdown!" over it
; until 2026-11-14: sfx.i).
sx_knock:
	clr.w	(music_loop).l
	rts
sx_go:	jsr	(sx_play).l
	move.l	(a7)+,d0
	rts

sx_echo_e:	dc.l	0			; the groan's entry, its echo pending (0: none)
sx_echo_t:	dc.w	0			; frames since it
sx_slow:	dc.b	0			; ne: the beaten one reeling, in slow motion
sx_last:	dc.b	$ff,$ff			; each side's frame, last update
	even
snd_entry:	dc.l	0,0,0			; dest, length, key (disk_load_at)
snd_sw:		dc.l	s_steinway,SW_LEN,SND_TRACK*$1800+256*20
snd_staged:	dc.l	0			; the first staged byte's place (0: none)
snd_gone:	dc.b	0			; ne: steinway's place holds a fight's sounds
	even
	include	"../build/snd_files.i"		; (build.py snd_syms)
