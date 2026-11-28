	ifne	RES_PART
	even
; pack.i - packed fighter frames (QOL builds). Included by qol.i.
; The original keeps each fighter as a whole 320x200 sheet with its mask and a mirrored copy of
; both (81,000 bytes: enemy $25FDE-$39C40, Kwon $39FDE-$4DC40), and draws a frame straight from
; the sheet (draw_frame -> blit_bob: 40-byte rows, planes $1F40 apart, mask at +$7D00, the
; mirrored sheet at +$A000). Here each distinct frame is cut to its box when the fighter loads,
; and stored as a block: 4 planes then the mask (L_002000: OR of the planes), each W words x H
; rows. Each block is also mirrored then, into the fighter's mirror area (each mirror at the
; same offset from the area's start as its block from the first block's), for the frames drawn
; facing left: mirroring when drawn cost about a frame of CPU each time on an A500 (measured,
; 2026-10-25: every fight pass over 2 frames had made one). In the fighter's area:
;   dest + 2:   palette (16 words, Atari ST format: as the sheet had it, before its pixels)
;   dest + 34:  directory: 18 block pointers (0 = no frame), where the sheet's pixels started
;               ($26000 enemy, $3A000 Kwon), then the blocks.
; Kwon: 35,184 bytes of blocks, the largest enemy (Hans) 31,484. The mirrors follow the blocks, so
; any fighter fits either area (Kwon in slot 2: $26048 + 2 x 35,184 = $37228); slot 2's area holds
; the attract mode's bio and menu buffers too (content.i), never in use between a load and its
; fight. slot_mofs: each slot's block -> mirror offset.
; The bob routine (bob_blit_packed) is blit_bob with the source layout as parameters: row
; length 2W, planes 2W*H apart, mask after the 4 planes. The blit still reads W+1 words a row
; (the last one masked off by BLTALWM, room for the shift): a source modulo of -2, the extra
; word read from the next row, masked off as before. Clipping (left / right / top / bottom) as
; in blit_bob.
	ifnd	AV
ENEMY_DIR	equ	$26000
KWON_DIR	equ	$3a000
	else						; the remaster: one region, a half each (memory.i)
ENEMY_DIR	equ	$26000
KWON_DIR	equ	$40800
	endc
	ifnd	AV
FRAMES_MAX	equ	18			; frames a fighter
DIR_BLOCKS	equ	18*4			; the blocks follow the directory
	else
; The remaster (step 7, docs/step7_design.md): up to FRAMES_MAX frames a fighter. After the directory
; (FRAMES_MAX pointers) the fighter's frame table (8 bytes a frame, as the original's) and hit boxes
; (BX_REC bytes a frame, as box_tables), from its sheet file's appendix (content/frames.py: new frames
; composed on its sheet) or, without one, the original's (frames 18 on: none; their boxes: frame 16's);
; slot_frames, bx_rec and ai_box read them there. Then the blocks.
FRAMES_MAX	equ	32
SLOT_TABLE	equ	FRAMES_MAX*4
SLOT_BOXES	equ	SLOT_TABLE+FRAMES_MAX*8
DIR_BLOCKS	equ	SLOT_BOXES+FRAMES_MAX*12
APPX		equ	32034			; in the sheet file: the appendix ("HKMX", the new
APPX_LEN	equ	12+FRAMES_MAX*(8+12)	; pictures' parts' lengths, the frames without a
						; mirror, the table, the boxes)
EXTRA_OFS	equ	32768			; the new pictures' blocks, in the sheet's slot on the
						; disk (content/frames.py): 4 planes, rows of W words;
						; their table entries' offsets $8000 + the place in
						; words
EXTRA_PART2	equ	2048			; (their second part: EXTRA_OFS + this)
	endc
SLOT_END	equ	$39c40			; slot 2 (the enemy's area) ends here; slot 1 at $4DC40
	endc					; (RES_PART)
	ifd	AV				; the remaster: the packing in the menus' half (2026-11-10:
PK_PART	set	OVL_PART			; room; its callers, the boot and L_0019ac, run with it in)
	else
