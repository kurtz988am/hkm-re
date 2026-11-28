	ifne	RES_PART
	even
; talk.i - what the characters say and the pre-fight text (6f, docs/step6_design.md). Included in the
; freed samples' block (samples.i). The texts: content/quotes.txt, prefight.txt, endings.txt ->
; content/quotes.py -> quotes.i (in content_data.i) and the endings on the disk (build.py).
; - The pre-fight screen (user: the scene lower, the words above it, streamed): the flag and city,
;   the story's exchange between Kwon and the enemy (who speaks first, set per enemy) one character at
;   a time, the fighters, and at the bottom the rounds in the original's red letters (best of three /
;   five; carry over: "<slot 1> IS STRONG / TIRED / WEAK", and a count line: the knockdowns each needs
;   to win).
; - Gauntlet and Versus: after each fight, the win screen (user: as the pre-fight one): on black, the
;   both fighters centred (slot 1 left; user: no flag and city), the winner celebrating (its pre-fight frame if
;   it has no win pose), the loser on the floor, the winner's quote (against that opponent if it has
;   one) streamed above it. A gauntlet won: then its ending (a page, from the disk). Story mode: its
;   own pages, as before.
; Fire skips on, the text finished or not (user).

						; the pre-fight screen's rows: the fighters' feet
						; (PF_FEET: quotes.i, content/quotes.py checks the
						; exchange clears them), the rounds' lines (12-row
	ifnd	AV
PF_STATUS	equ	169			; font, L_001822: from the
PF_COUNT	equ	186			; row after these; user: apart)
	else					; (the remaster: 173, 187, its
PF_STATUS	equ	173			; fighters 10 rows lower, user
PF_COUNT	equ	187			; 2026-11-08)
	endc
STREAM_RATE	equ	2			; frames a character
STREAM_READ	equ	175			; frames the finished exchange stays at least (user: +2 s to read it)
WIN_HOLD	equ	4*50			; frames the finished win quote stays (fire: at once)
WIN_COL		equ	15
WIN_GAP		equ	16			; pixels between the two on the win screen
	ifd	AV				; the remaster: the two that many rows higher than on the
WIN_RAISE	equ	10			; pre-fight screen (PF_FEET), a gap above a lost game's lines
	else					; (cont.i; user 2026-11-26); content/quotes.py WIN_RAISE_AV
WIN_RAISE	equ	0			; checks the quotes above clear the screen's top
	endc
	endc
	ifne	OVL_PART
	even

