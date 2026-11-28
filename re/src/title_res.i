; title_res.i - the remaster's 32-colour title (user 2026-11-11; content/title_data.py, assets/kit/title): its own
; file (src/title.i: code and data, at TI_AT; build.py TITLE_TRACK), loaded with the title's picture (its last
; 200 rows' planes 1-4 at $58000, as before) by memory.i av_attract and, at the boot, ti_boot below. Shown by
; its own copper list: TI_ROWS lines (36 more on top) from the game's first line, 5 planes. Its place, $42000-
; $4E000, is free in the attract (the bio pages end at $40800, Kwon's sheet at $41D00, the preload's files at
; $26000 + 50 KB); a game or a demo fight covers it as the title's, and it comes back with the title.
; Entries (title.i's table): TI_SHOW (hkm.s L_000e48: at once), TI_STICK (the boot: the box logo faded out, the
; loading screen with its sticker faded in), TI_OUT (hkm.s $E30, $EA4: the title faded out, else L_001ca8's
; fade), TI_IN (demo.i dm_end: faded in), and the menu's (menu.i: its buffers' fifth plane, its copper
; lists, its text cut in 5 planes, the START view kept through the game's load in the sounds' pool).
	ifne	RES_PART
TI_AT		equ	$42000			; the title file (title.i), ...
TI_ROOM		equ	$6800			; ... unpacked in place within this
TI_COPT		equ	TI_AT+TI_ROOM		; the title's copper list (1 KB)
TI_COP0		equ	TI_COPT+$400		; the menu's two copper lists (menu.i menu_bufs)
TI_COP1		equ	TI_COP0+$400
TI_P5W0		equ	TI_COP1+$400		; the menu's two buffers' fifth plane (200 rows)
TI_P5W1		equ	TI_P5W0+8000
TI_LOGO		equ	TI_P5W1+8000		; the box logo's copper list as it was (its fade)
TI_END		equ	TI_LOGO+$200
	ifgt	TI_END-$4e000
	fail	"the title's buffers reach the fx sheet ($4E000)"
	endc
LOGO_AT		equ	$30000			; the box logo, kept on screen by the bootblock (boot.s)
MU_BUF		equ	$34000			; the songs' samples' file, unpacked there at the boot (free:
						; past the logo, before the title's file), then copied
MU_ROOM		equ	TI_AT-MU_BUF
	ifnd	ST
SV_P5		equ	snd_pool		; the START view (menu.i start_view): through the game's
SV_TOP		equ	SV_P5+8000		; load, its fifth plane, the top rows and copper list (the
SV_COP		equ	SV_TOP+5*36*40		; one shown, the one as built: its fade) in the sounds'
SV_COPO		equ	SV_COP+$400		; pool, untouched until the pre-fight screen's loads
	else					; (the ST: its raster lists only, in the disk buffer, idle outside
SV_COP		equ	TL_MFMBUF+$1000		; fights past the inflater's tables: trackload.i, inflate.i; no
SV_COPO		equ	SV_COP+$400		; sounds' pool on the ST)
	endc
SV_DIMS		equ	SV_COPO+$400		; (a fade step's colours: menu.i start_copper)
SV_END		equ	SV_DIMS+$400/2

TI_SHOW		equ	TI_AT			; (title.i's entry table)
TI_STICK	equ	TI_AT+4
TI_OUT		equ	TI_AT+8
TI_IN		equ	TI_AT+12
TI_MINIT	equ	TI_AT+16
TI_MCOP		equ	TI_AT+20
TI_MBAND	equ	TI_AT+24
TI_MCUT		equ	TI_AT+28
TI_START	equ	TI_AT+32
	ifd	ST
TI_SVTXT	equ	TI_AT+36		; (the ST's: src/st_title.i)
	endc
	endc

	ifne	OVL_PART
	even
ti_bandrows:	dc.w	MENU_DIM_TOP,MENU_DIM_END	; (the menu's band: title.i's, through build.py's symbols)
ti_file:	dc.l	TI_AT,TI_LEN		; the title's file (build.py: TI_LEN, TITLE_TRACK)
		dc.w	TI_TRACK
mu_file:	dc.l	MU_BUF,MU_LEN		; the songs' samples (build.py: out of the image, a file;
		dc.w	MU_TRACK		; user 2026-11-11: loaded on the loading screen)

; hkm.s $C30, the boot (the box logo still on: the bootblock and hkm.s $BCC leave its copper list running), in
; place of the title's load, its showing and song 1's start: the title's picture and its file, then the
; loading screen faded in (the logo out first), then the songs' samples (the tune: the attract's start,
; L_000e18).
ti_boot:
	movem.l	d0-d7/a0-a6,-(a7)
	lea	(load_table).l,a0		; the title's picture ($58000)
	ifnd	ST
	jsr	(load_pi1).l
	else					; (the ST: a Degas picture is its own screen's format: as it is)
	jsr	(disk_load).l
	endc
	lea	ti_file(pc),a0
	jsr	(disk_load).l
	jsr	(TI_STICK).l
	ifnd	ST				; (the ST: no samples, samples.i)
	lea	mu_file(pc),a0
	jsr	(disk_load).l
	lea	(MU_BUF).l,a0			; (unpacked clear of what follows them, then in place)
	lea	(samples).l,a1
	move.w	#MU_LEN/2-1,d0
.mu:	move.w	(a0)+,(a1)+
	dbf	d0,.mu
	jsr	(ms_boot).l			; (song 1's own: a file, pfload.i)
	endc
	movem.l	(a7)+,d0-d7/a0-a6
	rts
	endc
