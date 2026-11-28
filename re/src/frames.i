	ifne	OVL_PART
	even
; frames.i - the remaster's frame machinery (step 7, docs/step7_design.md; AV builds, the freed
; samples' block): pack.i's pack_fighter calls these. Each fighter's frame table and boxes into its area
; (pack_tables), and its new pictures' blocks from its sheet's slot (pack_extras); see pack.i FRAMES_MAX.

; a3 = the file (its appendix at APPX), a5 = the directory, a2 = the original's table, pack_char: the
; fighter's table and boxes into its area (SLOT_TABLE, SLOT_BOXES); a2 = that table.
pack_tables:
	movem.l	d0-d1/a0-a1,-(a7)
	lea	SLOT_TABLE(a5),a0
	clr.w	pack_xlen
	clr.l	pack_nomir
	cmpi.l	#'HKMX',APPX(a3)
	bne.b	.orig
	move.w	APPX+4(a3),pack_xlen		; (the new pictures' parts' lengths, the frames
	move.w	APPX+6(a3),pack_xlen2		; without a mirror)
	move.l	APPX+8(a3),pack_nomir
	lea	APPX+12(a3),a1			; the appendix: table and boxes, as in the area
	move.w	#FRAMES_MAX*(8+12)/2-1,d0
.ap:	move.w	(a1)+,(a0)+
	dbf	d0,.ap
	bra.b	.done
.orig:	movea.l	a2,a1				; the original's: 18 frames ...
	moveq	#18*8/2-1,d0
.t:	move.w	(a1)+,(a0)+
	dbf	d0,.t
	moveq	#(FRAMES_MAX-18)*8/2-1,d0	; ... none past them
.tz:	clr.w	(a0)+
	dbf	d0,.tz
	lea	(box_tables).l,a1		; its boxes (box_tables: Kwon .. Merkeva)
	move.w	pack_char(pc),d0
	mulu.w	#BX_FIGHTER,d0
	adda.l	d0,a1
	moveq	#18*BX_REC/2-1,d0
.b:	move.w	(a1)+,(a0)+
	dbf	d0,.b
	lea	-2*BX_REC(a1),a1		; past them: frame 16's (as bx_rec did)
	moveq	#FRAMES_MAX-18-1,d1
.b16:	moveq	#0,d0
.b1:	move.w	(a1,d0.w),(a0)+
	addq.w	#2,d0
	cmp.w	#BX_REC,d0
	bcs.b	.b1
	dbf	d1,.b16
.done:	lea	SLOT_TABLE(a5),a2
	movem.l	(a7)+,d0-d1/a0-a1
	rts
