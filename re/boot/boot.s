; boot.s - bootblock for the rebuilt Human Killing Machine disk.
;
; Kickstart loads these 1024 bytes and calls boot with a1 = trackdisk IOStdReq and
; a6 = ExecBase, in user mode, with the OS running. We:
;   1. show Tiertex's "HKM" loading logo (logo.bin and the colour gradient, both from
;      the original bootblock: logo at offset $328, copper list at $292), or (BOXLOGO: enhanced
;      and up, user) the box's logo, read from track 0 after the bootblock (boot/logo.py: its
;      copper list, with a graded colour, then its 3 bitplanes; logo_box.i; TXLOGO: Tiertex's
;      logo as such a file, for the packed image's bootblock, which has no room for it), then
;      read the game image through trackdisk into an AllocMem'd buffer,
;      (XRAM builds) If the machine has at least XRAM_MIN of other (non-chip) RAM, e.g. an A500's slow
;      RAM or an A1200's fast RAM, its largest free block is allocated and left for the game
;      ($F0: address, $F4: size; both 0 without; reserved vectors, unused), and the logo says
;      so ("EXTRA RAM: 512K", in the ROM font); (XCHIP: the remaster) without it, the chip RAM
;      above 512 KB (an A600's, an A500+'s, an A1200's) is said, the game taking it (cache.i),
;   2. turn the drive motor off,
;   3. disable the CPU caches (KS 2.0+: CacheControl; KS 1.x on a 68020/030: CACR),
;      enter supervisor mode, disable interrupts and DMA, set the CIA interrupt masks,
;      move the vector base to 0 on a 68010+ (the game writes its vectors at $68/$6C),
;      and put the AGA display registers in their OCS-compatible state,
;   4. copy a small copier to $100 (exception vectors, unused by the game) and run it:
;      it moves the image to $800 and starts the game with SR = $2000, as the original
;      boot loader did (the game never sets SR itself).
;
; GAME_OFS / GAME_LEN are passed by build.py (-D): disk offset and size of the image. PACKED (the remaster,
; user 2026-11-06: disk room): the image on the disk packed (content/dz.py, GAME_LEN its packed length,
; GAME_ULEN the game's): moved to the top of the first 512 KB of chip RAM (unpacking writes faster than it
; reads: from AllocMem's buffer, low, it would overtake its own input), then unpacked to $800 (src/dz.i's
; format).

	ifnd	GAME_OFS
GAME_OFS	equ	$1800
	endc
	ifnd	GAME_LEN
GAME_LEN	equ	140000
	endc
GAME_READ	equ	(GAME_LEN+511)&~511	; trackdisk reads whole sectors

_LVOSupervisor	equ	-30
_LVOAllocMem	equ	-198
_LVODoIO	equ	-456
_LVOCacheControl equ	-648
_LVOOpenLibrary	equ	-552
_LVOAvailMem	equ	-216
_LVOInitBitMap	equ	-390			; graphics.library
_LVOInitRastPort equ	-198
_LVOMove	equ	-240
_LVOText	equ	-60
_LVOTextLength	equ	-54
gb_LOFlist	equ	50			; GfxBase: copper lists the VBL reloads into COP1LC
gb_SHFlist	equ	54
LIB_VERSION	equ	20
AttnFlags	equ	296			; UWORD; low byte: 0 = 68010, 1 = 68020 ...
MaxLocMem	equ	62			; ULONG: the top of chip RAM
MEMF_PUBLIC	equ	1
MEMF_CHIP	equ	2
MEMF_FAST	equ	4
MEMF_CLEAR	equ	$10000
MEMF_LARGEST	equ	$20000
XRAM_MIN	equ	70*1024			; the mirror bank (pack.i): Kwon + the largest enemy
XRAM_BASE	equ	$f0			; for the game
XRAM_SIZE	equ	$f4
	ifnd	BOXLOGO
LOGO_ROWS	equ	56			; screen rows 0-55; the logo is rows 32-43, the text 47-54
TEXT_Y		equ	53			; its baseline
TEXT_W		equ	320			; the text's bitmap: width, rows
TEXT_H		equ	LOGO_ROWS
	else
	ifd	TXLOGO				; (the remaster with no logo file of its own: Tiertex's logo as
	include	"../build/logo_tiertex.i"	; one, made by build.py: boot/logo.py --tiertex)
	else
	include	"logo_box.i"
	endc
LOGO_OFS	equ	$400			; on the disk: track 0 after the bootblock
LOGO_READ	equ	$1800-LOGO_OFS		; (whole sectors)
TEXT_Y		equ	7			; the baseline in the text strip
TEXT_W		equ	320			; the screen's width (logo.py: the strip's own fetch;
TEXT_H		equ	LOGO_TEXT_ROWS		; user: the logo's 128 cut the text)
LOGO_TEXT	equ	LOGO_READ		; the text strip, after what is read
LOGO_SCREEN	equ	0			; (the copper list: at the start)
LOGO_MEM	equ	LOGO_TEXT+TEXT_W/8*LOGO_TEXT_ROWS
	endc
RP_SIZE		equ	100			; struct RastPort
BM_SIZE		equ	40			; struct BitMap
	ifnd	BOXLOGO
LOGO_SCREEN	equ	LOGO_ROWS*40
LOGO_MEM	equ	LOGO_SCREEN+copper_end-copper
	endc
CMD_READ	equ	2
TD_MOTOR	equ	9
IO_COMMAND	equ	28
IO_ERROR	equ	31
IO_LENGTH	equ	36
IO_DATA		equ	40
IO_OFFSET	equ	44

	org	0
	dc.b	'DOS',0
	dc.l	0				; checksum, filled in by build.py
	dc.l	880				; root block (no filesystem on this disk)

boot:	movea.l	a1,a5
	move.l	#GAME_READ,d0
	moveq	#MEMF_CHIP,d1				; chip: KS 1.2's trackdisk decodes into the
						; buffer with the blitter (slow RAM -> chip corruption)
	jsr	_LVOAllocMem(a6)
	tst.l	d0
	beq.b	.fail
	movea.l	d0,a4
	bsr.b	show_logo
	ifd	XRAM
	bsr.w	xram
	endc
	movea.l	a5,a1
	move.w	#CMD_READ,IO_COMMAND(a1)
	move.l	#GAME_READ,IO_LENGTH(a1)
	move.l	a4,IO_DATA(a1)
	move.l	#GAME_OFS,IO_OFFSET(a1)
	jsr	_LVODoIO(a6)
	tst.b	IO_ERROR(a1)
	bne.b	.fail
	move.w	#TD_MOTOR,IO_COMMAND(a1)
	clr.l	IO_LENGTH(a1)
	jsr	_LVODoIO(a6)
	cmpi.w	#37,LIB_VERSION(a6)
	bcs.b	.nocc
	moveq	#0,d0				; new bits: all off
	moveq	#-1,d1				; mask: all caches (flushes them too)
	jsr	_LVOCacheControl(a6)
.nocc:
	lea	super(pc),a5
	jsr	_LVOSupervisor(a6)		; does not return
.fail:	moveq	#-1,d0				; boot failure: Kickstart shows its prompt
	rts

; Loading screen: a cleared chip buffer holds screen rows 0-43 and the copper list (BOXLOGO:
; the copper list and the logo as read, then the text strip).
show_logo:
	suba.l	a3,a3				; (no GfxBase yet: no text)
	ifd	PACKED
	suba.l	a2,a2				; (none yet: the copier moves it, if any)
	endc
	move.l	#LOGO_MEM,d0
	move.l	#MEMF_CHIP|MEMF_CLEAR,d1
	jsr	_LVOAllocMem(a6)
	tst.l	d0
	ifnd	BOXLOGO
	beq.b	.none				; no logo, still boot
	else
	beq.w	.none
	endc
	movea.l	d0,a2
	ifd	BOXLOGO
	movea.l	a5,a1				; the logo file
	move.w	#CMD_READ,IO_COMMAND(a1)
	move.l	#LOGO_READ,IO_LENGTH(a1)
	move.l	a2,IO_DATA(a1)
	move.l	#LOGO_OFS,IO_OFFSET(a1)
	jsr	_LVODoIO(a6)
	tst.b	IO_ERROR(a1)
	bne.w	.none
	lea	LOGO_COPLEN(a2),a0		; its planes into the list's first moves
	movea.l	a2,a1
	moveq	#3-1,d1
.pp:	move.l	a0,d0
	move.w	d0,6(a1)
	swap	d0
	move.w	d0,2(a1)
	addq.l	#8,a1
	lea	LOGO_PLANE(a0),a0
	dbf	d1,.pp
	lea	LOGO_TEXT(a2),a0		; the text strip
	move.l	a0,d0
	move.w	d0,LOGO_TEXTPT+6(a2)
	swap	d0
	move.w	d0,LOGO_TEXTPT+2(a2)
	else
	lea	logo(pc),a0
	lea	32*40+12(a2),a1			; row 32, x = 96, as the original
	moveq	#12-1,d0
.row:	moveq	#8-1,d1
.wd:	move.w	(a0)+,(a1)+
	dbf	d1,.wd
	lea	24(a1),a1
	dbf	d0,.row
	lea	copper(pc),a0
	lea	LOGO_SCREEN(a2),a1
	move.w	#(copper_end-copper)/2-1,d0
.cop:	move.w	(a0)+,(a1)+
	dbf	d0,.cop
	move.l	a2,d0
	move.w	d0,LOGO_SCREEN+6(a2)		; BPL1PTL
	swap	d0
	move.w	d0,LOGO_SCREEN+2(a2)		; BPL1PTH
	endc
	lea	gfxname(pc),a1			; graphics.library reloads COP1LC from its
	moveq	#0,d0				; LOF/SHF lists every VBL: point them at ours
	jsr	_LVOOpenLibrary(a6)
	tst.l	d0
	beq.b	.nogfx
	movea.l	d0,a1
	lea	LOGO_SCREEN(a2),a0
	move.l	a0,gb_LOFlist(a1)
	move.l	a0,gb_SHFlist(a1)
	movea.l	a1,a3				; (GfxBase, for xram's text)
.nogfx:	lea	$dff000,a0
	move.w	#$0020,$96(a0)			; sprite DMA off (no pointer)
	move.w	#$8380,$96(a0)			; master, bitplane, copper DMA on (Kickstart
						; blanks its display before the bootblock runs)
	pea	LOGO_SCREEN(a2)
	move.l	(a7)+,$80(a0)			; COP1LC
	move.w	d0,$88(a0)			; COPJMP1
.none:	rts

; Extra RAM (build.py: -DXRAM for the plus disk and up, which use it): a2 = logo screen,
; a3 = GfxBase (0: no text).
	ifd	XRAM
xram:	move.l	a5,-(a7)			; (the trackdisk request)
	clr.l	XRAM_SIZE.w
	clr.l	XRAM_BASE.w
	move.l	#MEMF_FAST|MEMF_LARGEST,d1
	jsr	_LVOAvailMem(a6)
	cmp.l	#XRAM_MIN,d0
	ifnd	XCHIP
	bcs.w	.r
	else					; the remaster (XCHIP): none, its chip RAM above 512 KB,
	bcc.b	.fast				; if any (the game takes it then: cache.i cache_chip),
	move.l	MaxLocMem(a6),d4		; said too (Exec: the top of chip RAM)
	sub.l	#$80000,d4
	bhi.b	.txt
	bra.w	.r
.fast:
	endc
	move.l	d0,d4
	moveq	#MEMF_FAST,d1
	jsr	_LVOAllocMem(a6)
	tst.l	d0
	beq.w	.r
	move.l	d0,XRAM_BASE.w
	move.l	d4,XRAM_SIZE.w
.txt:	move.l	a3,d0
	beq.w	.r
	lea	-(RP_SIZE+BM_SIZE+20)(a7),a7	; RastPort, BitMap, text
	lea	RP_SIZE+BM_SIZE+20(a7),a1	; the text, built backwards from its end
	moveq	#'K',d1
	moveq	#10,d0
	lsr.l	d0,d4				; KB ...
	cmp.l	#10000,d4
	bcs.b	.dig
	lsr.l	d0,d4				; ... or MB
	moveq	#'M',d1
.dig:	move.b	d1,-(a1)
.d:	divu.w	#10,d4
	swap	d4
	add.b	#'0',d4
	move.b	d4,-(a1)
	clr.w	d4
	swap	d4
	tst.w	d4
	bne.b	.d
	lea	xtext_end(pc),a0
	moveq	#xtext_end-xtext-1,d0
.t:	move.b	-(a0),-(a1)
	dbf	d0,.t
	movea.l	a1,a5				; (a5: trackdisk request, saved below)
	exg	a3,a6				; graphics.library
	lea	RP_SIZE(a7),a0
	moveq	#1,d0
	move.l	#TEXT_W,d1
	moveq	#TEXT_H,d2
	jsr	_LVOInitBitMap(a6)
	lea	RP_SIZE(a7),a0
	ifnd	BOXLOGO
	move.l	a2,8(a0)			; bm_Planes[0]: the logo screen
	else
	pea	LOGO_TEXT(a2)			; bm_Planes[0]: the text strip
	move.l	(a7)+,8(a0)
	endc
	movea.l	a7,a1
	jsr	_LVOInitRastPort(a6)
	lea	RP_SIZE(a7),a0
	move.l	a0,4(a7)			; rp_BitMap
	lea	RP_SIZE+BM_SIZE+20(a7),a0
	suba.l	a5,a0
	move.w	a0,d4				; length
	movea.l	a7,a1				; centred, by the font's own widths (KS 1.2's
	movea.l	a5,a0				; ROM font is 10 pixels wide: user)
	move.w	d4,d0
	jsr	_LVOTextLength(a6)
	neg.w	d0
	add.w	#TEXT_W,d0
	lsr.w	#1,d0
	moveq	#TEXT_Y,d1
	movea.l	a7,a1
	jsr	_LVOMove(a6)
	movea.l	a7,a1
	movea.l	a5,a0
	moveq	#0,d0
	move.w	d4,d0
	jsr	_LVOText(a6)
	exg	a3,a6
	lea	RP_SIZE+BM_SIZE+20(a7),a7
