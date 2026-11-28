; boot2.s - the ST's kernel (re/atari/build_st.py --game): the platform the game's ST code calls (src/st_abi.i: the
; jump table at KERNEL_AT, ST_BASE). In the game's 512 KB since 2026-11-18 (the user's target, a 520: "on with
; your plan"): its room in the Amiga's samples' block (src/samples.i, after the ST's screen, ST_SCR), read into it
; by the loader (loader.s) once the game's image is unpacked; it takes the machine over again (st_sys.i, its own
; vectors) and starts the game. Its tables (st_dirty.i) at DM_TABLES (src/starter.i ST_DMT: the starter's call's
; and sounds' place, none on the ST), to DM_TABLES_END. KERNEL_AT, ST_SCR, DM_TABLES, DM_TABLES_END: from the
; game's listing (build_st.py, -D).
;
; What catches a fault: every exception's vector comes here, and the fault is written down for the test to read
; (crash: its kind, the registers, the stack's first words: for a bus or address error the access's word, the
; address, the instruction, SR, PC; for the others SR, PC), the border red, the machine stopped.

GAME		equ	$800

	ifnd	XR_LEN				; (a 1040's extra memory's code: build_st.py gives its length)
XR_LEN		equ	0
	endc
	ifnd	XRAM_AT
XRAM_AT		equ	$80000
	endc
	org	KERNEL_AT
	bra.w	main				; the platform's entries (src/st_abi.i): 4 bytes each
	bra.w	st_frame
	bra.w	st_keys
	bra.w	st_input
	bra.w	st_read
	bra.w	st_vbl
	bra.w	st_line
	bra.w	st_wait
	bra.w	st_show
	bra.w	st_dim
	bra.w	st_swap
	bra.w	st_blitb
	bra.w	st_blitc
	bra.w	st_page
	bra.w	st_blit
	dcb.b	$40-(*-KERNEL_AT),0
sys_joy0:	dc.b	0			; (at ST_JOY0, ST_JOY1: the game reads the buttons there)
sys_joy1:	dc.b	0
dm_static:	dc.b	0			; (at ST_STATIC: ne while something that stays is drawn, st_dirty.i)
st_big:		dc.b	0			; (at ST_BIG: ne on a machine of 1 MB or more: a 1040's features)
	bra.w	st_begin			; (the entries from ST_BASE+$44 on)
	bra.w	st_band
	bra.w	st_mark
	bra.w	st_inval
	bra.w	st_bob
	bra.w	st_keep
	bra.w	st_stale
	bra.w	st_shade
	bra.w	st_whole
	bra.w	st_sky
	bra.w	st_phases
	bra.w	st_skyplane
	bra.w	st_dma				; (the sound: st_ym.i)
	bra.w	st_song
	bra.w	st_pause
	bra.w	st_sfx
st_ste:		dc.b	0			; (at ST_STE: ne on an STE: its joypads, its colours' fourth bit)
	dcb.b	$88-(*-KERNEL_AT),0
	bra.w	st_dim1				; (ST_DIM1)
	bra.w	st_settle			; (ST_SETTLE)
	dcb.b	$100-(*-KERNEL_AT),0
chips:	dcb.b	$100,0				; (at ST_CHIPS: the Amiga's chips' registers' stand-in, st_blit.i)

main:	cmpi.l	#$100000,($42e).w		; (TOS's top of memory, while it still says: 1 MB or more?)
	scc	(st_big).l
	ifd	ST_SMALL			; (a test build: as a 520, whatever the machine)
	sf	(st_big).l
	endc
	lea	(stack).l,sp
	move.l	(8).w,-(sp)			; an STE? its joypads' register read, a bus error caught (none on
	move.l	sp,d1				; an ST, a Mega ST)
	lea	.nste(pc),a0
	move.l	a0,(8).w
	tst.w	($ffff9202).w
	st	(st_ste).l
	bra.s	.ste
.nste:	movea.l	d1,sp
	sf	(st_ste).l
.ste:	move.l	(sp)+,(8).w
	ifd	ST_NOSTE			; (a test build: as an ST, whatever the machine)
	sf	(st_ste).l
	endc
	bsr.w	sys_init
	bsr.w	ym_init
	lea	vectors(pc),a0			; the exceptions: bus error (2) to line F (11), and the unused
	lea	(8).w,a1			; interrupts' levels
	moveq	#10-1,d0
.v:	move.l	a0,(a1)+
	lea	12(a0),a0			; (an entry: 12 bytes)
	dbf	d0,.v
	move.l	#sys_ticks,(fd_ticks).l
	lea	(DM_TABLES).l,a0		; (st_dirty.i's tables)
	move.w	#DM_TABLES_LEN/4-1,d0
.dt:	clr.l	(a0)+
	dbf	d0,.dt
	ifne	XR_LEN				; a 1040: its extra memory's code (st_xram.s) up from where the
	tst.b	(st_big).l			; screen will be (build_st.py put it in the image there)
	beq.s	.nx
	lea	(ST_SCR).l,a0
	lea	(XRAM_AT).l,a1
	move.w	#(XR_LEN+3)/4-1,d0
.xc:	move.l	(a0)+,(a1)+
	dbf	d0,.xc
	st	(xr_on).l
.nx:
	endc
	lea	(ST_SCR).l,a0			; (the ST's screen: in the image, zeros; cleared all the same)
	move.w	#32000/4-1,d0
.sc:	clr.l	(a0)+
	dbf	d0,.sc
	ifnd	DM_VERIFY			; (the screen's check, a test build: no logo, no joypads: their room)
	lea	(ST_SCR).l,a1			; Tiertex's logo again (the loader's palette still on: st_logo.i),
	bsr.w	logo_draw			; till the game's first picture
	endc
	lea	rl_tb(pc),a0			; the raster list's timer (B: it counts display lines), stopped
	move.l	a0,($120).w
	bset	#0,(MFP+$07).w
	bset	#0,(MFP+$13).w
	clr.b	(MFP+$19).w			; the MFP's timer A: free, 12,288 counts a second (its clock by 200),
	clr.b	(MFP+$1f).w			; 256 a turn: read for the frame's line (st_line); no interrupt
	move.b	#7,(MFP+$19).w
						; (the game's image: unpacked by the loader, loader.s)
	move.w	#1,(started).l
	clr.l	($f0).w				; the extra RAM the Amiga's boot leaves the game (its address, its
	clr.l	($f4).w				; size: cache.i): none yet (a 1040's upper half, later)
	jmp	(GAME).l

vectors:
n	set	2
	rept	10
	move.w	#n,(crash_kind).l		; (12 bytes an entry: the loop above counts on it)
	bra.w	crash
n	set	n+1
	endr
crash:	movem.l	d0-d7/a0-a7,(crash_regs).l
	lea	(sp),a0
	lea	(crash_frame).l,a1
	moveq	#12-1,d0
.f:	move.w	(a0)+,(a1)+
	dbf	d0,.f
halt:	move.w	#$2700,sr
	move.w	#$700,($ffff8240).w
.h:	bra.s	.h

; ST_VBL: a0 = the game's frame handler. From now on the frame's interrupt notes the timer's count (the line
; clock's zero), counts the frame, and goes on into the game's handler (its rte ends the interrupt).
st_vbl:	move.l	a0,(game_vbl).l
	move.l	#vbl_in,($70).w
	rts
vbl_in:	move.b	(MFP+$1f).w,(vbl_count0).l
	addq.l	#1,(sys_ticks).l
	movem.l	d0-d1/a0-a1,-(sp)
	moveq	#3,d0			; the joysticks asked for every 4 frames (a report of both, $FD,
	and.l	(sys_ticks).l,d0		; st_sys.i sys_kbd): one lost (its first byte overrun, the next read
	bne.s	.nj				; as a key) put right by the next update, not held till the stick
	btst	#1,(ACIA_KBD).w			; moves again (user 2026-11-19: "sometimes a direction gets locked")
	beq.s	.nj
	move.b	#$16,(ACIA_KBD+2).w
.nj:
	ifnd	DM_VERIFY
	tst.b	(st_ste).l			; an STE: its joypads
	beq.s	.nste
	bsr.w	jag_read
.nste:
	endc
	ifd	SOAK				; (a test build, ST_DEFS=SOAK=frame: from that frame on port 1's joystick
	cmpi.l	#SOAK,(sys_ticks).l		; moves by itself, a new state every 16 frames: a long run with no
	bcs.s	.ns				; debugger's stops)
	moveq	#15,d0
	and.l	(sys_ticks).l,d0
	bne.s	.ns
	move.l	d1,-(sp)
	move.l	(soak_seed).l,d0
	move.l	d0,d1
	lsl.l	#8,d1
	lsl.l	#5,d1
	eor.l	d1,d0
	move.l	d0,d1
	clr.w	d1
	swap	d1
	lsr.w	#1,d1
	eor.l	d1,d0
	move.l	d0,d1
	lsl.l	#5,d1
	eor.l	d1,d0
	move.l	d0,(soak_seed).l
	move.l	(sp)+,d1
	swap	d0
	andi.w	#15,d0
	lea	(soak_tab).l,a0
	move.b	(a0,d0.w),(sys_joy1).l
.ns:
	endc
	clr.b	(MFP+$1b).w			; the raster list: its timer stopped, the list asked for taken, its
	move.l	(rl_want).l,d0			; first entry counted to; but not before its screen is the one shown:
	bsr.w	rl_scr				; the video takes a new screen's address at a frame's start, st_frame
	cmp.l	(rl_shown).l,d1			; writes it a frame early (else a frame of the screen before in the
	beq.s	.take				; new list's colours: the user 2026-11-18, a flash before the ending
	move.l	(rl_cur).l,d0			; screen: Merkeva's page in the ending's palette, the kernel's code
.take:	move.l	d0,(rl_cur).l			; under it through the opened border)
	beq.s	.none
	movea.l	d0,a0
	lea	4+32(a0),a0
	tst.w	2(a0)				; (its end already: nothing to count to)
	beq.s	.none
	move.b	1(a0),(MFP+$21).w		; (the timer stopped: its count at once)
	move.b	#8,(MFP+$1b).w			; counting display lines
	bsr.w	rl_after			; (the lines from it to the next wait in the timer's register)
	move.l	a0,(rl_at).l
	move.l	a1,(rl_next).l
.none:	movem.l	(sp)+,d0-d1/a0-a1
	move.l	(game_vbl).l,-(sp)
	rts

; d0 = a raster list (0: none): d1 = the screen it shows (none, or the game's own: scr_plain; "as it is": the
; one shown). a1 lost.
rl_scr:	move.l	(scr_plain).l,d1
	tst.l	d0
	beq.s	.r
	movea.l	d0,a1
	move.l	(a1),d1
	beq.s	.as
	cmpi.l	#2,d1
	bhi.s	.r
	move.l	(scr_plain).l,d1
.r:	rts
.as:	move.l	(rl_shown).l,d1
	rts

; ST_FRAME: each frame, at the end of the game's handler: the raster list's screen and first palette (after
; whatever palette the game posted: the list's wins, as the Amiga's copper's did), the drive's light.
st_frame:
	movem.l	d0-d1/a0-a1,-(sp)
	move.l	(rl_want).l,d0			; the screen asked for: shown from the next frame (vbl_in takes its
	bsr.w	rl_scr				; list then)
	move.l	d1,(rl_shown).l
	move.l	d1,d0
	lsr.l	#8,d0
	move.b	d0,($ffff8203).w
	lsr.w	#8,d0
	move.b	d0,($ffff8201).w
	move.l	(rl_cur).l,d0
	beq.s	.plain
	movea.l	d0,a0
	move.l	(a0)+,d0
	beq.s	.pal
	subq.l	#1,d0
	bne.s	.m2
	move.w	(a0),($ffff8240).w		; (colour 0 only, the game's own screen)
	bra.s	.plain
.m2:	subq.l	#1,d0
	bne.s	.pal				; (a screen's list: its palette)
	move.w	(a0),($ffff8242).w		; (colour 1 only)
	bra.s	.plain
.pal:	lea	($ffff8240).w,a1
	rept	8
	move.l	(a0)+,(a1)+
	endr
	bra.s	.disk
.plain:	tst.b	(roll_on).l			; outside a fight: ROLL_ROWS rows of the game's front screen copied to
	beq.s	.disk				; the ST's each frame, top to bottom and round again: what the game draws
	cmpi.b	#ROLL_IDLE,(roll_t).l		; straight into the screen it shows (a story's page, a text typed out,
	bcc.s	.ro				; the select screen: the Amiga displays that memory) is seen within
	addq.b	#1,(roll_t).l			; 200 / ROLL_ROWS frames; done by the game's wait for a frame (ST_SETTLE:
	bra.s	.disk				; its drawing whole then), here only when it has not waited for
.ro:	bsr.s	roll_band			; ROLL_IDLE frames (a load with a text typed out by the frame's hook)
.disk:	bsr.w	ym_frame			; (the sound, st_ym.i)
	bsr.w	fd_vbl
	movem.l	(sp)+,d0-d1/a0-a1
	rts

; ROLL_ROWS rows of the game's front screen to the ST's, from roll_row on (round again at 200). d0-d1, a0-a1 lost.
ROLL_IDLE	equ	8				; (longer than the select screen's drawing of two boxes)
roll_band:
	movea.l	($408).w,a0
	movea.l	(scr_plain).l,a1
	moveq	#0,d0
	move.w	(roll_row).l,d0
	moveq	#ROLL_ROWS,d1
	bsr.w	present_any
	move.w	(roll_row).l,d0
	addi.w	#ROLL_ROWS,d0
	cmpi.w	#200,d0
	bcs.s	.rr
	moveq	#0,d0
.rr:	move.w	d0,(roll_row).l
	rts

; ST_SETTLE (fixes.i wait_vbl, the game about to wait for a frame: what it drew is whole): outside a fight, the
; rolling copy's next band now (user 2026-11-19: a glitch on the select screen as its cursor moved: the copy in
; the frame's interrupt caught a box half drawn, its frame's pixels plotted over more than a frame, and showed it
; till it came round again, 8 frames later). All registers kept.
st_settle:
	tst.b	(roll_on).l
	beq.s	.r
	movem.l	d0-d2/a0-a1,-(sp)
	move.l	(rl_cur).l,d0			; (a list with a screen of its own on show or asked for: nothing, as
	bsr.s	.own				; st_frame: the START view's on the ST's screen, the title's)
	bne.s	.x
	move.l	(rl_want).l,d0
	bsr.s	.own
	bne.s	.x
	moveq	#0,d2			; band after band while the frame has time for another (the game
	move.b	(roll_t).l,d2			; waits anyway: the screen whole within a frame or two, not 8); all
	swap	d2				; of them after two frames or more of drawing (the select screen's
	move.w	#200/ROLL_ROWS-1,d2		; cursor: its two boxes at once)
	sf	(roll_t).l			; (the frame's interrupt leaves it to this)
.b:	bsr.s	roll_band
	swap	d2
	cmpi.w	#2,d2
	swap	d2
	bcc.s	.nt
	bsr.w	st_line
	cmpi.w	#313-60,d0
	bcc.s	.x
.nt:	dbf	d2,.b
.x:	movem.l	(sp)+,d0-d2/a0-a1
.r:	rts
.own:	tst.l	d0				; ne: d0 a list whose screen is its own
	beq.s	.o0
	movea.l	d0,a0
	cmpi.l	#2,(a0)
	bhi.s	.o1
.o0:	moveq	#0,d0
	rts
.o1:	moveq	#1,d0
	rts

; ---- The raster list: what the Amiga's copper lists were (colours by the row, the rows past 200) ----------------
; A list:  dc.l  the screen's address (0: as it is)
;          dc.w  16 colours: the palette at the frame's start
;          then entries, each "dc.w lines, kind" and its data, lines strictly rising; lines: the display lines
;          shown when it fires (the MFP's timer B counts them):
;   RL_END   the list's end
;   RL_C15   dc.w colour: colour 15, written at once (lines: the row it is for, less 1: the row before it must
;            have no pixel of colour 15, as a text line's edge row has none; its late writing is then unseen)
;   RL_PAL   dc.w 16 colours: the palette from the row lines + 1 on: the row before it waited out, written in its
;            blanking (the row after it must hold no entry: this one's wait is a row long)
;   RL_OPEN  the lower border opened: the rows past 200 shown (lines: 199; no entry at 200)
;   RL_C15O  dc.w colour: colour 15, then the lower border (a text line whose row is 200)
;   RL_C0    dc.w colour: colour 0 (the background's and the border's) from the row lines on
;   RL_C1    dc.w colour: colour 1 from the row lines + 1 on, written at the end of the row lines exactly (as
;            RL_PAL: the two rows after it must hold no entry): a sky's step (src/sky.i)
; A list whose first long is 1 or 2: the game's own screen, and of its 16 colours only colour 0 (1) or colour 1
; (2) is the list's, the others as the game posts them.
; ST_SKY: a0 = the game's own list (or 0), d0 = the rows its sky has: shown now and put on again by each of the
; game's swaps (ST_SWAP: the Amiga's swap put the game's copper list on, the sky's if it had one). All registers kept.
; The sky and the borders. The Amiga's sky is colour 0 by the row (its copper) and its borders are kept black;
; the ST's borders ARE colour 0. So the sky is colour 1's register here (the fight's palette has black twice: 0
; and 1), and on the sky's rows whatever is copied to the ST's screen has colours 0 and 1 exchanged: plane 0's
; bit turned where the three others are clear (present_swap; st_dirty.i dm_present). What the game shows in
; colour 0 there (the sky: nothing else) is then colour 1, graded; its black (colour 1) is colour 0, the
; borders'. The stage's own words copied straight to the screen take plane 0 from a copy made so at the load
; (ST_SKYPLANE: the sky's rows only). Under the sky's rows both registers are black: nothing exchanged.
; ST_SHOW: a0 = a list, or 0 (none: 200 rows, the palette as the game posts it): from the next frame on, whole.
; The list shown is read all through a frame: change one that is not on display, then show it.
RL_END		equ	0
RL_C15		equ	2
RL_PAL		equ	4
RL_OPEN		equ	6
RL_C15O		equ	8
RL_C0		equ	10
RL_C1		equ	12
ROLL_ROWS	equ	25			; (st_frame: an eighth of the screen a frame: 26 thousand cycles)
RL_LOW		equ	(199*160)&255		; the video counter's low byte at row 199's start (the screen's
						; address is a multiple of 256)
RL_SLACK	equ	120			; the bytes of row 199 shown by which the border's code may come late
; The border's two writes: 60 Hz must be on at the line's cycle 502-504 and off again before the next line's 52.
; While the disk is read its DMA takes the bus 32 cycles at a time (16 bytes a turn, about once a millisecond),
; at any moment: in a frame of 10 one fell between the row's start and the writes and made both 32 cycles late
; (seen in Hatari: the border stayed shut that frame). So the places are chosen to hold either way: 60 Hz from
; cycle 446 (478 if late), 50 Hz from 514 (546: the next line's 38).
	ifnd	RL_WAIT
RL_WAIT		equ	13			; nops from the wait's end to the first write
	endc
	ifnd	RL_HOLD
RL_HOLD		equ	15			; nops between the two
	endc

st_show:
	move.l	a0,(rl_want).l
	rts
; ST_PHASES: a0 = a stage as the game holds it (four planes one after the other, 200 rows of 60 bytes each): its
; three copies 4, 8 and 12 pixels further on, at ST_FINE_AT (48,000 bytes each, the same layout: a plane's word =
; the stage's word and the next one's, shifted): a 1040's finer camera steps (src/wide.i): a band of the stage is
; then copied from the copy of its offset's low bits, by whole words as ever. About 18 frames' work, at the
; stage's load. All registers kept.
ST_FINE_AT	equ	$c0000			; (above the game's 512 KB, past the ST's own screens)
st_phases:
	movem.l	d0-d2/a0-a2,-(sp)
	lea	(ST_FINE_AT).l,a1
	moveq	#4,d1
.copy:	movea.l	a0,a2
	move.w	#4*200*30-1,d2
.w:	move.l	(a2),d0
	addq.l	#2,a2
	lsl.l	d1,d0
	swap	d0
	move.w	d0,(a1)+
	dbf	d2,.w
	addq.w	#4,d1
	cmpi.w	#16,d1
	bne.s	.copy
	movem.l	(sp)+,d0-d2/a0-a2
	rts
st_sky:	move.l	a0,-(sp)
	cmpa.w	#0,a0
	beq.s	.off
	move.w	d0,(sky_e).l			; on: what the screen shows first copied anew, colours 0 and 1
	movem.l	d0-d1/a1,-(sp)			; exchanged on the sky's rows (the game's front screen, made whole),
	bsr.w	st_whole			; and only then the list: till then colour 1 is the palette's black:
	movea.l	($408).w,a0			; a frame or two of black sky, never the stage's black lines in the
	movea.l	(scr_plain).l,a1		; sky's colour (seen: a fight's first frame is drawn and shown before
	moveq	#0,d0				; its palette and sky come on)
	move.w	#200,d1
	bsr.w	present_any
	movem.l	(sp)+,d0-d1/a1
	movea.l	(sp)+,a0
	move.l	a0,(rl_game).l
	move.l	a0,(rl_want).l
	rts
.off:	clr.w	(sky_e).l			; off: both colours the palette's black from the next frame: what
	clr.l	(rl_game).l			; the screen holds stays as it is
	clr.l	(rl_want).l
	movea.l	(sp)+,a0
	rts

; ST_SKYPLANE: a0 = the stage's planes (as ST_PHASES), d0 = the rows its sky has (ALT_ROWS at most): plane 0 of
; those rows with the bit turned wherever the three other planes are clear (colours 0 and 1 exchanged), at
; ST_ALT_AT, 60 bytes a row; with 1 MB the same of the three copies ST_PHASES made, ALT_STRIDE bytes apart.
; All registers kept.
ALT_ROWS	equ	120
ALT_STRIDE	equ	ALT_ROWS*60
ST_ALT_AT	equ	$e4000
st_skyplane:
	movem.l	d0-d3/a0-a3,-(sp)
	tst.b	(st_big).l			; (a 520: no room for it; the kernel exchanges as it copies: st_dirty.i
	beq.s	.r				; dm_present, an odd pointer from src/wide.i)
	lea	(ST_ALT_AT).l,a1
	bsr.s	.one
	tst.b	(st_big).l
	beq.s	.r
	lea	(ST_FINE_AT).l,a0
	moveq	#3-1,d3
.ph:	movea.l	a1,a2
	lea	ALT_STRIDE(a2),a1
	move.l	a1,-(sp)
	bsr.s	.one
	movea.l	(sp)+,a1
	adda.l	#4*BB_PS,a0
	dbf	d3,.ph
.r:	movem.l	(sp)+,d0-d3/a0-a3
	rts
.one:	movem.l	d0/a0-a1,-(sp)			; a0 = planes, a1 = where to, d0 = rows
	mulu	#30,d0
	subq.w	#1,d0
	bmi.s	.x
	lea	2*BB_PS(a0),a3
.w:	move.w	BB_PS(a0),d1
	or.w	(a3)+,d1
	or.w	BB_PS-2(a3),d1
	not.w	d1
	move.w	(a0)+,d2
	eor.w	d1,d2
	move.w	d2,(a1)+
	dbf	d0,.w
.x:	movem.l	(sp)+,d0/a0-a1
	rts

; a0 = an entry (not the end): a1 = the next; if that is not the end, the lines from one to the other to the
; timer's register (taken when a0's count runs out). d0 lost.
rl_after:
	move.w	2(a0),d0
	move.w	rl_size(pc,d0.w),d0
	lea	(a0,d0.w),a1
	tst.w	2(a1)
	beq.s	.r
	move.w	(a1),d0
	sub.w	(a0),d0
	move.b	d0,(MFP+$21).w
.r:	rts
rl_size:	dc.w	4,6,36,4,6,6,6		; an entry's bytes, by its kind
rl_ncol:	dc.w	-1,0,15,-1,0,0,0	; its colours, less 1

; Timer B's interrupt: an entry's lines have been shown: its work first (a palette's must begin before the row it
; waits out has ended: 428 cycles from the timer's firing), then the timer's next count: it counts to the next
; entry already (rl_next); the lines from that one to the one after go in its register, taken when its count
; runs out. (So the two rows after a palette's or the border's entry must hold no entry: its work is a row long.)
rl_tb:	movem.l	d0/a0-a1,-(sp)
	movea.l	(rl_at).l,a0
	move.w	2(a0),d0
	add.w	d0,d0
	jmp	.kinds-4(pc,d0.w)
.kinds:	bra.w	.c15				; RL_C15
	bra.w	.pal				; RL_PAL
	bra.w	.open				; RL_OPEN
	bra.w	.c15o				; RL_C15O
	bra.w	.c0				; RL_C0
	bra.w	.c1				; RL_C1
.c0:	move.w	4(a0),($ffff8240).w
	bra.w	.sched
.c1:	move.l	d1,-(sp)			; the row after waited out (till the video counter moves, then till
	moveq	#60,d1				; it stops), the colour written at its end: in the right border,
.ca:	move.b	($ffff8209).w,d0		; whose colour is 0's: no row shows the change part of the way
	cmp.b	($ffff8209).w,d0		; (written at once it fell 150 to 290 cycles after its row's end,
	dbne	d1,.ca				; the next row's picture beginning 192 after it: the user's
	moveq	#60,d1				; "annoying flicker on the left side")
.cb:	move.b	($ffff8209).w,d0
	cmp.b	($ffff8209).w,d0
	dbeq	d1,.cb
	move.w	4(a0),($ffff8242).w
	move.l	(sp)+,d1
	bra.w	.sched
.c15o:	move.w	4(a0),($ffff825e).w
.open:	movem.l	d1-d2,-(sp)
	moveq	#40,d2
.os:	move.b	($ffff8209).w,d0		; row 199 begun: the video counter off the row's first byte
	subi.b	#RL_LOW,d0
	dbne	d2,.os
	beq.s	.oq				; (never: no such row)
	moveq	#RL_SLACK,d1			; d0: the bytes it had shown when read, 2 cycles each: that much less
	sub.b	d0,d1				; to wait (two shifts of 6 + 2n cycles), so the place below is the
	bcc.s	.ow				; same whenever this interrupt was let in
	moveq	#0,d1
.ow:	lsr.w	#1,d1
	lsl.w	d1,d2
	lsl.w	d1,d2
	rept	RL_WAIT
	nop
	endr
	clr.b	($ffff820a).w			; 60 Hz across the place a 50 Hz picture stops at (the line's cycle
	rept	RL_HOLD				; 502, measured: Hatari), so the video chip misses it and goes on to
	nop					; the frame's end; 50 Hz again before the next line's start
	endr
	move.b	#2,($ffff820a).w
.oq:	movem.l	(sp)+,d1-d2
	bra.s	.sched
.c15:	move.w	4(a0),($ffff825e).w
.sched:	movea.l	(rl_next).l,a1
	move.l	a1,(rl_at).l
	tst.w	2(a1)
	bne.s	.more
	clr.b	(MFP+$1b).w			; no entry left: the timer stopped
	bra.s	.out
.more:	movea.l	a1,a0
	bsr.w	rl_after
	move.l	a1,(rl_next).l
.out:	movem.l	(sp)+,d0/a0-a1
	rte
.pal:	movem.l	d1-d7/a2,-(sp)
	movem.l	4(a0),d2-d7/a1-a2		; the 16 colours
	moveq	#60,d1				; (both waits with a limit: a row that never comes)
.pa:	move.b	($ffff8209).w,d0		; the blanking before the row, if still there: until the video
	cmp.b	($ffff8209).w,d0		; counter moves
	dbne	d1,.pa
	moveq	#60,d1
.pb:	move.b	($ffff8209).w,d0		; the row: until it stops
	cmp.b	($ffff8209).w,d0
	dbeq	d1,.pb
	movem.l	d2-d7/a1-a2,($ffff8240).w	; in the row's blanking
	movem.l	(sp)+,d1-d7/a2
	bra.s	.sched

; ---- The game's own screens (the Amiga's four bitplanes, 8,000 bytes each, one after the other) ---------------
; ST_SWAP: hkm.s swap_screens_wait_vbl, the screens exchanged: the game's front screen ($408) copied to the ST's
; (scr_plain): 25.6 ms a whole screen (the menus and pages; a fight's drawing is to be the ST's own), and the
; game's own display on from the next frame, whatever list was. All registers kept.
st_swap:
	move.l	(rl_game).l,(rl_want).l		; (the game's own raster list, or none: the Amiga's put its own
						; copper list on here)
	tst.b	(dm_armed).l
	bne.s	.part
	movem.l	d0-d1/a0-a1,-(sp)
	bsr.w	st_whole			; (a whole copy: the game's screens made whole first, then nothing
						; known of them)
	movea.l	($408).w,a0
	movea.l	(scr_plain).l,a1
	moveq	#0,d0
	move.w	#200,d1
	bsr.w	present_any
	st	(roll_on).l			; (and from now on what is drawn into that screen follows: st_frame)
	movem.l	(sp)+,d0-d1/a0-a1
	rts
.part:	movem.l	d0-d7/a0-a6,-(sp)		; a fight's update (st_dirty.i): what it changed, from the next
	sf	(dm_armed).l			; frame's start (ahead of the beam)
	sf	(roll_on).l
	move.l	(sys_ticks).l,d0
.w:	cmp.l	(sys_ticks).l,d0
	beq.s	.w
	movea.l	($408).w,a0
	movea.l	(scr_plain).l,a1
	bsr.w	dm_present
	ifd	DM_VERIFY			; (a test build: the ST's screen against the game's, whole)
	bsr.w	dm_verify
	endc
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; ST_PAGE: a page with a text plane (content.i's: the Amiga's fifth bitplane, a colour a line by its copper list)
; copied to the ST's screen with its text in: a0 = the page's four planes, a1 = its text plane (40 bytes a row),
; a2 = a byte a row: the colour the row's text takes (0: none), d0 = the first row, d1 = rows. Any raster list
; off. All registers kept.
st_page:
	movem.l	d0-d7/a0-a6,-(sp)
	clr.l	(rl_want).l
	bsr.w	st_inval
	sf	(roll_on).l			; (the ST's screen holds the page with its text in: not the planes')
	movea.l	(scr_plain).l,a3
	move.w	d0,d2
	mulu	#40,d2
	adda.l	d2,a0				; plane 0's row
	adda.l	d2,a1				; the text's
	lsl.l	#2,d2
	adda.l	d2,a3				; the ST's
	adda.w	d0,a2				; the row's colour
	lea	8000(a0),a4
	lea	8000(a4),a5
	lea	8000(a5),a6
	subq.w	#1,d1
.row:	moveq	#0,d7
	move.b	(a2)+,d7
	moveq	#20-1,d6
.w:	move.w	(a0)+,d2
	move.w	(a4)+,d3
	move.w	(a5)+,d4
	move.w	(a6)+,d5
	move.w	(a1)+,d0
	beq.s	.put
	tst.w	d7
	beq.s	.put
	or.w	d0,d2				; the text's pixels: all four planes, then off in those the colour
	or.w	d0,d3				; has not
	or.w	d0,d4
	or.w	d0,d5
	btst	#0,d7
	bne.s	.p1
	eor.w	d0,d2
.p1:	btst	#1,d7
	bne.s	.p2
	eor.w	d0,d3
.p2:	btst	#2,d7
	bne.s	.p3
	eor.w	d0,d4
.p3:	btst	#3,d7
	bne.s	.put
	eor.w	d0,d5
.put:	move.w	d2,(a3)+
	move.w	d3,(a3)+
	move.w	d4,(a3)+
	move.w	d5,(a3)+
	dbf	d6,.w
	dbf	d1,.row
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; ST_BLITC: hkm.s blit_copy's (as above): a5 = from, a4 = to (four planes $1F40 apart), d1 = rows x 64 + words a
; row, d0 = from a row's end to the next row.
st_blitc:
	movem.l	d0-d7/a0-a6,-(sp)
	move.w	d1,d6
	andi.w	#$3f,d6
	subq.w	#1,d6
	lsr.w	#6,d1
	subq.w	#1,d1
	moveq	#4-1,d7
.plane:	movea.l	a5,a0
	movea.l	a4,a1
	move.w	d1,d3
.row:	move.w	d6,d2
.word:	move.w	(a0)+,(a1)+
	dbf	d2,.word
	adda.w	d0,a0
	adda.w	d0,a1
	dbf	d3,.row
	lea	$1f40(a5),a5
	lea	$1f40(a4),a4
	dbf	d7,.plane
	movem.l	(sp)+,d0-d7/a0-a6
	rts

	include	"st_present.i"
	include	"st_blit.i"
	include	"st_bob.i"
	include	"st_dirty.i"

; ST_DIM: a1 = a raster list, a0 = where its copy goes, d5 = a brightness (0 to 10: content.i BIO_FADE_STEPS):
; the list copied, each of its colours dimmed (a gun x d5 / 10, as content.i bio_dim). All registers kept.
st_dim:	movem.l	d0-d4/a0-a3,-(sp)
	move.w	d5,d0
	lsl.w	#4,d0
	lea	rl_dims(pc),a2
	adda.w	d0,a2				; a2: that brightness's sixteen values (a gun's 4 bits, an STE's)
	move.l	(a1)+,(a0)+			; the screen
	moveq	#16-1,d2
	bsr.s	.cols
.e:	move.w	(a1)+,(a0)+			; an entry: its lines, its kind
	move.w	(a1)+,d0
	move.w	d0,(a0)+
	beq.s	.r
	lea	rl_ncol(pc),a3
	move.w	(a3,d0.w),d2
	bmi.s	.e
	bsr.s	.cols
	bra.s	.e
.r:	movem.l	(sp)+,d0-d4/a0-a3
	rts
.cols:	move.w	(a1)+,d0
	moveq	#15,d1
	and.w	d0,d1
	moveq	#0,d3
	move.b	(a2,d1.w),d3			; blue
	lsr.w	#4,d0
	moveq	#15,d1
	and.w	d0,d1
	moveq	#0,d4
	move.b	(a2,d1.w),d4			; green
	lsl.w	#4,d4
	or.w	d4,d3
	lsr.w	#4,d0
	andi.w	#15,d0
	moveq	#0,d4
	move.b	(a2,d0.w),d4			; red
	lsl.w	#8,d4
	or.w	d4,d3
	move.w	d3,(a0)+
	dbf	d2,.cols
	rts
; ST_DIM1: d0 = a colour as the ST has it (an STE's fourth bits in bit 3), d5 = a brightness (0 to BIO_FADE_STEPS):
; d0 at it, as ST_DIM dims a list's (rl_dims: an ST's 3 bits as before). All other registers kept.
st_dim1:
	movem.l	d1-d3/a0,-(sp)
	move.w	d5,d1
	lsl.w	#4,d1
	lea	rl_dims(pc),a0
	adda.w	d1,a0
	moveq	#0,d3
	moveq	#8,d2
.g:	move.w	d0,d1
	lsr.w	d2,d1
	andi.w	#15,d1
	move.b	(a0,d1.w),d1
	lsl.w	d2,d1
	or.w	d1,d3
	subq.w	#4,d2
	bpl.s	.g
	move.w	d3,d0
	movem.l	(sp)+,d1-d3/a0
	rts

rl_dims:					; (a gun's 4 bits as an STE has them, its low bit in bit 3: the ST's 3
rl_b	set	0				; bits x brightness / 10 as before, exactly; bit 3 set when the 4 bits'
	rept	11				; own scaling reaches the level above: user 2026-11-19, the STE's 4,096
rl_g	set	0				; colours)
	rept	16
rl_q	set	(rl_g&7)*rl_b/10
rl_v	set	(((rl_g&7)<<1)|(rl_g>>3))*rl_b/10
	ifgt	rl_v-2*rl_q
	dc.b	rl_q|8
	else
	dc.b	rl_q
	endc
rl_g	set	rl_g+1
	endr
rl_b	set	rl_b+1
	endr

; ST_LINE: d0 = the display line the frame is at (0-312): timer A's counts since the frame's interrupt (81.4 us
; each; a line is 64: x 163 / 128). (The count is read till two reads agree: it may be caught changing.)
st_line:
	move.l	d1,-(sp)
.r:	move.b	(MFP+$1f).w,d0
	cmp.b	(MFP+$1f).w,d0
	bne.s	.r
	move.b	(vbl_count0).l,d1
	sub.b	d0,d1				; (it counts down)
	moveq	#0,d0
	move.b	d1,d0
	mulu	#163,d0
	lsr.l	#7,d0
	cmpi.w	#312,d0
	bls.s	.ok
	move.w	#312,d0
.ok:	move.l	(sp)+,d1
	rts

; ST_WAIT: d0 + 1 display lines (64 us each) waited; all registers kept. By the same timer: 0.786 counts a line.
st_wait:
	movem.l	d0-d3,-(sp)
	addq.w	#1,d0
	mulu	#201,d0				; lines x 201 / 256 = the timer's counts
	lsr.l	#8,d0
	addq.l	#1,d0				; d0: counts to wait
.r:	move.b	(MFP+$1f).w,d2
	cmp.b	(MFP+$1f).w,d2
	bne.s	.r
.w:	move.b	(MFP+$1f).w,d1
	cmp.b	(MFP+$1f).w,d1
	bne.s	.w
	move.b	d2,d3
	sub.b	d1,d3				; counts gone since the last look (it counts down)
	beq.s	.w
	move.b	d1,d2
	andi.l	#$ff,d3
	sub.l	d3,d0
	bhi.s	.w
	movem.l	(sp)+,d0-d3
	rts

; ST_KEYS: a0 = the game's key table (a byte an Amiga key code, $FF while down): kept from now on.
st_keys:
	move.l	a0,(key_table).l
	rts

; ST_INPUT: d0 = port: d0 = its joystick as the game keeps one (bit 0 right, 1 left, 2 down, 3 up, 4 fire),
; from the keyboard's processor's (bit 0 up, 1 down, 2 left, 3 right, 7 fire).
st_input:
	move.l	a0,-(sp)
	lea	(sys_joy0).l,a0
	move.b	(a0,d0.w),d0
	lea	joy_game(pc),a0
	move.w	d0,-(sp)
	andi.w	#$f,d0
	move.b	(a0,d0.w),d0
	tst.b	1(sp)
	bpl.s	.nofire
	ori.w	#$10,d0
.nofire: addq.l	#2,sp
	movea.l	(sp)+,a0
	rts
; The STE's joypads (Jaguar pads in its enhanced ports A and B; user 2026-11-19): a row of both chosen in $FF9202
; (bits 0-3 pad A's, 4-7 pad B's, the one low), its columns read there (bits 8-11 A's, 12-15 B's) and its buttons
; in $FF9200 (bits 0-1 A's, 2-3 B's), all low when pressed; row 0: up, down, left, right, Pause and A; row 1: B;
; row 2: C. Pad A is port 1's joystick (sys_joy1), pad B port 0's (sys_joy0: player 2's, KEYS+JOY): its directions
; (bits 0-3), A or C the button (bit 7), B the second button (bit 6: qol.i fire_vbl, versus.i p2_buttons); its
; bits taken off and put again each frame (what the keyboard's processor reports kept). Pause: the P key.
; d0-d1, a0-a1 lost.
	ifnd	DM_VERIFY
jag_read:
	movem.l	d2-d4,-(sp)
	move.w	#$ffee,($ffff9202).w		; row 0
	move.w	($ffff9202).w,d2
	not.w	d2
	move.w	($ffff9200).w,d3
	not.w	d3
	move.w	d2,d0				; d0: pad A, d1: pad B
	lsr.w	#8,d0
	andi.w	#$f,d0
	move.w	d2,d1
	lsr.w	#8,d1
	lsr.w	#4,d1
	andi.w	#$f,d1
	moveq	#5,d4				; (Pause: A's or B's)
	and.w	d3,d4
	btst	#1,d3				; A
	beq.s	.a0
	bset	#7,d0
.a0:	btst	#3,d3
	beq.s	.a1
	bset	#7,d1
.a1:	move.w	#$ffdd,($ffff9202).w		; row 1: B, the second button
	move.w	($ffff9200).w,d3
	not.w	d3
	btst	#1,d3
	beq.s	.b0
	bset	#6,d0
.b0:	btst	#3,d3
	beq.s	.b1
	bset	#6,d1
.b1:	move.w	#$ffbb,($ffff9202).w		; row 2: C, the button too
	move.w	($ffff9200).w,d3
	not.w	d3
	btst	#1,d3
	beq.s	.c0
	bset	#7,d0
.c0:	btst	#3,d3
	beq.s	.c1
	bset	#7,d1
.c1:	move.w	#$ffff,($ffff9202).w
	lea	jag_last(pc),a0
	move.b	(a0),d2				; port 1: its bits before off, its bits now on
	not.b	d2
	and.b	(sys_joy1).l,d2
	or.b	d0,d2
	move.b	d2,(sys_joy1).l
	move.b	d0,(a0)+
	move.b	(a0),d2				; port 0
	not.b	d2
	and.b	(sys_joy0).l,d2
	or.b	d1,d2
	move.b	d2,(sys_joy0).l
	move.b	d1,(a0)+
	tst.w	d4				; Pause: the P key, when it changes
	sne	d4
	cmp.b	(a0),d4
	beq.s	.r
	move.b	d4,(a0)
	move.l	(key_table).l,d2
	beq.s	.r
	movea.l	d2,a1
	move.b	d4,$19(a1)			; (qol.i KEY_P)
.r:	movem.l	(sp)+,d2-d4
	rts
jag_last:	dc.b	0,0,0			; (pad A's bits, pad B's, Pause)
	even
	endc

joy_game:				; (up 1, down 2, left 4, right 8 -> right 1, left 2, down 4, up 8)
	dc.b	0,8,4,12,2,10,6,14,1,9,5,13,3,11,7,15

SYS_GAME_KEYS	equ	1
SYS_KBD_NEST	equ	1
SYS_JOY_OWN	equ	1			; (sys_joy0, sys_joy1: above, at their fixed place)
; ST_READ: the game's loads (trackload.i disk_load_go): a2 = where to, d7 = bytes, d6 = the disk's byte offset, on
; a sector. Whole sectors straight to their place; a last part of one through a sector's buffer (nothing past
; the bytes asked for is written). a2 and d6 moved past the sectors read, d7 less them, as the Amiga's loop.
; An error: tried again, for good (as the Amiga's).
st_read:
	movem.l	d0-d5/a0-a1,-(sp)
	cmpa.l	#$80000,a2			; a load into the game's screens (their room borrowed) or over the
	bcc.s	.clear				; stage: the screens made whole while the stage is there, then
	move.l	a2,d0				; nothing known of them (st_dirty.i)
	add.l	d7,d0
	cmp.l	(dm_lo).l,d0
	bls.s	.clear
	bsr.w	st_whole
.clear:
	move.l	d7,d3
	addi.l	#511,d3
	lsr.l	#8,d3
	lsr.l	#1,d3				; d3: sectors
	beq.s	.out
	move.l	d6,d4
	lsr.l	#8,d4
	lsr.l	#1,d4				; d4: the first one
	move.l	d7,d5
	andi.l	#511,d5				; d5: a last sector's part (0: whole)
	move.l	d3,d2
	tst.l	d5
	beq.s	.w
	subq.l	#1,d2				; d2: whole sectors
.w:	movea.l	a2,a0
	tst.l	d2
	beq.s	.part
.again:	movea.l	a2,a0
	move.w	d4,d0
	move.w	d2,d1
	bsr.w	fd_read
	bne.s	.again
.part:	tst.l	d5
	beq.s	.done
	move.l	a0,-(sp)
.pagain: lea	(sector).l,a0
	move.w	d4,d0
	add.w	d2,d0
	moveq	#1,d1
	bsr.w	fd_read
	bne.s	.pagain
	movea.l	(sp)+,a0
	lea	(sector).l,a1
	subq.w	#1,d5
.c:	move.b	(a1)+,(a0)+
	dbf	d5,.c
.done:	lsl.l	#8,d3
	add.l	d3,d3				; the bytes of the sectors read
	adda.l	d3,a2
	add.l	d3,d6
	sub.l	d3,d7
.out:	movem.l	(sp)+,d0-d5/a0-a1
	rts

	include	"st_sys.i"
	include	"st_disk.i"
	include	"st_ym.i"
	ifnd	DM_VERIFY
	include	"st_logo.i"
	endc
	ifgt	DM_TABLES+DM_TABLES_LEN-DM_TABLES_END
	fail	"boot2.s: st_dirty.i's tables past their place (src/starter.i ST_DMT_END)"
	endc

	ifd	SOAK
soak_tab:	dc.b	$00,$80,$08,$04,$02,$01,$88,$84,$81,$82,$08,$04,$80,$09,$05,$0a
soak_seed:	dc.l	$2545f491
	endc
key_table:	dc.l	0
scr_plain:	dc.l	ST_SCR			; the screen shown with no raster list (src/samples.i: in the game's
						; 512 KB, the Amiga's samples' place)
sky_e:		dc.w	0			; the rows under a sky (ST_SKY: colours 0 and 1 exchanged on them)
roll_row:	dc.w	0			; st_frame's rolling copy: its next row
roll_on:	dc.b	0			; ne: on (the last swap copied the whole screen)
roll_t:		dc.b	0			; frames since the game last waited for one (ST_SETTLE)
		even
rl_game:	dc.l	0			; the game's own raster list (ST_SKY: a fight's sky), put on by its swaps
rl_want:	dc.l	0			; the raster list asked for (ST_SHOW); the one this frame shows;
rl_shown:	dc.l	ST_SCR			; the screen whose address st_frame wrote last: the one shown this frame
xr_on:		dc.b	0			; ne: st_xram.s up at XRAM_AT (a 1040)
		even
rl_cur:		dc.l	0			; the entry the timer counts to, the one after it
rl_at:		dc.l	0
rl_next:	dc.l	0
game_vbl:	dc.l	0
vbl_count0:	dc.b	0			; timer A's count at the frame's interrupt
		even
sector:		ds.b	512

started:	dc.w	0
crash_kind:	dc.w	0			; 0: none; 2 bus error, 3 address error, 4 illegal instruction,
crash_regs:	ds.l	16			; 5 division by zero, 6 CHK, 7 TRAPV, 8 privilege, 9 trace, 10 line A,
crash_frame:	ds.w	12			; 11 line F; -1: the image not read
	ds.b	512
stack:
