; wide.i - stages wider than the screen, scrolled (the remaster; docs/wide_stage.md X1): all six, 480 x 200,
; wide_tab. Out of the samples' block (reached by absolute addresses), as hud.i.
; - Memory: the fight's free memory once the HUD is packed (hud.i): the file (a Degas header, then 4 planes
;   of WIDE_ROW bytes x 200 rows) at WIDE_HDR, its pixels to $6FFFA (WIDE_SPARE bytes before the screens left
;   for the copy's spill, stage_restore, and for the packed bytes' tail, read past the file's end and unpacked in
;   place: build.py checks each stage's; Germany's took 5, its last 3 on the pre-fight screen's top row when
;   $70000 was the one shown, user 2026-11-28); a stage with a sky (sky.i) has its sky block in front, from SKY_AT.
;   It covers the 320-wide stage at $68000, which the pre-fight screen used (its palette): loaded after it
;   (ovl.i ovl_pre, wide_load), and the next fight loads its stage again ($44A). The fight's palette from
;   stage_pal (both kinds of stage).
; - The arena: x 0 .. arena_w (8-px units: 40 the screen, 60 a wide stage), and both fighters always on the
;   screen: their backs at most 38 apart (the screen: from the left one's back to the right one's
;   back + 16 px). ar_lim gives every clamp its limits (engine.i en_limits, spec.i fs_xset, gameplay.i
;   fight_clamp and the steps); on a 320 stage they are the full-width arena's as before.
; - The camera (cam_x, px; user: smoothness crucial): still while both fighters are CAM_MARGIN inside the
;   screen, else moved just enough to keep them so (as the arcade fighters do: no twitching with each
;   blow), centred when they are too far apart for both margins; at most CAM_STEP a pass, both always in
;   view; a round's start snaps it. What is drawn in the world less cam_x (pack.i draw_frame_new, memory.i fx_draw but the
;   banners, helga.i's chain); the HUD and banners on the screen.

WIDE_W		equ	480
WIDE_ROW	equ	WIDE_W/8
WIDE_PS		equ	WIDE_ROW*200		; a plane
WIDE_LEN	equ	34+4*WIDE_PS
WIDE_SPARE	equ	6			; (build.py WIDE_SPARE)
WIDE_PIX	equ	$70000-WIDE_SPARE-4*WIDE_PS	; ($6447A)
WIDE_HDR	equ	WIDE_PIX-34
WIDE_TRACK	equ	139			; on the disk (build.py KOREA_WIDE_TRACK)
MOSCOW_STAGE	equ	0
CAM_STEP	equ	8			; px a pass at most
CAM_MARGIN	equ	48			; px: the camera still while both are this far inside
CAM_MAX		equ	WIDE_W-320
AR_SPAN		equ	38			; the backs' distance at most (x units)

; hkm.s L_00197c (the stage loaded before the pre-fight screen), jumped to: the remaster's stages are all
; wide (wide_load), Tiertex's 320 pictures never shown, so only the stage's palette (build.py: from them and
; Kwon's), where the pre-fight screen and wide_load read it, a Degas header at $68000 (user 2026-11-06: disk
; room; a 32 KB load fewer before each fight).
stage_pal_load:
	movem.l	d0/a0-a1,-(a7)
	move.w	($416).l,d0
	move.w	d0,($44a).l
	lsl.w	#5,d0
	lea	stage_pals(pc),a0
	adda.w	d0,a0
	lea	($68000).l,a1
	clr.w	(a1)+
	moveq	#16-1,d0
.c:	move.w	(a0)+,(a1)+
	dbf	d0,.c
	movem.l	(a7)+,d0/a0-a1
	rts
	include	"../build/stage_pals.i"

