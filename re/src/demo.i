; demo.i - the attract's demo fights (the remaster; user 2026-11-11): after a bio page (DEMO FIGHTS on: extra RAM,
; menu.i, demo_res.i), its character (slot 1) against another picked at random (any of the ten others: Kwon,
; Sagan and Merkeva too, user 2026-11-26), on that one's home stage, both played by the AI; the attract's tune goes on, nothing else
; heard; PRESS FIRE TO START blinking at the screen's middle. DM_TIME, or the blow that decides the round (an
; energy gone: the loser's reel not shown), then a fade out and the title faded in (content.i page_done); a press
; (fire, Return, Esc, the second fire): the main menu at once, as a coin and START would.
; - A file of its own (build.py DEMO_TRACK), assembled at samples.i snd_pool (each fight's sounds' pool: none
;   loaded for a silent fight), loaded there by content.i show_bio before its page.
; - The loads behind the bio page (user: never on a black screen), from its animation's last pose (no pauses in
;   it), in its hold (demo_load: the hold's frames counted on); a press meanwhile kept (pfload.i pf_vbl) and acted
;   on between the loads: the main menu, what was loaded undone (demo_abort). The hold over: the page faded out
;   (demo_out), the fight's code in (the menus' half, show_page's, out only now), the fight faded in (demo_run).
; - The fight's load as L_000ca6's and ovl.i ovl_pre's, without the pre-fight screen and the round's starter
;   (its call and the tune's restart: starter.i); game_mode GM_DEMO: the AI on slot 2 (versus.i slot2_tick),
;   damage alike both ways and no score shown (hud.i: as versus; slot 1's points still counted, D_000842:
;   demo_run zeroes them), DIFFICULTY BALANCED meanwhile.
; - Slot 1's AI: ai.i's, at fire_input's place (qol.i), its state (ai_state .. ai_best) swapped with dm_ai1
;   around it; its button in fire_frames, as a player's (the charges' holds read it there: engine.i, brutus.i,
;   franz.i, kwon.i), counted each frame from dm_left by fire_vbl (demo_vbl); slot 2's ai_rec and ai_left are
;   swapped with those two, so the VBL counts each button once a frame, whichever is in.
; - The prompt: its pixels from content.i's cache (its colours 15 and 3: every stage's palette has them), with a
;   black (colour 1) edge, drawn after each swap on the frame shown (restore_background clears it next time).

