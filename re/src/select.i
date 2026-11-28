	ifne	RES_PART
	even
; select.i - the character-select screen (SLOTS builds; docs/step6_design.md 6a, 6e). Included in the
; freed samples' block (samples.i), reached by absolute jumps. Basic, as agreed: the HUD sheet's boxes
; (portrait and name, $60022: three to a row, 32 rows apart, as on the sheet) on the game's screen in
; its colours, a frame around each player's choice: player 1's pale yellow, player 2's red (user: a
; colour distinctly different), the two in turn where both cursors are. A confirmed pick is greyed
; (stippled) and the other player cannot take it (no palette swaps without new art); the second fire
; takes one's own pick back, or (none yet) goes back, as Esc does. Silent: the music stops here, whatever
; the mode (user: a pause from the tune).
SEL_RESULT	equ	3*50			; frames a result title shows before the one after it
SEL_TOP		equ	40			; the boxes' first row on the screen
SEL_LEFT	equ	2			; ... and first byte (x 16)
SEL_COLOUR	equ	7			; player 1's frame (765, pale yellow)
SEL_COLOUR2	equ	12			; player 2's (700, red)
SEL_IDLE	equ	30*50			; frames without input: back to the menu
SEL_BLINK	equ	16			; frames each colour shows where both cursors are
	endc
	ifne	OVL_PART
	even

; d0 = players (1, 2), a0 = the title, d3 = its colour, a1 = the title (white) that takes its place
; after SEL_RESULT frames or the first press (versus: a result, then the choice again), or 0. Returns
; d0 = player 1's character (0 Kwon .. 10 Merkeva), or -1: back to the menu; d1 = player 2's.
char_select:
	movem.l	d2-d7/a0-a6,-(a7)
	jsr	(music_stop).l			; (silent, user)
	clr.w	(music_loop).l
	move.w	d0,sel_players
	move.l	a1,sel_then
	move.w	#SEL_RESULT,sel_wait
	sf	sel_new
	move.l	a0,-(a7)
	move.w	d3,-(a7)
	movea.l	($404).l,a0			; the back screen: black ...
	move.w	#4*8000/4-1,d0
.clr:	clr.l	(a0)+
	dbf	d0,.clr
	movea.l	($404).l,a4
	moveq	#0,d7				; ... the boxes, all with the portrait right ...
.lay:	moveq	#0,d0
	jsr	(box_layout_set).l
	addq.w	#1,d7
	cmp.w	#11,d7
	bcs.b	.lay
	moveq	#0,d7
.cells:	bsr.w	sel_cell
	addq.w	#1,d7
	cmp.w	#11,d7
	bcs.b	.cells
	move.w	(a7)+,d3			; ... the title and the hint
	movea.l	(a7)+,a0
	bsr.w	sel_heading
	lea	sel_hint(pc),a0
	lea	184*40+8(a4),a1
	moveq	#3,d3
	jsr	(plane4_text).l
	move.l	#sel_palette,($440).l		; in the game's colours (the sheet's own colour 1
						; is a green the fights never show: dark outlines)
	jsr	(swap_screens_wait_vbl).l
	movea.l	($408).l,a4			; (from now on drawn where it shows)
	ifnd	AV
	clr.w	sel_cur				; player 1 from Kwon (user), player 2 from the
	move.w	#2,sel_cur+2			; top row's other end
	else					; the remaster: from the last picks (user 2026-11-10;
	move.w	(gt_char).l,sel_cur		; resident: the menus' half reloads): the gauntlet's
	move.w	#2,sel_cur+2			; (Kwon at first), versus its pair (Kwon, Shepski)
	cmp.w	#2,sel_players
	bne.b	.cur
	move.l	(vs_chars).l,sel_cur
.cur:
	endc
	move.l	#-1,sel_done
	move.l	#-1,sel_prev			; the fire that led here: released first
	move.w	#SEL_IDLE,sel_idle
	clr.w	sel_blink
	clr.w	sel_hold
	ifnd	AV
	moveq	#0,d7
	bsr.w	sel_refresh
	moveq	#2,d7
	bsr.w	sel_refresh
	else					; (the remaster: the cursors' own boxes, wherever they
	move.w	sel_cur(pc),d7			; start; user 2026-11-10: back from a versus fight
	bsr.w	sel_refresh			; none showed until one moved)
	move.w	sel_cur+2(pc),d7
	bsr.w	sel_refresh
	endc
.loop:	jsr	(wait_vbl).l
	movem.l	d7/a4,-(a7)			; (it builds the stick's bits in d7)
	jsr	(L_002146).l			; joystick and keyboard -> $400, p1_fire2
	movem.l	(a7)+,d7/a4
	moveq	#0,d5				; (any input: the idle count starts again)
	move.w	($400).l,d0			; player 1: the stick, Return, the second fire
	and.w	#$1f,d0
	tst.b	(D_0013de+KEY_RETURN).l
	beq.b	.nr
	or.w	#$10,d0
.nr:	tst.b	(p1_fire2).l
	beq.b	.nb
	or.w	#$20,d0
.nb:	tst.b	(D_0013de+KEY_ESC).l		; Esc: back, whoever presses it
	bne.w	.back
	moveq	#0,d6
	bsr.w	sel_player
	bmi.w	.back
	cmp.w	#2,sel_players
	bne.w	.one
	jsr	(p2_stick).l			; player 2: its stick, its second fire
	and.w	#$1f,d0
	move.w	d0,-(a7)
	jsr	(p2_buttons).l
	move.w	(a7)+,d0
	tst.b	d1
	beq.b	.n2
	or.w	#$20,d0
.n2:	moveq	#1,d6
	bsr.w	sel_player
	bmi.w	.back
	addq.w	#1,sel_blink			; both cursors on one box: its frame in turns
	move.w	sel_cur(pc),d7
	cmp.w	sel_cur+2(pc),d7
	bne.b	.both
	move.w	sel_blink(pc),d0
	and.w	#SEL_BLINK-1,d0
	bne.b	.both
	bsr.w	sel_frames
.both:	tst.l	sel_then			; a result's title: the next one in its place,
	beq.b	.picks				; after a while or at the first press
	tst.b	sel_new
	bne.b	.then
	subq.w	#1,sel_wait
	bne.b	.picks
.then:	movea.l	sel_then(pc),a0
	moveq	#15,d3
	bsr.w	sel_heading
	clr.l	sel_then
.picks:	tst.w	sel_done			; both picked: shown a moment, then on
	bmi.b	.idle
	tst.w	sel_done+2
	bmi.b	.idle
	addq.w	#1,sel_hold
	cmp.w	#VS_HOLD,sel_hold
	bcs.w	.loop
	bra.b	.done
.one:	tst.w	sel_done
	bpl.b	.done
.idle:	tst.w	d5
	beq.b	.quiet
	move.w	#SEL_IDLE,sel_idle
	bra.w	.loop
.quiet:	subq.w	#1,sel_idle
	bne.w	.loop
.back:	moveq	#-1,d0
	moveq	#-1,d1
	bra.b	.x
.done:	move.w	sel_done(pc),d0
	move.w	sel_done+2(pc),d1
.x:	movem.l	(a7)+,d2-d7/a0-a6
	rts

; a0 = the title, d3 = its colour, a4 = screen: drawn centred on rows 16-23, over what was there.
sel_heading:
	movem.l	d0-d1/a1,-(a7)
	lea	16*40(a4),a1
	moveq	#4-1,d1
.pl:	moveq	#8*40/4-1,d0
.c:	clr.l	(a1)+
	dbf	d0,.c
	lea	$1f40-8*40(a1),a1
	dbf	d1,.pl
	movea.l	a0,a1
	moveq	#40,d1
.len:	tst.b	(a1)+
	beq.b	.l
	subq.w	#1,d1
	bra.b	.len
.l:	lsr.w	#1,d1
	lea	16*40(a4),a1
	adda.w	d1,a1
	jsr	(plane4_text).l
	movem.l	(a7)+,d0-d1/a1
	rts

; d6 = player (0, 1), d0 = what it holds (bits 0-3 right, left, down, up; 4 fire; 5 second fire),
; d5 set if anything is held. Returns mi: back to the menu.
sel_player:
	tst.w	d0
	beq.b	.q
	moveq	#1,d5
.q:	lea	sel_prev(pc),a0
	add.w	d6,d6
	move.w	(a0,d6.w),d1
	move.w	d0,(a0,d6.w)
	not.w	d1
	and.w	d1,d0				; newly pressed
	beq.b	.np
	st	sel_new
.np:	lea	sel_done(pc),a1
	adda.w	d6,a1
	lea	sel_cur(pc),a2
	adda.w	d6,a2
	lsr.w	#1,d6
	btst	#5,d0				; the second fire: one's pick back, or back
	beq.b	.nb
	move.w	(a1),d7
	bmi.b	.back
	move.w	#-1,(a1)
	bsr.w	sel_refresh
	bra.b	.ok
.back:	moveq	#-1,d0
	rts
.nb:	tst.w	(a1)				; picked: nothing more to do
	bpl.b	.ok
	btst	#4,d0
	beq.b	.nf
	move.w	(a2),d7				; fire: this one, unless the other has it
	lea	sel_done(pc),a0
	move.w	d6,d1
	eori.w	#1,d1
	add.w	d1,d1
	cmp.w	(a0,d1.w),d7
	beq.b	.ok
	move.w	d7,(a1)
	bsr.w	sel_refresh
	bra.b	.ok
.nf:	move.w	(a2),d7				; the stick: left / right, up / down (3 a row)
	move.w	d7,d4
	btst	#1,d0
	beq.b	.nl
	subq.w	#1,d4
.nl:	btst	#0,d0
	beq.b	.nrt
	addq.w	#1,d4
.nrt:	btst	#3,d0
	beq.b	.nu
	subq.w	#3,d4
.nu:	btst	#2,d0
	beq.b	.nd
	addq.w	#3,d4
.nd:	tst.w	d4				; (off the grid: no move)
	bmi.b	.ok
	cmp.w	#11,d4
	bcc.b	.ok
	cmp.w	d7,d4
	beq.b	.ok
	move.w	d4,(a2)
	bsr.w	sel_refresh			; the box left, and the new one
	move.w	d4,d7
	bsr.w	sel_refresh
.ok:	moveq	#0,d0
	rts

; d7 = character, a4 = screen: its box drawn again, greyed if picked, and the frames on it.
sel_refresh:
	bsr.w	sel_cell
	cmp.w	sel_done(pc),d7
	beq.b	.dim
	cmp.w	sel_done+2(pc),d7
	bne.b	sel_frames
.dim:	bsr.w	sel_dim
; d7 = character, a4 = screen: the frame of the cursor on it (both: the one whose turn it is).
sel_frames:
	movem.l	d0,-(a7)
	moveq	#SEL_COLOUR2,d0
	cmp.w	#2,sel_players
	bne.b	.p1
	cmp.w	sel_cur+2(pc),d7
	bne.b	.p1
	cmp.w	sel_cur(pc),d7
	bne.b	.draw
	btst	#4,sel_blink+1			; (SEL_BLINK)
	bne.b	.draw
.p1:	moveq	#SEL_COLOUR,d0
	cmp.w	sel_cur(pc),d7
	bne.b	.x
.draw:	move.w	d0,sel_col
	bsr.w	sel_frame
.x:	movem.l	(a7)+,d0
	rts

; d7 = character, a4 = screen: its box greyed, every other pixel cleared (a stipple).
sel_dim:
	movem.l	d0-d4/a0-a1,-(a7)
	bsr.w	sel_rc
	lsl.w	#5,d0
	add.w	#SEL_TOP,d0
	mulu.w	#40,d0
	mulu.w	#12,d1
	add.w	d1,d0
	addq.w	#SEL_LEFT,d0
	lea	(a4,d0.w),a0
	moveq	#4-1,d3
.pl:	movea.l	a0,a1
	move.l	#$aaaaaaaa,d1
	moveq	#32-1,d2
.row:	and.l	d1,(a1)
	and.l	d1,4(a1)
	and.l	d1,8(a1)
	not.l	d1
	lea	40(a1),a1
	dbf	d2,.row
	lea	$1f40(a0),a0
	dbf	d3,.pl
	movem.l	(a7)+,d0-d4/a0-a1
	rts

; d7 = character, a4 = screen: its box from the HUD sheet (12 bytes x 32 rows, 4 planes).
sel_cell:
	movem.l	d0-d3/a0-a1,-(a7)
	bsr.w	sel_rc				; d0 = row, d1 = column
	move.w	d0,d2
	lsl.w	#5,d2				; sheet row 16 + 32r, byte 12c
	add.w	#16,d2
	mulu.w	#40,d2
	move.w	d1,d3
	mulu.w	#12,d3
	add.w	d3,d2
	lea	($60022).l,a0
	adda.w	d2,a0
	lsl.w	#5,d0				; screen row SEL_TOP + 32r, byte SEL_LEFT + 12c
	add.w	#SEL_TOP,d0
	mulu.w	#40,d0
	add.w	d3,d0
	addq.w	#SEL_LEFT,d0
	lea	(a4,d0.w),a1
	moveq	#4-1,d3
.pl:	moveq	#32-1,d2
	move.l	a0,-(a7)
	move.l	a1,-(a7)
.row:	move.l	(a0),(a1)
	move.l	4(a0),4(a1)
	move.l	8(a0),8(a1)
	lea	40(a0),a0
	lea	40(a1),a1
	dbf	d2,.row
	clr.l	(a1)				; and a 33rd row, blank: the frame's last (the
	clr.l	4(a1)				; sheet's next row is not blank everywhere: under
	clr.l	8(a1)				; Franz, the bar graphic)
	movea.l	(a7)+,a1
	movea.l	(a7)+,a0
	lea	$1f40(a0),a0
	lea	$1f40(a1),a1
	dbf	d3,.pl
	suba.l	#4*$1f40,a1			; the energy bar (meaningless here): the panel's
	lea	20*40+2(a1),a1			; colour (13) over it, box rows 20-29, bytes 2-7
	moveq	#10-1,d2
.bar:	move.l	#$ff00ffff,d0			; (13: planes 1, 3, 4)
	moveq	#4-1,d3
	movea.l	a1,a0
.bp:	rol.l	#8,d0
	move.b	d0,d1
	move.b	d1,(a0)
	move.b	d1,1(a0)
	move.b	d1,2(a0)
	move.b	d1,3(a0)
	move.b	d1,4(a0)
	move.b	d1,5(a0)
	lea	$1f40(a0),a0
	dbf	d3,.bp
	lea	40(a1),a1
	dbf	d2,.bar
	suba.l	#30*40+2,a1			; the small panel (the knockdowns left: none here,
	moveq	#4-1,d3				; user): black, x 0-14 of the box
.sp:	movea.l	a1,a0
	moveq	#32-1,d2
.spr:	clr.b	(a0)
	andi.b	#$01,1(a0)
	lea	40(a0),a0
	dbf	d2,.spr
	lea	$1f40(a1),a1
	dbf	d3,.sp
	movem.l	d2-d4,-(a7)			; the character's home flag, in the bar's place
	suba.l	#4*$1f40,a1			; (x = the box + 32, rows 19-30; a1 back to its
	move.l	a1,d2				; first plane)
	sub.l	a4,d2
	divu.w	#40,d2
	move.l	d2,d3
	swap	d2
	lsl.w	#3,d2
	add.w	#32,d2
	add.w	#19,d3
	moveq	#0,d0
	lea	(char_flag).l,a0
	move.b	(a0,d7.w),d0
	lsl.w	#2,d0
	lea	(flag_table).l,a0
	movea.l	(a0,d0.w),a0
	moveq	#1,d4
	bsr.w	flag_draw
	movem.l	(a7)+,d2-d4
	movem.l	(a7)+,d0-d3/a0-a1
	rts

