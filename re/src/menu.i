	ifne	RES_PART
	even
; menu.i - START GAME / OPTIONS menu over the title picture (CONTENT builds). Included by
; content.i. Fire anywhere in the attract loop opens it: every way out of the attract loop
; leads to hkm.s $860, where attract_menu runs it.
; Menus are data (menu_main, menu_options): a title, a hint line and entries, each with a
; type, a row and a label, plus a submenu or an option variable and its value strings. So
; menus nest (up to MENU_DEPTH) and an option is added as data. The page uses the bio page's
; display: the title picture in planes 1-4 (dimmed by the copper behind the menu), the text in
; plane 5 with a colour per line; the selected line pulses. Double-buffered (screens $70000
; and $78000, text planes BIO_PLANE5 and MENU_PLANE5_B, two copper lists): a change is drawn
; out of sight and shown from the next frame.
; Controls: up/down choose, left/right (or fire) change an option, fire selects, Esc or the
; second fire goes back (from the main menu: to the attract loop). 30 s without input: back
; to the attract loop.

MENU_DIM_TOP	equ	68			; picture rows dimmed behind the menu
MENU_DIM_END	equ	188
MENU_DIM	equ	4			; their brightness (of BIO_FADE_STEPS)
MENU_IDLE	equ	30*50			; frames without input: back to the attract loop
	ifnd	ST
