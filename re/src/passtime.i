; passtime.i - the pass timer (test builds, --define PASSTIME; out of fixes.i, 2026-11-09: no room left
; below $1DF20), in the content area.
	ifd	PASSTIME
; Test builds (--define PASSTIME): each fight pass's work in display lines, from the VBL its
; previous frame appeared at (the work starts then) to this swap: pt_max, pt_sum / pt_count, and
; pt_hist (passes by whole frames of work: 0, 1, ... 7+); pt_log: the last PT_LOG passes of 2-9 frames
; (lines.w, mirrors made.w, Kwon's frame.b and facing.b, the enemy's). Read with the debugger.
PT_LOG		equ	8			; (16 no longer fits the gap with pt_mhist)
pass_time:
	ifnd	AV
	move.w	($41a).l,d0			; a new fight pass?
	cmp.w	pt_last(pc),d0
	beq.w	.r
	move.w	d0,pt_last
	endc					; (the remaster: $41A still in a fight; every swap)
	move.l	d2,-(a7)
	move.l	vbl_count(pc),d0
	sub.l	last_swap(pc),d0
	mulu.w	#313,d0
	move.w	($dff004).l,d1			; + the line now
	andi.w	#1,d1
	lsl.w	#8,d1
	move.b	($dff006).l,d1
	add.l	d1,d0
	move.l	d0,d2				; (the lines)
	cmp.l	pt_max(pc),d0
	bls.b	.m
	move.l	d0,pt_max
.m:	add.l	d0,pt_sum
	addq.l	#1,pt_count
	divu.w	#313,d0
	cmp.w	#7,d0
	bls.b	.h
	moveq	#7,d0
.h:	move.w	d0,d1
	lsl.w	#2,d0
	lea	pt_hist(pc),a0
	addq.l	#1,(a0,d0.w)
	tst.w	pt_miss				; (and the passes that mirrored a picture, apart)
	beq.b	.nm
	lea	pt_mhist(pc),a0
	addq.l	#1,(a0,d0.w)
	moveq	#0,d1
	move.w	pt_miss(pc),d1
	add.l	d1,pt_mtot
.nm:
	cmp.l	#2*313,d2			; 2-9 frames: log it
	bcs.b	.nl
	cmp.l	#10*313,d2
	bcc.b	.nl
	move.w	pt_next(pc),d0
	lea	pt_log(pc),a0
	adda.w	d0,a0
	move.w	d2,(a0)+
	move.w	pt_miss(pc),(a0)+
	move.b	($2226+5).l,(a0)+
	move.b	($2226+9).l,(a0)+
	move.b	($2276+5).l,(a0)+
	move.b	($2276+9).l,(a0)+
	addq.w	#8,d0
	andi.w	#PT_LOG*8-1,d0
	move.w	d0,pt_next
.nl:	clr.w	pt_miss
	move.l	(a7)+,d2
.r:	rts

pt_max:		dc.l	0
pt_sum:		dc.l	0
pt_count:	dc.l	0
pt_hist:	dcb.l	8,0
pt_mhist:	dcb.l	8,0			; the passes that mirrored (pack.i mir_pick)
pt_mtot:	dc.l	0			; the mirrors made
pt_last:	dc.w	0
pt_miss:	dc.w	0
pt_next:	dc.w	0
pt_log:		dcb.b	PT_LOG*8,0
	endc
