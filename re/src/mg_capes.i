; mg_capes.i - Miguel's pictures' capes held (mg_res.i mg_post; in song 1's place since 2026-11-17: the room past
; the box tables had 4 bytes left). assets/kit/miguel/redraw_frames.py prints these, from cape_fix.py's places
; (his redraw of 2026-11-16): his frame, the cape's frame, its x (px from his picture's left edge), its y (its
; bottom row this many rows above his picture's), the cape's first row in its frame and its rows (0: all of the
; frame). Drawn over him: where his hand, his legs or his blade are in front, the cape's picture has them cut
; out of it; so a cape a picture of his. No frame was left for his walk's passing step's (22: 0-21 and 24-31
; are taken, 23 would be the walk's third picture, frames.i WK_FRAME2): it is under the walk's in frame 24.
mg_capes:
	dc.b	0,25,38,8,0,0			; jump (1: its roll, the same picture): in his front fist
	dc.b	1,25,38,8,0,0
	dc.b	2,26,29,4,0,0			; the aerial thrust
	dc.b	3,17,27,6,0,0			; the stance (15, 16 too)
	dc.b	4,MG_F_PROPS,-34,0,MG_P_FLOOR,MG_P_FLOOR_H	; the crouching thrust: on the floor behind him
	dc.b	5,MG_F_PROPS,-16,0,MG_P_FLOOR,MG_P_FLOOR_H	; the sweep: on the floor at the middle of its spin
						; (user 2026-11-17: its spin turns him and the cape, behind him at -30,
						; was 28 px elsewhere with each turn; "anything so long as the cape isn't
						; displaced during the spin sweep": turned, his picture (80 wide) is drawn
						; 64 px to the left, measured in FS-UAE, so the turn's axis is 8 px left of
						; its middle: the cape's 48 px about it, -16 from either facing's edge)
	dc.b	6,24,27,4,0,44			; the walk
	dc.b	7,27,44,7,0,0			; reeling
	dc.b	10,28,13,11,0,0			; the lunge: in his rear hand
	dc.b	11,30,21,2,0,0			; the crouch
	dc.b	12,30,21,2,0,0
	dc.b	13,30,21,2,0,0
	dc.b	14,29,34,17,0,0			; the kick: behind his leg
	dc.b	15,17,27,6,0,0
	dc.b	16,17,27,6,0,0
	dc.b	22,24,26,4,44,39		; the walk's passing step: the cape under the walk's in frame 24
	dc.b	-1
	even