; ovl.i ovl_pre, after hud_pack: the stage's palette kept (stage_pal); a wide stage's picture loaded (wide_tab:
; its file ends at the pixels' end, a sky block in front of its header), its bands.
wide_load:
	tst.b	(pf_did).l			; (done during the pre-fight screen: pfload.i)
	beq.b	.go
	rts
.go:	movem.l	d0-d1/a0-a1,-(a7)
	lea	($68000).l,a0			; the stage loaded (its palette)
	ifnd	ST
	bsr.b	.pal
	else					; (the ST's part below: further)
	bsr.w	.pal
	endc
	lea	wide_tab(pc),a1
.t:	move.w	(a1)+,d0
	ifnd	ST
	bmi.b	.r
	else					; (the ST's part below: further)
	bmi.w	.r
	endc
	cmp.w	($416).l,d0
	beq.b	.got
	lea	12(a1),a1
	bra.b	.t
.got:	lea	wide_entry(pc),a0
	move.w	(a1)+,8(a0)			; its key
	move.l	(a1)+,d0			; its length
	move.l	d0,4(a0)
	move.l	#WIDE_HDR+WIDE_LEN,d1
	sub.l	d0,d1
	move.l	d1,(a0)
	move.l	(a1)+,par_now			; its bands
	tst.w	(a1)
	sne	(sky_have).l
	jsr	(disk_load).l
	lea	(WIDE_HDR).l,a0
	bsr.b	.pal
	ifd	ST				; (a 1040: the stage's three copies for the camera's 4-pixel steps)
	tst.b	(ST_BIG).l
	beq.b	.nf
	lea	(WIDE_PIX).l,a0
	jsr	(ST_PHASES).l
.nf:	clr.w	(sky_rows).l			; (a sky: its rows, the table's end; the stage's plane 0 for the
	tst.b	(sky_have).l			; screen under it, sky.i)
	beq.b	.nk
	lea	(SKY_AT).l,a0
	move.w	(a0)+,d0
	lsl.w	#2,d0
	move.w	(a0,d0.w),d0
	move.w	d0,(sky_rows).l
	lea	(WIDE_PIX).l,a0
	jsr	(ST_SKYPLANE).l
.nk:
	endc
	move.w	#WIDE_W/8,arena_w
	st	stage_wide
	st	cam_snap
	move.w	#-1,($44a).l			; (the next fight: its stage again)
	jsr	(starter_load).l		; (the round's starter: starter.i)
.r:	movem.l	(a7)+,d0-d1/a0-a1
	rts
.pal:	lea	stage_pal(pc),a1
	moveq	#34/2-1,d0
.p:	move.w	(a0)+,(a1)+
	dbf	d0,.p
	rts

; hud.i hud_full (the fight over, or left): the screen's arena again, the camera home, no sky.
wide_off:
	ifd	ST				; (the ST: the fight's screens whole again while the stage is there: its
	jsr	(ST_WHOLE).l			; updates left stale what they did not need, st_abi.i)
	endc
	jsr	(st_off).l			; (no starter; the sky off: starter.i, sky.i)
	move.w	#40,arena_w
	sf	stage_wide
	clr.w	cam_x
	clr.w	view_x
	clr.w	view_y
	clr.w	shk_y				; (and shk_x)
	rts

; $91C (in place of "clr.w ($68002).l / move.l #$68002,($440).l"): the fight's palette, colour 0 black.
stage_show:
	clr.w	stage_pal+2
	move.l	#stage_pal+2,($440).l
	jmp	(st_show).l			; (the first round's starter, the sky: starter.i, sky.i)

; L_002f06's end (in place of "move.w #1,$8(a1) / rts"; a0, a1 = the two): a round's start, fair (user
; 2026-11-04: Tiertex's x 8 and 26 placed the pictures' backs, the fronts from 26 px overlapping, two
; Brutuses, to 86 apart, two Kwons): each one's front (his stance's body boxes, frame 15: their right
; edge, from his back) START_GAP / 2 from the arena's middle, the camera there; slot 2 in its stance as slot
; 1 (user 2026-11-03: Franz began a fight on his frame 0, his jump since the remaster's pictures).
START_GAP	equ	64			; px between the fronts (model/content.py START_GAP)
round_wide:
	move.w	#1,$8(a1)
	move.w	#$f,$4(a1)
	sf	(pf_did).l			; (pfload.i: the next fight's loads its own)
	st	(ft_in).l			; (past the pre-fight screen: the fighters raised, ctl.i)
	clr.w	($45e).l			; slot 1 on the left again (jumps.i side_mid: else a round
						; after the sides swapped turned both at its first tick,
						; a width apart each; user 2026-11-05)
	cmpi.w	#40,arena_w
	beq.b	.r
	movem.l	d0-d1/a2,-(a7)
	lea	(KWON_DIR+SLOT_BOXES+15*BX_REC).l,a2
	bsr.b	.front				; slot 1, facing right: his back at the middle less
	move.w	arena_w(pc),d1			; half the gap and his front
	lsl.w	#2,d1
	sub.w	#START_GAP/2-4,d1		; (+4: rounded to 8-px units)
	sub.w	d0,d1
	asr.w	#3,d1
	move.w	d1,$0(a0)
	lea	(ENEMY_DIR+SLOT_BOXES+15*BX_REC).l,a2
	bsr.b	.front				; slot 2, facing left: his back (x + 16 px) at the
	move.w	arena_w(pc),d1			; middle and half the gap and his front
	lsl.w	#2,d1
	add.w	#START_GAP/2-16+4,d1
	add.w	d0,d1
	asr.w	#3,d1
	move.w	d1,$0(a1)
	st	cam_snap
	jsr	(st_round).l			; (a later round's starter: starter.i)
	movem.l	(a7)+,d0-d1/a2
.r:	rts
.front:	moveq	#0,d0				; a2 = the stance's boxes: d0 = the body boxes' front
	move.b	1(a2),d0
	cmp.b	5(a2),d0
	bcc.b	.f
	move.b	5(a2),d0
.f:	rts

; restore_background (in place of its whole body): the stage onto the back screen, as the view has it
; (view_x, view_y: the camera and the shake). A 320 stage: one copy, from view_y's row (the shake moves the
; scene up; the bottom rows keep the same picture, two frames old). A wide one: in bands (its own with
; parallax, F1; else one), each at its offset (view_x x speed / 8 + base: the base puts a band's place at
; the camera's middle where the picture has it). Whole words: a plain copy.
; Else the blitter's A shifted right by 16 - s (s = the offset & 15): each output word joins a word's last
; bits with the next one's first, so a row's first output is junk; written a word early, it lands on the
; row above, which is copied after it (the rows bottom to top: negative modulos; the bands bottom to top,
; the planes 3 to 0; the last junk: the word before the screen).
stage_restore:
	movem.l	d2-d5/a1-a2,-(a7)		; (the original's copy leaves them)
	bsr.w	view_update
	jsr	(sky_mark).l
	tst.b	stage_wide
	bne.b	.w
	move.w	view_y(pc),d0			; a 320 stage
	move.w	d0,d1
	mulu.w	#40,d0
	lea	($68022).l,a5
	adda.w	d0,a5
	movea.l	($404).l,a4
	neg.w	d1
	add.w	#200,d1
	lsl.w	#6,d1
	or.w	#20,d1
	moveq	#0,d0
	jsr	(blit_copy).l
	bra.w	.x
.w:
	ifd	ST
; The ST (atari/src/st_dirty.i): no whole copy an update: each band's rows put back where the update before drew,
; or whole when the band's place in the stage has changed; whole words (the offset's low 4 bits dropped: a band
; moves by 16 pixels).
	tst.w	view_y				; (the shake: the bands leave rows out: nothing known of the screens,
	beq.b	.nv				; so that no row keeps a source from before)
	jsr	(ST_INVAL).l
.nv:	jsr	(ST_BEGIN).l
	lea	flat_band+8(pc),a2
	tst.b	fx_par
	beq.b	.sb
	movea.l	par_now(pc),a2
.sb:	subq.l	#8,a2
	move.w	view_x(pc),d0
	mulu.w	4(a2),d0
	lsr.w	#3,d0
	add.w	6(a2),d0
	lea	(WIDE_PIX).l,a0
	lea	(ST_ALT).l,a1			; (a1: the same place in its plane 0 for the screen under a sky; a 520:
	tst.b	(ST_BIG).l			; none made, no room: 1, an odd place: the kernel exchanges colours 0
	bne.b	.ab				; and 1 as it copies, atari/src/st_dirty.i dm_present)
	movea.w	#1,a1
.ab:
	tst.b	fx_fine				; a 1040's finer steps: the band from the stage's copy of its
	beq.b	.sc				; offset's bits 2-3 (4, 8, 12 pixels on: ST_PHASES made them at the
	tst.b	(ST_BIG).l			; load)
	beq.b	.sc
	move.w	d0,d1
	lsr.w	#2,d1
	and.w	#3,d1
	beq.b	.sc
	move.w	d1,d4
	mulu.w	#ST_ALT_STRIDE,d4
	adda.l	d4,a1
	subq.w	#1,d1
	mulu.w	#4*WIDE_PS,d1
	lea	(ST_FINE).l,a0
	adda.l	d1,a0
.sc:	lsr.w	#4,d0
	add.w	d0,d0
	adda.w	d0,a0
	adda.w	d0,a1
	move.w	(a2),d2				; its first row read: r0, or view_y in the top one
	move.w	view_y(pc),d0
	cmp.w	d0,d2
	bge.b	.s0
	move.w	d0,d2
.s0:	move.w	2(a2),d1
	sub.w	d2,d1
	ble.b	.sn
	move.w	d2,d3
	mulu.w	#WIDE_ROW,d3
	adda.l	d3,a0
	adda.l	d3,a1
	move.w	(sky_rows).l,d4			; the rows of it under the sky: those have the plane
	sub.w	d2,d4
	ble.b	.k0
	tst.b	(sky_state).l
	bne.b	.k1
.k0:	suba.l	a1,a1				; (none, or no sky on)
	moveq	#0,d4
.k1:	sub.w	d0,d2
	move.w	d2,d0
	moveq	#WIDE_ROW,d2
	move.l	#WIDE_PS,d3
	jsr	(ST_BAND).l
.sn:	tst.w	(a2)
	bne.w	.sb
	bra.w	.x
	endc
	lea	(CHIPS).l,a0
	move.w	#$8440,$96(a0)
	bsr.w	blit_wait
	move.l	#-1,$44(a0)
	move.w	#0,$42(a0)
	moveq	#3,d7				; the plane
.pl:	lea	flat_band+8(pc),a2		; (a band's end: r0, r1, speed, base)
	tst.b	fx_par
	beq.b	.b
	movea.l	par_now(pc),a2
.b:	subq.l	#8,a2
	move.w	view_x(pc),d0			; the band's offset
	mulu.w	4(a2),d0
	lsr.w	#3,d0
	add.w	6(a2),d0
	moveq	#15,d4
	and.w	d0,d4				; s
	lsr.w	#4,d0
	add.w	d0,d0
	lea	(WIDE_PIX).l,a5
	adda.w	d0,a5
	move.w	d7,d0
	mulu.w	#WIDE_PS,d0
	adda.l	d0,a5
	movea.l	($404).l,a4
	move.w	d7,d0
	mulu.w	#$1f40,d0
	adda.l	d0,a4
	move.w	(a2),d2				; its first row read: r0, or view_y in the top one
	move.w	view_y(pc),d0
	cmp.w	d0,d2
	bge.b	.r0
	move.w	d0,d2
.r0:	move.w	2(a2),d3			; rows: r1 - that
	sub.w	d2,d3
	ble.b	.nb
	move.w	d2,d1				; source: its row d2; destination: d2 - view_y
	mulu.w	#WIDE_ROW,d1
	adda.l	d1,a5
	sub.w	d0,d2
	mulu.w	#40,d2
	adda.l	d2,a4
	move.w	d3,d5
	lsl.w	#6,d5
	tst.w	d4
	bne.b	.sh
	move.w	#$09f0,$40(a0)			; whole words: rows of 20, top to bottom
	move.w	#WIDE_ROW-40,$64(a0)
	move.w	#0,$66(a0)
	or.w	#20,d5
	bra.b	.go
.sh:	moveq	#16,d0				; shifted: 21 words, its last row first
	sub.w	d4,d0
	ror.w	#4,d0
	or.w	#$09f0,d0
	move.w	d0,$40(a0)
	move.w	#-(WIDE_ROW+42),$64(a0)
	move.w	#-(40+42),$66(a0)
	subq.w	#1,d3
	move.w	d3,d0
	mulu.w	#WIDE_ROW,d0
	adda.l	d0,a5
	mulu.w	#40,d3
	adda.l	d3,a4
	subq.l	#2,a4
	or.w	#21,d5
.go:	move.l	a5,$50(a0)
	move.l	a4,$54(a0)
	move.w	d5,$58(a0)
	BLIT
	bsr.w	blit_wait
.nb:	tst.w	(a2)				; the band from row 0: the plane done
	bne.w	.b
	dbf	d7,.pl
	move.w	#$440,$96(a0)
.x:	bsr.w	shadows				; (on the stage, under what is drawn next)
	movem.l	(a7)+,d2-d5/a1-a2
	rts

blit_wait:					; a0 = the chips: the blitter idle (no register used:
	tst.b	2(a0)				; shd_one keeps its width in d6; the first read
.w:	btst	#6,2(a0)			; only settles Agnus's BBUSY)
	bne.b	.w
	rts

; The bands (first row, end row, speed in eighths, base px): one; with parallax (F1), every stage's (user
; 2026-11-04: all redrawn, content/stage_wide.py, stage_moscow.py): the scenery in one piece (a band
; through it looked unnatural: Korea's altar) with the far ground at 5/8 (its edge's seam against the
; ground was jarring: Moscow's kerb), the ground faster towards the front (its stages' ground from rows
; 142-144: setts' courses ending on these rows), the fighters' feet (row 188) at the camera's speed; about
; the camera's middle (base CAM_MAX / 2 x (8 - speed) / 8: the picture as drawn there, its columns 30-450).
flat_band:	dc.w	0,200,8,0
std_bands:	dc.w	0,156,5,30, 156,168,6,20, 168,180,7,10, 180,200,8,0
std_end:

; The wide stages (all, the remaster): the stage ($416), its file's key track (build.py WIDE_STAGES), its
; length (a sky block in front of its header, or none: Barcelona's night), its bands' end, a sky (ne).
wide_tab:	dc.w	MOSCOW_STAGE,142
		dc.l	SKY_MAX+WIDE_LEN,std_end
		dc.w	1
		dc.w	1,136				; Amsterdam
		dc.l	SKY_MAX+WIDE_LEN,std_end
		dc.w	1
		dc.w	2,137				; Barcelona
		ifnd	ANIM
		dc.l	WIDE_LEN,std_end
		else					; (a block for its animation's chip part, no sky)
		dc.l	SKY_MAX+WIDE_LEN,std_end
		endc
		dc.w	0
		dc.w	3,143				; Germany
		dc.l	SKY_MAX+WIDE_LEN,std_end
		dc.w	1
		dc.w	4,148				; Beirut
		dc.l	SKY_MAX+WIDE_LEN,std_end
		dc.w	1
		dc.w	KOREA_STAGE,WIDE_TRACK
		dc.l	SKY_MAX+WIDE_LEN,std_end
		dc.w	1
		dc.w	-1
par_now:	dc.l	std_end			; the stage's bands' end

; Each update's view: the camera (wide), the shake (F2): a knockdown's thud (the scene up and down: a
; fighter newly on his back, frame 8) on any stage, a strong blow's jolt (sideways: shake_hit) on a wide
; one; the steps one an update.
view_update:
	movem.l	d0-d1/a0-a1,-(a7)
	bsr.w	fx_keys
	jsr	(sx_frames).l			; (the fighters' swings and shouts: sfxload.i)
	tst.b	stage_wide
	beq.b	.nc
	bsr.w	cam_update
.nc:	lea	(D_002226).l,a0			; a knockdown: the thud
	lea	shk_lie(pc),a1
	bsr.w	.lie
	lea	(D_002276).l,a0
	addq.l	#1,a1
	bsr.w	.lie
	moveq	#0,d0				; the steps
	move.b	shk_y(pc),d1
	beq.b	.y
	lea	thud_y(pc),a0
	move.b	-1(a0,d1.w),d0
	addq.b	#1,d1
	cmp.b	#thud_end-thud_y+1,d1
	bne.b	.y1
	moveq	#0,d1
.y1:	move.b	d1,shk_y
.y:	tst.b	fx_shake
	bne.b	.y2
	moveq	#0,d0
.y2:	move.w	d0,view_y
	moveq	#0,d0
	move.b	shk_x(pc),d1
	beq.b	.x
	lea	jolt_x(pc),a0
	move.b	-1(a0,d1.w),d0
	ext.w	d0
	addq.b	#1,d1
	cmp.b	#jolt_end-jolt_x+1,d1
	bne.b	.x1
	moveq	#0,d1
.x1:	move.b	d1,shk_x
.x:	tst.b	fx_shake
	bne.b	.x2
	moveq	#0,d0
.x2:
	ifd	ST				; (the ST: no jolt: its view moves by 16 pixels)
	moveq	#0,d0
	endc
	add.w	cam_x(pc),d0			; within the stage
	bpl.b	.x3
	moveq	#0,d0
.x3:	cmp.w	#CAM_MAX,d0
	ble.b	.x4
	move.w	#CAM_MAX,d0
.x4:	tst.b	stage_wide
	bne.b	.x5
	moveq	#0,d0
.x5:
	ifd	ST				; (the ST: the view on a 16-pixel boundary: the stage copied by whole
	tst.b	fx_fine				; words; with 1 MB on a 4-pixel one: the stage's copies, ST_PHASES)
	beq.b	.xc
	tst.b	(ST_BIG).l
	beq.b	.xc
	and.w	#$fffc,d0
	bra.b	.xs
.xc:	and.w	#$fff0,d0
.xs:
	endc
	move.w	d0,view_x
	movem.l	(a7)+,d0-d1/a0-a1
	rts
.lie:	moveq	#0,d0				; a0: on his back now (frame 8), a1: before
	cmpi.w	#8,$4(a0)
	seq	d0
	move.b	(a1),d1
	move.b	d0,(a1)
	not.b	d1
	and.b	d1,d0
	beq.b	.l
	jsr	(sx_fall).l			; (the thud, and its sound: sfx.i)
	nop
.l:	rts

; The fighters' shadows (docs/background_fx.md S2; F3): each fighter's picture's own mask, every
; SHD_EVERY-th row of it from its last (the blitter's negative modulo: a squashed silhouette, upside down,
; no memory), from his feet down (user: the feet joined with the shadow's; falling towards us, the light
; behind the scene: a shadow behind him would be hidden by his body), as a checkerboard of SHD_COLOUR (the
; floor showing through every other pixel), after the stage's copy, before the HUD and the fighters. One blit a plane: A the mask (shifted to his x, its extra word
; masked off), B the checkerboard (shd_dots: aligned to the screen, so it does not crawl as it scrolls),
; C / D the screen: the colour's bit set (or cleared) where A and B are. Off the screen's left: none; past
; its right: clipped (a spinning frame turned away from the other at a wall).
SHD_EVERY	equ	10			; the mask's rows: one in SHD_EVERY
SHD_ROWS	equ	16			; at most (shd_dots)
SHD_WORDS	equ	12			; at most, the extra one with them (shd_dots)
SHD_COLOUR	equ	1			; black

shadows:
	tst.b	fx_shadow
	beq.b	.r
	movem.l	d0-d7/a0-a6,-(a7)
	lea	(D_002226).l,a6
	lea	(cur_player_frames).l,a3
	lea	(KWON_DIR).l,a4
	move.l	(slot_mofs).l,d4
	bsr.b	shd_one
	lea	(D_002276).l,a6
	lea	(cur_enemy_frames).l,a3
	lea	(ENEMY_DIR).l,a4
	move.l	(slot_mofs+4).l,d4
	bsr.b	shd_one
	movem.l	(a7)+,d0-d7/a0-a6
.r:	rts

; a6 = a fighter, a3 -> its frame table's pointer, a4 = its slot's directory, d4 = its mirror offset.
shd_one:
	move.w	$4(a6),d0			; its frame, as draw_actor settles it
	cmp.w	#FRAMES_MAX,d0
	bcc.w	.r
	cmp.w	#8,d0				; on his back: none (user 2026-11-04: already down)
	beq.w	.r
	movea.l	(a3),a5
	lsl.w	#3,d0
	tst.w	(a5,d0.w)
	bne.b	.f
	move.w	#$10*8,d0
.f:	lea	(a5,d0.w),a5			; its entry (W, H at +2, +4)
	lsr.w	#1,d0				; (frame x 4)
	movea.l	(a4,d0.w),a1			; its block
	movea.l	(a3),a4				; his stance's place below his y (in the air: where his
	move.w	$f*8+6(a4),d3			; feet will land; on the floor too: user 2026-11-06, the
	movea.w	d3,a4				; reeling one's, raised with his picture; kept: a4 done)
	move.w	$2(a5),d1			; W
	move.w	$4(a5),d2			; H
	beq.w	.r
	cmp.w	#SHD_WORDS-1,d1
	bcc.w	.r
	tst.w	$8(a6)				; facing left: its mirror
	beq.b	.x
	jsr	(mir_pick).l
.x:	move.w	$0(a6),d0			; x as pack.i draw_frame_new places it
	lsl.w	#3,d0
	tst.b	(turbo).l
	beq.b	.px
	move.w	$4c(a6),d3
	lsr.w	#7,d3
	cmp.w	$0(a6),d3
	bne.b	.px
	move.w	$4c(a6),d0
	lsr.w	#4,d0
.px:	tst.w	$8(a6)
	beq.b	.nf
	add.w	#16,d0
	move.w	d1,d3
	lsl.w	#4,d3
	sub.w	d3,d0
.nf:	sub.w	view_x(pc),d0
	bmi.w	.r				; (off the left: none)
	moveq	#15,d5
	and.w	d0,d5				; the shift
	lsr.w	#4,d0				; its first word on the screen
	movea.w	d0,a3				; (kept: a3 done with)
	move.w	d1,d6				; words: W + 1, the extra one masked, unless past the
	addq.w	#1,d6				; screen's right (then up to it, nothing masked)
	moveq	#0,d7				; (ALWM)
	moveq	#20,d3
	sub.w	d0,d3
	cmp.w	d3,d6
	ble.b	.w
	move.w	d3,d6
	moveq	#-1,d7
	tst.w	d6
	ble.w	.r
.w:	jsr	(stage_dy).l			; the screen: its top row, his picture's last on the
	neg.w	d0				; floor (his feet), as draw_frame_new places it (the
	add.w	#EN_FLOOR-1,d0			; stage's rows up too)
	sub.w	a4,d0
	sub.w	view_y(pc),d0
	move.w	d2,d3				; rows: ceil(H / SHD_EVERY), at most SHD_ROWS, down to
	add.w	#SHD_EVERY-1,d3			; the screen's bottom
	ext.l	d3
	divu.w	#SHD_EVERY,d3
	cmp.w	#SHD_ROWS,d3
	bls.b	.h
	moveq	#SHD_ROWS,d3
.h:	move.w	#200,d4
	sub.w	d0,d4
	cmp.w	d4,d3
	ble.b	.h1
	move.w	d4,d3
.h1:	tst.w	d3
	ble.w	.r
	add.w	d1,d1				; 2W: a row
	move.w	d1,d4				; the mask: after the 4 planes, its last row
	mulu.w	d2,d4
	lsl.l	#2,d4
	adda.l	d4,a1
	subq.w	#1,d2
	mulu.w	d1,d2
	adda.l	d2,a1
	move.w	d1,d2				; (d2: 2W)
	lea	shd_dots(pc),a2			; (the checkerboard from the row's parity)
	btst	#0,d0
	beq.b	.ev
	lea	2*SHD_WORDS(a2),a2
.ev:	mulu.w	#40,d0
	movea.l	($404).l,a0
	adda.l	d0,a0
	move.w	a3,d0				; its first word
	add.w	d0,d0
	adda.w	d0,a0
	ifd	ST				; (the ST: the four blits in one pass by the processor, st_abi.i; its
	ifeq	SHD_COLOUR-1			; routine draws colour 1)
	move.w	d2,d0
	mulu.w	#SHD_EVERY,d0
	moveq	#2*SHD_WORDS,d1
	movea.l	a0,a4
	movea.l	a1,a0
	jmp	(ST_SHADE).l
	endc
	endc
	lea	(CHIPS).l,a5
	move.w	#$8440,$96(a5)
	movea.l	a5,a4
	exg	a0,a4				; (a0: the chips, as blit_wait wants; a4: the screen)
	bsr.w	blit_wait
	move.w	#-1,$44(a0)
	move.w	d7,$46(a0)
	move.w	#0,$42(a0)
	move.w	d2,d0				; A: SHD_EVERY rows up
	mulu.w	#SHD_EVERY,d0
	add.w	d6,d0
	add.w	d6,d0
	neg.w	d0
	move.w	d0,$64(a0)
	move.w	#2*SHD_WORDS,d0			; B: the checkerboard's next row
	sub.w	d6,d0
	sub.w	d6,d0
	move.w	d0,$62(a0)
	moveq	#40,d0				; C, D: the screen's
	sub.w	d6,d0
	sub.w	d6,d0
	move.w	d0,$60(a0)
	move.w	d0,$66(a0)
	lsl.w	#6,d3
	or.w	d6,d3				; the size
	ror.w	#4,d5
	or.w	#$0f00,d5			; A shifted, A B C D
	moveq	#0,d1				; the plane
.pl:	move.w	#$2a,d0				; the colour's bit: C | AB, else C & ~AB
	moveq	#SHD_COLOUR,d2
	btst	d1,d2
	beq.b	.lf
	move.w	#$ea,d0
.lf:	or.w	d5,d0
	move.w	d0,$40(a0)
	move.l	a1,$50(a0)
	move.l	a2,$4c(a0)
	move.l	a4,$48(a0)
	move.l	a4,$54(a0)
	move.w	d3,$58(a0)
	BLIT
	bsr.w	blit_wait
	lea	$1f40(a4),a4
	addq.w	#1,d1
	cmp.w	#4,d1
	bcs.b	.pl
	move.w	#$440,$96(a0)
.r:	rts

; damage.i push_do, a strong blow landed: the jolt (a wide stage); not when blocked (user 2026-11-04).
shake_hit:
	tst.b	(bk_now).l
	bne.b	.r
	move.b	#1,shk_x
.r:	rts

; F1: parallax on / off; F2: the shake; F3: the shadows (the remaster's experiments, user 2026-11-01). On a press. (Not
; F9 / F10: Tiertex's pause in the other editions, L_000d0a, F9 stopping the game until F10; retired here, user
; 2026-11-26: hkm.s pause_view.)
fx_keys:
	movem.l	d0/a0,-(a7)
	lea	(D_0013de).l,a0
	move.b	$50(a0),d0
	beq.b	.p
	tst.b	fx_kp
	bne.b	.p
	not.b	fx_par
.p:	move.b	d0,fx_kp
	move.b	$51(a0),d0
	beq.b	.s
	tst.b	fx_ks
	bne.b	.s
	not.b	fx_shake
.s:	move.b	d0,fx_ks
	move.b	$52(a0),d0
	beq.b	.h
	tst.b	fx_kh
	bne.b	.h
	not.b	fx_shadow
.h:	move.b	d0,fx_kh
	ifd	ST				; (the ST, F4: the 1040's 4-pixel camera steps on / off: to compare)
	move.b	$53(a0),d0
	beq.b	.f
	tst.b	fx_kf
	bne.b	.f
	not.b	fx_fine
.f:	move.b	d0,fx_kf
	endc
	movem.l	(a7)+,d0/a0
	rts

shd_dots:	dcb.w	SHD_WORDS,$5555			; the checkerboard: SHD_ROWS + 1 rows of
		rept	SHD_ROWS/2			; SHD_WORDS words, alternating
		dcb.w	SHD_WORDS,$aaaa
		dcb.w	SHD_WORDS,$5555
		endr
thud_y:		dc.b	3,1,2,0,1,0		; rows up, an update each
thud_end:
jolt_x:		dc.b	3,-3,2,-1		; px, an update each (user: softer)
jolt_end:
	even

; The camera: where it is, unless a fighter is nearer than CAM_MARGIN to the screen's edge (the two as
; drawn: the left one's back to the right one's back + 16): then just enough to keep both that far in,
; their middle if they are too far apart for that; at most CAM_STEP from where it was (a round's start:
; at once), then both in view, within the stage.
cam_update:
	movem.l	d0-d4/a6,-(a7)
	lea	(D_002226).l,a6
	bsr.w	cam_px
	move.w	d0,d2
	lea	(D_002276).l,a6
	bsr.w	cam_px
	move.w	d0,d3
	cmp.w	d2,d3				; d2 left, d3 right
	bge.b	.o
	exg	d2,d3
.o:	move.w	d2,d0				; their middle
	add.w	d3,d0
	add.w	#16,d0
	asr.w	#1,d0
	sub.w	#160,d0
	move.w	d3,d1				; the camera at least d1 (the right one's margin),
	add.w	#16+CAM_MARGIN-320,d1		; at most d4 (the left one's)
	move.w	d2,d4
	sub.w	#CAM_MARGIN,d4
	tst.b	cam_snap			; a round's start: their middle, at once
	bne.b	.set
	cmp.w	d4,d1				; too far apart for both margins: their middle
	bgt.b	.st
	move.w	cam_x(pc),d0			; else where it is, within d1 .. d4
	cmp.w	d1,d0
	bge.b	.k1
	move.w	d1,d0
.k1:	cmp.w	d4,d0
	ble.b	.st
	move.w	d4,d0
.st:	move.w	cam_x(pc),d1
	sub.w	d1,d0				; at most CAM_STEP from it
	cmp.w	#CAM_STEP,d0
	ble.b	.a
	moveq	#CAM_STEP,d0
.a:	cmp.w	#-CAM_STEP,d0
	bge.b	.b
	moveq	#-CAM_STEP,d0
.b:	add.w	d1,d0
.set:	sf	cam_snap
	add.w	#16-320,d3			; both in view
	cmp.w	d3,d0
	bge.b	.v1
	move.w	d3,d0
.v1:	cmp.w	d2,d0
	ble.b	.v2
	move.w	d2,d0
.v2:	tst.w	d0				; within the stage
	bpl.b	.c1
	moveq	#0,d0
.c1:	cmp.w	#CAM_MAX,d0
	ble.b	.c2
	move.w	#CAM_MAX,d0
.c2:	move.w	d0,cam_x
	movem.l	(a7)+,d0-d4/a6
	rts

; a6 = a fighter: d0 = its x in px, as pack.i draw_frame_new places it (turbo: +$4C, unless x was set
; without it).
cam_px:
	move.w	$0(a6),d0
	lsl.w	#3,d0
	tst.b	(turbo).l
	beq.b	.r
	move.l	d1,-(a7)
	move.w	$4c(a6),d1
	lsr.w	#7,d1
	cmp.w	$0(a6),d1
	bne.b	.k
	move.w	$4c(a6),d0
	lsr.w	#4,d0
.k:	move.l	(a7)+,d1
.r:	rts

; a6 = a fighter, d0 = its side (1: right of the other), d3 = its frame's width (x units): d1 / d2 =
; the lowest / highest x its back may have (1/16 px). On the right: its front on the screen (width - 2),
; its back at the arena's edge (arena_w - 2) and at most AR_SPAN from the other's; on the left: from 0
; and the other's back - AR_SPAN, up to arena_w - width.
ar_lim:
	movem.l	d0/d3-d4/a1,-(a7)
	lea	(D_002226).l,a1
	cmpa.l	a1,a6
	bne.b	.o
	lea	(D_002276).l,a1
.o:	move.w	$0(a1),d4			; the other's back (1/16 px)
	lsl.w	#7,d4
	tst.b	(turbo).l
	beq.b	.p
	move.w	$4c(a1),d4
.p:	tst.w	d0
	beq.b	.l
	move.w	d3,d1
	subq.w	#2,d1
	lsl.w	#7,d1
	move.w	arena_w(pc),d2
	subq.w	#2,d2
	lsl.w	#7,d2
	add.w	#AR_SPAN*128,d4
	cmp.w	d2,d4
	bge.b	.r
	move.w	d4,d2
	bra.b	.r
.l:	moveq	#0,d1
	sub.w	#AR_SPAN*128,d4
	ble.b	.h
	move.w	d4,d1
.h:	move.w	arena_w(pc),d2
	sub.w	d3,d2
	lsl.w	#7,d2
.r:	movem.l	(a7)+,d0/d3-d4/a1
	rts

; Tiertex's AI's right corner ($3AF2, in place of "cmpi.w #31,$0(a6)"): the flags of x - (arena_w - 9).
tx_right:
	movem.l	d0-d1,-(a7)
	move.w	arena_w(pc),d1
	sub.w	#9,d1
	move.w	$0(a6),d0
	cmp.w	d1,d0
	movem.l	(a7)+,d0-d1
	rts

; The thrown object ($3DA6, in place of "move.w $0(a1),d0 / cmpi.w #40,d0"): gone past the arena.
bottle_x:
	move.w	$0(a1),d0
	cmp.w	arena_w(pc),d0
	rts

wide_entry:	dc.l	WIDE_HDR,WIDE_LEN	; dest, length, track (wide_load: the stage's)
		dc.w	WIDE_TRACK
arena_w:	dc.w	40			; the arena's width (8-px units)
cam_x:		dc.w	0			; the camera (px from the stage's left)
stage_pal:	dcb.b	34,0			; the fight's stage: its Degas header (the palette at +2)
view_x:		dc.w	0			; drawn: the camera with the shake (px)
view_y:		dc.w	0			; drawn: the shake (rows up)
stage_wide:	dc.b	0			; ne: a wide stage in (WIDE_PIX)
cam_snap:	dc.b	0			; ne: the camera to its place at once
fx_par:		dc.b	-1			; ne: parallax (F1; on, user)
	ifnd	ST
fx_shake:	dc.b	-1			; ne: the shake (F2)
	else					; (the ST: off till F2: each of its steps is the whole screen copied)
fx_shake:	dc.b	0
	endc
fx_shadow:	dc.b	-1			; ne: the shadows (F3)
fx_kh:		dc.b	0
fx_kp:		dc.b	0			; (the keys before)
fx_ks:		dc.b	0
	ifd	ST
fx_fine:	dc.b	0			; ne: a 1040's 4-pixel camera steps (F4: off till asked: the user
						; 2026-11-18, of the first version: "smoother, but there are significant
						; slowdowns during the scroll ... I'd have it as an option disabled by
						; default": an update with a step of the scenery's band takes 5 frames)
fx_kf:		dc.b	0
	endc
shk_y:		dc.b	0			; the thud's step (0: none)
shk_x:		dc.b	0			; the jolt's
shk_lie:	dc.b	0,0			; each fighter on his back the update before
	even
