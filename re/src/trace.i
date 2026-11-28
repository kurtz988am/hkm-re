; trace.i - fight trace recorder (TRACE test builds of the fixed disk: build.py --profile fixed
; --define TRACE). Each fight pass, after both fighters' inputs are decided (Kwon's joystick
; through L_002eba, the enemy's AI L_003a26) and before the update (L_002f92), one record goes
; to the extra RAM the bootblock found ($F0 address, $F4 size; no trace without it). The
; reference for the move-set engine (docs/moveset_design.md, migration step 1).
; Record (TRACE_REC bytes): pass ($41A), raw input ($400), random seed ($460), $45E (side),
; $434 / $436 (knockdowns left), $46E (Kwon's hit cooldown), $448 (draw order), $466, enemy
; ($42E), level ($416), Kwon's structure ($50 bytes), the enemy's ($50), and x, y, frame, timer of
; the three effect actors (sparks, knockdown text).
TRACE_REC	equ	208
; REPLAY builds (build.py --replay TRACE): instead of the joystick and the AI, each pass takes the
; inputs recorded in a trace (Kwon's input and hold count, the enemy's input, the seed, the thrown
; object: 16 bytes a pass), which build.py writes at REPLAY_OFS on the disk; the first pass loads
; them into the end of the extra RAM. The states are recorded as usual: run the same inputs
; through the models (model/moveset.py) to check the engine. TICKS builds: a record a tick; a
; timer of $FFFF: the seed and the thrown object left alone (ticks within an old pass).
REPLAY_REC	equ	16
REPLAY_ROOM	equ	64*1024

	ifnd	AV
; In place of "move.w ($400).l,$6(a6) / bsr.w L_002eba / bsr.w L_003a26" (a6 = Kwon).
trace_inputs:
	ifnd	REPLAY
	move.w	($400).l,$6(a6)			; the replaced instructions
	jsr	(L_002eba).l
	jsr	(L_003a26).l
	else
	bsr.w	replay_inputs
	endc
	movem.l	d0/a0-a2,-(a7)
	move.l	trace_ptr(pc),d0
	bne.b	.go
	move.l	($f4).w,d0			; first pass: the buffer
	beq.w	.r
	move.l	($f0).w,d0
	move.l	d0,trace_ptr
	add.l	($f4).w,d0
	ifd	REPLAY
	sub.l	#REPLAY_ROOM,d0			; (the replay's inputs at the end)
	endc
	sub.l	#TRACE_REC,d0
	move.l	d0,trace_end
	move.l	trace_ptr(pc),d0
.go:	cmp.l	trace_end(pc),d0		; full: stop
	bhi.b	.r
	movea.l	d0,a0
	move.w	($41a).l,(a0)+
	move.w	($400).l,(a0)+
	move.w	($460).l,(a0)+
	move.w	($45e).l,(a0)+
	move.w	($434).l,(a0)+
	move.w	($436).l,(a0)+
	move.w	($46e).l,(a0)+
	move.w	($448).l,(a0)+
	move.w	($466).l,(a0)+
	move.w	($42e).l,(a0)+
	move.w	($416).l,(a0)+
	lea	(D_002226).l,a1			; Kwon and the enemy: $A0 bytes
	moveq	#$a0/4-1,d0
.f:	move.l	(a1)+,(a0)+
	dbf	d0,.f
	lea	(D_0022c6).l,a1			; the three effect actors: x, y, frame, timer
	moveq	#3-1,d0
.x:	move.l	(a1),(a0)+
	move.l	4(a1),(a0)+
	lea	$50(a1),a1
	dbf	d0,.x
	clr.w	(a0)+				; (pad)
	move.l	a0,trace_ptr
	addq.l	#1,trace_count
.r:	movem.l	(a7)+,d0/a0-a2
	rts

	ifd	REPLAY
replay_inputs:
	movem.l	d0/a0-a1/a5-a6,-(a7)
	move.l	replay_ptr(pc),d0
	bne.b	.go
	move.l	($f4).w,d0			; first pass: load the inputs into the extra RAM's end
	beq.b	.r
	move.l	($f0).w,d0
	add.l	($f4).w,d0
	sub.l	#REPLAY_ROOM,d0
	move.l	d0,replay_ptr
	lea	replay_entry(pc),a0
	move.l	d0,(a0)
	jsr	(disk_load_a6).l
	movea.l	replay_ptr(pc),a0
	move.w	(a0)+,replay_left		; the file: count.w, then the records
	move.l	a0,replay_ptr
	move.l	a0,d0
.go:	tst.w	replay_left
	beq.b	.r				; all played: inputs stay 0
	subq.w	#1,replay_left
	movea.l	d0,a0
	lea	(D_002226).l,a1
	move.w	(a0)+,$6(a1)			; Kwon's input
	move.w	(a0)+,$a(a1)			; its hold count
	move.w	(a0)+,($2276+6).l		; the enemy's input
	cmpi.w	#$ffff,8(a0)			; (within an old pass: the rest left alone)
	beq.b	.keep
	move.w	(a0)+,($460).l			; the seed
	lea	(D_002366).l,a1			; the thrown object: x, y, frame, timer
	move.l	(a0)+,(a1)
	move.l	(a0)+,4(a1)
	bra.b	.next
.keep:	lea	10(a0),a0
.next:	move.l	a0,replay_ptr
.r:	movem.l	(a7)+,d0/a0-a1/a5-a6
	rts

replay_entry:	dc.l	0			; destination, length, track (as the load tables;
		dc.l	REPLAY_LEN		; build.py --replay passes these)
		dc.w	REPLAY_TRACK
replay_ptr:	dc.l	0
replay_left:	dc.w	0
	endc

	endc

trace_ptr:	dc.l	0
trace_end:	dc.l	0
trace_count:	dc.l	0

	ifd	AV
; The remaster (build.py --profile remaster --define TRACE): each tick, after both inputs are decided
; (fire_input, then tick_ai: slot 2's AI or player 2) and before the update (L_002f92), engine.i
; tick_ai calls trace_tick. A bot then plays both slots (TRACE_BOT: their inputs replaced, the game's
; random numbers untouched), and one record goes to the extra RAM: the state listed in trace_tab
; (TR address, bytes), in that order; model/replay_av.py reads the same list from this file and plays
; the inputs recorded (each fighter's +6 input and +$A strength) through the model, tick by tick.
TR	macro
	dc.l	\1
	dc.w	\2
	endm
trace_tab:
	TR	$41a,2				; the pass counter
	TR	$460,2				; the seed
	TR	$45e,2				; the side
	TR	$434,4				; knockdowns left, each
	TR	$46e,2				; Kwon's hit cooldown
	TR	$448,2				; the draw order
	TR	$466,2
	TR	$42e,2				; the enemy
	TR	$416,2				; the level
	TR	$468,2				; the throw cooldown
	TR	tick_phase,2
	TR	pass_tick,2			; (and turbo)
	TR	D_002226,$a0			; both fighters
	TR	D_0022c6,8			; the three effect actors: x, y, frame, timer
	TR	D_0022c6+$50,8
	TR	D_0022c6+$a0,8
	TR	D_002366,8			; the thrown object
	TR	slot_char,4			; the characters in the slots
	TR	charge_frames,8			; Brutus's charge (and its keep)
	TR	push_left,16			; pushes: steps left, rate, mode, recoil
	TR	bk_pic,6			; blocking: pictures, now, chip
	TR	dive_on,2
	TR	wk_leg,2
	TR	fr_cool,2
	TR	rc_count,4
	TR	sh_state,2*SH_LEN
	TR	hg_state,2*HG_SLEN
	TR	hg_daze,4
	TR	hit_lock,4			; each one's hit lock (qol.i)
	TR	bx_kwon,14			; the boxes' state: cooldown, appeared, lands (each), side, pass
	dc.l	0

trace_tick:
	movem.l	d0-d3/a0-a2,-(a7)
	bsr.w	trace_bot
	move.l	trace_ptr(pc),d0
	bne.b	.go
	move.l	($f4).w,d0			; first tick: the buffer
	beq.b	.r
	move.l	($f0).w,d0
	move.l	d0,trace_ptr
	add.l	($f4).w,d0
	sub.l	#512,d0				; (room for a record)
	ifd	PROFILE
	sub.l	#PF_SIZE,d0			; (the profile's counts past it)
	bsr.w	pf_start
	endc
	move.l	d0,trace_end
	move.l	trace_ptr(pc),d0
.go:	cmp.l	trace_end(pc),d0		; full: stop (trace_full: a breakpoint for
	bls.b	.rec				; the recording script)
	bsr.w	trace_full
	bra.b	.r
.rec:	movea.l	d0,a0
	lea	trace_tab(pc),a2
.e:	move.l	(a2)+,d1
	beq.b	.done
	movea.l	d1,a1
	move.w	(a2)+,d2
	subq.w	#1,d2
.c:	move.b	(a1)+,(a0)+
	dbf	d2,.c
	bra.b	.e
.done:	move.l	a0,d0
	addq.l	#1,d0				; (even)
	andi.w	#$fffe,d0
	move.l	d0,trace_ptr
	addq.l	#1,trace_count
.r:	movem.l	(a7)+,d0-d3/a0-a2
	rts

trace_full:
	rts

	ifd	PROFILE
; PROFILE test builds (with TRACE): where the CPU spends a fight, sampled. CIA-B's timer A (free in the game:
; the keyboard has CIA-A's) every PF_T E-clock ticks (~711 a second, no multiple of the frame's 50) on level 6
; (EXTER, unused); each sample a word counted for the 16 bytes of code its PC was in (pf_base: the extra
; RAM's last PF_SIZE bytes, the trace short of them; a PC from $80000 on, the last word). From the trace's
; first tick on (the fight); read with the debugger (scratchpad pf_check.py).
PF_T		equ	997
PF_BUCKETS	equ	$80000>>4
PF_SIZE		equ	2*PF_BUCKETS+2
pf_start:
	movem.l	d0/a0,-(a7)
	move.l	($f0).w,d0
	add.l	($f4).w,d0
	sub.l	#PF_SIZE,d0
	andi.w	#$fffe,d0
	move.l	d0,pf_base
	movea.l	d0,a0
	move.w	#PF_BUCKETS,d0
.c:	clr.w	(a0)+
	dbf	d0,.c
	lea	pf_irq(pc),a0
	move.l	a0,($78).w
	move.b	#$7f,($bfdd00).l		; CIA-B: its interrupts off, pending ones read
	tst.b	($bfdd00).l
	move.b	#PF_T&255,($bfd400).l		; timer A: the period, started, again and again
	move.b	#PF_T>>8,($bfd500).l
	move.b	#$11,($bfde00).l
	move.b	#$81,($bfdd00).l		; its interrupt on
	move.w	#$2000,($dff09c).l
	move.w	#$a000,($dff09a).l		; EXTER
	movem.l	(a7)+,d0/a0
	rts
pf_irq:
	movem.l	d0/a0,-(a7)
	tst.b	($bfdd00).l			; (read: acknowledged)
	move.l	10(a7),d0			; the PC it came from (after the SR)
	lsr.l	#4,d0
	cmp.l	#PF_BUCKETS,d0
	bcs.b	.in
	move.l	#PF_BUCKETS,d0
.in:	add.l	d0,d0
	movea.l	pf_base(pc),a0
	addq.w	#1,(a0,d0.l)
	move.w	#$2000,($dff09c).l
	move.w	#$2000,($dff09c).l
	movem.l	(a7)+,d0/a0
	rte
pf_base:	dc.l	0
	endc

; The bot, each slot: a direction held 3-18 ticks (none, a walk, down, up, the diagonals; walks the most),
; now and then a fire event (+6 $10) at a random strength (+$A 0-2); its own random numbers.
trace_bot:
	lea	(D_002226).l,a1
	lea	bot_state(pc),a2
	bsr.b	.one
	lea	(D_002276).l,a1
	addq.l	#4,a2
.one:	tst.w	(a2)				; ticks left on this direction
	bne.b	.keep
	bsr.b	.rnd
	andi.w	#15,d0
	move.b	bot_dirs(pc,d0.w),3(a2)
	bsr.b	.rnd
	andi.w	#15,d0
	addq.w	#3,d0
	move.w	d0,(a2)
.keep:	subq.w	#1,(a2)
	moveq	#0,d1
	move.b	3(a2),d1
	bsr.b	.rnd
	andi.w	#15,d0				; fire: 1 tick in 8
	cmpi.w	#2,d0
	bcc.b	.set
	bset	#4,d1
	bsr.b	.rnd
	andi.w	#3,d0
	beq.b	.s0
	subq.w	#1,d0
.s0:	move.w	d0,$a(a1)
.set:	move.w	d1,$6(a1)
	rts
.rnd:	move.l	bot_seed(pc),d0			; a 32-bit LCG, the high word
	mulu.w	#$4e6d,d0
	addi.l	#$3039,d0
	move.l	d0,bot_seed
	swap	d0
	rts
bot_dirs:	dc.b	0,1,2,1,2,1,2,4,5,6,8,9,10,0,1,2	; none, right, left, down, ..., up
bot_seed:	dc.l	$1234
bot_state:	dc.w	0,0, 0,0			; each slot: ticks left, the direction
	endc
