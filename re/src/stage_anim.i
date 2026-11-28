; stage_anim.i - a stage's animation from the extra RAM (the remaster, its ANIM: build.py's profile; user
; 2026-11-15: "Are you absolutely positive that background animations cannot be one of the optional features we
; could use the extra memory for?"; docs/memory_plan.md 7, docs/background_fx.md C). The stage's picture is 4
; plain planes in chip RAM (wide.i WIDE_PIX), copied to the screen every update: a patch's next frame is copied
; into it by the 68000 from the stage's animation file (content/stage_anim.py: its format), which lives in the
; extra RAM: ANIM_ROOM bytes off the block's end (cache.i cache_on, the first time: sa_buf), loaded there
; with the stage (starter.i starter_load: through the loader, so kept by the cache as any file). No block (a stock
; A500), or no file for the stage: nothing. No chip RAM used; resident, in song 1's place (hkm.s).
ANIM_ROOM	equ	$6000			; (24 KB: a strip the stage's width, 24 rows, 3 frames is 17 KB)
SA_BUDGET	equ	700			; words copied in an update at most (content/stage_anim.py BUDGET: measured
						; 2026-11-15, 640 in an update no late frame, 2,880 one in 7% of them)

; cache.i cache_on, the first time (d0 = the block's size, enough for the cache): the animation's room off its
; end, if it has that much more.
sa_room:
	cmp.l	#CACHE_MIN+ANIM_ROOM+CUE_ROOM,d0
	bcs.b	.r
	sub.l	#ANIM_ROOM+CUE_ROOM,d0		; (and past it the hit cues' sizes: cue_size.i)
	move.l	d0,($f4).w
	add.l	($f0).w,d0
	move.l	a0,-(a7)
	lea	sa_buf(pc),a0
	move.l	d0,(a0)
	movea.l	(a7)+,a0
.r:	rts

; starter.i starter_load (wide.i wide_load, the stage in): its animation's file, if it has one (sa_keys) and
; the block is there.
sa_load:
	movem.l	d0-d6/a0-a5,-(a7)
	lea	sa_at(pc),a1
	clr.l	(a1)
	ifnd	ST
	jsr	(cache_on).l
	beq.w	.chip
	move.l	sa_buf(pc),d1			; (0: the block too small for its room)
	beq.w	.chip
	jsr	(cue_load).l			; (the hit cues' sizes, once: cue_size.i)
	else					; (the ST: a 1040's, user 2026-11-19: the file at ST_ANIM, the
	tst.b	(ST_BIG).l			; changes shown through ST_XPATCH; the sky's clouds and fliers
	beq.w	.r				; taken from the block first, st_abi.i)
	ifd	ST_NOANIM			; (a test build: none, to compare)
	bra.w	.r
	endc
	jsr	(ST_XSTAGE).l
	move.l	#ST_ANIM,d1
	endc
	lea	sa_keys(pc),a0
.t:	move.w	(a0)+,d0			; the stage ($416), its file's key
	bmi.w	.chip
	cmp.w	($416).l,d0
	beq.b	.got
	addq.l	#4,a0
	bra.b	.t
.got:	lea	sa_entry(pc),a1
	move.l	d1,(a1)
	move.l	(a0),8(a1)
	movea.l	a1,a0
	jsr	(disk_load_at).l
	lea	sa_at(pc),a1
	move.l	d1,(a1)
.whole:	movea.l	d1,a4				; its frames made whole: each stored as its difference from the
	lea	2(a4),a0			; stage's own pixels (the picture just loaded: wide.i wide_load)
	move.w	(a4),d4
	bra.b	.n
.p:	moveq	#0,d0
	move.w	12(a0),d0
	lea	(a4,d0.l),a1			; a1: the patch's frames
	move.w	14(a0),d5			; (how many)
	subq.w	#1,d5
.f:	lea	(WIDE_PIX).l,a2
	adda.w	(a0),a2
	moveq	#4-1,d3
.pl:	movea.l	a2,a3
	move.w	4(a0),d2
	subq.w	#1,d2
.row:	movea.l	a3,a5
	move.w	2(a0),d6
	subq.w	#1,d6
.w:	move.w	(a5)+,d0
	eor.w	d0,(a1)+
	dbf	d6,.w
	lea	WIDE_ROW(a3),a3
	dbf	d2,.row
	adda.l	#WIDE_PS,a2
	dbf	d3,.pl
	dbf	d5,.f
	lea	16(a0),a0
.n:	dbf	d4,.p
	ifd	ST				; (the ST: its rider, if any, drawn by st_xram.s, st_abi.i)
	movea.l	a4,a0
	jsr	(ST_XRIDER).l
	endc
.r:	movem.l	(a7)+,d0-d6/a0-a5
	rts
.chip:
	ifd	ST				; (the ST: no chip parts: a 520 has none)
	bra.b	.r
	else
	moveq	#0,d1				; no extra RAM, or no file there for the stage: its part for a
	move.w	(SKY_AT+SKY_MAX-2).l,d1		; stock A500, if any, at the end of its sky block, chip RAM (its
	beq.b	.r				; last word its offset there: build.py wide_file; user 2026-11-16:
	add.l	#SKY_AT,d1			; "fit the planes, camera flashes, and the small neons you suggest
	lea	sa_at(pc),a1			; into an A500's Chip RAM")
	move.l	d1,(a1)
	bra.b	.whole
	endc

; fixes.i swap_pace, an update's end (its work done, before the wait for its frame): each patch's step's time; at its end the next
; step's frame copied into the stage's picture, SA_BUDGET words an update in all (a patch past them waits an
; update). A patch (content/stage_anim.py), 16 bytes: its offset in a plane,
; its words a row, its rows, its sequence, the step it is at, the updates left of it, its frames, their count;
; a step 4 bytes: its frame, its flags (content/stage_anim.py FLAGS), its updates; $FF ends a sequence, its word the step to go on from.
sa_tick:
	move.l	sa_at(pc),d0
	beq.w	.r
	ifnd	ST
	move.l	(vbl_count).l,d0		; only in an update with time to spare: its work done a whole frame
	sub.l	(last_swap).l,d0		; before its own (2 of a fight's 3; measured 2026-11-15: at the
	moveq	#0,d1				; update's start the copies made 1 to 3 updates in 1,000 a frame
	move.w	(frames_per_pass).l,d1		; late); else every step an update longer. Never in a loop of a
	subq.l	#1,d1				; frame a pass (fixes.i swap_pace: the knockdown's banner's, user
	cmp.l	d1,d0				; 2026-11-16: the tank firing under it, three times as fast, the
	bcc.w	.r				; screen seemed to flash)
	else					; (the ST, user 2026-11-19: "only if the pace still holds": by the
	bsr.w	sa_left				; lines left before the update's frame, sa_left: the patches with
	cmpi.w	#SA_MIN,d0			; SA_MIN at least; the rider, the clouds and fliers with what their
	blt.w	.r				; work takes, st_xram.s xr_sky)
	endc
	move.l	sa_at(pc),d0
	movem.l	d1-d7/a0-a5,-(a7)
	movea.l	d0,a4				; a4: the file
	ifnd	ST				; (the ST: its rider drawn by st_xram.s xr_sky, from the clean copy)
	bsr.w	sa_unride			; (the rider's last place: the stage's own pixels again)
	endc
	lea	2(a4),a0			; a0: its patches
	move.w	(a4),d4
	move.w	#SA_BUDGET,d7			; d7: the words this update may still copy
	bra.w	.n
.p:	subq.w	#1,10(a0)			; its step's updates left
	bne.w	.nx
	move.w	2(a0),d1			; its frame's words: 4 planes x rows x words a row
	mulu.w	4(a0),d1
	lsl.w	#2,d1
	sub.w	d1,d7
	bcc.b	.go
	add.w	d1,d7				; (past this update's: the next update, its step a moment
	addq.w	#1,10(a0)			; longer)
	bra.w	.nx
.go:	moveq	#0,d0
	move.w	8(a0),d0			; its next step
	addq.w	#4,d0
	cmpi.b	#$ff,(a4,d0.l)
	bne.b	.s
	move.w	2(a4,d0.l),d0			; (the sequence's end: the step it names, its first or a later)
.s:	move.w	d0,8(a0)
	lea	(a4,d0.l),a1			; the step
	move.w	2(a1),10(a0)			; its updates
	move.b	1(a1),d0			; its flags: the screen's shake, a boom, its length at random
	beq.b	.nf
	btst	#2,d0				; (r: its updates and up to as many again, user 2026-11-16:
	beq.b	.nr				; Barcelona's crowd "Ok to randomise")
	lea	sa_seed(pc),a2
	move.w	(a2),d1
	mulu.w	#25173,d1
	add.w	#13849,d1
	move.w	d1,(a2)
	mulu.w	2(a1),d1
	swap	d1
	add.w	d1,10(a0)
.nr:	bsr.w	sa_fx
.nf:
	moveq	#0,d0
	move.b	(a1),d0				; d0: its frame
	move.w	2(a0),d1			; d1: the patch's words a row
	move.w	4(a0),d2			; d2: its rows
	move.w	d1,d3
	mulu.w	d2,d3
	lsl.l	#3,d3				; (a frame's bytes: 4 planes x rows x words x 2)
	mulu.w	d0,d3
	moveq	#0,d0
	move.w	12(a0),d0
	lea	(a4,d0.l),a1
	adda.l	d3,a1				; a1: the frame
	lea	(WIDE_PIX).l,a2
	adda.w	(a0),a2				; a2: its place in the first plane
	subq.w	#1,d1
	subq.w	#1,d2
	moveq	#4-1,d3
.pl:	movea.l	a2,a3
	move.w	d2,d5
.row:	movea.l	a3,a5
	move.w	d1,d6
.w:	move.w	(a1)+,(a5)+
	dbf	d6,.w
	lea	WIDE_ROW(a3),a3
	dbf	d5,.row
	adda.l	#WIDE_PS,a2
	dbf	d3,.pl
	ifd	ST				; (the ST: the change marked to show, st_abi.i)
	movem.l	d0-d1/a0,-(a7)
	move.w	2(a0),d0
	move.w	4(a0),d1
	lea	(WIDE_PIX).l,a1
	adda.w	(a0),a1
	movea.l	a1,a0
	jsr	(ST_XPATCH).l
	movem.l	(a7)+,d0-d1/a0
	endc
.nx:	lea	16(a0),a0
.n:	dbf	d4,.p
	bsr.w	sa_ride				; (the rider on, over the patches' new frames)
	ifd	ST				; (the ST: the sky's clouds and fliers last, over the patches, with
	bsr.w	sa_left				; the lines left)
	ifd	ST_NOSKY			; (a test build: no clouds or fliers)
	moveq	#-1,d0
	endc
	ifd	ST_GATE				; (a test build: the lines left before and after, the most over)
	move.w	d0,(sa_g0).l
	move.l	(vbl_count).l,(sa_gv).l
	move.l	(last_swap).l,(sa_gs).l
	move.w	(frames_per_pass).l,(sa_gf).l
	endc
	jsr	(ST_XSKY).l
	ifd	ST_GATE
	bsr.w	sa_left
	addq.w	#1,(sa_gn).l
	tst.w	d0
	bpl.b	.gk
	addq.w	#1,(sa_gl).l
	cmp.w	(sa_gm).l,d0
	bge.b	.gk
	move.w	d0,(sa_gm).l
	move.w	(sa_g0).l,(sa_gb).l
	move.l	(sa_gv).l,(sa_gv2).l
	move.l	(sa_gs).l,(sa_gs2).l
	move.w	(sa_gf).l,(sa_gf2).l
	move.l	(vbl_count).l,(sa_gve).l
.gk:
	endc
	endc
	movem.l	(a7)+,d1-d7/a0-a5
.r:	rts

	ifd	ST
; The ST: d0.w = the display lines left before this update's frame is due (its swap armed by then: fixes.i
; swap_pace), less SA_MARGIN; negative: late. The rest kept.
SA_MIN		equ	30			; (lines: the patches' work and their marks)
SA_MARGIN	equ	40
sa_left:
	movem.l	d1-d2,-(a7)
	jsr	(ST_LINE).l
	move.l	(vbl_count).l,d1
	sub.l	(last_swap).l,d1
	move.w	(frames_per_pass).l,d2
	sub.w	d1,d2
	muls.w	#313,d2
	sub.w	d0,d2
	subi.w	#SA_MARGIN,d2
	move.w	d2,d0
	movem.l	(a7)+,d1-d2
	rts
	ifd	ST_GATE
sa_gn:	dc.w	0			; (xr_sky's calls, those ending past the margin, the most past, the
sa_gl:	dc.w	0			; lines left before that one)
sa_gm:	dc.w	0
sa_gb:	dc.w	0
sa_g0:	dc.w	0
sa_gf2:	dc.w	0
sa_gv2:	dc.l	0			; (that one's frame count, last swap's, frames a pass at its start;
sa_gs2:	dc.l	0			; the frame count at its end)
sa_gve:	dc.l	0
sa_gv:	dc.l	0
sa_gs:	dc.l	0
sa_gf:	dc.w	0
	endc
	endc

; d0.b a step's flags (content/stage_anim.py FLAGS; user 2026-11-15: Beirut's tank "firing periodically (maybe with
; a screen shake and Merkeva's BOOM)"): bit 0 the screen's shake (wide.i shk_y: a thud, as Shepski's bark's), bit 1
; a boom: the fall's thud (sfx.i's, always loaded; fall_heavy4) a little lower, as loud, on its channel
; only if nothing is sounding there (the fighters' cues first); none in the attract's demo fights. Always that one
; (the user: "it will always be the tank blast's sound - even when Merkeva is present"; his own boom at first).
SA_SHAKE	equ	3
SA_BOOM_PER	equ	500			; (the fall's own 428: a little lower, user 2026-11-15, with the heavier
						; thud, fall_heavy4; 640 with fall3)
SA_BOOM_VOL	equ	64			; (40 till 2026-11-16, the user: "I can hardly hear the tank blast")
sa_fx:
	movem.l	d0-d1/a0,-(a7)
	btst	#0,d0
	beq.b	.ns
	move.b	#SA_SHAKE,(shk_y).l
.ns:	btst	#1,d0
	beq.b	.r
	tst.b	(demo_on).l
	bne.b	.r
	tst.w	(sx_left+2*2).l			; (channel 2 sounding: not now)
	bne.b	.r
	move.b	#1,(sx_pri+2).l
	lea	sa_thud(pc),a0
	moveq	#2,d1
	moveq	#SA_BOOM_VOL,d0
	ifd	ST				; (the ST: the sounds by their number, sfx.i: the fall's)
	lea	(sx_tab+3*12).l,a0
	endc
	jsr	(sx_start).l
.r:	movem.l	(a7)+,d0-d1/a0
	rts
sa_thud:	sx_entry	SX_FILE+SX_HIT_LEN+SX_HEAVY_LEN+SX_BLOCK_LEN,SX_FALL_LEN,SA_BOOM_PER,2,1

; The stage's rider (content/stage_anim.py "rider"; user 2026-11-15: "the odd night cyclist along the canal
; road"; 2026-11-16: "The cyclist rides right to left"; "OK to draw the cyclist into the stage's picture"): drawn
; into the stage's picture as the patches' frames are, in sa_tick, the update's spare time (drawn on the screen
; in every update it made 22 updates in 190 late on a 7 MHz 68000, 2026-11-16): sa_unride first puts back the
; pixels it covered, the patches take their new frames, then sa_ride moves it by the frames since its last move
; (SA_CATCH at most: a busy update holds it still, the next one catches up), keeps the stage's pixels it is to
; cover and draws it there (masked, shifted, clipped to the picture's 30 words), by the 68000: its frames are in
; the extra RAM. Its frame by its way (every STEP px), mirrored going left; GAP frames between its passes.
SA_CATCH	equ	96			; (frames a move catches up, 32 updates; a longer gap is a pause, a banner,
						; a round's start (263 frames and more): then 1, the rider goes on where it
						; was. User 2026-11-26: "the Amsterdam cyclist and Moscow parade slow down,
						; stop altogether and then resume": 12 till then, and busy stretches without
						; spare time (Helga's, Igor's) lost the rider their time: passes up to 37%
						; longer; the longest such gap measured 60 frames, an idle player 1 against
						; Igor: emu/hl_riders.py --idle)
R_ROW	equ	0				; (its record, content/stage_anim.py build: words)
R_FROM	equ	2
R_TO	equ	4
R_SPEED	equ	6				; (1/16 px a frame)
R_GAP	equ	8
R_N	equ	10
R_RIGHT	equ	12
R_LEFT	equ	14
R_H	equ	16
R_STEP	equ	18
R_X	equ	20				; (its work: x, 1/16 px, a long
R_WAIT	equ	24				; frames to its next pass
R_DIR	equ	26				; 0 right, 1 left
R_LAST	equ	28				; the frame count at its last move, a long)
R_TURN	equ	32				; (1: each pass back the other way)
R_W	equ	34				; (its words a row: its frames' width / 16)
R_DRAWN	equ	36				; (its work: ne, drawn in the stage; the words kept: from
R_SC	equ	38				; this column, so many a row)
R_SN	equ	40
R_SAVE	equ	42				; (the stage's pixels it covers: their room's offset)

; a4 the file: the stage's pixels under the rider back in their place, if it is drawn.
sa_unride:
	movem.l	d0-d4/a0-a3,-(a7)
	bsr.w	sa_rec
	beq.b	.r
	tst.w	R_DRAWN(a3)
	beq.b	.r
	clr.w	R_DRAWN(a3)
	bsr.w	sa_keep				; a0: the kept pixels, a1: their place, d0: words a row - 1,
.pl:	movea.l	a1,a2				; d4: the row's rest
	move.w	R_H(a3),d2
	subq.w	#1,d2
.rw:	move.w	d0,d1
.w:	move.w	(a0)+,(a2)+
	dbf	d1,.w
	adda.w	d4,a2
	dbf	d2,.rw
	adda.l	#WIDE_PS,a1
	dbf	d3,.pl
.r:	movem.l	(a7)+,d0-d4/a0-a3
	rts

; a4 the file: a3 its rider's record, ne; eq: none.
sa_rec:
	moveq	#0,d0
	move.w	(a4),d0
	lsl.w	#4,d0
	moveq	#0,d1
	move.w	2(a4,d0.l),d1
	beq.b	.r
	lea	(a4,d1.l),a3
.r:	rts

; a3 its record: a0 the kept pixels' room, a1 their first word in the stage (plane 0), d0 the words a row
; less 1, d4 the bytes from a row's last to the next row's first, d3 the planes less 1.
sa_keep:
	moveq	#0,d1
	move.w	R_SAVE(a3),d1
	lea	(a4,d1.l),a0
	lea	(WIDE_PIX).l,a1
	move.w	R_ROW(a3),d1
	mulu.w	#WIDE_ROW,d1
	adda.l	d1,a1
	move.w	R_SC(a3),d1
	add.w	d1,d1
	adda.w	d1,a1
	move.w	R_SN(a3),d0
	moveq	#WIDE_ROW,d4
	sub.w	d0,d4
	sub.w	d0,d4
	subq.w	#1,d0
	moveq	#4-1,d3
	rts

; a4 the file: the rider moved by the frames since its last move, its pass begun or ended, and drawn.
sa_ride:
	movem.l	d0-d7/a0-a6,-(a7)
	bsr.w	sa_rec
	beq.w	.x
	ifd	ST				; (the ST: not shown unless its place is given below)
	move.w	#$8000,d0
	jsr	(ST_XRIDE).l
	endc
	move.l	(vbl_count).l,d1		; d1: the frames since its last move, 1 to SA_CATCH
	move.l	d1,d2
	sub.l	R_LAST(a3),d1
	move.l	d2,R_LAST(a3)
	subq.l	#1,d1
	cmp.l	#SA_CATCH-1,d1
	bls.b	.t
	moveq	#0,d1				; (a longer gap: 1)
.t:	addq.w	#1,d1
	tst.w	R_WAIT(a3)
	beq.b	.mv
	sub.w	d1,R_WAIT(a3)
	bgt.w	.x
	clr.w	R_WAIT(a3)
	move.w	R_FROM(a3),d0			; a pass begins: from its start
	tst.w	R_DIR(a3)
	beq.b	.s
	move.w	R_TO(a3),d0
.s:	ext.l	d0
	lsl.l	#4,d0
	move.l	d0,R_X(a3)
	bra.b	.dw
.mv:	moveq	#0,d0
	move.w	R_SPEED(a3),d0
	mulu.w	d1,d0
	tst.w	R_DIR(a3)
	beq.b	.p
	neg.l	d0
.p:	add.l	R_X(a3),d0
	move.l	d0,R_X(a3)
	asr.l	#4,d0
	tst.w	R_DIR(a3)
	bne.b	.lf
	cmp.w	R_TO(a3),d0
	blt.b	.dw
	bra.b	.end
.lf:	cmp.w	R_FROM(a3),d0
	bgt.b	.dw
.end:	move.w	R_GAP(a3),R_WAIT(a3)		; its pass over: its wait, then (R_TURN) back the other way
	move.w	R_TURN(a3),d0
	eor.w	d0,R_DIR(a3)
	bra.w	.x
.dw:
	ifd	ST				; (the ST: its place and frame to st_xram.s, which draws it)
	move.l	R_X(a3),d1
	asr.l	#4,d1
	add.l	#$4000,d1
	divu.w	R_STEP(a3),d1
	and.l	#$ffff,d1
	divu.w	R_N(a3),d1
	swap	d1
	moveq	#0,d4
	move.w	R_RIGHT(a3),d4
	tst.w	R_DIR(a3)
	beq.b	.sf
	neg.w	d1
	add.w	R_N(a3),d1
	subq.w	#1,d1
	move.w	R_LEFT(a3),d4
.sf:	lea	(a4,d4.l),a0
	move.w	R_W(a3),d2
	mulu.w	R_H(a3),d2
	mulu.w	#5*2,d2
	mulu.w	d2,d1
	adda.l	d1,a0				; a0: the frame
	move.l	R_X(a3),d0
	asr.l	#4,d0
	jsr	(ST_XRIDE).l
	bra.w	.x
	endc
	move.l	R_X(a3),d0
	asr.l	#4,d0				; d0: its left edge in the picture
	move.w	d0,d6
	asr.w	#4,d0				; d0: its first word's column
	and.w	#15,d6				; d6: its shift
	move.w	d0,d2
	add.w	R_W(a3),d2			; d2: its last (its words and one, the shift's)
	bmi.w	.x
	cmp.w	#29,d0
	bgt.w	.x
	move.w	d0,d1				; the columns in the picture: kept, then drawn
	bpl.b	.c0
	moveq	#0,d1
.c0:	move.w	d2,d5
	cmp.w	#29,d5
	ble.b	.c1
	moveq	#29,d5
.c1:	move.w	d1,R_SC(a3)
	sub.w	d1,d5
	addq.w	#1,d5
	move.w	d5,R_SN(a3)
	move.w	d0,d7				; (its first column, kept a moment)
	bsr.w	sa_keep
.kp:	movea.l	a1,a2				; the stage's pixels it covers, kept
	move.w	R_H(a3),d2
	subq.w	#1,d2
.kr:	move.w	d0,d1
.kw:	move.w	(a2)+,(a0)+
	dbf	d1,.kw
	adda.w	d4,a2
	dbf	d2,.kr
	adda.l	#WIDE_PS,a1
	dbf	d3,.kp
	move.w	#1,R_DRAWN(a3)
	move.w	d7,d0
	move.l	R_X(a3),d1			; its frame: every STEP px of its way
	asr.l	#4,d1
	add.l	#$4000,d1
	divu.w	R_STEP(a3),d1
	and.l	#$ffff,d1
	divu.w	R_N(a3),d1
	swap	d1
	moveq	#0,d4
	move.w	R_RIGHT(a3),d4
	tst.w	R_DIR(a3)
	beq.b	.fr
	neg.w	d1				; (going left: mirrored, the frames the other way round:
	add.w	R_N(a3),d1			; its pedals forward still)
	subq.w	#1,d1
	move.w	R_LEFT(a3),d4
.fr:	lea	(a4,d4.l),a0
	move.w	R_W(a3),d5			; d5: its words a row
	move.w	R_H(a3),d7			; d7: its rows
	move.w	d5,d2
	mulu.w	d7,d2
	mulu.w	#5,d2				; d2: a frame's words (a row: its mask's, its 4 planes')
	mulu.w	d2,d1
	add.l	d1,d1
	adda.l	d1,a0				; a0: the frame
; Drawn by the blitter (2026-11-16: by the 68000, 330-525 lines a pass, past the update's spare time once
; in five: the swap a frame late): the frame copied into chip RAM (the loader's buffer: free here, the
; update drawn), then each plane cut in as pack.i's bobs are (A its mask, B the plane, C = D the stage;
; shifted; a word more, the last masked; at the picture's edges a word less each way: on the left from a
; word before, masked by the first word's mask, on the right short of its last).
	bsr.w	sa_wblit
	lea	(FS_TINT).l,a2			; (the buffer's tinted picture's part, its key cleared: its first
	clr.l	(fs_bkey).l			; part keeps a flipped picture, pack.i mir_pick; user 2026-11-17)
	addq.w	#1,d2
	lsr.w	#1,d2
	subq.w	#1,d2
.cp:	move.l	(a0)+,(a2)+			; (longs: a word past it, if odd, harmless)
	dbf	d2,.cp
	moveq	#0,d3				; d3: its first word read, d4: the first word's mask,
	moveq	#-1,d4				; d0: the picture's column it goes to
	tst.w	d0
	bpl.b	.nl
	move.w	d0,d3
	neg.w	d3
	subq.w	#1,d3				; (the word before the first in view: masked)
	moveq	#-1,d0
	moveq	#0,d4
.nl:	move.w	d5,d1				; d1: the words a row, to its extra one
	sub.w	d3,d1
	addq.w	#1,d1
	moveq	#0,d2				; d2: the last word's mask (the extra one's: none)
	move.w	d0,d6
	add.w	d1,d6
	sub.w	#30,d6
	ble.b	.nr
	sub.w	d6,d1				; (past the right edge: short of it, its last word whole)
	moveq	#-1,d2
.nr:	lea	(WIDE_PIX).l,a1			; a1: the stage's place (plane 0)
	move.w	R_ROW(a3),d6
	mulu.w	#WIDE_ROW,d6
	adda.l	d6,a1
	add.w	d0,d0
	adda.w	d0,a1
	lea	(FS_TINT).l,a2			; a2: the mask's first word read
	add.w	d3,d3
	adda.w	d3,a2
	lea	(CHIPS).l,a5
	move.w	#$8440,$96(a5)			; (as pack.i: the blitter's DMA, nasty, on while it runs)
	move.w	d4,$44(a5)
	move.w	d2,$46(a5)
	move.w	d5,d0				; the sources' modulo: 5 W words a row, less those read
	mulu.w	#5,d0
	sub.w	d1,d0
	add.w	d0,d0
	move.w	d0,$64(a5)
	move.w	d0,$62(a5)
	moveq	#WIDE_ROW/2,d0			; the stage's
	sub.w	d1,d0
	add.w	d0,d0
	move.w	d0,$60(a5)
	move.w	d0,$66(a5)
	move.l	R_X(a3),d0			; the shift: its x's low 4 bits
	asr.l	#4,d0
	and.w	#15,d0
	ror.w	#4,d0
	move.w	d0,$42(a5)
	or.w	#$0fca,d0			; (A, B, C, D: A and B or not A and C)
	move.w	d0,$40(a5)
	lsl.w	#6,d7
	or.w	d1,d7				; d7: BLTSIZE
	add.w	d5,d5				; d5: a plane's row's place after the mask's (bytes)
	movea.l	a2,a6
	moveq	#4-1,d4
.bp:	adda.w	d5,a6				; (B: the plane's row, past the mask's and those before)
	move.l	a2,$50(a5)
	move.l	a6,$4c(a5)
	move.l	a1,$48(a5)
	move.l	a1,$54(a5)
	move.w	d7,$58(a5)
	BLIT
	bsr.b	sa_wblit
	adda.l	#WIDE_PS,a1
	dbf	d4,.bp
	move.w	#$0440,$96(a5)
.x:	movem.l	(a7)+,d0-d7/a0-a6
	rts

sa_wblit:					; the blitter idle
	btst	#14,(CHIPS+2).l
.w:	btst	#14,(CHIPS+2).l
	bne.b	.w
	rts

sa_at:	dc.l	0			; the stage's file in the extra RAM (0: none: no block, no file, no fight)
sa_seed:	dc.w	1			; the random lengths' (sa_tick: r)
sa_buf:	dc.l	0			; its room there (cache.i cache_on; 0: none)
sa_entry:	dc.l	0,ANIM_ROOM,0		; the load: to, its room, its key (disk_load_at)
sa_keys:
	include	"../build/anim_keys.i"		; (build.py: each stage with a file, its key; -1)
	even
