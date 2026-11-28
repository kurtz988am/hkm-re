; st_sys.i - the Atari ST under the game: taking the machine over, the frame's interrupt, the MFP, the keyboard
; and joysticks (the IKBD), the screen's address and palette. (What the Amiga's hkm.s start, irq_level3,
; read_keyboard and its copper lists did.)
;
; sys_init: from the boot (supervisor mode, TOS running): interrupts off, every MFP interrupt off but ours,
;   our vectors, 50 Hz, low resolution, the keyboard told to report joysticks and no mouse.
; sys_vbl:  the frame's interrupt: sys_ticks counted, the screen and the palette asked for put in (sys_show,
;   sys_pal: so that both change between two frames), the drive's light (st_disk.i fd_vbl), then the game's own
;   hook (sys_hook, a routine's address or 0).
; The keyboard: sys_keys, a byte a key (the ST's scan codes, 0-127): set while it is down; sys_key: the last one
;   pressed (0: none since it was read). The joysticks: sys_joy0, sys_joy1 (port 0 is the mouse's socket, port 1
;   the usual one): bit 0 up, 1 down, 2 left, 3 right, 7 the button.

MFP		equ	$fffffa00
ACIA_KBD	equ	$fffffc00		; control / status; +2: data
ACIA_MIDI	equ	$fffffc04

sys_init:
	move.w	#$2700,sr
	lea	(MFP).w,a0
	moveq	#0,d0
	move.b	d0,$07(a0)			; no MFP interrupt enabled
	move.b	d0,$09(a0)
	move.b	d0,$13(a0)			; none let through
	move.b	d0,$15(a0)
	move.b	d0,$19(a0)			; timers A, B stopped
	move.b	d0,$1b(a0)
	move.b	#$40,$17(a0)			; its vectors from $100; an interrupt's end is automatic
	lea	sys_vbl(pc),a1
	move.l	a1,($70).w
	lea	sys_rte(pc),a1
	move.l	a1,($68).w			; (the line's interrupt: never let through, SR's level 3)
	lea	sys_kbd(pc),a1
	move.l	a1,($118).w
	move.b	#3,(ACIA_MIDI).w		; the MIDI port: reset, no interrupt of its own (it shares the line)
	move.b	#$15,(ACIA_MIDI).w
	move.b	#3,(ACIA_KBD).w			; the keyboard's: reset, 8 bits, receive interrupts
	move.b	#$96,(ACIA_KBD).w
	bset	#6,$09(a0)			; the keyboard's interrupt (the MFP's input 4)
	bset	#6,$15(a0)
	move.b	#2,($ffff820a).w		; 50 Hz
	clr.b	($ffff8260).w			; low resolution
	moveq	#$12,d0				; the keyboard: no mouse reports,
	bsr.s	sys_ikbd
	moveq	#$14,d0				; a joystick's report at each change
	bsr.s	sys_ikbd
	move.w	#$2300,sr
	rts

; a command byte to the keyboard's processor
sys_ikbd:
.w:	btst	#1,(ACIA_KBD).w			; its sender free
	beq.s	.w
	move.b	d0,(ACIA_KBD+2).w
	rts

sys_vbl:
	movem.l	d0-d2/a0-a2,-(sp)
	addq.l	#1,(sys_ticks).l
	move.l	(sys_show).l,d0			; a screen to show from this frame on
	beq.s	.pal
	clr.l	(sys_show).l
	lsr.l	#8,d0
	move.b	d0,($ffff8203).w
	lsr.w	#8,d0
	move.b	d0,($ffff8201).w
.pal:	move.l	(sys_pal).l,d0			; a palette (16 words)
	beq.s	.disk
	clr.l	(sys_pal).l
	movea.l	d0,a0
	lea	($ffff8240).w,a1
	moveq	#16-1,d0
.c:	move.w	(a0)+,(a1)+
	dbf	d0,.c
.disk:	bsr.w	fd_vbl
	move.l	(sys_hook).l,d0
	beq.s	.r
	movea.l	d0,a0
	jsr	(a0)
.r:	movem.l	(sp)+,d0-d2/a0-a2
sys_rte:
	rte

; the keyboard's interrupt: every byte waiting. A byte of $F6 and over starts a report of more bytes ($FE, $FF:
; a joystick's, one byte; the others, never asked for, are passed over by their length); any other is a key:
; pressed, or let go with bit 7 set.
sys_kbd:
	ifd	SYS_KBD_NEST			; (the game's: the raster list's timer must not wait for a key's work:
	bclr	#6,(MFP+$15).w			; the keyboard's own interrupt held off in the MFP, the others let in)
	move.w	#$2500,sr
	endc
	movem.l	d0-d2/a0,-(sp)
.next:	move.b	(ACIA_KBD).w,d0
	btst	#0,d0
	beq.w	.out
	moveq	#0,d0
	move.b	(ACIA_KBD+2).w,d0
	move.b	(kbd_left).l,d1
	bne.s	.more
	cmpi.b	#$f6,d0
	bcs.s	.key
	move.b	d0,(kbd_kind).l
	lea	kbd_len-$f6(pc),a0
	move.b	(a0,d0.w),(kbd_left).l
	bra.s	.next
.more:	subq.b	#1,d1
	move.b	d1,(kbd_left).l
	move.b	(kbd_kind).l,d2
	cmpi.b	#$fd,d2				; a joystick's ($FE port 0, $FF port 1) or both ($FD: port 0's
	bcs.s	.next				; byte, then port 1's: taken where it differs from the last
	beq.s	.both				; report, so a lost one is put right, and a test's own write to
	subi.b	#$fe,d2				; sys_joy0, sys_joy1 kept)
	bra.s	.set
.both:	moveq	#1,d2
	sub.b	d1,d2
	andi.w	#1,d2
	lea	(kbd_lj).l,a0
	cmp.b	(a0,d2.w),d0
	beq.w	.next
.set:	andi.w	#1,d2
	lea	(kbd_lj).l,a0
	move.b	d0,(a0,d2.w)
	lea	(sys_joy0).l,a0
	move.b	d0,(a0,d2.w)
	bra.w	.next
.key:	lea	(sys_keys).l,a0
	bclr	#7,d0
	sne	d1				; d1: let go
	not.b	d1				; ($FF: pressed)
	move.b	d1,(a0,d0.w)
	beq.s	.game
	move.b	d0,(sys_key).l
.game:	ifd	SYS_GAME_KEYS			; the game's own table: a byte an Amiga key code (hkm.s read_keyboard's)
	move.l	(key_table).l,d2
	beq.w	.next
	lea	sys_amiga(pc),a0
	move.b	(a0,d0.w),d0
	bmi.w	.next				; (a key the Amiga's game has no code for)
	movea.l	d2,a0
	move.b	d1,(a0,d0.w)
	ifd	GAME_MODE			; (the ST has one Alternate: the Amiga's Left Alt, player 2's fire in
	cmpi.b	#$64,d0				; versus; in the other modes player 1's too, the Amiga's Right Alt
	bne.w	.next				; (qol.i keys_p1), which Caps Lock gives always, in its place on the
	cmpi.w	#2,(GAME_MODE).l		; keyboard: user 2026-11-19, "Is there a keyboard control for Player
	beq.w	.next				; 1?": its fire had no key)
	move.b	d1,$65(a0)
	endc
	endc
	bra.w	.next
.out:	movem.l	(sp)+,d0-d2/a0
	ifd	SYS_KBD_NEST
	move.w	#$2600,sr
	bset	#6,(MFP+$15).w
	endc
	rte

	ifd	SYS_GAME_KEYS
; the ST's scan codes as the Amiga's key codes ($FF: none): Esc, 1-0, the letters, space, Return, the function
; keys, the arrows, Help, Delete, Tab, Backspace, the Shifts, Control, Alternate (the Left Alt), Caps Lock (the
; Right Alt: player 1's fire, in its place right of the space bar), the keypad's Enter
sys_amiga:
	dc.b	$ff,$45,$01,$02,$03,$04,$05,$06,$07,$08,$09,$0a,$0b,$0c,$41,$42	; $00
	dc.b	$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$1a,$1b,$44,$63,$20,$21	; $10
	dc.b	$22,$23,$24,$25,$26,$27,$28,$29,$2a,$00,$60,$2b,$31,$32,$33,$34	; $20
	dc.b	$35,$36,$37,$38,$39,$3a,$61,$ff,$64,$40,$65,$50,$51,$52,$53,$54	; $30 (Caps Lock: Right Alt)
	dc.b	$55,$56,$57,$58,$59,$ff,$ff,$ff,$4c,$ff,$4a,$4f,$ff,$4e,$5e,$ff	; $40
	dc.b	$4d,$ff,$ff,$46,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff	; $50
	dc.b	$30,$ff,$5f,$5a,$5b,$5c,$5d,$3d,$3e,$3f,$2d,$2e,$2f,$1d,$1e,$1f	; $60
	dc.b	$0f,$3c,$43,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff	; $70
	endc

kbd_len:	dc.b	7,5,2,2,2,2,6,2,1,1	; the bytes after $F6 .. $FF
kbd_left:	dc.b	0
kbd_kind:	dc.b	0
kbd_lj:		dc.b	0,0			; the joysticks as last reported (ports 0, 1)
	ifnd	SYS_JOY_OWN
sys_joy0:	dc.b	0
sys_joy1:	dc.b	0
	endc
sys_key:	dc.b	0
		even
sys_ticks:	dc.l	0
sys_show:	dc.l	0
sys_pal:	dc.l	0
sys_hook:	dc.l	0
sys_keys:	ds.b	128
