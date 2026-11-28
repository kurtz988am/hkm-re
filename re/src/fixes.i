; fixes.i - routines for the timing and compatibility fixes (not in the ORIGINAL build).
; Assembled into the free gap between song 2 and song 3 (see hkm.s) and reached with
; jsr/jmp abs.l; the patched call sites keep their original sizes, so no address moves.

LINES_PER_DELAY	equ	18			; one unit of the old dbra delay on a 7.09 MHz 68000

; VBL: called from irq_level3 in place of its "clr.w ($414).l".
vbl_hook:
	clr.w	($414).l			; original: frame flag for swap_screens_wait_vbl
	addq.l	#1,vbl_count
	add.l	#313,line_base			; PAL frame (non-interlaced): 313 lines
	ifd	QOL
	bsr.w	fire_vbl			; qol.i: fire sampled every frame (no lost taps)
	endc
	ifd	CONTENT
	bsr.w	bio_vbl				; content.i: fire during a bio sheet load
	endc
	ifd	AV
	bsr.w	tl_vbl				; tl_vbl.i: the drive's motor stopped after 3 s idle
	bsr.w	sky_vbl				; sky.i: the sky's colours and clouds
	tst.b	(pf_on).l			; pfload.i: the pre-fight's talk while loading
	beq.b	.np
	jsr	(pf_vbl).l
.np:
	endc
	rts

