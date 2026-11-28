; loader.s - the ST's second stage (re/atari/build_st.py --game; user 2026-11-18, "on with your plan": the game on
; a 520). The boot sector reads it to LOADER_AT through TOS (boot.s) and jumps to it. It takes the machine as far
; as reading the disk needs (TOS no longer: no interrupt but its own frame's), reads the game's image as the
; build made it (IMAGE_SECT, IMAGE_SECTS: packed) to PACKED_AT and unpacks it to $800 (the Amiga's bootblock's
; loop: boot.s, dz.i dz_out) and jumps to the kernel (boot2.s), packed in the image at its room (ST_BASE: src/samples.i;
; build_st.py puts it there): the kernel takes the machine over properly and starts the game.
; LOADER_AT: TOS's screen at $78000 above it while TOS reads it, the packed image read to just below it. A read that fails: the
; border red, the machine stopped (the kernel's "started" never set: atari/emu/game_run.py says so).

GAME		equ	$800
LSCREEN		equ	$78000				; (the logo's screen: TOS's own on a 520, free on any)

	org	LOADER_AT
main:	move.w	#$2700,sr
	lea	(stack).l,sp
	lea	($fffffa00).w,a0		; the MFP: no interrupt enabled, none masked in
	moveq	#0,d0
	move.b	d0,$07(a0)
	move.b	d0,$09(a0)
	move.b	d0,$13(a0)
	move.b	d0,$15(a0)
	lea	vbl(pc),a0
	move.l	a0,($70).w
	lea	hbl(pc),a0
	move.l	a0,($68).w
	move.l	#ticks,(fd_ticks).l
	lea	(LSCREEN).l,a1			; Tiertex's logo (st_logo.i) up at once
	move.w	#32000/4-1,d0
.cl:	clr.l	(a1)+
	dbf	d0,.cl
	lea	(LSCREEN).l,a1
	bsr.w	logo_draw
	bsr.w	logo_pal
	move.b	#LSCREEN>>16,($ffff8201).w
	move.b	#(LSCREEN>>8)&255,($ffff8203).w
	move.b	#2,($ffff820a).w		; 50 Hz, low resolution
	clr.b	($ffff8260).w
	move.w	#$2300,sr
	lea	(PACKED_AT).l,a0		; the image as the disk has it: packed (content/dz.py)
	move.w	#IMAGE_SECT,d0
	move.w	#IMAGE_SECTS,d1
	bsr.w	fd_read
	bne.w	bad
	lea	(PACKED_AT).l,a0		; unpacked to $800
	lea	(GAME).l,a1
	lea	(GAME+IMAGE_ULEN).l,a2
.seq:	moveq	#0,d0				; a token: literals (high nibble), match - 3 (low)
	move.b	(a0)+,d0
	move.w	d0,d1
	lsr.w	#4,d0
	beq.s	.m
	cmpi.w	#15,d0
	bne.s	.lc
	bsr.s	.more
.lc:	subq.w	#1,d0
.l:	move.b	(a0)+,(a1)+
	dbf	d0,.l
.m:	cmpa.l	a2,a1
	bcc.s	.go
	moveq	#0,d2				; the match: 2 bytes back, its length
	move.b	(a0)+,d2
	lsl.w	#8,d2
	move.b	(a0)+,d2
	movea.l	a1,a3
	suba.l	d2,a3
	andi.w	#15,d1
	move.w	d1,d0
	cmpi.w	#15,d0
	bne.s	.mc
	bsr.s	.more
.mc:	addq.w	#3-1,d0
.c:	move.b	(a3)+,(a1)+
	dbf	d0,.c
	bra.s	.seq
.more:	moveq	#0,d2
.mb:	move.b	(a0)+,d2
	add.w	d2,d0
	cmpi.b	#255,d2
	beq.s	.mb
	rts
.go:	move.w	#$2700,sr			; the kernel (the drive's motor left to its fd_vbl)
	jmp	(ST_BASE).l
bad:	move.w	#$700,($ffff8240).w
.h:	bra.s	.h

vbl:	addq.l	#1,(ticks).l
	movem.l	d0-d1/a0-a1,-(sp)
	bsr.w	fd_vbl
	movem.l	(sp)+,d0-d1/a0-a1
hbl:	rte

	include	"st_disk.i"
	include	"st_logo.i"

ticks:		dc.l	0
		ds.b	512
stack:
