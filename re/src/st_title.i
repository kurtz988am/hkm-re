; st_title.i - the Atari ST's title and its menu's display (ST builds: in the title's file, in title.i's place,
; with the same entries: title_res.i; build.py --define ST, atari/title_st.py's data: build/title_st.bin).
;
; The Amiga shows the remaster's title in 32 colours, 236 lines, by copper lists of its own. The ST has 16 colours
; and 200 lines; the title has both another way (atari/src/boot2.s, the raster list):
; - two palettes: the logo's above row TI_SPLIT, the faces' from it on (the row the menu's band begins at);
; - the rows past 200 in the lower border, opened each frame.
; The screen is one piece (ST_TSCR): the top TI_STOP rows from this file, then the title's picture as it is on the
; disk (a Degas picture, the ST's own format: $58022, unconverted), the loading screen's sticker's band over them.
; Since 2026-11-19 (the user: "make the title picture 200 rows high for the ST version only"; atari/title200.py,
; title_st.py SPLIT_ST, TOP_ST): 200 rows, the lower border shut (the START view whole): TI_STOP 12, the picture's
; first 188 rows; the menu 12 rows lower than the Amiga's, its band from TI_BTOP (the submenus' title row: under
; the logo's foot), the palettes changed there.
; - Fades: BIO_FADE_STEPS steps of two frames: the list as written below (ti_list) copied dimmed (ST_DIM) into
;   one of two places in turn, the copy shown whole from a frame's start.
; - The menu (menu.i): its text is colour 15 with an edge of colour 0, written with the band's rows in one pass
;   (ti_mband: no second screen); the lower palette's colour 15, the picture's own outside the band, is
;   another of its colours there (TI_K: the nearest when dimmed); a text line's colour is colour 15 set a row
;   before it, the selected one's changed by menu_pulse in the list.

TI_SPLIT	equ	TI_STOP+TI_BTOP		; the lower palette's first row
TI_BEND		equ	TI_STOP+TI_BENDP	; the band's end (above the Tiertex and GO! logos)
TI_STEPS	equ	BIO_FADE_STEPS
TI_ROWB		equ	160			; a row's bytes
	ifne	TI_SPLIT-TI_CUT
	fail	"st_title.i: the palettes change at another row than the menu's band begins at (atari/title_st.py SPLIT)"
	endc
	ifgt	TI_BEND-200
	fail	"st_title.i: the band's end past the screen's 200 rows (no lower border)"
	endc

	org	TI_AT
	bra.w	ti_show				; TI_SHOW
	bra.w	ti_stick			; TI_STICK
	bra.w	ti_out				; TI_OUT
	bra.w	ti_in				; TI_IN
	bra.w	ti_minit			; TI_MINIT
	bra.w	ti_mcop				; TI_MCOP
	bra.w	ti_mband			; TI_MBAND
	bra.w	ti_mcut				; TI_MCUT
	bra.w	ti_start			; TI_START
	bra.w	ti_svtext			; TI_SVTXT

; ---- The title -------------------------------------------------------------------------------------
; hkm.s L_000e48: the title at once.
ti_show:
	tst.b	ti_on
	bne.b	.r
	movem.l	d0-d7/a0-a6,-(a7)
	moveq	#0,d7
	bsr.w	ti_screen
	moveq	#TI_STEPS,d5
	bsr.w	ti_level
	bsr.w	ti_mark
	movem.l	(a7)+,d0-d7/a0-a6
.r:	rts

; demo.i dm_end (the screen black): the title faded in.
ti_in:
	movem.l	d0-d7/a0-a6,-(a7)
	moveq	#0,d7
	bsr.b	ti_fade_in
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; title_res.i ti_boot: the loading screen (the title, its sticker) faded in. (No logo before it yet: the ST's
; boot shows none.)
ti_stick:
	movem.l	d0-d7/a0-a6,-(a7)
	moveq	#1,d7
	bsr.b	ti_fade_in
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; hkm.s $E30, $EA4: the title on display: faded out; else whatever is on display, by L_001ca8's fade.
ti_out:
	tst.b	ti_on
	beq.b	.other
	cmpi.l	#$58002,($440).l
	bne.b	.other
	movem.l	d0-d7/a0-a6,-(a7)
	moveq	#TI_STEPS-1,d5
.o:	jsr	(wait_vbl).l			; (the second in ti_level_v)
	bsr.w	ti_level_v
	dbf	d5,.o
	sf	ti_on
	move.l	#black_palette,($440).l
	movem.l	(a7)+,d0-d7/a0-a6
	rts
.other:	jmp	(L_001ca8).l

; d7: the sticker: the screen built, shown black, faded in.
ti_fade_in:
	bsr.b	ti_screen
	moveq	#0,d5
	bsr.w	ti_level
	bsr.b	ti_mark
	moveq	#1,d5
.i:	jsr	(wait_vbl).l			; (the second in ti_level_v)
	bsr.w	ti_level_v
	addq.w	#1,d5
	cmp.w	#TI_STEPS,d5
	bls.b	.i
	rts

; the title on display: said (ti_on), its picture's palette the game's (menu.i: "from the title").
ti_mark:
	st	ti_on
	move.l	#$58002,($440).l
	rts

; d7 = the sticker: the screen's rows: the top's, the picture's 200, the sticker's band over them.
ti_screen:
	movem.l	d0/a0-a1,-(a7)
	lea	(ST_TSCR).l,a1
	lea	ti_top(pc),a0
	move.w	#TI_STOP*TI_ROWB/4-1,d0
.t:	move.l	(a0)+,(a1)+
	dbf	d0,.t
	lea	($58022).l,a0
	move.w	#200*TI_ROWB/4-1,d0
.p:	move.l	(a0)+,(a1)+
	dbf	d0,.p
	move.w	#16*TI_ROWB/4-1,d0		; (16 rows more, black: the opened lower border shows about ten rows
.z:	clr.l	(a1)+				; past the rows: what lies after the screen, st_abi.i ST_TSCR)
	dbf	d0,.z
	tst.b	d7
	beq.b	.r
	lea	(ST_TSCR+TI_SSY*TI_ROWB).l,a1
	lea	ti_band(pc),a0
	move.w	#TI_SSH*TI_ROWB/4-1,d0
.s:	move.l	(a0)+,(a1)+
	dbf	d0,.s
.r:	movem.l	(a7)+,d0/a0-a1
	rts

; d5 = a brightness: the title's list at it, shown from the next frame (ti_level_v: after a frame's wait: a
; fade's step is two frames, as the Amiga's).
ti_level_v:
	jsr	(wait_vbl).l
ti_level:
	movem.l	a0-a1,-(a7)
	lea	ti_list(pc),a1
	lea	(TI_COPT).l,a0
	bchg	#0,ti_flip			; (not into the copy on display)
	beq.b	.a
	lea	(TI_COPT+$200).l,a0
.a:	jsr	(ST_DIM).l
	jsr	(ST_SHOW).l
	movem.l	(a7)+,a0-a1
	rts

; ---- The menu (menu.i) ---------------------------------------------------------------------------------
; options_menu: the title on the screen (no sticker); the title's own list no longer the one shown.
ti_minit:
	move.l	d7,-(a7)
	moveq	#0,d7
	bsr.w	ti_screen
	sf	ti_on
	move.l	(a7)+,d7
	rts

; menu.i menu_band: the band behind the menu, with its text: each of the band's rows from the picture ($58022),
; its pixels of colour 15 given colour TI_K; the text plane's (page_p5: a row 20 words, as the screen's 16
; pixels) in colour 15, and a pixel's edge of colour 0 round it (the text's rows above and below, a pixel left
; and right: glyphs keep their cell's edge columns blank, so words need no carry). One pass: each word of the
; screen is written once, with what it is to show.
ti_mband:
	movem.l	d0-d7/a1-a3,-(a7)
	lea	($58022+TI_BTOP*TI_ROWB).l,a1
	lea	(ST_TSCR+TI_SPLIT*TI_ROWB).l,a3
	movea.l	(page_p5).l,a2
	lea	TI_BTOP*40(a2),a2
	move.w	#(TI_BENDP-TI_BTOP)*20-1,d7
