; sky.i - a wide stage's sky (the remaster; Moscow, user 2026-11-04: 16 colours, and in return clouds): colour 0,
; the sky's only, graded row by row by the copper, and clouds, hardware sprites behind the picture (BPLCON2
; 0: they show where it has colour 0). From the sky block in front of the stage's wide picture (build.py
; sky_block: SKY_AT, between side 1's props, props.i, and WIDE_HDR): a header (the colours' table's and the
; sprites' table's offsets, colour 0's loops' offset and length), the copper's tail (BPLCON2, the eight sprites' pointers, their colours,
; colour 0's steps: a loop over each step's lines, the sky's colour inside the play area only, black in the
; borders, user 2026-11-04), the tables, the sprites' lists.
; - The game's two copper lists (copper_a, copper_b: the bitplanes, swapped with the screens through
;   cop_a / cop_b, hkm.s swap_screens_wait_vbl) become sky_cop_a / _b while a sky stage is shown: the same,
;   then a jump to the tail (COP2LC, COPJMP2). From the fight's palette (wide.i stage_show) to wide_off.
; - The sprites' DMA on in the VBL after (the tail has set their pointers at that frame's top), off with
;   the stage (each sprite disarmed: no stripes left).
; - The fade (user 2026-11-04: the sky must not go black at once): wide_off comes before the fight's screen
;   fades out (talk.i, content.i story_page: L_001ca8), and the HUD's sheet then loads over the block. So
;   sky_off moves colour 0's loops and their colours to sky_fade (resident: past the second screen, the
;   loads into the back screen unpack over it, user's Guru #3), the lists' jumps there, and waits for a new
;   frame (the copper out of the block); the sky follows the fade there until it is black, or the palette
;   is neither the fight's nor the fade's (sky_end).
; - Each VBL: the colours (the tail's: colour 0's steps, the clouds') scaled to the palette's brightness
;   when it changes (the fades: ($440)'s colour 15, the shared white; the pause's half, sky_dim), the clouds
;   placed: x in a sky of 512 px, drifting (1/16 px a frame, still in the pause), less the shown screen's
;   camera at its speed
;   (eighths); the screen's x = that - 96 (a cloud past the right, x > 383, wraps into the left border, where
;   no sprite shows).

SKY_MAX		equ	$700			; the block at most (build.py SKY_MAX)
SKY_AT		equ	WIDE_HDR-SKY_MAX
SKY_TAIL	equ	SKY_AT+14		; (the header: 7 words, build.py sky_block)
SKY_X		equ	$80-96			; a sprite's HSTART: the screen's x + $80
SKY_FADE_MAX	equ	704			; the fade's sky (sky_fade; build.py checks the loops fit)

sky_cop_a:	dc.w	$e0,$0007,$e2,$8000,$e4,$0007,$e6,$9f40	; (copper_a: the screen at $78000)
		dc.w	$e8,$0007,$ea,$be80,$ec,$0007,$ee,$ddc0
		dc.w	$84,sky_nil>>16,$86,sky_nil&$ffff,$8a,0
sky_cop_b:	dc.w	$e0,$0007,$e2,$0000,$e4,$0007,$e6,$1f40	; (copper_b: $70000)
		dc.w	$e8,$0007,$ea,$3e80,$ec,$0007,$ee,$5dc0
		dc.w	$84,sky_nil>>16,$86,sky_nil&$ffff,$8a,0

	ifd	ST