PK_PART	set	RES_PART
	endc
	ifne	PK_PART
	even

; Boot, in place of "lea D_001d8e(pc),a0 / bsr load_pi1_mask / lea ($3a000).l,a0 / bsr
; mirror_sheet" at $C84: Kwon, and the bit-reversal table.
pack_kwon:
	movem.l	d0-d3/a0,-(a7)
	lea	revtab(pc),a0			; revtab[b] = b with its bits reversed
	moveq	#0,d0
.byte:	move.b	d0,d1
	moveq	#8-1,d3
.bit:	lsr.b	#1,d1
	roxl.b	#1,d2
	dbf	d3,.bit
	move.b	d2,(a0)+
	addq.w	#1,d0
	cmp.w	#256,d0
	bcs.b	.byte
	movem.l	(a7)+,d0-d3/a0
	ifd	AV
	move.w	#-1,(slot_loaded).l		; the remaster: packed with each game (memory.i)
	rts
	endc
	lea	(D_001d8e).l,a0			; Kwon's load entry
	lea	(frames_kwon).l,a2
	ifnd	AV				; (the remaster: slots.i pack_slots instead of pack_enemy, never reached,
	bra.b	pack_fighter			; tools_dead.py: pack_kwon runs on into pack_fighter)

; Each fight's enemy (L_0019ac, in place of "bsr load_pi1_mask / lea ($26000).l,a0 / bra
; mirror_sheet", a0 = its load entry).
pack_enemy:
	lea	(enemy_frame_tables).l,a2
	move.w	($42e).l,d0
	lsl.w	#2,d0
	movea.l	(a2,d0.w),a2
	endc
						; (on into pack_fighter)
; a0 = load entry (destination.l, length.l, track.w), a2 = the fighter's frame table.
pack_fighter:
	movem.l	d0-d7/a0-a6,-(a7)
	ifd	AV
	move.w	8(a0),(pack_track).l		; (its new pictures: in the same slot)
	endc
	move.l	(a0),-(a7)			; as load_pi1: the file into the back screen
	move.l	a0,-(a7)
	ifnd	AV
	move.l	#$7d2c,$4(a0)
	else
	move.l	#APPX+APPX_LEN,$4(a0)		; (and the appendix, if any: content/frames.py)
	endc
	move.l	($404).l,(a0)
	jsr	(disk_load_a6).l
	movea.l	(a7)+,a0
	move.l	(a7)+,(a0)
	movea.l	(a0),a4				; destination
	movea.l	($404).l,a3			; the file: +2 palette, +34 pixels
	lea	2(a3),a1
	lea	2(a4),a5
	moveq	#16-1,d0
.pal:	move.w	(a1)+,(a5)+
	dbf	d0,.pal				; a5 = destination + 34: the directory
	ifd	AV
	jsr	(pack_tables).l			; a2: the fighter's table, now in its area
	endc
	lea	34(a3),a3			; pixels: Atari ST, 4 plane words per 16 pixels
	lea	DIR_BLOCKS(a5),a6		; the blocks
	ifd	AV
	moveq	#1,d3				; (pass 1: the sheet's frames without a mirror, their blocks
.pass:						; first, the mirrors' offset from the first mirrored one's:
	endc					; no room kept for theirs; pass 0: the others; user 2026-11-10)
	moveq	#0,d7				; frame