.g:	move.w	-40(a2),d0			; the text above and below, ...
	or.w	40(a2),d0
	move.w	(a2)+,d6			; ... the text
	or.w	d6,d0
	movem.w	(a1)+,d1-d4			; the picture's four planes
	move.w	d1,d5				; its pixels of colour 15 ...
	and.w	d2,d5
	and.w	d3,d5
	and.w	d4,d5
	beq.b	.n
	not.w	d5				; ... to TI_K
	ifeq	TI_K&1
	and.w	d5,d1
	endc
	ifeq	TI_K&2
	and.w	d5,d2
	endc
	ifeq	TI_K&4
	and.w	d5,d3
	endc
	ifeq	TI_K&8
	and.w	d5,d4
	endc
.n:	tst.w	d0
	beq.b	.w
	move.w	d0,d5				; the text and its edge: a pixel wider each way
	add.w	d5,d5
	or.w	d0,d5
	lsr.w	#1,d0
	or.w	d5,d0
	not.w	d0
	and.w	d0,d1
	or.w	d6,d1
	and.w	d0,d2
	or.w	d6,d2
	and.w	d0,d3
	or.w	d6,d3
	and.w	d0,d4
	or.w	d6,d4
.w:	movem.w	d1-d4,(a3)
	addq.l	#8,a3
	dbf	d7,.g
	movem.l	(a7)+,d0-d7/a1-a3
