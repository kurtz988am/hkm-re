; ai_res_code.i - the new AI's per-frame hook (qol.i fire_vbl) and its button test (versus.i slot2_held):
; resident in the remaster (samples.i), every frame, the menus too; the rest of ai.i is the fight's overlay
; (hkm.s, ovl.i). Included in ai.i in the other builds.

; fire_vbl (each frame): the AI's button, as a hand's
ai_vbl:
	movem.l	d0/a0,-(a7)
	ifd	ST				; (the ST: a fight's update is 4 frames, the Amiga's 3: its button
	lea	ai_skip(pc),a0			; counts 3 frames from a read (ai.i ai_input), not the next 3, then
	tst.b	(a0)				; every one again: 3 from a read to the next, as the AI's plan has it,
	beq.b	.go				; whatever frame its thinking ends in; a round's start, the final fall's
	subq.b	#1,(a0)				; slow motion: the Amiga's count, or 2 less. Else a medium or strong
	cmpi.b	#$fb,(a0)			; blow went off an update or two early, with the stick still the
	bhi.b	.go				; plan's "pre": a standing blow; user 2026-11-19)
	cmpi.b	#$f8,(a0)
	bhi.b	.r
	sf	(a0)
.go:
	endc
	tst.w	ai_left
	sne	d0
	lea	ai_rec(pc),a0
	jsr	(fire_track).l
	tst.w	ai_left
	beq.b	.r
	subq.w	#1,ai_left
.r:	movem.l	(a7)+,d0/a0
	rts

; ne while the AI's button is down, waiting, or still to be pressed (Brutus's charge waits for it)
ai_held:
	tst.b	ai_rec+2
	bne.b	.r
	tst.b	ai_rec+6
	bne.b	.r
	tst.w	ai_left
.r:	rts