.r:	movea.l	(a7)+,a5
	rts

xtext:	dc.b	'EXTRA RAM: '
xtext_end:
	even
	endc

gfxname: dc.b	'graphics.library',0
	even

	ifnd	BOXLOGO
copper:	dc.w	$00e0,0,$00e2,0			; BPL1PT, patched
	dc.w	$008e,$2c81,$0090,$f4c1		; DIWSTRT/STOP
	dc.w	$0092,$0038,$0094,$00d0		; DDFSTRT/STOP
	dc.w	$0100,$1200,$0102,0		; 1 bitplane (BPLCON2: sprites are off)
	dc.w	$0108,0,$0180,$0000,$0182,$0777
	dc.w	$4001,$fffe,$0182,$004f		; Tiertex's gradient
	dc.w	$4a01,$fffe,$0182,$006f
	dc.w	$4b01,$fffe,$0182,$008f
	dc.w	$4c01,$fffe,$0182,$00af
	dc.w	$4d01,$fffe,$0182,$00ef
	dc.w	$4e01,$fffe,$0182,$00ff
	dc.w	$4f01,$fffe,$0182,$02ff
	dc.w	$5001,$fffe,$0182,$04ff
	dc.w	$5101,$fffe,$0182,$06ff
	dc.w	$5201,$fffe,$0182,$08ff
	dc.w	$5301,$fffe,$0182,$0aff
	dc.w	$5401,$fffe,$0182,$0cff
	dc.w	$5601,$fffe,$0182,$0eff
	dc.w	$5801,$fffe,$0182,$0fff		; below the logo: white (the text)
	dc.w	$6401,$fffe,$0100,$0200		; below the text: no bitplanes
	dc.w	$ffff,$fffe
