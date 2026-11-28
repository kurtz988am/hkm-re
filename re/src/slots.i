; slots.i - any fighter in either slot (SLOTS builds: enhanced and up; docs/step6_design.md 6a).
; Included in the freed samples' block (samples.i), reached by absolute jumps.
; Slot 1 is the fighter on the left at the start (D_002226, Kwon's area $39FDE), slot 2 the one on
; the right (D_002276, the enemy's area $25FDE). slot_char: the character in each (0 Kwon, 1-10 the
; others in the game's order). The story: Kwon against the ten in order; gauntlet (6a): the chosen
; character against the same ten, Kwon in the chosen one's place (if Kwon is chosen: the story's line-
; up, without its pages). What is per character is looked up by it: the load entry and frame
; table (pack_slot, slot_frames), the hit boxes (engine.i bx_rec), the HUD box (hud_slots), the
; pre-fight position (prefight_x), the AI's Franz checks (is_franz). The story: slot 1 SLOT1_CHAR
; (Kwon; test builds: --define SLOT1_CHAR=n), slot 2 the enemy ($42E + 1).
	ifnd	SLOT1_CHAR
SLOT1_CHAR	equ	0
	endc
GM_STORY	equ	0			; game_mode
GM_GAUNTLET	equ	1
GM_VERSUS	equ	2
GM_DEMO		equ	3			; (the remaster: the attract's demo fights, demo.i)

; L_0019ac, the fight's load (in place of the enemy's, pack_enemy): each slot packed with its
; character, only if it holds another (Kwon is in slot 1 from the boot; user: a versus rematch from
; memory). What uses slot 2's area between games (the attract loop's bio pages, the menu's buffers, a
; gauntlet's ending) passes through attract_menu, which marks it as holding something else.
pack_slots:
	movem.l	d0-d1,-(a7)
	ifd	AV
	jsr	(av_game).l			; the fx frames, before slot 1 covers their sheet
	endc
	move.w	#SLOT1_CHAR,(slot_char).l	; the story: Kwon against the line-up
	move.w	($42e).l,d0
	addq.w	#1,d0
	tst.w	(game_mode).l
	beq.b	.c2
	cmpi.w	#GM_VERSUS,(game_mode).l
	bne.b	.gt
	move.l	(vs_chars).l,(slot_char).l	; versus: the two picks
	bra.b	.ld
.gt:	move.w	(gt_char).l,(slot_char).l	; gauntlet: the chosen one, against the line-up
	move.l	a0,-(a7)
	lea	(gt_lineup).l,a0
	moveq	#0,d0
	move.w	($42e).l,d1
	move.b	(a0,d1.w),d0
	movea.l	(a7)+,a0
.c2:
	ifd	SLOT2_CHAR
	moveq	#SLOT2_CHAR,d0			; (test builds: slot 2's character, --define SLOT2_CHAR=n)
	endc
	move.w	d0,(slot_char+2).l
.ld:	moveq	#0,d0
	move.w	(slot_char).l,d1
	cmp.w	(slot_loaded).l,d1
	beq.b	.s2
	bsr.b	pack_slot
.s2:	moveq	#1,d0
	move.w	(slot_char+2).l,d1
	cmp.w	(slot_loaded+2).l,d1
	beq.b	.x
	bsr.b	pack_slot
.x:
	movem.l	(a7)+,d0-d1
	rts

; d0 = slot (0, 1), d1 = character: its sheet loaded and packed into the slot's area.
pack_slot:
	movem.l	d0-d2/a0-a2,-(a7)
	lea	(slot_loaded).l,a0
	add.w	d0,d0
	move.w	d1,(a0,d0.w)
	bsr.b	char_entry			; a1 = its load entry, a2 = its frame table
	lea	(slot_entry).l,a0		; the entry, with the slot's area
	move.l	#KWON_DIR-34,(a0)
	tst.w	d0
	beq.b	.d
	move.l	#ENEMY_DIR-34,(a0)
.d:	move.l	4(a1),4(a0)
	move.w	8(a1),8(a0)
	ifd	AV
	move.w	d1,(pack_char).l		; (its tables: pack.i pack_tables)
	endc
	jsr	(pack_fighter).l
	movem.l	(a7)+,d0-d2/a0-a2
	rts

; d1 = character: a1 = its load entry (destination, length, track), a2 = its frame table.
char_entry:
	lea	(D_001d8e).l,a1
	lea	(frames_kwon).l,a2
	tst.w	d1
	beq.b	.r
	move.w	d1,d2
	subq.w	#1,d2
	lea	(load_table_enemy).l,a1
	mulu.w	#10,d2
	adda.w	d2,a1
	move.w	d1,d2
	subq.w	#1,d2
	lsl.w	#2,d2
	lea	(enemy_frame_tables).l,a2
	movea.l	(a2,d2.w),a2
.r:	rts

; L_0025bc (in place of its two lea): the frame tables the drawing uses, by the slots.
slot_frames:
	ifnd	AV
	movem.l	d1-d2/a1-a2,-(a7)
	move.w	(slot_char).l,d1
	bsr.b	char_entry
	move.l	a2,(cur_player_frames).l
	move.w	(slot_char+2).l,d1
	bsr.b	char_entry
	move.l	a2,(cur_enemy_frames).l
	movem.l	(a7)+,d1-d2/a1-a2
	else						; the remaster: each slot's, in its area (pack.i)
	move.l	#KWON_DIR+SLOT_TABLE,(cur_player_frames).l
	move.l	#ENEMY_DIR+SLOT_TABLE,(cur_enemy_frames).l
	endc
	movem.l	d0/d7,-(a7)			; the HUD: the left box with its portrait left,
	move.w	(slot_char).l,d7		; the right one's right (the outer sides)
	moveq	#1,d0
	bsr.w	box_layout_set
	move.w	(slot_char+2).l,d7
	moveq	#0,d0
	bsr.w	box_layout_set
	movem.l	(a7)+,d0/d7
	rts

	ifnd	AV				; (the remaster: hud.i hud_fight)
; L_001a12 (the HUD's two boxes, in place of its first instruction): each side the box of its
; slot's character from the HUD sheet (Kwon's: portrait left, bar right; the others' the other
; way), composed there with the side's energy bar and knockdowns left, then copied to the screen.
hud_slots:
	movea.l	($404).l,a1
	adda.l	#$142,a1
	moveq	#0,d2
	bsr.b	.side
	movea.l	($404).l,a1
	adda.l	#$15a,a1
	moveq	#1,d2
.side:	movem.l	d2/a1,-(a7)
	lea	(slot_char).l,a0
	add.w	d2,d2
	move.w	(a0,d2.w),d1
	bsr.w	box_addr			; a0 = its box (slot_frames set the left one with
	move.w	#$324,d3			; the portrait left: the bar and knockdowns there;
	move.w	#$19a,d4			; the right one the other way)
	tst.w	d2
	beq.b	.box
	move.w	#$322,d3
	move.w	#$190,d4
.box:	lea	(a0,d3.w),a6			; the energy bar (L_001abe: a6, d0 = energy)
	move.w	(D_00226c).l,d0
	tst.w	d2
	beq.b	.e
	move.w	(D_0022bc).l,d0
.e:	movem.l	d2/d4/a0,-(a7)
	jsr	(L_001abe).l
	movem.l	(a7)+,d2/d4/a0
	lea	(a0,d4.w),a6			; the knockdowns left (L_001b9e: a6, d0)
	move.w	($434).l,d0
	tst.w	d2
	beq.b	.k
	move.w	($436).l,d0
.k:	move.l	a0,-(a7)
	jsr	(L_001b9e).l
	movea.l	(a7)+,a0
	movem.l	(a7)+,d2/a1
	jmp	(L_001b5a).l			; the box to the screen (a0, a1)
	endc

; d1 = character: a0 = its box in the HUD sheet (12 bytes x 32 rows from row 16 + 32r, byte 12c).
box_addr:
	movem.l	d0-d1,-(a7)
	moveq	#0,d0
	move.w	d1,d0
	divu.w	#3,d0				; r, and c (high word)
	move.l	d0,d1
	swap	d1
	lsl.w	#5,d0
	add.w	#16,d0
	mulu.w	#40,d0
	mulu.w	#12,d1
	add.w	d1,d0
	lea	($60022).l,a0
	adda.w	d0,a0
	movem.l	(a7)+,d0-d1
	rts

; d7 = character, d0 = layout (0: portrait right, as the sheet has the others; 1: portrait left, as
; Kwon's): his box rearranged in the HUD sheet if it is the other way (box_layout: each box's). A box
; is three panels with borders between them, mirrored between the layouts (portrait right: x 1-13
; the small panel, the knockdowns; 15-64 name and bar; 66-92 the portrait. Portrait left: 82-94,
; 31-80, 3-29): a column map does it (box_map_*: destination, source, width; -1 ends).
box_layout_set:
	movem.l	d0-d7/a0-a4,-(a7)
	lea	(box_layout).l,a1
	cmp.b	(a1,d7.w),d0
	beq.w	.r
	move.b	d0,(a1,d7.w)
	lea	(box_map_left).l,a3
	tst.b	d0
	bne.b	.m
	lea	(box_map_right).l,a3
.m:	move.w	d7,d1
	bsr.w	box_addr
	lea	(box_tmp).l,a1			; a copy: plane by plane, 12 bytes a row
	movea.l	a0,a4
	moveq	#4-1,d6
.cpl:	movea.l	a4,a2
	moveq	#32-1,d5
.crow:	move.l	(a2),(a1)+
	move.l	4(a2),(a1)+
	move.l	8(a2),(a1)+
	lea	40(a2),a2
	dbf	d5,.crow
	lea	$1f40(a4),a4
	dbf	d6,.cpl
	lea	(box_tmp).l,a1			; the copy's rows, in the same order
	movea.l	a0,a4
	moveq	#4-1,d6
.pl:	movea.l	a4,a2				; the box's row
	moveq	#32-1,d5
.row:	movea.l	a3,a0				; the map
.seg:	move.b	(a0)+,d1			; destination column
	bmi.b	.nrow
	move.b	(a0)+,d2			; source column
	moveq	#0,d3
	move.b	(a0)+,d3			; width
	ext.w	d1
	ext.w	d2
	subq.w	#1,d3
.px:	move.w	d2,d4				; the copy's pixel ...
	lsr.w	#3,d4
	move.w	d2,d7
	not.w	d7
	andi.w	#7,d7
	btst	d7,(a1,d4.w)
	sne	d0
	move.w	d1,d4				; ... to the box
	lsr.w	#3,d4
	move.w	d1,d7
	not.w	d7
	andi.w	#7,d7
	tst.b	d0
	beq.b	.clr
	bset	d7,(a2,d4.w)
	bra.b	.nx
.clr:	bclr	d7,(a2,d4.w)
.nx:	addq.w	#1,d1
	addq.w	#1,d2
	dbf	d3,.px
	bra.b	.seg
.nrow:	lea	12(a1),a1
	lea	40(a2),a2
	dbf	d5,.row
	lea	$1f40(a4),a4
	dbf	d6,.pl
	move.w	30(a7),d1			; the small panel's inside cleared (rows 5-30; 82-94 or
	bsr.w	box_addr			; 1-13): L_001b9e redraws only the digit's 7 columns,
	moveq	#82,d2				; and the sheet's last digit, moved with the panel,
	tst.b	3(a7)				; showed beside it (user: a line by Brutus's 4)
	bne.b	.pf
	moveq	#1,d2
.pf:	lea	5*40(a0),a2
	moveq	#26-1,d5
.prow:	move.w	d2,d1
	moveq	#13-1,d3
.pcol:	move.w	d1,d4
	lsr.w	#3,d4
	lea	(a2,d4.w),a1
	move.w	d1,d7
	not.w	d7
	andi.w	#7,d7
	bset	d7,(a1)				; colour 13: planes 1, 3, 4
	bclr	d7,$1f40(a1)
	bset	d7,$3e80(a1)
	bset	d7,$5dc0(a1)
	addq.w	#1,d1
	dbf	d3,.pcol
	lea	40(a2),a2
	dbf	d5,.prow
.r:	movem.l	(a7)+,d0-d7/a0-a4
	rts

box_map_left:	dc.b	0,94,2, 2,93,1, 3,66,27, 30,65,1, 31,15,50, 81,14,1, 82,1,13, 95,0,1, -1
box_map_right:	dc.b	0,95,1, 1,82,13, 14,81,1, 15,31,50, 65,30,1, 66,3,27, 93,2,1, 94,0,2, -1
box_layout:	dc.b	1,0,0,0,0,0,0,0,0,0,0	; each box's layout now (the sheet: Kwon's left)
	even
box_tmp:	dcb.b	4*32*12,0

; L_001eb6, the pre-fight screen (in place of "lea D_002276(pc),a0 / lea D_001ea2(pc),a1 / move.w
; ($42e).l,d0 / lsl.w #1,d0 / move.w (a1,d0.w),d0"): a0 = slot 2's fighter, d0 = its placing
; value (D_001ea2, the original's per enemy; Kwon's as Maria's: about as wide; Brutus 0, at the right:
; room for the place between them, select.i prefight_flag, user).
	ifnd	AV				; (the remaster: select.i pf_x2s instead; never reached, tools_dead.py)
prefight_x:
	lea	(D_002276).l,a0
	move.w	(slot_char+2).l,d0
	subq.w	#1,d0
	bpl.b	.e
	moveq	#2,d0
	rts
.e:	cmp.w	#CHAR_BRUTUS-1,d0
	bne.b	.t
	moveq	#0,d0
	rts
.t:	add.w	d0,d0
	move.l	a1,-(a7)
	lea	(D_001ea2).l,a1
	move.w	(a1,d0.w),d0
	movea.l	(a7)+,a1
	rts
	endc

CHAR_BRUTUS	equ	6
CHAR_FRANZ	equ	8

; The AI's "is it Franz" ($3B4E, $3CE8, in place of "cmpi.w #7,($42e).l"): slot 2's character.
is_franz:
	cmpi.w	#CHAR_FRANZ,(slot_char+2).l
	rts

; Franz's throws (6c, user): fire + forward a bottle at head height (crouching ducks it), fire +
; down + forward one along the floor (jumping clears it), from either slot, at the other fighter;
; one at a time (the thrown object, D_002366, as Tiertex's). Tiertex's own (the AI's, L_003ce8:
; fr_kind 0) keeps its flight: falling from mid height, at slot 1 by x alone.
FR_HIGH		equ	1			; fr_kind
FR_LOW		equ	2
FR_KISS		equ	3			; (the remaster: Maria's lips, maria.i mr_throw)
FR_MARK		equ	4			; (... landed: on his face while he is dazed, mr_hit)
FR_HIGH_Y	equ	66			; the high one's bottom above the floor: its box 68-76
						; (crouches reach 57-66, standing heads 78-109)
FR_COOL		equ	15			; passes between two throws (1.5 s, user; Tiertex's AI waited
						; 20, $468)

; a6 = Franz, d1 = FR_HIGH / FR_LOW: his bottle, towards the other; eq if one is already flying.
fr_throw:
	movem.l	d0/a1-a2,-(a7)
	lea	(D_002366).l,a1
	tst.w	$6(a1)
	bne.b	.busy
	tst.w	fr_cool				; (user: no bottle spam; Tiertex's AI waited as long)
	bne.b	.busy
	move.w	#FR_COOL,fr_cool
	lea	(D_002276).l,a2
	cmpa.l	a2,a6
	bne.b	.o
	lea	(D_002226).l,a2
.o:	move.l	a2,(fr_target).l
	move.b	d1,(fr_kind).l
	ifd	AV
	jsr	(en_landed).l			; (a throw: no whiff, engine.i)
	endc
	move.w	(a6),d0				; as Tiertex's: from his x, the side the other is on
	cmp.w	(a2),d0
	bcc.b	.l
	move.w	#1,$3e(a1)
	addq.w	#7,d0
	bra.b	.x
.l:	move.w	#2,$3e(a1)
	subq.w	#4,d0
.x:	move.w	d0,(a1)
	clr.w	$8(a1)
	move.w	(tm_thrown).l,$6(a1)
	move.w	#4,$4(a1)			; (the bottle's frames: 4, 5)
	move.w	#EN_FLOOR-FR_HIGH_Y,d0
	cmp.b	#FR_HIGH,d1
	beq.b	.y
	move.w	#EN_FLOOR,d0
.y:	move.w	d0,$2(a1)
	moveq	#1,d0
	bra.b	.r
.busy:	moveq	#0,d0
.r:	movem.l	(a7)+,d0/a1-a2			; (movem keeps the flags)
	rts

; $3DC0 (L_003d98, the thrown object's pass; in place of "cmpi.w #1,$3e(a1)"), a1 = D_002366:
; Tiertex's on as before, or Franz's bottle: 16 px a pass, straight, until it leaves the screen
; (above) or meets the other's body boxes (engine.i bx_on_body): then the hit and its damage.
fr_fly:
	tst.b	(fr_kind).l
	bne.b	.mine
	cmpi.w	#1,$3e(a1)			; Tiertex's
	rts
.mine:	addq.l	#4,a7				; (returns for L_003d98)
	movem.l	d0-d4/a0-a6,-(a7)
	ifd	AV
	cmpi.b	#FR_MAT,(fr_kind).l		; Franz's props: his slot flies them (franz.i
	bcs.b	.old				; fz_fly, spec.i), a6 the thrower
	lea	(D_002226).l,a6
	cmpa.l	(fr_target).l,a6
	bne.b	.th
	lea	(D_002276).l,a6
.th:	jsr	(fs_fly).l
	bra.w	.r
.old:
	endc
	ifd	AV
	cmpi.b	#FR_MARK,(fr_kind).l		; Maria's lips on his face: still, gone with his
	bne.b	.fly				; daze (maria.i mr_hit)
	movea.l	(fr_target).l,a6
	lea	(hg_daze).l,a0
	cmpa.l	#D_002226,a6
	beq.b	.mk
	addq.l	#2,a0
.mk:	tst.w	(a0)
	bne.w	.r
	clr.w	$6(a1)
	bra.w	.r
.fly:
	endc
	moveq	#2,d0
	cmpi.w	#1,$3e(a1)
	beq.b	.m
	moveq	#-2,d0
.m:	add.w	d0,(a1)
	ifd	AV
	cmpi.b	#FR_KISS,(fr_kind).l		; Maria's lips: one picture (fx 11), gliding to
	bne.b	.m0				; his mouth's height, undulating (spec.i fs_lips)
	jsr	(fs_lips).l
	bra.b	.m1
.m0:
	endc
	eori.w	#1,$4(a1)
.m1:	movea.l	(fr_target).l,a2
	move.w	$3c(a2),d0			; falling, lying or celebrating: over him
	or.w	$40(a2),d0
	or.w	$42(a2),d0
	ifnd	AV
	bne.b	.r
	else
	bne.w	.r
	cmpi.w	#$14,$4(a2)			; Shepski in his leap's rush (lifted, not latched):
	beq.b	.nl				; it passes under him (user 2026-10-31: through
	jsr	(sh_lift).l			; projectiles), guard.i
	tst.w	d0
	bne.w	.r
.nl:
	endc
	lea	(bx_a).l,a3			; the bottle's box: 12 x 8 inside its 16 x 16
	move.w	(a1),d0
	lsl.w	#3,d0
	addq.w	#2,d0
	move.w	d0,(a3)
	add.w	#12,d0
	move.w	d0,2(a3)
	move.w	$2(a1),d0
	sub.w	#10,d0
	move.w	d0,4(a3)
	addq.w	#8,d0
	move.w	d0,6(a3)
	move.l	a1,-(a7)
	ifd	AV
	jsr	(fly_body).l			; (bx_on_body, but Miguel's dodge: fight_res.i; it uses a1)
	else
	jsr	(bx_on_body).l			; (it uses a1)
	endc
	movem.l	(a7)+,a1			; (movem keeps the flags)
	ifnd	AV
	beq.b	.r
	else
	beq.w	.r
	endc
	clr.w	$6(a1)				; a hit: the bottle is gone (shattered: one hit)
	movea.l	a2,a5
	lea	(D_002226).l,a6			; the thrower
	cmpa.l	a6,a5
	bne.b	.t
	lea	(D_002276).l,a6
.t:
	ifd	AV
	cmpi.b	#FR_KISS,(fr_kind).l		; Maria's lips: hers to settle (maria.i mr_hit)
	bne.b	.bt
	jsr	(fs_hit).l
	bra.w	.r
.bt:	jsr	(bk_bottle).l			; blocked (blocks.i): no damage, no push
	bne.w	.r
	endc
	jsr	(push_bottle).l			; its push back (damage.i)	clr.w	($464).l			; (who attacks: for Tiertex's damage)
	cmpa.l	#D_002226,a6
	beq.b	.d
	move.w	#2,($464).l
.d:	moveq	#2,d0				; (Tiertex's: 2 x the factor; BALANCED: the bottle)
	jsr	(L_0038d4).l
.r:	movem.l	(a7)+,d0-d4/a0-a6
	rts

fr_target:	dc.l	0			; the bottle's: the other fighter
fr_cool:	dc.w	0			; passes before another throw (engine.i tick_clock)
fr_kind:	dc.b	0			; 0 Tiertex's, FR_HIGH, FR_LOW
	even

; The AI's move tables ($3BF8, in place of "move.w ($45c).l,d7"; D_003960 .. D_003a10, a word per
; enemy at $45C*2-4): slot 2's character's, as its frames go with them (in gauntlet $45C, enemy + 2,
; is the line-up position: Brutus at Maria's place jumped, in his stance). Kwon: the tables' 11th
; entry, every move (no story enemy has it). The damage factor stays by $45C: by position.
ai_index:
	move.w	(slot_char+2).l,d7
	addq.w	#1,d7				; Igor (1): 2 .. Merkeva (10): 11
	cmp.w	#1,d7
	bne.b	.r
	moveq	#12,d7				; Kwon
.r:	rts

; Gauntlet's line-up (after the character select): the ten others in order, Kwon in the chosen one's
; place (if Kwon is chosen: the story's); shuffled unless GAUNTLET ORDER is FIXED. Each fights on his
; home stage (char_stage; Kwon: one of the five at random, gt_kwon_stage: his own stage is for the
; remaster, user), the difficulty still rising
; with the position (the damage factor, by $42E; the AI's move tables go by the character: ai_index).
gt_lineup_build:
	movem.l	d0-d3/a0,-(a7)
	lea	(gt_lineup).l,a0
	moveq	#1,d0
.f:	move.w	d0,d1
	cmp.w	(gt_char).l,d1
	bne.b	.o
	moveq	#0,d1				; (Kwon in the chosen one's place)
.o:	move.b	d1,-1(a0,d0.w)
	addq.w	#1,d0
	cmp.w	#11,d0
	bcs.b	.f
	move.l	(vbl_count).l,d3		; random: seeded by the time the menu took
	tst.w	(opt_gt_order).l
	bne.b	.ks
	moveq	#9,d0				; shuffled (Fisher-Yates)
.sh:	mulu.w	#25173,d3			; (a 16-bit LCG)
	add.w	#13849,d3
	moveq	#0,d1
	move.w	d3,d1
	lsr.w	#4,d1
	move.w	d0,d2
	addq.w	#1,d2
	divu.w	d2,d1				; j in 0 .. d0 (d0 + 1 values)
	swap	d1
	move.b	(a0,d0.w),d2
	move.b	(a0,d1.w),(a0,d0.w)
	move.b	d2,(a0,d1.w)
	subq.w	#1,d0
	bne.b	.sh
.ks:	mulu.w	#25173,d3			; Kwon's stage, whatever the order
	add.w	#13849,d3
	moveq	#0,d1
	move.w	d3,d1
	lsr.w	#4,d1
	divu.w	#5,d1
	swap	d1
	move.w	d1,(gt_kwon_stage).l
	movem.l	(a7)+,d0-d3/a0
	rts

; The fight's stage ($416). $88A (in place of "clr.w ($416).l", the first fight) and $8C6 (in
; place of "move.w ($42e),d0 / lsr.w #1,d0 / move.w d0,($416)", the next ones): the story, the
; fight's number / 2 (two opponents a stage); gauntlet, the opponent's home stage; versus, player 2's
; character's (user). Kwon's: the remaster, his own (KOREA_STAGE: the Chamseongdan altar, Mani-san,
; Ganghwa, near Incheon; content/stage_korea.py); the enhanced, one of the five at random.
	ifd	AV
KOREA_STAGE	equ	5
KOREA_TRACK	equ	138			; on the disk (build.py)

; L_00197c, the stage's load (in place of "lea load_table_bg(pc),a0" and its indexing): a0 = the
; load entry of stage $416 (0-4 the original's table, 5 Kwon's).
stage_entry:
	move.w	($416).l,d1
	cmp.w	#KOREA_STAGE,d1
	beq.b	.k
	lea	(load_table_bg).l,a0
	mulu.w	#$a,d1
	adda.w	d1,a0
	rts
.k:	lea	korea_entry(pc),a0
	rts
korea_entry:	dc.l	$68000,$7d42
		dc.w	KOREA_TRACK
	endc
first_stage:
	clr.w	($416).l
set_stage:
	movem.l	d0-d1/a0,-(a7)
	move.w	($42e).l,d0
	lsr.w	#1,d0
	tst.w	(game_mode).l
	beq.b	.s
	moveq	#0,d0
	cmpi.w	#GM_VERSUS,(game_mode).l
	bne.b	.gt
	move.w	(vs_chars+2).l,d0
	bra.b	.c
.gt:	lea	(gt_lineup).l,a0
	move.w	($42e).l,d1
	move.b	(a0,d1.w),d0
.c:	tst.w	d0
	bne.b	.h
	ifnd	AV
	move.w	(gt_kwon_stage).l,d0		; Kwon: a random one (gt_lineup_build, versus_pick)
	else
	moveq	#KOREA_STAGE,d0			; the remaster: his own (user)
	endc
	bra.b	.s
.h:	lea	(char_stage).l,a0
	move.b	(a0,d0.w),d0
.s:	move.w	d0,($416).l
	movem.l	(a7)+,d0-d1/a0
	rts

char_stage:	dc.b	0,0,0,1,1,2,2,3,3,4,4	; each one's home stage (Kwon's: set_stage)
gt_lineup:	dcb.b	10,0			; gauntlet: the opponents, in order
	even
game_mode:	dc.w	0			; GM_STORY, GM_GAUNTLET, GM_VERSUS (the main menu's START entries)
gt_char:	dc.w	0			; gauntlet: the player's character
gt_kwon_stage:	dc.w	0			; gauntlet: the stage Kwon is fought on (0-4)
slot_char:	dc.w	SLOT1_CHAR,1		; the character in slot 1, slot 2
	ifnd	AV
slot_loaded:	dc.w	0,-1			; what each slot's area holds (-1: something else)
	else
slot_loaded:	dc.w	-1,-1			; (the remaster: Kwon packed with each game, memory.i)
	endc
slot_entry:	dcb.b	10,0			; a load entry with the slot's area
	even