DM_PLACE	equ	7			; the AIs' skill (ai.i ai_skills: by the place)
DM_TIME		equ	30*50			; frames at most
DM_PR_ROW	equ	96-1			; the prompt's box: its edge's top row, its first byte (x 96), ...
DM_PR_X		equ	12
DM_PR_H		equ	8+2			; ... its rows (the text's 8 and the edge's)
DM_AI_LEN	equ	ai_best+3*6-ai_state	; the AI's state (ai.i: cleared each round, then what it knows;
DM_AI_MAX	equ	800			; its room here: demo_res.i checks it)
DM_P5		equ	demo_end		; past the file in the pool: the bio page's text plane and copper
DM_COP		equ	DM_P5+8000		; list while the fight loads (dm_keep), the list as kept (its
DM_COP_MAX	equ	512			; colours: demo_out's fade)
DM_COPO		equ	DM_COP+DM_COP_MAX
DM_DIMS		equ	DM_COPO+DM_COP_MAX	; (a fade step's colours: dm_dim)
DM_ROOM		equ	8000+2*DM_COP_MAX+DM_COP_MAX/2
DM_FADE		equ	8			; a fade in's steps (L_001ca8's out: a gun's 0-7 less one a step)

	bra.w	demo_run			; DM_RUN (demo_res.i)
	bra.w	demo_p1				; DM_P1
	bra.w	demo_pass			; DM_PASS
	bra.w	demo_vbl			; DM_VBL
	bra.w	demo_load			; DM_LOAD
	bra.w	demo_out			; DM_OUT
	bra.w	demo_abort			; DM_ABORT

; content.i show_page, its hold (the bio's animation in its last pose; again, done: nothing): the fight's files
; loaded behind the page. d0 = the frames it took, d1.b ne: a press meanwhile (the main menu next).
demo_load:
	movem.l	d2-d7/a0-a6,-(a7)
	moveq	#0,d0
	moveq	#0,d1
	tst.b	dm_loaded
	bne.w	.r
	st	dm_loaded
	move.l	(vbl_count).l,dm_tl
	clr.l	(str_item).l			; (pfload.i pf_vbl: no talk, a press kept)
	sf	(pf_q).l
	st	(pf_on).l
	bsr.w	dm_keep				; (the page from the pool)
	move.w	(bio_index).l,d0		; the page's character
	lsl.w	#2,d0
	lea	(BIO_RECS).l,a0
	movea.l	(a0,d0.w),a0
	move.w	(a0),d0				; (its enemy number, -1: Kwon)
	addq.w	#1,d0
	move.w	d0,(slot_char).l
	bsr.w	dm_pick
	move.w	d0,(slot_char+2).l
	move.w	#DM_PLACE,($42e).l
	moveq	#KOREA_STAGE,d1			; the opponent's home (Kwon's: Korea)
	tst.w	d0
	beq.b	.st
	lea	(char_stage).l,a0
	move.b	(a0,d0.w),d1
.st:	move.w	d1,($416).l
	move.w	#$63,($44a).l			; (nothing loaded: as a game's start, hkm.s $898)
	move.w	#$63,($44c).l
	move.w	#2,($434).l			; (the HUD's knockdowns: best of three's)
	move.w	#2,($436).l
	sf	(fire_lock).l
	jsr	(L_001512).l			; L_000ca6's (the slots by slot_char)
	jsr	(L_00197c).l
	bsr.w	dm_prompt_make			; (the prompt's pixels: from the HUD's font, in the menus' half)
	jsr	(av_game).l			; (the fx frames: before slot 1 covers their sheet)
	move.l	#-1,(slot_loaded).l		; (the attract has used both areas)
	moveq	#0,d0
	move.w	(slot_char).l,d1
	jsr	(pack_slot).l
	tst.b	(pf_q).l
	bne.b	.x
	moveq	#1,d0
	move.w	(slot_char+2).l,d1
	jsr	(pack_slot).l
	tst.b	(pf_q).l
	bne.b	.x
	jsr	(L_0025bc).l
	jsr	(hud_pack).l			; ovl.i ovl_pre's (not its pre-fight screen)
	tst.b	(pf_q).l
	bne.b	.x
	jsr	(wide_load).l
	jsr	(props_load).l
.x:	sf	(pf_on).l
	move.b	(pf_q).l,d1
	move.l	(vbl_count).l,d0
	sub.l	dm_tl(pc),d0
.r:	movem.l	(a7)+,d2-d7/a0-a6
	rts

; content.i show_page, its hold over: the loads done if not yet (d1.b ne: a press meanwhile, as demo_load), the
; page faded out (the kept list's colours, as menu.i's fades: content.i bio_dim; the menus' half still in).
demo_out:
	bsr.w	demo_load
	tst.b	d1
	bne.b	.r
	movem.l	d0/d2-d5/a0-a2,-(a7)
	moveq	#BIO_FADE_STEPS-1,d5
.st:	jsr	(wait_vbl).l			; (the second in dm_dim)
	bsr.b	dm_dim
	dbf	d5,.st
	movem.l	(a7)+,d0/d2-d5/a0-a2
	moveq	#0,d1
.r:	rts

; the kept list's colours (COLOR00-31 moves) at brightness d5 (of BIO_FADE_STEPS), from its copy as kept:
; worked out first (DM_DIMS), written just after the next frame's start (as title.i ti_level_v: done in place,
; bio_dim's divides kept the patch behind the beam, the later colours a step behind: a flicker)
dm_dim:
	moveq	#0,d2				; (0: worked out, 1: written)
.pass:	lea	(DM_COPO).l,a0
	lea	(DM_COP).l,a1
	lea	(DM_DIMS).l,a2
.m:	move.l	(a0)+,d0
	cmp.l	#$fffffffe,d0
	beq.b	.e
	swap	d0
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
.w:	move.w	(a2)+,2(a1)
.n:	addq.l	#4,a1
	bra.b	.m
.e:	tst.w	d2
	bne.b	.r
	jsr	(wait_vbl).l
	moveq	#1,d2
	bra.b	.pass
.r:	rts

; content.i show_page, a press in its hold (the menus' half in): what demo_load did undone (the HUD's sheet, the
; arena: hud.i hud_full; both slots empty; the title and the fx sheet: menu.i attract_menu, memory.i av_attract);
; the kept page black, its own list taken over by page_restore's
demo_abort:
	tst.b	dm_loaded
	beq.b	.r
	movem.l	d0-d7/a0-a6,-(a7)
	jsr	(hud_full).l
	move.l	#-1,(slot_loaded).l
	moveq	#0,d5
	bsr.b	dm_dim
	movem.l	(a7)+,d0-d7/a0-a6
.r:	rts

; content.i demo_try (after page_done's bio page, its hold over and faded out: demo_out): the fight, faded in;
; then (the menus' half back) d0 = 0: faded out, the title faded in; 1: a press (the main menu).
demo_run:
	movem.l	d1-d7/a0-a6,-(a7)
	move.l	a7,dm_sp
	move.w	(game_mode).l,dm_mode
	move.w	(opt_difficulty).l,dm_diff
	move.w	#GM_DEMO,(game_mode).l
	lea	(D_000842).l,a0			; the score's digits as a game's start has them (hkm.s
	move.l	#$30303030,d0			; game_begin): the image's "XXXXXXXX" let a demo's first
	move.l	d0,(a0)+			; points carry into "SC:" (L_00167a: "J:4000...", user
	move.l	d0,(a0)				; 2026-11-26)
	clr.w	(opt_difficulty).l
	clr.w	($46e).l			; (L_000ca6's, L_0008e8's)
	move.w	#5,($466).l
	clr.w	($45a).l
	move.w	#DM_PLACE+2,($45c).l
	jsr	(ovl_fight).l
	jsr	(L_002f06).l			; (the round afresh, the AI's too)
	lea	(ai_state).l,a0			; slot 1's AI: as fresh
	lea	dm_ai1,a1
	move.w	#DM_AI_LEN-1,d0
.ai:	move.b	(a0)+,(a1)+
	dbf	d0,.ai
	bsr.w	dm_buttons
	jsr	(restore_background).l		; L_0008e8's first frame, on both screens
	jsr	(L_001a12).l
	jsr	(L_000cde).l
	jsr	(L_000cf4).l
	jsr	(L_00242e).l
	bsr.w	dm_both
	jsr	(stage_show).l
	sf	(st_pending).l			; no starter: the attract's tune goes on (starter.i)
	sf	(st_fight).l
	movea.l	($440).l,a0
	move.l	#black_palette,($440).l		; the game's lists from a black frame, then 4 bitplanes
	jsr	(swap_screens_wait_vbl).l	; (the page's 5: the game's lists never set BPLCON0,
	move.w	#$4200,($dff100).l		; menu.i page_restore)
	bsr.w	dm_fade_in
	move.l	(vbl_count).l,dm_t0
	st	(demo_on).l
	jsr	(L_000940).l			; the fight (a round's end returns: not before demo_pass)
	moveq	#0,d7

; d7 = 0: faded out, the title faded in; 1: a press (black at once, the main menu next)
dm_end:
	sf	(demo_on).l
	move.w	d7,dm_how			; (the fades and loads below use d7)
	tst.w	d7
	bne.b	.now
	jsr	(L_001ca8).l			; (the sky's colours with it, from its block: sky.i; as
	bra.b	.out				; qol.i esc_to_title)
.now:	move.l	#black_palette,($440).l
	move.l	#black_palette,($444).l		; (the VBL's: no swap here)
	jsr	(wait_vbl).l
	jsr	(wait_vbl).l
.out:	jsr	(wide_off).l			; (the sky off: the HUD's sheet loads over its block)
	move.l	#black_palette,($440).l		; (menu.i options_menu: black already)
	movea.l	dm_sp(pc),a7
	bsr.w	dm_buttons
	jsr	(ovl_text).l			; the menus' half back
	move.w	dm_mode(pc),(game_mode).l
	move.w	dm_diff(pc),(opt_difficulty).l
	tst.w	dm_how
	bne.b	.x
	jsr	(av_attract).l			; the title (memory.i), faded in (title_res.i): content.i
	jsr	(TI_IN).l			; page_done's L_000e48 shows it next as is
.x:	move.w	dm_how(pc),d0
	movem.l	(a7)+,d1-d7/a0-a6
	rts

; the back screen copied over the shown one (a fade's swaps show the same)
dm_both:
	movem.l	d0/a0-a1,-(a7)
	movea.l	($404).l,a0
	movea.l	($408).l,a1
	move.w	#4*8000/4-1,d0
.c:	move.l	(a0)+,(a1)+
	dbf	d0,.c
	movem.l	(a7)+,d0/a0-a1
	rts

; a0 = a palette (Atari ST format: 3 bits a gun): faded in from black (L_001ca8's way back: each gun less
; DM_FADE-1-k at step k, two swaps a step)
dm_fade_in:
	movem.l	d0-d7/a0-a2,-(a7)
	move.w	#2,(frames_per_pass).l
	moveq	#0,d7
.s:	moveq	#DM_FADE-1,d5
	sub.w	d7,d5
	movea.l	a0,a2
	lea	dm_pal,a1
	moveq	#16-1,d6
.c:	move.w	(a2)+,d0
	moveq	#0,d1
	moveq	#0,d3
	moveq	#3-1,d2
.g:	move.w	d0,d4
	lsr.w	d3,d4
	and.w	#7,d4
	sub.w	d5,d4
	bpl.b	.p
	moveq	#0,d4
.p:	lsl.w	d3,d4
	or.w	d4,d1
	addq.w	#4,d3
	dbf	d2,.g
	move.w	d1,(a1)+
	dbf	d6,.c
	move.l	#dm_pal,($440).l
	jsr	(swap_screens_wait_vbl).l
	jsr	(swap_screens_wait_vbl).l
	addq.w	#1,d7
	cmp.w	#DM_FADE,d7
	bcs.b	.s
	move.l	a0,($440).l
	jsr	(swap_screens_wait_vbl).l
	movem.l	(a7)+,d0-d7/a0-a2
	rts

; demo_load's start: the bio page kept on show through the loads (user: no black screen), its text plane and copper list
; (bio_copperlist, BIO_PLANE5: in slot 2's area) copied to the pool past the file (its BPL5PT moved there), its
; screen the one shown (($404), the loads' scratch, the other). Keeps d0.
dm_keep:
	movem.l	d0-d2/a0-a1,-(a7)
	lea	(BIO_PLANE5).l,a0
	lea	(DM_P5).l,a1
	move.w	#8000/4-1,d0
.p:	move.l	(a0)+,(a1)+
	dbf	d0,.p
	lea	(bio_copperlist).l,a0
	lea	(DM_COP).l,a1
	move.w	#DM_COP_MAX/4-1,d0
.c:	move.l	(a0)+,d1
	move.l	d1,(a1)+
	cmp.l	#$fffffffe,d1
	beq.b	.e
	swap	d1
	cmp.w	#$00f0,d1			; BPL5PTH, BPL5PTL: the copy's
	bne.b	.l
	move.w	#DM_P5>>16,-2(a1)
.l:	cmp.w	#$00f2,d1
	bne.b	.n
	move.w	#DM_P5&$ffff,-2(a1)
.n:	dbf	d0,.c
.e:	lea	(DM_COP).l,a0			; (as kept: demo_out's fade)
	lea	(DM_COPO).l,a1
	move.w	#DM_COP_MAX/4-1,d0
.o:	move.l	(a0)+,(a1)+
	dbf	d0,.o
	move.l	#DM_COP,($dff080).l		; (from the next frame)
	move.l	(page_scr).l,d0
	cmp.l	($404).l,d0
	bne.b	.s
	move.l	($408).l,($404).l
	move.l	d0,($408).l
.s:	jsr	(wait_vbl).l
	jsr	(wait_vbl).l
	movem.l	(a7)+,d0-d2/a0-a1
	rts

; d0 = the bio page's character: d0 = another of the eleven, from the frames' count and the game's random
; numbers' seed (the AI moves it on)
dm_pick:
	move.w	d0,d2
	moveq	#11-1,d1			; 0 .. 10, less its own
	move.l	(vbl_count).l,d0
	move.w	($460).l,d3
	eor.w	d3,d0
	andi.l	#$ffff,d0
	divu.w	d1,d0
	swap	d0
	cmp.w	d2,d0
	bcs.b	.r
	addq.w	#1,d0				; (past its own)
.r:	rts

; both buttons let go: the AI's (ai_rec, ai_left), slot 1's (fire_frames, dm_left)
dm_buttons:
	clr.l	(ai_rec).l
	clr.l	(ai_rec+4).l
	clr.w	(ai_left).l
	clr.l	(fire_frames).l
	clr.l	(fire_frames+4).l
	clr.w	dm_left
	rts

; qol.i fire_input (each pass, a6 = slot 1): its AI's update, as slot 2's (engine.i tick_ai), in its own state
demo_p1:
	movem.l	d0-d7/a0-a6,-(a7)
	bsr.b	dm_swap
	lea	(D_002226).l,a6
	lea	(D_002276).l,a5
	jsr	(ai_tick).l
	bsr.b	dm_swap
	movem.l	(a7)+,d0-d7/a0-a6
	rts

; the two AIs' states exchanged: ai.i's with dm_ai1, ai_rec and ai_left with fire_frames and dm_left (the VBL held
; off meanwhile: it counts both)
dm_swap:
	lea	(ai_state).l,a0
	lea	dm_ai1,a1
	move.w	#DM_AI_LEN/4-1,d0
.l:	move.l	(a0),d1
	move.l	(a1),(a0)+
	move.l	d1,(a1)+
	dbf	d0,.l
	moveq	#DM_AI_LEN&2,d0			; (a word left)
	beq.b	.w
	move.w	(a0),d1
	move.w	(a1),(a0)
	move.w	d1,(a1)
.w:
	move.w	#$4000,($dff09a).l		; (INTENA: all off)
	lea	(ai_rec).l,a0
	lea	(fire_frames).l,a1
	move.l	(a0),d1
	move.l	(a1),(a0)+
	move.l	d1,(a1)+
	move.l	(a0),d1
	move.l	(a1),(a0)
	move.l	d1,(a1)
	move.w	(ai_left).l,d1
	move.w	dm_left(pc),(ai_left).l
	move.w	d1,dm_left
	move.w	#$c000,($dff09a).l		; (on again)
	rts

; qol.i fire_vbl, each frame: d0.b = held, the button fire_frames is (dm_left's frames: as ai_res_code.i ai_vbl)
demo_vbl:
	tst.w	dm_left
	sne	d0
	beq.b	.r
	subq.w	#1,dm_left
.r:	rts

; qol.i fight_keys (each pass, after its swap; a0 = the keys): a press, the time, an energy gone: the end;
; else the prompt on the frame shown, and eq (the fight goes on)
demo_pass:
	movem.l	d0-d7/a0-a6,-(a7)
	moveq	#1,d7
	btst	#4,($401).l			; fire (L_002146: the stick, Right Alt)
	bne.w	dm_end
	tst.b	KEY_RETURN(a0)
	bne.w	dm_end
	tst.b	KEY_ESC(a0)
	bne.w	dm_end
	tst.b	(p1_fire2).l
	bne.w	dm_end
	moveq	#0,d7
	tst.w	(D_002226+$46).l		; the round decided: before the loser's reel
	beq.w	dm_end
	tst.w	(D_002276+$46).l
	beq.w	dm_end
	move.l	(vbl_count).l,d0
	sub.l	dm_t0(pc),d0
	cmp.l	#DM_TIME,d0
	bcc.w	dm_end
	move.l	(vbl_count).l,d0		; (content.i prompt_phase's blink)
	and.w	#PROMPT_BLINK,d0
	bne.b	.x
	movea.l	($408).l,a0
	adda.w	#DM_PR_ROW*40+DM_PR_X,a0
	lea	dm_and,a1
	lea	dm_or,a2
	moveq	#4-1,d1
.p:	movea.l	a0,a3
	moveq	#DM_PR_H-1,d2
.r:
	rept	5
	move.l	(a1)+,d0
	and.l	d0,(a3)
	move.l	(a2)+,d0
	or.l	d0,(a3)+
	endr
	lea	40-20(a3),a3
	dbf	d2,.r
	lea	$1f40(a0),a0
	dbf	d1,.p
.x:	movem.l	(a7)+,d0-d7/a0-a6
	cmp.w	d0,d0				; (eq)
	rts

; The prompt's planes (content.i's cache: 4 planes of 8 rows of 20 bytes; drawn first if not yet, on the back
; screen) as the masks demo_pass draws with, over DM_PR_H rows (a row each side for the edge): the text M, its
; edge E (M widened a pixel each way, less M) in colour 1. Plane 1: and ~M, or E + P1; planes 2-4: and ~(M+E), or Pn.
dm_prompt_make:
	movem.l	d0-d7/a0-a6,-(a7)
	tst.b	(prompt_cached).l
	bne.b	.have
	movea.l	($404).l,a0			; (its place cleared: what draw_prompt keeps is the area)
	adda.l	#PROMPT_ROWS,a0
	moveq	#4-1,d1
.cp:	movea.l	a0,a1
	moveq	#8-1,d2
.cr:	clr.l	(a1)+
	clr.l	(a1)+
	clr.l	(a1)+
	clr.l	(a1)+
	clr.l	(a1)+
	lea	40-20(a1),a1
	dbf	d2,.cr
	lea	$1f40(a0),a0
	dbf	d1,.cp
	movea.l	($404).l,a0
	jsr	(draw_prompt).l
.have:	lea	dm_m,a0				; M: rows 0 and 9 none, a long each side (dm_m: 10 rows of 7)
	move.w	#DM_PR_H*7-1,d0
.z:	clr.l	(a0)+
	dbf	d0,.z
	lea	(prompt_cache).l,a0
	moveq	#4-1,d1
.mp:	lea	dm_m+(7+1)*4,a1
	moveq	#8-1,d2
.mr:	moveq	#5-1,d3
.ml:	move.l	(a0)+,d0
	or.l	d0,(a1)+
	dbf	d3,.ml
	addq.l	#2*4,a1
	dbf	d2,.mr
	dbf	d1,.mp
	lea	dm_m+4,a0			; H: M widened a pixel left and right (dm_h: 10 rows of 5)
	lea	dm_h,a1
	moveq	#DM_PR_H-1,d2
.hr:	moveq	#5-1,d3
.hl:	move.l	(a0),d0
	move.l	d0,d4
	add.l	d4,d4
	or.l	d4,d0
	move.l	(a0),d4
	lsr.l	#1,d4
	or.l	d4,d0
	move.l	4(a0),d4			; (the next long's first pixel, the last's of the one before)
	rol.l	#1,d4
	andi.l	#1,d4
	or.l	d4,d0
	move.l	-4(a0),d4
	ror.l	#1,d4
	andi.l	#$80000000,d4
	or.l	d4,d0
	move.l	d0,(a1)+
	addq.l	#4,a0
	dbf	d3,.hl
	addq.l	#2*4,a0
	dbf	d2,.hr
	lea	dm_and,a2			; the masks: each plane, each row
	lea	dm_or,a3
	lea	(prompt_cache).l,a4
	moveq	#0,d1				; plane
.op:	moveq	#0,d2				; row
.or:	moveq	#0,d3				; long
.ol:	move.w	d2,d0				; d5 = D (H a row up and down too)
	mulu.w	#5*4,d0
	lea	dm_h,a0
	adda.w	d0,a0
	move.w	d3,d0
	lsl.w	#2,d0
	adda.w	d0,a0
	move.l	(a0),d5
	tst.w	d2
	beq.b	.u
	or.l	-5*4(a0),d5
.u:	cmp.w	#DM_PR_H-1,d2
	beq.b	.d
	or.l	5*4(a0),d5
.d:	move.w	d2,d0				; d6 = M
	mulu.w	#7*4,d0
	lea	dm_m+4,a0
	adda.w	d0,a0
	move.w	d3,d0
	lsl.w	#2,d0
	move.l	(a0,d0.w),d6
	moveq	#0,d7				; d7 = this plane's pixels (rows 1-8)
	tst.w	d2
	beq.b	.np
	cmp.w	#DM_PR_H-1,d2
	beq.b	.np
	move.l	(a4)+,d7
.np:	tst.w	d1
	bne.b	.p2
	move.l	d6,d0				; plane 1: and ~M, or (D - M) + P
	not.l	d0
	move.l	d0,(a2)+
	and.l	d0,d5
	or.l	d7,d5
	move.l	d5,(a3)+
	bra.b	.n
.p2:	not.l	d5				; planes 2-4: and ~D, or P
	move.l	d5,(a2)+
	move.l	d7,(a3)+
.n:	addq.w	#1,d3
	cmp.w	#5,d3
	bcs.b	.ol
	addq.w	#1,d2
	cmp.w	#DM_PR_H,d2
	bcs.b	.or
	addq.w	#1,d1
	cmp.w	#4,d1
	bcs.b	.op
	movem.l	(a7)+,d0-d7/a0-a6
	rts

dm_sp:		dc.l	0			; demo_run's stack (dm_end)
dm_t0:		dc.l	0			; vbl_count at the fight's first frame
dm_mode:	dc.w	0			; game_mode, opt_difficulty before
dm_diff:	dc.w	0
dm_how:		dc.w	0			; dm_end's d7
dm_tl:		dc.l	0			; demo_load's start
dm_loaded:	dc.b	0			; demo_load done (this page's file)
	even
dm_pal:		dcb.w	16,0			; dm_fade_in's palette
dm_left:	dc.w	0			; the button in fire_frames: frames still held
	cnop	0,4
dm_ai1:		dcb.b	DM_AI_MAX,0		; the other AI's state (dm_swap)
	cnop	0,4
dm_m:		dcb.l	DM_PR_H*7,0		; the prompt's text, its edge, the masks (dm_prompt_make)
dm_h:		dcb.l	DM_PR_H*5,0
dm_and:		dcb.l	4*DM_PR_H*5,0
dm_or:		dcb.l	4*DM_PR_H*5,0