copper_end:
logo:	incbin	"logo.bin"			; 128 x 12, 1 bitplane
	endc

super:	lea	$dff000,a0
	move.w	#$7fff,d0			; (in registers: the bootblock's 1024 bytes are
	moveq	#0,d1				; full with Tiertex's logo and the extra RAM's text)
	move.w	d0,$9a(a0)			; INTENA: all off
	move.w	d0,$9c(a0)			; INTREQ: clear
	ifnd	PACKED
	move.w	d0,$96(a0)			; DMACON: all off
	else
	move.w	#$7c7f,$96(a0)			; DMACON: all off but the display's (the remaster: the logo
	endc					; stays on through the unpacking and the game's start)
	move.w	d1,$180(a0)			; black
	move.w	#$2700,sr
	move.b	#$7f,$bfed01			; CIA-A ICR: all off ...
	move.b	#$88,$bfed01			; ... except serial port (keyboard)
	move.b	#$7f,$bfdd00			; CIA-B ICR: all off
	btst	#0,AttnFlags+1(a6)		; 68010 or later?
	beq.b	.cpu0
	moveq	#0,d0
	dc.l	$4e7b0801			; movec d0,vbr
	cmpi.w	#37,LIB_VERSION(a6)
	bcc.b	.cpu0				; caches already off via CacheControl
	btst	#1,AttnFlags+1(a6)		; KS 1.x on a 68020/030
	beq.b	.cpu0
	dc.l	$4e7b0002			; movec d0,cacr: caches off
