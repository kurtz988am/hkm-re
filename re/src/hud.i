; hud.i - the fights' HUD packed (the remaster; docs/wide_stage.md, docs/memory_plan.md M4). A fight draws
; from the HUD sheet ($60000, 32 KB) only the scores' letters (the font's two lines and its shifted copy:
; L_001696), the two fighters' boxes, the energy bar's source and the knockdown digits (L_001a12). Before
; the fight's code comes in (ovl.i ovl_pre: the pre-fight screen, which uses the big font, drawn) those are
; packed at the sheet's start, HUD_HW bytes a row, its planes HUD_PS apart; the rest ($62310-$68000) is
; free in the fight. The sheet comes back with the menus' half (ovl_text: hud_full), from the disk or the
; extra RAM's cache. In the fight the HUD is drawn from the packed copy (hud_fight, hud_score), as the
; original drew it from the sheet. Out of the samples' block (reached by absolute addresses), as dz.i.

HUD_SHEET	equ	$60022			; the sheet's pixels: 40 bytes a row, planes $1F40 apart
HUD_HW		equ	34			; the packed copy: its row (the shifted font's 34 bytes)
HUD_ROWS	equ	66
HUD_PS		equ	HUD_HW*HUD_ROWS		; a plane
HUD_C		equ	$60000
HUD_END		equ	HUD_C+4*HUD_PS		; ($62310: the fight's free memory from here to the stage)
HUD_FA		equ	HUD_C			; the font: rows 0-6 the sheet's 0-6 (characters 32-63),
HUD_FB		equ	HUD_C+14*HUD_HW		; 7-13 its 8-14 (64-95); its shifted copy (rows 150-164)
HUD_BOX		equ	HUD_C+28*HUD_HW		; side 0's box (32 rows), side 1's 12 bytes on
HUD_BAR		equ	HUD_BOX+24		; the energy bar's source (10 rows: the sheet's 112-121)
HUD_DIG		equ	HUD_BOX+10*HUD_HW+24	; the digits 0-4, 5-9 below (14 rows each: 122-149)

; ovl.i ovl_pre, the pre-fight screen shown: the packed copy built on the back screen (the parts
; overlap the sheet), then copied to its place.
hud_pack:
	tst.b	hud_packed
	bne.w	.r
	movem.l	d0-d7/a0-a5,-(a7)
	movea.l	($404).l,a3
	lea	hud_parts(pc),a2
.part:	move.l	(a2)+,d0			; the source (1, 2: a side's box)
	beq.b	.copy
	cmp.l	#3,d0
	bcc.b	.src
	subq.w	#1,d0				; the side's box in its side's layout (the same
	lea	(slot_char).l,a0		; character both sides: each its own)
	move.w	d0,d1
	add.w	d1,d1
	move.w	(a0,d1.w),d7
	eori.w	#1,d0
	jsr	(box_layout_set).l
	move.w	d7,d1
	jsr	(box_side).l			; (box_addr; the right side's portrait mirrored: boxflip.i)
	move.l	a0,d0
.src:	movea.l	d0,a0
	movea.l	a3,a1
	adda.w	(a2)+,a1			; the place in the copy
	move.w	(a2)+,d2			; words - 1
	move.w	(a2)+,d3			; rows - 1
	moveq	#4-1,d4
.pl:	movem.l	a0-a1,-(a7)
	move.w	d3,d6
.row:	movea.l	a0,a4
	movea.l	a1,a5
	move.w	d2,d5
.w:	move.w	(a4)+,(a5)+
	dbf	d5,.w
	lea	40(a0),a0
	lea	HUD_HW(a1),a1
	dbf	d6,.row
	movem.l	(a7)+,a0-a1
	lea	$1f40(a0),a0
	lea	HUD_PS(a1),a1
	dbf	d4,.pl
	bra.b	.part
.copy:	lea	(HUD_C).l,a1
	move.w	#4*HUD_PS/4-1,d0
.c:	move.l	(a3)+,(a1)+
	dbf	d0,.c
	lea	(HUD_BOX).l,a1			; the boxes, the bar, the digits: colour 0 made 1 (both
	move.w	#(HUD_ROWS-28)*HUD_HW/2-1,d0	; black; on a sky stage the copper paints colour 0,
.z:	move.w	(a1),d1				; sky.i: the boxes' outline was sky blue, user
	or.w	HUD_PS(a1),d1			; 2026-11-04)
	or.w	2*HUD_PS(a1),d1
	or.w	3*HUD_PS(a1),d1
	not.w	d1
	or.w	d1,(a1)+
	dbf	d0,.z
	st	hud_packed
	moveq	#-1,d0				; (the bars and knockdowns drawn afresh: hud_fight)
	move.l	d0,hud_last
	move.l	d0,hud_last+4
	movem.l	(a7)+,d0-d7/a0-a5
.r:	rts

hud_parts:					; source, place, words - 1, rows - 1
	dc.l	HUD_SHEET
	dc.w	0,HUD_HW/2-1,7-1
	dc.l	HUD_SHEET+8*40
	dc.w	7*HUD_HW,HUD_HW/2-1,7-1
	dc.l	HUD_SHEET+150*40
	dc.w	14*HUD_HW,HUD_HW/2-1,7-1
	dc.l	HUD_SHEET+158*40
	dc.w	21*HUD_HW,HUD_HW/2-1,7-1
	dc.l	1				; the boxes (side 1's, side 2's)
	dc.w	28*HUD_HW,6-1,32-1
	dc.l	2
	dc.w	28*HUD_HW+12,6-1,32-1
	dc.l	HUD_SHEET+112*40+24
	dc.w	28*HUD_HW+24,3-1,10-1
	dc.l	HUD_SHEET+122*40+24
	dc.w	38*HUD_HW+24,5-1,28-1
	dc.l	0

; ovl.i ovl_text (the fight over, or left): the whole sheet back, its boxes as the disk has them.
hud_full:
	jsr	(wide_off).l			; (the arena the screen again: wide.i)
	tst.b	hud_packed
	beq.b	.r
	movem.l	d0-d7/a0-a6,-(a7)
	lea	(D_001d7a).l,a0
	jsr	(load_pi1).l
	lea	(box_layout).l,a0		; (the sheet: Kwon's portrait left, the others' right)
	move.b	#1,(a0)+
	moveq	#11-2,d0
.b:	clr.b	(a0)+
	dbf	d0,.b
	sf	hud_packed
	movem.l	(a7)+,d0-d7/a0-a6
.r:	rts

; L_001a12 (as slots.i hud_slots, from the packed copy): each side's box, its energy bar and
; knockdowns left, copied to the screen.
hud_fight:
	movea.l	($404).l,a1
	adda.l	#$142,a1
	moveq	#0,d2
	bsr.b	.side
	movea.l	($404).l,a1
	adda.l	#$15a,a1
	moveq	#1,d2
.side:	movem.l	d2/a1,-(a7)
	lea	(HUD_BOX).l,a0			; the left box: portrait left, the bar and knockdowns
	move.w	#20*HUD_HW+4,d3			; there; the right one the other way
	move.w	#10*HUD_HW+10,d4
	move.w	(D_00226c).l,d0
	tst.w	d2
	beq.b	.box
	lea	12(a0),a0
	move.w	#20*HUD_HW+2,d3
	move.w	#10*HUD_HW,d4
	move.w	(D_0022bc).l,d0
.box:	lea	hud_last(pc),a5			; (into the packed copy, which keeps them: only
	add.w	d2,d2				; when they change; the profile, user 2026-11-03:
	adda.w	d2,a5				; the HUD a fifth of a fight's time)
	lsr.w	#1,d2
	cmp.w	(a5),d0
	beq.b	.nb
	move.w	d0,(a5)
	ifd	ST				; (the ST: the box as the screens hold it is stale, st_abi.i)
	bsr.w	hud_stale
	endc
	lea	(a0,d3.w),a6
	movem.l	d2/d4/a0/a5,-(a7)
	bsr.b	hud_bar
	movem.l	(a7)+,d2/d4/a0/a5
.nb:	lea	(a0,d4.w),a6
	move.w	($434).l,d0
	tst.w	d2
	beq.b	.k
	move.w	($436).l,d0
.k:	cmp.w	4(a5),d0
	beq.b	.nk
	move.w	d0,4(a5)
	ifd	ST
	bsr.w	hud_stale
	endc
	bsr.w	hud_kd
.nk:	movem.l	(a7)+,d2/a1
	ifnd	ST
	bra.w	hud_blit
	else					; (the ST: drawn only when the back screen no longer holds it whole:
	movem.l	d0-d4,-(a7)			; its slot the side (bit 7: it covers its rectangle); columns 1-6 or
	move.w	d2,d0				; 13-18, rows 12-39)
	or.w	#$80,d0
	moveq	#1,d1
	tst.w	d2
	beq.b	.sl
	moveq	#13,d1
.sl:	moveq	#6,d2
	moveq	#12,d3
	moveq	#28,d4
	jsr	(ST_KEEP).l
	movem.l	(a7)+,d0-d4
	beq.b	.kept
	bsr.w	hud_blit
	sf	(ST_STATIC).l
.kept:	rts
; d2 = a side (or 2, 3: a score's line): what the screens hold of it is stale
hud_stale:
	move.l	d0,-(a7)
	move.w	d2,d0
	jsr	(ST_STALE).l
	move.l	(a7)+,d0
	rts
	endc

; a6 = the bar's place, d0 = energy (L_001abe): three words of the source, masked by L_001a86.
hud_bar:
	jsr	(L_001a86).l
	move.w	d1,d7
	jsr	(L_001a86).l
	move.w	d1,d6
	jsr	(L_001a86).l
	move.w	d1,d5
	lea	(HUD_BAR).l,a5
	moveq	#4-1,d3
.pl:	movea.l	a5,a2
	movea.l	a6,a3
	moveq	#10-1,d1
.row:	move.w	(a2),d0
	and.w	d7,d0
	move.w	d0,(a3)
	move.w	2(a2),d0
	and.w	d6,d0
	move.w	d0,2(a3)
	move.w	4(a2),d0
	and.w	d5,d0
	move.w	d0,4(a3)
	lea	HUD_HW(a2),a2
	lea	HUD_HW(a3),a3
	dbf	d1,.row
	lea	HUD_PS(a5),a5
	lea	HUD_PS(a6),a6
	dbf	d3,.pl
	lea	-4*HUD_PS(a6),a6		; its empty part colour 1, not 0 (black: hud_pack)
	not.w	d7
	not.w	d6
	not.w	d5
	moveq	#10-1,d1
.z:	or.w	d7,(a6)
	or.w	d6,2(a6)
	or.w	d5,4(a6)
	lea	HUD_HW(a6),a6
	dbf	d1,.z
	rts

; a6 = the knockdowns' place, d0 = how many (0-9; L_001b9e): the digit's 7 columns.
hud_kd:
	lea	(HUD_DIG).l,a5
	cmp.w	#5,d0
	bcs.b	.lo
	subq.w	#5,d0
	lea	14*HUD_HW(a5),a5
.lo:	add.w	d0,d0
	adda.w	d0,a5
	moveq	#4-1,d3
.pl:	movea.l	a5,a2
	movea.l	a6,a3
	moveq	#14-1,d1
.row:	move.w	(a2),d0
	and.w	#$07f0,d0
	and.w	#$f80f,(a3)
	or.w	d0,(a3)
	lea	HUD_HW(a2),a2
	lea	HUD_HW(a3),a3
	dbf	d1,.row
	lea	HUD_PS(a5),a5
	lea	HUD_PS(a6),a6
	dbf	d3,.pl
	rts

; a0 = the box, a1 = its place on the screen (L_001b5a): rows 4-31, 6 words, by the blitter.
hud_blit:
	lea	4*HUD_HW(a0),a5
	lea	$a0(a1),a4
	lea	(CHIPS).l,a0
	move.w	#$8440,$96(a0)
.w0:	move.w	2(a0),d6
	btst	#14,d6
	bne.b	.w0
	move.w	#HUD_HW-12,$64(a0)
	move.w	#40-12,$66(a0)
	move.w	#0,$42(a0)
	move.w	#$9f0,$40(a0)
	move.l	#-1,$44(a0)
	moveq	#4-1,d7
.pl:	move.l	a5,$50(a0)
	move.l	a4,$54(a0)
	move.w	#28<<6|6,$58(a0)
	BLIT
.w:	move.w	2(a0),d6
	btst	#14,d6
	bne.b	.w
	lea	HUD_PS(a5),a5
	lea	$1f40(a4),a4
	dbf	d7,.pl
	move.w	#$440,$96(a0)
	rts

; L_000cde, L_000cf4: the scores' lines (row 192), as L_001696 draws them, from the packed font; none in
; versus (user 2026-11-03: no scoring there).
hud_score1:
	cmpi.w	#GM_VERSUS,(game_mode).l	; (and the attract's demo: demo.i)
	bcc.w	hud_none
	move.l	d2,-(a7)			; (d2 as L_001696 left it)
	movea.l	($404).l,a0
	lea	$1e04(a0),a0
	lea	(D_00083f).l,a1
	move.w	#$ff,d7
	lea	sc_text(pc),a2
	moveq	#4,d2
	bra.b	hud_line
hud_score2:
	cmpi.w	#GM_VERSUS,(game_mode).l	; (and the attract's demo: demo.i)
	bcc.w	hud_none
	move.l	d2,-(a7)
	movea.l	($404).l,a0
	lea	$1e18(a0),a0
	lea	(D_00084b).l,a1
	move.w	#$ff00,d7
	lea	sc_text+SC_TXT(pc),a2
	moveq	#$18,d2

; a0 = the screen (row 192, its column), a1 = the text, d7 as hud_text, a2 = the text drawn last, d2 = the
; column: the line drawn into sc_cells (the screen's rows 193-199) only when its text changes, its cells then
; copied (each character's byte all its own: hud_text replaces it). (The profile, user 2026-11-03: the scores
; were an eighth of a fight's time.)
SC_TXT		equ	16			; (a text's room)
SC_PS		equ	7*40			; (a plane of the cells)
hud_line:
	movem.l	d7/a0-a1,-(a7)
	movea.l	a1,a3
	moveq	#-1,d4				; (the same)
	moveq	#0,d5				; its length
.c:	move.b	(a3)+,d0
	cmp.b	(a2),d0
	beq.b	.s
	moveq	#0,d4
	move.b	d0,(a2)				; (kept)
.s:	addq.l	#1,a2
	tst.b	d0
	beq.b	.e
	addq.w	#1,d5
	bra.b	.c
.e:	tst.w	d4
	bne.b	.cp
	ifd	ST				; (the ST: the line as the screens hold it is stale: slot 2 the left
	move.l	d2,-(a7)			; one, 3 the right)
	cmp.w	#4,d2
	sne	d2
	and.w	#1,d2
	addq.w	#2,d2
	bsr.w	hud_stale
	move.l	(a7)+,d2
	endc
	lea	(sc_cells-40).l,a0		; (hud_text draws from the row below a0)
	adda.w	d2,a0
	move.w	#SC_PS,d1
	move.w	d5,-(a7)			; (its length: hud_text counts rows in d5)
	bsr.b	hud_text
	move.w	(a7)+,d5
.cp:	movem.l	(a7)+,d7/a0-a1
	ifd	ST				; (the ST: copied only when the back screen no longer holds it whole:
	movem.l	d0-d4,-(a7)			; columns 2-8 or 12-18, rows 193-199)
	moveq	#2,d0
	moveq	#2,d1
	cmp.w	#4,d2
	beq.b	.sk
	moveq	#3,d0
	moveq	#12,d1
.sk:	moveq	#7,d2
	move.w	#193,d3
	moveq	#7,d4
	jsr	(ST_KEEP).l
	movem.l	(a7)+,d0-d4
	beq.b	.r
	endc
	lea	(sc_cells).l,a3
	adda.w	d2,a3
	lea	40(a0),a5
	cmp.w	#$ff,d7				; (the first in a word's right byte)
	beq.b	.lb
	addq.l	#1,a3
	addq.l	#1,a5
.lb:	subq.w	#1,d5
	bmi.b	.r
	moveq	#4-1,d3
.pl:	movea.l	a3,a2
	movea.l	a5,a4
	moveq	#7-1,d6
.row:	movea.l	a2,a0
	movea.l	a4,a1
	move.w	d5,d0
.b:	move.b	(a0)+,(a1)+
	dbf	d0,.b
	lea	40(a2),a2
	lea	40(a4),a4
	dbf	d6,.row
	lea	SC_PS(a3),a3
	lea	$1f40(a5),a5
	dbf	d3,.pl
.r:
	ifd	ST
	sf	(ST_STATIC).l
	endc
	move.l	(a7)+,d2
hud_none:
	rts

; a0 = the screen, a1 = the text (0 ends), d7 = $ff: its first character in a word's left byte
; ($ff00: the right one), d1 = a plane's bytes. The glyph from the font (its byte in the word's other half:
; the shifted copy).
hud_text:
.ch:	moveq	#0,d4
	move.b	(a1)+,d4
	beq.b	.r
	move.w	d7,d6
	not.w	d6
	lea	(HUD_FA).l,a2
	btst	#0,d4
	bne.b	.odd
	cmp.w	#$ff,d7
	beq.b	.got
	lea	(HUD_FB).l,a2
	bra.b	.got
.odd:	cmp.w	#$ff00,d7
	beq.b	.got
	lea	(HUD_FB+2).l,a2
.got:	sub.w	#$20,d4
	cmp.w	#$20,d4
	bcs.b	.l0
	sub.w	#$20,d4
	lea	7*HUD_HW(a2),a2
.l0:	and.w	#$3e,d4
	adda.w	d4,a2
	lea	40(a0),a3
	moveq	#4-1,d3
.pl:	movea.l	a2,a4
	movea.l	a3,a5
	moveq	#7-1,d5
.row:	and.w	d7,(a5)
	move.w	(a4),d0
	and.w	d6,d0
	or.w	d0,(a5)
	lea	HUD_HW(a4),a4
	lea	40(a5),a5
	dbf	d5,.row
	lea	HUD_PS(a2),a2
	adda.w	d1,a3
	dbf	d3,.pl
	not.w	d7
	cmp.w	#$ff,d7
	bne.b	.ch
	addq.l	#2,a0
	bra.b	.ch
.r:	rts

hud_packed:	dc.b	0			; ne: the sheet's start holds the packed copy
	even
hud_last:	dc.w	-1,-1,-1,-1		; the energies, the knockdowns left drawn (hud_fight)
sc_text:	dcb.b	2*SC_TXT,0		; the scores' texts drawn (hud_line)
sc_cells:	dcb.b	4*SC_PS,0		; their cells (the screen's rows 193-199, 40 bytes a row)
