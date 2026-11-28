	ifne	RES_PART
	even
; content.i - content additions (CONTENT builds: hkm_enhanced, hkm_enhanced). Requires QOL.
; Disclaimer page in the attract cycle, scores and disclaimer in one step under the logo,
; blinking "PRESS FIRE TO START". Assembled into the free gap after qol.i.

; ---- Disclaimer page in the title / high-score cycle ---------------------------------------
; The high-score screen (L_000f54) scrolls 12 lines of 25 characters in from alternating
; sides. The disclaimer is a second page through the same routine: text_page and pause_len
; (low memory, after trackload.i) select the page. Characters: $20-$5F (capitals only). Lines of
; 32 characters on the credits, the disclaimer and the scores (user: room for the longer lines and
; the games' modes); 25 for the name entry, which Tiertex's code does on the table itself
; (page_geom: page_cols, page_x, page_clip).
; Attract-loop hold times (each 2 s longer than the original or the first enhanced cut).
; Title ticks are 115 lines, page ticks 112 lines; a 50 Hz frame is 313 lines.
TITLE_HOLD	equ	772			; title picture: 5.7 s (original 500 = 3.7 s)
SCORES_PAUSE	equ	580			; scores page pause: 4.2 s (original 300 = 2.1 s)
DISCLAIMER_PAUSE equ	1380			; disclaimer page pause: 9.9 s (was 1100 = 7.9 s)
CREDITS_PAUSE	equ	1100			; credits page pause: 7.9 s
	endc
	ifne	OVL_PART
	even

; After a page has scrolled out, in place of "bsr L_001ca8 / clr.w ($44e).l / bra L_000e48".
; Credits -> disclaimer -> scores straight away (the logo stays: user's order); scores -> fade ->
; title. After a game with a new high score the cycle starts with the scores (name entry).
page_done:
	clr.w	($44e).l
	cmpi.l	#credits_text,(text_page).w
	beq.b	.discl
	cmpi.l	#disclaimer_text,(text_page).w
	bne.b	.title
	ifnd	AV
	bsr.b	select_scores_page
	else
	bsr.w	select_scores_page		; (the remaster: demo_try past them)
	endc
	jmp	(L_000f54).l
.discl:	move.l	#disclaimer_text,(text_page).w
	move.w	#DISCLAIMER_PAUSE,(pause_len).w
	jsr	(page_geom).l
	jmp	(L_000f54).l
.title:	jsr	(L_001ca8).l			; fade, as the original did before the title
	ifnd	AV
	bsr.b	select_first_page		; ready for the next cycle
	else
	bsr.w	select_first_page
	endc
	bsr.w	show_bio			; one character bio per cycle
	tst.w	d0
	bne.b	.start
	ifd	AV
	bsr.b	demo_try			; (then its demo fight)
	bne.b	.start
	tst.w	(opt_demo).l
	beq.b	.t
	jmp	(L_000e48+4).l			; (the title faded in already: not blacked first, L_0015ca)
.t:
	endc
	jmp	(L_000e48).l
.start:	rts					; fire on the bio page: start the game (as the
						; scroller's fire does: back to L_000e18's caller)

	ifd	AV
; The bio page's demo fight (user 2026-11-11; DEMO FIGHTS on: menu.i, demo_res.i; its file and its loads:
; show_bio, show_page), the title and the fx sheet back. ne: a press, the main menu next.
demo_try:
	moveq	#0,d0
	ifnd	ST
	tst.w	(opt_demo).l
	beq.b	.r
	else					; (the ST: not yet: their file's place, the sounds' pool, is the ST's
	bra.b	.r				; screen and kernel now, samples.i; demo.i drives the copper)
	endc
	movem.l	d1-d7/a0-a6,-(a7)
	jsr	(DM_RUN).l			; (its files loaded and the page faded out: show_page)
	move.w	d0,-(a7)
	jsr	(av_attract).l
	move.w	(a7)+,d0
	movem.l	(a7)+,d1-d7/a0-a6
.r:	tst.w	d0
	rts
	endc

; The cycle's first page: the credits, or (name entry, $44e) the scores at once.
select_first_page:
	tst.w	($44e).l
	bne.b	select_scores_page
	move.l	#credits_text,(text_page).w
	move.w	#CREDITS_PAUSE,(pause_len).w
	jmp	(page_geom).l

select_scores_page:				; (scores.i)
	jmp	(scores_page).l
	endc
	ifne	RES_PART
	even

; ---- Blinking "PRESS FIRE TO START" on the scores / disclaimer pages ----------------------
PROMPT_OFFSET	equ	192*40+12		; row 192 (below the 12 text lines), x = 96
PROMPT_BLINK	equ	32			; frames on, frames off
PROMPT_ROWS	equ	192*40+12		; cached area: rows 192-199, bytes 12-31 (x 96-255),
	endc
	ifne	OVL_PART
	even
						; all 4 planes: 4 x 8 x 20 = 640 bytes

; Scroll step (from qol.i page_step, registers saved there): draw the prompt into the frame
; about to be shown (the scroller has just cleared that area).
step_prompt:
	bsr.b	prompt_phase			; d0 = 1 if the prompt should be visible
	move.b	d0,prompt_shown
	beq.b	.done
	movea.l	($404).l,a0			; frame being drawn
	bsr.w	draw_prompt
.done:	rts

; Pause loop (from qol.i page_pause, registers saved there): nothing is redrawn, so blink
; on the displayed frame.
pause_prompt:
	bsr.w	prompt_phase
	cmp.b	prompt_shown(pc),d0
	beq.b	.done
	move.b	d0,prompt_shown
	movea.l	($408).l,a0			; frame on display
	tst.b	d0
	beq.b	.off
	bsr.w	draw_prompt
	bra.b	.done
.off:	bsr.w	clear_prompt
.done:	rts

prompt_phase:					; d0 = 0 during name entry or the "off" phase
	moveq	#0,d0
	tst.w	($44e).l
	bne.b	.r
	move.l	vbl_count(pc),d0
	and.l	#PROMPT_BLINK,d0
	seq	d0
	and.l	#1,d0
.r:	rts

draw_prompt:					; a0 = screen
	tst.b	(prompt_cached).l
	bne.b	.copy
	move.l	a0,-(a7)			; first time: render with the game's text routine
	adda.l	#PROMPT_OFFSET,a0
	lea	prompt_text(pc),a1
	move.w	#$ff,d7				; even column (as the line routine sets it)
	jsr	(L_001696).l
	movea.l	(a7)+,a0
	adda.l	#PROMPT_ROWS,a0			; ... then keep a copy of what it drew
	lea	prompt_cache(pc),a1
	moveq	#4-1,d1
.cp:	movea.l	a0,a2
	moveq	#8-1,d2
.cr:	move.l	(a2)+,(a1)+
	move.l	(a2)+,(a1)+
	move.l	(a2)+,(a1)+
	move.l	(a2)+,(a1)+
	move.l	(a2)+,(a1)+
	lea	40-20(a2),a2
	dbf	d2,.cr
	adda.l	#$1f40,a0
	dbf	d1,.cp
	st	prompt_cached
	bsr.b	prompt_colours
	suba.l	#4*$1f40+PROMPT_ROWS,a0		; (back to the screen) and shown so
.copy:	adda.l	#PROMPT_ROWS,a0			; later: copy it (about 7 lines on a 68000,
	lea	prompt_cache(pc),a1		; against about 80 for the text routine)
	moveq	#4-1,d1
