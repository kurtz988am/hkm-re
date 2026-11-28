; title.i - the remaster's 32-colour title (title_res.i; user 2026-11-11): its own file at TI_AT, assembled by
; build.py against the menus' assembly's symbols (build/title_syms.i) and content/title_data.py's data (build/
; title_data.bin: the 32 colours, the top TI_TOP rows' 5 planes, plane 5 of the last 200 rows, the sticker's
; band; title_data.i their sizes). The last 200 rows' planes 1-4 are the title's place's ($58022, as before).
; - The title's copper list (TI_COPT): colour 0 black at once, the title's display window (TI_ROWS lines,
;   from the game's first line), 5 planes; the top rows from here; its colours a line before the picture (a
;   palette the VBL posts meanwhile is overwritten); at the picture's row TI_TOP the pointers to $58022's planes
;   and this file's plane 5 (the loading screen: the sticker's band between); below the picture, the game's
;   display back (4 planes, its window: hkm.s $BEC's), so whatever list comes next finds it as the game set it.
; - Fades: BIO_FADE_STEPS steps, two frames each (content.i bio_dim), the colours patched in the list after a
;   frame's start.
; - The menu (menu.i, AV): its picture's planes 1-4 in the screens as before, plane 5 in TI_P5W0/1, the text
;   colour 31 (all 5 planes) with a black edge, colour 31 per line by the copper; the band behind it dimmed.
; (build.py's wrapper includes the symbols and the data's sizes first)

TI_LINE0	equ	$2c			; the title's first display line: the game's (user 2026-11-11:
						; anchored at the top, as every other screen)
TI_LPIC		equ	TI_LINE0+TI_TOP		; the picture's first ($58022's row 0)
TI_LEND		equ	TI_LINE0+TI_ROWS	; past its last
	ifle	TI_LEND-$100
	fail	"title.i: the list's tail assumes the title ends past line 255"
	endc
TI_STEPS	equ	BIO_FADE_STEPS
TI_PLANE	equ	8000			; a plane of the last 200 rows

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