; Start of swap_screens_wait_vbl, in place of its "move.w #1,($414).l".
; Waits until the frame being drawn can be shown N VBLs after the previous one, then arms
; the flag as the original did; the routine then swaps and waits for that VBL.
; N = frames_per_pass if set (fight loop), else the caller's entry in pace_table, else 1.
swap_pace:
	ifd	AV
	bsr.w	starter_swap			; (a round's starter first: starter.i)
	endc
	movem.l	d0-d1/a0,-(a7)
	ifd	PASSTIME
	jsr	(pass_time).l
	endc
	ifd	ANIM
	jsr	(sa_tick).l			; (stage_anim.i: the stage's animation, in the update's spare time)
	endc
	move.w	frames_per_pass(pc),d1
	ifd	AV
	tst.b	(sx_slow).l			; (a round's final fall in slow motion: sfxload.i)
	beq.b	.nsl
	mulu.w	#SX_SLOW,d1
.nsl:
	endc
	cmp.w	#1,d1
	bne.b	.got
	move.l	16(a7),d0			; return address of "bsr swap_screens_wait_vbl"
	lea	pace_table(pc),a0
.find:	tst.l	(a0)
	beq.b	.got				; not listed: 1
	cmp.l	(a0)+,d0
	beq.b	.hit
	addq.l	#2,a0
	bra.b	.find
.hit:	move.w	(a0),d1
	bne.b	.got
	move.w	($43a).l,d0			; high-score scroll offset
	bpl.b	.pos
	neg.w	d0
.pos:	lsr.w	#1,d0
	cmp.w	#19,d0
	bls.b	.in
	moveq	#19,d0
.in:	lea	hiscore_pace(pc),a0
	ifd	CONTENT
	lea	hiscore_pace_content(pc),a0	; content.i: the enhanced's pages draw more per step
	endc
	moveq	#0,d1
	move.b	(a0,d0.w),d1
.got:	subq.w	#1,d1
	ext.l	d1
.w:	move.l	vbl_count(pc),d0
	sub.l	last_swap(pc),d0
	cmp.l	d1,d0
	blt.b	.w
	move.w	sr,-(a7)
	or.w	#$0700,sr			; no VBL between reading the count and arming the flag
	move.w	#1,($414).l
	move.l	vbl_count(pc),d0
	addq.l	#1,d0
	move.l	d0,last_swap			; VBL at which this frame appears
	move.w	(a7)+,sr
	move.w	#1,frames_per_pass		; default: next VBL, as the original
	movem.l	(a7)+,d0-d1/a0
	rts

; delay: d0+1 units of LINES_PER_DELAY display lines (was a CPU-speed dbra loop).
; Like the original it returns with d0 = d1 = -1.
delay_lines:
	move.l	d2,-(a7)
	ifnd	ST
.o:	moveq	#LINES_PER_DELAY-1,d1
.l:	move.b	($dff006).l,d2
.w:	cmp.b	($dff006).l,d2
	beq.b	.w
	dbf	d1,.l
	dbf	d0,.o
	else					; (the ST: no beam to watch: the platform waits the lines, st_abi.i;
	addq.w	#1,d0				; d0 and d1 left as the loops leave them; the same 24 bytes)
	mulu.w	#LINES_PER_DELAY,d0
	subq.w	#1,d0
	jsr	(ST_WAIT).l
	moveq	#-1,d0
	moveq	#-1,d1
	dcb.w	3,$4e71
	endc
	move.l	(a7)+,d2
	rts

; Wait d0+1 display lines; keeps all registers. Used for the keyboard handshake and
; the music DMA restart, which were dbra 500 loops (about 11 lines on an A500).
wait_lines:
	movem.l	d0-d1,-(a7)
	ifnd	ST
.l:	move.b	($dff006).l,d1
.w:	cmp.b	($dff006).l,d1
	beq.b	.w
	dbf	d0,.l
	else					; (the ST; the same 18 bytes)
	jsr	(ST_WAIT).l
	dcb.w	6,$4e71
	endc
	movem.l	(a7)+,d0-d1
	rts

kbd_handshake_wait:				; keyboard ack: >= 85 us, original ~0.7 ms
	moveq	#2,d0				; 3 lines = 192 us
	bsr.b	wait_lines
	moveq	#-1,d0				; original left d0 = -1
	rts

; End of the round's banner loop ($B2A): it waited, without drawing, for the jingle to end (5 s
; and more when the loop ran faster than the A500's 3 frames a pass). Ne: one more pass.
banner_hold:
	tst.w	(music_playing).l
	beq.b	.r
	move.w	#1,(D_000a8c).l			; (ne)
.r:	rts

music_dma_wait:					; Paula needs DMA off for a few lines
	ifnd	ST
	moveq	#10,d0				; 11 lines, as on the A500
	bsr.b	wait_lines
	endc					; (the ST: no Paula to wait for)
	moveq	#-1,d0
	rts
	ifd	AV
; hkm.s music_row, in place of "move.w d0,($dff096).l" (DMA on for the channels restarted): then the lines
; Paula takes to latch each one's new start and length (its next DMA slot) before the repeat's writes that
; follow; the original's few instructions were time enough on a 68000, not on a fast CPU (user 2026-11-11: an
; A500 + 68EC020 at 28 MHz played noise in place of single notes: the repeat's start latched with the last
; note's length)
mt_dma_on:
	move.w	d0,(CHIPS+$96).l
	ifnd	ST
	move.l	d0,-(a7)
	moveq	#3,d0				; (4 lines: ProTracker waits about as long)
	bsr.b	wait_lines
	move.l	(a7)+,d0
	else					; (the ST: the notes started on the YM, atari/src/st_ym.i)
	jsr	(ST_DMA).l
	endc
	rts
	endc

						; (PASSTIME's pass_time: passtime.i, the content area)

vbl_count:	dc.l	0
line_base:	dc.l	0
last_swap:	dc.l	0
frames_per_pass: dc.w	1

; ---- Frame pacing per screen (moved from features.i) ---------------------------------------
; Swap pacing for screens whose per-frame CPU work makes them take several frames per step
; on a 68000 (and fewer on a faster CPU). Key: return address of the
; "bsr swap_screens_wait_vbl"; value: frames (A500, measured), 0 = high-score profile.
pace_table:
	dc.l	$000e76				; title picture shown after the copy
	dc.w	5
	dc.l	$000ffa				; high-score scroll step (L_000f5c)
	dc.w	0
	dc.l	0

; High-score scroll: A500 frames per step by |scroll offset ($43a)| / 2. The drawing cost
; grows with the number of visible lines, which gave the original its ease-in/out.
hiscore_pace:
	dc.b	6,6,6,6,6,5,5,5,4,4,4,4,3,3,3,2,2,2,2,2
	even

; Loops of "delay(5) + some work" (title wait, high-score pause): give each iteration a fixed
; A500 period in display lines instead, so the work's duration does not matter.
tick_title:					; title loop at $E7A: 500 iterations
	move.w	#115,d0
	bra.b	loop_tick
tick_hiscore:					; high-score pause at $1032
	ifd	QOL
	bsr.w	page_pause			; qol.i: debug code check (+ content: blink)
	endc
	move.w	#112,d0
loop_tick:
	movem.l	d1-d2,-(a7)
	ext.l	d0
	move.l	d0,d2				; period
	bsr.b	line_clock			; d1 = now
	move.l	d1,d0
	sub.l	tick_last(pc),d0
	cmp.l	#313*2,d0
	blt.b	.run
	move.l	d1,d0				; first tick, or after a long gap: from now
	bra.b	.t
.run:	move.l	tick_last(pc),d0		; loop running: keep the cadence
.t:	add.l	d2,d0				; target
.w:	cmp.l	d0,d1
	bge.b	.done
	bsr.b	line_clock
	bra.b	.w
.done:	move.l	d0,tick_last
	move.l	vbl_count(pc),d1		; the loop counts as display time: the next
	move.l	d1,last_swap			; swap waits its N frames from here, like the
	movem.l	(a7)+,d1-d2			; A500, which only starts drawing after the loop
	moveq	#-1,d0				; like delay
	rts

; d1 = display lines since boot (line_base, +313 per VBL, + current line).
line_clock:
	move.l	d0,-(a7)
.again:	move.l	line_base(pc),d1
	ifnd	ST
	move.w	($dff004).l,d0			; VPOSR bit 0 = line bit 8
	and.w	#1,d0
	lsl.w	#8,d0
	move.b	($dff006).l,d0			; VHPOSR high byte = line bits 7-0
	else					; (the ST: the frame's line as the platform tells it; the same 18 bytes)
	jsr	(ST_LINE).l
	dcb.w	6,$4e71
	endc
	cmp.l	line_base(pc),d1
	bne.b	.again				; a VBL came in between
	ext.l	d0
	add.l	d0,d1
	move.l	(a7)+,d0
	rts

tick_last:	dc.l	0


wait_vbl:
	ifd	ST
	jsr	(ST_SETTLE).l			; (the ST: its screen's copy of this one, now that it is drawn)
	endc
	move.l	d0,-(a7)
	move.l	vbl_count(pc),d0
.w:	cmp.l	vbl_count(pc),d0
	beq.b	.w
	move.l	(a7)+,d0
	rts


; ---- Transitions around the palette fade (L_001ca8), A500-measured -------------------------
; The fade starts by copying the front screen to the back with the CPU (about 1.7 frames on a
; 68000) and ends by clearing both screens (about 2.5 frames). A faster CPU skipped that time.

; Fade entry, in place of its "movea.l ($404).l,a0": its first swap comes 2 frames later.
fade_start:
	ifd	CONTENT
	tst.b	(start_view_on).l		; menu.i: the view kept through the load after
	beq.b	.fade				; START fades out first
	jsr	(start_view_out).l
.fade:
	endc
	move.w	#2,frames_per_pass
	ifd	ST				; (the ST: a fight's screens whole before the fade reads them, st_abi.i)
	jsr	(ST_WHOLE).l
	endc
	movea.l	($404).l,a0
	rts

	ifd	ST
; hkm.s's fight loop, its drawing (restore_background .. swap_screens_wait_vbl), on the ST: Turbo's ticks are the
; Amiga's (3 frames: 16.7 a second), the ST's pictures 4 frames at least (user 2026-11-19, "I would indeed like Turbo
; to be faster for real, on an ST"): a tick is drawn unless the frames gone by already owe another (st_acc: each
; picture adds the frames since the one before, at most its pace and a tick; each tick takes its 3); one not drawn
; does only what is the fight's of the drawing's work, once a tick on the Amiga: the camera (wide.i cam_update), a
; picture's swing or shout (sfxload.i sx_frames), the sparks' and the thrown object's timers (hkm.s L_00242e). The
; fight at the Amiga's speed, the pictures as often as they can be. The original timing (5 frames: the pace not
; raised, ai_tp clear, engine.i tick_pace) as it was.
st_tick:
	tst.b	(ai_tp).l
	beq.w	.d0
	move.w	(tm_frames).l,d0		; this tick's time (the Amiga's frames; the final fall's slow
	ifd	AV				; motion: SX_SLOW times them)
	tst.b	(sx_slow).l
	beq.b	.ns
	mulu.w	#SX_SLOW,d0
.ns:
	endc
	sub.w	d0,st_acc			; st_acc: the frames gone by that no tick has had yet
	cmp.w	st_acc(pc),d0
	bgt.b	.draw				; (another tick not owed yet: this one drawn)
	cmpi.b	#2,st_lo
	bcc.b	.draw				; (two undrawn ones in a row at most)
	addq.b	#1,st_lo
	movem.l	d0-d7/a0-a6,-(a7)
	jsr	(sx_frames).l
	tst.b	(stage_wide).l
	beq.b	.nc
	jsr	(cam_update).l
.nc:	lea	(D_0022c6).l,a6
	bsr.b	.tm
	lea	(D_002316).l,a6
	bsr.b	.tm
	lea	(D_002366).l,a6
	bsr.b	.tm
	movem.l	(a7)+,d0-d7/a0-a6
	rts
.tm:	tst.w	$6(a6)
	beq.b	.t0
	subq.w	#1,$6(a6)
.t0:	rts
.draw:	sf	st_lo
	move.w	d0,-(a7)
	bsr.b	.d1
	move.w	(a7)+,d1			; the frames since the last picture: to st_acc, at most a pace and
	move.w	(frames_per_pass).l,d0		; a tick more (a round's start, the pause, a knockdown's own loop:
	ifd	AV				; their frames not caught up)
	tst.b	(sx_slow).l
	beq.b	.nt
	mulu.w	#SX_SLOW,d0
.nt:
	endc
	cmpi.w	#4,d0				; (the pace: frames_per_pass is set again by swap_pace: 1 now)
	bcc.b	.p
	moveq	#4,d0
	ifd	AV
	tst.b	(sx_slow).l
	beq.b	.p
	moveq	#4*SX_SLOW,d0
	endc
.p:	add.w	d1,d0
	move.l	(vbl_count).l,d1
	sub.l	st_tv(pc),d1
	move.l	(vbl_count).l,st_tv
	cmp.l	d0,d1
	bls.b	.a
	move.l	d0,d1
.a:	add.w	d1,st_acc
	rts
.d0:	clr.w	st_acc				; (the original timing: every tick drawn)
.d1:	jsr	(restore_background).l
	jsr	(L_001a12).l
	jsr	(L_000cde).l
	jsr	(L_000cf4).l
	jsr	(L_00242e).l			; (Tiertex's F9 / F10 pause, L_000d0a, retired: hkm.s pause_view)
	jmp	(swap_screens_wait_vbl).l
st_tv:	dc.l	0				; (vbl_count at the last picture)
st_acc:	dc.w	0
st_lo:	dc.b	0
	even

; hkm.s L_001d52, a fade's end (the palette black): both of the game's screens cleared, and the ST's (st_abi.i
; ST_SCR) with them: else the page after it showed over what that screen still held of the last one, the rows
; the kernel's rolling copy had not reached yet (user 2026-11-18: "after a fight ends and right before the win
; quote screen, the ingame screen briefly appears in a red flash"; seen in Hatari: the fight's floor and score
; line under the win scene for 6 frames).
st_cls:
	move.l	a2,-(a7)
	movea.l	($404).l,a0
	movea.l	($408).l,a1
	lea	(ST_SCR).l,a2
	move.w	#$f9f,d7
.c:	clr.l	(a0)+
	clr.l	(a0)+
	clr.l	(a1)+
	clr.l	(a1)+
	clr.l	(a2)+
	clr.l	(a2)+
	dbf	d7,.c
	movea.l	(a7)+,a2
	rts
	endc

; L_000e40 (attract cycle: scores page after a fade), in place of "bsr L_0015ca / bra L_000f54":
; the page's first scroll step comes 5 frames after the fade's last swap, as on the A500.
scores_after_fade:
	move.w	#5,frames_per_pass
	jsr	(L_0015ca).l
	jmp	(L_000f54).l
