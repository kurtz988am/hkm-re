; props.i - the fighters' props (the remaster; user 2026-11-02: Franz's beer mat, Brezn, Maßkrug, keg, splash;
; Merkeva's rocket to come): each prop character's file (build.py props_file: its frames, each a packed block
; as the fighters', turned by quarter turns where they rotate) loaded with the fight into the memory the
; HUD's packing frees (hud.i: from HUD_END; every stage wide, room for one file below the sky block: side
; 1's, or side 2's in its place if side 1 has none; a mirror match: one file for both; two characters with
; props in one fight have no room yet), a side's own. The thrown object (D_002366) shows prop
; frame N of side S as its frame PROP_FRAME + 32 x S + N: drawn here (thrown_pick), the fx frames below 12
; as before. Out of the samples' block (reached by absolute addresses), as hud.i.

PROP_FRAME	equ	$20			; the thrown object's frame: a prop from here on
PROP_BASE	equ	HUD_END			; the first side's file; the second's PROP_MAX on
PROP_MAX	equ	7168			; (each file at most: build.py checks)
PROP_CHARS	equ	1<<8			; the characters with props (Franz)
PROP_TRACK	equ	141			; their keys: PROP_TRACK x $1800 + 256 x character

; ovl.i ovl_pre, after hud_pack and wide_load: each side's props (prop_dir: its file, or 0).
props_load:
	tst.b	(pf_did).l			; (done during the pre-fight screen: pfload.i)
	beq.b	.go
	rts
.go:	movem.l	d0-d2/a0-a1,-(a7)
	clr.l	prop_dir
	clr.l	prop_dir+4
	moveq	#0,d2				; the side
.side:	move.w	d2,d0
	add.w	d0,d0
	lea	(slot_char).l,a0
	move.w	(a0,d0.w),d1
	bmi.b	.next
	move.w	#PROP_CHARS,d0
	btst	d1,d0
	beq.b	.next
	lea	prop_dir(pc),a1
	tst.w	d2				; side 2, the same character as side 1: the same file
	beq.b	.ld
	cmp.w	(slot_char).l,d1
	bne.b	.ld
	move.l	(a1),4(a1)
	bra.b	.next
.ld:	lea	prop_entry(pc),a0
	move.l	#PROP_BASE,d0
	tst.w	d2
	beq.b	.b
	tst.l	(a1)				; side 1 without props: side 2's in its place (every stage
	beq.b	.b				; wide: past it the sky block, the picture; user's Germany)
	add.l	#PROP_MAX,d0
.b:	move.l	d0,(a0)
	move.w	d2,d0
	lsl.w	#2,d0
	move.l	(a0),(a1,d0.w)
	lsl.w	#8,d1				; its key
	move.l	#PROP_TRACK*$1800,d0
	add.w	d1,d0
	move.l	d0,prop_key
	jsr	(disk_load_at).l
.next:	addq.w	#1,d2
	cmp.w	#2,d2
	bcs.b	.side
	movem.l	(a7)+,d0-d2/a0-a1
	rts

; L_0024a6, the thrown object's draw (in place of "cmpi.w #$c,$4(a6)"): a prop drawn here; the flags of
; that compare for the rest (draw_actor below 12).
thrown_pick:
	cmpi.w	#6,$4(a6)			; the knockdown's banner (frame 6, 7): drawn first, not
	bcs.b	.p				; here (spec.i kd_first)
	cmpi.w	#7,$4(a6)
	bhi.b	.p
	cmp.w	d0,d0				; (cc: not drawn)
	rts
.p:	cmpi.w	#PROP_FRAME,$4(a6)
	bcs.b	.std
	bsr.b	props_draw
.std:	cmpi.w	#$c,$4(a6)
	rts

; a6 = the thrown object, its frame PROP_FRAME + 32 x side + N: prop N of that side's file, as the fx frames
; are placed (x: 8-px units, its left; y: its bottom row; raised as the fighters on this stage; the
; camera and the shake, wide.i).
props_draw:
	movem.l	d0-d7/a0-a6,-(a7)
	move.w	$4(a6),d0
	sub.w	#PROP_FRAME,d0
	move.w	d0,d1
	lsr.w	#5,d1				; the side
	and.w	#31,d0				; the frame
	lsl.w	#2,d1
	lea	prop_dir(pc),a0
	movea.l	(a0,d1.w),a0
	move.l	a0,d1
	beq.w	.r
	cmp.w	(a0),d0
	bcc.w	.r
	lsl.w	#3,d0
	lea	2(a0,d0.w),a1			; its entry: offset.l, W, H
	move.w	4(a1),d1			; W
	move.w	6(a1),d2			; H
	adda.l	(a1),a0				; its block
	lea	prop_ent(pc),a5			; (bob_blit_packed: W at +2, H at +4)
	move.w	d1,2(a5)
	move.w	d2,4(a5)
	move.w	d1,d0
	add.w	d0,d0
	move.w	d0,(src_stride).l
	mulu.w	d2,d0
	move.l	d0,(src_plane).l
	lsl.l	#2,d0
	move.l	d0,(src_mask).l
	move.w	$0(a6),d0
	lsl.w	#3,d0
	sub.w	(view_x).l,d0
	move.w	d0,(bob_x).l
	jsr	(stage_dy).l
	neg.w	d0
	add.w	$2(a6),d0
	sub.w	d2,d0
	sub.w	(view_y).l,d0
	move.w	d0,(bob_y).l
	movea.l	a0,a1
	jsr	(bob_blit_packed).l
.r:	movem.l	(a7)+,d0-d7/a0-a6
	rts

; franz.i fz_fly, his splash landed on a5 (a6 Franz): its cue, "SPLASH" (user 2026-11-03), as a hit's spark
; (hkm.s L_003706: the hitter's side's actor, at the other's height for the blow) in the hitter's colour (fx 4:
; slot 1's green, 5: slot 2's blue, as BAM / ZAP; memory.i fx_pack, fx_cue.i), its 5 words two units further
; left than a hit's 3 (about the same middle); the random seed ($460) as it was (the model's, as fz_pop).
fz_cue:
	movem.l	d0-d7/a0-a6,-(a7)
	move.w	($460).l,-(a7)
	clr.w	($464).l			; who hits (as bx_land sets it)
	cmpa.l	#D_002226,a6
	beq.b	.k
	move.w	#2,($464).l
.k:	jsr	(L_003706).l			; a0: the spark
	moveq	#4,d0
	cmpa.l	#D_002226,a6
	beq.b	.f
	moveq	#5,d0
.f:	move.w	d0,$4(a0)
	subq.w	#2,(a0)
	bpl.b	.x
	clr.w	(a0)
.x:	move.w	(a7)+,($460).l
	movem.l	(a7)+,d0-d7/a0-a6
	rts

prop_entry:	dc.l	0			; dest, length, track (disk_load_at: the key)
		dc.l	PROP_MAX
prop_key:	dc.l	0
prop_ent:	dc.w	0,0,0,0			; (a frame entry for bob_blit_packed)
prop_dir:	dc.l	0,0			; each side's props file (0: none)
