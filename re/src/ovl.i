; ovl.i - the remaster's overlay: its area (OVL_AREA-OVL_END, the samples' block's end: build.py, samples.i)
; holds the menus' half (ovl_text.i: the texts, the front end's code) or, in a fight, the fight's
; (ovl_fight.i: the AI, blocking, the engine, the moves), each a packed file on the disk (build.py:
; OVL_F_TRACK, OVL_T_TRACK; dz.i). The fight's in after the pre-fight
; talk (ovl_pre, in L_0008e8 in place of its two calls), the texts back as the fight returns (ovl_after,
; at L_0008b0) or Esc leaves it (qol.i esc_to_title). Nothing runs from the area but in its own time
; (tools_callgraph.py: the front end never reaches the fight's half, the fight never the texts).

ovl_pre:					; L_0008e8: the pre-fight talk, the fight's code in,
	jsr	(L_001eb6).l			; the round's start
	jsr	(hud_pack).l			; (the HUD sheet packed: hud.i)
	jsr	(wide_load).l			; (a wide stage's picture: wide.i)
	jsr	(props_load).l			; (the fighters' props: props.i)
	bsr.b	ovl_fight
	jmp	(L_002f06).l

ovl_after:					; L_0008b0: the fight, then the texts back
	jsr	(L_0008e8).l
	bsr.b	ovl_text
	lea	(D_002226).l,a0			; (the replaced lea)
	rts

; versus.i slot2_round: the AI's round reset, only with the fight's code in. The fight's load (L_000ca6)
; resets a round too, before the pre-fight talk: the texts still in (user's Guru #4: ai_round ran there);
; the code arrives fresh anyway, its state cleared.
ovl_ai_round:
	tst.b	ovl_now
	beq.b	.r
	jmp	(ai_round).l
.r:	rts

ovl_fight:
	tst.b	ovl_now
	bne.b	.r
	move.l	a0,-(a7)
	lea	ovl_f_entry(pc),a0
	jsr	(disk_load).l
	movea.l	(a7)+,a0
	st	ovl_now
	jsr	(spec_in).l			; the fighters' own code (spec.i)
.r:	rts

ovl_text:
	jsr	(hud_full).l			; the whole HUD sheet back (hud.i)
	tst.b	ovl_now
	beq.b	.r
	move.l	a0,-(a7)
	lea	ovl_t_entry(pc),a0
	jsr	(disk_load).l
	movea.l	(a7)+,a0
	sf	ovl_now
	jsr	(spec_out).l			; (the fighters' slots: gone)
	sf	(prompt_cached).l		; (its pixels: in the half, fresh from the disk)
.r:	rts

ovl_f_entry:	dc.l	OVL_AREA,OVL_F_LEN		; dest, length, track (build.py)
		dc.w	OVL_F_TRACK
ovl_t_entry:	dc.l	OVL_AREA,OVL_T_LEN
		dc.w	OVL_T_TRACK
ovl_now:	dc.b	0				; 0: the texts in, else the fight's code
	even