.p:	movea.l	a0,a2
	moveq	#8-1,d2
.r:	move.l	(a1)+,(a2)+
	move.l	(a1)+,(a2)+
	move.l	(a1)+,(a2)+
	move.l	(a1)+,(a2)+
	move.l	(a1)+,(a2)+
	lea	40-20(a2),a2
	dbf	d2,.r
	adda.l	#$1f40,a0
	dbf	d1,.p
	rts

; The cached prompt in lighter colours than the page's text (user): in the pages' palette (the fx
; sheet's) the font's letters are 12 ($007) on a shading of 5 ($005); the prompt's become 15 (white)
; and 3 ($567).
prompt_colours:
	movem.l	d0-d6/a1,-(a7)
	lea	prompt_cache(pc),a1
	move.w	#8*20-1,d6			; each byte of each plane-0 row (the planes 160 apart)
.b:	move.b	(a1),d0
	move.b	160(a1),d1
	move.b	320(a1),d2
	move.b	480(a1),d3
	move.b	d0,d4				; 12 (planes 2, 3) -> 15
	or.b	d1,d4
	not.b	d4
	and.b	d2,d4
	and.b	d3,d4
	move.b	d1,d5				; 5 (planes 0, 2) -> 3 (planes 0, 1)
	or.b	d3,d5
	not.b	d5
	and.b	d0,d5
	and.b	d2,d5
	or.b	d4,(a1)
	or.b	d4,160(a1)
	or.b	d5,160(a1)
	not.b	d5
	and.b	d5,320(a1)
	addq.l	#1,a1
	dbf	d6,.b
	movem.l	(a7)+,d0-d6/a1
	rts

clear_prompt:					; a0 = screen: rows 192-199, all 4 planes
	adda.l	#192*40,a0			; (L_001696 draws its 7 glyph rows from the
	moveq	#4-1,d1				; row after a0, i.e. 193-199)
.p:	movea.l	a0,a1
	move.w	#8*40/4-1,d0
.c:	clr.l	(a1)+
	dbf	d0,.c
	adda.l	#$1f40,a0
	dbf	d1,.p
	rts
	endc
	ifne	RES_PART
	even

prompt_text:	dc.b	'PRESS FIRE TO START',0
prompt_shown:	dc.b	0
prompt_cached:	dc.b	0
	even
						; (prompt_cache, scores_copy, disclaimer_text:
						; content_data.i, in the area after the music)

; Enhanced scores / disclaimer pages: A500 frames per scroll step by |scroll offset| / 2.
; With the prompt copied from its cache, the A500 costs are deterministic and match the
; original profile (fixes.i hiscore_pace) except at |offset| 16, which takes 5 frames instead
; of 4 on these pages (measured on the A500 in FS-UAE, 10 of 10 steps).
hiscore_pace_content:
	dc.b	6,6,6,6,6,5,5,5,5,4,4,4,3,3,3,2,2,2,2,2
	even

; ---- Character bios: one page per attract cycle, Kwon .. Merkeva ---------------------------
; Text and layout: content/bios.txt -> content/bios.py -> bios.i (generated by build.py).
; The page uses 5 bitplanes: the intro frame (frame 15, as on the pre-fight screen) in planes
; 1-4 with its sheet's palette (colour 0 black), the text alone in plane 5 (colours 16-31,
; set per line by the copper). Enemy sheets are loaded from disk into the enemy sprite area,
; which is free in attract mode (every game reloads its enemy sheet at the start).
BIO_PLANE5	equ	$2e000			; 8000 bytes in the enemy area, after the sheet
; Work areas of the bio and menu pages, also in the enemy area (free in the attract loop):
bio_copperlist	equ	$30000			; 100 longs: 30 setup moves + 2 per text line + end
						; (menu.i: its first copper list; the second at +$200)
menu_lines	equ	$30400			; menu.i: (row, colour) per text line, -1 = end
menu_stack	equ	$30480			; menu.i: parents (menu.l, selection.w, pad.w)
MENU_PLANE5_B	equ	$32000			; menu.i: the second buffer's text plane
	ifd	AV					; the remaster's bio records (content/bios.py --remaster:
BIO_RECS	equ	$30200			; its frames, its pages' new pictures past them, from
	else						; $32000; the menu's buffers unused during a page)
BIO_RECS	equ	BIO_BUF
	endc
BIO_HOLD	equ	600			; frames on screen (12 s)
BIO_FADE_STEPS	equ	10
	endc
	ifne	OVL_PART
	even

; Called by page_done after the fade. Returns d0 = 1 if fire was pressed (start the game).
show_bio:
	movem.l	d1-d7/a0-a6,-(a7)
	lea	bio_entry(pc),a0		; the records: from the disk (content/bios.py)
	jsr	(disk_load).l
	ifd	AV
	tst.w	(opt_demo).l			; (the demo fight's code: its loads in the page's hold,
	beq.b	.nd				; demo.i)
	lea	(dm_file).l,a0
	jsr	(disk_load).l
.nd:
	endc
	lea	(BIO_RECS).l,a0			; (the table first)
	move.w	bio_index(pc),d0
	lsl.w	#2,d0
	movea.l	(a0,d0.w),a5			; a5 -> record
	clr.b	bio_fire			; (a press from an earlier load is stale)
	move.w	(a5)+,d0			; enemy number, -1 = Kwon
	ifd	AV
	move.l	a5,bio_xlist			; the remaster: the new pictures' parts it shows, loaded
	move.w	(a5)+,d7			; after the sheet (bio_xload)
	mulu.w	#12,d7
	adda.w	d7,a5
	move.l	a5,-(a7)
	tst.w	d0
	endc
	bmi.b	.kwon
	st	bio_loading
	lea	(load_table_enemy).l,a0
	mulu.w	#10,d0
	adda.w	d0,a0
	jsr	(load_pi1).l			; sheet -> $25fde (pixels $26000), via the back screen
	ifd	AV
	bsr.w	bio_xload
	move.l	(a7)+,a5
	endc
	sf	bio_loading
	lea	($26000).l,a3
	sf	page_packed			; (a sheet, as loaded)
	bra.b	.loaded
