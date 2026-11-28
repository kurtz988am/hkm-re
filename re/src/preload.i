; preload.i - files read ahead into the extra RAM's cache (user 2026-11-09: with extra RAM only; the drive may
; run while the boot shows the title and while a defeat page is read): the menus' half (ovl_text.i: in
; both times). Each list (preload_tab.i, build.py: the dz table's old offsets, -1 ends) in its order: a
; file not kept yet loaded to ENEMY_DIR (free then: at the boot nothing there yet; on a defeat page the
; beaten one drawn already, and the next fight loads its own there) and kept by disk_load (cache.i), while
; it fits the room left (none dropped for it: the first that does not, the end); a fire press ends it.
	ifd	AV
	ifne	OVL_PART
	even

; hkm.s $C84, the boot (after Kwon): the common files, then the story's fighters in their order.
pl_boot:
	ifd	ST				; a 1040: its files' block (cache.i), its directory empty
	tst.b	(ST_BIG).l
	beq.b	.s
	move.l	#ST_FILES,($f0).w
	move.l	#ST_FILES_LEN,($f4).w
	clr.w	(ST_FILES).l
	move.l	#CACHE_DATA,(ST_FILES+4).l
.s:
	endc
	bsr.b	demo_init
	sf	(pl_story).l
	movem.l	a0,-(a7)
	lea	preload_boot(pc),a0
	cmpi.l	#CACHE_SMALL,($f4).w		; a block under 1 MB: the common files only (user
	bcc.b	.b				; 2026-11-13: the fighters' code and sounds, ~140 KB,
	lea	preload_small(pc),a0		; left the title's the oldest, dropped in a big fight)
.b:	bsr.b	preload
	movem.l	(a7)+,a0
	rts

; pl_boot: DEMO FIGHTS (menu.i, demo_res.i) offered with an extra RAM's block of DEMO_AVAIL (its entry M_GREY
; else), on from DEMO_FULL.
demo_init:
	movem.l	d0,-(a7)
	jsr	(cache_on).l			; (ne: a block)
	beq.b	.r
	move.l	($f4).w,d0
	cmp.l	#DEMO_AVAIL,d0
	bcs.b	.r
	move.w	#M_CHOICE,(dm_entry).l
	cmp.l	#DEMO_FULL,d0
	bcs.b	.r
	move.w	#1,(opt_demo).l
.r:	movem.l	(a7)+,d0
	rts

; content.i story_page, its wait (story_wait set: bio_vbl's story_fire a fresh press): pl_char's fighter's
; files (show_defeat: the story's next one), if any.
pl_page:
	movem.l	d0/a0,-(a7)
	move.w	(pl_char).l,d0
	bmi.b	.r
	move.w	#-1,(pl_char).l
	st	(pl_story).l
	lsl.w	#2,d0
	lea	preload_chars(pc),a0
	movea.l	(a0,d0.w),a0
	bsr.b	preload
.r:	movem.l	(a7)+,d0/a0
	rts

; a0: a list (above)
preload:
	movem.l	d0-d7/a0-a6,-(a7)
	movea.l	a0,a5
	jsr	(cache_on).l			; (ne: a block)
	beq.w	.r
	st	(tl_keep).l			; (the motor on from file to file: trackload.i)
.n:	bsr.w	pl_fire
	bne.w	.r
	move.l	(a5)+,d6
	bmi.w	.r
	movea.l	($f0).w,a2			; kept already?
	lea	CACHE_DIR(a2),a1
	move.w	(a2),d1
	bra.b	.kn
.k:	cmp.l	(a1),d6
	beq.b	.n
	lea	CACHE_E(a1),a1
.kn:	dbf	d1,.k
	lea	(dz_table).l,a1			; its unpacked length
.t:	move.l	(a1),d0
	bmi.b	.n				; (not packed: none)
	cmp.l	d0,d6
	beq.b	.f
	lea	14(a1),a1			; (dz.i: 14 bytes a file)
	bra.b	.t
.f:	moveq	#0,d7
	move.w	12(a1),d7
	cmpi.w	#CACHE_N,(a2)			; room for it as things are
	bcc.b	.r
	move.l	d7,d0
	addq.l	#3,d0
	andi.w	#$fffc,d0
	add.l	4(a2),d0
	cmp.l	($f4).w,d0
	bhi.b	.r
	lea	pl_entry(pc),a0
	move.l	#ENEMY_DIR,(a0)
	move.l	d7,4(a0)
	move.l	d6,8(a0)
	jsr	(disk_load_at).l
	bra.b	.n
.r:	sf	(tl_keep).l
	tst.b	(tl_spin).l
	beq.b	.o
	lea	(TL_CIABPRB).l,a5		; (now off)
	jsr	(tl_motor_off).l
.o:	movem.l	(a7)+,d0-d7/a0-a6
	rts

; ne: a fire press, the preload over (a defeat page's: bio_vbl's, a fresh one; the boot's: fire down)
pl_fire:
	tst.b	(pl_story).l
	beq.b	.b
	tst.b	(story_fire).l
	rts
	ifnd	ST
.b:	btst	#7,($bfe001).l			; port 2 fire (active low)
	beq.b	.y
	else					; (the ST: port 1's button, st_abi.i)
.b:	btst	#7,(ST_JOY1).l
	bne.b	.y
	endc
	tst.b	($13de+$65).l			; Right Alt
	bne.b	.y
	tst.b	($13de+$44).l			; Return
	rts
.y:	moveq	#1,d0				; (ne)
	rts

pl_entry:	dc.l	0,0,0			; disk_load_at: destination, length, old disk offset (its
						; state: cache.i pl_char, pl_story)
	include	"preload_tab.i"			; (build.py)
	endc
	endc
