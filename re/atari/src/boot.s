; boot.s - the Atari ST disk's boot sector (the conversion of the remaster; re/atari/build_st.py).
;
; TOS reads it (track 0, side 0, sector 1) and, its 256 words adding up to $1234, calls it in supervisor mode with
; the system running. It reads the kernel (KERNEL_SECTS sectors from the disk's second sector on, in the disk's
; own order: a track's side 0, then its side 1, then the next track) to KERNEL_AT with the XBIOS (Floprd), a
; track's side at a time, and jumps there. The kernel takes the machine over; nothing returns to TOS.
;
; A second run of sectors (K2_*), read after the first to where it ended, lets the kernel lie in two pieces of the
; disk. KERNEL_AT, KERNEL_SECTS, K_*, K2_*: from build_st.py (-D). The BPB says a plain 720 KB disk (80 tracks, 2 sides, 9 sectors),
; so that TOS takes its geometry as it is; no file system is on it.

	ifnd	SPT
SPT		equ	9
	endc

	org	0
boot:	bra.s	start
	dc.b	'HKM-ST'			; (the loader's name: 6 bytes)
	dc.b	0,0,0				; serial number
	dc.b	$00,$02				; bytes a sector (512, low byte first, as all here)
	dc.b	2				; sectors a cluster
	dc.b	1,0				; reserved sectors
	dc.b	2				; FATs
	dc.b	112,0				; root directory entries
	dc.b	(160*SPT)&255,(160*SPT)>>8	; sectors on the disk (1440 with 9 a side)
	dc.b	$f9				; media
	dc.b	5,0				; sectors a FAT
	dc.b	SPT,0				; sectors a track
	dc.b	2,0				; sides
	dc.b	0,0				; hidden sectors

	ifnd	K_TRACK				; (the kernel's first sector: the disk's second, unless told)
K_TRACK		equ	0
K_SIDE		equ	0
K_SECT		equ	2
	endc
	ifnd	K2_SECTS			; (a second run of its sectors, elsewhere on the disk: none unless told)
K2_SECTS	equ	0
K2_TRACK	equ	0
K2_SIDE		equ	0
K2_SECT		equ	1
	endc
start:	lea	(KERNEL_AT).l,a5
	move.w	#KERNEL_SECTS,d5		; sectors left
	moveq	#K_TRACK,d6			; track
	moveq	#K_SIDE,d7			; side
	moveq	#K_SECT,d4			; the first sector to read on this side (1: this one, on the first)
	bsr.s	run
	ifne	K2_SECTS
	move.w	#K2_SECTS,d5
	moveq	#K2_TRACK,d6
	moveq	#K2_SIDE,d7
	moveq	#K2_SECT,d4
	bsr.s	run
	endc
	jmp	(KERNEL_AT).l

; d5 sectors from track d6, side d7, sector d4 on, in the disk's order, to a5 (moved past them)
run:
.next:	moveq	#SPT+1,d3
	sub.w	d4,d3				; sectors to the side's end
	cmp.w	d5,d3
	bls.s	.read
	move.w	d5,d3
.read:	move.w	d3,-(sp)			; Floprd(buffer, 0, drive, sector, track, side, count)
	move.w	d7,-(sp)
	move.w	d6,-(sp)
	move.w	d4,-(sp)
	clr.w	-(sp)
	clr.l	-(sp)
	move.l	a5,-(sp)
	move.w	#8,-(sp)
	trap	#14
	lea	20(sp),sp
	tst.l	d0
	bne.s	.next				; an error (TOS tried again already): once more
	move.w	d3,d0
	mulu	#512,d0
	adda.l	d0,a5
	sub.w	d3,d5
	beq.s	.done
	moveq	#1,d4
	bchg	#0,d7				; the other side
	bne.s	.track				; (it was 1: side 0 of the next track)
	bra.s	.next
.track:	addq.w	#1,d6
	bra.s	.next
.done:	rts

	dcb.b	510-(*-boot),0
	dc.w	0				; (the checksum's word: build_st.py)