; a0 = a flag (width.b, height.b, a byte a pixel: 0 transparent), a4 = screen, d2 = x, d3 = y,
; d4 = scale (1 or 2: each pixel 2 x 2).
flag_draw:
	movem.l	d0-d7/a0,-(a7)
	moveq	#0,d5
	move.b	(a0)+,d5			; width
	moveq	#0,d6
	move.b	(a0)+,d6			; height
	subq.w	#1,d6
.row:	move.w	d5,d7
	subq.w	#1,d7
	move.w	d2,d0
.px:	moveq	#0,d1
	move.b	(a0)+,d1
	beq.b	.nx
	move.w	d3,-(a7)
	move.w	d0,-(a7)
	bsr.b	flag_plot
	cmp.w	#2,d4
	bne.b	.one
	addq.w	#1,d0
	bsr.b	flag_plot
	addq.w	#1,d3
	bsr.b	flag_plot
	subq.w	#1,d0
	bsr.b	flag_plot
.one:	move.w	(a7)+,d0
	move.w	(a7)+,d3
.nx:	add.w	d4,d0
	dbf	d7,.px
	add.w	d4,d3
	dbf	d6,.row
	movem.l	(a7)+,d0-d7/a0
	rts

flag_plot:					; d0 = x, d3 = y, d1 = colour, a4 = screen
	movem.l	d0-d3/a1,-(a7)
	move.w	d3,d2
	mulu.w	#40,d2
	move.w	d0,d3
	lsr.w	#3,d3
	add.w	d3,d2
	lea	(a4,d2.w),a1
	not.w	d0
	andi.w	#7,d0
	moveq	#4-1,d2