.cpu0:	move.w	d1,$1fc(a0)			; FMODE: OCS fetch (AGA)
	move.w	#$0c00,$106(a0)			; BPLCON3 (ECS/AGA)
	move.w	#$0011,$10c(a0)			; BPLCON4 (AGA)
	lea	copier(pc),a0
	lea	$100.w,a1
	moveq	#(copier_end-copier)/2-1,d0
.c:	move.w	(a0)+,(a1)+
	dbf	d0,.c
	movea.l	a4,a0				; image
	ifnd	PACKED
	lea	$800.w,a1
	move.w	#GAME_LEN/4-1,d0
	endc
	jmp	$100.w

	ifnd	PACKED
copier:	move.l	(a0)+,(a1)+			; dest < src, so an ascending copy is safe
	dbf	d0,copier
	else
PK_TOP		equ	$80000			; (the first 512 KB's end: any machine's chip RAM)
LOGO_AT		equ	$30000			; the logo kept there (src/title_res.i: the same)
PK_AT		equ	(PK_TOP-GAME_LEN)&~1
copier:	lea	PK_AT,a1			; the packed image to the top: down from its end if
	move.l	#GAME_LEN,d0			; that is above it, else up
	cmpa.l	a0,a1
	bcs.b	.up
	adda.l	d0,a0
	adda.l	d0,a1