; a2 = the fighter's table, a5 = its directory, a6 = its next block: the new pictures' blocks (a table
; offset of $8000 on: their place in words), read from its slot's tail into the back screen, in one or
; two parts (EXTRA_OFS, EXTRA_OFS + EXTRA_PART2), each copied with its mask (a frame with the same entry
; shares the block); those of the frames without a mirror (pack_nomir) last, so that the mirrors end
; before them (pack_fighter): from the part still in the back screen, then, with two parts, part 1 read
; again for its own (user 2026-11-02: Franz's are all without a mirror, more than a part). Returns a6
; after them.
pack_extras:
	tst.w	pack_xlen
	beq.w	.r
	movem.l	d0-d7/a0-a5,-(a7)
	moveq	#0,d4				; part 1: its blocks from place 0
	move.w	pack_xlen(pc),d1
	moveq	#0,d2
	bsr.b	.part
	move.w	pack_xlen2(pc),d1		; part 2, if any: from part 1's end
	beq.b	.last
	moveq	#0,d4
	move.w	pack_xlen(pc),d4
	move.l	#EXTRA_PART2,d2
	bsr.b	.part
.last:	st	pack_xpass			; then the frames without a mirror: the last
	bsr.b	.pass				; part's (still in the back screen) ...
	tst.w	pack_xlen2
	beq.b	.done
	moveq	#0,d4				; ... and part 1's, read again
	move.w	pack_xlen(pc),d1
	moveq	#0,d2
	bsr.b	.load
	st	pack_xpass
	bsr.b	.pass
.done:	movem.l	(a7)+,d0-d7/a0-a5
.r:	rts
.part:	bsr.b	.load				; a part: its frames with a mirror
	sf	pack_xpass
	bra.b	.pass
.load:	lea	pack_xload(pc),a0		; d1 bytes from EXTRA_OFS + d2 into the back
	move.l	($404).l,(a0)			; screen, as from place d4: its frames with a
	moveq	#0,d0				; mirror
	move.w	d1,d0
	move.l	d0,4(a0)
	move.w	d1,pack_xn
	move.w	pack_track(pc),d0
	mulu.w	#$1800,d0
	add.l	#EXTRA_OFS,d0
	add.l	d2,d0
	move.l	d0,8(a0)
	move.l	d4,-(a7)
	jsr	(disk_load_at).l
	move.l	(a7)+,d4
	rts
.pass:	movea.l	($404).l,a3
	moveq	#0,d7				; frame
.f:	move.w	d7,d0
	lsl.w	#3,d0
	lea	(a2,d0.w),a1
	moveq	#0,d0
	move.w	(a1),d0
	bclr	#15,d0
	beq.w	.n				; (not a new picture)
	add.l	d0,d0				; its place, in this part?
	sub.l	d4,d0
	bcs.w	.n
	cmp.w	pack_xn(pc),d0
	bcc.w	.n
	move.l	pack_nomir(pc),d1		; in this pass?
	btst	d7,d1
	sne	d1
	cmp.b	pack_xpass(pc),d1
	bne.w	.n
	moveq	#0,d5				; the same entry as an earlier frame: its block
	movea.l	a2,a0
.dup:	cmp.w	d7,d5
	beq.b	.new
	move.l	(a1),d1
	cmp.l	(a0),d1
	bne.b	.nx
	move.w	4(a1),d1
	cmp.w	4(a0),d1
	bne.b	.nx
	move.w	d5,d1
	lsl.w	#2,d1
	move.l	(a5,d1.w),d6
	bra.b	.set
.nx:	addq.l	#8,a0
	addq.w	#1,d5
	bra.b	.dup
.new:	move.l	a6,d6				; its 4 planes, as they are ...
	lea	(a3,d0.l),a0
	move.w	2(a1),d2
	mulu.w	4(a1),d2			; words a plane
	move.w	d2,d3
	lsl.w	#2,d3
	subq.w	#1,d3
.cp:	move.w	(a0)+,(a6)+
	dbf	d3,.cp
	move.l	d2,d1				; ... and the mask: their OR (as pack_frame)
	add.l	d1,d1				; (bytes a plane)
	movea.l	a6,a0
	suba.l	d1,a0
	suba.l	d1,a0
	suba.l	d1,a0
	suba.l	d1,a0				; plane 0
	lea	(a0,d1.l),a4			; plane 1
	lea	(a4,d1.l),a1			; plane 2 (plane 3 at a1 + d1)
	subq.w	#1,d2
.mk:	move.w	(a0)+,d0
	or.w	(a4)+,d0
	or.w	(a1,d1.l),d0
	or.w	(a1)+,d0
	move.w	d0,(a6)+
	dbf	d2,.mk
.set:	move.w	d7,d0
	lsl.w	#2,d0
	move.l	d6,(a5,d0.w)
.n:	addq.w	#1,d7
	cmp.w	#FRAMES_MAX,d7
	bcs.w	.f
	rts
	endc
	ifne	RES_PART
	even
; engine.i's turbo walk, a6 walking, $48 counted down from EN_WALK (6): the walk frame (6) its last 2
; ticks, as before; a fighter with a second walk picture (WK_FRAME in its slot's table: Helga's passing
; step, user) walks on those two (6, her step, then that one), her stance only standing;
; with a third (WK_FRAME2: her other leg forward) every other step is that one: step, passing, the other
; step, passing (wk_leg, a byte a side, turned at each passing step's end). Her phases are 4 ticks
; (WK_HALF: $48 reloaded from 8, not EN_WALK's 6): at the walking speed (EN_SPEED, ~4.8 px a tick) her
; body then covers her drawn stride (~41 px heel to heel) in a step, so the planted foot stays on the
; spot (within ~3 px) instead of skating back (3 ticks: ~12 px a step; user: she looked to limp).
WK_FRAME	equ	22
WK_FRAME2	equ	23
WK_HALF		equ	8
; Miguel's steps 6 ticks (user 2026-11-17, his walk's passing step: "Time the frames right for his walk"): his
; drawn stride is 23 px heel to heel (his walk's picture: Maria's 34, Helga's 41), 5 ticks' walking (24 px); at
; 8 his planted foot would slide 15 px a step. 5 it was first (3.4 steps a second: hurried); the user: "try take
; 3, yet calmer": 6, the step's picture and the passing one 3 ticks each, 2.8 steps a second, 6 px of slide.
WK_HALF_MG	equ	6
wk_turbo:
	movem.l	d0-d1/a0-a1,-(a7)
	lea	(KWON_DIR+SLOT_TABLE+WK_FRAME*8).l,a0
	lea	(wk_leg).l,a1
	cmpa.l	#D_002226,a6
	beq.b	.k
	lea	(ENEMY_DIR+SLOT_TABLE+WK_FRAME*8).l,a0
	addq.l	#1,a1
.k:	tst.w	4(a0)				; (its height: 0, no picture)
	beq.b	.one
	moveq	#WK_HALF,d1			; d1: a step's ticks
	jsr	(en_char).l
	cmp.w	#CHAR_MIGUEL_,d0
	bne.b	.h
	moveq	#WK_HALF_MG,d1
.h:	move.w	$48(a6),d0			; (the step's ticks left, down to 0)
	add.w	d0,d0				; its first half (2 x left + 1 >= its ticks): the step's
	addq.w	#1,d0				; picture; then the passing one
	cmp.w	d1,d0
	bcc.b	.w6
	move.w	#WK_FRAME,$4(a6)
	subq.w	#1,d0
	bne.b	.r
	not.b	(a1)				; the other leg next
	move.w	d1,$48(a6)			; (engine.i reloads EN_WALK on 0 only)
	bra.b	.r
.w6:	move.w	#6,$4(a6)
	tst.b	(a1)
	beq.b	.r
	tst.w	(WK_FRAME2-WK_FRAME)*8+4(a0)
	beq.b	.r
	move.w	#WK_FRAME2,$4(a6)
	bra.b	.r
.one:	cmpi.w	#1,$48(a6)			; (5 .. 0: 0 resets it to EN_WALK after)
	bhi.b	.r
	move.w	#6,$4(a6)
.r:	movem.l	(a7)+,d0-d1/a0-a1
	rts
wk_leg:	dc.b	0,0				; Kwon's side, the enemy's: the other leg's step next

pack_xload:	dc.l	0,0,0			; dest, length, disk offset (disk_load_at)
pack_char:	dc.w	0			; the character packed (slots.i pack_slot)
pack_track:	dc.w	0			; its sheet's (pack_fighter)
pack_xlen:	dc.w	0			; its new pictures' parts' lengths (pack_tables)
pack_xlen2:	dc.w	0
pack_nomir:	dc.l	0			; its frames without a mirror (bits; pack_tables)
pack_xn:	dc.w	0			; pack_extras: the part's length, the pass ($FF:
pack_xpass:	dc.b	0			; the frames without a mirror)
	even
	endc