.p:	lsr.w	#1,d1
	bcc.b	.c
	bset	d0,(a1)
	bra.b	.n
.c:	bclr	d0,(a1)
.n:	lea	$1f40(a1),a1
	dbf	d2,.p
	movem.l	(a7)+,d0-d3/a1
	rts
	endc
	ifne	RES_PART
	even

; The pre-fight screen ($1F1E, in place of "movea.l ($404).l,a0"): the stage's flag, twice the size,
; and its city under it (the destination: user; Beirut for Merkeva too, whose home flag on the select
; screen is Israel's): between the fighters, its top level with the shorter one's (user: the words above
; them clear it), if it fits there with PF_GAP on each side; else at the top, centred.
PF_GAP		equ	4
PF_FLAG_Y	equ	80			; the remaster: its top, fixed (user 2026-11-10: one place; below
						; the exchange's last row, ~70), centred (pf_x1, pf_x2s below)
	endc
	ifne	OVL_PART
	even
prefight_flag:
	movem.l	d0-d7/a0-a1/a4-a6,-(a7)
	movea.l	($404).l,a4
	move.w	($416).l,d0
	cmp.w	#6,d0
	bcc.w	.x
	move.w	d0,-(a7)
	lsl.w	#2,d0
	lea	(stage_name).l,a0
	movea.l	(a0,d0.w),a1
	moveq	#-1,d6				; d6: its length
.len:	addq.w	#1,d6
	tst.b	(a1)+
	bne.b	.len
	ifd	AV
	move.w	#160,d4				; (the remaster: fixed, the fighters clear of it)
	move.w	#PF_FLAG_Y,d5
	bra.b	.draw
	endc
	lea	(D_002226).l,a6			; the gap between them, the shorter one's top
	bsr.w	pf_edges
	move.w	d1,d3
	move.w	d2,d5
	lea	(D_002276).l,a6
	bsr.w	pf_edges
	cmp.w	d2,d5
	bcc.b	.t
	move.w	d2,d5
.t:	move.w	d0,d4
	sub.w	d3,d4
	move.w	d6,d1				; the block's width: the flag's or the name's
	lsl.w	#3,d1
	cmp.w	#32,d1
	bcc.b	.w
	moveq	#32,d1
.w:	add.w	#2*PF_GAP,d1
	cmp.w	d1,d4
	bge.b	.mid
	move.w	#160,d4				; (no room: at the top)
	moveq	#0,d5
	bra.b	.draw
.mid:	asr.w	#1,d4				; d4: its middle (pixels), d5: its top
	add.w	d3,d4
.draw:	move.w	(a7)+,d0
	moveq	#0,d1
	lea	(stage_flag).l,a0
	move.b	(a0,d0.w),d1
	lsl.w	#2,d1
	lea	(flag_table).l,a0
	movea.l	(a0,d1.w),a0
	move.w	d4,d2				; (32 x 24)
	sub.w	#16,d2
	move.w	d5,d3
	move.w	d4,-(a7)
	moveq	#2,d4
	bsr.w	flag_draw
	move.w	(a7)+,d4
	lsl.w	#2,d0
	lea	(stage_name).l,a0
	movea.l	(a0,d0.w),a0
	add.w	#25,d5				; the name: 25 rows down, centred
	mulu.w	#40,d5
	lea	(a4,d5.l),a1
	move.w	d6,d1
	lsl.w	#2,d1
	sub.w	d1,d4
	addq.w	#4,d4
	lsr.w	#3,d4
	adda.w	d4,a1
	moveq	#15,d3
	ifeq	PF_SHD
	jsr	(plane4_text).l
	else					; (the remaster's, on PF_BG: with the streamed texts' black
	bsr.w	shd_text			; shadow a row lower, talk.i; user 2026-11-26)
	endc
.x:	movem.l	(a7)+,d0-d7/a0-a1/a4-a6
	movea.l	($404).l,a0			; the replaced instruction
	rts

	ifd	AV
; The remaster's pre-fight places (in the menus' half: the fight's is full; user 2026-11-10: the flag and city back at the top as Brutus in slot 1;
; one place for all, the story's words clear above): the place fixed (select.i PF_FLAG_Y, centred, its
; widest block, AMSTERDAM's or BARCELONA's with PF_GAP: x 120-200), each fighter placed by its stance's
; width (frame 15) clear of it: slot 1 its right edge at most 120 (8-px units: Brutus's 112 px 1,
; Shepski's 80 5, the rest as the original's 6); slot 2 its left edge at least 200, as prefight_x's value
; v (x = 36 - 2 v: Shepski 1, Sagan 2, Brutus -1, at the screen's right edge; the rest the original's).
; content/quotes.py PREFIGHT_OWN_AV the same (the exchange's check).
pf_x1:						; hkm.s $1EC8, a0 = slot 1's fighter: its x
	move.l	a1,-(a7)
	move.w	(slot_char).l,d0
	lea	pf_x1t(pc),a1
	move.b	(a1,d0.w),d0
	ext.w	d0
	move.w	d0,$0(a0)
	movea.l	(a7)+,a1
	rts
; hkm.s L_001eb6 (in place of slots.i prefight_x): a0 = slot 2's fighter, d0 = its placing value
pf_x2s:
	lea	(D_002276).l,a0
	move.w	(slot_char+2).l,d0
	move.l	a1,-(a7)
	lea	pf_x2(pc),a1
	move.b	(a1,d0.w),d0
	ext.w	d0
	movea.l	(a7)+,a1
	rts
pf_x1t:		dc.b	6,6,5,6,6,6,1,6,6,6,6	; Kwon .. Merkeva
pf_x2:		dc.b	2,2,1,2,2,2,-1,2,2,2,2
	even
	endc

; a6 = a fighter on the pre-fight screen: d0 its left edge, d1 its right (pixels), d2 its top row (as
; drawn: pack.i draw_frame_new).
pf_edges:
	jsr	(ws_entry).l			; a5: its frame's entry
	move.w	(a6),d0
	lsl.w	#3,d0
	move.w	2(a5),d1
	lsl.w	#4,d1
	tst.w	$8(a6)
	beq.b	.r
	add.w	#16,d0				; (facing left: it ends at x * 8 + 16)
	sub.w	d1,d0
.r:	add.w	d0,d1
	move.w	$2(a6),d2
	sub.w	6(a5),d2
	sub.w	4(a5),d2
	move.w	d0,-(a7)
	jsr	(stage_dy).l
	sub.w	d0,d2
	move.w	(a7)+,d0
	rts

sel_rc:						; d7 = character: d0 = row, d1 = column
	moveq	#0,d0
	move.w	d7,d0
	divu.w	#3,d0
	move.l	d0,d1
	swap	d1
	rts

; d7 = character, a4 = screen: a 2-pixel frame in sel_col around its box.
sel_frame:
	movem.l	d0-d6,-(a7)
	bsr.w	sel_rc
	lsl.w	#5,d0				; just outside the box (its cell's rows 4-30, x
	add.w	#SEL_TOP+2,d0			; 15-93): rows 2 to 32, x 13 to 95
	mulu.w	#96,d1
	add.w	#8*SEL_LEFT+13,d1
	move.w	d1,d5
	add.w	#82,d5
	move.w	d0,d6
	add.w	#30,d6
	move.w	d0,d3				; rows y0, y0 + 1, y1 - 1, y1: across
	bsr.w	.row
	addq.w	#1,d3
	bsr.w	.row
	move.w	d6,d3
	subq.w	#1,d3
	bsr.w	.row
	addq.w	#1,d3
	bsr.w	.row
	move.w	d0,d3				; columns x0, x0 + 1, x1 - 1, x1: down
.col:	move.w	d1,d2
	bsr.w	sel_plot
	addq.w	#1,d2
	bsr.w	sel_plot
	move.w	d5,d2
	bsr.w	sel_plot
	subq.w	#1,d2
	bsr.w	sel_plot
	addq.w	#1,d3
	cmp.w	d6,d3
	bls.b	.col
	movem.l	(a7)+,d0-d6
	rts
.row:	move.w	d1,d2
.x:	bsr.w	sel_plot
	addq.w	#1,d2
	cmp.w	d5,d2
	bls.b	.x
	rts

sel_plot:					; d2 = x, d3 = y, a4 = screen: a sel_col pixel
	movem.l	d0-d2/a0,-(a7)
	move.w	d3,d0
	mulu.w	#40,d0
	move.w	d2,d1
	lsr.w	#3,d1
	add.w	d1,d0
	lea	(a4,d0.w),a0
	not.w	d2
	andi.w	#7,d2				; the bit
	move.w	sel_col(pc),d1
	moveq	#4-1,d0
.p:	lsr.w	#1,d1
	bcc.b	.c
	bset	d2,(a0)
	bra.b	.n
.c:	bclr	d2,(a0)
.n:	lea	$1f40(a0),a0
	dbf	d0,.p
	movem.l	(a7)+,d0-d2/a0
	rts
	endc
	ifne	RES_PART
	even

sel_palette:	dc.w	$112,$000,$335,$567,$444,$500,$754,$765,$532,$643,$733,$421,$700,$123,$233,$777
sel_title:	dc.b	'CHOOSE YOUR FIGHTER',0
sel_hint:	dc.b	'FIRE: SELECT   ESC: BACK',0
	even
sel_prev:	dc.w	0,0			; each player's input last frame
sel_cur:	dc.w	0,0			; each player's cursor
sel_done:	dc.w	-1,-1			; each player's pick (-1: none yet)
sel_players:	dc.w	1
sel_col:	dc.w	SEL_COLOUR		; the frame's colour (sel_frame)
sel_blink:	dc.w	0
sel_hold:	dc.w	0
sel_then:	dc.l	0			; the title after a result's (0: none)
sel_wait:	dc.w	0
sel_new:	dc.b	0			; a press since the screen appeared
	even
sel_idle:	dc.w	0
	endc