.frame:	move.w	d7,d0
	lsl.w	#3,d0
	lea	(a2,d0.w),a1			; its table entry: offset, W, H, y offset
	moveq	#0,d6				; its block (0: no frame)
	tst.w	(a1)
	beq.b	.set
	ifd	AV
	bmi.b	.set				; (a new picture's: below, pack_extras)
	move.l	(pack_nomir).l,d0		; (in this pass?)
	btst	d7,d0
	sne	d0
	ext.w	d0
	neg.w	d0
	cmp.w	d3,d0
	bne.b	.skip
	endc
	moveq	#0,d5				; the same box as an earlier frame: its block
	movea.l	a2,a0
.dup:	cmp.w	d7,d5
	beq.b	.new
	move.l	(a1),d0
	cmp.l	(a0),d0
	bne.b	.nx
	move.w	4(a1),d0
	cmp.w	4(a0),d0
	bne.b	.nx
	move.w	d5,d0
	lsl.w	#2,d0
	move.l	(a5,d0.w),d6
	bra.b	.set
.nx:	addq.l	#8,a0
	addq.w	#1,d5
	bra.b	.dup
.new:	move.l	a6,d6
	ifnd	AV
	bsr.b	pack_frame
	else
	bsr.w	pack_frame
	endc
.set:	move.w	d7,d0
	lsl.w	#2,d0
	move.l	d6,(a5,d0.w)
	ifd	AV
.skip:
	endc
	addq.w	#1,d7
	cmp.w	#FRAMES_MAX,d7
	bcs.b	.frame
	ifd	AV
	subq.w	#1,d3
	bne.b	.p0
	move.l	a6,-(a7)			; (the first mirrored block)
	bra.b	.pass
.p0:	jsr	(pack_extras).l
	endc
	move.l	a6,d4				; the mirrors: right after the blocks (any
	addq.l	#1,d4				; fighter fits either area), each at the same
	andi.w	#~1,d4				; offset from its block: this slot's slot_mofs
	ifnd	AV
	lea	DIR_BLOCKS(a5),a0
	else
	movea.l	(a7)+,a0			; (from the first mirrored one's)
	endc
	sub.l	a0,d4
	lea	slot_mofs(pc),a0
	cmpa.l	#KWON_DIR,a5
	beq.b	.k
	addq.l	#4,a0
.k:	move.l	d4,(a0)
	ifd	AV
	move.l	(pack_nomir).l,8(a0)		; (slot_nomir: mirrored when drawn, mir_pick)
	clr.l	mir_key
	endc
	moveq	#0,d7
.mir:	move.w	d7,d0				; each block once (frames share boxes)
	lsl.w	#2,d0
	move.l	(a5,d0.w),d6
	beq.b	.mnx
	ifd	AV
	move.l	(pack_nomir).l,d0		; (a frame without a mirror: its block last,
	btst	d7,d0				; pack_extras)
	bne.b	.mnx
	endc
	moveq	#0,d5
.seen:	cmp.w	d7,d5
	beq.b	.mk
	move.w	d5,d0
	lsl.w	#2,d0
	cmp.l	(a5,d0.w),d6
	beq.b	.mnx
	addq.w	#1,d5
	bra.b	.seen
.mk:	move.w	d7,d0
	lsl.w	#3,d0
	lea	(a2,d0.w),a1
	movea.l	d6,a0
	movea.l	d6,a4
	adda.l	d4,a4
	move.w	2(a1),d1
	move.w	4(a1),d2
	bsr.w	mirror_block
.mnx:	addq.w	#1,d7
	cmp.w	#FRAMES_MAX,d7
	ifnd	AV
	bcs.b	.mir
	else
	bcs.w	.mir
	endc
	movem.l	(a7)+,d0-d7/a0-a6
	rts
	endc
	ifne	OVL_PART
	even


; a1 = table entry, a3 = file pixels, a6 = block: the frame's box, 4 planes, then its mask.
; Returns a6 after the block.
pack_frame:
	movem.l	d0-d5/a0/a4-a5,-(a7)
	moveq	#0,d0
	move.w	(a1),d0				; byte offset of the box's bottom line in the sheet
	divu.w	#40,d0				; row, and (high word) the byte column
	move.l	d0,d1
	swap	d1
	move.w	4(a1),d2			; H
	sub.w	d2,d0
	addq.w	#1,d0				; top row
	mulu.w	#160,d0
	lsr.w	#1,d1				; word column (frames start on a word)
	lsl.w	#3,d1				; ... its 8-byte group in the file
	ext.l	d1
	add.l	d1,d0
	lea	(a3,d0.l),a0			; top-left group
	move.w	2(a1),d3			; W
	moveq	#0,d4				; plane, as a byte offset in the group
.pl:	movea.l	a0,a4
	adda.w	d4,a4
	move.w	d2,d5
	subq.w	#1,d5
.row:	move.w	d3,d1
	subq.w	#1,d1
	movea.l	a4,a5
.wd:	move.w	(a5),(a6)+
	addq.l	#8,a5
	dbf	d1,.wd
	lea	160(a4),a4
	dbf	d5,.row
	addq.w	#2,d4
	cmp.w	#8,d4
	bcs.b	.pl
	move.w	d3,d0				; the mask: OR of the 4 planes just written
	mulu.w	d2,d0				; words per plane
	move.l	d0,d1
	add.l	d1,d1				; bytes per plane
	movea.l	a6,a4
	suba.l	d1,a4
	suba.l	d1,a4
	suba.l	d1,a4
	suba.l	d1,a4				; plane 0
	lea	(a4,d1.l),a5			; plane 1
	lea	(a5,d1.l),a0			; plane 2 (plane 3 at a0 + d1)
	subq.w	#1,d0
.mk:	move.w	(a4)+,d5
	or.w	(a5)+,d5
	or.w	(a0,d1.l),d5
	or.w	(a0)+,d5
	move.w	d5,(a6)+
	dbf	d0,.mk
	movem.l	(a7)+,d0-d5/a0/a4-a5
	rts
	endc
	ifne	RES_PART
	even

; draw_frame, in place of its "clr.l d0 / move.w (a5),d0 / tst.w $8(a6)" (a5 = frame entry,
; a6 = actor, a1 = its sheet): Kwon and the enemy from their blocks; other actors (hit sparks,
; texts: the fx sheet) as before.
; The fighters, their sparks and a thrown object are drawn stage_dy rows higher on some stages
; (display only: the game's positions do not change), e.g. Amsterdam: in the middle of the street
; (user); the KNOCKDOWN / GAME OVER banners BANNER_DY higher on every stage (user).
BANNER_DY	equ	12
draw_frame_new:
	cmpa.l	#D_002226,a6
	beq.b	.kwon
	cmpa.l	#D_002276,a6
	beq.b	.enemy
	cmpa.l	#D_0022c6,a6			; a hit spark: as its fighters
	beq.b	.spark
	cmpa.l	#D_002316,a6
	beq.b	.spark
	cmpa.l	#D_002366,a6			; the banners (KNOCKDOWN, GAME OVER: frames 6, 7)
	beq.b	.fx3				; and a thrown object (4, 5)
	clr.l	d0				; the replaced instructions, then the original
	move.w	(a5),d0
	tst.w	$8(a6)
	jmp	(draw_frame_flip).l
.fx3:	cmpi.w	#6,$4(a6)			; a banner: BANNER_DY higher on every stage (user:
	bcs.b	.spark				; a visual reference); a thrown object: as the fighters
	ifd	AV
	cmpi.w	#8,$4(a6)			; (Maria's lips, 11: a thrown object)
	bcc.b	.spark
	endc
	moveq	#BANNER_DY,d0
	bra.b	.raise
.spark:	bsr.w	stage_dy
.raise:	sub.w	d0,$2(a6)
	move.w	d0,-(a7)
	move.l	a6,-(a7)			; (blit_bob uses a6 for itself)
	ifnd	AV
	clr.l	d0				; (as above)
	move.w	(a5),d0
	tst.w	$8(a6)
	jsr	(draw_frame_flip).l
	else
	jsr	(fx_draw).l			; the remaster: the fx frames packed (memory.i)
	endc
	movea.l	(a7)+,a6
	move.w	(a7)+,d0
	add.w	d0,$2(a6)
	rts
.kwon:	lea	(KWON_DIR).l,a1
	move.l	slot_mofs(pc),d4
	bra.b	.blk
.enemy:	lea	(ENEMY_DIR).l,a1
	move.l	slot_mofs+4(pc),d4
.blk:	move.w	$4(a6),d0			; the frame draw_actor settled on
	lsl.w	#2,d0
	movea.l	(a1,d0.w),a1
	move.w	$2(a5),d1			; W
	move.w	$4(a5),d2			; H
	beq.w	.r
	tst.w	$8(a6)				; facing left: its mirror
	beq.b	.src
	ifnd	AV
	adda.l	d4,a1
	else
	bsr.w	mir_pick
	endc
.src:
	ifd	AV
	jsr	(fs_draw).l			; (dazed by Maria's kiss: blushing, maria.i)
	endc
	move.w	d1,d0				; the source layout for bob_blit_packed
	add.w	d0,d0
	move.w	d0,src_stride
	mulu.w	d2,d0
	move.l	d0,src_plane
	lsl.l	#2,d0
	move.l	d0,src_mask
	move.w	$2(a5),d0			; from here as draw_frame: reach, position
	lsl.w	#1,d0
	move.w	d0,$38(a6)
	move.w	$0(a6),d0
	lsl.w	#3,d0
	ifd	TICKS
	tst.b	(turbo).l
	beq.b	.px
	move.w	$4c(a6),d1			; turbo: x in 1/16 px, unless x was set without it
	lsr.w	#4,d1				; (as the pre-fight screen does: then x * 8)
	move.w	d1,d3
	lsr.w	#3,d3
	cmp.w	$0(a6),d3
	bne.b	.px
	move.w	d1,d0
.px:
	endc
	move.w	d0,(bob_x).l
	tst.w	$8(a6)
	beq.b	.y
	addi.w	#$10,(bob_x).l
	move.w	$2(a5),d0
	lsl.w	#4,d0
	sub.w	d0,(bob_x).l
.y:
	ifd	AV
	move.w	(view_x).l,d0			; (in the world: a wide stage's camera and the
	sub.w	d0,(bob_x).l			; shake, wide.i)
	endc
	move.w	$2(a6),d0
	move.w	$6(a5),d1
	add.w	$4(a5),d1
	sub.w	d1,d0
	ifd	AV
	sub.w	(view_y).l,d0
	endc
	move.w	d0,(bob_y).l
	ifd	AV
	move.l	a2,-(a7)			; (Shepski's leap: its arc, guard.i)
	movea.l	a6,a2
	jsr	(sh_lift).l
	sub.w	d0,(bob_y).l
	movea.l	(a7)+,a2
	endc
	bsr.w	stage_dy
	sub.w	d0,(bob_y).l
	ifd	AV
	jsr	(dn_raise).l			; (the downed picture less raised: ctl.i)
	move.l	a6,-(a7)
	bsr.w	bob_blit_packed
	movea.l	(a7)+,a6
	jmp	(fs_post).l			; (his slot's, spec.i: Helga's chain, if out)
	else
	bra.w	bob_blit_packed
	endc
.r:	rts

stage_dy:					; d0 = this stage's ($416) drawing offset, rows up
	move.w	($416).l,d0
	ifnd	AV
	cmp.w	#5,d0
	else
	cmp.w	#6,d0				; (the remaster: Kwon's stage too)
	endc
	bcc.b	.no
	add.w	d0,d0
	move.w	stage_dys(pc,d0.w),d0
	ifnd	AV
	rts
	else
	jmp	(ft_raise).l			; (in a fight: FT_RAISE more, ctl.i)
	endc
.no:	moveq	#0,d0
	rts
	ifnd	AV
stage_dys:	dc.w	0,9,0,0,0		; Moscow, Amsterdam (user: 12 put a lying
						; fighter on the far pavement), Barcelona, Germany, Beirut
	else					; the remaster (in a fight FT_RAISE more: ctl.i ft_raise)
stage_dys:	dc.w	0,9,0,0,0
	dc.w	6				; Kwon's (user: they looked to stand on the score
	endc					; line; 6 keeps a lying Merkeva on the sand)
	endc
	ifne	RES_PART
	even

; a0 = block, a4 = where its mirror goes, d1 = W, d2 = H: 5 * H rows of 2W bytes, each row
; reversed, its bytes bit-reversed (what mirror_sheet did to the whole sheet). (Resident: mir_pick.)
mirror_block:
	movem.l	d0-d3/d5/a0-a3,-(a7)
	move.w	d1,d3
	add.w	d3,d3
	mulu.w	#5,d2
	subq.w	#1,d2
	lea	revtab(pc),a2
	movea.l	a4,a3
	moveq	#0,d0
	ifnd	AV
.row:	lea	(a3,d3.w),a3			; the row's end ...
	movea.l	a3,a1
	move.w	d3,d5
	subq.w	#1,d5
.b:	move.b	(a0)+,d0			; ... filled backwards, each byte bit-reversed
	move.b	(a2,d0.w),-(a1)
	dbf	d5,.b
	dbf	d2,.row
	else					; the remaster: 4 bytes a turn (a picture mirrored when
.row:	lea	(a3,d3.w),a3			; drawn, mir_pick: 21% faster; the fights' slowest
	movea.l	a3,a1				; updates were those, 3.16 frames of 3: NOTES.md)
	move.w	d1,d5
	lsr.w	#1,d5				; words / 2, an odd one first
	bcc.b	.ev
	move.b	(a0)+,d0
	move.b	(a2,d0.w),-(a1)
	move.b	(a0)+,d0
	move.b	(a2,d0.w),-(a1)
.ev:	subq.w	#1,d5
	bmi.b	.nr
.b:	move.b	(a0)+,d0
	move.b	(a2,d0.w),-(a1)
	move.b	(a0)+,d0
	move.b	(a2,d0.w),-(a1)
	move.b	(a0)+,d0
	move.b	(a2,d0.w),-(a1)
	move.b	(a0)+,d0
	move.b	(a2,d0.w),-(a1)
	dbf	d5,.b
.nr:	dbf	d2,.row
	endc
	movem.l	(a7)+,d0-d3/d5/a0-a3
	rts
	ifd	AV
; draw_frame_new, a fighter facing left, a1 = the block of the frame it shows ($4(a6)), d4 = its slot's
; mirror offset, d1 = W, d2 = H: a1 = its mirror. A frame without one in the region (slot_nomir:
; content/frames.py "nomirror", Maria's lying and winning) mirrored now into the track loader's MFM
; buffer (idle in a fight), kept there for the next draws (mir_key: the block mirrored; cleared by a
; disk read, trackload.i, and a pack): one mirroring a facing.
mir_pick:
	movem.l	d0/d3/a0/a4,-(a7)
	move.l	slot_nomir(pc),d0
	cmpa.l	#D_002226,a6
	beq.b	.k
	move.l	slot_nomir+4(pc),d0
.k:	move.w	$4(a6),d3
	btst	d3,d0
	bne.b	.own
	adda.l	d4,a1
	bra.b	.r
.own:	lea	(TL_MFMBUF).l,a4
	cmpa.l	mir_key(pc),a1
	beq.b	.got
	move.l	a1,mir_key
	movea.l	a1,a0
	ifnd	ST
	jsr	(mir_xram).l			; (mirror_block; with extra RAM kept there: cache.i)
	else
	jsr	(mirror_block).l		; (the ST: no mirror kept, cache.i)
	endc
	ifd	PASSTIME
	addq.w	#1,(pt_miss).l			; (test builds: the mirrors made, fixes.i pass_time)
	endc
.got:	movea.l	a4,a1
.r:	movem.l	(a7)+,d0/d3/a0/a4
	rts
	endc

; blit_bob with the source layout as parameters (src_stride: bytes per row; src_plane: bytes
; between planes; src_mask: the mask, from the first plane). a1 = source (top-left), a5 = the
; frame entry (W, H), bob_x / bob_y: where.
bob_blit_packed:
	movea.l	($404).l,a4
	movea.l	a1,a6
	clr.l	d4
	clr.l	d5
	move.w	#0,d2				; BLTALWM: the extra word masked off
	move.w	#$ffff,d3			; BLTAFWM
	move.w	$2(a5),d6
	addq.w	#1,d6				; words per row, with the extra one
	move.w	$4(a5),d7			; rows
	clr.l	d0
	move.w	(bob_x).l,d0
	asr.w	#4,d0
	btst	#15,d0
	beq.b	.xl
	neg.w	d0				; left of the screen: words to skip
	move.w	d0,d4
	sub.w	d0,d6
	bcs.w	.out
	beq.w	.out
	moveq	#0,d0
.xl:	move.w	d0,d1
	add.w	d6,d1
	sub.w	#20,d1
	bcs.b	.xr
	beq.b	.xr
	sub.w	d1,d6				; right of the screen: fewer words, last one masked
	bcs.w	.out
	beq.w	.out
	move.w	(bob_x).l,d2
	andi.w	#$f,d2
	lsl.w	#1,d2
	lea	(D_002e2e).l,a1
	move.w	(a1,d2.w),d2
	not.w	d2
.xr:	lsl.w	#1,d0
	lea	(a4,d0.w),a4
	clr.l	d0
	move.w	(bob_y).l,d0
	btst	#15,d0
	beq.b	.yt
	neg.w	d0				; above the screen: rows to skip
	move.w	d0,d5
	sub.w	d0,d7
	bcs.w	.out
	beq.w	.out
	moveq	#0,d0
.yt:	move.w	d0,d1
	add.w	d7,d1
	sub.w	#200,d1
	bcs.b	.yb
	sub.w	d1,d7				; below: fewer rows
	bcs.w	.out
	beq.w	.out
.yb:	mulu.w	#40,d0
	lea	(a4,d0.w),a4
	tst.w	d4
	beq.b	.nl
	subq.w	#1,d4				; left clip: start a word early, first word masked
	move.w	(bob_x).l,d0
	andi.w	#$f,d0
	lsl.w	#1,d0
	lea	(D_002e2e).l,a1
	move.w	(a1,d0.w),d3
	subq.l	#2,a4
	addq.w	#1,d6
	lsl.w	#1,d4
	lea	(a6,d4.w),a6
.nl:	mulu.w	src_stride(pc),d5		; rows skipped
	adda.l	d5,a6
	movea.l	a6,a5
	adda.l	src_mask(pc),a5
	ifd	ST				; (the ST: the processor's routine, atari/src/st_bob.i; it returns to
	move.w	src_stride(pc),d0		; our caller)
	move.l	src_plane(pc),d1
	jmp	(ST_BOB).l
	endc
	lea	(CHIPS).l,a0
	move.w	#$8440,$96(a0)			; blitter priority (as blit_bob)
.w1:	move.w	$2(a0),d0
	btst	#14,d0
	bne.b	.w1
	move.w	#40,d0				; modulos: screen 40-byte rows, source src_stride
	lsl.w	#1,d6
	sub.w	d6,d0
	move.w	d0,$60(a0)			; C
	move.w	d0,$66(a0)			; D
	move.w	src_stride(pc),d0
	sub.w	d6,d0
	move.w	d0,$64(a0)			; A (mask)
	move.w	d0,$62(a0)			; B (image)
	move.w	(bob_x).l,d0
	swap	d0
	clr.w	d0
	lsr.l	#4,d0
	move.w	d0,$42(a0)			; BLTCON1: B shift
	ori.w	#$fca,d0
	move.w	d0,$40(a0)			; BLTCON0: A shift, cookie-cut
	move.w	d3,$44(a0)
	move.w	d2,$46(a0)
	move.w	d7,d1
	lsl.w	#6,d1
	lsr.w	#1,d6
	or.w	d6,d1				; BLTSIZE
	move.w	#4-1,d7
.plane:	move.l	a6,$4c(a0)			; B
	move.l	a5,$50(a0)			; A
	move.l	a4,$54(a0)			; D
	move.l	a4,$48(a0)			; C
	move.w	d1,$58(a0)
	BLIT
.w2:	move.w	$2(a0),d0
	btst	#14,d0
	bne.b	.w2
	adda.l	src_plane(pc),a6
	lea	$1f40(a4),a4
	dbf	d7,.plane
	move.w	#$440,$96(a0)
.out:	rts

slot_mofs:	dc.l	0,0			; slot 1 (Kwon's area), slot 2 (the enemy's)
	ifd	AV
slot_nomir:	dc.l	0,0			; (each one's frames without a mirror: mir_pick;
mir_key:	dc.l	0			; the block in TL_MFMBUF)
	endc
src_plane:	dc.l	0
src_mask:	dc.l	0
src_stride:	dc.w	0
revtab:		dcb.b	256,0
	even
	endc
