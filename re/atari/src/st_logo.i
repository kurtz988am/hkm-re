; st_logo.i - Tiertex's loading logo on the ST's boot (user 2026-11-19: "if you could fit the old Tiertex boot
; logo into the ST boot, that would be awesome"). boot/logo.bin (128 x 12, one bitplane, from the original Amiga
; bootblock), where his bootblock showed it (screen row 32, 96 pixels in: boot/logo.py --tiertex), its colour
; graded line by line as his copper list did (logo.py TIERTEX_ROWS): here each row its own colour (row r: colour
; r + 1), his values in the STE's 4 bits a gun (an STF takes the top 3). The loader (loader.s) puts it up as it
; starts; the kernel (boot2.s) again on its own screen, cleared at its start: it stays till the game's first
; picture (the title). No raster interrupt needed.

LOGO_Y		equ	32
LOGO_X		equ	96			; (a multiple of 16)

; logo_pal: the palette set: colour 0 black, the logo's rows' colours
logo_pal:
	lea	logo_cols(pc),a0
	lea	($ffff8240).w,a1
	moveq	#16/2-1,d0
.c:	move.l	(a0)+,(a1)+
	dbf	d0,.c
	rts

; logo_draw: a1 = a cleared low-resolution screen: the logo drawn into it
logo_draw:
	movem.l	d0-d4/a0-a2,-(sp)
	lea	logo_bits(pc),a0
	lea	LOGO_Y*160+LOGO_X/2(a1),a1
	moveq	#1,d3				; the row's colour
	moveq	#12-1,d4
.row:	movea.l	a1,a2
	moveq	#128/16-1,d2
.grp:	move.w	(a0)+,d0			; 16 pixels: into the planes of the row's colour
	btst	#0,d3
	beq.s	.p1
	move.w	d0,(a2)
.p1:	btst	#1,d3
	beq.s	.p2
	move.w	d0,2(a2)
.p2:	btst	#2,d3
	beq.s	.p3
	move.w	d0,4(a2)
.p3:	btst	#3,d3
	beq.s	.p4
	move.w	d0,6(a2)
.p4:	addq.l	#8,a2
	dbf	d2,.grp
	lea	160(a1),a1
	addq.w	#1,d3
	dbf	d4,.row
	movem.l	(sp)+,d0-d4/a0-a2
	rts

logo_cols:					; his copper's values: $0AF, $0EF, $0FF, $2FF, $4FF .. $CFF, $CFF, $EFF, $EFF
	dc.w	$000,$05f,$07f,$0ff,$1ff,$2ff,$3ff,$4ff,$5ff,$6ff,$6ff,$7ff,$7ff,$000,$000,$000
logo_bits:
	incbin	"../../boot/logo.bin"
	ifne	*-logo_bits-192
	fail	"boot/logo.bin: not 128 x 12, one bitplane"
	endc