; The ST (st_abi.i): no copper, no sprites: the sky by the row from a raster list, no clouds or fliers. The
; borders. The user, 2026-11-18, of the first version (colour 0 graded, as the Amiga's: the ST's borders show
; colour 0, so they were the sky's too): "if the borders extend the graded sky's colours, it's not okay. Besides,
; there's an annoying flicker on the left side. Then I'd rather have them blackened"; then, of the ways out: the
; graded sky with black borders first, a black sky second. So the sky is colour 1's register here (the fight's
; palette has black twice, 0 and 1; colour 0 stays black: the borders), and the platform exchanges colours 0 and
; 1 in whatever it copies to the screen on the sky's rows (atari/src/boot2.s st_sky): the picture is the
; Amiga's, pixel for pixel. Each step is written at a row's end exactly (RL_C1: no row shows it part of the
; way). build.py --define SKY_OFF: no sky (colour 0 black as the palette has it).
; A sky stage's block is the ST's table (build.py sky_block: the steps' count, each one's first row and colour,
; the ST's 9 bits; then the row the sky ends at, black from there). sky_on makes the list in the fade's place
; (resident: it stays through the fade when the block is loaded over) and shows it (ST_SKY: its first long 2: the
; game's screen, and only colour 1 the list's); sky_vbl follows the palette's brightness (the fades, the pause);
; sky_off leaves it to the fade; sky_end takes it off. wide.i wide_load: sky_rows, the stage's plane 0 exchanged
; (ST_SKYPLANE); stage_restore gives each band its part of it.
SKL_FULL	equ	160			; in sky_fade: the colours at full brightness (16 words at most),
SKL_N		equ	SKL_FULL+32		; their count
sky_on:
	ifd	SKY_OFF
	rts
	endc
	cmp.b	#3,sky_state			; (a fade's sky still on: ended)
	bne.b	.o
	bsr.w	sky_end
.o:	tst.b	sky_have
	beq.w	.r
	tst.b	sky_state
	bne.w	.r
	movem.l	d0-d1/a0-a2,-(a7)
	lea	(SKY_AT).l,a0
	tst.b	(ST_STE).l			; (an STE: the table after, every step of the Amiga's, its colours'
	beq.b	.t				; fourth bits: build.py sky_block)
	move.w	(a0),d0
	lsl.w	#2,d0
	lea	4(a0,d0.w),a0
.t:	lea	(sky_fade).l,a1
	lea	SKL_FULL(a1),a2
	move.l	#2,(a1)+
	move.w	(a0)+,d0			; the steps
	move.w	d0,(sky_fade+SKL_N).l
	addq.l	#2,a0				; the first: colour 1 at the frame's start
	move.w	(a0)+,d1
	move.w	d1,(a2)+
	move.w	d1,(a1)
	lea	32(a1),a1
	subq.w	#1,d0
	bra.b	.sn
.sl:	move.w	(a0)+,d1			; the others: an entry each, written at the end of the row before
	subq.w	#1,d1
	move.w	d1,(a1)+
	move.w	#RL_C1,(a1)+
	move.w	(a0)+,d1
	move.w	d1,(a2)+
	move.w	d1,(a1)+
.sn:	dbf	d0,.sl
	move.w	(a0)+,d1			; the sky's end: colour 1 its own again (black) from there
	subq.w	#1,d1
	move.w	d1,(a1)+
	move.w	#RL_C1,(a1)+
	clr.w	(a1)+
	clr.l	(a1)
	lea	(sky_fade).l,a0
	move.w	sky_rows(pc),d0
	jsr	(ST_SKY).l
	st	sky_k				; (the colours: at the next VBL)
	move.b	#2,sky_state
	movem.l	(a7)+,d0-d1/a0-a2
.r:	rts
sky_rows:	dc.w	0			; the rows the stage's sky has (wide.i wide_load: the table's end)

; wide.i wide_off: the sky left to the fight's fade (sky_vbl: until black, or another palette)
sky_off:
	sf	sky_have
	sf	sky_dim
	tst.b	sky_state
	beq.b	.r
	move.b	#3,sky_state
	st	sky_k
.r:	rts

sky_end:
	move.l	a0,-(a7)
	sf	sky_state
	suba.l	a0,a0
	jsr	(ST_SKY).l
	movea.l	(a7)+,a0
	rts
	else
; wide.i stage_show, the fight's palette set: a sky stage's copper lists, from the next VBL on.
sky_on:
	cmp.b	#3,sky_state			; (a fade's sky still on: ended)
	bne.b	.o
	bsr.w	sky_end
