	ifne	RES_PART
	even
; memory.i - the remaster's memory in a fight (docs/memory_plan.md M1; AV builds, the freed samples'
; block). The fights do not use the title picture ($58000) or the fx sheet's logo ($4E000): the two
; fighters' areas take their place, one half each (pack.i ENEMY_DIR, KWON_DIR: AREA_LEN), with
; SND_LEN for sounds after them; the fights' 12 fx frames are packed below the HUD sheet (FX_DIR).
; The attract needs the title and the logo: it loads them again when a game has used their place
; (av_attract), and every game then packs the fx frames and both fighters afresh (av_game; Kwon is
; no longer packed at the boot).

AREA_LEN	equ	KWON_DIR-ENEMY_DIR	; a fighter's half (each one's: build.py checks)
SND_BASE	equ	KWON_DIR+AREA_LEN-34	; sounds (12 KB, docs/memory_plan.md): after slot 1
SND_LEN		equ	FX_DIR-SND_BASE
FX_DIR		equ	$5e000			; the fights' fx: 12 block pointers, then the blocks
FX_FRAMES	equ	12
FX_SHEET	equ	$4e022			; the fx sheet's pixels (4 planes $1F40 apart, the mask
	endc
	ifne	OVL_PART
	even
						; at +$7D00: load_pi1_mask)

; title_enter (qol.i), attract_menu (menu.i): the title picture and the fx sheet back if a game took
; their place; slot 1 then holds nothing (its area held them).
av_attract:
	tst.b	(mt_ind).l			; song 1 back in its place (user 2026-11-13: the fights' other
	beq.b	.s				; song there, pfload.i mt_pick), the music stopped first (the
	movem.l	d0-d7/a0-a6,-(a7)		; title starts song 1 then: qol.i title_enter)
	jsr	(music_stop).l
	moveq	#0,d0
	jsr	(mt_put).l
	movem.l	(a7)+,d0-d7/a0-a6
