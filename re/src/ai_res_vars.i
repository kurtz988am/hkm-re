; ai_res_vars.i - the new AI's button (ai_res_code.i): resident in the remaster, as its hook.
ai_left:	dc.w	0			; frames its button stays down (fire_vbl)
ai_rec:		dcb.b	8,0			; its button (as fire_frames: frames held.w, down, press,
						; release, done, pending, age)
	ifd	ST
ai_tp:		dc.b	0			; ne: this update's pace has a frame added (engine.i tick_pace)
ai_skip:	dc.b	0			; armed ($FF) at a read, down a frame at a time (ai_vbl)
	endc