; ---- The title -------------------------------------------------------------------------------------
; hkm.s L_000e48: the title at once (as the original showed it).
ti_show:
	tst.b	ti_on				; (on already: demo.i dm_end's, then L_000e48+4)
	bne.b	.r
	movem.l	d0-d7/a0-a6,-(a7)
	moveq	#0,d7
	moveq	#TI_STEPS,d5
	bsr.w	ti_on_list
	movem.l	(a7)+,d0-d7/a0-a6
.r:	rts

; demo.i dm_end (the screen black): the title faded in.
ti_in:
	movem.l	d0-d7/a0-a6,-(a7)
	moveq	#0,d7
	bsr.w	ti_fade_in
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; title_res.i ti_boot (the box logo on, the bootblock's list at LOGO_AT): the logo faded out, the loading
; screen (the title, its sticker) faded in.
ti_stick:
	movem.l	d0-d7/a0-a6,-(a7)
	lea	(LOGO_AT).l,a0			; the logo's list as it is
	lea	(TI_LOGO).l,a1
	move.w	#$200/4-1,d0
.k:	move.l	(a0)+,(a1)+
	dbf	d0,.k
	moveq	#TI_STEPS-1,d5
.o:	jsr	(wait_vbl).l			; (the second in ti_dim_list)
	lea	(TI_LOGO).l,a1
	lea	(LOGO_AT).l,a0
	bsr.w	ti_dim_list
	dbf	d5,.o
	moveq	#1,d7
	bsr.w	ti_fade_in
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; hkm.s $E30, $EA4 (the attract's start, the title's hold over): the title on display (ti_on, its palette
; posted): faded out; else whatever is on display, by L_001ca8's fade.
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

; d7: the sticker: the list built black, shown, faded in.
ti_fade_in:
	moveq	#0,d5
	bsr.b	ti_on_list
	moveq	#1,d5
.i:	jsr	(wait_vbl).l			; (the second in ti_level_v)
	bsr.w	ti_level_v
	addq.w	#1,d5
	cmp.w	#TI_STEPS,d5
	bls.b	.i
	rts

; d5 = the brightness, d7 = the sticker: the title's list built and shown from the next frame; the title's
; palette (an ST approximation of colours 0-15, $58002) posted as the game's (menu.i: "from the title").
ti_on_list:
	jsr	(wait_vbl).l
	lea	(TI_COPT).l,a0
	bsr.w	ti_head
	lea	ti_top(pc),a1
	bsr.w	ti_ptrs_top
	bsr.w	ti_colours_wait
	bsr.w	ti_level
	moveq	#0,d4				; the picture from its row 0
	bsr.w	ti_pic_wait
	lea	ti_p5(pc),a2
	bsr.w	ti_ptrs_pic_title
	tst.b	d7
	beq.b	.tail
	move.w	#TI_SY-TI_TOP,d4		; the sticker's band
	bsr.w	ti_pic_wait
	lea	ti_band(pc),a1
	move.l	#TI_SH*40,d1
	bsr.w	ti_ptrs5
	move.w	#TI_SY+TI_SH-TI_TOP,d4		; then the picture, past it
	bsr.w	ti_pic_wait
	lea	ti_p5(pc),a2
	bsr.w	ti_ptrs_pic_title
.tail:	bsr.w	ti_tail
	pea	(TI_COPT).l
	move.l	(a7)+,($dff080).l
	st	ti_on
	move.l	#$58002,($440).l
	rts

; d5: the title's colours 1-30 at that brightness in its list (colour 0 black; 31 unused). ti_level_v (the
; list on display): worked out first, written just after the next frame's start (user 2026-11-12: the fades
; flickered, the logo most: bio_dim's 3 divides a colour, the patch done in place took some 60 lines on a
; 68000, the copper reading the moves at line TI_LINE0-2 found the later colours, the logo's, a step behind
; on each step's first frame).
ti_level_v:
	bsr.b	ti_lcalc
	jsr	(wait_vbl).l
	bra.b	ti_lpost
ti_level:
	bsr.b	ti_lcalc
ti_lpost:
	movem.l	d1/a0-a1,-(a7)
	movea.l	ti_colat(pc),a0
	addq.l	#4+2,a0				; (past colour 0's move: its value)
	lea	ti_dims(pc),a1
	moveq	#30-1,d1
.p:	move.w	(a1)+,(a0)
	addq.l	#4,a0
	dbf	d1,.p
	movem.l	(a7)+,d1/a0-a1
	rts
ti_lcalc:
	movem.l	d0-d1/a0-a1,-(a7)
	lea	ti_pal+2(pc),a0
	lea	ti_dims(pc),a1
	moveq	#30-1,d1
.c:	move.w	(a0)+,d0
	jsr	(bio_dim).l
	move.w	d0,(a1)+
	dbf	d1,.c
	movem.l	(a7)+,d0-d1/a0-a1
	rts

; ---- The lists' parts --------------------------------------------------------------------------------
; a0: the head: colour 0 black, the window, the fetch, 5 planes, no scroll, no modulo.
ti_head:
	sf	ti_wrap
	move.l	#$01800000,(a0)+
	move.l	#$008e0081|(TI_LINE0<<8),(a0)+
	move.l	#$009000c1|((TI_LEND&$ff)<<8),(a0)+
	move.l	#$00920038,(a0)+
	move.l	#$009400d0,(a0)+
	move.l	#$01005200,(a0)+
	move.l	#$01020000,(a0)+
	move.l	#$01080000,(a0)+
	move.l	#$010a0000,(a0)+
	rts

; a0, a1 = the first of 5 planes TI_TOP rows each: their pointers.
ti_ptrs_top:
	move.l	#TI_TOP*40,d1
						; (on into ti_ptrs5)
; a0, a1 = the first of 5 planes, d1 = from one to the next: their pointers (BPL1PT .. BPL5PT).
ti_ptrs5:
	movem.l	d0/d2-d3/a1,-(a7)
	move.w	#$00e0,d3
	moveq	#5-1,d2
.p:	move.l	a1,d0
	swap	d0
	move.w	d3,(a0)+
	move.w	d0,(a0)+
	addq.w	#2,d3
	swap	d0
	move.w	d3,(a0)+
	move.w	d0,(a0)+
	addq.w	#2,d3
	adda.l	d1,a1
	dbf	d2,.p
	movem.l	(a7)+,d0/d2-d3/a1
	rts

; a0, d4 = the picture's row, a2 = plane 5 of its 200 rows: the pointers to $58022's planes 1-4 (the title as
; loaded) and plane 5 from that row.
ti_ptrs_pic_title:
	lea	($58022).l,a1
						; (on into ti_ptrs_pic)
; a0, d4 = the row, a1 = planes 1-4 (TI_PLANE apart), a2 = plane 5: their pointers from that row.
ti_ptrs_pic:
	movem.l	d0-d3/a1-a2,-(a7)
	move.w	d4,d0
	mulu.w	#40,d0
	adda.l	d0,a1
	adda.l	d0,a2
	move.w	#$00e0,d3
	moveq	#5-1,d2
.p:	move.l	a1,d0
	tst.w	d2
	bne.b	.s
	move.l	a2,d0
.s:	swap	d0
	move.w	d3,(a0)+
	move.w	d0,(a0)+
	addq.w	#2,d3
	swap	d0
	move.w	d3,(a0)+
	move.w	d0,(a0)+
	addq.w	#2,d3
	adda.l	#TI_PLANE,a1
	dbf	d2,.p
	movem.l	(a7)+,d0-d3/a1-a2
	rts

; a0, d4 = the picture's row: a wait for the end of the line before it (the pointers set in the border).
; Past line 255 the wait's 8 bits need the PAL wrap's wait first (once a list: ti_wrap; the title's rows
; from 166 on: the menu's band's end, its hint).
ti_pic_wait:
	move.w	d4,-(a7)
	add.w	#TI_LPIC-1,d4
	cmp.w	#$100,d4
	bcs.b	.w
	tst.b	ti_wrap
	bne.b	.w
	st	ti_wrap
	move.l	#$ffdffffe,(a0)+
.w:	lsl.w	#8,d4
	or.w	#$e1,d4
	move.w	d4,(a0)+
	move.w	#$fffe,(a0)+
	move.w	(a7)+,d4
	rts

; a0: a wait two lines before the title, its 32 colours black (ti_level, ti_mcolours fill them in).
ti_colours_wait:
	move.l	#((TI_LINE0-2)<<24)|$01fffe,(a0)+
	move.l	a0,ti_colat
	move.w	#$0180,d0
	moveq	#32-1,d1
.c:	move.w	d0,(a0)+
	clr.w	(a0)+
	addq.w	#2,d0
	dbf	d1,.c
	rts

; a0: past the title, the game's display back (hkm.s $BEC: 4 planes, its window), the list's end.
ti_tail:
	tst.b	ti_wrap
	bne.b	.w
	move.l	#$ffdffffe,(a0)+
.w:	move.l	#((TI_LEND&$ff)<<24)|$01fffe,(a0)+
	move.l	#$01004200,(a0)+
	move.l	#$008e2c81,(a0)+
	move.l	#$0090f4c1,(a0)+
	move.l	#$fffffffe,(a0)+
	rts

; a1 = a copper list as built, a0 = its copy on display, d5 = a brightness: the colour moves at that
; brightness (as demo.i dm_dim; at most $200 bytes), worked out first (ti_dims), written just after the next
; frame's start (as ti_level_v: the box logo's graded colour a move a line).
ti_dim_list:
	movem.l	d0-d2/a0-a2,-(a7)
	moveq	#0,d2				; (0: worked out, 1: written)
