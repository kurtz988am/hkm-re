; cont.i - the remaster's continues (user 2026-11-26): a story's or gauntlet's, CONTINUES 0-3 in OPTIONS > GAME
; (menu.i opt_continues, default 1: the idle timeout restores it as the others), the count left resident
; (cont_left: set at a game's start, menu.i attract_menu; it outlives the fight's half and the menus' half's
; reload). A lost fight (versus.i fight_lost, talk.i lost_scene): the winner's win scene, the story's losses
; too; its wait (talk.i win_scene): with a continue left "PRESS FIRE TO CONTINUE", a count from 9 to 0 a second
; and the continues left in the pre-fight screen's red letters (L_001822, drawn on the screen shown); a fresh
; press of fire (either button) or Return the same fight again from round 1, the score kept; the count out,
; Esc: GAME OVER there for 2 s, then the game's end as before; none left: GAME OVER at once as the quote streams
; (user 2026-11-26), the win scene's usual wait (which the same keys end too, Esc at once: critic 2026-11-26), held
; 2 s more, then the game's end.
; Three parts (CONT_PART), placed by the room: the Amiga's in Tiertex's free pockets (hkm.s: 1 and 2 in
; free_18fc, 3 in free_1c00); the ST's pockets hold menu_str.i's all, so its part 1 in the resident tail
; (demo_res.i), 2 and 3 in the menus' half (talk.i). So they reach the rest by absolute addresses, each other
; pc-relative within a part; they write only resident bytes (tools_ovlcheck.py rule 2).
	ifeq	CONT_PART-1				; resident data (the menu's value list: its tables')
CS_COUNT	equ	10*50			; the count's frames (vbl_count): 9 to 0, a second each
CS_OVER		equ	2*50			; GAME OVER's
	even
cont_left:	dc.w	0			; the game's continues left
vals_continues:	dc.l	txt_cont_0,txt_player1+7,txt_player2+7,txt_cont_3,0	; ("1", "2": PLAYER 1's, 2's last)
txt_continues:	dc.b	'CONTINUES',0
txt_cont_0:	dc.b	'0',0
txt_cont_3:	dc.b	'3',0
	endc
	ifeq	CONT_PART-2				; the lines (constant)
txt_cs_fire:	dc.b	'PRESS FIRE TO CONTINUE',0
txt_cs_count:	dc.b	'#   # LEFT',0		; (the count's digit, the continues left: cs_count)
txt_cs_over:	dc.b	'GAME OVER',0
	endc
	ifeq	CONT_PART-3				; code: talk.i win_scene's wait's lines
	even
cs_over:					; GAME OVER, held CS_OVER frames
	bsr.b	cs_go
	move.l	(vbl_count).l,d0
	add.l	#CS_OVER,d0
.w:	jsr	(wait_vbl).l
	cmp.l	(vbl_count).l,d0
	bhi.b	.w
	rts

cs_go:						; the lines' rows cleared, GAME OVER (keeps d4-d6)
	movea.l	($408).l,a0
	lea	(PF_STATUS+1)*40(a0),a0
	moveq	#4-1,d1
.p:	move.w	#(200-PF_STATUS-1)*10-1,d0
.c:	clr.l	(a0)+
	dbf	d0,.c
	lea	$1f40-(200-PF_STATUS-1)*40(a0),a0
	dbf	d1,.p
	lea	txt_cs_over(pc),a0
	move.w	#PF_STATUS*40,d0		; (on into cs_text)
; a0 = a text, d0 = its row's offset: in the red letters on the screen shown (talk.i pf_line_a0, pf_buf).
; Keeps d4-d6 (the wait's).
cs_text:
	lea	(pf_buf).l,a1
	jsr	(pf_cat).l
cs_line:					; (a1: the line's end in pf_buf)
	movem.l	d4-d6,-(a7)
	movea.l	($408).l,a0
	jsr	(pf_line_a0).l
	movem.l	(a7)+,d4-d6
	rts

cs_fire:					; the offer
	lea	txt_cs_fire(pc),a0
	move.w	#PF_STATUS*40,d0
	bra.b	cs_text

cs_count:					; d0 = the digit (9 .. 0), the continues left
	lea	txt_cs_count(pc),a0
	lea	(pf_buf).l,a1
	jsr	(pf_cat).l
	add.b	#'0',d0
	move.b	d0,(pf_buf).l
	move.w	(cont_left).l,d0
	add.b	#'0',d0
	move.b	d0,(pf_buf+4).l
	move.w	#PF_COUNT*40,d0
	bra.b	cs_line
	endc