ti_mcut:					; (menu.i menu_cut: a line's cut: done with the band)
	rts

; menu.i start_view, d6 = the START line's row: the text plane's other rows cleared (the view keeps that line
; alone; the band is written again after this).
ti_svtext:
	movem.l	d0-d1/a0,-(a7)
	movea.l	(page_p5).l,a0
	moveq	#0,d1
.r:	move.w	d1,d0
	sub.w	d6,d0
	cmp.w	#8,d0
	bcs.b	.keep
	moveq	#40/4-1,d0
.c:	clr.l	(a0)+
	dbf	d0,.c
	bra.b	.n
.keep:	lea	40(a0),a0
.n:	addq.w	#1,d1
	cmp.w	#200,d1
	bcs.b	.r
	movem.l	(a7)+,d0-d1/a0
	rts

; menu.i menu_copper: the menu's list (menu_list): the top's palette at brightness d6, the lower one at d4 in the
; band and at d6 below it, colour 15 a row before each text line (menu_lines: its row, its colour; -1: the
; selected one's, menu_pulse's) at d5.
ti_mcop:
	movem.l	d0-d7/a0-a2,-(a7)
	movea.l	(menu_list).l,a0
	move.w	d4,d3
	bsr.w	ti_head
	lea	(menu_lines).l,a2
.line:	move.w	(a2)+,d1
	bmi.b	.end
	move.w	(a2)+,d0
	bsr.w	ti_c15
	tst.w	d0
	bpl.b	.col
	move.w	(menu_pulse_col).l,d0		; the selected line: menu_pulse changes it
	move.l	a0,(menu_pulse_at).l
	bra.b	.put
.col:	jsr	(bio_dim).l			; (d5: the text's)
.put:	bsr.w	ti_st
	move.w	d0,(a0)+
	bra.b	.line
.end:	move.w	d6,d3
	bsr.w	ti_tail
	movem.l	(a7)+,d0-d7/a0-a2
	rts

; menu.i start_view: the START view's list as built (SV_COPO; menu.i start_copper shows it dimmed by its step):
; the band at MENU_DIM, the START line (start_row) in the pulse's brightest colour.
; The view stays through the fight's loads, which fill the fighters' areas, the title's screen's place (st_abi.i
; ST_TSCR: a 520's memory, 2026-11-18): on the ST's own screen instead (ST_SCR, free then: no page is swapped
; in), the title's first 200 rows, the lower border shut.
ti_start:
	movem.l	d0-d7/a0-a2,-(a7)
	lea	(ST_TSCR).l,a0
	lea	(ST_SCR).l,a1
	move.w	#200*TI_ROWB/4-1,d0
.c:	move.l	(a0)+,(a1)+
	dbf	d0,.c
	lea	(SV_COPO).l,a0
	moveq	#TI_STEPS,d6
	moveq	#MENU_DIM,d3
	bsr.w	ti_head
	move.l	#ST_SCR,(SV_COPO).l
	move.w	(start_row).l,d1
	bsr.w	ti_c15
	move.w	(menu_pulse_cols+14).l,d0
	bsr.w	ti_st
	move.w	d0,(a0)+
	clr.l	(a0)+				; (RL_END: no lower border, no palette past the band's)
	movem.l	(a7)+,d0-d7/a0-a2
	rts

; a0 = a list, d6 = the picture's brightness, d3 = the band's: its screen, the top's palette, the lower one from
; the band's first row. d7 = 0 (the border's entry not in yet).
ti_head:
	move.l	#ST_TSCR,(a0)+
	lea	ti_pal_a(pc),a1
	move.w	d3,-(a7)
	move.w	d6,d3
	bsr.b	ti_cols
	move.w	(a7)+,d3
	move.w	#TI_SPLIT-1,(a0)+
	move.w	#RL_PAL,(a0)+
	lea	ti_pal_b(pc),a1
	bsr.b	ti_cols
	moveq	#0,d7
	rts

; a0 = a list, d1 = a text line's row (the picture's: 0-199): its entry's first two words (the colour follows),
; the lower border's entry before it if its place is there, with it if they fall together.
ti_c15:	add.w	#TI_STOP-1,d1			; (the row before the line)
	tst.w	d7
	bne.b	.c
	cmp.w	#199,d1
	bcs.b	.c
	bne.b	.open
	moveq	#1,d7
	move.w	d1,(a0)+
	move.w	#RL_C15O,(a0)+
	rts
.open:	bsr.b	ti_open
.c:	move.w	d1,(a0)+
	move.w	#RL_C15,(a0)+
	rts
ti_open:					; (200 rows: the lower border shut, no entry)
	moveq	#1,d7
	rts

; a0 = a list, d3 = a brightness: the lower palette at it from the band's end, the lower border's entry where
; it belongs, the list's end.
ti_tail:
	tst.w	d7
	bne.b	.b
	bsr.b	ti_open
.b:	move.w	#TI_BEND-1,(a0)+
	move.w	#RL_PAL,(a0)+
	lea	ti_pal_b(pc),a1
	bsr.b	ti_cols
	clr.l	(a0)+				; (RL_END)
	rts

; a1 = 16 colours, d3 = a brightness: at it, to (a0)+.
ti_cols:
	movem.l	d0-d1/d5,-(a7)
	move.w	d3,d5
	moveq	#16-1,d1
.c:	move.w	(a1)+,d0
	jsr	(ST_DIM1).l			; (an STE's fourth bits in them: the kernel's, not bio_dim's)
	move.w	d0,(a0)+
	dbf	d1,.c
	movem.l	(a7)+,d0-d1/d5
	rts

; d0 = an Amiga colour (4 bits a gun): the ST's (3).
ti_st:	lsr.w	#1,d0
	and.w	#$777,d0
	rts

; ---- Data --------------------------------------------------------------------------------------------
ti_on:		dc.b	0			; ne: the title's list on display
ti_flip:	dc.b	0			; which of the two copies ti_level writes
	even
ti_list:	dc.l	ST_TSCR			; the title's list as it is at full brightness
ti_pal_a:	incbin	"title_st.bin",0,32
		dc.w	TI_SPLIT-1,RL_PAL
ti_pal_b:	incbin	"title_st.bin",32,32
		dc.w	0,RL_END
ti_top:		incbin	"title_st.bin",64,TI_STOP*TI_ROWB
ti_band:	incbin	"title_st.bin",64+TI_STOP*TI_ROWB,TI_SSH*TI_ROWB
ti_end:
	ifgt	ti_end-TI_AT-TI_ROOM
	fail	"st_title.i: the file is larger than its room (TI_ROOM)"
	endc