.pass:	movem.l	a0-a1,-(a7)
	lea	ti_dims(pc),a2
	move.w	#$200/4-1,d1
.m:	move.l	(a1)+,d0
	cmp.l	#$fffffffe,d0
	beq.b	.e
	swap	d0
	btst	#0,d0				; (a wait)
	bne.b	.n
	cmp.w	#$0180,d0
	bcs.b	.n
	cmp.w	#$01be,d0
	bhi.b	.n
	tst.w	d2
	bne.b	.w
	swap	d0
	jsr	(bio_dim).l
	move.w	d0,(a2)+
	bra.b	.n
.w:	move.w	(a2)+,2(a0)
.n:	addq.l	#4,a0
	dbf	d1,.m
.e:	movem.l	(a7)+,a0-a1
	tst.w	d2
	bne.b	.r
	jsr	(wait_vbl).l
	moveq	#1,d2
	bra.b	.pass
.r:	movem.l	(a7)+,d0-d2/a0-a2
	rts

; ---- The menu (menu.i) ---------------------------------------------------------------------------------
; options_menu: the title's planes 1-4 on both screens, plane 5 in both buffers' TI_P5W0/1; the title's own
; list no longer shown.
ti_minit:
	movem.l	d0-d1/a0-a1,-(a7)
	lea	($70000).l,a0
	moveq	#2-1,d1