.kwon:
	ifd	AV
	st	bio_loading			; the remaster: his sheet, as the others' (memory.i:
	lea	(D_001d8e).l,a0			; his packed frames are not kept in the attract)
	jsr	(load_pi1).l			; (-> $39FDE, pixels $3A000)
	bsr.w	bio_xload			; (his new pictures' parts, where the others' sheet loads:
	move.l	(a7)+,a5			; content/bios.py KWON_XBUF; user 2026-11-14)
	sf	bio_loading
	lea	($3a000).l,a3
	sf	page_packed
	bra.b	.loaded
	endc
	ifd	SLOTS
	tst.w	(slot_loaded).l			; slots: after a game that left another fighter
	beq.b	.kin				; in slot 1, Kwon back (his page reads him there)
	movem.l	d0-d1,-(a7)
	moveq	#0,d0
	moveq	#0,d1
	jsr	(pack_slot).l
	movem.l	(a7)+,d0-d1
.kin:
	endc
	lea	(KWON_DIR).l,a3			; Kwon is in memory, packed (pack.i)
	st	page_packed
.loaded:
	tst.b	bio_fire			; fire during the load: no page
	bne.b	.fire
	bsr.w	show_page
	bra.b	.next
.fire:	bsr.w	page_restore
	moveq	#1,d0
.next:	move.w	bio_index(pc),d1		; next cycle: the next character
	addq.w	#1,d1
	cmp.w	#BIO_COUNT,d1
	bcs.b	.idx
	moveq	#0,d1
.idx:	move.w	d1,bio_index
	movem.l	(a7)+,d1-d7/a0-a6
	rts
	endc
	ifne	RES_PART
	even