MENU_TITLE_ROW	equ	76
	else					; (the ST's 200-row title: the band from row 74 of the screen, over the
MENU_TITLE_ROW	equ	66			; logo's foot (user 2026-11-19: "I don't care if the dimmed area covers
	endc					; part of the upper logo"); the title 4 display lines after the band's
						; palette, st_title.i TI_SPLIT: a colour's change a line after it was
						; lost, every line's colour then one line early)
	ifnd	ST
MENU_HINT_ROW	equ	176
	else					; (the ST's 200-row title: the menu's band ends above the Tiertex and
MENU_HINT_ROW	equ	156			; GO! logos: user 2026-11-19; atari/title_st.py BAND_ST: the hint its
	endc					; last rows)
MENU_DEPTH	equ	4			; nesting levels
MENU_LABEL_END	equ	19			; option entries: the label ends before this column,
MENU_VALUE_COL	equ	21			; the value starts at this one
COL_TITLE	equ	$fff
COL_ENTRY	equ	$8ac
COL_HINT	equ	$68a
KEY_RETURN	equ	$44

M_START		equ	0			; entry types: start the game (arg: the mode, game_mode)
M_SUB		equ	1			; open the submenu (arg)
M_BACK		equ	2			; back to the parent menu
M_CHOICE	equ	3			; option: arg = its variable (word), values = its strings
M_GREY		equ	4			; (the remaster) an option not offered: shown dim, skipped
COL_GREY	equ	$556
	endc
	ifnd	MENU_ENTRY_MACRO			; (the remaster: defined by its first part)
MENU_ENTRY_MACRO	equ	1

menu_entry	macro				; type, row, label, arg, values
	dc.w	\1,\2
	dc.l	\3,\4,\5
	endm
	endc
	ifne	RES_PART
	even

; ---- Menus ---------------------------------------------------------------------------------
; Menu: title.l (0 = none), hint.l (0 = none), entries.w, then 16 bytes per entry.
menu_main:
	dc.l	0,0
	dc.w	4
	menu_entry	M_START,96,txt_start,GM_STORY,0
	menu_entry	M_START,112,txt_gauntlet,GM_GAUNTLET,0
	menu_entry	M_START,128,txt_versus,GM_VERSUS,0
	menu_entry	M_SUB,144,txt_options,menu_options,0
menu_options:
	ifnd	AV
	dc.l	txt_options,0
	dc.w	3
	menu_entry	M_SUB,104,txt_game,menu_game,0
	menu_entry	M_SUB,120,txt_controls,menu_controls,0
	menu_entry	M_BACK,144,txt_back,0,0
	else
	ifnd	ST				; the remaster (user 2026-11-26): DEMO FIGHTS here, out of GAME (its row
	dc.l	txt_options,txt_options_hint	; CONTINUES'), at the main menu's spacing
	dc.w	4
	menu_entry	M_SUB,96,txt_game,menu_game,0
	menu_entry	M_SUB,112,txt_controls,menu_controls,0
dm_entry:	menu_entry	M_GREY,128,txt_demo,opt_demo,vals_demo	; (M_CHOICE with the extra RAM:
	menu_entry	M_BACK,144,txt_back,0,0			; preload.i demo_init)
	else					; (the ST: under its title, MENU_TITLE_ROW, as the Amiga's are)
	dc.l	txt_options,0
	dc.w	3
	menu_entry	M_SUB,92,txt_game,menu_game,0
	menu_entry	M_SUB,108,txt_controls,menu_controls,0
	menu_entry	M_BACK,132,txt_back,0,0
	endc
	endc
menu_game:
	dc.l	txt_game,txt_options_hint
	ifnd	AV
	dc.w	7
	menu_entry	M_CHOICE,90,txt_gameplay,opt_gameplay,vals_gameplay
	menu_entry	M_CHOICE,101,txt_difficulty,opt_difficulty,vals_difficulty
	menu_entry	M_CHOICE,112,txt_knockdowns,opt_knockdowns,vals_knockdowns
	menu_entry	M_CHOICE,123,txt_recharge,opt_recharge,vals_recharge
	menu_entry	M_CHOICE,134,txt_timing,opt_timing,vals_timing
	menu_entry	M_CHOICE,145,txt_gt_order,opt_gt_order,vals_gt_order
	menu_entry	M_BACK,162,txt_back,0,0
	else					; the remaster: CONTINUES too (user 2026-11-26: 0-3; cont.i), in DEMO
	ifnd	ST				; FIGHTS' row (now in OPTIONS)
	dc.w	8
	menu_entry	M_CHOICE,88,txt_gameplay,opt_gameplay,vals_gameplay
	menu_entry	M_CHOICE,98,txt_difficulty,opt_difficulty,vals_difficulty
	menu_entry	M_CHOICE,108,txt_knockdowns,opt_knockdowns,vals_knockdowns
	menu_entry	M_CHOICE,118,txt_recharge,opt_recharge,vals_recharge
	menu_entry	M_CHOICE,128,txt_timing,opt_timing,vals_timing
	menu_entry	M_CHOICE,138,txt_gt_order,opt_gt_order,vals_gt_order
	menu_entry	M_CHOICE,148,txt_continues,opt_continues,vals_continues
	menu_entry	M_BACK,162,txt_back,0,0
	else					; (the ST: no demo fights, demo.i not brought over: not offered;
	dc.w	8				; user 2026-11-19, "please revise the menu according to the
	menu_entry	M_CHOICE,77,txt_gameplay,opt_gameplay,vals_gameplay	; features that are actually
	menu_entry	M_CHOICE,87,txt_difficulty,opt_difficulty,vals_difficulty	; implemented"; CONTINUES
	menu_entry	M_CHOICE,97,txt_knockdowns,opt_knockdowns,vals_knockdowns	; since 2026-11-26: 10
	menu_entry	M_CHOICE,107,txt_recharge,opt_recharge,vals_recharge	; rows apart as the
	menu_entry	M_CHOICE,117,txt_timing,opt_timing,vals_timing	; Amiga's, within the band of
	menu_entry	M_CHOICE,127,txt_gt_order,opt_gt_order,vals_gt_order	; the 200-row title, BACK
	menu_entry	M_CHOICE,137,txt_continues,opt_continues,vals_continues	; clear of the hint)
	menu_entry	M_BACK,147,txt_back,0,0
dm_entry:	dc.w	M_GREY				; (preload.i demo_init's: never written, no extra RAM)
	endc
	endc
menu_controls:
	dc.l	txt_controls,txt_options_hint
	dc.w	4
	ifnd	ST
	menu_entry	M_CHOICE,100,txt_player1,opt_buttons,vals_buttons
	menu_entry	M_CHOICE,112,txt_player2,opt_buttons2,vals_buttons
	menu_entry	M_CHOICE,124,txt_p2uses,opt_p2port,vals_p2port
	menu_entry	M_BACK,144,txt_back,0,0
	else					; (the ST: under its title, as the Amiga's are)
	menu_entry	M_CHOICE,88,txt_player1,opt_buttons,vals_buttons
	menu_entry	M_CHOICE,100,txt_player2,opt_buttons2,vals_buttons
	menu_entry	M_CHOICE,112,txt_p2uses,opt_p2port,vals_p2port
	menu_entry	M_BACK,132,txt_back,0,0
	endc
	ifnd	AV					; (the remaster's: demo_res.i)
vals_knockdowns: dc.l	txt_carry,txt_best3,txt_best5,0
vals_recharge:	dc.l	txt_tiertex_1p,txt_balanced,txt_off,0
vals_timing:	dc.l	txt_original,txt_turbo,0
vals_buttons:	dc.l	txt_1button,txt_2buttons,0
vals_p2port:	dc.l	txt_keys,txt_keysjoy,0
vals_gt_order:	dc.l	txt_random,txt_fixed,0
vals_gameplay:	dc.l	txt_tiertex,txt_enhanced,0
vals_difficulty: dc.l	txt_balanced,txt_tiertex,0
	endc

; The options (words, together: opt_saved holds a copy of them all). Entering a submenu from
; the main menu saves them; leaving it by BACK, Esc or the second fire keeps the changes; the
; idle timeout inside it restores the copy.
	ifnd	AV
opt_knockdowns:	dc.w	0			; 0 carry over (original), 1 best of three, 2 best of five
	else					; (the remaster: best of three the default, user 2026-11-18)
opt_knockdowns:	dc.w	1
	endc
opt_recharge:	dc.w	1			; 0 Tiertex's (uneven), 1 balanced (default: user), 2 off
opt_timing:	dc.w	TIMING_DEFAULT		; 0 original (10 updates a second), 1 turbo (16.7: engine.i)
opt_buttons:	dc.w	0			; 0 one fire button (the original), 1 two (qol.i fire_input)
opt_gt_order:	dc.w	0			; gauntlet's line-up: 0 random, 1 fixed (slots.i)
opt_gameplay:	dc.w	GAMEPLAY_DEFAULT	; 0 Tiertex's, 1 enhanced (engine.i, qol.i)
opt_difficulty:	dc.w	DIFFICULTY_DEFAULT	; the damage: 0 balanced, 1 Tiertex's (damage.i)
opt_buttons2:	dc.w	0			; player 2's buttons, as opt_buttons (versus.i)
opt_p2port:	dc.w	0			; player 2: 0 the keys, 1 also a joystick in port 1
	ifd	AV
opt_continues:	dc.w	1			; the remaster: a story's or gauntlet's continues (0-3; user 2026-11-26,
	endc					; default 1; cont.i: cont_left)
opt_saved:	dcb.w	OPT_WORDS,0
OPT_WORDS	equ	(opt_saved-opt_knockdowns)/2
	endc
	ifne	OVL_PART
	even

opt_save:					; the options -> opt_saved
	movem.l	d0/a0-a1,-(a7)
	lea	opt_knockdowns(pc),a0
	lea	opt_saved(pc),a1
	bra.b	opt_copy
opt_restore:					; opt_saved -> the options
	movem.l	d0/a0-a1,-(a7)
	lea	opt_saved(pc),a0
	lea	opt_knockdowns(pc),a1
opt_copy:
	moveq	#OPT_WORDS-1,d0
.c:	move.w	(a0)+,(a1)+
	dbf	d0,.c
	movem.l	(a7)+,d0/a0-a1
	rts

; ---- Entry from the attract loop -----------------------------------------------------------
; In place of hkm.s $860 "lea (D_000842).l,a0 / move.b #$30,(a0)+", reached when the attract
; loop (L_000e18) returns on fire: the menu, and the attract loop again until START GAME.
attract_menu:
	ifd	AV
	jsr	(av_attract).l			; the title and the fx sheet back (memory.i)
	endc
	move.w	#-1,(slot_loaded+2).l		; (slot 2's area used meanwhile: slots.i pack_slots)
.menu:	bsr.b	options_menu
	tst.w	d0
	beq.b	.start
	jsr	(L_000e18).l			; the attract loop (returns on fire): its bio pages used
	bra.b	attract_menu			; slot 2's area, a demo's loads the title's (the marks again)
.start:	tst.w	(game_mode).l			; gauntlet: the player's character first
	beq.b	.go
	cmpi.w	#GM_VERSUS,(game_mode).l	; versus: both players' (versus.i)
	bne.b	.gt
	jsr	(versus_pick).l
	bmi.b	.menu
	bra.b	.go
.gt:	moveq	#1,d0
	lea	(sel_title).l,a0
	moveq	#15,d3
	suba.l	a1,a1
	jsr	(char_select).l
	tst.w	d0
	bmi.b	.menu				; (back: the menu again)
	move.w	d0,(gt_char).l
	jsr	(gt_lineup_build).l
.go:
	ifd	AV
	ifnd	ST
	move.w	opt_continues(pc),(cont_left).w	; the remaster: a game's continues (cont.i; the Amiga's
	else					; in a pocket below $8000, the ST's in the resident tail)
	move.w	opt_continues(pc),(cont_left).l
	endc
	endc
	lea	(D_000842).l,a0			; the replaced instructions
	move.b	#$30,(a0)+
	rts

; Returns d0 = 0: start the game, 1: back to the attract loop.
options_menu:
	movem.l	d1-d7/a0-a6,-(a7)
	sf	menu_keep_pic
	cmpi.l	#$58002,($440).l		; from the title picture: it stays on screen
	bne.b	.fade
	st	menu_keep_pic
	bra.b	.black
.fade:	cmpi.l	#black_palette,($440).l		; other pages: fade out (a bio page left by
	beq.b	.black				; fire is black already)
	jsr	(L_001ca8).l
.black:
	ifnd	AV
	lea	($70000).l,a0			; the title picture on both screens
	moveq	#2-1,d1
.scr:	lea	($58022).l,a1
	move.w	#4*8000/4-1,d0
.cp:	move.l	(a1)+,(a0)+
	dbf	d0,.cp
	lea	$8000-4*8000(a0),a0
	dbf	d1,.scr
	else
	jsr	(TI_MINIT).l			; the remaster: the 32-colour title's (title_res.i)
	endc
	move.l	#menu_main,menu_cur
	clr.w	menu_sel
	clr.w	menu_depth
	move.w	#$ffff,menu_prev		; what is held now (the fire that led here) must
	moveq	#0,d5				; be released first
	bsr.w	menu_draw
	moveq	#1,d5
.in:	jsr	(wait_vbl).l
	ifnd	AV
	jsr	(wait_vbl).l
	bsr.w	menu_fade_step
	else
	bsr.w	menu_fade_show			; (its second wait there)
	endc
	addq.w	#1,d5
	cmp.w	#BIO_FADE_STEPS,d5
	bls.b	.in
	move.w	#MENU_IDLE,menu_idle
.loop:	jsr	(wait_vbl).l
	bsr.w	menu_pulse
	jsr	(L_002146).l			; joystick and keyboard -> $400, p1_fire2
	jsr	(L_000d4c).l			; T-H-U-N-D-E check (debug mode)
	move.w	($400).l,d0
	and.w	#$1f,d0				; directions (bits 0-3), fire (bit 4)
	tst.b	(D_0013de+KEY_RETURN).l		; Return: fire
	beq.b	.nr
	or.w	#$10,d0
.nr:	tst.b	(D_0013de+KEY_ESC).l		; Esc or the second fire: back (bit 5)
	bne.b	.bk
	tst.b	(p1_fire2).l
	beq.b	.nb
.bk:	or.w	#$20,d0
.nb:	tst.w	d0
	beq.b	.quiet
	move.w	#MENU_IDLE,menu_idle		; any input holds the menu
.quiet:	move.w	menu_prev(pc),d1
	move.w	d0,menu_prev
	not.w	d1
	and.w	d1,d0				; newly pressed
	bne.b	.press
	subq.w	#1,menu_idle
	bne.w	.loop
	tst.w	menu_depth			; idle: back to the attract loop (inside a
	beq.b	.idle				; submenu: dropping its changes)
	bsr.w	opt_restore
.idle:	moveq	#1,d0
	bra.b	.exit
.press:	bsr.w	menu_input
	tst.w	d0
	bmi.w	.loop
.exit:	tst.w	d0
	bne.b	.leave
	tst.w	(game_mode).l			; gauntlet: out to black (the select screen next)
	bne.b	.leave
	bsr.w	start_view			; START: the view stays through the game's load
	bra.b	.done
.leave:	move.w	d0,-(a7)
	sf	menu_keep_pic			; out: all of it to black
	moveq	#BIO_FADE_STEPS-1,d5
.out:	jsr	(wait_vbl).l
	ifnd	AV
	jsr	(wait_vbl).l
	bsr.w	menu_fade_step
	else
	bsr.w	menu_fade_show			; (its second wait there)
	endc
	dbf	d5,.out
	jsr	(page_restore).l
	move.w	(a7)+,d0
.done:	movem.l	(a7)+,d1-d7/a0-a6
	rts

; d0 = new presses (bits 0-3 right, left, down, up; 4 fire; 5 back). Returns d0 = -1: stay,
; 0: start the game, 1: back to the attract loop.
menu_input:
	movea.l	menu_cur(pc),a4
	move.w	menu_sel(pc),d6
	move.w	d6,d1
	lsl.w	#4,d1
	lea	10(a4,d1.w),a5			; the selected entry
	btst	#4,d0
	bne.w	.fire
	btst	#5,d0
	bne.w	.back
	btst	#3,d0
	bne.w	.up
	btst	#2,d0
	bne.w	.down
	btst	#1,d0
	bne.w	.left
	btst	#0,d0
	bne.w	.right
.stay:	moveq	#-1,d0
	rts
.up:	subq.w	#1,d6
	bpl.w	.sel
	move.w	8(a4),d6
	subq.w	#1,d6
	bra.w	.sel
.down:	addq.w	#1,d6
	cmp.w	8(a4),d6
	bcs.w	.sel
	moveq	#0,d6
.sel:
	ifd	AV
	move.w	d6,d1				; (an option not offered: passed over)
	lsl.w	#4,d1
	cmpi.w	#M_GREY,10(a4,d1.w)
	bne.b	.on
	btst	#3,d0
	bne.b	.up
	bra.b	.down
.on:
	endc
	move.w	d6,menu_sel
.redraw:
	moveq	#BIO_FADE_STEPS,d5
	bsr.w	menu_draw
	bra.w	.stay
.fire:	move.w	(a5),d1
	cmp.w	#M_START,d1
	beq.w	.start
	cmp.w	#M_SUB,d1
	beq.w	.sub
	cmp.w	#M_BACK,d1
	beq.w	.back
.right:	cmp.w	#M_CHOICE,(a5)			; next value
	bne.w	.stay
	movea.l	8(a5),a0
	move.w	(a0),d1
	addq.w	#1,d1
	movea.l	12(a5),a1
	move.w	d1,d2
	lsl.w	#2,d2
	tst.l	(a1,d2.w)
	bne.w	.setv
	moveq	#0,d1
	bra.w	.setv
.left:	cmp.w	#M_CHOICE,(a5)			; previous value
	bne.w	.stay
	movea.l	8(a5),a0
	move.w	(a0),d1
	subq.w	#1,d1
	bpl.w	.setv
	movea.l	12(a5),a1			; (wraps to the last)
	moveq	#-1,d1
.cnt:	addq.w	#1,d1
	tst.l	(a1)+
	bne.w	.cnt
	subq.w	#1,d1
.setv:	move.w	d1,(a0)
	bra.w	.redraw
.sub:	move.w	menu_depth(pc),d1
	cmp.w	#MENU_DEPTH,d1
	bcc.w	.stay
	tst.w	d1				; from the main menu: keep a copy of the options
	bne.b	.nosave
	bsr.w	opt_save
.nosave:
	addq.w	#1,menu_depth
	lsl.w	#3,d1
	lea	(menu_stack).l,a0
	move.l	a4,(a0,d1.w)			; the parent and its selection
	move.w	d6,4(a0,d1.w)
	move.l	8(a5),menu_cur
	clr.w	menu_sel
	bra.w	.redraw
.back:	move.w	menu_depth(pc),d1
	beq.w	.attract
	subq.w	#1,d1
	move.w	d1,menu_depth
	lsl.w	#3,d1
	lea	(menu_stack).l,a0
	move.l	(a0,d1.w),menu_cur
	move.w	4(a0,d1.w),menu_sel
	bra.w	.redraw
.start:	move.w	10(a5),(game_mode).l		; the entry's mode (its arg's low word)
	moveq	#0,d0
	rts
.attract:
	moveq	#1,d0
	rts

; Draw the current menu into the buffer not on display, list its lines (row, colour; -1 = the
; selected one, pulsing) and show it from the next frame, at fade step d5. The text and a
; one-pixel edge round it are cut out of the picture's planes 1-4 (restored first from
; $58022): the text shows in its line's colour 16 and the edge in colour 0 (black), whatever
; the picture has behind them. Text lines must be within the dimmed band, the part restored.
menu_draw:
	movem.l	d0-d7/a0-a6,-(a7)
	move.w	menu_buf(pc),d0			; the other buffer
	eor.w	#1,d0
	move.w	d0,menu_buf
	mulu.w	#12,d0
	lea	menu_bufs(pc),a0
	adda.w	d0,a0
	move.l	(a0)+,page_scr
	move.l	(a0)+,page_p5
	move.l	(a0),menu_list
	movea.l	(page_p5).l,a0
	move.w	#8000/4-1,d0
.clr:	clr.l	(a0)+
	dbf	d0,.clr
	lea	(menu_lines).l,a6
	movea.l	menu_cur(pc),a4
	move.l	(a4),d0				; title
	beq.b	.notitle
	movea.l	d0,a0
	move.w	#MENU_TITLE_ROW,d1
	bsr.w	menu_centred
	move.w	d1,(a6)+
	move.w	#COL_TITLE,(a6)+
.notitle:
	move.w	8(a4),d7
	subq.w	#1,d7
	lea	10(a4),a5
	moveq	#0,d6				; entry index
.entry:	move.w	2(a5),d1			; row
	movea.l	4(a5),a0			; label
	cmp.w	#M_CHOICE,(a5)
	ifnd	AV
	beq.b	.choice
	else
	bcc.b	.choice				; (M_GREY too)
	endc
	bsr.w	menu_centred			; d0 = first column, d2 = column after the end
	bra.b	.mark
.choice:
	bsr.w	str_len				; label right-aligned before MENU_LABEL_END ...
	moveq	#MENU_LABEL_END,d0
	sub.w	d2,d0
	move.w	d0,d4
	bsr.w	menu_text
	movea.l	8(a5),a0			; ... the value from MENU_VALUE_COL
	move.w	(a0),d0
	lsl.w	#2,d0
	movea.l	12(a5),a0
	movea.l	(a0,d0.w),a0
	moveq	#MENU_VALUE_COL,d0
	bsr.w	menu_text
	move.w	d4,d0
.mark:	move.w	d1,(a6)+			; the line: row, colour
	move.w	#COL_ENTRY,(a6)
	ifd	AV
	cmpi.w	#M_GREY,(a5)
	bne.b	.ng
	move.w	#COL_GREY,(a6)
.ng:
	endc
	cmp.w	menu_sel(pc),d6
	bne.b	.next
	move.w	#-1,(a6)			; selected: > and <, pulsing
	move.w	d2,d3
	subq.w	#2,d0
	lea	txt_mark_l(pc),a0
	bsr.w	menu_text
	move.w	d3,d0
	addq.w	#1,d0
	lea	txt_mark_r(pc),a0
	bsr.w	menu_text
.next:	addq.l	#2,a6
	lea	16(a5),a5
	addq.w	#1,d6
	dbf	d7,.entry
	move.l	4(a4),d0			; hint
	beq.b	.nohint
	movea.l	d0,a0
	move.w	#MENU_HINT_ROW,d1
	bsr.w	menu_centred
	move.w	d1,(a6)+
	move.w	#COL_HINT,(a6)+
.nohint:
	move.w	#-1,(a6)
	bsr.b	menu_band
	lea	(menu_lines).l,a6
.ol:	move.w	(a6),d0
	bmi.b	.odone
	addq.l	#4,a6
	bsr.b	menu_cut
	bra.b	.ol
.odone:	movem.l	(a7)+,d0-d7/a0-a6
	bsr.w	menu_fade_step			; its copper list ...
	ifnd	ST
	move.l	menu_list(pc),($dff080).l	; ... shown from the next frame
	else					; (the ST: its raster list, st_abi.i)
	move.l	a0,-(a7)
	movea.l	menu_list(pc),a0
	jsr	(ST_SHOW).l
	movea.l	(a7)+,a0
	endc
	rts

; page_scr: the dimmed band of the picture back from $58022.
menu_band:
	ifd	AV
	jmp	(TI_MBAND).l			; (title.i: its plane 5 too)
	else
	movem.l	d0-d1/a0-a3,-(a7)
	lea	($58022+MENU_DIM_TOP*40).l,a0
	movea.l	(page_scr).l,a1
	lea	MENU_DIM_TOP*40(a1),a1
	moveq	#4-1,d1
.rp:	movea.l	a0,a2
	movea.l	a1,a3
	move.w	#(MENU_DIM_END-MENU_DIM_TOP)*40/4-1,d0
.rc:	move.l	(a2)+,(a3)+
	dbf	d0,.rc
	adda.l	#$1f40,a0
	adda.l	#$1f40,a1
	dbf	d1,.rp
	movem.l	(a7)+,d0-d1/a0-a3
	rts
	endc

; d0 = row of a text line: its text in page_p5 and a one-pixel edge round it cut out of
; page_scr's planes 1-4 (rows -1 .. 8 of the line).
menu_cut:
	ifd	AV
	jmp	(TI_MCUT).l			; (title.i: 5 planes, the text colour 31)
	else
	movem.l	d0-d2/d7/a2-a3,-(a7)
	subq.w	#1,d0
	mulu.w	#40,d0
	movea.l	(page_p5).l,a2
	adda.l	d0,a2
	movea.l	(page_scr).l,a3
	adda.l	d0,a3
	move.w	#10*20-1,d7			; 10 rows of 20 words
.ow:	move.w	-40(a2),d1			; the text, one pixel wider in each direction
	or.w	(a2),d1				; (glyphs keep their cell's edge columns blank,
	or.w	40(a2),d1			; so words need no carry between them)
	move.w	d1,d2
	add.w	d2,d2
	or.w	d1,d2
	lsr.w	#1,d1
	or.w	d2,d1
	not.w	d1
	and.w	d1,(a3)
	and.w	d1,$1f40(a3)
	and.w	d1,$3e80(a3)
	and.w	d1,$5dc0(a3)
	addq.l	#2,a2
	addq.l	#2,a3
	dbf	d7,.ow
	movem.l	(a7)+,d0-d2/d7/a2-a3
	rts
	endc

; a0 = string, d1 = row: centred. Returns d0 = first column, d2 = column after the end.
menu_centred:
	bsr.b	str_len
	moveq	#40,d0
	sub.w	d2,d0
	lsr.w	#1,d0
						; (on into menu_text)
; a0 = string, d0 = column, d1 = row: into the text plane. Returns d2 = column after the end.
menu_text:
	movem.l	d0-d1/a0-a1,-(a7)
	movea.l	(page_p5).l,a1
	mulu.w	#40,d1
	adda.l	d1,a1
	adda.w	d0,a1
	move.l	a1,d1
	jsr	(plane5_text).l
	move.l	a1,d2
	sub.l	d1,d2
	add.w	d0,d2
	movem.l	(a7)+,d0-d1/a0-a1
	rts

str_len:					; a0 = string: d2 = its length
	moveq	#-1,d2
.l:	addq.w	#1,d2
	tst.b	(a0,d2.w)
	bne.b	.l
	rts

; d5 = step 0 .. BIO_FADE_STEPS of a fade in or out: the copper list for it. The picture fades
; with it, the band behind the menu to MENU_DIM; from the title picture (menu_keep_pic) the
; picture stays and only the band dims, from full to MENU_DIM. The text fades with the step.
	ifd	AV
; A fade step of the list on display (the menu's fade in and out; user 2026-11-12: they flickered, the list
; rebuilt while the copper read it): built into the other buffer's list (not on display in a fade), shown
; from the next frame; then, that frame begun, copied into its own (the pulse's colour with it) and that
; shown from the frame after: two frames a step, as the loops waited.
menu_fade_show:
	movem.l	d0-d1/a0-a1,-(a7)
	move.l	menu_list(pc),-(a7)		; its own
	move.w	menu_buf(pc),d0
	eor.w	#1,d0
	mulu.w	#12,d0
	lea	menu_bufs+8(pc),a0
	move.l	(a0,d0.w),menu_list		; the other's
	bsr.w	menu_fade_step
	movea.l	menu_list(pc),a0
	ifnd	ST
	move.l	a0,($dff080).l
	else
	jsr	(ST_SHOW).l
	endc
	jsr	(wait_vbl).l
	movea.l	(a7),a1
	move.l	a1,d1
	sub.l	a0,d1				; (own - other)
	move.w	#$400/4-1,d0
.c:	move.l	(a0)+,(a1)+
	dbf	d0,.c
	move.l	menu_pulse_at(pc),d0		; (the pulse's colour: in the copy)
	sub.l	menu_list(pc),d0
	cmp.l	#$400,d0
	bcc.b	.p
	add.l	d1,menu_pulse_at
.p:	move.l	(a7)+,menu_list
	ifnd	ST
	move.l	menu_list(pc),($dff080).l
	else
	movea.l	menu_list(pc),a0
	jsr	(ST_SHOW).l
	endc
	movem.l	(a7)+,d0-d1/a0-a1
	rts
	endc

menu_fade_step:
	movem.l	d4/d6,-(a7)
	move.w	d5,d6				; picture
	move.w	d5,d4				; band
	mulu.w	#MENU_DIM,d4
	divu.w	#BIO_FADE_STEPS,d4
	tst.b	menu_keep_pic
	beq.b	.c
	moveq	#BIO_FADE_STEPS,d6
	move.w	d5,d4
	mulu.w	#BIO_FADE_STEPS-MENU_DIM,d4
	divu.w	#BIO_FADE_STEPS,d4
	neg.w	d4
	add.w	#BIO_FADE_STEPS,d4
.c:	bsr.b	menu_copper
	movem.l	(a7)+,d4/d6
	rts

; The menu's copper list (menu_list: the buffer drawn last): the title palette
; at brightness d6, d4 between MENU_DIM_TOP and MENU_DIM_END (changed at the end of the line
; before, in the border), and a COLOR16 per text line at brightness d5.
menu_copper:
	ifd	AV
	jmp	(TI_MCOP).l			; (title.i: 32 colours, its top rows)
	else
	movem.l	d0-d7/a0-a2,-(a7)
	move.w	d5,d7				; (text)
	movea.l	menu_list(pc),a0
	jsr	(copper_head).l
	move.w	d6,d5
	lea	($58002).l,a2			; the title palette
	jsr	(copper_palette).l
	move.l	#((MENU_DIM_TOP+$2c-1)<<24)|$e1fffe,(a0)+
	move.w	d4,d5
	jsr	(copper_palette).l
	move.w	d7,d5
	lea	(menu_lines).l,a1
.line:	move.w	(a1)+,d3
	bmi.b	.end
	move.w	(a1)+,d0
	bpl.b	.col
	move.w	menu_pulse_col(pc),d0		; the selected line: menu_pulse changes it
	jsr	(copper_line).l
	move.l	a0,d1
	subq.l	#2,d1
	move.l	d1,menu_pulse_at
	bra.b	.line
.col:	jsr	(copper_line).l
	bra.b	.line
.end:	move.l	#((MENU_DIM_END+$2c-1)<<24)|$e1fffe,(a0)+
	move.w	d6,d5
	jsr	(copper_palette).l
	move.l	#$fffffffe,(a0)+
	movem.l	(a7)+,d0-d7/a0-a2
	rts
	endc

; Once a frame: the selected line's colour, up and down menu_pulse_cols (8 frames a step).
menu_pulse:
	move.l	(vbl_count).l,d0
	lsr.w	#2,d0
	and.w	#15,d0
	cmp.w	#8,d0
	bcs.b	.up
	eor.w	#15,d0
.up:	add.w	d0,d0
	lea	menu_pulse_cols(pc),a1
	move.w	(a1,d0.w),d0
	move.w	d0,menu_pulse_col
	movea.l	menu_pulse_at(pc),a0
	ifd	ST				; (the list's colours are the ST's: 3 bits a gun)
	lsr.w	#1,d0
	and.w	#$777,d0
	endc
	move.w	d0,(a0)
	rts

; ---- START: the view kept through the game's load ------------------------------------------
; The game loads its sheets through the back screen ($404) into the enemy area, where the
; menu's text planes and copper lists are. So for the load: the buffer not on display gets the
; picture back with the START line alone cut out, that line's text goes to an 8-row strip
; (prompt_cache, re-rendered on its next use), and a copper list in scores_copy (rebuilt every
; attract cycle) shows that screen with plane 5 on for the strip's rows only. That screen is
; made the game's front one ($408). The game's first fade (the pre-fight screen's: fixes.i
; fade_start) fades this view out and hands the display back.
start_view:
	movem.l	d0-d6/a0-a2,-(a7)
	movea.l	menu_cur(pc),a0			; the START line's row
	move.w	menu_sel(pc),d0
	lsl.w	#4,d0
	move.w	10+2(a0,d0.w),d6
	move.w	d6,start_row
	move.w	menu_buf(pc),d0			; the buffer not on display
	eor.w	#1,d0
	mulu.w	#12,d0
	lea	menu_bufs(pc),a0
	move.l	(a0,d0.w),page_scr
	ifd	ST				; (the ST writes the band and its text in one pass: the other lines'
	jsr	(TI_SVTXT).l			; text out first, st_title.i)
	endc
	bsr.w	menu_band			; (page_p5: the text plane on display)
	move.w	d6,d0
	bsr.w	menu_cut
	ifd	AV
	jsr	(TI_START).l			; the remaster: plane 5, the top rows and the list in the
	bra.b	.kept				; sounds' pool (title.i)
	endc
	movea.l	(page_p5).l,a0			; the line's text -> the strip
	mulu.w	#40,d6
	adda.l	d6,a0
	lea	(prompt_cache).l,a1
	move.w	#8*40/4-1,d0
.st:	move.l	(a0)+,(a1)+
	dbf	d0,.st
	sf	prompt_cached
.kept:	move.l	(page_scr).l,d0			; that screen: the front one
	cmp.l	($404).l,d0
	bne.b	.front
	move.l	($408).l,($404).l
	move.l	d0,($408).l
.front:	moveq	#BIO_FADE_STEPS,d5
	ifd	AV
	moveq	#0,d6				; (not on display yet: at once)
	endc
	bsr.b	start_copper
	ifnd	ST				; (the ST: start_copper shows its list)
	ifnd	AV
	pea	(scores_copy).l
	else
	pea	(SV_COP).l
	endc
	move.l	(a7)+,($dff080).l
	endc
	st	start_view_on
	jsr	(wait_vbl).l			; on display before the load writes the old one
	movem.l	(a7)+,d0-d6/a0-a2
	rts

; From fixes.i fade_start, the game's first fade after START: this view out, then the
; game's display (black) back.
start_view_out:
	movem.l	d0-d7/a0-a2,-(a7)
	sf	start_view_on
	moveq	#BIO_FADE_STEPS-1,d5
	ifd	AV
	moveq	#1,d6				; (the second wait in start_copper)
	endc
.o:	jsr	(wait_vbl).l
	ifnd	AV
	jsr	(wait_vbl).l
	endc
	bsr.b	start_copper
	dbf	d5,.o
	jsr	(page_restore).l
	movem.l	(a7)+,d0-d7/a0-a2
	rts

; The view's copper list at fade step d5: page_scr in 4 planes, the title palette (dimmed in
; the band), plane 5 (the strip, in the START line's colour) on for the line's 8 rows.
start_copper:
	ifd	ST				; the ST: the list as built (st_title.i ti_start) dimmed into one of
	movem.l	a0-a1,-(a7)			; two places in turn, shown whole from a frame's start
	tst.w	d6
	beq.b	.nw
	jsr	(wait_vbl).l			; (a fade's step: two frames)
.nw:	lea	(SV_COPO).l,a1
	lea	(SV_COP).l,a0
	bchg	#0,(sv_flip).l
	beq.b	.a
	lea	(SV_COP+$200).l,a0
.a:	jsr	(ST_DIM).l
	jsr	(ST_SHOW).l
	movem.l	(a7)+,a0-a1
	rts
	else
	ifd	AV
	movem.l	d0-d2/a0-a2,-(a7)		; the remaster: the colours of the list as built (title.i
	moveq	#0,d2				; ti_start) at that step, worked out first (SV_DIMS), then
.pass:	lea	(SV_COPO).l,a1			; written (d6 ne: just after the next frame's start, as
	lea	(SV_COP).l,a0			; title.i ti_level_v: done in place, bio_dim's divides kept
	lea	(SV_DIMS).l,a2			; the patch behind the beam: a flicker)
	move.w	#$400/4-1,d1
.m:	move.l	(a1)+,d0
	cmp.l	#$fffffffe,d0
	beq.b	.e
	swap	d0
	btst	#0,d0				; (a wait)
	bne.b	.n
	cmp.w	#$0180,d0
	bcs.b	.n
	cmp.w	#$01be,d0
	bhi.b	.n
	tst.w	d2
	bne.b	.w
	swap	d0
	jsr	(bio_dim).l
	move.w	d0,(a2)+
	bra.b	.n
.w:	move.w	(a2)+,2(a0)
.n:	addq.l	#4,a0
	dbf	d1,.m
.e:	tst.w	d2
	bne.b	.r
	tst.w	d6
	beq.b	.nw
	jsr	(wait_vbl).l
.nw:	moveq	#1,d2
	bra.b	.pass
.r:	movem.l	(a7)+,d0-d2/a0-a2
	rts
	else
	movem.l	d0-d7/a0-a2,-(a7)
	lea	(scores_copy).l,a0
	jsr	(copper_head).l
	move.l	#$01004200,(a0)+		; 4 bitplanes (until the line)
	ifnd	AV
	lea	($58002).l,a2
	else
	lea	(start_pal).l,a2		; (kept before the load: start_view)
	endc
	jsr	(copper_palette).l
	move.l	#((MENU_DIM_TOP+$2c-1)<<24)|$e1fffe,(a0)+
	move.w	d5,d7
	mulu.w	#MENU_DIM,d5
	divu.w	#BIO_FADE_STEPS,d5
	jsr	(copper_palette).l
	move.w	d7,d5
	move.w	start_row(pc),d3
	move.w	menu_pulse_cols+14(pc),d0	; the brightest of the pulse
	jsr	(copper_line).l
	move.w	d3,d1				; the line's first row: plane 5 = the strip
	add.w	#$2c,d1
	lsl.w	#8,d1
	or.w	#$01,d1
	move.w	d1,(a0)+
	move.w	#$fffe,(a0)+
	pea	(prompt_cache).l
	move.l	(a7)+,d0
	move.w	#$00f0,(a0)+
	swap	d0
	move.w	d0,(a0)+
	move.w	#$00f2,(a0)+
	swap	d0
	move.w	d0,(a0)+
	move.l	#$01005200,(a0)+
	add.w	#8<<8,d1			; after its 8 rows: 4 bitplanes
	move.w	d1,(a0)+
	move.w	#$fffe,(a0)+
	move.l	#$01004200,(a0)+
	move.l	#((MENU_DIM_END+$2c-1)<<24)|$e1fffe,(a0)+
	jsr	(copper_palette).l
	move.l	#$fffffffe,(a0)+
	movem.l	(a7)+,d0-d7/a0-a2
	rts
	endc
	endc					; (ifd ST)
	endc
	ifne	RES_PART
	even

start_row:	dc.w	0
start_view_on:	dc.b	0
sv_flip:	dc.b	0			; (the ST's: which of the START view's two lists is written; else the pad)

; ---- Rules from the options ----------------------------------------------------------------
; (The pre-fight text and the knockdowns rule: talk.i prefight_rule.)

; Energy recharge, at hkm.s $B38 in place of "lea (D_002226).l,a0 / tst.w $40(a0)", the start
; of L_000b38. Tiertex's (uneven): +1 energy to each fighter every 8 quiet passes, slot 1 only while
; its stick is idle, slot 2 always; quiet: slot 1 not down or celebrating, slot 2 not falling or
; reeling. Balanced (the default, user): versus.i recharge_even, each by itself while it is idle;
; versus always (user: no uneven recharge between two players; the menu's TIERTEX - 1PL ONLY says
; so). Off: L_000b38 returns at once.
recharge_gate:
	lea	(D_002226).l,a0
	cmpi.w	#2,(opt_recharge).l
	beq.b	.off
	tst.w	(opt_recharge).l
	bne.w	recharge_even
	cmpi.w	#GM_VERSUS,(game_mode).l
	beq.w	recharge_even
	tst.w	$40(a0)				; the replaced instruction (flags for its bne)
	rts
.off:	addq.l	#4,a7				; return from L_000b38 itself
	rts

	ifd	AV				; the remaster's: menu_str.i, in Tiertex's code's free pockets (hkm.s), the
	ifnd	ST				; Amiga's but these (its overlay's area at its most: menu_str.i)
MSTR	set	3
	include	"menu_str.i"
MSTR	set	4
	include	"menu_str.i"
	endc
	else
txt_start:	dc.b	'START STORY MODE',0
txt_gauntlet:	dc.b	'START GAUNTLET',0
txt_versus:	dc.b	'START VERSUS MODE',0
txt_options:	dc.b	'OPTIONS',0
txt_options_hint: dc.b	'LEFT/RIGHT: CHANGE   ESC: BACK',0
txt_knockdowns:	dc.b	'KNOCKDOWNS',0
txt_recharge:	dc.b	'LIFEBAR RECHARGE',0
txt_back:	dc.b	'BACK',0
txt_carry:	dc.b	'CARRY OVER',0
txt_best3:	dc.b	'BEST OF THREE',0
txt_best5:	dc.b	'BEST OF FIVE',0
txt_off:	dc.b	'OFF',0
txt_tiertex_1p:	dc.b	'TIERTEX - 1PL ONLY',0	; (user: subtly, versus has it balanced)
txt_timing:	dc.b	'SPEED',0
txt_original:	dc.b	'ORIGINAL',0
txt_turbo:	dc.b	'SMOOTHER',0			; (user 2026-11-19: "Turbo" no more: it is the same speed, more
						; updates a second)
txt_game:	dc.b	'GAME',0
txt_controls:	dc.b	'CONTROLS',0
txt_player1:	dc.b	'PLAYER 1',0
txt_player2:	dc.b	'PLAYER 2',0
txt_p2uses:	dc.b	'PLAYER 2 USES',0
txt_keys:	dc.b	'KEYS',0
txt_keysjoy:	dc.b	'KEYS OR JOYSTICK',0
txt_gt_order:	dc.b	'GAUNTLET ORDER',0
txt_random:	dc.b	'RANDOM',0
txt_fixed:	dc.b	'FIXED',0
txt_gameplay:	dc.b	'GAMEPLAY',0
txt_tiertex:	dc.b	'TIERTEX',0
txt_enhanced:	dc.b	'ENHANCED',0
txt_difficulty:	dc.b	'DIFFICULTY',0
txt_balanced:	dc.b	'BALANCED',0
txt_1button:	dc.b	'1 BUTTON',0
txt_2buttons:	dc.b	'2 BUTTONS',0
	endc
txt_mark_l:	dc.b	'>',0
txt_mark_r:	dc.b	'<',0
	even

menu_cur:	dc.l	menu_main
menu_sel:	dc.w	0
menu_depth:	dc.w	0
menu_prev:	dc.w	0
menu_idle:	dc.w	0
menu_keep_pic:	dc.b	0
	even
menu_buf:	dc.w	1			; the buffer drawn last (on display from the next frame)
	ifnd	AV
menu_list:	dc.l	bio_copperlist		; its copper list
menu_bufs:	dc.l	$70000,BIO_PLANE5,bio_copperlist		; buffer 0: screen, text plane,
		dc.l	$78000,MENU_PLANE5_B,bio_copperlist+$200	; copper list; buffer 1
	else
menu_list:	dc.l	TI_COP0			; (the remaster: the title's, title_res.i)
menu_bufs:	dc.l	$70000,BIO_PLANE5,TI_COP0
		dc.l	$78000,MENU_PLANE5_B,TI_COP1
	endc
	even
menu_pulse_at:	dc.l	menu_pulse_col		; (a harmless target until the first draw)
menu_pulse_col:	dc.w	$c90
menu_pulse_cols: dc.w	$c90,$ca2,$db3,$dc4,$ed6,$ee8,$ffa,$ffc

	endc