.s:	lea	($58022).l,a1
	move.w	#4*TI_PLANE/4-1,d0
.c:	move.l	(a1)+,(a0)+
	dbf	d0,.c
	lea	$8000-4*TI_PLANE(a0),a0
	dbf	d1,.s
	lea	(TI_P5W0).l,a0
	moveq	#2-1,d1
.p:	lea	ti_p5(pc),a1
	move.w	#TI_PLANE/4-1,d0
.q:	move.l	(a1)+,(a0)+
	dbf	d0,.q
	dbf	d1,.p
	sf	ti_on
	movem.l	(a7)+,d0-d1/a0-a1
	rts

; page_scr's buffer's plane 5 (menu_bufs: $70000's TI_P5W0, $78000's TI_P5W1) -> a2.
ti_p5w:
	lea	(TI_P5W0).l,a2
	cmpi.l	#$70000,(page_scr).l
	beq.b	.r
	lea	(TI_P5W1).l,a2
.r:	rts

; menu.i menu_band: page_scr's band behind the menu back from the title, planes 1-5.
ti_mband:
	movem.l	d0-d1/a0-a3,-(a7)
	bsr.b	ti_p5w
	lea	($58022+MENU_DIM_TOP*40).l,a0
	movea.l	(page_scr).l,a1
	lea	MENU_DIM_TOP*40(a1),a1
	moveq	#4-1,d1
.rp:	movea.l	a0,a3
	move.l	a1,-(a7)
	move.w	#(MENU_DIM_END-MENU_DIM_TOP)*40/4-1,d0
.rc:	move.l	(a3)+,(a1)+
	dbf	d0,.rc
	movea.l	(a7)+,a1
	adda.l	#TI_PLANE,a0
	adda.l	#TI_PLANE,a1
	dbf	d1,.rp
	lea	ti_p5+MENU_DIM_TOP*40(pc),a0
	lea	MENU_DIM_TOP*40(a2),a2
	move.w	#(MENU_DIM_END-MENU_DIM_TOP)*40/4-1,d0
.p5:	move.l	(a0)+,(a2)+
	dbf	d0,.p5
	movem.l	(a7)+,d0-d1/a0-a3
	rts

; menu.i menu_cut: d0 = a text line's row: its text (page_p5) and a one-pixel edge round it cut out of
; page_scr's planes 1-4 and its plane 5 (rows -1 .. 8 of the line), the text then in all 5 (colour 31).
ti_mcut:
	movem.l	d0-d3/d7/a2-a4,-(a7)
	movea.l	a2,a4
	bsr.b	ti_p5w
	exg	a2,a4				; a4: plane 5
	subq.w	#1,d0
	mulu.w	#40,d0
	movea.l	(page_p5).l,a2
	adda.l	d0,a2
	movea.l	(page_scr).l,a3
	adda.l	d0,a3
	adda.l	d0,a4
	move.w	#10*20-1,d7			; 10 rows of 20 words