; ---- After-fight story pages (content/defeats.txt -> defeats.i) -------------------------------
; The page is drawn in the screen's own 4 bitplanes, with the beaten fighter's palette (copied:
; the next enemy's load replaces the sheet): its brightest colour for the text, its warmest for
; the name. So it needs no memory of its own and can stay on display while the next fight loads:
; it is in the front screen ($408), and the game loads through the back one into the enemy area.
; The page waits for a fresh fire press (bio_vbl) or STORY_HOLD frames; then the next fight loads
; behind it, and story_after_load (after the load, before the pre-fight jingle) fades it out.
; Merkeva's page and the ending, with no fight after them, fade out at once.
; (A 5-plane page like the bio pages would need 8 KB the load does not touch: see NOTES.)
STORY_HOLD	equ	20*50			; frames before a page moves on by itself (20 s)
STORY_NAME	equ	$fc4			; bios.py colour of name items (-> the warm colour)
	endc
	ifne	OVL_PART
	even

; d0 = page (0-9: the enemy just beaten, 10: the ending, after Merkeva's), d1 = 1: fade it out
; after the wait (else it stays on display through the next fight's load: story_after_load).
show_defeat:
	movem.l	d0-d7/a0-a6,-(a7)
	ifd	AV
	move.w	#-1,(pl_char).l			; the story's next fighter read ahead while it is read
	tst.w	(game_mode).l			; (preload.i pl_page: with extra RAM)
	bne.b	.np
	cmp.w	#8,d0				; (after Merkeva's the ending)
	bhi.b	.np
	move.w	d0,(pl_char).l
	addq.w	#2,(pl_char).l			; (the page's fighter's character + 1)
.np:
	endc
	move.b	d1,story_inline
	move.l	#STORY_HOLD,story_hold
	lea	defeat_table(pc),a0
	lsl.w	#2,d0
	movea.l	(a0,d0.w),a5
	lea	(ENEMY_DIR).l,a3		; the beaten fighter, still in memory (packed)
	tst.w	(a5)+				; enemy number, -1 = Kwon
	bpl.b	.sheet
	lea	(KWON_DIR).l,a3
.sheet:
	ifd	AV
	jsr	(tx_defeat).l			; (the remaster's: packed, the record unpacked: talk.i tx_buf)
	endc
	bsr.b	story_page
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; a3 = the fighter's frame directory (packed, in its slot), a5 -> a page record after its enemy
; number; story_inline, story_hold set: the page (also talk.i's win pages and endings). Uses all
; registers.
story_page:
	st	page_packed
	lea	-32(a3),a0			; its palette (Atari ST format)
	lea	page_pal(pc),a1
	moveq	#16-1,d0
.pal:	move.w	(a0)+,(a1)+
	dbf	d0,.pal
	movem.l	a3/a5,-(a7)
	cmpi.l	#black_palette,($440).l		; the fight's last screen: fade it out (the
	beq.b	.black				; game's fade ends by clearing both screens)
	jsr	(L_001ca8).l
.black:	movem.l	(a7)+,a3/a5
	bsr.w	story_colours
	movea.l	($408).l,a4			; the front screen, black
	movea.l	a4,a0
	move.w	#4*8000/4-1,d0
.clr:	clr.l	(a0)+
	dbf	d0,.clr
	bsr.w	page_frame
.item:	move.w	(a5)+,d0			; text items: offset, colour, row, string
	bmi.b	.drawn
	move.w	(a5)+,d2
	addq.l	#2,a5
	lea	(a4,d0.w),a1
	movea.l	a5,a0
	move.b	story_text_col(pc),d3
	cmp.w	#STORY_NAME,d2
	bne.b	.txt
	move.b	story_name_col(pc),d3
.txt:	bsr.w	plane4_text
	move.l	a0,d0				; strings are padded to an even address
	addq.l	#1,d0
	and.w	#~1,d0
	movea.l	d0,a5
	bra.b	.item
.drawn:	sf	story_fire
	sf	story_up
	st	story_wait			; (bio_vbl: fire presses from now on)
	moveq	#1,d5
.in:	bsr.w	wait_vbl
	bsr.w	wait_vbl
	bsr.w	story_palette
	addq.w	#1,d5
	cmp.w	#BIO_FADE_STEPS,d5
	bls.b	.in
	move.l	vbl_count(pc),d0
	add.l	story_hold(pc),d0
	move.l	d0,story_deadline
	ifd	AV
	jsr	(pl_page).l			; (preload.i: the next fight's files, a press ends it)
	endc
.w:	bsr.w	wait_vbl			; until a fresh fire press or the deadline
	tst.b	story_fire
	bne.b	.on
	move.l	vbl_count(pc),d0
	sub.l	story_deadline(pc),d0
	bmi.b	.w
.on:	sf	story_wait
	tst.b	story_inline
	beq.b	.later
	bsr.b	story_out
	bra.b	.done
.later:	st	story_view_on			; on display through the load
.done:	rts

; L_0008e8 after the fight's load (hkm.s $8EC, in place of "clr.w ($45a).l"): fade out the page
; kept on display through the load, if any.
story_after_load:
	tst.b	story_view_on
	beq.b	.go
	sf	story_view_on
	movem.l	d0-d7/a0-a6,-(a7)
	bsr.b	story_out
	movem.l	(a7)+,d0-d7/a0-a6
.go:	clr.w	($45a).l			; the replaced instruction
	rts

; Fade the page out (the game's fades then start from black).
story_out:
	moveq	#BIO_FADE_STEPS-1,d5
.o:	bsr.w	wait_vbl
	bsr.w	wait_vbl
	bsr.b	story_palette
	dbf	d5,.o
	bsr.w	wait_vbl			; (the black palette loaded)
	move.l	#black_palette,($440).l
	rts

; d5 = fade step: the page palette at that brightness, posted to the VBL ($444, Atari ST format).
story_palette:
	movem.l	d0/d3/a0-a1,-(a7)
	lea	page_pal(pc),a0
	ifd	AV				; the remaster (user 2026-11-26): colour 0 the same blue on
	move.w	#PF_BG,(a0)			; the defeat pages as on the pre-fight and win screens
	endc					; (talk.i win_scene's page: the fight's, colour 0 black)
	lea	story_pal(pc),a1
	moveq	#16-1,d3
.c:	move.w	(a0)+,d0
	bsr.w	bio_dim				; (scales each gun: ST 0-7 as well)
	move.w	d0,(a1)+
	dbf	d3,.c
	pea	story_pal(pc)
	move.l	(a7),($440).l
	move.l	(a7)+,($444).l
	movem.l	(a7)+,d0/d3/a0-a1
	rts

; The text colours from page_pal: the brightest (r + g + b) for the text, the warmest
; (r + g - 2b, if clearly warm) for the name. Colour 0 (black) excluded.
story_colours:
	movem.l	d0-d6/a0,-(a7)
	lea	page_pal(pc),a0
	moveq	#-1,d4				; best brightness, index
	moveq	#15,d5
	moveq	#2,d6				; best warmth (must beat 2), index = the text's
	moveq	#1,d1
.c:	move.w	d1,d0
	add.w	d0,d0
	move.w	(a0,d0.w),d0
	move.w	d0,d2				; r + g + b
	lsr.w	#8,d2
	and.w	#7,d2
	move.w	d0,d3
	lsr.w	#4,d3
	and.w	#7,d3
	add.w	d3,d2
	and.w	#7,d0
	add.w	d0,d2
	cmp.w	d4,d2
	ble.b	.b
	move.w	d2,d4
	move.w	d1,d5
.b:	sub.w	d0,d2				; r + g - 2b
	sub.w	d0,d2
	sub.w	d0,d2
	cmp.w	d6,d2
	ble.b	.nx
	move.w	d2,d6
	move.b	d1,story_name_col
.nx:	addq.w	#1,d1
	cmp.w	#16,d1
	bcs.b	.c
	move.b	d5,story_text_col
	cmp.w	#2,d6				; nothing warm: the name in the text colour
	bgt.b	.r
	move.b	d5,story_name_col
.r:	movem.l	(a7)+,d0-d6/a0
	rts

; a0 = string (0-terminated), a1 = its first byte in plane 1 of a screen, d3 = colour index:
; draws it with bio_font into the planes of that colour (on black). Returns a0 after the
; terminator.
plane4_text:
	movem.l	d0-d2/d4/a1-a3,-(a7)
.ch:	moveq	#0,d1
	move.b	(a0)+,d1
	beq.b	.end
	sub.w	#$20,d1
	lsl.w	#3,d1
	lea	(bio_font).l,a3
	adda.w	d1,a3
	moveq	#0,d4				; plane
.pl:	btst	d4,d3
	beq.b	.np
	move.w	d4,d0
	mulu.w	#$1f40,d0
	lea	(a1,d0.l),a2
	moveq	#8-1,d2
	move.l	a3,-(a7)
.gl:	move.b	(a3)+,d0
	or.b	d0,(a2)
	lea	40(a2),a2
	dbf	d2,.gl
	movea.l	(a7)+,a3
.np:	addq.w	#1,d4
	cmp.w	#4,d4
	bcs.b	.pl
	addq.l	#1,a1
	bra.b	.ch
.end:	movem.l	(a7)+,d0-d2/d4/a1-a3
	rts

	ifd	AV
; show_bio (the remaster): its page's new pictures' parts into their place (content/bios.py: dest,
; length, disk key each, from bio_xlist).
bio_xload:
	movem.l	d7/a0,-(a7)
	movea.l	bio_xlist(pc),a0
	move.w	(a0)+,d7
	bra.b	.t
.l:	jsr	(disk_load_at).l
	lea	12(a0),a0
.t:	dbf	d7,.l
	movem.l	(a7)+,d7/a0
	rts
	endc

; ---- A page: a frame and its text ---------------------------------------------------------------
; a5 -> record after its enemy number (frame: sheet offset, bytes, rows, screen offset, frame
; number), a4 = screen: the frame into the screen's 4 planes. page_packed clear: a3 = sheet
; pixels (a sheet loaded as is: 40-byte rows, planes $1F40 apart); set: a3 = the fighter's frame
; directory (pack.i: blocks of bytes-per-row x rows, planes one after the other). Returns a5 ->
; the text items.
page_frame:
	movem.l	d0-d7/a0-a4/a6,-(a7)
	ifnd	AV
	move.w	(a5)+,d0			; frame: sheet offset of its top-left byte
	else
	move.l	(a5)+,d0			; (the remaster: a long, past the sheet's pixels a new
	endc					; picture's block: content/bios.py)
	move.w	(a5)+,d1			; bytes per row
	move.w	(a5)+,d2			; rows
	move.w	(a5)+,d3			; screen offset of its top-left byte
	move.w	(a5)+,d4			; frame number
	move.l	#40,page_src_row		; the sheet: rows, planes
	move.l	#$1f40,page_src_plane
	ifd	AV
	cmp.l	#32000,d0			; (a block: its own rows, its planes one after the other)
	bcs.b	.sh
	moveq	#0,d5
	move.w	d1,d5
	move.l	d5,page_src_row
	mulu.w	d2,d5
	move.l	d5,page_src_plane
.sh:
	endc
	tst.b	page_packed
	beq.b	.go
	lsl.w	#2,d4				; packed: its block
	movea.l	(a3,d4.w),a3
	moveq	#0,d0
	move.w	d1,d4
	ext.l	d4
	move.l	d4,page_src_row
	mulu.w	d2,d4
	move.l	d4,page_src_plane
.go:	moveq	#4-1,d7
	ifnd	AV
.plane:	lea	(a3,d0.w),a0
	else
.plane:	lea	(a3,d0.l),a0
	endc
	lea	(a4,d3.w),a1
	move.w	d2,d5
	subq.w	#1,d5
.row:	move.w	d1,d6
	subq.w	#1,d6
	movea.l	a0,a2
	movea.l	a1,a6
.byte:	move.b	(a2)+,(a6)+
	dbf	d6,.byte
	adda.l	page_src_row(pc),a0
	lea	40(a1),a1
	dbf	d5,.row
	adda.l	page_src_plane(pc),a3
	adda.l	#$1f40,a4
	dbf	d7,.plane
	movem.l	(a7)+,d0-d7/a0-a4/a6
	rts
	endc
	ifne	RES_PART
	even

page_src_row:	dc.l	40
page_src_plane:	dc.l	$1f40
page_packed:	dc.b	0			; page_frame: a3 = a packed frame directory
	endc
	ifne	OVL_PART
	even
	even

; Bio page: a5 -> record after its enemy number, a3 = sheet pixels. 5 bitplanes (text in plane 5,
; a colour per line by the copper). Held BIO_HOLD frames (the remaster: its own, bio_hold), then faded out
; (d0 = 0); fire blacks it
; at once and returns d0 = 1 (start the game).
show_page:
	move.l	($404).l,page_scr		; the page: the back screen and BIO_PLANE5
	move.l	#BIO_PLANE5,page_p5
	move.l	a3,bio_sheet
	movea.l	($404).l,a4			; draw on the back screen ...
	movea.l	a4,a0
	move.w	#4*8000/4-1,d0
.c1:	clr.l	(a0)+
	dbf	d0,.c1
	lea	(BIO_PLANE5).l,a0		; ... and the text plane
	move.w	#8000/4-1,d0
.c2:	clr.l	(a0)+
	dbf	d0,.c2
	bsr.w	page_frame
	move.l	a5,bio_items			; text items: offset.w, colour.w, row.w, string, 0
.item:	move.w	(a5)+,d0
	bmi.b	.drawn
	addq.l	#4,a5				; colour and row: used by the copper list
	lea	(BIO_PLANE5).l,a1
	adda.w	d0,a1
	movea.l	a5,a0
	bsr.w	plane5_text
	move.l	a0,d0				; strings are padded to an even address
	addq.l	#1,d0
	and.w	#~1,d0
	movea.l	d0,a5
	bra.b	.item
.drawn:	lea	bio_box(pc),a0			; the animation (content/bios.py): its area,
	move.w	(a5)+,(a0)+			; the intro frame's time, then its frames
	move.w	(a5)+,(a0)+
	move.w	(a5)+,(a0)+
	move.w	(a5)+,bio_wait
	move.l	a5,bio_anim
	moveq	#0,d0				; black, then show it and fade in
	bsr.w	bio_copper
	ifnd	ST
	lea	(bio_copperlist).l,a0
	move.l	a0,($dff080).l
	else					; (the ST: the page and its text copied to the ST's screen)
	bsr.w	bio_st_rows
	moveq	#0,d0
	move.w	#200,d1
	bsr.w	bio_st_page
	endc
	moveq	#1,d6
.in:	bsr.w	wait_vbl
	bsr.w	wait_vbl
	move.w	d6,d0
	bsr.w	bio_copper
	addq.w	#1,d6
	cmp.w	#BIO_FADE_STEPS,d6
	bls.b	.in
	ifnd	AV
	move.w	#BIO_HOLD-1,d7
	else
	lea	(BIO_RECS+4*BIO_COUNT).l,a0	; the remaster: the page's own time (content/bios.py
	move.w	bio_index(pc),d7		; bio_hold: by its length, at least 10 s; user)
	add.w	d7,d7
	move.w	(a0,d7.w),d7
	subq.w	#1,d7
	endc
.hold:	bsr.w	wait_vbl
	movem.l	d7/a5,-(a7)			; the game's routines use d0-d7/a3/a6 freely:
	jsr	(L_002146).l			; joystick (and keyboard) -> $400 (builds its bits in d7)
	jsr	(L_000d4c).l			; T-H-U-N-D-E check (debug mode)
	movem.l	(a7)+,d7/a5
	bsr.w	bio_anim_tick
	btst	#4,($401).l
	bne.b	.fire
	ifd	AV
	tst.w	(opt_demo).l			; a demo fight next (demo.i): its files loaded behind the
	beq.b	.nl				; page from the animation's last pose (user), in the hold
	tst.l	bio_anim
	bne.b	.nl
	jsr	(DM_LOAD).l			; (d0: its frames, d1: a press meanwhile)
	tst.b	d1
	bne.b	.fire
	sub.w	d0,d7
	bmi.b	.held
.nl:
	endc
	dbf	d7,.hold
	ifd	AV
.held:	tst.w	(opt_demo).l
	beq.b	.fo
	jsr	(DM_OUT).l			; (the loads' rest, if any; the page faded out)
	tst.b	d1
	bne.b	.fire
	moveq	#0,d0
	rts
.fo:
	endc
	moveq	#BIO_FADE_STEPS-1,d6
.out:	bsr.w	wait_vbl
	bsr.w	wait_vbl
	move.w	d6,d0
	bsr.w	bio_copper
	dbf	d6,.out
	moveq	#0,d0
	bra.b	.done
.fire:
	ifd	AV
	tst.w	(opt_demo).l			; (the demo's loads undone: demo.i)
	beq.b	.fa
	jsr	(DM_ABORT).l
.fa:
	endc
	moveq	#0,d0				; black: the game draws into this screen next
	bsr.w	bio_copper
	moveq	#1,d0
.done:	bra.w	page_restore

; ---- The bio page's animation (content/bios.py: walk, two attacks, the win pose) --------------
; Each frame of the hold: when the shown frame's time is up, the next one, drawn while the beam is
; below the figure (no second screen): what the new frame does not cover cleared (planes 1-4;
; the text is in plane 5), then the frame copied a word at a time (the figure starts on a word).
bio_anim_tick:
	tst.l	bio_anim
	beq.b	.r
	subq.w	#1,bio_wait
	bne.b	.r
	movem.l	d0-d7/a0-a6,-(a7)
	movea.l	bio_anim(pc),a5
	bsr.w	bio_beam
	movea.l	bio_sheet(pc),a3
	movea.l	page_scr(pc),a4
	bsr.w	anim_frame
	ifd	ST				; (the ST: the area's rows copied again)
	moveq	#0,d0
	move.w	bio_box(pc),d0
	divu.w	#40,d0
	move.w	bio_box+4(pc),d1
	bsr.w	bio_st_page
	endc
	move.w	(a5)+,bio_wait			; its time (0: to the end of the page)
	beq.b	.end
	move.l	a5,bio_anim
	bra.b	.x
.end:	clr.l	bio_anim
.x:	movem.l	(a7)+,d0-d7/a0-a6
.r:	rts

bio_beam:					; wait for the beam to pass the area's last row
	ifd	ST				; (the ST: the new frame is drawn out of sight and copied after)
	rts
	else
	moveq	#0,d1
	move.w	bio_box(pc),d1
	divu.w	#40,d1
	add.w	bio_box+4(pc),d1
	add.w	#$2c,d1				; (display line $2C = row 0)
.w:	move.w	($dff004).l,d0
	andi.w	#1,d0
	lsl.w	#8,d0
	move.b	($dff006).l,d0
	cmp.w	d1,d0
	bcs.b	.w
	rts
	endc

; a5 -> frame (sheet offset, bytes, rows, screen offset, frame number: as page_frame), a3 = the
; sheet (or a packed directory: page_packed), a4 = the screen. Returns a5 after it.
anim_frame:
	ifnd	AV
	move.w	(a5)+,d0			; source offset
	else
	move.l	(a5)+,d0			; (the remaster: a long, as page_frame's)
	endc
	move.w	(a5)+,d1			; bytes a row (even)
	move.w	(a5)+,d2			; rows
	move.w	(a5)+,d3			; screen offset of its top-left
	move.w	(a5)+,d4			; frame number
	movem.l	d0-d4/a5,-(a7)
	move.w	bio_box(pc),d0			; above it: the area's rows to its top
	move.w	d3,d6
	sub.w	d0,d6
	ext.l	d6
	divu.w	#40,d6
	move.w	bio_box+2(pc),d5
	lea	(a4,d0.w),a1
	bsr.w	anim_clear
	move.w	d1,d0				; beside it: the area right of it
	add.w	d3,d0
	lea	(a4,d0.w),a1
	move.w	bio_box+2(pc),d5
	sub.w	d1,d5
	move.w	d2,d6
	bsr.w	anim_clear
	move.w	d2,d0				; below it: to the area's bottom
	mulu.w	#40,d0
	add.w	d3,d0
	lea	(a4,d0.w),a1
	move.w	bio_box(pc),d6
	ext.l	d6
	divu.w	#40,d6
	add.w	bio_box+4(pc),d6
	move.w	d3,d5
	ext.l	d5
	divu.w	#40,d5
	sub.w	d5,d6
	sub.w	d2,d6
	move.w	bio_box+2(pc),d5
	bsr.w	anim_clear
	movem.l	(a7)+,d0-d4/a5
	moveq	#40,d5				; the frame: source row and plane steps
	move.l	#$1f40,d6
	ifnd	AV
	lea	(a3,d0.w),a0
	else
	lea	(a3,d0.l),a0
	cmp.l	#32000,d0			; (a block, as page_frame's)
	bcs.b	.sh
	move.w	d1,d5
	move.w	d1,d6
	mulu.w	d2,d6
.sh:
	endc
	tst.b	page_packed
	beq.b	.go
	lsl.w	#2,d4				; packed: its block
	movea.l	(a3,d4.w),a0
	move.w	d1,d5
	move.w	d1,d6
	mulu.w	d2,d6
.go:	move.l	a5,-(a7)
	lea	(a4,d3.w),a1
	lsr.w	#1,d1				; words a row
	ifnd	AV
	moveq	#4-1,d7
.plane:	movea.l	a0,a2
	movea.l	a1,a6
	move.w	d2,d4
	subq.w	#1,d4
.row:	move.w	d1,d0
	subq.w	#1,d0
	movea.l	a2,a3
	movea.l	a6,a5
.wd:	move.w	(a3)+,(a5)+
	dbf	d0,.wd
	adda.w	d5,a2
	lea	40(a6),a6
	dbf	d4,.row
	adda.l	d6,a0
	lea	$1f40(a1),a1
	dbf	d7,.plane
	else					; the remaster: a row's 4 planes together, top down (user
	move.w	d2,d4				; 2026-11-06: a wide new picture outlasted the beam, plane
	subq.w	#1,d4				; by plane: a moment in the wrong colours; now at most a row
.row:	movea.l	a0,a2				; old, the next new)
	movea.l	a1,a6
	moveq	#4-1,d7
.pl:	move.w	d1,d0
	subq.w	#1,d0
	movea.l	a2,a3
	movea.l	a6,a5
.wd:	move.w	(a3)+,(a5)+
	dbf	d0,.wd
	adda.l	d6,a2
	lea	$1f40(a6),a6
	dbf	d7,.pl
	adda.w	d5,a0
	lea	40(a1),a1
	dbf	d4,.row
	endc
	movea.l	(a7)+,a5
	rts

anim_clear:					; a1 = top-left, d5 = bytes (even), d6 = rows: 4 planes
	tst.w	d5
	ble.b	.r
	tst.w	d6
	ble.b	.r
	movem.l	d0/d4/a0-a1,-(a7)
	lsr.w	#1,d5
	moveq	#4-1,d4
.pl:	movea.l	a1,a0
	move.w	d6,-(a7)
.row:	move.w	d5,d0
	subq.w	#1,d0
	move.l	a0,-(a7)
.wd:	clr.w	(a0)+
	dbf	d0,.wd
	movea.l	(a7)+,a0
	lea	40(a0),a0
	subq.w	#1,d6
	bne.b	.row
	move.w	(a7)+,d6
	lea	$1f40(a1),a1
	dbf	d4,.pl
	add.w	d5,d5
	movem.l	(a7)+,d0/d4/a0-a1
.r:	rts
	endc
	ifne	RES_PART
	even

bio_anim:	dc.l	0			; the next frame (0: none)
	ifd	AV
bio_xlist:	dc.l	0			; its page's new pictures' parts (bio_xload)
	endc
bio_wait:	dc.w	0			; frames until it
bio_box:	dc.w	0,0,0			; the area: screen offset, bytes, rows
	endc
	ifne	OVL_PART
	even
	even

; Build the page's copper list at brightness d0 (0 = black .. BIO_FADE_STEPS = full).
	ifd	ST
; The ST: the page's palette at that brightness (colour 0 black), posted: the frame's interrupt writes it. The
; text has no plane or colours of its own there: each line takes the palette's colour nearest its own
; (bio_st_rows), merged as the page is copied to the ST's screen (bio_st_page).
bio_copper:
	movem.l	d0-d1/d5/a0/a2,-(a7)
	move.w	d0,d5
	movea.l	bio_sheet(pc),a2
	lea	-32(a2),a2
	lea	story_pal(pc),a0
	moveq	#16-1,d1
	clr.w	(a0)+
	addq.l	#2,a2
	subq.w	#1,d1
.c:	move.w	(a2)+,d0
	bsr.w	bio_dim
	move.w	d0,(a0)+
	dbf	d1,.c
	move.l	#story_pal,($444).l
	movem.l	(a7)+,d0-d1/d5/a0/a2
	rts

; The page's rows' text colours (a byte a row, where the Amiga's list was: bio_copperlist): each text item's 8
; rows its colour's nearest in the page's palette.
bio_st_rows:
	movem.l	d0-d3/a0-a1,-(a7)
	lea	(bio_copperlist).l,a0
	moveq	#200/4-1,d0
.z:	clr.l	(a0)+
	dbf	d0,.z
	movea.l	bio_items(pc),a1
.i:	move.w	(a1)+,d0
	bmi.b	.r
	move.w	(a1)+,d0			; its colour
	bsr.b	bio_near
	move.w	(a1)+,d3			; its row
	lea	(bio_copperlist).l,a0
	adda.w	d3,a0
	moveq	#8-1,d1
.f:	move.b	d0,(a0)+
	dbf	d1,.f
.s:	tst.b	(a1)+				; past the string and its padding
	bne.b	.s
	move.l	a1,d0
	addq.l	#1,d0
	and.w	#~1,d0
	movea.l	d0,a1
	bra.b	.i
.r:	movem.l	(a7)+,d0-d3/a0-a1
	rts

; d0 = an Amiga colour: d0 = the page's palette's colour nearest it (1-15: the guns' differences squared).
bio_near:
	movem.l	d1-d7/a0,-(a7)
	lsr.w	#1,d0
	and.w	#$777,d0			; (the ST's 3 bits)
	movea.l	bio_sheet(pc),a0
	lea	-30(a0),a0			; colour 1
	moveq	#1,d7
	move.w	#$7fff,d6			; the nearest's distance; d5: the nearest
.c:	move.w	(a0)+,d1
	move.w	d0,d2
	moveq	#0,d4
	moveq	#3-1,d3
.g:	move.w	d1,-(a7)
	move.w	d2,-(a7)
	and.w	#7,d1
	and.w	#7,d2
	sub.w	d2,d1
	muls.w	d1,d1
	add.w	d1,d4
	move.w	(a7)+,d2
	move.w	(a7)+,d1
	lsr.w	#4,d1
	lsr.w	#4,d2
	dbf	d3,.g
	cmp.w	d6,d4
	bcc.b	.n
	move.w	d4,d6
	move.w	d7,d5
.n:	addq.w	#1,d7
	cmp.w	#16,d7
	bcs.b	.c
	move.w	d5,d0
	movem.l	(a7)+,d1-d7/a0
	rts

; d0 = the first row, d1 = rows: the page's (page_scr, its text plane) copied to the ST's screen.
bio_st_page:
	movem.l	a0-a2,-(a7)
	movea.l	page_scr(pc),a0
	movea.l	page_p5(pc),a1
	lea	(bio_copperlist).l,a2
	jsr	(ST_PAGE).l
	movem.l	(a7)+,a0-a2
	rts
	else
bio_copper:
	movem.l	d0-d7/a0-a2,-(a7)
	move.w	d0,d5				; brightness
	lea	(bio_copperlist).l,a0
	bsr.w	copper_head
	movea.l	bio_sheet(pc),a2		; sheet palette (Atari ST format) just before
	lea	-32(a2),a2			; its pixels
	bsr.w	copper_palette
	movea.l	bio_items(pc),a1		; per text line: wait for its first row, set
.band:	move.w	(a1)+,d0			; COLOR16 (plane 5 alone) to its colour
	bmi.b	.end
	move.w	(a1)+,d0			; colour
	move.w	(a1)+,d3			; row
	bsr.w	copper_line
.skip:	tst.b	(a1)+				; skip the string and its padding
	bne.b	.skip
	move.l	a1,d0
	addq.l	#1,d0
	and.w	#~1,d0
	movea.l	d0,a1
	bra.b	.band
.end:	move.l	#$fffffffe,(a0)+
	movem.l	(a7)+,d0-d7/a0-a2
	rts

; a0 = copper list: bitplane pointers (planes 1-4: page_scr, plane 5: page_p5), 5 bitplanes,
; no scroll, no modulo.
copper_head:
	movem.l	d0-d2/a1,-(a7)
	movea.l	page_scr(pc),a1
	move.w	#$00e0,d1			; BPL1PTH .. BPL5PTL
	moveq	#5-1,d2
.bpl:	move.l	a1,d0
	tst.w	d2				; the fifth (last): the text plane
	bne.b	.scr
	move.l	page_p5(pc),d0
.scr:	swap	d0
	move.w	d1,(a0)+
	move.w	d0,(a0)+
	addq.w	#2,d1
	swap	d0
	move.w	d1,(a0)+
	move.w	d0,(a0)+
	addq.w	#2,d1
	adda.l	#$1f40,a1
	dbf	d2,.bpl
	move.l	#$01005200,(a0)+		; BPLCON0: 5 bitplanes, colour
	move.l	#$01020000,(a0)+		; BPLCON1
	move.l	#$01080000,(a0)+		; BPL1MOD
	move.l	#$010a0000,(a0)+		; BPL2MOD
	movem.l	(a7)+,d0-d2/a1
	rts

; a0 = copper list, a2 = palette (Atari ST format), d5 = brightness: COLOR00-15 moves.
copper_palette:
	movem.l	d0-d2/a2,-(a7)
	move.w	#$0180,d1
	moveq	#16-1,d2
.pal:	move.w	(a2)+,d0
	add.w	d0,d0				; ST 0-7 -> Amiga 0-14 per gun
	cmp.w	#$0180,d1
	bne.b	.c0
	moveq	#0,d0				; colour 0: black background
.c0:	bsr.w	bio_dim
	move.w	d1,(a0)+
	move.w	d0,(a0)+
	addq.w	#2,d1
	dbf	d2,.pal
	movem.l	(a7)+,d0-d2/a2
	rts

; a0 = copper list, d3 = row, d0 = colour, d5 = brightness: from the line before the row,
; COLOR16 (plane 5 alone) = the colour. Returns a0 at the colour word's end.
copper_line:
	move.w	d3,-(a7)
	add.w	#$2c-1,d3			; display line, one before the text
	lsl.w	#8,d3
	or.w	#$01,d3
	move.w	d3,(a0)+
	move.w	#$fffe,(a0)+
	bsr.w	bio_dim
	move.w	#$01a0,(a0)+
	move.w	d0,(a0)+
	move.w	(a7)+,d3
	rts
	endc					; (ifd ST: the Amiga's lists)

; Back to the game's display after a page with its own copper list: the game's list for the
; screen it considers on display, 4 bitplanes (its copper lists do not set BPLCON0: the game
; wrote it once at start-up), and a black current palette, so that the game's next fade
; starts from black instead of flashing the page that was on display before.
page_restore:
	ifd	ST				; (the ST: the page's raster list off: the game's own display, st_abi.i)
	move.l	a0,-(a7)
	bsr.w	wait_vbl
	suba.l	a0,a0
	jsr	(ST_SHOW).l
	bsr.w	wait_vbl
	move.l	#black_palette,($440).l
	movea.l	(a7)+,a0
	rts
	else
	move.l	a0,-(a7)
	bsr.w	wait_vbl			; a frame of the page's last (black) list first: it
						; loads the colours, which stay for the game's list
	lea	(copper_a).l,a0
	cmpi.l	#$78000,($408).l
	beq.b	.cop
	lea	(copper_b).l,a0
.cop:	move.l	a0,($dff080).l
	bsr.w	wait_vbl			; (the page's list runs to the end of this frame, its
	move.w	#$4200,($dff100).l		; BPLCON0 5 planes too: 4 only once the game's has
	ifd	AV					; (and the game's window: the title's is 236 lines; its own list hands it
	move.w	#$2c81,($dff08e).l		; back at its end, but the menu left idle inside a sub-menu came here
	move.w	#$f4c1,($dff090).l		; with the title's still: a page then showed the 36 rows past its
	endc					; screen, user 2026-11-18, "screen corruption (bottom)"; emu/diw_check.py)
	move.l	#black_palette,($440).l		; taken over; a 68060 got there first: plane 5 left
						; on, reading on through memory: garbage on the title)
	movea.l	(a7)+,a0
	rts
	endc					; (ifd ST)

; a0 = string (0-terminated), a1 = its first byte in the text plane: draws it with bio_font.
; Returns a0 after the terminator, a1 after the last character. Keeps d0/d3-d7.
plane5_text:
	movem.l	d1-d2/a2-a3,-(a7)
.ch:	moveq	#0,d1
	move.b	(a0)+,d1
	beq.b	.end
	sub.w	#$20,d1
	lsl.w	#3,d1
	lea	(bio_font).l,a3
	adda.w	d1,a3
	movea.l	a1,a2
	moveq	#8-1,d2
.gl:	move.b	(a3)+,(a2)
	lea	40(a2),a2
	dbf	d2,.gl
	addq.l	#1,a1
	bra.b	.ch
.end:	movem.l	(a7)+,d1-d2/a2-a3
	rts

; d0 = Amiga colour $0RGB, d5 = brightness 0..BIO_FADE_STEPS -> d0 scaled. Keeps d1-d7.
bio_dim:
	movem.l	d1-d3,-(a7)
	moveq	#0,d3
	moveq	#8,d2				; red, green, blue: shifts 8, 4, 0
.gun:	move.w	d0,d1
	lsr.w	d2,d1
	and.w	#$f,d1
	mulu.w	d5,d1
	divu.w	#BIO_FADE_STEPS,d1		; (remainder in the high word: unused)
	lsl.w	d2,d1
	or.w	d1,d3
	subq.w	#4,d2
	bpl.b	.gun
	move.w	d3,d0
	movem.l	(a7)+,d1-d3
	rts
	endc
	ifne	RES_PART
	even

; VBL (from fixes.i vbl_hook): while a bio sheet loads, catch fire so the press is not lost;
; while a story page is up (including the next fight's load), catch a fresh fire press.
bio_vbl:
	tst.b	bio_loading
	beq.b	.story
	ifnd	ST
	btst	#7,($bfe001).l			; port 2 fire (active low)
	beq.b	.f
	else					; (the ST: the button's bit set while it is down)
	btst	#7,(ST_JOY1).l
	bne.b	.f
	endc
	tst.b	($13de+$65).l			; Right Alt (keyboard fire)
	beq.b	.story
.f:	st	bio_fire
.story:	tst.b	story_wait
	beq.b	.r
	ifnd	ST
	btst	#7,($bfe001).l
	beq.b	.down
	else
	btst	#7,(ST_JOY1).l
	bne.b	.down
	endc
	tst.b	($13de+$65).l
	bne.b	.down
	tst.b	($13de+$44).l			; Return
	bne.b	.down
	st	story_up			; released
	rts
.down:	tst.b	story_up
	beq.b	.r
	st	story_fire			; pressed after a release
.r:	rts

bio_entry:	dc.l	BIO_RECS,BIO_LEN		; the bio pages' records on the disk (build.py)
		dc.w	BIO_TRACK
bio_index:	dc.w	0
bio_sheet:	dc.l	$3a000
bio_items:	dc.l	0
bio_loading:	dc.b	0
bio_fire:	dc.b	0
story_inline:	dc.b	0			; story pages (show_defeat):
story_view_on:	dc.b	0			; shown, held after the next fight's load
story_wait:	dc.b	0			; up: bio_vbl watches fire
story_up:	dc.b	0
story_fire:	dc.b	0
story_text_col:	dc.b	15
story_name_col:	dc.b	15
	even
story_deadline:	dc.l	0
story_hold:	dc.l	STORY_HOLD		; frames the page waits for fire at most
page_pal:	dcb.w	16,0			; the page's palette (ST format)
story_pal:	dcb.w	16,0			; ... at the current fade step
	even
black_palette:	dcb.w	16,0
page_scr:	dc.l	0			; the page shown by copper_head: planes 1-4 ...
page_p5:	dc.l	BIO_PLANE5		; ... and the text plane

	ifnd	AV
; L_000cde, L_000cf4 (enhanced): the scores' lines as Tiertex draws them (L_001696), none in versus (user
; 2026-11-03: no scoring there; the remaster's: hud.i hud_score1 / 2).
vs_score1:
	cmpi.w	#GM_VERSUS,(game_mode).l
	beq.b	vs_none
	movea.l	($404).l,a0
	lea	$1e04(a0),a0
	lea	(D_00083f).l,a1
	move.w	#$ff,d7
	jmp	(L_001696).l
vs_score2:
	cmpi.w	#GM_VERSUS,(game_mode).l
	beq.b	vs_none
	movea.l	($404).l,a0
	lea	$1e18(a0),a0
	lea	(D_00084b).l,a1
	move.w	#$ff00,d7
	jmp	(L_001696).l
vs_none:
	rts
	endc

						; (menu.i, the START GAME / OPTIONS menu: in the
						; freed samples' block, samples.i)
	ifnd	AV
	include	"gameplay.i"			; fight changes: arena, one hit per attack
	endc					; (the remaster: the fight's overlay, ovl_fight.i)
	endc