.dn:	move.b	-(a0),-(a1)
	subq.l	#1,d0
	bne.b	.dn
	bra.b	.un
.up:	move.b	(a0)+,(a1)+
	subq.l	#1,d0
	bne.b	.up
.un:
	ifd	BOXLOGO
	lea	LOGO_AT,a1			; the logo, if any, out of the unpacking's way (the
	move.l	a2,d1				; remaster: user 2026-11-11, src/title_res.i LOGO_AT), its
	beq.b	.lgn				; pointers moved with it, its list on from the next frame
	neg.l	d1
	add.l	a1,d1
	move.w	#LOGO_MEM/2-1,d0
.lgc:	move.w	(a2)+,(a1)+
	dbf	d0,.lgc
	lea	LOGO_AT,a1
	lea	logo_ptrs(pc),a3
	moveq	#4-1,d2
.lgp:	move.w	(a3)+,d0
	move.w	2(a1,d0.w),d3
	swap	d3
	move.w	6(a1,d0.w),d3
	add.l	d1,d3
	move.w	d3,6(a1,d0.w)
	swap	d3
	move.w	d3,2(a1,d0.w)
	dbf	d2,.lgp
	bra.b	.lgs
	endc
.lgn:	move.l	#$fffffffe,LOGO_AT		; (none: an empty list, black)
.lgs:	move.l	#LOGO_AT,$dff080
	lea	PK_AT,a0			; unpacked to $800 (dz.i dz_out's loop)
	movea.l	a0,a7				; (the stack below it: at $80000, .more's bsr wrote over
						; the packed image's last bytes: the game's last bytes wrong)
	lea	$800.w,a1
	lea	$800+GAME_ULEN,a2
.seq:	moveq	#0,d0				; a token: literals (high nibble), match - 3 (low)
	move.b	(a0)+,d0
	move.w	d0,d1
	lsr.w	#4,d0
	beq.b	.m
	cmp.w	#15,d0
	bne.b	.lc
	bsr.b	.more
.lc:	subq.w	#1,d0
.l:	move.b	(a0)+,(a1)+
	dbf	d0,.l
.m:	cmpa.l	a2,a1
	bcc.b	.go
	moveq	#0,d2				; the match: 2 bytes back, its length
	move.b	(a0)+,d2
	lsl.w	#8,d2
	move.b	(a0)+,d2
	movea.l	a1,a3
	suba.l	d2,a3
	andi.w	#15,d1
	move.w	d1,d0
	cmp.w	#15,d0
	bne.b	.mc
	bsr.b	.more
.mc:	addq.w	#3-1,d0
.c:	move.b	(a3)+,(a1)+
	dbf	d0,.c
	bra.b	.seq
.more:	moveq	#0,d2
.mb:	move.b	(a0)+,d2
	add.w	d2,d0
	cmp.b	#255,d2
	beq.b	.mb
	rts
.go:
	endc
	lea	$7f8.w,a7
	move.w	#$2000,sr
	jmp	$800.w
	ifd	PACKED
	ifd	BOXLOGO
logo_ptrs:	dc.w	0,8,16,LOGO_TEXTPT	; its list's pointer moves: planes 1-3, the text strip
	endc
	endc
copier_end:

	dcb.b	1024-*,0
