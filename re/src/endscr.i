; endscr.i - the remaster's end screens (user 2026-11-14: a picture for each ending, "centred-top and the text is
; streamed underneath"; "if the text doesn't fit the area under the image, can it auto-scroll?"): its own file
; at ES_AT, loaded and called by talk.i ending_go at an ending (no fight follows: both fighters' areas are
; idle), assembled by build.py against the menus' assembly's symbols (build/endscr_syms.i), with
; build/endscr_dir.i (es_dir: each picture's place on the disk) and build/endscr_text.i (es_texts:
; content/endscr.py) after it. The menus' half is in (content.i's and talk.i's routines, the pages' font).
; - es_show, d0 = the ending: 0-10 a fighter's gauntlet ending (192 x 120, 16 colours, in the middle of the
;   screen's first 128 rows), 11 the story's (320 x 200, 32 colours). The page before it (the win scene, the
;   last defeat page) stays on display while the picture's file loads, is faded out, and the picture draws
;   itself row by row as it is unpacked: no black screen but the fade's.
; - A picture's file (content/endscr.py): its colours (a word each), then its pixels deflated (zlib's): the
;   gauntlet's two a byte, the story's one a byte. es_inflate (a port of zlib's puff.c: stored, fixed and
;   dynamic blocks, a code decoded a bit at a time) writes them to ES_CHUNKY and calls es_rows as each row is
;   whole: the row turned into the screen's planes.
; - The screen: its own copper list (ES_COP), 256 lines from the game's first: the picture's planes, then one
;   plane for the text (ES_TEXT, all the text's lines one under the other; the window on it moved a row a
;   frame: the scroll), its colour the name's then the text's; past the last line the game's display back
;   (title.i ti_tail's way).
; - The text: typed ES_RATE frames a character; a line that would end below the window: the window scrolled up
;   first. Fire (a fresh press): the line's rest at once; once all is typed: on. Else ES_HOLD frames, then
;   faded out and the game's display back (content.i page_restore).

ES_PACK		equ	ES_AT+$2000		; the picture's file as loaded (24 KB at most)
	ifnd	ST
ES_CHUNKY	equ	ES_PACK+$6000		; its pixels unpacked (64,000 bytes at most)
ES_PLANES	equ	ES_CHUNKY+$10000	; its planes (the story's 5 x 8000; the gauntlet's 4 x 5120)
ES_TEXT		equ	ES_PLANES+$a000		; the text's plane: 40 bytes a row, ES_TROWS rows
	else					; (the ST: no planes, the pixels two a byte, 32,000 bytes at most,
ES_CHUNKY	equ	ES_AT+$18000		; clear of the title's screen at $34000, st_abi.i ST_TSCR)
ES_PLANES	equ	ES_CHUNKY+$8000		; (cleared at the start: the text's plane, the list, the tables)
ES_TEXT		equ	ES_PLANES
	endc
ES_TLINES	equ	30			; lines at most (content/endscr.py MAX_LINES)
ES_TROWS	equ	18+9*ES_TLINES+128+8
ES_COP		equ	ES_TEXT+40*ES_TROWS	; the copper list
ES_WORK		equ	ES_COP+$200		; es_inflate's tables:
ES_HLEN		equ	ES_WORK			; the literal and length codes: 16 counts, 288 symbols (words)
ES_HDIST	equ	ES_HLEN+32+2*288	; the distance codes: 16 counts, 30 symbols
ES_HCL		equ	ES_HDIST+32+2*30	; the code lengths' codes: 16 counts, 19 symbols
ES_LENS		equ	ES_HCL+32+2*19		; the code lengths read: 288 + 32 bytes
ES_END		equ	ES_LENS+320
	ifgt	ES_END-KWON_DIR-AREA_LEN
	fail	"endscr.i: its memory ends past the fighters' areas"
	endc

ES_RATE		equ	2			; frames a character (talk.i STREAM_RATE)
ES_HOLD		equ	20*50			; frames the finished text stays at most (content.i STORY_HOLD)
ES_NAMECOL	equ	$fc4			; the name's colour, the text's (content/bios.py COLOURS)
ES_TEXTCOL	equ	$ace
ES_LINE0	equ	$2c			; the display's first line (the game's)
ES_PS16		equ	40*128			; a plane of the gauntlet's screen (its picture's 128 rows)
ES_PS32		equ	8000			; ... of the story's

; a screen's geometry (es_geo16, es_geo32):
G_COLS		equ	0			; colours
G_BPLCON	equ	2			; BPLCON0 for its planes
G_PLANES	equ	4			; planes
G_PSIZE		equ	6			; from a plane to the next (long)
G_PICROWS	equ	10			; the picture's rows on the screen (its margin too)
G_FIRST		equ	12			; the picture's first byte in a plane
G_RBYTES	equ	14			; unpacked bytes a row
G_ROWS		equ	16			; rows
G_WIN		equ	18			; the text's window: rows
G_BASE		equ	20			; the first line's row in the text's plane
G_NAMEEND	equ	22			; the row the name's colour ends at (0: no name)

	org	ES_AT
	bra.w	es_show

	ifnd	ST
es_geo16:	dc.w	16,$4200,4
		dc.l	ES_PS16
		dc.w	128,8*40+8,96,120,128,18,14
es_geo32:	dc.w	32,$5200,5
		dc.l	ES_PS32
		dc.w	200,0,320,200,56,2,0
	else
; The ST (user 2026-11-18, "on with your plan": the end screens): the title's screen (ST_TSCR, 236 rows: the lower
; border opened), the picture drawn into it as it is unpacked, the text's window under it: the text's plane copied
; into its rows' first plane whenever it changes (es_win), its colours from the window's top by the raster list
; (es_list: in ES_COP's place; the name's colour to the text's at the name's end). The pictures in 16 of the ST's
; colours, each a byte two pixels (build.py: content/endscr.py pictures_st). G_PICROWS: the window's first row;
; G_FIRST: the picture's first byte in the screen; G_WIN: the window's rows, whole lines (9 rows each) so that a
; line is never cut at rest: the gauntlet's 108 (12 lines), the story's 27 (3 lines) from row 205 (the lower
; border's entry is at 199 and none may be at 200; 34 rows showed a half line at the top).
ES_STROW	equ	160			; the ST's screen: bytes a row
ES_SROWS	equ	252			; its rows (236), and 16 more cleared: the opened lower border shows
						; about ten rows past them (at $34000: what lies after it, st_abi.i)
ES_NAMEST	equ	(ES_NAMECOL>>1)&$777	; the name's colour, the text's, the ST's 3 bits a gun
ES_TEXTST	equ	(ES_TEXTCOL>>1)&$777
es_geo16:	dc.w	16,0,4
		dc.l	0
		dc.w	128,8*ES_STROW+32,96,120,108,18,14
es_geo32:	dc.w	16,0,4
		dc.l	0
		dc.w	205,0,160,200,27,2,0
	endc

; d0 = the ending (0-10 a gauntlet's winner, 11 the story's). All registers kept.
es_show:
	movem.l	d0-d7/a0-a6,-(a7)
	lea	es_geo16(pc),a6
	sf	es_story
	cmp.w	#11,d0
	bne.b	.g
	lea	es_geo32(pc),a6
	st	es_story
.g:	move.l	a6,es_geo
	move.w	d0,es_which
	lea	es_dir(pc),a0			; the picture's file: its place on the disk, its length
	mulu.w	#6,d0
	adda.w	d0,a0
	lea	es_ld(pc),a1			; (its place is to the byte: user 2026-11-17, the disk's layout. The
	move.l	(a0)+,d1			; loader reads from a sector's start: from its first sector's, the
	moveq	#0,d0				; bytes before it landing below ES_PACK, in this file's unused room)
	move.w	(a0),d0
	move.l	d1,8(a1)
	andi.l	#511,d1
	sub.l	d1,8(a1)
	add.l	d1,d0
	move.l	d0,4(a1)
	move.l	#ES_PACK,d0
	sub.l	d1,d0
	move.l	d0,(a1)
	movea.l	a1,a0
	jsr	(disk_load_at).l		; (the page before still on display)
	lea	(ES_PLANES).l,a0		; the planes, the text's, the list, the tables: cleared
	move.w	#(ES_END-ES_PLANES+3)/4-1,d0
.clr:	clr.l	(a0)+
	dbf	d0,.clr
	ifnd	ST
	bsr.w	es_build
	else
	lea	(ST_TSCR).l,a0			; (the ST: its screen; the page before is the game's own)
	move.w	#ES_SROWS*ES_STROW/4-1,d0
.cst:	clr.l	(a0)+
	dbf	d0,.cst
	lea	(ES_PACK).l,a0			; the colours as shown (es_dims: the fade's), the stream past them
	lea	es_dims(pc),a1
	moveq	#16-1,d0
.col:	move.w	(a0)+,(a1)+
	dbf	d0,.col
	move.l	a0,es_stream
	move.w	#ES_NAMEST,d0
	tst.w	G_NAMEEND(a6)
	bne.b	.nc
	move.w	#ES_TEXTST,d0
.nc:	move.w	d0,(a1)+
	move.w	d0,es_cols
	move.w	#ES_TEXTST,(a1)
	move.w	#ES_TEXTST,es_cols+2
	endc
	clr.w	es_scr
	bsr.w	es_setscroll
	jsr	(story_out).l			; the page before: faded out (content.i)
	sf	(story_view_on).l
	jsr	(wait_vbl).l
	ifnd	ST
	move.l	#ES_COP,($dff080).l
	else
	lea	(ES_COP).l,a0			; (the ST: its raster list)
	jsr	(ST_SHOW).l
	endc
	movea.l	es_stream(pc),a0		; the picture: unpacked, each row drawn as it is whole
	lea	(ES_CHUNKY).l,a1
	move.l	a1,es_done
	clr.w	es_row
	bsr.w	es_rows				; (a5: the first row's end)
	bsr.w	es_inflate
	bsr.w	es_rows
	movea.l	es_geo(pc),a6			; (es_inflate uses every register)
	lea	es_texts(pc),a4			; the text: its name, its lines
	move.w	es_which(pc),d7
	add.w	d7,d7
	adda.w	(a4,d7.w),a4
	sf	(story_fire).l			; fire: a fresh press (content.i bio_vbl)
	sf	(story_up).l
	st	(story_wait).l
	tst.b	(a4)				; the name: in the middle of its line
	beq.b	.nn
	movea.l	a4,a0
.len:	tst.b	(a0)+
	bne.b	.len
	move.l	a0,d0
	sub.l	a4,d0
	subq.w	#1,d0
	moveq	#40,d1
	sub.w	d0,d1
	lsr.w	#1,d1
	lea	(ES_TEXT+4*40).l,a2
	adda.w	d1,a2
.nm:	moveq	#0,d1
	move.b	(a4)+,d1
	beq.b	.lines
	bsr.w	es_glyph
	bra.b	.nm
.nn:	addq.l	#1,a4
.lines:	moveq	#0,d4				; d4: the line
.line:	cmpi.b	#$ff,(a4)
	beq.b	.typed
	move.w	d4,d0				; its last row inside the window: the scroll it needs
	mulu.w	#9,d0
	add.w	G_BASE(a6),d0
	move.w	d0,d3				; (d3: its first row)
	add.w	#9,d0
	sub.w	G_WIN(a6),d0
	bpl.b	.sc
	moveq	#0,d0
.sc:	cmp.w	es_scr(pc),d0
	bls.b	.go
	jsr	(wait_vbl).l
	addq.w	#1,es_scr
	bsr.w	es_setscroll
	bra.b	.sc
.go:	mulu.w	#40,d3
	lea	(ES_TEXT).l,a2
	adda.l	d3,a2
	sf	es_fast
.ch:	moveq	#0,d1
	move.b	(a4)+,d1
	beq.b	.eol
	bsr.w	es_glyph
	tst.b	es_fast
	bne.b	.ch
	moveq	#ES_RATE-1,d2
.w:	jsr	(wait_vbl).l
	bsr.w	es_fire
	beq.b	.nf
	st	es_fast				; (fire: the line's rest at once)
	bra.b	.ch
.nf:	dbf	d2,.w
	bra.b	.ch
.eol:	addq.w	#1,d4
	bra.b	.line
.typed:	move.w	#ES_HOLD-1,d2			; all typed: until fire, ES_HOLD frames at most
.hold:	jsr	(wait_vbl).l
	bsr.w	es_fire
	bne.b	.out
	dbf	d2,.hold
.out:	sf	(story_wait).l
	moveq	#BIO_FADE_STEPS-1,d5		; faded out
.fo:	bsr.w	es_dim
	jsr	(wait_vbl).l
	jsr	(wait_vbl).l
	bsr.w	es_post
	dbf	d5,.fo
	movea.l	($408).l,a0			; the game's screen: empty under its display
	move.w	#4*8000/4-1,d0
.cs:	clr.l	(a0)+
	dbf	d0,.cs
	jsr	(page_restore).l		; the game's display back, its palette black (content.i)
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; A fresh fire press since the last (content.i bio_vbl's story_fire): ne.
es_fire:
	tst.b	(story_fire).l
	beq.b	.r
	sf	(story_fire).l
	sf	(story_up).l			; (the next: after a release)
	moveq	#1,d0
.r:	rts

; d1 = a character, a2 = its place in the text's plane: drawn (the pages' font, 8 rows), a2 the next place.
es_glyph:
	movem.l	d1-d2/a0-a1,-(a7)
	sub.w	#$20,d1
	lsl.w	#3,d1
	lea	(bio_font).l,a0
	adda.w	d1,a0
	movea.l	a2,a1
	moveq	#8-1,d2
.r:	move.b	(a0)+,(a1)
	lea	40(a1),a1
	dbf	d2,.r
	addq.l	#1,a2
	ifd	ST
	bsr.w	es_win				; (the ST: shown in its window)
	endc
	movem.l	(a7)+,d1-d2/a0-a1
	rts

	ifnd	ST
; The copper list (a6 = the geometry), the picture's colours from its file (ES_PACK), es_stream past them.
es_build:
	movem.l	d0-d3/a0-a1,-(a7)
	lea	(ES_COP).l,a0
	move.l	#$01800000,(a0)+
	move.l	#$008e0081|(ES_LINE0<<8),(a0)+
	move.l	#$009000c1|(((ES_LINE0+256)&$ff)<<8),(a0)+
	move.l	#$00920038,(a0)+
	move.l	#$009400d0,(a0)+
	move.w	#$0100,(a0)+
	move.w	G_BPLCON(a6),(a0)+
	move.l	#$01020000,(a0)+
	move.l	#$01080000,(a0)+
	move.l	#$010a0000,(a0)+
	move.l	#ES_PLANES,d0			; the picture's planes
	move.w	#$00e0,d3
	move.w	G_PLANES(a6),d2
	subq.w	#1,d2
.p:	swap	d0
	move.w	d3,(a0)+
	move.w	d0,(a0)+
	addq.w	#2,d3
	swap	d0
	move.w	d3,(a0)+
	move.w	d0,(a0)+
	addq.w	#2,d3
	add.l	G_PSIZE(a6),d0
	dbf	d2,.p
	move.l	#((ES_LINE0-2)<<24)|$01fffe,(a0)+	; its colours, two lines before it (the palette the
	move.l	a0,es_colat			; VBL posts meanwhile is overwritten: title.i)
	lea	(ES_PACK).l,a1
	move.w	#$0180,d0
	move.w	G_COLS(a6),d1
	subq.w	#1,d1
.c:	move.w	d0,(a0)+
	move.w	(a1)+,(a0)+
	addq.w	#2,d0
	dbf	d1,.c
	move.l	a1,es_stream
	move.w	G_PICROWS(a6),d0		; past the picture's last line: one plane, the text's window
	add.w	#ES_LINE0-1,d0
	lsl.w	#8,d0
	or.w	#$e1,d0
	move.w	d0,(a0)+
	move.w	#$fffe,(a0)+
	move.l	#$01001200,(a0)+
	move.l	a0,es_tptr
	move.l	#$00e00000,(a0)+
	move.l	#$00e20000,(a0)+
	move.w	#$0182,(a0)+
	move.l	a0,es_c1a
	move.w	#ES_NAMECOL,d1
	tst.w	G_NAMEEND(a6)
	bne.b	.n
	move.w	#ES_TEXTCOL,d1
.n:	move.w	d1,(a0)+
	move.w	d1,es_cols
	move.l	a0,es_w2			; the name's colour to the text's: this wait at the name's end
	move.w	d0,(a0)+			; (es_setscroll)
	move.w	#$fffe,(a0)+
	move.w	#$0182,(a0)+
	move.l	a0,es_c1b
	move.w	#ES_TEXTCOL,(a0)+
	move.w	#ES_TEXTCOL,es_cols+2
	move.l	#$ffdffffe,(a0)+		; past the last line (300): the game's display back, as
	move.l	#(((ES_LINE0+256)&$ff)<<24)|$01fffe,(a0)+	; title.i ti_tail
	move.l	#$01004200,(a0)+
	move.l	#$008e2c81,(a0)+
	move.l	#$0090f4c1,(a0)+
	move.l	#$fffffffe,(a0)+
	movem.l	(a7)+,d0-d3/a0-a1
	rts

; The text's window at es_scr rows down its plane, the name's colour's end with it (the list on display:
; called at a frame's start).
es_setscroll:
	movem.l	d0-d1/a0/a6,-(a7)
	movea.l	es_geo(pc),a6
	move.w	es_scr(pc),d0
	move.w	d0,d1
	mulu.w	#40,d1
	add.l	#ES_TEXT,d1
	movea.l	es_tptr(pc),a0
	swap	d1
	move.w	d1,2(a0)
	swap	d1
	move.w	d1,6(a0)
	move.w	G_NAMEEND(a6),d1		; the rows of the name's colour still in the window
	sub.w	d0,d1
	bpl.b	.p
	moveq	#0,d1
.p:	add.w	G_PICROWS(a6),d1
	add.w	#ES_LINE0-1,d1
	lsl.w	#8,d1
	or.w	#$e1,d1
	movea.l	es_w2(pc),a0
	move.w	d1,(a0)
	movem.l	(a7)+,d0-d1/a0/a6
	rts

	else
; ST: the window's place in the text's plane at es_scr rows, the list made anew (called at a frame's start).
es_setscroll:
	bsr.w	es_list
	bra.w	es_win

; ST: the raster list at ES_COP from the colours as shown (es_dims: the picture's 16, the name's, the text's) and
; the scroll: the picture's palette; at the window's top a palette of black and colour 1 (the name's while the
; name is in the window, else the text's); the name's end: colour 1 the text's (RL_C1: written at its row's end;
; not within a row of the window's top: the text's there); the lower border opened (at 199: the story's window
; begins after it).
es_list:
	movem.l	d0-d4/a0-a1/a6,-(a7)
	movea.l	es_geo(pc),a6
	lea	(ES_COP).l,a0
	move.l	#ST_TSCR,(a0)+
	lea	es_dims(pc),a1
	moveq	#16-1,d0
.p:	move.w	(a1)+,(a0)+
	dbf	d0,.p
	move.w	(a1)+,d2			; d2: colour 1 in the window's palette, d3: the text's
	move.w	(a1),d3
	move.w	G_PICROWS(a6),d0		; d0: the window's first row
	moveq	#-1,d1				; d1: the name's colour's end, -1 none
	move.w	G_NAMEEND(a6),d4
	beq.b	.nn
	sub.w	es_scr(pc),d4
	subq.w	#2,d4
	bmi.b	.nn				; (within a row of the window's top: none)
	move.w	d0,d1
	add.w	d4,d1
	addq.w	#1,d1				; (the row its entry is at: the name's last)
	bra.b	.e
.nn:	move.w	d3,d2
.e:	cmpi.w	#200,d0
	bcs.b	.top
	bsr.b	.open				; (the story's: the border first)
.top:	move.w	d0,d4
	subq.w	#1,d4
	move.w	d4,(a0)+
	move.w	#RL_PAL,(a0)+
	clr.w	(a0)+
	move.w	d2,(a0)+
	moveq	#14-1,d4
.z:	clr.w	(a0)+
	dbf	d4,.z
	tst.w	d1
	bmi.b	.nc
	move.w	d1,(a0)+
	move.w	#RL_C1,(a0)+
	move.w	d3,(a0)+
.nc:	cmpi.w	#200,d0
	bcc.b	.end
	bsr.b	.open
.end:	clr.l	(a0)+				; (RL_END)
	movem.l	(a7)+,d0-d4/a0-a1/a6
	rts
.open:	move.w	#199,(a0)+
	move.w	#RL_OPEN,(a0)+
	rts

; ST: the text's window: its G_WIN rows of the text's plane from es_scr on, into the screen's rows from the
; window's first, each 16 pixels' first plane (the others stay clear).
es_win:
	movem.l	d0-d1/a0-a1/a6,-(a7)
	movea.l	es_geo(pc),a6
	move.w	es_scr(pc),d0
	mulu.w	#40,d0
	lea	(ES_TEXT).l,a0
	adda.l	d0,a0
	move.w	G_PICROWS(a6),d0
	mulu.w	#ES_STROW,d0
	lea	(ST_TSCR).l,a1
	adda.l	d0,a1
	move.w	G_WIN(a6),d1
	subq.w	#1,d1
.r:
ES_WO	set	0
	rept	20
	move.w	(a0)+,ES_WO(a1)
ES_WO	set	ES_WO+8
	endr
	lea	ES_STROW(a1),a1
	dbf	d1,.r
	movem.l	(a7)+,d0-d1/a0-a1/a6
	rts

; ST: a0 = a row's G_RBYTES bytes (two pixels each, the left one the high half), a2 = its place in the screen:
; each 16 pixels' four planes' words.
es_rowst:
	move.w	G_RBYTES(a6),d7
	lsr.w	#3,d7
	subq.w	#1,d7
.g:	moveq	#8-1,d6
.s:	move.b	(a0)+,d0
	add.b	d0,d0
	addx.w	d4,d4
	add.b	d0,d0
	addx.w	d3,d3
	add.b	d0,d0
	addx.w	d2,d2
	add.b	d0,d0
	addx.w	d1,d1
	add.b	d0,d0
	addx.w	d4,d4
	add.b	d0,d0
	addx.w	d3,d3
	add.b	d0,d0
	addx.w	d2,d2
	add.b	d0,d0
	addx.w	d1,d1
	dbf	d6,.s
	move.w	d1,(a2)+
	move.w	d2,(a2)+
	move.w	d3,(a2)+
	move.w	d4,(a2)+
	dbf	d7,.g
	rts
	endc

; d5 = a brightness (0-BIO_FADE_STEPS): the colours at it worked out (es_dims); es_post: put in the list (at
; a frame's start: content.i bio_dim's divides take lines, title.i ti_level_v).
es_dim:
	movem.l	d0-d1/a0-a1/a6,-(a7)
	movea.l	es_geo(pc),a6
	lea	(ES_PACK).l,a0
	lea	es_dims(pc),a1
	move.w	G_COLS(a6),d1
	subq.w	#1,d1
.c:	move.w	(a0)+,d0
	ifnd	ST
	jsr	(bio_dim).l
	else					; (the ST: an STE's fourth bits in them: the kernel's)
	jsr	(ST_DIM1).l
	endc
	move.w	d0,(a1)+
	dbf	d1,.c
	move.w	es_cols(pc),d0
	jsr	(bio_dim).l
	move.w	d0,(a1)+
	move.w	es_cols+2(pc),d0
	jsr	(bio_dim).l
	move.w	d0,(a1)+
	movem.l	(a7)+,d0-d1/a0-a1/a6
	rts
es_post:
	ifd	ST				; (the ST: the list made anew with them)
	bra.w	es_list
	endc
	movem.l	d1/a0-a1/a6,-(a7)
	movea.l	es_geo(pc),a6
	movea.l	es_colat(pc),a0
	lea	es_dims(pc),a1
	move.w	G_COLS(a6),d1
	subq.w	#1,d1
.c:	move.w	(a1)+,2(a0)
	addq.l	#4,a0
	dbf	d1,.c
	movea.l	es_c1a(pc),a0
	move.w	(a1)+,(a0)
	movea.l	es_c1b(pc),a0
	move.w	(a1)+,(a0)
	movem.l	(a7)+,d1/a0-a1/a6
	rts

; ---- the rows -----------------------------------------------------------------------------------------
; a1 = the unpacked pixels' end so far: every row whole and not yet drawn turned into the planes; a5 = the
; next row's end (all drawn: none). Keeps all but a5.
es_rows:
	movem.l	d0-d7/a0/a2-a4/a6,-(a7)
	movea.l	es_geo(pc),a6
.r:	move.w	es_row(pc),d0
	cmp.w	G_ROWS(a6),d0
	bcc.b	.all
	movea.l	es_done(pc),a0
	moveq	#0,d1
	move.w	G_RBYTES(a6),d1
	lea	(a0,d1.l),a5
	cmpa.l	a1,a5
	bhi.b	.x				; (not whole yet: its end the next due)
	move.l	a5,es_done
	addq.w	#1,es_row
	ifnd	ST
	mulu.w	#40,d0
	add.w	G_FIRST(a6),d0
	lea	(ES_PLANES).l,a2
	adda.l	d0,a2
	tst.b	es_story
	bne.b	.s
	bsr.b	es_row16
	bra.b	.r
.s:	bsr.b	es_row32
	bra.b	.r
	else
	mulu.w	#ES_STROW,d0			; (the ST: into its screen, 16 pixels a turn)
	add.w	G_FIRST(a6),d0
	lea	(ST_TSCR).l,a2
	adda.l	d0,a2
	bsr.w	es_rowst
	bra.b	.r
	endc
.all:	suba.l	a5,a5
	subq.l	#1,a5
.x:	movem.l	(a7)+,d0-d7/a0/a2-a4/a6
	rts

	ifnd	ST
; a0 = a row's 96 bytes (two pixels each, the left one the high half), a2 = its place in plane 1: its 24
; bytes in each of the 4 planes.
es_row16:
	moveq	#24-1,d7
.b:	moveq	#4-1,d6
.s:	move.b	(a0)+,d0
	add.b	d0,d0
	addx.b	d4,d4
	add.b	d0,d0
	addx.b	d3,d3
	add.b	d0,d0
	addx.b	d2,d2
	add.b	d0,d0
	addx.b	d1,d1
	add.b	d0,d0
	addx.b	d4,d4
	add.b	d0,d0
	addx.b	d3,d3
	add.b	d0,d0
	addx.b	d2,d2
	add.b	d0,d0
	addx.b	d1,d1
	dbf	d6,.s
	move.b	d2,ES_PS16(a2)
	move.b	d3,2*ES_PS16(a2)
	move.b	d4,3*ES_PS16(a2)
	move.b	d1,(a2)+
	dbf	d7,.b
	rts

; a0 = a row's 320 bytes (a pixel each), a2 = its place in plane 1: its 40 bytes in each of the 5 planes.
es_row32:
	moveq	#40-1,d7
.b:	moveq	#8-1,d6
.s:	move.b	(a0)+,d0
	lsr.b	#1,d0
	addx.b	d1,d1
	lsr.b	#1,d0
	addx.b	d2,d2
	lsr.b	#1,d0
	addx.b	d3,d3
	lsr.b	#1,d0
	addx.b	d4,d4
	lsr.b	#1,d0
	addx.b	d5,d5
	dbf	d6,.s
	move.b	d2,ES_PS32(a2)
	move.b	d3,2*ES_PS32(a2)
	move.b	d4,3*ES_PS32(a2)
	move.b	d5,4*ES_PS32(a2)
	move.b	d1,(a2)+
	dbf	d7,.b
	rts

	endc

; ---- inflate (zlib's puff.c) ---------------------------------------------------------------------------
; Altered from puff.c (zlib's contrib/puff), whose notice follows; this is an altered version, a 68000 port that draws as it goes,
; not the original software. It stays under puff.c's licence (the zlib licence), not the project's MIT License.
;
;   Copyright (C) 2002-2013 Mark Adler, all rights reserved
;   version 2.3, 21 Jan 2013
;
;   This software is provided 'as-is', without any express or implied
;   warranty.  In no event will the author be held liable for any damages
;   arising from the use of this software.
;
;   Permission is granted to anyone to use this software for any purpose,
;   including commercial applications, and to alter it and redistribute it
;   freely, subject to the following restrictions:
;
;   1. The origin of this software must not be misrepresented; you must not
;      claim that you wrote the original software. If you use this software
;      in a product, an acknowledgment in the product documentation would be
;      appreciated but is not required.
;   2. Altered source versions must be plainly marked as such, and must not be
;      misrepresented as being the original software.
;   3. This notice may not be removed or altered from any source distribution.
;
;   Mark Adler    madler@alumni.caltech.edu
;
; a0 = a deflate stream, a1 = where its bytes go, a5 = the output due (es_rows called when a1 reaches it).
; Uses d0-d7/a2-a4/a6. The bits waiting: d7 (from bit 0), d6 of them (always under 8 between symbols).
es_inflate:
	moveq	#0,d7
	moveq	#0,d6
.block:	moveq	#1,d0
	bsr.w	es_bits
	move.w	d0,es_last
	moveq	#2,d0
	bsr.w	es_bits
	subq.w	#1,d0
	bmi.b	.stored
	beq.b	.fixed
	bsr.w	es_dynamic
	bra.b	.codes
.fixed:	bsr.w	es_fixed
.codes:	bsr.w	es_codes
	bra.b	.next
.stored:
	moveq	#0,d7				; (the byte's other bits dropped)
	moveq	#0,d6
	moveq	#0,d0
	move.b	1(a0),d0
	lsl.w	#8,d0
	move.b	(a0),d0
	addq.l	#4,a0
	bra.b	.sc
.sl:	move.b	(a0)+,(a1)+
.sc:	dbf	d0,.sl
	cmpa.l	a5,a1
	bcs.b	.next
	bsr.w	es_rows
.next:	tst.w	es_last
	beq.b	.block
	rts

; d0 = a number of bits (0-16): d0 = their value. Uses d1-d2.
es_bits:
	cmp.w	d0,d6
	bcc.b	.have
.fill:	moveq	#0,d1
	move.b	(a0)+,d1
	lsl.l	d6,d1
	or.l	d1,d7
	addq.w	#8,d6
	cmp.w	d0,d6
	bcs.b	.fill
.have:	move.l	d7,d1
	lsr.l	d0,d7
	sub.w	d0,d6
	moveq	#-1,d2
	lsl.l	d0,d2
	not.l	d2
	and.l	d2,d1
	move.l	d1,d0
	rts

; a2 = a code's table (16 counts by length, then its symbols in the codes' order): d0 = the next symbol.
; Uses d1-d5/a3.
es_decode:
	moveq	#0,d1				; the code so far
	moveq	#0,d2				; the first code of its length
	moveq	#0,d3				; that one's place among the symbols
	lea	2(a2),a3
	moveq	#15-1,d4
.l:	tst.w	d6
	bne.b	.b
	move.b	(a0)+,d7
	moveq	#8,d6
.b:	lsr.l	#1,d7
	addx.w	d1,d1
	subq.w	#1,d6
	move.w	(a3)+,d0			; the codes of this length
	move.w	d1,d5
	sub.w	d2,d5
	cmp.w	d0,d5
	bcs.b	.got
	add.w	d0,d3
	add.w	d0,d2
	add.w	d2,d2
	dbf	d4,.l
	moveq	#0,d0				; (no such code: not a stream of ours)
	rts
.got:	add.w	d5,d3
	add.w	d3,d3
	move.w	32(a2,d3.w),d0
	rts

; a2 = a table to make, a3 = its symbols' code lengths (bytes), d0 = how many. Keeps all.
es_construct:
	movem.l	d0-d3/a3-a4/a6,-(a7)
	movea.l	a2,a4
	moveq	#16-1,d1
.z:	clr.w	(a4)+
	dbf	d1,.z
	movea.l	a3,a4
	move.w	d0,d1
	subq.w	#1,d1
.cnt:	moveq	#0,d2
	move.b	(a4)+,d2
	add.w	d2,d2
	addq.w	#1,(a2,d2.w)
	dbf	d1,.cnt
	clr.w	(a2)				; (length 0: no code)
	lea	es_offs+2(pc),a4		; each length's first symbol's place
	lea	2(a2),a6
	moveq	#0,d2
	moveq	#15-1,d1
.off:	move.w	d2,(a4)+
	add.w	(a6)+,d2
	dbf	d1,.off
	lea	es_offs(pc),a4
	moveq	#0,d1
.sym:	moveq	#0,d2
	move.b	(a3)+,d2
	beq.b	.nx
	add.w	d2,d2
	move.w	(a4,d2.w),d3
	addq.w	#1,(a4,d2.w)
	add.w	d3,d3
	move.w	d1,32(a2,d3.w)
.nx:	addq.w	#1,d1
	cmp.w	d0,d1
	bcs.b	.sym
	movem.l	(a7)+,d0-d3/a3-a4/a6
	rts

; The fixed codes' tables.
es_fixed:
	lea	(ES_LENS).l,a3
	movea.l	a3,a4
	move.w	#144-1,d0
.a:	move.b	#8,(a4)+
	dbf	d0,.a
	moveq	#112-1,d0
.b:	move.b	#9,(a4)+
	dbf	d0,.b
	moveq	#24-1,d0
.c:	move.b	#7,(a4)+
	dbf	d0,.c
	moveq	#8-1,d0
.d:	move.b	#8,(a4)+
	dbf	d0,.d
	lea	(ES_HLEN).l,a2
	move.w	#288,d0
	bsr.w	es_construct
	movea.l	a3,a4
	moveq	#30-1,d0
.e:	move.b	#5,(a4)+
	dbf	d0,.e
	lea	(ES_HDIST).l,a2
	moveq	#30,d0
	bra.w	es_construct

; A dynamic block's tables, read from the stream.
es_dynamic:
	moveq	#5,d0
	bsr.w	es_bits
	add.w	#257,d0
	move.w	d0,es_nlen
	moveq	#5,d0
	bsr.w	es_bits
	addq.w	#1,d0
	move.w	d0,es_ndist
	moveq	#4,d0
	bsr.w	es_bits
	addq.w	#4-1,d0
	move.w	d0,d4				; (the code lengths' codes' lengths read: d4 + 1)
	lea	(ES_LENS).l,a3
	movea.l	a3,a4
	moveq	#19-1,d0
.z:	clr.b	(a4)+
	dbf	d0,.z
	lea	es_order(pc),a4
.cl:	moveq	#3,d0
	bsr.w	es_bits
	moveq	#0,d1
	move.b	(a4)+,d1
	move.b	d0,(a3,d1.w)
	dbf	d4,.cl
	lea	(ES_HCL).l,a2
	moveq	#19,d0
	bsr.w	es_construct
	lea	(ES_LENS).l,a4			; the two codes' lengths: a4 the next, a6 their end
	move.w	es_nlen(pc),d0
	add.w	es_ndist(pc),d0
	lea	(a4,d0.w),a6
.len:	cmpa.l	a6,a4
	bcc.b	.done
	lea	(ES_HCL).l,a2
	bsr.w	es_decode
	cmp.w	#16,d0
	bcc.b	.rep
	move.b	d0,(a4)+
	bra.b	.len
.rep:	bne.b	.r17
	moveq	#2,d0				; 16: the last length 3-6 times more
	bsr.w	es_bits
	addq.w	#3,d0
	move.b	-1(a4),d1
	bra.b	.fill
.r17:	cmp.w	#17,d0
	bne.b	.r18
	moveq	#3,d0				; 17: 3-10 zeros
	bsr.w	es_bits
	addq.w	#3,d0
	moveq	#0,d1
	bra.b	.fill
.r18:	moveq	#7,d0				; 18: 11-138 zeros
	bsr.w	es_bits
	add.w	#11,d0
	moveq	#0,d1
.fill:	subq.w	#1,d0
.f:	move.b	d1,(a4)+
	dbf	d0,.f
	bra.b	.len
.done:	lea	(ES_LENS).l,a3
	lea	(ES_HLEN).l,a2
	move.w	es_nlen(pc),d0
	bsr.w	es_construct
	adda.w	es_nlen(pc),a3
	lea	(ES_HDIST).l,a2
	move.w	es_ndist(pc),d0
	bra.w	es_construct

; A block's symbols: literals, lengths with their distances, to its end.
es_codes:
.sym:	lea	(ES_HLEN).l,a2
	bsr.w	es_decode
	cmp.w	#256,d0
	bcc.b	.len
	move.b	d0,(a1)+
	cmpa.l	a5,a1
	bcs.b	.sym
	bsr.w	es_rows
	bra.b	.sym
.len:	beq.b	.end
	sub.w	#257,d0				; a length: its base, its extra bits
	lea	es_lext(pc),a3
	moveq	#0,d3
	move.b	(a3,d0.w),d3
	add.w	d0,d0
	lea	es_lbase(pc),a3
	move.w	(a3,d0.w),d4
	move.w	d3,d0
	bsr.w	es_bits
	add.w	d0,d4
	movea.w	d4,a6				; (a6: the length)
	lea	(ES_HDIST).l,a2			; its distance
	bsr.w	es_decode
	lea	es_dext(pc),a3
	moveq	#0,d3
	move.b	(a3,d0.w),d3
	add.w	d0,d0
	lea	es_dbase(pc),a3
	move.w	(a3,d0.w),d4
	move.w	d3,d0
	bsr.w	es_bits
	add.w	d0,d4
	moveq	#0,d0
	move.w	d4,d0
	movea.l	a1,a4
	suba.l	d0,a4
	move.w	a6,d0
	subq.w	#1,d0
.cp:	move.b	(a4)+,(a1)+
	dbf	d0,.cp
	cmpa.l	a5,a1
	bcs.w	.sym
	bsr.w	es_rows
	bra.w	.sym
.end:	rts

es_lbase:	dc.w	3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258
es_dbase:	dc.w	1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097
		dc.w	6145,8193,12289,16385,24577
es_lext:	dc.b	0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0
es_dext:	dc.b	0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13
es_order:	dc.b	16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15
	even

es_geo:		dc.l	0			; the screen's geometry
es_ld:		dc.l	ES_PACK,0,0		; the picture's file: to, its length, its place on the disk
es_stream:	dc.l	0			; its deflate stream (past its colours)
es_done:	dc.l	0			; its pixels drawn so far end here
es_colat:	dc.l	0			; the list: its colours' moves
es_tptr:	dc.l	0			; the text's window's pointer's moves
es_c1a:		dc.l	0			; the name's colour's word, the text's
es_c1b:		dc.l	0
es_w2:		dc.l	0			; the wait between them
es_cols:	dc.w	0,0			; the two at full brightness
es_which:	dc.w	0			; the ending
es_row:		dc.w	0			; the rows drawn
es_scr:		dc.w	0			; the window's scroll (rows)
es_last:	dc.w	0			; inflate: the last block
es_nlen:	dc.w	0			; a dynamic block's literal and length codes, its distance codes
es_ndist:	dc.w	0
es_offs:	dcb.w	16,0
es_dims:	dcb.w	32+2,0
es_story:	dc.b	0
es_fast:	dc.b	0
	even
