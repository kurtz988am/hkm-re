; trackload.i - AmigaDOS-format MFM track loader for Human Killing Machine.
; Replaces Tiertex's custom-format loader at disk_load ($3E44), same interface:
;
;   in:  a0 -> { dest.l, length.l, track.w }
;        track is in Tiertex units: the data starts at disk byte offset track * $1800
;        (the ADF keeps Tiertex's layout, original track N at byte N * $1800).
;   out: all registers preserved. dest must be even.
;
; Reads whole standard tracks (11 sectors of 512 bytes) by DMA, checks header and
; data checksums, retries, and recalibrates the head after repeated failures.
; Delays are counted in display lines (64 us each), so they do not depend on CPU speed.

TL_MFMBUF	equ	$22ae0			; free RAM between game image and enemy sheet
TL_MFMWORDS	equ	$1900			; 12800 bytes: 11 sectors (11968) from any sync
TL_SECBUF	equ	TL_MFMBUF+TL_MFMWORDS*2	; 512-byte buffer for a partial last sector
TL_TRKSIZE	equ	11*512
TL_CIAAPRA	equ	$bfe001			; bit 5 /RDY, bit 4 /TRK0
TL_CIABPRB	equ	$bfd100			; 7 /MTR, 3 /SEL0, 2 /SIDE, 1 DIR, 0 /STEP

	ifd	AV
; a0 -> { dest.l, length.l, disk byte offset.l (sector aligned) }: as disk_load (the remaster: a
; fighter's new frames in its sheet's slot on the disk, pack.i).
disk_load_at:
	movem.l	d0-d7/a0-a6,-(a7)
	movea.l	(a0)+,a2
	move.l	(a0)+,d7
	move.l	(a0),d6
	bra.b	disk_load_go
	endc
disk_load:
	movem.l	d0-d7/a0-a6,-(a7)
	movea.l	(a0)+,a2			; dest
	move.l	(a0)+,d7			; bytes left
	moveq	#0,d6
	move.w	(a0),d6
	mulu.w	#$1800,d6			; disk byte offset (sector aligned)
disk_load_go:
	ifd	AV
	jsr	(cache_in).l			; the remaster: kept in the extra RAM (cache.i): done;
	bne.w	tl_kept				; else dz_in: a packed file's bytes (dz.i)
	endc
	ifd	ST				; (the ST: its own reader, st_abi.i; the controller runs the motor)
	clr.l	(mir_key).l			; (pack.i mir_pick's flipped picture: gone, as tl_dma_read says on
						; the Amiga: the inflater's tables go where it lies, dz.i. Kept past
						; a load, the win scene drew slot 2's from them: user 2026-11-18, a
						; gauntlet as Merkeva, Shepski's and Helga's lying pictures)
	jsr	(ST_READ).l
	else
	lea	$dff000,a6
	lea	TL_CIABPRB,a5
	lea	TL_CIAAPRA,a4
	bsr	tl_motor_on
.next:	tst.l	d7
	ble.b	.done
	move.l	d6,d0
	divu.w	#TL_TRKSIZE,d0			; d0.w = track, high word = offset in track
	move.l	d0,d1
	swap	d1
	lsr.w	#8,d1
	lsr.w	#1,d1				; d1 = first sector on this track
	moveq	#11,d2
	sub.w	d1,d2				; sectors left on this track
	move.l	d7,d3
	add.l	#511,d3
	lsr.l	#8,d3
	lsr.l	#1,d3				; sectors still wanted
	cmp.l	d2,d3
	bge.b	.n
	move.l	d3,d2
.n:	bsr	tl_read_sectors
	move.l	d2,d3
	lsl.l	#8,d3
	add.l	d3,d3				; bytes consumed
	add.l	d3,d6
	adda.l	d3,a2
	sub.l	d3,d7
	bra.b	.next
.done:	bsr	tl_motor_off
	endc
	ifd	AV
	jsr	(dz_out).l			; (unpacked in place)
	jsr	(cache_out).l			; (kept, if there is extra RAM)
tl_kept:
	endc
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; Read sectors d1 .. d1+d2-1 of track d0 to a2; d7 = bytes wanted from sector d1 on.
tl_read_sectors:
	movem.l	d0-d7/a2,-(a7)
	move.w	d0,tl_track
	or.w	#$ff00,d0
	move.w	d0,tl_hdrtrk			; expected header: format $FF, track
	move.w	d1,tl_first
	move.l	a2,tl_dest
	move.l	d7,tl_remain
	moveq	#0,d5				; mask of wanted sectors
	subq.w	#1,d2
.m:	bset	d1,d5
	addq.w	#1,d1
	dbf	d2,.m
	moveq	#0,d4				; failed attempts
.retry:	move.w	tl_track(pc),d0
	bsr	tl_seek
	bsr	tl_dma_read
	bne.b	.fail
	bsr	tl_decode			; clears the bits of sectors it got
	tst.l	d5
	beq.b	.ok
.fail:	addq.w	#1,d4
	cmp.w	#4,d4
	bne.b	.r2
	move.w	#-1,tl_cyl			; recalibrate on the next seek
.r2:	cmp.w	#16,d4
	bcs.b	.retry
	move.w	#$f00,$180(a6)			; persistent error: red background, keep trying
	moveq	#0,d4
	bra.b	.retry
.ok:	movem.l	(a7)+,d0-d7/a2
	rts

; Scan the MFM buffer for sectors; decode the wanted ones (mask in d5).
tl_decode:
	move.l	#$55555555,d6
	lea	TL_MFMBUF,a0
	bsr	tl_sector			; DMA may have synced on the second $4489
	lea	TL_MFMBUF+TL_MFMWORDS*2-1080,a1	; last position a whole sector fits
.scan:	cmpa.l	a1,a0
	bhi.b	.end
	cmpi.w	#$4489,(a0)+
	bne.b	.scan
.sync:	cmpi.w	#$4489,(a0)
	bne.b	.sec
	addq.l	#2,a0
	bra.b	.sync
.sec:	bsr	tl_sector
	bra.b	.scan				; $4489 cannot occur inside valid MFM data
.end:	rts

; a0 -> sector info (odd/even longs) right after the sync words.
tl_sector:
	movem.l	d0-d4/a0-a3,-(a7)
	move.l	(a0),d0
	move.l	4(a0),d1
	and.l	d6,d0
	and.l	d6,d1
	add.l	d0,d0
	or.l	d1,d0				; d0 = $FF tt ss gg
	moveq	#9,d2				; header checksum: info + label longs
	moveq	#0,d1
	movea.l	a0,a1
.h:	move.l	(a1)+,d3
	eor.l	d3,d1
	dbf	d2,.h
	and.l	d6,d1
	move.l	40(a0),d2
	move.l	44(a0),d3
	and.l	d6,d2
	and.l	d6,d3
	add.l	d2,d2
	or.l	d3,d2
	cmp.l	d1,d2
	bne.w	.bad
	move.l	d0,d1
	swap	d1
	cmp.w	tl_hdrtrk(pc),d1
	bne.w	.bad
	lsr.w	#8,d0				; sector number
	cmp.w	#11,d0
	bcc.w	.bad
	btst	d0,d5
	beq.w	.bad				; not wanted, or already done
	move.l	48(a0),d2			; data checksum
	move.l	52(a0),d3
	and.l	d6,d2
	and.l	d6,d3
	add.l	d2,d2
	or.l	d3,d2
	lea	56(a0),a1
	move.w	#255,d4
	moveq	#0,d1
.d:	move.l	(a1)+,d3
	eor.l	d3,d1
	dbf	d4,.d
	and.l	d6,d1
	cmp.l	d1,d2
	bne.w	.bad
	move.w	d0,d1
	sub.w	tl_first(pc),d1
	mulu.w	#512,d1				; offset of this sector in the request
	move.l	tl_remain(pc),d2
	sub.l	d1,d2				; bytes wanted from this sector on
	movea.l	tl_dest(pc),a2
	adda.l	d1,a2
	lea	56(a0),a1			; odd bits
	lea	512(a1),a3			; even bits
	cmp.l	#512,d2
	blt.b	.part
	bsr	tl_decode512
	bra.b	.got
.part:	move.l	a2,-(a7)
	lea	TL_SECBUF,a2
	bsr	tl_decode512
	movea.l	(a7)+,a2
	lea	TL_SECBUF,a1
	subq.w	#1,d2
.c:	move.b	(a1)+,(a2)+
	dbf	d2,.c
.got:	bclr	d0,d5
.bad:	movem.l	(a7)+,d0-d4/a0-a3
	rts

tl_decode512:
	move.w	#127,d4
.l:	move.l	(a1)+,d1
	move.l	(a3)+,d3
	and.l	d6,d1
	and.l	d6,d3
	add.l	d1,d1
	or.l	d3,d1
	move.l	d1,(a2)+
	dbf	d4,.l
	rts

; Seek to track d0 (cylinder d0/2, side d0&1).
tl_seek:
	movem.l	d0-d3,-(a7)
	move.w	d0,d2
	lsr.w	#1,d2				; target cylinder
	btst	#0,d0
	beq.b	.s0
	bclr	#2,(a5)				; /SIDE low = upper head (side 1)
	bra.b	.s1
.s0:	bset	#2,(a5)
.s1:	move.w	tl_cyl(pc),d1
	bpl.b	.known
	bset	#1,(a5)				; DIR = out
	move.w	#90,d3
.cal:	btst	#4,(a4)				; /TRK0 low = at cylinder 0
	beq.b	.at0
	bsr	tl_step
	dbf	d3,.cal
.at0:	moveq	#0,d1
.known:	cmp.w	d1,d2
	beq.b	.there
	blt.b	.out
	bclr	#1,(a5)				; DIR = in
	moveq	#1,d3
	bra.b	.st
.out:	bset	#1,(a5)
	moveq	#-1,d3
.st:	bsr	tl_step
	add.w	d3,d1
	cmp.w	d1,d2
	bne.b	.st
	move.w	#280,d0				; head settle, 18 ms
	bsr	tl_wait
.there:	move.w	d1,tl_cyl
	moveq	#2,d0				; side select settle
	bsr	tl_wait
	movem.l	(a7)+,d0-d3
	rts

tl_step:
	move.w	d0,-(a7)
	bclr	#0,(a5)				; /STEP pulse
	bset	#0,(a5)
	moveq	#47,d0				; 3 ms between steps
	bsr	tl_wait
	move.w	(a7)+,d0
	rts

; Wait d0.w + 1 display lines.
tl_wait:
	movem.l	d0-d1,-(a7)
.l:	move.b	6(a6),d1
.w:	cmp.b	6(a6),d1
	beq.b	.w
	dbf	d0,.l
	movem.l	(a7)+,d0-d1
	rts

tl_motor_on:
	ifd	AV
	clr.w	(tl_idle).l			; (its countdown stopped: tl_vbl.i; still spinning from
	tst.b	tl_spin				; a load before: no spin-up, no wait for /RDY)
	bne.b	.ok
	endc
	move.b	#$ff,(a5)			; all drives deselected
	bclr	#7,(a5)				; /MTR low
	bclr	#3,(a5)				; select DF0: latches motor on
	move.w	#7800,d0			; wait /RDY, at most 0.5 s
.r:	btst	#5,(a4)
	beq.b	.ok
	move.w	d0,-(a7)
	moveq	#0,d0
	bsr	tl_wait
	move.w	(a7)+,d0
	dbf	d0,.r
.ok:	rts

tl_motor_off:
	ifd	ST				; (the ST: the controller's own)
	rts
	endc
	ifd	AV
	move.w	#TL_IDLE,(tl_idle).l		; the motor kept on: stopped by the VBL after TL_IDLE frames
	st	tl_spin				; without a load (tl_vbl.i; user 2026-11-16, "the motor-on
	rts					; loads"; a preload's alone before, tl_keep)
	endc
tl_stop:
	ifd	ST				; (the ST: the controller's own)
	rts
	endc
	bset	#3,(a5)				; deselect
	bset	#7,(a5)				; /MTR high
	bclr	#3,(a5)				; select: latches motor off
	bset	#3,(a5)				; deselect
	rts

	ifd	AV
tl_keep:	dc.b	0			; ne: the motor not stopped after a load (preload.i)
tl_spin:	dc.b	0			; ne: so left on
	even
	endc

; Read TL_MFMWORDS words from the current track. Z set on success.
tl_dma_read:
	ifd	AV
	clr.l	(mir_key).l			; (pack.i mir_pick: its mirror overwritten)
	endc
	move.w	#$4000,$24(a6)			; DSKLEN: stop
	move.w	#$0002,$9c(a6)			; clear DSKBLK
	move.w	#$7f00,$9e(a6)			; ADKCON
	move.w	#$9500,$9e(a6)			; MFM precomp, word sync, 2 us cells
	move.w	#$4489,$7e(a6)			; DSKSYNC
	move.l	#TL_MFMBUF,$20(a6)		; DSKPT
	move.w	#$8210,$96(a6)			; DMA: master + disk
	move.w	#$8000+TL_MFMWORDS,$24(a6)
	move.w	#$8000+TL_MFMWORDS,$24(a6)
	move.w	#20000,d0			; timeout ~1.3 s
.w:	btst	#1,$1f(a6)			; INTREQR: DSKBLK
	bne.b	.ok
	move.w	d0,-(a7)
	moveq	#0,d0
	bsr	tl_wait
	move.w	(a7)+,d0
	dbf	d0,.w
	move.w	#$4000,$24(a6)
	moveq	#-1,d0				; Z clear: timeout
	rts
.ok:	move.w	#$4000,$24(a6)
	move.w	#$0002,$9c(a6)
	moveq	#0,d0				; Z set
	rts

tl_cyl:		dc.w	-1			; head position, -1 = unknown
tl_track:	dc.w	0
tl_hdrtrk:	dc.w	0
tl_first:	dc.w	0
tl_dest:	dc.l	0
tl_remain:	dc.l	0
