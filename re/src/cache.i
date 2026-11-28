; cache.i - the remaster's loads kept in the extra RAM (user, 2026-10-31: an optional use of RAM beyond the
; 512 KB of chip): the bootblock's block ($F0 its address, $F4 its size: 0 without; boot.s XRAM: slow RAM,
; fast RAM), else the chip RAM above 512 KB if there is any (an A600's, an A500+'s, an A1200's). A file's
; first load is copied there as it ends (unpacked: what the game asked for), each later load of it copied
; back from there: no disk, no unpacking (the overlay's halves, the fighters' code and sheets, the pages).
; The game never writes the disk, so a copy never goes stale. Full: the least recently used dropped
; (user 2026-11-09; before, all of them), the files kept moved down over the gaps in one pass (2026-11-13). A stock A500 (no block, or under CACHE_MIN) and the trace recorder (TRACE: the block is its
; buffer) never use it. The block: the entries in use (word), the next free place (from the block's
; start), then CACHE_N entries (key: disk offset, length asked (0: a packed file's, any); the size kept; its place;
; its last use), then the
; files, in their places' order. CACHE_N: all the game's 83 files with room (user: a whole game kept).
; The Atari ST: a 1040's 32 KB (st_abi.i ST_FILES, preload.i pl_boot; a 520 none; user 2026-11-27: a continue
; read the fight's half and code again), for files of 16 KB at most from the fight songs' key on (cache_out:
; CS_KEEP): in a game the fight songs, the fight's half, the starter, the fighters' code; outside one also the
; bio pages, the title and the demo fights (attract and title only: the next fight's own push them out, the
; least recently used). No sheet, stage or animation (st_xram.s's picture cache is emptied by disk reads
; only), no mirror (mir_xram: the Amiga's only; the ST's fight pace as before).
	ifnd	ST
CACHE_N		equ	160			; (96 filled up with mirrors and sounds: user's halts, 2026-11-11)
	else
CACHE_N		equ	32
CS_KEEP		equ	$4000			; (kept: 16 KB at most, from the fight songs' keys on: see above)
CS_KEEP_KEY	equ	$d9600
	endc
CACHE_E		equ	20			; an entry's bytes
CACHE_DIR	equ	8
CACHE_DATA	equ	CACHE_DIR+CACHE_N*CACHE_E
CACHE_MIN	equ	CACHE_DATA+16384
CACHE_SMALL	equ	$100000			; (a block under 1 MB: cache_out)

; trackload.i disk_load_go (a2 destination, d7 length, d6 disk offset): ne if the file was kept (copied to
; a2: the load done); else eq, dz_in done (d6, d7, a2 its packed bytes', if packed).
cache_in:
	move.l	d6,c_key
	move.l	d7,c_ask
	move.l	a2,c_dest
	ifnd	TRACE
	bsr.w	cache_on
	beq.b	.miss
	movem.l	d0-d1/a0-a1,-(a7)
	movea.l	($f0).w,a0
	move.w	(a0),d1				; the entries
	lea	CACHE_DIR(a0),a1
	bra.b	.n
.f:	cmp.l	(a1),d6
	bne.b	.nx
	tst.l	4(a1)				; (0: a packed file's, whatever the length asked: it
	beq.b	.hit				; unpacks whole; preload.i asks its whole length)
	cmp.l	4(a1),d7
	bne.b	.nx
.hit:	move.l	c_tick(pc),16(a1)		; kept: its use, then copied to the destination
	addq.l	#1,c_tick
	move.l	8(a1),d0
	movea.l	12(a1),a0
	movea.l	a2,a1
	bsr.w	cache_copy
	movem.l	(a7)+,d0-d1/a0-a1
	andi.b	#$fb,ccr			; (ne)
	rts
.nx:	lea	CACHE_E(a1),a1
.n:	dbf	d1,.f
	movem.l	(a7)+,d0-d1/a0-a1
.miss:
	endc
	jsr	(dz_in).l
	move.l	d0,-(a7)
	move.l	d7,d0				; the size: the bytes asked (unpacked, as read)
	tst.l	(dz_end).l
	beq.b	.s
	move.l	(dz_end).l,d0			; a packed file's: its unpacked length, kept for any length
	sub.l	c_dest(pc),d0			; asked
	clr.l	c_ask
.s:	move.l	d0,c_size
	move.l	(a7)+,d0
	ori.b	#4,ccr				; (eq: from the disk)
	rts

; trackload.i disk_load_go, the load done (unpacked): the file kept (c_dest, c_size).
cache_out:
	ifnd	TRACE
	bsr.w	cache_on
	beq.b	.no
	cmpi.l	#CACHE_SMALL,($f4).w		; a small block: a bio page's sheet and new pictures
	bcc.b	.k				; not kept (content.i bio_loading: they pushed out the
	tst.b	(bio_loading).l			; title's, the HUD's, the menus' files, read again on
	beq.b	.k				; each return; user 2026-11-13, 512 KB slow RAM)
.no:	rts
.k:
	movem.l	d0-d1/a0-a2,-(a7)
	movea.l	($f0).w,a2
	move.l	c_size(pc),d0
	addq.l	#3,d0				; (longs: the copies' places)
	andi.w	#$fffc,d0
	move.l	($f4).w,d1
	sub.l	#CACHE_DATA,d1
	cmp.l	d1,d0
	bhi.b	.x				; larger than all the room: not kept
	ifd	ST
	cmp.l	#CS_KEEP,d0			; (the ST: the fights' small files)
	bhi.b	.x
	move.l	c_key(pc),d1
	cmp.l	#CS_KEEP_KEY,d1
	bcs.b	.x
	endc
.fit:	cmpi.w	#CACHE_N,(a2)
	bcc.b	.ev
	move.l	4(a2),d1
	add.l	d0,d1
	cmp.l	($f4).w,d1
	bls.b	.put
.ev:	bsr.w	cache_evict			; full: the least recently used dropped
	bra.b	.fit
.put:	bsr.w	cache_pack			; (the files kept moved down over the gaps)
	move.w	(a2),d1
	addq.w	#1,(a2)
	mulu.w	#CACHE_E,d1
	lea	CACHE_DIR(a2,d1.l),a1
	move.l	c_key(pc),(a1)+
	move.l	c_ask(pc),(a1)+
	move.l	c_size(pc),(a1)+
	move.l	a2,d1
	add.l	4(a2),d1
	move.l	d1,(a1)+			; its place
	move.l	c_tick(pc),(a1)			; its use
	addq.l	#1,c_tick
	add.l	d0,4(a2)
	movea.l	c_dest(pc),a0
	movea.l	d1,a1
	move.l	c_size(pc),d0
	bsr.w	cache_copy
.x:	movem.l	(a7)+,d0-d1/a0-a2
.r:
	endc
	rts

; ne if the block is there and large enough. The first time (a boot's): no block of the bootblock's, the
; chip RAM above 512 KB if any (cache_chip); the block's entries cleared.
cache_on:
	ifd	TRACE
	cmp.w	d0,d0				; (eq: the block is the trace's buffer, trace.i; so no preload,
	rts					; no mirrors kept either: preload.i, mir_xram)
	endc
	move.l	d0,-(a7)
	tst.b	c_ready
	bne.b	.k
	st	c_ready
	move.l	($f4).w,d0
	cmp.l	#CACHE_MIN,d0
	bcc.b	.cl
	ifnd	ST
	bsr.b	cache_chip
	else					; (the ST: its extra RAM is what its boot says in $F0 / $F4: no probe;
	nop					; a 1 MB machine's upper half holds the platform's code for now)
	endc
	move.l	($f4).w,d0
	cmp.l	#CACHE_MIN,d0
	bcs.b	.no
.cl:
	ifd	ANIM				; (the remaster: a stage's animation's room off the block's end, d0
	jsr	(sa_room).l			; its size: stage_anim.i)
	endc
	move.l	a0,-(a7)
	movea.l	($f0).w,a0
	clr.w	(a0)
	move.l	#CACHE_DATA,4(a0)
	movea.l	(a7)+,a0
.k:	move.l	($f4).w,d0
	cmp.l	#CACHE_MIN,d0
	bcs.b	.no
	move.l	(a7)+,d0
	andi.b	#$fb,ccr			; (ne)
	rts
.no:	move.l	(a7)+,d0
	ori.b	#4,ccr				; (eq)
	rts

; The chip RAM above 512 KB, as the block ($F0, $F4): the game, made for 512 KB, never goes there, and the
; system is gone (the game's stack at $7F8, supervisor). On a 512 KB machine $80000 is $0 again (the chip
; addresses wrap); with nothing fitted there, the bus keeps the last word written elsewhere: RAM is where a
; pattern stays and its alias ($F8, a reserved vector: kept) does not change; 1 MB, then 2 MB.
cache_chip:
	movem.l	d0-d2/a0-a1,-(a7)
	lea	($f8).w,a0
	move.l	(a0),d2
	lea	($800f8).l,a1
	bsr.b	.ram
	bne.b	.r				; 512 KB
	move.l	#$80000,d1			; 1 MB: 512 KB above
	lea	($1000f8).l,a1
	bsr.b	.ram
	bne.b	.set
	move.l	#$180000,d1			; 2 MB
.set:	move.l	#$80000,($f0).w
	move.l	d1,($f4).w
.r:	move.l	d2,(a0)
	movem.l	(a7)+,d0-d2/a0-a1
	rts
.ram:	move.l	#$5a5aa5a5,d0			; a1: eq if RAM there, apart from a0
	bsr.b	.t
	bne.b	.x
	move.l	#$a5a55a5a,d0
.t:	clr.l	(a0)
	move.l	d0,(a1)
	clr.l	(a0)				; (another word on the bus; an alias: cleared)
	cmp.l	(a1),d0
.x:	rts

; cache_out, a2 the block (an entry at least): the least recently used file dropped, its entry out of the
; directory (the later ones down), its room subtracted from the next free place: where that is once
; cache_pack has moved the files kept down over the gaps, in one pass before the new one is put (user
; 2026-11-13: with 512 KB slow RAM, each file dropped moved all the later ones down, ~1 s for the block: a
; 32 KB sheet dropping 8-10 of the boot preload's small files took 10 s).
cache_evict:
	movem.l	d0-d1/d3/a0-a1/a3,-(a7)
	lea	CACHE_DIR(a2),a3		; a3: the oldest's entry
	movea.l	a3,a0
	move.w	(a2),d1
	subq.w	#1,d1
.f:	move.l	16(a0),d0
	cmp.l	16(a3),d0
	bcc.b	.n
	movea.l	a0,a3
.n:	lea	CACHE_E(a0),a0
	dbf	d1,.f
	move.l	8(a3),d3			; its room (longs)
	addq.l	#3,d3
	andi.w	#$fffc,d3
	sub.l	d3,4(a2)
	move.w	(a2),d0				; its entry out: the later ones down
	mulu.w	#CACHE_E,d0
	lea	CACHE_DIR(a2),a0
	adda.l	d0,a0
	move.l	a0,d0
	lea	CACHE_E(a3),a0
	sub.l	a0,d0
	movea.l	a3,a1
	bsr.w	cache_copy
	subq.w	#1,(a2)
	movem.l	(a7)+,d0-d1/d3/a0-a1/a3
	rts

; cache_out, a2 the block: each file kept moved down to the end of the one before (the directory is in their
; places' order; none moved without a gap before it).
cache_pack:
	movem.l	d0-d2/d4-d5/a0-a1/a3,-(a7)
	lea	CACHE_DATA(a2),a1
	move.l	a1,d4				; d4: where the next one goes
	lea	CACHE_DIR(a2),a3
	move.w	(a2),d5
	bra.b	.pn
.p:	move.l	8(a3),d2
	addq.l	#3,d2
	andi.w	#$fffc,d2
	movea.l	12(a3),a0
	cmpa.l	d4,a0
	beq.b	.nx
	movea.l	d4,a1
	move.l	d4,12(a3)
	move.l	d2,d0
	bsr.w	cache_copy
.nx:	add.l	d2,d4
	lea	CACHE_E(a3),a3
.pn:	dbf	d5,.p
	movem.l	(a7)+,d0-d2/d4-d5/a0-a1/a3
	rts

; pack.i mir_pick, in place of its mirror_block (a0 the block, a4 TL_MFMBUF, d1 W, d2 H, a6 the fighter;
; user 2026-11-09): with extra RAM, a picture's mirror kept in the block as a file is (key $FE000000 +
; character x 256 + frame; the length asked W x 65536 + H, the block's first long into it: the picture
; Tiertex's or the remaster's), copied back the next times (a quarter of mirroring's time: Franz's largest
; 1.4 frames, the late flips); else mirrored as ever.
	ifnd	ST				; (the ST: pack.i mir_pick mirrors as ever; user 2026-11-27,
MIR_KEY		equ	$fe000000			; its fight pace unchanged by the 1040's block)
mir_xram:
	movem.l	d0-d7/a0-a6,-(a7)
	bsr.w	cache_on
	beq.w	.m
	jsr	(en_char).l
	lsl.w	#8,d0
	move.b	5(a6),d0			; (the frame)
	move.l	#MIR_KEY,d6
	move.w	d0,d6
	move.w	d1,d7
	swap	d7
	move.w	d2,d7
	add.l	(a0),d7
	movea.l	a4,a2				; kept: copied back (cache_in's search: no disk offset
	bsr.w	cache_in			; is a mirror's key; dz_in finds none, changes none)
	bne.b	.r
	jsr	(mirror_block).l		; not yet: mirrored, then kept (c_key, c_ask, c_dest:
	move.w	d1,d0				; cache_in's)
	mulu.w	d2,d0
	mulu.w	#10,d0				; (5 rows of 2W bytes a line)
	move.l	d0,c_size
	movea.l	($f0).w,a2			; (mirror_block's registers)
	cmpi.w	#CACHE_N,(a2)			; kept only without dropping another: the files moved down
	bcc.b	.r				; meanwhile, in a fight (up to a second: user 2026-11-11)
	add.l	4(a2),d0
	cmp.l	($f4).w,d0
	bhi.b	.r
	bsr.w	cache_out
	bra.b	.r
.m:	jsr	(mirror_block).l
.r:	movem.l	(a7)+,d0-d7/a0-a6
	rts
	endc

; a0 -> a1, d0 bytes (both even): 32 at a time (movem: about twice the longs' speed; user 2026-11-13), then
; the bytes left (ascending: a1 below a0 overlapping is safe, each 32 read before written). d0-d1, a0-a1 used.
cache_copy:
	movem.l	d2-d7/a2-a3,-(a7)
	move.l	d0,d1
	lsr.l	#5,d1
	bra.b	.mn
.m:	movem.l	(a0)+,d2-d7/a2-a3
	movem.l	d2-d7/a2-a3,(a1)
	lea	32(a1),a1
.mn:	subq.l	#1,d1
	bcc.b	.m
	movem.l	(a7)+,d2-d7/a2-a3
	andi.w	#31,d0
	bra.b	.bn
.b:	move.b	(a0)+,(a1)+
.bn:	dbf	d0,.b
	rts

c_key:		dc.l	0			; the load: its disk offset, length asked, destination,
c_ask:		dc.l	0			; the size kept
c_dest:		dc.l	0
c_size:		dc.l	0
c_tick:		dc.l	0			; the uses (an entry's last: cache_in, cache_out)
c_ready:	dc.b	0			; the block's entries cleared (once a boot)
pl_story:	dc.b	0			; (preload.i: a defeat page's)
pl_char:	dc.w	-1			; (preload.i: show_defeat's next fighter, -1 none)