; $1F2C (in place of "cmpi.w #4,($434).l", jsr): the knockdowns each needs (the rule), the text, then on
; at $1FC8 past the original's strings. Drawn on the back screen, shown next; the exchange streamed on
; it from then (prefight_more).
prefight_rule:
	addq.l	#4,a7
	movem.l	d0-d7/a0-a6,-(a7)
	clr.l	str_item
	clr.l	str_until
	lea	pf_buf(pc),a1			; the status line
	bsr.w	pf_carry
	beq.b	.best
	move.w	(slot_char).l,d0		; carry over (the original's): slot 1's
	bsr.w	pf_name				; knockdowns left so far
	lea	txt_pf_strong(pc),a0
	moveq	#5,d0
	moveq	#3,d1
	cmpi.w	#4,($434).l
	bcc.b	.set
	lea	txt_pf_tired(pc),a0
	moveq	#4,d0
	moveq	#4,d1
	cmpi.w	#2,($434).l
	bcc.b	.set
	lea	txt_pf_weak(pc),a0
	moveq	#3,d0
	moveq	#5,d1
	bra.b	.set
.best:	lea	txt_pf_best3(pc),a0		; best of three / five: both the same
	moveq	#2,d0
	cmpi.w	#2,(opt_knockdowns).l
	bne.b	.b3
	lea	txt_pf_best5(pc),a0
	moveq	#3,d0
.b3:	move.w	d0,d1
.set:	move.w	d0,($434).l
	move.w	d1,($436).l
	bsr.w	pf_cat
	move.w	#PF_STATUS*40,d0
	bsr.w	pf_line
	bsr.w	pf_carry			; carry over: the count line
	beq.b	.talk
	lea	pf_buf(pc),a1
	lea	txt_pf_towin(pc),a0
	bsr.w	pf_cat
	move.w	(slot_char).l,d0
	move.w	($436).l,d1
	bsr.w	pf_count
	move.b	#' ',(a1)+
	move.b	#' ',(a1)+
	move.w	(slot_char+2).l,d0
	move.w	($434).l,d1
	bsr.w	pf_count
	move.w	#PF_COUNT*40,d0
	bsr.w	pf_line
.talk:	tst.w	(game_mode).l			; the story: the exchange, streamed once shown
	bne.b	.x
	move.w	($42e).l,d0
	cmp.w	#10,d0
	bcc.b	.x
	lsl.w	#2,d0
	lea	(prefight_table).l,a0
	movea.l	(a0,d0.w),a0
	ifd	AV
	bsr.w	tx_stream			; (the remaster's: packed, its items unpacked: tx_buf)
	endc
	movea.l	($404).l,a1			; (the screen shown next)
	ifeq	PF_SHD
	moveq	#0,d0				; (black behind: no shadow; the remaster's always, hkm.s)
	endc
	bsr.w	stream_start
.x:	movem.l	(a7)+,d0-d7/a0-a6
	jmp	(L_001fc8).l

pf_carry:					; ne: KNOCKDOWNS CARRY OVER applies (not versus)
	tst.w	(opt_knockdowns).l
	bne.b	.no
	cmpi.w	#GM_VERSUS,(game_mode).l
	beq.b	.no
	moveq	#1,d0
	rts
.no:	moveq	#0,d0
	rts

; a1 = the end of the line so far (pf_buf: capitals, digits, spaces), d0 = its row's offset: drawn
; centred on the back screen in the original's letters (L_001822: A-Z 0-25, digits 26-35, space 36).
pf_line:
	ifd	AV
	movea.l	($404).l,a0
pf_line_a0:					; (the remaster: a0 = the screen; cont.i's lines on the one shown)
	endc
	move.b	#$ff,(a1)
	lea	pf_buf(pc),a1
.c:	move.b	(a1),d1
	cmp.b	#$ff,d1
	beq.b	.go
	cmp.b	#' ',d1
	bne.b	.n
	moveq	#$24,d1
	bra.b	.p
.n:	cmp.b	#'A',d1
	bcs.b	.d
	sub.b	#'A',d1
	bra.b	.p
.d:	sub.b	#'0'-$1a,d1
.p:	move.b	d1,(a1)+
	bra.b	.c
.go:
	ifnd	AV
	movea.l	($404).l,a0
	endc
	adda.w	d0,a0
	lea	pf_buf(pc),a1
	jmp	(L_001822).l

; a1 -> the line: d0 = character, d1 = knockdowns: "NAME n" added.
pf_count:
	bsr.b	pf_name
	move.b	#' ',(a1)+
	add.b	#'0',d1
	move.b	d1,(a1)+
	rts

; a1 -> the line: d0 = character, its name added.
pf_name:
	lsl.w	#2,d0
	lea	(char_names).l,a0
	movea.l	(a0,d0.w),a0
pf_cat:						; a1 -> the line: a0 = text added
	move.b	(a0)+,(a1)+
	bne.b	pf_cat
	subq.l	#1,a1
	rts

; qol.i prefight_wait, in place of its "tst.w (music_playing).l" (ne: the screen stays): the
; exchange streamed on; the screen stays while it streams, then STREAM_READ frames, and while the
; jingle plays.
prefight_more:
	move.l	d0,-(a7)
	bsr.w	stream_tick
	bne.b	.r
	tst.w	(music_playing).l
	bne.b	.r
	move.l	(vbl_count).l,d0
	cmp.l	str_until(pc),d0
	bcs.b	.ne
	moveq	#0,d0
	bra.b	.r
.ne:	moveq	#1,d0
.r:	movem.l	(a7)+,d0			; (movem keeps the flags)
	rts

; qol.i prefight_wait, fire (in place of "jsr music_stop"): the jingle skipped, the text's rest
; shown at once (user), then on.
prefight_skip:
	bsr.w	stream_flush
	clr.l	str_until
	jmp	(music_stop).l

; The text still to stream, all at once (fire on the pre-fight or win screen: user).
stream_flush:
.l:	clr.l	str_next
	bsr.w	stream_tick
	bne.b	.l
	rts

; ---- text, a character at a time ----------------------------------------------------------------
; a0 = items (offset.w, colour.w, string, 0, even; -1 ends them), a1 = the screen, d0.b = set: each
; character with a shadow a row lower (colour 1: black on every stage; PF_SHD, the remaster's: each, no
; d0: on PF_BG, shd_text). Streamed by stream_tick.
stream_start:
	clr.l	str_item
	clr.l	str_until
	cmpi.w	#-1,(a0)
	beq.b	.r
	move.l	a0,str_item
	pea	4(a0)
	move.l	(a7)+,str_ch
	move.l	a1,str_scr
	ifeq	PF_SHD
	move.b	d0,str_shadow
	endc
	move.l	(vbl_count).l,str_next
.r:	rts

; Each frame or more often: the next character when its time has come. ne: more to come.
stream_tick:
	movem.l	d0-d4/a0-a2,-(a7)
	tst.l	str_item
	beq.w	.none
	move.l	(vbl_count).l,d0
	cmp.l	str_next(pc),d0
	bcs.w	.more
	addq.l	#STREAM_RATE,d0
	move.l	d0,str_next
	movea.l	str_item(pc),a2
	movea.l	str_ch(pc),a0
	move.b	(a0)+,d1
	bne.b	.draw
	move.l	a0,d0				; the next item (strings end on an even address)
	addq.l	#1,d0
	and.w	#~1,d0
	movea.l	d0,a2
	cmpi.w	#-1,(a2)
	beq.b	.end
	move.l	a2,str_item
	pea	4(a2)
	move.l	(a7)+,str_ch
	bra.b	.more
.end:	clr.l	str_item			; all shown: it stays a while
	move.l	(vbl_count).l,d0
	add.l	#STREAM_READ,d0
	move.l	d0,str_until
	bra.b	.none
.draw:	move.l	a0,str_ch
	move.b	d1,str_one
	move.l	a0,d0				; its place: the item's + its index
	sub.l	a2,d0
	subq.l	#5,d0
	add.w	(a2),d0
	movea.l	str_scr(pc),a1
	adda.w	d0,a1
	ifne	PF_SHD
	move.w	2(a2),d3
	lea	str_one(pc),a0
	bsr.w	shd_text
	else
	move.w	2(a2),d4
	lea	str_one(pc),a0
	tst.b	str_shadow
	beq.b	.ns
	moveq	#1,d3
	lea	40(a1),a1
	bsr.w	text_over
	lea	-40(a1),a1
	lea	str_one(pc),a0
.ns:	move.w	d4,d3
	bsr.w	text_over
	endc
.more:	moveq	#1,d0
	bra.b	.x
.none:	moveq	#0,d0
.x:	movem.l	(a7)+,d0-d4/a0-a2
	rts

	ifne	PF_SHD
; The remaster's texts on PF_BG (the streamed ones, the pre-fight screen's city: select.i prefight_flag): as
; text_over, a black shadow a row lower first (colour 1: black on every stage; user 2026-11-26).
shd_text:
	movem.l	d3/a0,-(a7)
	moveq	#1,d3
	lea	40(a1),a1
	bsr.b	text_over
	lea	-40(a1),a1
	movem.l	(a7)+,d3/a0
	endc
; a0 = string (0-terminated), a1 = its first byte in plane 1 of a screen, d3 = colour: as content.i
; plane4_text, over what is there (each glyph's pixels set to the colour in every plane).
; Returns a0 after the terminator.
text_over:
	movem.l	d0-d2/d4/a1-a3,-(a7)
.ch:	moveq	#0,d1
	move.b	(a0)+,d1
	beq.b	.end
	sub.w	#$20,d1
	lsl.w	#3,d1
	lea	(bio_font).l,a3
	adda.w	d1,a3
	moveq	#0,d4				; plane
.pl:	move.w	d4,d0
	mulu.w	#$1f40,d0
	lea	(a1,d0.l),a2
	moveq	#8-1,d2
	move.l	a3,-(a7)
.gl:	move.b	(a3)+,d0
	btst	d4,d3
	bne.b	.set
	not.b	d0
	and.b	d0,(a2)
	bra.b	.nx
.set:	or.b	d0,(a2)
.nx:	lea	40(a2),a2
	dbf	d2,.gl
	movea.l	(a7)+,a3
	addq.w	#1,d4
	cmp.w	#4,d4
	bcs.b	.pl
	addq.l	#1,a1
	bra.b	.ch
.end:	movem.l	(a7)+,d0-d2/d4/a1-a3
	rts

; ---- after the fight ----------------------------------------------------------------------------
; d0 = the winner's slot (0, 1), d1 = 1: faded out at the end, 0: kept on display through the next
; fight's load (content.i story_after_load fades it): the win screen. Fire (a fresh press) moves on.
win_scene:
	movem.l	d0-d7/a0-a6,-(a7)
	move.b	d1,(story_inline).l
	move.w	d0,ws_winner			; the winner's slot (the game's routines use d0-d7)
	jsr	(L_001ca8).l			; the fight's last screen out (both screens cleared)
	move.w	ws_winner(pc),d7
	clr.w	(D_0022c6+6).l			; no sparks, no thrown object
	clr.w	(D_002316+6).l
	clr.w	(D_002366+6).l
	lea	(D_002226).l,a3			; their frames: the winner's win pose, the loser
	lea	(D_002276).l,a4			; on the floor
	moveq	#8,d0
	moveq	#8,d1
	lea	(slot_char).l,a0
	lea	(win_frame).l,a1
	move.w	d7,d2
	add.w	d2,d2
	move.w	(a0,d2.w),d2
	move.b	(a1,d2.w),d2
	tst.w	d7
	bne.b	.w2
	move.w	d2,d0
	bra.b	.fr
.w2:	move.w	d2,d1
.fr:	move.w	d0,$4(a3)
	move.w	d1,$4(a4)
	clr.w	$8(a3)				; slot 1 left, as on the pre-fight screen; facing
	move.w	#1,$8(a4)			; each other
	move.w	#PF_FEET-WIN_RAISE,$2(a3)
	move.w	#PF_FEET-WIN_RAISE,$2(a4)
	movea.l	a3,a6				; centred: widths d4, d5 (pixels)
	bsr.w	ws_entry
	move.w	2(a5),d4
	lsl.w	#4,d4
	movea.l	a4,a6
	bsr.w	ws_entry
	move.w	2(a5),d5
	lsl.w	#4,d5
	move.w	#320-WIN_GAP,d0			; left: (320 - all) / 2, on 8 pixels
	sub.w	d4,d0
	sub.w	d5,d0
	lsr.w	#4,d0
	move.w	d0,(a3)				; (x: 8-pixel units)
	lsl.w	#3,d0				; right: its last pixel at x * 8 + 15 (facing left)
	add.w	d4,d0
	add.w	#WIN_GAP,d0
	add.w	d5,d0
	sub.w	#16,d0
	lsr.w	#3,d0
	move.w	d0,(a4)
	move.w	(a3),d0				; (turbo draws by px: the same place)
	lsl.w	#7,d0
	move.w	d0,$4c(a3)
	move.w	(a4),d0
	lsl.w	#7,d0
	move.w	d0,$4c(a4)
	jsr	(L_00242e).l			; the two on black (no flag: the quote goes there; the
						; remaster: on PF_BG, content.i story_palette)
	move.w	ws_winner(pc),d7
	lea	(D_002226).l,a6			; the quote above the winner (a6)
	tst.w	d7
	beq.b	.q
	lea	(D_002276).l,a6
.q:	bsr.w	win_quote
	ifnd	AV
	lea	($68002).l,a0			; the stage's palette, colour 0 black (posted: the
	else
	lea	(stage_pal+2).l,a0		; (the remaster: wide.i)
	endc
	lea	(page_pal).l,a1			; next load changes the stage's)
	moveq	#16-1,d0
.pal:	move.w	(a0)+,(a1)+
	dbf	d0,.pal
	moveq	#BIO_FADE_STEPS,d5
	jsr	(story_palette).l
	jsr	(swap_screens_wait_vbl).l
	lea	(win_items).l,a0
	movea.l	($408).l,a1
	ifeq	PF_SHD
	moveq	#0,d0				; (black behind: no shadow; the remaster's always, hkm.s)
	endc
	bsr.w	stream_start
	move.w	#-1,ws_prev			; (fire held from the fight: released first)
	ifd	AV
; The remaster's wait (user 2026-11-26: continues, cont.i): a lost game's (lost_scene: slot 2 the winner, not
; versus) d5 set; with a continue left (cont_left) the count, d6 its end (vbl_count: a second a digit on the ST
; too, whose waits for a frame can take two), d4 the digit shown: "PRESS FIRE TO CONTINUE" and the digits
; (cont.i cs_fire, cs_count), a fresh press of either button or Return a continue (the scene kept on display
; through the load: story_view_on), the count out or Esc the end; with none left GAME OVER at once, as the quote
; streams (cont.i cs_go; user 2026-11-26), the same keys skipping the scene (Esc at once); a lost game's end
; GAME OVER held (cont.i cs_over).
	moveq	#0,d5
	moveq	#0,d6
	move.w	ws_winner(pc),d0
	beq.b	.loop
	cmpi.w	#GM_VERSUS,(game_mode).l
	beq.b	.loop
	moveq	#1,d5
	ifnd	ST				; (absolute short below $8000, the code's and data's in
	tst.w	(cont_left).w			; Tiertex's pockets on the Amiga, cont.i; the ST's here,
	else					; cont_left in the resident tail)
	tst.w	(cont_left).l
	endc
	bne.b	.cs
	CS_CALL	cs_go				; (none left)
	bra.b	.loop
.cs:	move.l	(vbl_count).l,d6
	add.l	#CS_COUNT,d6
	moveq	#-1,d4
	CS_CALL	cs_fire
.loop:	jsr	(wait_vbl).l
	bsr.w	stream_tick
	bne.b	.cnt
	tst.l	d6				; (the count: no WIN_HOLD)
	bne.b	.cnt
	tst.l	str_until			; finished: WIN_HOLD frames
	beq.b	.cnt
	move.l	(vbl_count).l,d0
	sub.l	str_until(pc),d0
	add.l	#STREAM_READ,d0
	cmp.l	#WIN_HOLD,d0
	bcc.b	.out
.cnt:	tst.l	d6
	beq.b	.in
	move.l	d6,d0				; its frames left: the digit (frames - 1) / 50
	sub.l	(vbl_count).l,d0
	ble.b	.out				; (the count out)
	subq.l	#1,d0
	divu.w	#50,d0
	cmp.w	d4,d0
	beq.b	.in
	move.w	d0,d4
	CS_CALL	cs_count
.in:	jsr	(L_002146).w			; (its d0, d1, d7)
	moveq	#0,d0
	tst.w	d5				; a lost game's, the count's or none left: Esc its end
	beq.b	.p1				; (GAME OVER), the second button as fire (critic 2026-11-26)
	tst.b	(D_0013de+KEY_ESC).w
	bne.b	.out
	tst.b	(fire2_down).l
	bne.b	.f
.p1:	btst	#4,($401).w
	bne.b	.f
	tst.b	(D_0013de+KEY_RETURN).w
	bne.b	.f
	jsr	(p2_fire).l			; versus: player 2's fire too (user)
	beq.b	.nf
.f:	moveq	#1,d0
.nf:	move.w	ws_prev(pc),d1
	move.w	d0,ws_prev
	not.w	d1
	and.w	d1,d0
	beq.w	.loop
	tst.l	d6
	beq.b	.out
	moveq	#0,d5				; a continue: no GAME OVER, the scene kept
	sf	(story_inline).l
.out:	bsr.w	stream_flush			; (fire: the rest of the quote at once)
	clr.l	str_item
	tst.w	d5
	beq.b	.end
	CS_CALL	cs_over
.end:	tst.b	(story_inline).l
	beq.b	.keep
	jsr	(story_out).l
	bra.b	.x
.keep:	st	(story_view_on).l
.x:	movem.l	(a7)+,d0-d7/a0-a6
	rts
	else
.loop:	jsr	(wait_vbl).l
	bsr.w	stream_tick
	bne.b	.in
	tst.l	str_until			; finished: WIN_HOLD frames
	beq.b	.in
	move.l	(vbl_count).l,d0
	sub.l	str_until(pc),d0
	add.l	#STREAM_READ,d0
	cmp.l	#WIN_HOLD,d0
	bcc.b	.out
.in:	movem.l	d7/a6,-(a7)			; fire: on at once
	jsr	(L_002146).l
	movem.l	(a7)+,d7/a6
	moveq	#0,d0
	btst	#4,($401).l
	bne.b	.f
	tst.b	(D_0013de+KEY_RETURN).l
	bne.b	.f
	jsr	(p2_fire).l			; versus: player 2's fire too (user)
	beq.b	.nf
.f:	moveq	#1,d0
.nf:	move.w	ws_prev(pc),d1
	move.w	d0,ws_prev
	not.w	d1
	and.w	d1,d0
	beq.b	.loop
.out:	bsr.w	stream_flush			; (fire: the rest of the quote at once)
	clr.l	str_item
	tst.b	(story_inline).l
	beq.b	.keep
	jsr	(story_out).l
	bra.b	.x
.keep:	st	(story_view_on).l
.x:	movem.l	(a7)+,d0-d7/a0-a6
	rts
	endc

	ifd	AV
; versus.i fight_lost (the remaster, user 2026-11-26), the story or the gauntlet: slot 1 lost (else the line-up
; beaten, the story won: back at once): the winner's win scene (the story's losses too); a continue taken
; (win_scene's story_view_on: on display through the load, content.i story_after_load fades it): the same fight
; from the game's loop (hkm.s L_0008b0: the same $42E, stage and pair, no fighter loaded), from round 1, Kwon's
; knockdowns as at a game's start (carry over; the other rules set them each fight: prefight_rule), the score
; kept (user: no reset). Else back: the game's end (Tiertex's high score, the scores page).
lost_scene:
	tst.w	(D_002226+$40).w
	beq.b	.r
	sf	(story_view_on).l		; (win_scene sets it for a continue only)
	moveq	#1,d0				; the winner: slot 2
	moveq	#1,d1				; faded out (a continue: kept)
	bsr.w	win_scene
	tst.b	(story_view_on).l
	beq.b	.r
	ifnd	ST
	subq.w	#1,(cont_left).w
	else
	subq.w	#1,(cont_left).l
	endc
	move.w	#5,($434).w
	lea	($7f8).w,a7			; (the stack as the game's loop has it)
	jmp	(L_0008b0).w
.r:	rts
	ifd	ST
CONT_PART	set	2				; (the ST's: the menus' half; the Amiga's in Tiertex's free pockets,
	include	"cont.i"			; hkm.s)
CONT_PART	set	3
	include	"cont.i"
	endc
	endc

; a6 = a fighter: a5 = its frame's entry (+2 width in words, +4 rows, +6 rows above the feet).
ws_entry:
	movea.l	(cur_player_frames).l,a5
	cmpa.l	#D_002226,a6
	beq.b	.t
	movea.l	(cur_enemy_frames).l,a5
.t:	move.w	$4(a6),d0
	lsl.w	#3,d0
	adda.w	d0,a5
	rts

; a6 = the winner (x, y, frame, facing set): its quote (against the loser if it has one) into
; win_items, each line centred above it.
win_quote:
	movem.l	d0-d7/a0-a5,-(a7)
	lea	(slot_char).l,a0		; the winner's list: (loser, quote) .., -1, its own
	move.w	(a0),d3
	move.w	2(a0),d4
	cmpa.l	#D_002226,a6
	beq.b	.s
	exg	d3,d4
.s:	lea	(win_table).l,a0
	lsl.w	#2,d3
	movea.l	(a0,d3.w),a0
.find:	move.w	(a0)+,d2
	bmi.b	.got
	cmp.w	d4,d2
	beq.b	.got
	addq.l	#4,a0
	bra.b	.find
.got:	movea.l	(a0),a2				; the quote: lines.w, then the lines
	bsr.b	ws_entry
	move.w	(a6),d0				; its middle (pixels), and its top row
	lsl.w	#3,d0
	move.w	2(a5),d1
	lsl.w	#3,d1				; (half its width)
	tst.w	$8(a6)
	beq.b	.r
	add.w	#16,d0				; (facing left: it ends at x * 8 + 16)
	sub.w	d1,d0
	sub.w	d1,d0
.r:	add.w	d1,d0
	lsr.w	#3,d0
	move.w	d0,d6				; d6: the middle's column
	move.w	$2(a6),d5
	sub.w	6(a5),d5
	sub.w	4(a5),d5
	jsr	(stage_dy).l
	sub.w	d0,d5
	move.w	(a2)+,d2			; lines
	move.w	d2,d0
	mulu.w	#9,d0
	sub.w	d0,d5
	subq.w	#4,d5				; d5: the first line's row
	lea	(win_items).l,a1
	subq.w	#1,d2
	ifd	AV
.line:	movea.l	a1,a3				; the remaster's line, packed: unpacked at its place in the
	addq.l	#4,a1				; item first (tx_line: a2 on to the next, a1 past its 0)
	bsr.w	tx_line
	move.l	a1,d0				; its length
	sub.l	a3,d0
	subq.w	#5,d0
	else
.line:	movea.l	a2,a0				; its length
.len:	tst.b	(a0)+
	bne.b	.len
	move.l	a0,d0
	sub.l	a2,d0
	subq.w	#1,d0
	endc
	lsr.w	#1,d0
	move.w	d6,d1				; its column: centred, kept on the screen
	sub.w	d0,d1
	bpl.b	.c1
	moveq	#0,d1
.c1:	add.w	d0,d0
	add.w	d1,d0
	cmp.w	#40,d0
	bls.b	.c2
	sub.w	#40,d0
	sub.w	d0,d1
.c2:	move.w	d5,d0
	mulu.w	#40,d0
	add.w	d1,d0
	ifd	AV
	move.w	d0,(a3)+			; the item: offset, colour (its line there already)
	move.w	#WIN_COL,(a3)
	else
	move.w	d0,(a1)+			; the item: offset, colour, the line
	move.w	#WIN_COL,(a1)+
.cp:	move.b	(a2)+,(a1)+
	bne.b	.cp
	endc
	move.l	a1,d0
	addq.l	#1,d0
	and.w	#~1,d0
	movea.l	d0,a1
	add.w	#9,d5
	dbf	d2,.line
	move.w	#-1,(a1)
	movem.l	(a7)+,d0-d7/a0-a5
	rts

	ifd	AV
; ---- the remaster's texts, packed (content/textpack.py: defeats_av.i, quotes_av.i; user 2026-11-14: the text
; room full, "then we'll do 3", a tighter format at the code compaction; 2026-11-15) -------------------------
; a2 -> a packed line (characters; a byte from $80 a pair, of characters or of pairs: tx_pairs; 0 ends it),
; a1 -> its place: unpacked there with its 0, a2 and a1 past them. Uses d0, a0.
tx_line:
	lea	tx_pairs(pc),a0
.n:	moveq	#0,d0
	move.b	(a2)+,d0
	beq.b	.end
	bsr.b	tx_put
	bra.b	.n
.end:	clr.b	(a1)+
	rts
tx_put:	tst.b	d0				; d0 a character, or a pair: its first, then its second
	bmi.b	.pair
	move.b	d0,(a1)+
	rts
.pair:	add.b	d0,d0				; (its entry: 2 bytes)
	move.w	d0,-(a7)
	move.b	(a0,d0.w),d0
	bsr.b	tx_put
	move.w	(a7)+,d0
	move.b	1(a0,d0.w),d0
	bra.b	tx_put

; a2 -> a page's packed items (each its row, its column | its colour's number << 6 (tx_cols), its line packed;
; $FF ends them), a1 -> where to, d1 = 0: items of offset.w, colour.w (the streams'), else of offset.w,
; colour.w, row.w (content.i story_page's): written out as they were stored before (each line's 0, its even
; address), their -1 after them. Uses d0, d2-d4, a0-a2.
tx_items:
.item:	moveq	#0,d2
	move.b	(a2)+,d2			; the row
	cmp.b	#$ff,d2
	beq.b	.end
	moveq	#0,d3
	move.b	(a2)+,d3			; the column, the colour's number
	moveq	#$3f,d0
	and.w	d3,d0
	move.w	d2,d4
	mulu.w	#40,d4
	add.w	d0,d4
	move.w	d4,(a1)+			; its offset
	lsr.w	#6,d3
	add.w	d3,d3
	lea	tx_cols(pc),a0
	move.w	(a0,d3.w),(a1)+			; its colour
	tst.w	d1
	beq.b	.t
	move.w	d2,(a1)+			; its row
.t:	bsr.b	tx_line
	clr.b	(a1)				; (the line's even address, as "even" left it)
	move.l	a1,d0
	addq.l	#1,d0
	and.w	#~1,d0
	movea.l	d0,a1
	bra.b	.item
.end:	move.w	#-1,(a1)
	rts

; The pre-fight exchange: a0 -> its packed items: a0 -> them unpacked (tx_buf: scratch, filled before each
; use, in the menus' half as the items were).
tx_stream:
	movem.l	d0-d4/a1-a2,-(a7)
	movea.l	a0,a2
	lea	tx_buf(pc),a1
	moveq	#0,d1
	bsr.b	tx_items
	lea	tx_buf(pc),a0
	movem.l	(a7)+,d0-d4/a1-a2
	rts

; content.i show_defeat: a5 -> a defeat page's record past its enemy (its frame's 12 bytes, then its packed
; items): a5 -> the record unpacked (tx_buf).
tx_defeat:
	movem.l	d0-d4/a0-a2,-(a7)
	movea.l	a5,a2
	lea	tx_buf(pc),a1
	movea.l	a1,a5
	move.l	(a2)+,(a1)+			; (the frame: its sheet offset, bytes, rows, place, number)
	move.l	(a2)+,(a1)+
	move.l	(a2)+,(a1)+
	moveq	#1,d1
	bsr.b	tx_items
	movem.l	(a7)+,d0-d4/a0-a2
	rts
tx_buf:	dcb.b	TX_BUF_LEN,0			; (the longest page's: textpack.py)
	endc

; A gauntlet won (slot 1's): its ending, loaded from the disk into slot 2's area (no fight
; follows: attract_menu marks the area as used), faded out after the wait.
ending_page:
	ifd	AV
	move.w	(slot_char).l,d0		; the remaster: its end screen (src/endscr.i, its own file: a
						; picture, the text typed under it; user 2026-11-14)
; d0 = an ending (0-10 a gauntlet's winner, 11 the story's: qol.i next_enemy), the page before it still on
; display (kept: win_scene's, show_defeat's d1 = 0): the end screens' file loaded into slot 2's area (no
; fight follows) and called.
ending_go:
	movem.l	d0-d7/a0-a6,-(a7)
	lea	ending_entry(pc),a0
	jsr	(disk_load_at).l
	jsr	(ES_AT).l
	move.l	#-1,(slot_loaded).l		; (its memory was both fighters' areas: each packed again should
						; a fight follow, as with the debug mode's next enemy chosen in
						; Merkeva's fight: the next fight drew Kwon from what the end
						; screen left, a Guru: user 2026-11-15)
	movem.l	(a7)+,d0-d7/a0-a6
ending_back:					; (emu/endscr_check.py stops here)
	rts
	else
	movem.l	d0-d7/a0-a6,-(a7)
	lea	ending_load(pc),a0
	jsr	(disk_load).l
	move.b	#1,(story_inline).l
	move.l	#STORY_HOLD,(story_hold).l
	lea	(ENDING_BUF).l,a5		; a word offset per character, then the pages
	move.w	(slot_char).l,d0
	add.w	d0,d0
	adda.w	(a5,d0.w),a5
	lea	(KWON_DIR).l,a3
	jsr	(story_page).l
	movem.l	(a7)+,d0-d7/a0-a6
	rts
	endc
	endc
	ifne	RES_PART
	even

	ifd	AV
ending_entry:	dc.l	ES_AT,ES_DISK,ES_OFS	; the end screens' file: to, its sectors on the disk, its place there
	else					; (build.py: the disk's last sectors)
ending_load:	dc.l	ENDING_BUF,ENDINGS_LEN
		dc.w	ENDINGS_TRACK
	endc
txt_pf_strong:	dc.b	' IS STRONG',0
txt_pf_tired:	dc.b	' IS TIRED',0
txt_pf_weak:	dc.b	' IS WEAK',0
txt_pf_best3:	dc.b	'BEST OF THREE',0
txt_pf_best5:	dc.b	'BEST OF FIVE',0
txt_pf_towin:	dc.b	'KNOCKDOWNS TO WIN  ',0
pf_buf:		dcb.b	42,0			; a pre-fight line
	even
str_item:	dc.l	0			; the streamed text: its item (0: none) ...
str_ch:		dc.l	0			; ... its next character
str_scr:	dc.l	0			; the screen
str_next:	dc.l	0			; when the next character is due (vbl_count)
str_until:	dc.l	0			; finished: the screen stays until then
str_shadow:	dc.b	0			; (PF_SHD: unused, kept: the Amiga's OVL_AREA stays, build.py snd_check)
str_one:	dc.b	0,0			; the character drawn (a string)
	even
ws_prev:	dc.w	0
ws_winner:	dc.w	0			; the win screen's winner: slot 0, 1
win_items:	dcb.b	4*(4+24),0		; the win quote's items (WIN_LINES lines)
	dc.w	-1
	endc
