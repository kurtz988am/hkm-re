; pfload.i - the fight's loads during the pre-fight screen (the remaster; user 2026-11-05: the wait
; between the pre-fight screen and the fight had grown, the stage, the starter, the props, the fight's
; code and the fighters' slots all loaded after the talk). Once the screen is shown (qol.i prefight_shown:
; pf_todo), the first pass of its wait (qol.i prefight_wait: pf_load) loads them all, the talk going on
; meanwhile from the VBL (fixes.i: pf_vbl, the text streamed); a fire press then does not leave the screen,
; it is kept (user) and acted on when the loads are done (talk.i prefight_skip). Then the wait as before.
; - The screen's palette: copied out of the 320 stage file ($68002, its ($440)), which the wide stage
;   covers.
; - The HUD packed first (hud.i hud_pack: the back screen its scratch), then the stage (wide.i wide_load,
;   the starter's file with it), the props (props.i), the fight's half and the slots (spec.i spec_in,
;   spec_delta): into the back screen ($404 after the screen's swap: the talk is drawn on the shown one),
;   at their places' offsets from OVL_AREA, since the menus' half, which the talk runs from, is still in
;   the overlay's area.
; - The wait's end (prefight_wait, its loop done: pf_place): the area copied into place before the
;   screen's fade (L_001ca8, which copies the shown screen over the back one); the fight's code in
;   (ovl.i ovl_now), the slots' characters set. ovl.i ovl_pre's loads then find them done (pf_did: wide.i,
;   props.i; hud.i its own flag; ovl_fight ovl_now); wide.i round_wide clears pf_did.

	ifne	OVL_PART				; (the menus' half: in all through the screen; 2026-11-09: room)
	even
; qol.i prefight_wait, first: on the screen's first pass (pf_todo), the loads.
pf_load:
	tst.b	pf_todo
	beq.w	.r
	sf	pf_todo
	movem.l	d0-d7/a0-a6,-(a7)
	movea.l	($440).l,a0			; the screen's palette, out of the 320 stage
	lea	(pf_pal).l,a1
	moveq	#16-1,d0
.p:	move.w	(a0)+,(a1)+
	dbf	d0,.p
	move.l	#pf_pal,($440).l
	sf	pf_q
	st	pf_on				; (the talk from the VBL: pf_vbl)
	jsr	(hud_pack).l
	jsr	(wide_load).l
	jsr	(snd_props).l			; the props, each fight's sounds (sfxload.i)
	bsr.w	mt_pick				; the fight's song
	move.l	($404).l,d0			; the fight's code: into the back screen
	sub.l	#OVL_AREA,d0
	move.l	d0,(spec_delta).l
	lea	(pf_entry).l,a0
	move.l	($404).l,(a0)
	jsr	(disk_load).l
	jsr	(spec_in).l
	clr.l	(spec_delta).l
	move.l	(spec_char).l,pf_spec		; (no slot's hook before they are in place)
	move.l	#-1,(spec_char).l
	st	pf_did
	sf	pf_on
	jsr	(tl_soon).l			; (the fight's loads done: the motor off now, tl_vbl.i)
	tst.b	pf_q				; a press while loading: now (user)
	beq.b	.x
	jsr	(prefight_skip).l
.x:	movem.l	(a7)+,d0-d7/a0-a6
.r:	rts

; pf_load, the fight's files in: its song (user 2026-11-13: song 1 or a second one, the industrial song then,
; the rock tune on three channels since 2026-11-14, content/fight_rock.py: "50/50 chance of
; being selected on each fight"; "the two songs must not live in memory together at the same time: each will
; be loaded at the start of a fight and used for all its rounds"): one picked, loaded into song 1's place
; (its header and tracks: build.py fight_songs, raw on the disk) unless there already (song1.i mt_ind). The
; jingle (song 2) plays meanwhile: song 1's place unused. The coin: the beam's position after the loads
; (d0, d1 free: pf_load's).
mt_pick:
	ifnd	ST
	move.w	($dff006).l,d0			; the beam after the loads: its line's bit 0 ...
	else					; (the ST: the frame's line as the platform tells it, st_abi.i)
	jsr	(ST_LINE).l
	endc
	move.w	d0,d1
	lsr.w	#8,d1
	lsr.b	#3,d0				; ... with its horizontal position's bit 3 (its bit 0 alone,
	eor.b	d1,d0				; mkb156-159: 8 picks of 11 the industrial song; it follows
	andi.w	#1,d0				; the CPU's bus slots)
	neg.b	d0				; 0 song 1, -1 the second song
; d0.b: 0 song 1, -1 the second song, into song 1's place if not there; memory.i av_attract: song 1 back.
; The second song (user 2026-11-19: the Atari ST original's own fight tune remixed, content/st_remix.py, in
; tune3's place) plays song 1's samples and strings6 (resident): its file alone, nothing else changes (tune3
; brought its own samples, swapped with song 1's here till then: the pointers, the hush before a swap). The
; jingle (song 2) plays meanwhile from its own header: song 1's place unused.
mt_put:
	cmp.b	(mt_ind).l,d0
	bne.b	.go
	rts
.go:	move.b	d0,(mt_ind).l
	lea	mt_disk(pc),a0
	move.l	#MT_DISK1,8(a0)
	tst.b	d0
	beq.b	.l
	move.l	#MT_DISK2,8(a0)
.l:	jmp	(disk_load_at).l		; the song's header and half tracks

; title_res.i ti_boot, the songs' samples in: song 1's own
ms_boot:
	ifd	ST				; (the ST: no samples)
	rts
	endc
	lea	ms_0(pc),a0
	jmp	(disk_load_at).l

; The pre-fight jingle's own kick and chord (user 2026-11-17: the remix's kick and tune3's guitar in it, whichever
; fight song is loaded; content/jingle_remix.py own()): here, in the menus' half, which is in memory through the
; pre-fight screen. Samples 11 and 12 of song 2 (hkm.s song_hkmtwo); their pointers: song1.i mt_song; the
; jingle stopped as the fight's half takes this place (sfxload.i snd_ovl: the content area has no room).
jk_kick:	incbin	"../build/jingle_kick.bin"
jk_open:	incbin	"../build/jingle_open.bin"
	even

mt_disk:	dc.l	song_hkmone,song1_end-song_hkmone,0	; dest, length, the disk's offset
						; (build.py FIGHT_SONGS: MT_DISK1 song 1's, MT_DISK2 the other)
ms_0:		dc.l	s_hallbrass,mu_end-s_hallbrass,MS_0	; (build.py SMP_KEYS)

	endc
	ifne	RES_PART
	even
; fixes.i's VBL, while pf_on: the text streamed (talk.i stream_tick), a fire press kept.
pf_vbl:
	movem.l	d0-d7/a0-a6,-(a7)
	jsr	(stream_tick).l
	jsr	(L_002146).l			; (the stick and the keyboard -> $400)
	jsr	(any_fire).l
	beq.b	.r
	st	pf_q
.r:	movem.l	(a7)+,d0-d7/a0-a6
	rts

; qol.i prefight_wait, its loop done (eq kept): the staged overlay's area into place.
pf_place:
	tst.b	pf_did
	beq.b	.r
	tst.b	(ovl_now).l
	bne.b	.r
	movem.l	d0/a0-a1,-(a7)
	movea.l	($404).l,a0
	lea	(OVL_AREA).l,a1
	move.w	#(OVL_END-OVL_AREA)/2-1,d0
.c:	move.w	(a0)+,(a1)+
	dbf	d0,.c
	jsr	(snd_ovl).l			; (ovl_now set; the sounds staged into steinway's place:
	move.l	pf_spec(pc),(spec_char).l	; sfxload.i)
	movem.l	(a7)+,d0/a0-a1
.r:	ori.b	#4,ccr				; (eq: the loop's end)
	rts

pf_entry:	dc.l	0,OVL_F_LEN		; dest (the back screen), length, track (build.py)
		dc.w	OVL_F_TRACK
pf_spec:	dc.l	-1			; the slots' characters, set when in place
pf_pal:		dcb.w	16,0			; the pre-fight screen's palette
pf_todo:	dc.b	0			; ne: the screen shown, its loads to do
pf_on:		dc.b	0			; ne: loading (pf_vbl)
pf_q:		dc.b	0			; ne: fire pressed while loading
pf_did:		dc.b	0			; ne: done during the screen (ovl_pre's loads skipped)
	even
	endc