.o:	tst.b	sky_have
	beq.b	.r
	tst.b	sky_state
	bne.b	.r
	move.w	#SKY_TAIL>>16,sky_cop_a+34	; the lists' jump: the block's tail (loaded now)
	move.w	#SKY_TAIL&$ffff,sky_cop_a+38
	move.w	#SKY_TAIL>>16,sky_cop_b+34
	move.w	#SKY_TAIL&$ffff,sky_cop_b+38
	move.l	#sky_cop_a,cop_a
	move.l	#sky_cop_b,cop_b
	move.l	d0,-(a7)
	move.l	#sky_cop_a,d0			; the shown screen's
	cmpi.l	#$78000,($408).l
	beq.b	.a
	move.l	#sky_cop_b,d0
.a:	move.l	d0,($dff080).l
	move.l	(a7)+,d0
	st	sky_k				; (the colours: at that VBL)
	move.b	#1,sky_state
.r:	rts

; wide.i wide_off (hud.i hud_full: the fight over, or left): the sprites off; a shown sky into the fade's
; place (sky_fade: its COP2LC values moved, the colours' places from there), else the game's copper lists
; again; then a new frame waited (the copper out of the block, which the HUD's sheet loads over next).
sky_off:
	sf	sky_have
	sf	sky_dim
	tst.b	sky_state
	beq.w	.r
	movem.l	d0-d3/a0-a3,-(a7)
	move.w	#$0020,($dff096).l		; the sprites' DMA off,
	lea	($dff140).l,a0			; each disarmed (POS, CTL)
	moveq	#8-1,d0
.d:	clr.l	(a0)
	addq.l	#8,a0
	dbf	d0,.d
	cmp.b	#2,sky_state
	beq.b	.f
	bsr.w	sky_end				; (never shown)
	bra.w	.w
.f:	lea	(SKY_AT).l,a2			; the loops: from the block's 4(a2), 6(a2) bytes
	movea.l	a2,a0
	adda.w	4(a2),a0
	lea	(sky_fade+8).l,a1
	move.l	a1,d2				; (COP2LC's move)
	sub.l	a0,d2
	move.w	6(a2),d1
	lsr.w	#2,d1				; instructions
	bra.b	.cn
.c:	move.w	(a0)+,d0
	move.w	d0,(a1)+
	cmp.w	#$84,d0
	beq.b	.lc
	move.w	(a0)+,(a1)+
	bra.b	.cn
.lc:	move.w	(a0)+,d0			; COP2LCH's value, then COP2LCL's: moved
	swap	d0
	move.w	2(a0),d0
	add.l	d2,d0
	swap	d0
	move.w	d0,(a1)+
	move.w	(a0)+,(a1)+
	swap	d0
	move.w	d0,(a1)+
	addq.l	#2,a0
	subq.w	#1,d1
.cn:	dbf	d1,.c
	move.l	a1,d0				; the colours: those in the loops, their places from sky_fade
	sub.l	#sky_fade,d0
	move.w	d0,(sky_fade).l
	movea.l	a2,a0
	adda.w	(a2),a0
	move.w	(a0)+,d1
	movea.l	a1,a3
	clr.w	(a1)+
	moveq	#0,d3
	bra.b	.tn
.t:	move.w	(a0)+,d0
	sub.w	4(a2),d0
	bcs.b	.ts
	addq.w	#8,d0
	move.w	d0,(a1)+
	move.w	(a0),(a1)+
	addq.w	#1,d3
.ts:	addq.l	#2,a0
.tn:	dbf	d1,.t
	move.w	d3,(a3)
	move.l	a1,d0				; the sprites: none
	sub.l	#sky_fade,d0
	move.w	d0,(sky_fade+2).l
	clr.w	(a1)
	move.w	#(sky_fade+8)>>16,sky_cop_a+34	; the lists' jump: there
	move.w	#(sky_fade+8)&$ffff,sky_cop_a+38
	move.w	#(sky_fade+8)>>16,sky_cop_b+34
	move.w	#(sky_fade+8)&$ffff,sky_cop_b+38
	move.l	#sky_fade,sky_base
	st	sky_k
	move.b	#3,sky_state
.w:	move.l	($dff004).l,d0			; a new frame (the beam's line wraps: interrupts or
	and.l	#$1ff00,d0			; not): the copper restarted, out of the block
.v:	move.l	($dff004).l,d1
	and.l	#$1ff00,d1
	cmp.l	d0,d1
	bcs.b	.v1
	move.l	d1,d0
	bra.b	.v
.v1:
	movem.l	(a7)+,d0-d3/a0-a3
.r:	rts

; The sky off (from sky_off, sky_on; the VBL, a fade's sky done): the game's copper lists, the shown
; screen's from the next VBL; our lists' jumps to sky_nil, an end (user's Esc from Moscow: back to the
; block's tail here, rewritten before the copper read them in that frame (the music stopped, the VBL
; quick), the copper ran the HUD sheet loaded over the block: DIWSTRT $0042, the picture 44 lines up).
sky_end:
	move.l	d0,-(a7)
	sf	sky_state
	move.l	#copper_a,cop_a
	move.l	#copper_b,cop_b
	move.l	#copper_a,d0
	cmpi.l	#$78000,($408).l
	beq.b	.a
	move.l	#copper_b,d0
.a:	move.l	d0,($dff080).l
	move.w	#sky_nil>>16,sky_cop_a+34
	move.w	#sky_nil&$ffff,sky_cop_a+38
	move.w	#sky_nil>>16,sky_cop_b+34
	move.w	#sky_nil&$ffff,sky_cop_b+38
	move.l	#SKY_AT,sky_base
	move.w	#$2c81,($dff08e).l		; the game's display window (the tail's, build.py SKY_DIW,
	move.w	#$f4c1,($dff090).l		; narrower: the copper's colour changes at its edges)
	move.l	(a7)+,d0
	rts

	endc

; wide.i stage_restore, the view settled: the camera the back screen shows (the clouds' parallax, once
; it is shown).
sky_mark:
	move.l	a0,-(a7)
	lea	sky_vx(pc),a0
	cmpi.l	#$78000,($404).l
	beq.b	.a
	addq.l	#2,a0
.a:	move.w	(view_x).l,(a0)
	movea.l	(a7)+,a0
	rts

	ifd	ST
; fixes.i vbl_hook (irq_level3: the registers saved there): the list's colours at the palette's brightness (colour
; 15's red, 0-7; the pause's half), when it changes; a fade's sky ended when black or the palette another's.
sky_vbl:
	tst.b	sky_state
	beq.b	.r
	movea.l	($440).l,a0
	cmp.b	#3,sky_state
	bne.b	.b
	cmpa.l	#stage_pal+2,a0
	beq.b	.b
	cmpa.l	#D_001d32,a0
	bne.b	.e
.b:	move.w	30(a0),d0
	lsr.w	#8,d0
	and.w	#7,d0
	btst	#0,sky_dim(pc)			; (the pause's half; its clean view: bit 0 clear)
	beq.b	.k
	lsr.w	#1,d0
.k:	cmp.b	sky_k(pc),d0
	beq.b	.r
	cmp.b	#3,sky_state
	bne.b	.k1
	tst.w	d0
	beq.b	.e
.k1:	move.b	d0,sky_k
	lea	(sky_fade+SKL_FULL).l,a0
	lea	(sky_fade+4).l,a1		; colour 0's place at the frame's start, then each entry's
	move.w	(sky_fade+SKL_N).l,d1
	subq.w	#1,d1
	bsr.b	.scale
	move.w	d4,(a1)
	lea	(sky_fade+36+4).l,a1
	bra.b	.cn
.cl:	bsr.b	.scale
	move.w	d4,(a1)
	addq.l	#6,a1
.cn:	dbf	d1,.cl
.r:	rts
.e:	bra.w	sky_end
.scale:	move.w	(a0)+,d3			; a colour's guns x brightness / 7: on 4 bits (an STE's colour, its
	moveq	#0,d4				; fourth bit in bit 3; an ST's the same with it 0)
	moveq	#8,d5
.g:	move.w	d3,d6				; (the 3 bits as before, exactly; bit 3 set when the 4 bits' own
	lsr.w	d5,d6				; scaling reaches the level above)
	moveq	#8,d7
	and.w	d6,d7
	lsr.w	#3,d7
	and.w	#7,d6
	add.w	d6,d7
	add.w	d6,d7
	mulu.w	d0,d6
	addq.w	#3,d6
	divu.w	#7,d6
	mulu.w	d0,d7
	addq.w	#3,d7
	divu.w	#7,d7
	sub.w	d6,d7
	sub.w	d6,d7
	ble.b	.nb
	bset	#3,d6
.nb:	lsl.w	d5,d6
	or.w	d6,d4
	subq.w	#4,d5
	bpl.b	.g
	rts
	else
; fixes.i vbl_hook (irq_level3: the registers saved there).
sky_vbl:
	tst.b	sky_state
	beq.w	.r
	cmp.b	#1,sky_state
	bne.b	.on
	move.b	#2,sky_state
	move.w	#$8020,($dff096).l		; the sprites' DMA (their pointers: the tail, at this frame's top)
.on:	movea.l	sky_base(pc),a1
	movea.l	($440).l,a0			; the brightness: colour 15's red (0-7; the shared white's 7)
	cmp.b	#3,sky_state			; a fade's sky: while the palette is the fight's or the
	bne.b	.b				; fade's
	cmpa.l	#stage_pal+2,a0
	beq.b	.b
	cmpa.l	#D_001d32,a0
	bne.w	.e
.b:	move.w	30(a0),d0
	lsr.w	#8,d0
	and.w	#7,d0
	btst	#0,sky_dim(pc)			; (the pause's half; its clean view: bit 0 clear)
	beq.b	.k
	lsr.w	#1,d0
.k:	cmp.b	sky_k(pc),d0
	beq.b	.c
	cmp.b	#3,sky_state			; (a fade's sky, black: done)
	bne.b	.k1
	tst.w	d0
	beq.w	.e
.k1:	move.b	d0,sky_k
	movea.l	a1,a0				; each colour: its place in the tail, its full value; each
	adda.w	(a1),a0				; gun x brightness / 7
	move.w	(a0)+,d1
	bra.b	.cn
.cl:	move.w	(a0)+,d2
	move.w	(a0)+,d3
	moveq	#0,d4
	moveq	#8,d5
.g:	move.w	d3,d6
	lsr.w	d5,d6
	and.w	#15,d6
	mulu.w	d0,d6
	addq.w	#3,d6
	divu.w	#7,d6
	lsl.w	d5,d6
	or.w	d6,d4
	subq.w	#4,d5
	bpl.b	.g
	move.w	d4,(a1,d2.w)
.cn:	dbf	d1,.cl
.c:	lea	sky_vx(pc),a0			; the shown screen's camera
	cmpi.l	#$78000,($408).l
	beq.b	.v
	addq.l	#2,a0
.v:	move.w	(a0),d6
	tst.b	sky_dim				; the clouds' clock: still in the pause (user)
	bne.b	.t
	addq.w	#1,sky_t
.t:	movea.l	a1,a0				; each sprite (a cloud's 16-px column): its POS word's
	adda.w	2(a1),a0			; place, x in the sky, speed, drift
	move.w	sky_t(pc),d7
	move.w	(a0)+,d1
	bra.b	.sn
.sl:	move.w	(a0)+,d2
	move.w	(a0)+,d3
	move.w	(a0)+,d4
	move.w	(a0)+,d5
	moveq	#0,d0				; a flier (a plane: the drift's bit 15; 14 flying left):
	bclr	#15,d5				; its x in a loop of 1,024 px, the sky's 512 the part in
	beq.b	.dr				; view, else out of it (build.py sky_block)
	moveq	#1,d0
	bclr	#14,d5
	beq.b	.dr
	moveq	#-1,d0
.dr:	mulu.w	d7,d5				; (1/16 px: 4096 x drift a wrap of the clock, 512's
	lsr.l	#4,d5				; and 1,024's multiple: no jump)
	tst.w	d0
	bpl.b	.ad
	neg.w	d5
.ad:	add.w	d5,d3
	tst.w	d0
	beq.b	.cm
	and.w	#1023,d3			; (2,047 till 2026-11-16: user, seen once in a minute)
	cmp.w	#512,d3
	bcs.b	.cm
	moveq	#0,d3				; (out of the sky: x 0, the left border's, not shown)
	moveq	#0,d4
.cm:	mulu.w	d6,d4
	lsr.w	#3,d4
	sub.w	d4,d3
	and.w	#511,d3
	add.w	#SKY_X,d3
	and.w	#$1ff,d3			; HSTART
	lea	(a1,d2.w),a2
	move.w	d3,d4
	lsr.w	#1,d4
	move.b	d4,1(a2)			; POS: HSTART's bits 8-1
	bclr	#0,3(a2)			; CTL: its bit 0
	btst	#0,d3
	beq.b	.sn
	bset	#0,3(a2)
.sn:	dbf	d1,.sl
	bsr.w	sky_flap			; a flier's frames (sky_flap.i)
	cmp.b	#3,sky_state			; the plumes (not in the fade's sky): every 4th frame each
	beq.b	.r				; row their mask and their texture's row, the texture 8
	move.w	8(a1),d0			; rows high and a row higher each time: the smoke rises
	beq.b	.r				; (user's Beirut)
	move.w	sky_t(pc),d7
	moveq	#3,d1
	and.w	d7,d1
	bne.b	.r
	lsr.w	#2,d7
	and.w	#7,d7
	movea.l	a1,a5
	adda.w	10(a1),a5			; the texture: 3 bands of 8 rows, two words a row
	lea	(a1,d0.w),a0
	move.w	(a0)+,d1
	bra.b	.pn
.pl:	movea.l	a1,a2				; its columns' first data rows, its rows' table, its rows
	adda.w	(a0)+,a2
	movea.l	a1,a3
	adda.w	(a0)+,a3
	movea.l	a1,a4
	adda.w	(a0)+,a4
	move.w	(a0)+,d2
	moveq	#0,d3
.rl:	move.w	d3,d4				; the texture's row: (row + t) & 7, in its band
	add.w	d7,d4
	and.w	#7,d4
	lsl.w	#2,d4
	add.w	4(a4),d4
	move.l	(a5,d4.w),d5			; (plane A's word high, B's low)
	move.w	(a4),d6				; the left column: its mask
	swap	d5
	move.w	d5,d0
	and.w	d6,d0
	move.w	d0,(a2)+
	swap	d5
	move.w	d5,d0
	and.w	d6,d0
	move.w	d0,(a2)+
	move.w	2(a4),d6			; the right column
	swap	d5
	move.w	d5,d0
	and.w	d6,d0
	move.w	d0,(a3)+
	swap	d5
	move.w	d5,d0
	and.w	d6,d0
	move.w	d0,(a3)+
	addq.l	#6,a4
	addq.w	#1,d3
	cmp.w	d2,d3
	bcs.b	.rl
.pn:	dbf	d1,.pl
.r:	rts
.e:	bra.w	sky_end

	endc

cop_a:		dc.l	copper_a		; the copper lists swapped with the screens (hkm.s $154C,
cop_b:		dc.l	copper_b		; $156E)
sky_base:	dc.l	SKY_AT			; the sky's header: the block's, or the fade's
sky_vx:		dc.w	0,0			; the camera each screen shows ($78000's, $70000's)
sky_t:		dc.w	0			; the clouds' clock (VBLs, the pause's not counted)
sky_have:	dc.b	0			; ne: the stage in has a sky block (wide.i wide_load)
sky_state:	dc.b	0			; 0 off, 1 its copper lists in, 2 the sprites on too, 3 the fade's
sky_k:		dc.b	0			; the brightness the colours have (-1: none yet)
sky_dim:	dc.b	0			; ne: the pause (the clouds still), bit 0 its half brightness (qol.i
					; pause_game; clear: its clean view, hkm.s pause_view)
	even
sky_nil:	dc.w	$ffff,$fffe		; our lists' jump with no sky: the copper's end
sky_fade:	dcb.b	SKY_FADE_MAX,0		; the fade's sky (sky_off): a header, colour 0's loops, colours
