; st_disk.i - the game's own floppy reader on the Atari ST (the Amiga's: trackload.i): sectors read through the
; DMA chip and the WD1772, TOS not needed (nor there, once the game runs).
;
; The disk's order (build_st.py): sector L (0 = the boot sector) is on track L / 18, side (L / 9) & 1, sector
; L % 9 + 1 of that side (9: FD_SPT, the game's disk 10). fd_read reads a run of them, a command a track's side.
;
; The registers: $FF8606 the DMA's mode (which register $FF8604 reaches: $80 the controller's command and
; status, $82 its track, $84 its sector, $86 its data, $90 the DMA's sector count), $FF8609 / B / D the DMA's
; address, the sound chip's port A (register 14) the side (bit 0, 1: side 0) and the drives (bits 1, 2, low:
; selected); the MFP's GPIP bit 5 goes low when a command is done.
; fd_ticks: the caller's frame counter (a long, counted by its VBL), for the time limits.

FD_MODE		equ	$ffff8606
FD_DATA		equ	$ffff8604
	ifnd	FD_SPT
FD_SPT		equ	9			; sectors a side (build_st.py: the game's disk 10)
	endc
FD_TRIES	equ	6
FD_LIMIT	equ	150			; frames a command may take (3 s: the motor's start and a long seek)

; fd_read: a0 = where to, d0 = the first sector (the disk's order), d1 = how many. Returns d0 = 0, or the
; controller's status of the run it gave up on (-1: no answer). a0 past what was read.
; A command a run: the sectors wanted on a track's side read by one multiple-sector read, the DMA's count the
; run's sectors; done when the DMA's address reaches the run's end (the controller stopped then: it would go on
; to the side's next sector). The controller and the DMA need nothing between two sectors: an interrupt there
; (the frame's, 20 ms apart as the sectors on a 10-sector side) no longer costs a turn of the disk (a sector a
; command did: Hatari, 2026-11-19: 25 of 210 sectors missed, 5 s of a fight's 16 s of reading).
fd_read:
	addq.l	#1,(fd_count).l			; (reads counted: a 1040's picture cache emptied by one, st_xram.s)
	movem.l	d1-d7/a1-a2,-(sp)
	move.w	d0,d6				; d6: the sector
	move.w	d1,d7				; d7: left
	st	(fd_busy).l
.next:	moveq	#FD_TRIES-1,d5
.again:	moveq	#0,d0
	move.w	d6,d0
	divu	#FD_SPT,d0			; d0: side + 2 x track, its remainder the sector - 1
	move.l	d0,d3
	swap	d3
	addq.w	#1,d3				; d3: the sector on its side
	moveq	#FD_SPT+1,d2
	sub.w	d3,d2				; d2: the run, to the side's end or what is left
	cmp.w	d7,d2
	bls.s	.side
	move.w	d7,d2
.side:	move.w	d0,d4
	lsr.w	#1,d4				; d4: the track
	andi.w	#1,d0				; the side
	bsr.w	fd_select
	cmp.w	(fd_track).l,d4
	beq.s	.there
	tst.w	(fd_track).l
	bpl.s	.seek
	bsr.w	fd_home				; (the head's place not known: to track 0 first)
	bne.w	.fail
.seek:	move.w	#$86,(FD_MODE).w		; the track wanted, in the data register
	bsr.w	fd_dly
	move.w	d4,(FD_DATA).w
	bsr.w	fd_dly
	move.w	#$80,(FD_MODE).w
	bsr.w	fd_dly
	move.w	#$13,(FD_DATA).w		; seek, 3 ms a step
	bsr.w	fd_done
	bmi.w	.fail
	move.w	d4,(fd_track).l
.there:	move.l	a0,d0				; the DMA's address: low, middle, high
	move.b	d0,($ffff860d).w
	lsr.l	#8,d0
	move.b	d0,($ffff860b).w
	lsr.l	#8,d0
	move.b	d0,($ffff8609).w
	move.w	#$90,(FD_MODE).w		; the DMA cleared (its direction there and back), the run's sectors
	move.w	#$190,(FD_MODE).w
	move.w	#$90,(FD_MODE).w
	bsr.w	fd_dly
	move.w	d2,(FD_DATA).w
	bsr.w	fd_dly
	move.w	#$84,(FD_MODE).w
	bsr.w	fd_dly
	move.w	d3,(FD_DATA).w
	bsr.w	fd_dly
	move.w	#$80,(FD_MODE).w
	bsr.w	fd_dly
	move.w	#$90,(FD_DATA).w		; read sectors, from d3 on
	move.w	d2,d0
	mulu	#512,d0
	movea.l	a0,a2
	adda.l	d0,a2				; a2: the run's end
	bsr.w	fd_dly
	movea.l	(fd_ticks).l,a1
	move.l	(a1),d1
	addi.l	#FD_LIMIT,d1
.w:	btst	#5,($fffffa01).w
	beq.s	.ended				; the command ended before the run's end: an error
	bsr.w	fd_dma
	cmp.l	a2,d0
	bcc.s	.got
	cmp.l	(a1),d1
	bne.s	.w
	bsr.w	fd_stop				; no answer
	moveq	#-1,d0
	bra.s	.fail
.got:	moveq	#8-1,d0				; the run's last sector's CRC (2 bytes, 64 us, after the DMA's last
.crc:	bsr.w	fd_dly				; 16): wrong, the command ends; right, it goes on
	dbf	d0,.crc
	btst	#5,($fffffa01).w
	beq.s	.ended
	bsr.w	fd_stop
	move.w	(FD_MODE).w,d0			; the DMA's own status
	btst	#0,d0
	beq.s	.fail
	movea.l	a2,a0
	add.w	d2,d6
	sub.w	d2,d7
	bne.w	.next
	moveq	#0,d0
.out:	sf	(fd_busy).l
	movem.l	(sp)+,d1-d7/a1-a2
	tst.l	d0
	rts
.ended:	move.w	#$80,(FD_MODE).w		; (its status read: the interrupt line let go)
	bsr.w	fd_dly
	moveq	#0,d0
	move.w	(FD_DATA).w,d0
	andi.w	#$ff,d0
	bne.s	.fail
	moveq	#$10,d0				; (none said: not found)
.fail:	move.w	d0,d2
	move.w	#-1,(fd_track).l		; (the head found again next time)
	dbf	d5,.again
	moveq	#-1,d0
	move.w	d2,d0
	bra.s	.out

; fd_dma: d0 = the DMA's address now (high byte read first: never past where it is)
fd_dma:	moveq	#0,d0
	move.b	($ffff8609).w,d0
	lsl.w	#8,d0
	move.b	($ffff860b).w,d0
	lsl.l	#8,d0
	move.b	($ffff860d).w,d0
	rts

; fd_stop: the command under way stopped (force interrupt, none raised), its status read
fd_stop:
	move.w	#$80,(FD_MODE).w
	bsr.w	fd_dly
	move.w	#$d0,(FD_DATA).w
	bsr.w	fd_dly
	bsr.w	fd_dly
	move.w	(FD_DATA).w,d0
	rts

; fd_home: the head to track 0. Returns Z set if done.
fd_home:
	move.w	#$80,(FD_MODE).w
	bsr.w	fd_dly
	move.w	#$03,(FD_DATA).w		; restore, 3 ms a step
	bsr.w	fd_done
	bmi.s	.r
	clr.w	(fd_track).l
	moveq	#0,d0
.r:	rts

; fd_done: waits for the command given. Returns d0 = the controller's status (N clear), or -1 (N set) if it has
; not answered in FD_LIMIT frames (the command then stopped).
fd_done:
	move.l	a1,-(sp)
	move.l	d1,-(sp)
	bsr.w	fd_dly
	movea.l	(fd_ticks).l,a1
	move.l	(a1),d1
	addi.l	#FD_LIMIT,d1
.w:	btst	#5,($fffffa01).w
	beq.s	.done
	cmp.l	(a1),d1
	bne.s	.w
	move.w	#$80,(FD_MODE).w		; no answer: the command stopped
	bsr.w	fd_dly
	move.w	#$d0,(FD_DATA).w
	bsr.w	fd_dly
	move.l	(sp)+,d1
	movea.l	(sp)+,a1
	moveq	#-1,d0
	rts
.done:	move.w	#$80,(FD_MODE).w
	bsr.w	fd_dly
	moveq	#0,d0
	move.w	(FD_DATA).w,d0
	andi.w	#$ff,d0
	move.l	(sp)+,d1
	movea.l	(sp)+,a1
	tst.l	d0
	rts

; fd_select: drive A, side d0 (0, 1).
fd_select:
	move.w	sr,-(sp)
	move.w	#$2700,sr
	move.l	d1,-(sp)
	move.b	#14,($ffff8800).w
	move.b	($ffff8800).w,d1
	andi.b	#$f8,d1
	ori.b	#4,d1				; drive B not selected, drive A selected (bit 1 low)
	tst.w	d0
	bne.s	.s1
	ori.b	#1,d1				; side 0: bit 0 high
.s1:	move.b	d1,($ffff8802).w
	move.l	(sp)+,d1
	move.w	(sp)+,sr
	rts

; fd_vbl: from the VBL: the drive deselected once its motor has stopped (the controller stops it by itself, 2 s
; after its last command; a drive left selected keeps its light on, one deselected too soon its motor running).
fd_vbl:
	tst.b	(fd_busy).l
	bne.s	.r
	move.b	#14,($ffff8800).w
	move.b	($ffff8800).w,d0
	btst	#1,d0
	bne.s	.r				; none selected
	move.w	#$80,(FD_MODE).w
	move.w	(FD_DATA).w,d1
	btst	#7,d1
	bne.s	.r				; the motor still on
	ori.b	#6,d0
	move.b	d0,($ffff8802).w
.r:	rts

; a pause between two accesses to the controller (it is slower than the processor)
fd_dly:	move.w	d0,-(sp)
	moveq	#12,d0
.l:	dbf	d0,.l
	move.w	(sp)+,d0
	rts

fd_ticks:	dc.l	0			; the caller's frame counter's address
fd_count:	dc.l	0			; reads begun
fd_track:	dc.w	-1			; the track the head is on (-1: not known)
fd_busy:	dc.b	0			; a read under way (fd_vbl keeps off the controller)
		even