.ow:	move.w	-40(a2),d1			; the text, one pixel wider in each direction
	or.w	(a2),d1				; (glyphs keep their cell's edge columns blank)
	or.w	40(a2),d1
	move.w	d1,d2
	add.w	d2,d2
	or.w	d1,d2
	lsr.w	#1,d1
	or.w	d2,d1
	not.w	d1
	move.w	(a2),d3				; the text itself
	and.w	d1,(a3)
	or.w	d3,(a3)
	and.w	d1,TI_PLANE(a3)
	or.w	d3,TI_PLANE(a3)
	and.w	d1,2*TI_PLANE(a3)
	or.w	d3,2*TI_PLANE(a3)
	and.w	d1,3*TI_PLANE(a3)
	or.w	d3,3*TI_PLANE(a3)
	and.w	d1,(a4)
	or.w	d3,(a4)
	addq.l	#2,a2
	addq.l	#2,a3
	addq.l	#2,a4
	dbf	d7,.ow
	movem.l	(a7)+,d0-d3/d7/a2-a4
	rts

; menu.i menu_copper: the menu's list (menu_list) for page_scr's buffer: the title's palette at brightness
; d6, d4 in the band behind the menu (MENU_DIM_TOP-MENU_DIM_END), colour 31 per text line (menu_lines; -1:
; the selected one, menu_pulse's) at d5.
ti_mcop:
	movem.l	d0-d7/a0-a2,-(a7)
	move.w	d4,d7				; (the band's)
	movea.l	(menu_list).l,a0
	bsr.w	ti_head
	lea	ti_top(pc),a1
	bsr.w	ti_ptrs_top
	bsr.w	ti_colours_wait
	move.w	d6,d3
	moveq	#0,d2				; colours 0-30
	bsr.w	ti_mcolours
	moveq	#0,d4
	bsr.w	ti_pic_wait
	movea.l	(page_scr).l,a1
	move.l	a2,-(a7)
	bsr.w	ti_p5w
	bsr.w	ti_ptrs_pic
	movea.l	(a7)+,a2
	move.w	#MENU_DIM_TOP,d4		; the band
	move.w	d7,d3
	bsr.w	ti_band_cols
	lea	(menu_lines).l,a1
.line:	move.w	(a1)+,d4
	bmi.b	.end
	move.w	(a1)+,d0
	bsr.w	ti_pic_wait
	move.w	#$01be,(a0)+			; COLOR31
	tst.w	d0
	bpl.b	.col
	move.w	(menu_pulse_col).l,(a0)		; the selected line: menu_pulse changes it
	move.l	a0,(menu_pulse_at).l
	addq.l	#2,a0
	bra.b	.line
.col:	jsr	(bio_dim).l			; (d5: the text's)
	move.w	d0,(a0)+
	bra.b	.line
.end:	move.w	#MENU_DIM_END,d4
	move.w	d6,d3
	bsr.w	ti_band_cols
	bsr.w	ti_tail
	movem.l	(a7)+,d0-d7/a0-a2
	rts

; ti_colat's 31 colour values (0-30) at brightness d3 (the title's palette).
ti_mcolours:
	movem.l	d0-d1/d5/a0-a1,-(a7)
	move.w	d3,d5
	movea.l	ti_colat(pc),a0
	addq.l	#2,a0
	lea	ti_pal(pc),a1
	moveq	#31-1,d1
.c:	move.w	(a1)+,d0
	jsr	(bio_dim).l
	move.w	d0,(a0)
	addq.l	#4,a0
	dbf	d1,.c
	movem.l	(a7)+,d0-d1/d5/a0-a1
	rts

; a0, d4 = the picture's row, d3 = a brightness: colours 1-30 at it from that row (the title's palette); 15
; moves at the end of each of the two lines before (30 do not fit one line's border: they would reach into
; the row's left edge).
ti_band_cols:
	movem.l	d0-d2/d4-d5/a1,-(a7)
	move.w	d3,d5
	lea	ti_pal+2(pc),a1
	move.w	#$0182,d2
	subq.w	#1,d4
	bsr.w	ti_pic_wait
	moveq	#15-1,d1
	bsr.b	.mv
	addq.w	#1,d4
	bsr.w	ti_pic_wait
	moveq	#15-1,d1
	bsr.b	.mv
	movem.l	(a7)+,d0-d2/d4-d5/a1
	rts
.mv:	move.w	(a1)+,d0
	jsr	(bio_dim).l
	move.w	d2,(a0)+
	move.w	d0,(a0)+
	addq.w	#2,d2
	dbf	d1,.mv
	rts

; menu.i start_view (page_scr: the buffer it hands to the game's load, its START line cut): its plane 5 and
; the top rows to the sounds' pool, and the view's list there (SV_COP, kept as built in SV_COPO: menu.i
; start_copper fades it): the title's palette, the band dimmed (MENU_DIM), the START line (start_row) in the
; pulse's brightest colour.
ti_start:
	movem.l	d0-d7/a0-a2,-(a7)
	bsr.w	ti_p5w
	lea	(SV_P5).l,a0
	move.w	#TI_PLANE/4-1,d0
.p5:	move.l	(a2)+,(a0)+
	dbf	d0,.p5
	lea	ti_top(pc),a1
	lea	(SV_TOP).l,a0
	move.w	#5*TI_TOP*40/4-1,d0
.tp:	move.l	(a1)+,(a0)+
	dbf	d0,.tp
	lea	(SV_COP).l,a0
	bsr.w	ti_head
	lea	(SV_TOP).l,a1
	bsr.w	ti_ptrs_top
	bsr.w	ti_colours_wait
	moveq	#TI_STEPS,d3
	bsr.w	ti_mcolours
	moveq	#0,d4
	bsr.w	ti_pic_wait
	movea.l	(page_scr).l,a1
	lea	(SV_P5).l,a2
	bsr.w	ti_ptrs_pic
	move.w	#MENU_DIM_TOP,d4
	moveq	#MENU_DIM,d3
	bsr.w	ti_band_cols
	move.w	(start_row).l,d4
	bsr.w	ti_pic_wait
	move.w	#$01be,(a0)+
	move.w	(menu_pulse_cols+14).l,(a0)+	; the brightest of the pulse
	move.w	#MENU_DIM_END,d4
	moveq	#TI_STEPS,d3
	bsr.w	ti_band_cols
	bsr.w	ti_tail
	lea	(SV_COP).l,a0
	lea	(SV_COPO).l,a1
	move.w	#$400/4-1,d0
.k:	move.l	(a0)+,(a1)+
	dbf	d0,.k
	movem.l	(a7)+,d0-d7/a0-a2
	rts

; ---- Data --------------------------------------------------------------------------------------------
ti_colat:	dc.l	0			; the list's colour moves (ti_colours_wait)
ti_on:		dc.b	0			; ne: the title's list on display (ti_on_list)
ti_wrap:	dc.b	0			; ne: the list being built has its wrap's wait (ti_pic_wait)
	even
ti_dims:	ds.w	$200/4			; a fade step's colours (ti_level_v, ti_dim_list)
ti_pal:		incbin	"title_data.bin",0,64	; (build/: the wrapper's directory)
ti_top:		incbin	"title_data.bin",64,5*TI_TOP*40
ti_p5:		incbin	"title_data.bin",64+5*TI_TOP*40,TI_PLANE
ti_band:	incbin	"title_data.bin",64+5*TI_TOP*40+TI_PLANE,5*TI_SH*40
ti_end:
	ifgt	ti_end-TI_AT-TI_ROOM
	fail	"title.i: the file is larger than its room (TI_ROOM)"
	endc
	ifgt	SV_END-snd_pool-SND_POOL_LEN
	fail	"title.i: the START view does not fit the sounds' pool"
	endc