.s:	tst.b	av_dirty
	beq.b	.r
	movem.l	d0-d7/a0-a6,-(a7)
	lea	(load_table).l,a0		; the title picture ($58000)
	ifnd	ST
	jsr	(load_pi1).l
	else					; (the ST: as it is, title_res.i ti_boot)
	jsr	(disk_load).l
	endc
	lea	(ti_file).l,a0			; its file (title_res.i: its top rows, plane 5, code)
	jsr	(disk_load).l
	lea	(D_001d84).l,a0			; the fx sheet with its mask ($4E000)
	jsr	(load_pi1_mask).l
	move.w	#-1,(slot_loaded).l
	sf	av_dirty
	jsr	(tl_soon).l			; (the menus' pictures back: the motor off now, tl_vbl.i)
	movem.l	(a7)+,d0-d7/a0-a6
.r:	rts

; slots.i pack_slots, before the slots: the first game since the attract packs the fx frames from the
; sheet (before slot 1's area covers it).
av_game:
	tst.b	av_dirty
	bne.b	.r
	bsr.b	fx_pack
	st	av_dirty
.r:	rts

; The fx frames (frames_fx: 4 balloons, the bottle's 2, KNOCKDOWN, GAME OVER, 4 the same) as blocks at
; FX_DIR: 4 planes then the mask, W words x the full height (fx_full: the banners' heights grow as they
; show, fx_draw), from their bottom lines as the sheet's table gives them. Frames with the same entry
; share a block.
fx_pack:
	movem.l	d0-d7/a0-a6,-(a7)
	move.l	#(187*40+240/8)<<16|1,(frames_fx+11*8).l	; (11: Maria's lips, build.py
	move.l	#9<<16,(frames_fx+11*8+4).l	; kiss_lips: x 240, bottom row 187, a word, 9 rows)
	move.l	#$1ce8<<16|CUE_SPLASH_W,d0	; (4, 5: the splash's cue, fx_cue.i; Franz's bottle
	move.l	d0,(frames_fx+4*8).l		; his props since: one entry, its block unused)
	move.l	d0,(frames_fx+5*8).l
	move.l	#CUE_SPLASH_H<<16,d0
	move.l	d0,(frames_fx+4*8+4).l
	move.l	d0,(frames_fx+5*8+4).l
	lea	(frames_fx).l,a2
	lea	(FX_DIR).l,a5
	lea	FX_FRAMES*4(a5),a6		; the blocks
	lea	fx_full(pc),a3
	moveq	#0,d7				; frame
.f:	move.w	d7,d0
	lsl.w	#3,d0
	lea	(a2,d0.w),a1			; its entry
	moveq	#0,d5				; an earlier one with the same bottom line and width
.dup:	cmp.w	d7,d5
	beq.b	.new
	move.w	d5,d0
	lsl.w	#3,d0
	move.l	(a2,d0.w),d1
	cmp.l	(a1),d1
	bne.b	.nx
	move.w	d5,d0
	lsl.w	#2,d0
	move.l	(a5,d0.w),d6
	bra.b	.set
.nx:	addq.w	#1,d5
	bra.b	.dup
.new:	move.l	a6,d6
	moveq	#0,d0				; its top line: the bottom line - (full height - 1) rows
	move.w	(a1),d0
	move.w	d7,d1
	add.w	d1,d1
	move.w	(a3,d1.w),d4			; d4: rows
	move.w	d4,d1
	subq.w	#1,d1
	mulu.w	#40,d1
	sub.l	d1,d0
	lea	(FX_SHEET).l,a0
	adda.l	d0,a0				; a0: top-left, plane 1
	move.w	2(a1),d3			; d3: words a row
	moveq	#5-1,d2				; 4 planes, then the mask
.pl:	movea.l	a0,a4
	move.w	d4,d1
	subq.w	#1,d1
.row:	movea.l	a4,a1
	move.w	d3,d0
	subq.w	#1,d0
.w:	move.w	(a1)+,(a6)+
	dbf	d0,.w
	lea	40(a4),a4
	dbf	d1,.row
	lea	$1f40(a0),a0			; the next plane (the mask: +$7D00, the 5th)
	dbf	d2,.pl
	move.w	d7,d0				; (a1: its entry again)
	lsl.w	#3,d0
	lea	(a2,d0.w),a1
.set:	move.w	d7,d0
	lsl.w	#2,d0
	move.l	d6,(a5,d0.w)
	addq.w	#1,d7
	cmp.w	#FX_FRAMES,d7
	bcs.w	.f
	move.l	#pop_small,8*4(a5)		; fx 8, 9: the block's pop (Tiertex's never drew them;
	move.l	#pop_large,9*4(a5)		; blocks.i bk_pop)
	move.l	#pop_bite,10*4(a5)		; fx 10: a latched bite's (shepski.i sh_bite)
	move.l	#cue_splash_g,4*4(a5)		; fx 4, 5: "SPLASH", slot 1's green, slot 2's blue
	move.l	#cue_splash_b,5*4(a5)		; (as BAM / ZAP: props.i fz_cue)
	movem.l	(a7)+,d0-d7/a0-a6
	rts
	endc
	ifne	RES_PART
	even
fx_full:	dc.w	15,14,14,14,CUE_SPLASH_H,CUE_SPLASH_H,24,24,15,15,15,9	; frames_fx's heights (the banners'
						; when shown; 4, 5: the splash's cue; 11: Maria's lips, fx_pack)

; pack.i draw_frame_new, an fx actor (a6, already raised for its stage), a5 = its entry (its height now:
; a banner shows from its bottom as it grows): from its block, as draw_frame_flip places it.
fx_draw:
	ifd	ANIM
	jsr	(cue_size).l			; (a hit cue at its blow's size, extra RAM: cue_size.i)
	bne.w	.r
	endc
	move.w	$4(a6),d0
	cmp.w	#FX_FRAMES,d0
	bcc.w	.r
	move.w	$4(a5),d2			; rows shown (none: nothing, as draw_frame_flip)
	beq.w	.r
	lsl.w	#2,d0
	lea	(FX_DIR).l,a1
	movea.l	(a1,d0.w),a1
	move.w	$4(a6),d0
	add.w	d0,d0
	move.w	fx_full(pc,d0.w),d3		; d3: its full height
	move.w	$2(a5),d1
	add.w	d1,d1				; 2W: a row
	move.w	d1,(src_stride).l
	move.w	d3,d0
	sub.w	d2,d0				; (its top rows not shown yet)
	mulu.w	d1,d0
	adda.l	d0,a1
	mulu.w	d3,d1
	move.l	d1,(src_plane).l
	lsl.l	#2,d1
	move.l	d1,(src_mask).l
	move.w	$2(a5),d0			; from here as draw_frame_flip
	lsl.w	#1,d0
	move.w	d0,$38(a6)
	move.w	$0(a6),d0
	lsl.w	#3,d0
	move.w	d0,(bob_x).l
	tst.w	$8(a6)
	beq.b	.y
	addi.w	#$10,(bob_x).l
	move.w	$2(a5),d0
	lsl.w	#4,d0
	sub.w	d0,(bob_x).l
.y:	cmpa.l	#D_002366,a6			; in the world, less the camera (wide.i), but the
	bne.b	.cam				; banners (6, 7: on the screen)
	cmpi.w	#6,$4(a6)
	beq.b	.ncam
	cmpi.w	#7,$4(a6)
	beq.b	.ncam
.cam:	move.w	(view_x).l,d0			; (the camera and the shake)
	sub.w	d0,(bob_x).l
	move.w	(view_y).l,d0
	neg.w	d0
	bra.b	.yy
.ncam:	moveq	#0,d0
.yy:	add.w	$2(a6),d0
	move.w	$6(a5),d1
	add.w	$4(a5),d1
	sub.w	d1,d0
	move.w	d0,(bob_y).l
	jmp	(bob_blit_packed).l
.r:	rts

av_dirty:	dc.b	0			; a game has used the title's and the fx sheet's place
	even
	include	"fx_pop.i"			; (chip RAM: the blitter draws them from here)
	endc
