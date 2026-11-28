	ifne	RES_PART
	even
; scores.i - the scores page's text and the text pages' line geometry (CONTENT builds, the freed
; samples' block; content.i's page cycle calls them). The credits, the disclaimer and the scores in
; 32-character lines (user: room for longer lines and the games' modes); the name entry in Tiertex's 25
; on the table itself.

; Scores page text. Normally the table's ranks, scores and initials in 32-character lines, each
; with the mode it was played in (hs_mode: user), the prompt line blank (it blinks in place
; instead); during name entry ($44e) the real table, whose "ENTER YOUR INITIALS" line the original
; shows. Tiertex's staircase kept: rank n's score in column 3 + n.
PAGE_COLS	equ	32
	endc
	ifne	OVL_PART
	even
scores_page:
	move.w	#SCORES_PAUSE,(pause_len).w
	tst.w	($44e).l
	bne.w	.real
	movem.l	d0-d3/a0-a2,-(a7)
	lea	(scores_copy).l,a1
	move.w	#13*PAGE_COLS-1,d0
.s:	move.b	#' ',(a1,d0.w)
	dbf	d0,.s
	lea	(D_00128e).l,a0			; rank 1's score (Tiertex's rows: 26 bytes apart)
	lea	hs_mode(pc),a2
	moveq	#0,d1				; rank - 1
.row:	move.w	d1,d0				; its score's place: line x 32 + 4 + rank - 1
	mulu.w	#PAGE_COLS+1,d0
	lea	(scores_copy+4).l,a1
	adda.w	d0,a1
	move.w	d1,d0				; the rank, ".. " before the score
	addq.w	#1,d0
	cmp.w	#10,d0
	bcs.b	.one
	move.b	#'1',-5(a1)
	moveq	#0,d0
.one:	add.b	#'0',d0
	move.b	d0,-4(a1)
	move.b	#'.',-3(a1)
	move.b	#'.',-2(a1)
	moveq	#12-1,d0			; the score, a space, the initials
.sc:	move.b	(a0)+,(a1)+
	dbf	d0,.sc
	move.b	#'.',1(a1)			; " .." and the mode (user)
	move.b	#'.',2(a1)
	move.b	(a2,d1.w),3(a1)
	lea	26-12(a0),a0
	addq.w	#1,d1
	cmp.w	#10,d1
	bcs.b	.row
	movem.l	(a7)+,d0-d3/a0-a2
	move.l	#scores_copy,(text_page).w
	bra.b	page_geom
.real:	move.l	#hiscore_table,(text_page).w
						; (on into page_geom)
; The page's line geometry (low memory, hkm.s L_001092): Tiertex's 25 columns from column 7 for
; the real table (name entry), else 32 from column 4.
page_geom:
	cmpi.l	#hiscore_table,(text_page).w
	beq.b	.t
	move.w	#PAGE_COLS,(page_cols).w
	move.w	#(40-PAGE_COLS)/2,(page_x).w
	move.w	#40-PAGE_COLS,(page_clip).w
	rts
.t:	move.w	#25,(page_cols).w
	move.w	#7,(page_x).w
	move.w	#15,(page_clip).w
	rts

; versus.i fight_lost, after Tiertex's L_000eac (its new score's row marked "#" for the initials):
; the modes follow the rows, the new row's mode the game's (S story, G gauntlet; versus scores are
; never recorded: no L_000eac).
hs_record:
	tst.w	($44e).l
	beq.b	.r
	movem.l	d0-d1/a0-a1,-(a7)
	lea	(D_00128e+9).l,a0		; rank 1's initials
	moveq	#0,d0
.f:	cmpi.b	#'#',(a0)
	beq.b	.got
	lea	26(a0),a0
	addq.w	#1,d0
	cmp.w	#10,d0
	bcs.b	.f
	bra.b	.x
.got:	lea	hs_mode+9(pc),a1		; the rows below, one down
	moveq	#9,d1
.sh:	cmp.w	d0,d1
	beq.b	.set
	move.b	-1(a1),(a1)
	subq.l	#1,a1
	subq.w	#1,d1
	bra.b	.sh
.set:	move.b	#'S',(a1)
	cmpi.w	#GM_GAUNTLET,(game_mode).l
	bne.b	.x
	move.b	#'G',(a1)
.x:	movem.l	(a7)+,d0-d1/a0-a1
.r:	rts
	endc
	ifne	RES_PART
	even
hs_mode:	dc.b	'SSSSSSSSSS'		; each rank's mode (Tiertex's own scores: story)
	even
	endc
