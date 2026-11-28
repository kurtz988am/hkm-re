; ai.i - the new AI (6d, docs/ai.md): DIFFICULTY BALANCED's opponent (TIERTEX: Tiertex's, L_003a26).
; Its reference is model/ai.py, which it follows routine for routine, in the same integers (scores in
; 1/16, chances in 1/256) and with the game's random numbers (L_0015d4); the model is turbo-timed, the
; original timing's numbers here (the jump's arc, the steps) are its equivalents.
;
; A player: each update (tick_ai, engine.i) it looks at the opponent as he was its reaction time ago,
; decides when free, and moves its stick and button; its button goes through slot 2's input stage as a
; human's does (fire_vbl tracks it frame by frame, fire_decide makes the blow and its strength), so a
; strong blow costs it the hold it costs you. What it knows it works out at a round's start from the
; hit boxes (box_tables), the moves and the jump's arc (ai_know): no tables made beforehand.
; Here for slot 2 (a6 = D_002276, a5 = D_002226); the code takes a6 / a5 as given.
	ifnd	AI_ENCAN
AI_ENCAN	equ	1
; en_can: from the fight's overlay a short call (2 bytes less: user 2026-11-09, room for Miguel's vault)
ai_encan	macro
	ifd	OVL_FIGHT
	bsr.w	en_can
	else
	jsr	(en_can).l
	endc
	endm
	endc

AI_HIST		equ	16			; snapshots of the opponent kept
AI_SNAP		equ	12			; px.w, y.w, frame.b, flags.b, bottle x.w, y.w, kind.b, (pad)
AI_PLAN		equ	24			; plan steps (stick.b, press frames.b)
AI_CLOSE	equ	80			; px: no bottles from nearer (fair play, user)
AI_SPAM		equ	600			; decaying counters (1/32 a tick, +256 an event)
AI_PIN		equ	400
AI_LET_OUT	equ	10
AI_HOVER	equ	256			; (hovering: only at one who attacks)
CHAR_SHEPSKI	equ	2
CHAR_HELGA	equ	4
CHAR_MERKEVA	equ	10
CHAR_MARIA	equ	3
A_CHARGE	equ	10			; attacks past the floor ones (EM_PUNCH .. EM_SPINSWEEP)
A_LEAP		equ	11			; (the remaster: Shepski's leaping bite, shepski.i)
A_BOTTLE_HI	equ	12
A_BOTTLE_LO	equ	13
A_JUMPIN	equ	14
A_LASSO		equ	15			; (the remaster: Helga's chain lasso, helga.i)
A_HIP		equ	16			; (the remaster: Maria's hip check, her kiss: maria.i)
A_KISS		equ	17
A_THROW		equ	18			; (the remaster: Igor's hip throw, igor.i)
	ifd	AV
A_FZTHROW	equ	19			; (the remaster: Franz's throw by the press, his lob, keg, splash:
A_LOB		equ	20			; franz.i fz_ai_lands)
A_KEG		equ	21
A_SPLASH	equ	22
A_BARK		equ	23			; (the remaster: Shepski's bark, offered by fight_res.i ai_bark, its
						; plan shepski.i sh_aiplan: none of the attacks' tables read for it)
O_BASE		equ	24
	else
O_BASE		equ	20
	endc
CHAR_IGOR	equ	1
CHAR_HANS	equ	7
O_APPROACH	equ	O_BASE			; the other options
O_BACKOFF	equ	O_BASE+1
O_RETREAT	equ	O_BASE+2
O_CROUCH	equ	O_BASE+3
O_JUMP		equ	O_BASE+4
O_LETOUT	equ	O_BASE+5
O_JUMPOVER	equ	O_BASE+6
O_LEAVE		equ	O_BASE+7
O_ANTIAIR	equ	O_BASE+8
O_WAIT		equ	O_BASE+9
O_RETREAT6	equ	O_BASE+10		; (Franz's: 'retreat' too)
O_JUMPBOT	equ	O_BASE+11		; dodging a bottle
O_DUCKBOT	equ	O_BASE+12
O_RECOVER	equ	O_BASE+13		; LIFEBAR RECHARGE BALANCED: standing to refill ...
O_STEPOUT	equ	O_BASE+14		; ... first stepping out of his reach
O_BLOCK		equ	O_BASE+15		; the remaster: blocking a blow coming (blocks.i),
O_LOWBLOCK	equ	O_BASE+16		; standing, or crouching against a low one
	ifd	AV
O_BLOCKKEG	equ	O_BASE+17		; Franz's keg: a crouching block, ...
O_JUMPKEG	equ	O_BASE+18		; ... or over it, towards him
AI_FZ_GAP	equ	51			; updates his AI lets pass after a throw before the next (3 s; not
						; the splash; user: no relentless spammer)
AI_KEG_CHG	equ	14			; his backing off to charge the keg (far off): its score
	endc
AI_BLOCK	equ	38			; its score (x caution), the ticks back is held
AI_BLOCK_T	equ	4
AI_BLOCKER	equ	128			; he blocked lately (+256 a block seen; one: ~22 ticks): his guard's
AI_BLOCK_ADJ	equ	10			; other side worth more, what he blocks less
RECOVER_MIN	equ	4			; points short, at least
RECOVER_CAP	equ	16			; refilled a round, at most
RECOVER_GAP	equ	24			; px beyond his reach to stand
AI_ATTACKS	equ	$443c			; frame bits: 2, 3, 4, 5, $A, $E
AI_HIGHS	equ	$440c			; 2, 3, $A, $E
AI_LOWS		equ	$0030			; 4, 5
AI_ATTACKS_L	equ	AI_ATTACKS|1<<$11|1<<$14	; (the remaster: Maria's backfist, hip check)
AI_HIGHS_L	equ	AI_HIGHS|1<<$11|1<<$14
AI_HSPAM	equ	600			; his high blows started lately (ai_hspam, as ai_spam,
AI_HS_LOW	equ	24			; half as slow a decay): no jump-ins (a high kick takes
AI_HS_DUCK	equ	20			; jumpers), the low blows worth more, his high blow ducked
AI_HS_IN	equ	30			; if it passes over a crouch, a step in as he recovers
						; (user 2026-10-31: Kwon jumped into Maria's mashed kicks)
AI_CROUCHES	equ	$3830			; 4, 5, $B, $C, $D
AI_NONE		equ	$8000			; an interval's lo: none
FR_LOW_Y0	equ	-10			; the bottles' boxes (slots.i fr_fly: 12 x 8 in the 16 x 16)
FR_LOW_Y1	equ	-2

; ---- the update ---------------------------------------------------------------------------------
ai_tick:					; tick_ai (BALANCED): a6 = me, a5 = the other
	movem.l	d0-d7/a0-a5,-(a7)
	ifd	AV
	tst.w	ai_leapc			; Shepski's leap: its cooldown runs down
	beq.b	.lc
	subq.w	#1,ai_leapc
.lc:
	endc
	bsr.w	ai_know
	ifd	AV
	jsr	(ai_mk_tick).l			; (Merkeva's missiles that hit me: fight_res.i; then Franz's
						; jump-ins' record: ai_fz.i ai_fz_tick)
	endc
	bsr.w	ai_observe
	bsr.w	ai_decide			; d0 = stick, d1 = press frames (0: none)
	ifd	AV
	jsr	(fs_gripped).l			; gripped by Igor's throw (spec.i): slip it, or not
	beq.b	.ng
	bsr.w	ai_escape
	bra.b	.in
.ng:	sf	ai_esc
.in:
	endc
	bsr.w	ai_input
	movem.l	(a7)+,d0-d7/a0-a5
	rts

	ifd	AV
; gripped by Igor's throw (spec.i fs_gripped, fs_slip; user 2026-11-01): once a grab, a chance (my
; accuracy - 128 in 256: ~5% at the first place, ~45% at the last; user: to see whether it is abused) to
; slip it: let go, then away (a fresh press); else nothing; no press either way. d0 = stick, d1 = 0.
ai_escape:
	moveq	#0,d1
	tst.b	ai_esc
	bne.b	.k
	movem.l	d1-d7/a0-a6,-(a7)
	jsr	(L_0015d4).l			; (the game's random numbers)
	movem.l	(a7)+,d1-d7/a0-a6
	andi.w	#$ff,d0
	move.w	ai_acc(pc),d2
	sub.w	#128,d2
	move.b	#1,ai_esc			; (decided: held)
	cmp.w	d2,d0
	bge.b	.k
	move.b	#2,ai_esc			; (decided: slip, letting go first)
.k:	moveq	#0,d0
	cmpi.b	#2,ai_esc
	bne.b	.a
	move.b	#3,ai_esc
	rts
.a:	cmpi.b	#3,ai_esc
	bne.b	.r
	move.w	ai_back(pc),d0			; away from him
.r:	rts
	endc

; slot 2's input stage (fire_input's, one button): the stick, and the blow fire_decide makes of the
; button's frames so far; a new press starts after this read (fire_vbl counts it from the next frame).
ai_input:
	ifd	ST				; (the ST: the frames its pace adds to the Amiga's not counted by its
	ifnd	AI_OLD				; button, ai_res_code.i ai_vbl, from the end of a read: its thinking can
	move.w	sr,-(a7)			; take a frame, or three, first; fewer than 3 since the last read,
	ori.w	#$0700,sr			; when its thinking ended a frame later then, or two reads one after
.cu:	cmpi.b	#$fc,(ai_skip).l		; the other (the ST's Turbo, fixes.i st_tick): the rest counted now,
	bls.b	.ar				; the frame's interrupt held off: two at once lost a count)
	jsr	(ai_vbl).l
	bra.b	.cu
.ar:	move.w	(a7)+,sr
	endc
ai_read:					; (the read itself, the button counted: atari/emu/ai_same.py)
	endc
	andi.w	#$f,d0
	move.w	d0,$6(a6)
	tst.w	$36(a6)				; fire masked (after an attack): the decision waits
	bne.b	.np
	movem.l	d1/a0,-(a7)
	jsr	(fire_state).l			; d4
	lea	(ai_rec).l,a0
	jsr	(fire_decide).l			; d0: the strength, or -1
	movem.l	(a7)+,d1/a0
	tst.w	d0
	bmi.b	.np
	move.w	d0,$a(a6)
	ori.w	#$10,$6(a6)
.np:	tst.w	d1
	beq.b	.r
	move.w	d1,ai_left
.r:
	ifd	ST
	ifnd	AI_OLD				; (armed once the press is in: a frame between the read and it was
	move.b	(ai_tp).l,(ai_skip).l		; counted on the button let go)
	endc
	endc
	rts

	ifnd	AV
	include	"ai_res_code.i"			; (the remaster: resident, samples.i; the rest an overlay)
	endc

; round_reset: a round starts afresh (the model: AI.new_round)
ai_round:
	movem.l	d0/a0,-(a7)
	lea	ai_state(pc),a0
	move.w	#ai_state_end-ai_state-1,d0
.c:	clr.b	(a0)+
	dbf	d0,.c
	move.w	#-1,ai_kchar
	movem.l	(a7)+,d0/a0
	rts

; ---- what it sees ------------------------------------------------------------------------------
ai_observe:
	ifd	AV
	tst.w	ai_fzgap			; (Franz: before his next throw)
	beq.b	.fg
	subq.w	#1,ai_fzgap
.fg:
	endc
	move.w	$46(a6),d0			; my energy: any rise is the recharge (ai_recov)
	move.w	ai_preven(pc),d1
	beq.b	.pe
	cmp.w	d1,d0
	bls.b	.pe
	sub.w	d1,d0
	add.w	d0,ai_recov
	move.w	$46(a6),d0
.pe:	move.w	d0,ai_preven
	lea	ai_hist(pc),a0			; the opponent now: px, y, frame, flags (1 reeling, 2 down,
	move.w	ai_hpos(pc),d0			; 4 celebrating, 8 turned away)
	mulu.w	#AI_SNAP,d0
	adda.w	d0,a0
	movea.l	a5,a1
	bsr.w	ai_px
	lsr.w	#4,d1
	move.w	d1,(a0)+
	move.w	$2(a5),(a0)+
	move.b	$5(a5),(a0)+
	moveq	#0,d0
	tst.w	$3e(a5)
	beq.b	.h
	moveq	#1,d0
.h:	move.w	$3c(a5),d1
	or.w	$40(a5),d1
	beq.b	.d
	addq.b	#2,d0
.d:	tst.w	$42(a5)
	beq.b	.w
	addq.b	#4,d0
.w:	move.l	d0,-(a7)			; 8: turned away (mid-spin)
	movea.l	a5,a1
	bsr.w	ai_side
	move.w	d0,d1
	move.l	(a7)+,d0
	cmp.w	$8(a5),d1
	beq.b	.t
	addq.b	#8,d0
.t:	move.b	d0,(a0)+
	clr.l	(a0)				; a bottle on its way to me: x, y, kind
	clr.w	4(a0)
	tst.w	(D_002366+6).l
	beq.b	.nb
	tst.b	(fr_kind).l
	beq.b	.nb
	cmpa.l	(fr_target).l,a6
	bne.b	.nb
	move.w	(D_002366).l,d0
	lsl.w	#3,d0
	move.w	d0,(a0)
	move.w	(D_002366+2).l,2(a0)
	move.b	(fr_kind).l,4(a0)
.nb:	tst.w	(D_002366+6).l			; my bottle (Franz): its kind, and whether it landed
	beq.b	.gone
	tst.b	(fr_kind).l
	beq.b	.gone
	cmpa.l	(fr_target).l,a5
	bne.b	.gone
	tst.w	ai_mybot
	bne.b	.bd
	moveq	#0,d0
	move.b	(fr_kind).l,d0
	move.w	d0,ai_mybot
	ifd	AV
	cmp.w	#FR_MAT,d0			; (Franz's but the splash: the gap)
	bcs.b	.ng
	cmp.w	#FR_SPLASH,d0
	beq.b	.ng
	move.w	#AI_FZ_GAP,ai_fzgap
.ng:
	endc
	add.w	d0,d0
	lea	ai_thrown(pc),a0
	addq.w	#1,(a0,d0.w)
	bra.b	.bd
.gone:	move.w	ai_mybot(pc),d0			; (gone: it shattered on him if he reels from now)
	beq.b	.bd
	clr.w	ai_mybot
	tst.w	$3e(a5)
	beq.b	.bd
	tst.w	ai_ohit
	bne.b	.bd
	add.w	d0,d0
	lea	ai_landed(pc),a0
	addq.w	#1,(a0,d0.w)
.bd:
	move.w	ai_hpos(pc),d0
	addq.w	#1,d0
	andi.w	#AI_HIST-1,d0
	move.w	d0,ai_hpos
	cmpi.w	#AI_HIST,ai_hn
	bcc.b	.full
	addq.w	#1,ai_hn
.full:	move.w	ai_spam(pc),d0			; his attacks, as they start
	move.w	d0,d1
	lsr.w	#5,d1
	sub.w	d1,d0
	move.w	$4(a5),d1
	bsr.w	ai_isatk
	beq.b	.ns
	move.w	ai_prev(pc),d1
	bsr.w	ai_isatk
	bne.b	.ns
	add.w	#256,d0
.ns:	move.w	d0,ai_spam
	ifd	AV
	bsr.w	ai_hs_count
	endc
	move.w	$4(a5),ai_prev
	move.w	ai_pinned(pc),d0		; my blows on him cornered
	move.w	d0,d1
	lsr.w	#5,d1
	sub.w	d1,d0
	tst.w	$3e(a5)
	beq.b	.np
	tst.w	ai_ohit
	bne.b	.np
	movea.l	a5,a1
	moveq	#8,d2
	bsr.w	ai_cornered
	beq.b	.np
	add.w	#256,d0
.np:	move.w	d0,ai_pinned
	move.w	$3e(a5),ai_ohit
	ifd	AV
	bsr.w	ai_blk_seen
	endc
	move.w	$3e(a6),d0			; ticks since a blow landed (either way)
	or.w	$3e(a5),d0
	beq.b	.q
	clr.w	ai_quiet
	rts
.q:	cmpi.w	#$7fff,ai_quiet
	bcc.b	.r
	addq.w	#1,ai_quiet
.r:	rts

; d1 = a frame: ne if an attack frame; ai_inset: d2 = the set (frame bits)
	ifd	AV
; d1 = his frame: ne if he is Shepski (GAMEPLAY ENHANCED) and it is a tell of his: flat in his crouch ($B-$D:
; the dash's or the leap's start), galloping ($15), leaping ($13), as the model reads them (ai.py sh_low,
; sh_high: a player sees them coming)
ai_shtell:
	tst.w	(opt_gameplay).l
	beq.b	.n
	cmpi.w	#CHAR_SHEPSKI,ai_ochar
	bne.b	.n
	cmp.w	#$13,d1
	beq.b	.y
	cmp.w	#$15,d1
	beq.b	.y
	cmp.w	#$b,d1
	bcs.b	.n
	cmp.w	#$d,d1
	bhi.b	.n
.y:	andi.b	#$fb,ccr			; (ne)
	rts
.n:	ori.b	#4,ccr				; (eq)
	rts
	endc

ai_isatk:
	ifnd	AV
	move.w	#AI_ATTACKS,d2
	else
	move.l	#AI_ATTACKS_L,d2
	endc
ai_inset:
	ifnd	AV
	cmp.w	#16,d1
	else
	cmp.w	#32,d1				; (the remaster: frames past 15, long sets)
	endc
	bcc.b	.no
	btst	d1,d2
	rts
.no:	cmp.w	d1,d1				; (eq)
	rts
	ifd	AV
; ai_observe: ai_hspam decays (1/64 an update), +256 as a high blow of his starts on the floor (d1, d2 free)
ai_hs_count:
	move.l	d0,-(a7)
	move.w	ai_hspam(pc),d0
	move.w	d0,d1
	lsr.w	#6,d1
	sub.w	d1,d0
	move.w	$4(a5),d1
	move.l	#AI_HIGHS_L,d2
	bsr.b	ai_inset
	beq.b	.n
	move.w	ai_prev(pc),d1
	bsr.w	ai_isatk
	bne.b	.n
	cmpi.w	#EN_FLOOR,$2(a5)
	bne.b	.n
	add.w	#256,d0
.n:	move.w	d0,ai_hspam
	move.l	(a7)+,d0
	rts
; ai_attack_options, d0 = a score, d6 = an attack: + AI_HS_LOW for a low one against his high spam;
; + AI_LEAP_PUN for Shepski's leap at a spammer recovering (user 2026-10-31)
AI_LEAP_PUN	equ	20
ai_hs_low:
	cmp.w	#A_LEAP,d6
	bne.b	.nl
	tst.b	ai_spammer
	beq.b	.nl
	tst.b	ai_oopen
	beq.b	.nl
	add.w	#AI_LEAP_PUN,d0
.nl:	cmpi.w	#AI_HSPAM,ai_hspam
	bcs.b	.r
	cmp.w	#EM_CPUNCH,d6
	bcs.b	.r
	cmp.w	#EM_SPINSWEEP,d6
	bhi.b	.r
	add.w	#AI_HS_LOW,d0
.r:	rts
; ai_other_options, d0 = the crouch's score (his high blow coming): eq if it meets my crouch (no duck),
; else ne, d0 + AI_HS_DUCK against his high spam
ai_hs_duck:
	movem.l	d0-d4,-(a7)
	move.w	ai_ochar(pc),d0
	move.w	ai_sframe(pc),d1
	move.w	ai_kchar(pc),d2
	moveq	#$c,d4
	move.w	ai_dist(pc),d3
	bsr.w	ai_meets
	movem.l	(a7)+,d0-d4			; (movem keeps the flags)
	beq.b	.ok
	cmp.w	d0,d0				; (eq: it meets the crouch)
	rts
.ok:	cmpi.w	#AI_HSPAM,ai_hspam
	bcs.b	.ne
	add.w	#AI_HS_DUCK,d0
.ne:	andi.b	#$fb,ccr			; (ne)
	rts
	endc

; a1 = a fighter: d1 = its x in 1/16 px (turbo: +$4C; original: x * 128)
ai_px:
	tst.b	(turbo).l
	beq.b	.o
	move.w	$4c(a1),d1
	rts
.o:	move.w	$0(a1),d1
	lsl.w	#7,d1
	rts

; a1 = a fighter: d0 = 1 if it is right of the other ($45E is slot 1's view at this point)
ai_side:
	move.w	($45e).l,d0
	cmpa.l	#D_002226,a1
	beq.b	.r
	eori.w	#1,d0
.r:	rts

; a1 = a fighter, d2 = margin (px): ne if its back is within the margin of the wall
ai_cornered:
	movem.l	d0-d4/a6,-(a7)
	move.w	d2,d3
	lsl.w	#4,d3				; (1/16 px)
	bsr.b	ai_side
	move.w	($45e).l,d4
	move.w	d0,($45e).l			; (en_limits: $45E = a6 is right of the other)
	movea.l	a1,a6
	jsr	(en_limits).l			; d1 = lo, d2 = hi
	move.w	d4,($45e).l
	move.w	d1,d4
	bsr.b	ai_px				; d1 = its x
	tst.w	d0
	bne.b	.right
	sub.w	d4,d1				; px - lo
	bra.b	.c
.right:	sub.w	d1,d2				; hi - px
	move.w	d2,d1
.c:	cmp.w	d3,d1
	sle	ai_flag
	movem.l	(a7)+,d0-d4/a6
	tst.b	ai_flag
	rts

; ---- what it knows (the model: Know) -------------------------------------------------------------
; Made when the pairing changes (and every round, ai_round): my attacks, their reach intervals on him
; standing and crouching (ai_iv by frame, ai_iv_air for the jump-in by the arc's height), my reach,
; the nearest we can stand (ai_touch), his reach on me (ai_oreach), the values of my blows (ai_v16),
; my skill by his place ($42E).
ai_know:
	movea.l	a6,a1
	bsr.w	ai_char				; d0 = my character
	move.w	d0,d6
	movea.l	a5,a1
	bsr.w	ai_char
	move.w	d0,d7				; his
	cmp.w	ai_kchar(pc),d6
	bne.b	.new
	cmp.w	ai_ochar(pc),d7
	bne.b	.new
	rts
.new:	move.w	d6,ai_kchar
	move.w	d7,ai_ochar
	movea.l	a6,a1				; my attacks
	lea	ai_attacks(pc),a0
	bsr.w	ai_list
	move.w	d0,ai_natt
	moveq	#CAN_CROUCH,d0			; does he crouch
	exg	a5,a6
	ai_encan
	exg	a5,a6
	sne	ai_dcrouch
	move.w	d6,d0				; the nearest we can stand: our fronts touching
	bsr.w	ai_front
	move.w	d1,d2
	move.w	d7,d0
	bsr.w	ai_front
	add.w	d2,d1
	sub.w	#16,d1
	move.w	d1,ai_touch
	lea	ai_iv(pc),a2			; intervals by attack frame and his stance
	lea	ai_frames(pc),a3
	ifnd	AV
	moveq	#5-1,d5
	else
	moveq	#7-1,d5
	endc
.fr:	moveq	#0,d1
	move.b	(a3)+,d1
	moveq	#0,d3
	bsr.w	ai_iv2
	dbf	d5,.fr
	lea	ai_iv_air(pc),a2		; the flying kick (frame 2) at each height of the arc
	bsr.w	ai_arc				; a3 = the arc, d5 = its length
	subq.w	#1,d5
.ar:	moveq	#2,d1
	moveq	#0,d3
	move.b	(a3)+,d3
	bsr.w	ai_iv2
	dbf	d5,.ar
	move.w	#AI_NONE,d0			; my reach (standing, crouching): my floor attacks' widest
	move.w	#AI_NONE,d1			; (none: 0)
	lea	ai_attacks(pc),a0
	move.w	ai_natt(pc),d2
	bra.b	.re
.rl:	moveq	#0,d3
	move.b	(a0)+,d3
	cmp.w	#EM_SPINSWEEP,d3
	bhi.b	.re
	bsr.w	ai_fi				; d3 = its frame's index
	lsl.w	#3,d3
	lea	ai_iv(pc),a1
	cmpi.w	#AI_NONE,(a1,d3.w)
	beq.b	.c1
	cmp.w	2(a1,d3.w),d0
	bge.b	.c1
	move.w	2(a1,d3.w),d0
.c1:	cmpi.w	#AI_NONE,4(a1,d3.w)
	beq.b	.re
	cmp.w	6(a1,d3.w),d1
	bge.b	.re
	move.w	6(a1,d3.w),d1
.re:	dbf	d2,.rl
	cmp.w	#AI_NONE,d0
	bne.b	.r0
	moveq	#0,d0
.r0:	cmp.w	#AI_NONE,d1
	bne.b	.r1
	moveq	#0,d1
.r1:	move.w	d0,ai_reach
	move.w	d1,ai_reach+2
	bsr.w	ai_oreach_make			; his reach on me standing
	bsr.w	ai_tatt_make			; Tiertex's hover tick
	bsr.w	ai_v16_make			; my blows' values
	move.w	($42e).l,d0			; my skill, by his place
	cmp.w	#9,d0
	bls.b	.p
	moveq	#9,d0
.p:	mulu.w	#8,d0
	lea	ai_skills(pc),a0
	adda.w	d0,a0
	move.w	(a0)+,ai_react
	move.w	(a0)+,ai_acc
	move.w	(a0)+,ai_strong
	move.w	(a0)+,ai_saggr
	move.w	d6,d0				; my temperament (moves.txt): aggression, caution, desperation
	lsl.w	#3,d0
	lea	(ai_temper).l,a0
	adda.w	d0,a0
	move.w	(a0)+,ai_taggr
	move.w	(a0)+,ai_tcaut
	move.w	(a0)+,ai_tdesp
	bra.w	ai_temperament

; aggression, eagerness and caution now (the model: AI.temperament): the temperament's, moved by its
; desperation near losing (below a third of the energy, more as it falls; half as much again on the
; round that would lose the fight): aggression x (100 + x) / 100, caution x (100 - x) / 100 (at
; least 10), x = desperation x d / 256, d = (16 - energy) x 16
ai_temperament:
	movem.l	d0-d2/a0,-(a7)
	moveq	#16,d0
	sub.w	$46(a6),d0
	bpl.b	.p
	moveq	#0,d0
.p:	lsl.w	#4,d0
	lea	($436).l,a0			; (its knockdowns left: slot 2's, slot 1's)
	cmpa.l	#D_002226,a6
	bne.b	.s
	lea	($434).l,a0
.s:	cmpi.w	#1,(a0)
	bne.b	.l
	mulu.w	#3,d0
	lsr.w	#1,d0
.l:	muls.w	ai_tdesp(pc),d0
	divs.w	#256,d0
	move.w	d0,d2				; x
	move.w	#100,d1
	add.w	d2,d1
	muls.w	ai_taggr(pc),d1
	divs.w	#100,d1				; the temperament's aggression now
	move.w	d1,d0
	mulu.w	ai_saggr(pc),d0			; x the skill's / 100
	divu.w	#100,d0
	move.w	d0,ai_aggr
	sub.w	#100,d1				; eagerness: (aggression - 100) / 5, from 0
	bpl.b	.e
	moveq	#0,d1
.e:	ext.l	d1
	divu.w	#5,d1
	move.w	d1,ai_eager
	move.w	#100,d1
	sub.w	d2,d1
	muls.w	ai_tcaut(pc),d1
	divs.w	#100,d1
	cmp.w	#10,d1
	bge.b	.c
	moveq	#10,d1
.c:	move.w	d1,ai_caution
	movem.l	(a7)+,d0-d2/a0
	rts

	ifd	AV
; ---- blocking (the remaster, blocks.i; the model: AI.observe, decide) -----------------------------
; observe: his blocks, by the picture he shows (bk_pic: the crouch, or standing), counted as they start
ai_blk_seen:
	movem.l	d0-d1/a0,-(a7)
	lea	ai_blkhi(pc),a0
	bsr.b	.decay
	lea	ai_blklo(pc),a0
	bsr.b	.decay
	lea	(bk_pic).l,a0
	cmpa.l	#D_002226,a5
	beq.b	.s
	addq.l	#2,a0
.s:	move.w	(a0),d0
	beq.b	.x
	tst.w	ai_oblk
	bne.b	.x
	lea	ai_blkhi(pc),a0
	cmp.w	#BKC_FRAME,d0			; (a crouching block's own picture: low)
	beq.b	.lo
	cmp.w	#$b,d0
	bcs.b	.add
	cmp.w	#$d,d0
	bhi.b	.add
.lo:	lea	ai_blklo(pc),a0
.add:	add.w	#256,(a0)
.x:	move.w	d0,ai_oblk
	movem.l	(a7)+,d0-d1/a0
	rts
.decay:	move.w	(a0),d0
	move.w	d0,d1
	lsr.w	#5,d1
	sub.w	d1,d0
	move.w	d0,(a0)
	rts

; d0 = an attack's score, d6 = the attack: against a blocker, the other side of his guard (lows against a
; standing one, jump-ins against a crouching one) worth more, what he blocks less (not the bottles)
ai_blk_adj:
	ifd	AV
	cmp.w	#A_THROW,d6			; Igor's throw takes a blocker (unblockable): worth
	bne.b	.nt				; more against either guard
	cmpi.w	#AI_BLOCKER,ai_blkhi
	bcs.b	.t2
	add.w	#AI_BLOCK_ADJ,d0
.t2:	cmpi.w	#AI_BLOCKER,ai_blklo
	bcs.b	.r
	add.w	#AI_BLOCK_ADJ,d0
	rts
.nt:	cmp.w	#A_FZTHROW,d6			; (nor Franz's thrown ones)
	bcc.b	.r
	endc
	cmp.w	#A_BOTTLE_HI,d6
	beq.b	.r
	cmp.w	#A_BOTTLE_LO,d6
	beq.b	.r
	cmpi.w	#AI_BLOCKER,ai_blkhi
	bcs.b	.nh
	cmp.w	#EM_CPUNCH,d6
	bcs.b	.hm
	cmp.w	#EM_SPINSWEEP,d6
	bhi.b	.hm
	add.w	#AI_BLOCK_ADJ,d0
	bra.b	.nh
.hm:	sub.w	#AI_BLOCK_ADJ,d0
.nh:	cmpi.w	#AI_BLOCKER,ai_blklo
	bcs.b	.r
	cmp.w	#A_JUMPIN,d6
	bne.b	.lm
	add.w	#AI_BLOCK_ADJ,d0
	rts
.lm:	sub.w	#AI_BLOCK_ADJ,d0
.r:	rts

; his blow coming (attacking, and in reach or in the air), GAMEPLAY ENHANCED, not Shepski: block it,
; crouching against a low one (if I crouch), else standing; against Shepski (the remaster) by his tells: his
; leap ($13) standing (it comes in the air), his dash (its crouch, gallop, bite: $B-$D, $15, 5) crouching
; (user 2026-10-31: a crouching block only, but Helga's and Brutus's; ai.py SH_STAND_BLOCK)
ai_block_opts:
	movem.l	d0-d2,-(a7)
	tst.w	(opt_gameplay).l
	ifnd	AV
	beq.b	.r
	tst.b	ai_oatk
	beq.b	.r
	else					; (the remaster's longer: Shepski's guard)
	beq.w	.r
	tst.b	ai_oatk
	bne.b	.atk
	jsr	(ai_toward).l			; (or in the air coming at me: ai_fz.i)
	beq.w	.r
.atk:
	endc
	tst.b	ai_threat
	bne.b	.t
	tst.b	ai_oair
	ifnd	AV
	beq.b	.r
	else
	beq.w	.r
	endc
.t:	movea.l	a6,a1
	bsr.w	ai_char
	cmp.w	#CHAR_SHEPSKI,d0
	ifnd	AV
	beq.b	.r
	else
	beq.w	.r
	endc
	move.w	ai_sframe(pc),d1
	ifd	AV
	cmpi.w	#CHAR_SHEPSKI,ai_ochar
	bne.b	.nsh
	cmp.w	#$13,d1				; (his leap: standing)
	beq.b	.hi
	cmp.w	#$15,d1				; (his dash: low; Brutus's horns too)
	beq.b	.shl
	cmp.w	#5,d1
	beq.b	.shl
	cmp.w	#$1d,d1				; (his counter-bite, 29: low)
	beq.b	.shl
	cmp.w	#$b,d1
	bcs.b	.nsh
	cmp.w	#$d,d1
	bhi.b	.nsh
.shl:	cmp.w	#CHAR_BRUTUS,d0
	beq.b	.hi
	bra.b	.low
.nsh:
	endc
	ifnd	AV
	move.w	#AI_LOWS,d2
	else
	move.l	#AI_LOWS,d2
	endc
	bsr.w	ai_inset
	beq.b	.hi
.low:
	ifnd	AV
	cmp.w	#CHAR_HELGA,d0			; (Helga's knee guard stops low blows standing,
	beq.b	.hi				; blocks.i)
	else
	move.w	#1<<CHAR_HELGA|1<<CHAR_MERKEVA|1<<6,d2	; (standing blocks that stop low blows: Helga's
	btst	d0,d2				; knee guard, Merkeva's shield, Brutus's shoulder:
	bne.b	.hi				; blocks.i BK_ANY)
	endc
	cmpi.w	#EM_CHARGE,(D_002226+$20).l	; (Brutus's charge: frame 4, not low)
	beq.b	.hi
	cmpi.w	#EM_CHARGE,(D_002276+$20).l
	beq.b	.hi
	moveq	#CAN_CROUCH,d0
	ai_encan
	bne.b	.lo
	ifnd	AV
	cmpi.w	#5,ai_sframe			; (Shepski's dash-bite: standing too, blocks.i)
	bne.b	.r
	cmpi.w	#CHAR_SHEPSKI,ai_ochar
	bne.b	.r
	bra.b	.hi
	else
	bra.b	.r
	endc
.lo:	moveq	#O_LOWBLOCK,d1
	bra.b	.o
.hi:	moveq	#O_BLOCK,d1
.o:	moveq	#AI_BLOCK,d0
	bsr.w	ai_pct
	moveq	#0,d2
	bsr.w	ai_offer
.r:	movem.l	(a7)+,d0-d2
	rts
	endc

; d0 = d0 x my caution / 100 (rounded towards 0)
ai_pct:
	muls.w	ai_caution(pc),d0
	divs.w	#100,d0
	ext.l	d0
	rts

; a1 = a fighter: d0 = its character
ai_char:
	move.w	(slot_char).l,d0
	cmpa.l	#D_002226,a1
	beq.b	.r
	move.w	(slot_char+2).l,d0
.r:	rts

; a1 = a fighter, a0 = a list: its attacks (Know.attacks' order), d0 = how many
ai_list:
	movem.l	d1-d2/a0/a6,-(a7)
	movea.l	a1,a6
	moveq	#0,d1				; the count
	moveq	#EM_PUNCH,d2
.f:	move.w	d2,d0
	ai_encan
	beq.b	.n
	bsr.w	ai_char_a6
	cmp.w	#CHAR_FRANZ,d0			; (Franz's kick and sweep are his bottles)
	bne.b	.a
	ifd	AV
	tst.w	(opt_gameplay).l		; (the remaster's: the sweeps' inputs his crouching
	beq.b	.ft				; punch and lob, franz.i)
	cmp.w	#EM_SWEEP,d2
	bcc.b	.n
	bra.b	.a
.ft:
	endc
	cmp.w	#EM_KICK,d2
	beq.b	.n
	cmp.w	#EM_SWEEP,d2
	beq.b	.n
.a:	move.b	d2,(a0)+
	addq.w	#1,d1
.n:	addq.w	#1,d2
	cmp.w	#EM_SPINSWEEP,d2
	bls.b	.f
	bsr.w	ai_char_a6
	cmp.w	#CHAR_FRANZ,d0
	bne.b	.nf
	ifd	AV
	tst.w	(opt_gameplay).l
	beq.b	.fb
	move.b	#A_FZTHROW,(a0)+		; (the remaster: his throws, lob, keg, splash)
	move.b	#A_LOB,(a0)+
	move.b	#A_KEG,(a0)+
	move.b	#A_SPLASH,(a0)+
	addq.w	#4,d1
	bra.b	.nf
.fb:
	endc
	move.b	#A_BOTTLE_HI,(a0)+
	move.b	#A_BOTTLE_LO,(a0)+
	addq.w	#2,d1
.nf:	cmp.w	#CHAR_BRUTUS,d0
	bne.b	.nb
	move.b	#A_CHARGE,(a0)+
	addq.w	#1,d1
.nb:
	ifd	AV
	tst.w	(opt_gameplay).l		; the remaster, ENHANCED: Shepski's leaping bite
	beq.b	.nl
	cmp.w	#CHAR_SHEPSKI,d0
	bne.b	.nl
	move.b	#A_LEAP,(a0)+
	addq.w	#1,d1
.nl:	cmp.w	#CHAR_HELGA,d0			; Helga's lasso
	bne.b	.nhl
	move.b	#A_LASSO,(a0)+
	addq.w	#1,d1
.nhl:	cmp.w	#CHAR_MARIA,d0			; Maria's hip check, her kiss (maria.i mr_ai_lands)
	bne.b	.nmr
	move.b	#A_HIP,(a0)+
	move.b	#A_KISS,(a0)+
	addq.w	#2,d1
.nmr:	cmp.w	#CHAR_IGOR,d0			; Igor's throw (igor.i ig_ai_lands), Hans's (hans.i
	beq.b	.ig				; hn_ai_lands)
	cmp.w	#CHAR_HANS,d0
	bne.b	.nig
.ig:	move.b	#A_THROW,(a0)+
	addq.w	#1,d1
.nig:
	endc
	moveq	#CAN_JUMP,d0			; a jump-in: he jumps and has the flying kick
	ai_encan
	beq.b	.r
	moveq	#EM_FLYKICK,d0
	ai_encan
	beq.b	.r
	move.b	#A_JUMPIN,(a0)+
	addq.w	#1,d1
.r:	move.w	d1,d0
	movem.l	(a7)+,d1-d2/a0/a6
	rts

ai_char_a6:
	movem.l	a1,-(a7)
	movea.l	a6,a1
	bsr.w	ai_char
	movem.l	(a7)+,a1
	rts

; a box's x byte (\1) into \2 as a word: unsigned in the remaster (its pictures up to 128 px and more wide:
; Maria's side kick's box to x 128+ read as -108, her AI never took it; user 2026-11-07), signed as before
; in the others (Tiertex's frames under 128 px; their bytes kept)
bx_x	macro
	ifd	AV
	moveq	#0,\2
	move.b	\1,\2
	else
	move.b	\1,\2
	ext.w	\2
	endc
	endm

; d0 = a character: d1 = its standing body's front (the widest x1 of its guard's boxes; none: 16)
ai_front:
	movem.l	d0/a0,-(a7)
	moveq	#$f,d1
	bsr.w	ai_box				; a0
	moveq	#16,d1
	tst.b	1(a0)
	beq.b	.r
	bx_x	1(a0),d1
	tst.b	5(a0)
	beq.b	.r
	bx_x	5(a0),d0
	cmp.w	d0,d1
	bge.b	.r
	move.w	d0,d1
.r:	movem.l	(a7)+,d0/a0
	rts

; d0 = a character, d1 = a frame: a0 = its record in box_tables (frames past 17: 16's; the remaster:
; the slot's that holds the character, pack.i SLOT_BOXES)
ai_box:
	movem.l	d0-d1,-(a7)
	cmp.w	#FRAMES_MAX,d1
	bcs.b	.f
	moveq	#16,d1
.f:
	ifnd	AV
	mulu.w	#BX_FIGHTER,d0
	mulu.w	#BX_REC,d1
	add.l	d1,d0
	lea	(box_tables).l,a0
	adda.l	d0,a0
	else
	mulu.w	#BX_REC,d1
	lea	(KWON_DIR+SLOT_BOXES).l,a0
	cmp.w	(slot_char).l,d0
	beq.b	.s
	lea	(ENEMY_DIR+SLOT_BOXES).l,a0
.s:	adda.l	d1,a0
	endc
	movem.l	(a7)+,d0-d1
	rts

; a2 -> two intervals (lo.w, hi.w: standing, crouching) of my attack frame d1, raised d3 px, on him
; (d6 me, d7 him); a2 advanced
ai_iv2:
	movem.l	d0-d7,-(a7)
	moveq	#$f,d4
	bsr.b	.one
	moveq	#$f,d4
	tst.b	ai_dcrouch
	beq.b	.s
	moveq	#$c,d4
.s:	bsr.b	.one
	movem.l	(a7)+,d0-d7
	rts
.one:	move.w	d6,d0				; (d0 my char, d1 my frame, d2 his char, d4 his frame, d3 dy)
	move.w	d7,d2
	bsr.w	ai_interval			; d5 = lo (AI_NONE), d6 = hi
	move.w	d5,(a2)+
	move.w	d6,(a2)+
	move.l	4+6*4(a7),d6			; (d6 back: the saved one, past the return address)
	rts

; d0 = attacker, d1 = his frame, d2 = defender, d4 = his frame, d3 = dy: d5 = lo (AI_NONE: no
; interval), d6 = hi. The defender's x minus the attacker's, the attacker facing right: his attack
; box (raised dy) on a body box of the defender's: (ax0 + bx0 - 15 .. ax1 + bx1 - 17), joined.
ai_interval:
	movem.l	d0-d4/d7/a0-a1,-(a7)
	bsr.w	ai_box
	movea.l	a0,a1				; the attacker's record
	move.w	d2,d0
	move.w	d4,d1
	bsr.w	ai_box				; a0: the defender's
	move.w	#AI_NONE,d5
	moveq	#0,d6
	tst.b	9(a1)				; no attack box
	beq.b	.r
	moveq	#2-1,d7
.b:	tst.b	1(a0)
	beq.b	.n
	move.b	10(a1),d0			; ay0 - dy < by1
	ext.w	d0
	sub.w	d3,d0
	move.b	3(a0),d1
	ext.w	d1
	cmp.w	d1,d0
	bge.b	.n
	move.b	2(a0),d0			; by0 < ay1 - dy
	ext.w	d0
	move.b	11(a1),d1
	ext.w	d1
	sub.w	d3,d1
	cmp.w	d1,d0
	bge.b	.n
	bx_x	8(a1),d0			; lo = ax0 + bx0 - 15
	bx_x	(a0),d1
	add.w	d1,d0
	sub.w	#15,d0
	bx_x	9(a1),d1			; hi = ax1 + bx1 - 17
	bx_x	1(a0),d2
	add.w	d2,d1
	sub.w	#17,d1
	cmp.w	#AI_NONE,d5
	beq.b	.set
	cmp.w	d5,d0
	bge.b	.lo
	move.w	d0,d5
.lo:	cmp.w	d6,d1
	ble.b	.n
	move.w	d1,d6
	bra.b	.n
.set:	move.w	d0,d5
	move.w	d1,d6
.n:	addq.l	#4,a0				; the second body box
	dbf	d7,.b
.r:	movem.l	(a7)+,d0-d4/d7/a0-a1
	rts

; d0 = attacker, d1 = his frame, d2 = defender, d4 = his frame, d3 = distance: ne if the attack box
; meets one of the body boxes (Know.meets)
ai_meets:
	movem.l	d0-d7/a0-a1,-(a7)
	bsr.w	ai_box
	movea.l	a0,a1
	move.w	d2,d0
	move.w	d4,d1
	bsr.w	ai_box
	sf	ai_flag
	tst.b	9(a1)
	beq.b	.r
	moveq	#2-1,d7
.b:	tst.b	1(a0)
	beq.b	.n
	move.b	10(a1),d0			; ay0 < by1
	ext.w	d0
	move.b	3(a0),d1
	ext.w	d1
	cmp.w	d1,d0
	bge.b	.n
	move.b	2(a0),d0			; by0 < ay1
	ext.w	d0
	move.b	11(a1),d1
	ext.w	d1
	cmp.w	d1,d0
	bge.b	.n
	bx_x	8(a1),d0			; ax0 + bx0 - 15 <= dist
	bx_x	(a0),d1
	add.w	d1,d0
	sub.w	#15,d0
	cmp.w	d3,d0
	bgt.b	.n
	bx_x	9(a1),d0			; dist <= ax1 + bx1 - 17
	bx_x	1(a0),d1
	add.w	d1,d0
	sub.w	#17,d0
	cmp.w	d3,d0
	blt.b	.n
	st	ai_flag
	bra.b	.r
.n:	addq.l	#4,a0
	dbf	d7,.b
.r:	movem.l	(a7)+,d0-d7/a0-a1
	tst.b	ai_flag
	rts

; d3 = an attack: d3 = its frame's index in ai_frames ($E, $A, 4, 5, 2)
ai_fi:
	move.l	a0,-(a7)
	lea	ai_fimap(pc),a0
	move.b	(a0,d3.w),d3
	ext.w	d3
	move.l	(a7)+,a0
	rts
	ifnd	AV
ai_fimap:	dc.b	0,0,1,1,2,3,3,0,0,0,2,0,0,0,4,0	; (by attack: punch 0, kicks 1, cpunch 2, sweeps 3,
	else					; the charge 2, the jump-in 4; the remaster: the
ai_fimap:	dc.b	0,0,1,1,2,3,3,0,0,0,2,2,0,0,4,0	; leap 2, shepski.i; the lasso 0, helga.i;
		dc.b	6,0,6				; Maria's hip check 6 ($14), her kiss; Igor's
						; throw 6: his headbutt's reach, igor.i ig_close)
	endc
ai_frames:	dc.b	$e,$a,4,5,2
	ifd	AV
		dc.b	$11,$14				; (Maria's backfist, hip check: maria.i)
	endc
	even

; his reach on me standing: his floor attacks' widest (ai_oreach; none: 0)
ai_oreach_make:
	movem.l	d0-d7/a0-a2,-(a7)
	lea	ai_olist(pc),a0
	movea.l	a5,a1
	bsr.w	ai_list
	move.w	d0,d7
	move.w	#AI_NONE,ai_oreach
	lea	ai_olist(pc),a2
	lea	ai_frames(pc),a1
	bra.b	.e
.l:	moveq	#0,d3
	move.b	(a2)+,d3
	cmp.w	#EM_SPINSWEEP,d3
	bhi.b	.e
	bsr.w	ai_fi
	moveq	#0,d1
	move.b	(a1,d3.w),d1
	move.w	ai_ochar(pc),d0
	move.w	ai_kchar(pc),d2
	moveq	#$f,d4
	moveq	#0,d3
	bsr.w	ai_interval			; d5 = lo, d6 = hi
	cmp.w	#AI_NONE,d5
	beq.b	.e
	cmp.w	ai_oreach(pc),d6
	ble.b	.e
	move.w	d6,ai_oreach
.e:	dbf	d7,.l
	cmpi.w	#AI_NONE,ai_oreach
	bne.b	.r
	clr.w	ai_oreach
.r:	movem.l	(a7)+,d0-d7/a0-a2
	rts

; a3 = the jump's arc (heights an update), d5 = its length: the timing's (the remaster, GAMEPLAY
; ENHANCED: my character's forward one, moves.txt [jump])
ai_arc:
	lea	ai_arc_t(pc),a3
	moveq	#AI_ARC_T,d5
	tst.b	(turbo).l
	ifnd	AV
	bne.b	.r
	else
	beq.b	.o
	tst.w	(opt_gameplay).l
	beq.b	.r
	move.l	d0,-(a7)
	move.w	ai_kchar(pc),d0
	lsl.w	#4,d0
	lea	(jump_tab).l,a3
	adda.w	d0,a3
	moveq	#0,d5
	move.b	10(a3),d5
	movea.l	4(a3),a3
	move.l	(a7)+,d0
	rts
.o:
	endc
	lea	ai_arc_o(pc),a3
	moveq	#AI_ARC_O,d5
.r:	rts

; Tiertex's jump attack shows at the first tick at or below the attack height after the top
ai_tatt_make:
	movem.l	d0-d5/a3,-(a7)
	bsr.b	ai_arc
	moveq	#0,d0				; the top
	moveq	#0,d1
	moveq	#0,d2
.t:	cmp.b	(a3,d2.w),d1
	bcc.b	.n
	move.b	(a3,d2.w),d1
	move.w	d2,d0
.n:	addq.w	#1,d2
	cmp.w	d5,d2
	bcs.b	.t
.a:	cmpi.b	#EN_ATTACK_H,(a3,d0.w)
	bls.b	.s
	addq.w	#1,d0
	bra.b	.a
.s:	move.w	d0,ai_tatt
	movem.l	(a7)+,d0-d5/a3
	rts

; my blows' values: damage + 0.4 x push, in 1/16 (moves.txt), for each attack and strength
ai_v16_make:
	movem.l	d0-d4/a0-a1,-(a7)
	lea	ai_v16(pc),a1
	moveq	#1,d3				; attack 1 .. 14
.m:	lea	ai_dmove(pc),a0
	move.b	(a0,d3.w),d4			; its row in the damage tables (0: none)
	ext.w	d4
	moveq	#0,d2				; strength
.s:	moveq	#0,d0
	tst.w	d4
	beq.w	.w
	move.w	ai_kchar(pc),d0			; base: dmg_base[char][move]
	mulu.w	#DM_BOTTLE,d0
	add.w	d4,d0
	subq.w	#1,d0
	add.w	d0,d0
	lea	(dmg_base).l,a0
	move.w	(a0,d0.w),d0
	move.w	d2,d1
	add.w	d1,d1
	lea	(dmg_str).l,a0
	mulu.w	(a0,d1.w),d0
	move.w	ai_kchar(pc),d1
	add.w	d1,d1
	lea	(dmg_char).l,a0
	move.l	d0,-(a7)
	move.w	(a0,d1.w),d1
	move.l	(a7)+,d0
	bsr.w	ai_mul32			; d0 = d0 x d1 (32 bits)
	lsl.l	#4,d0
	divu.w	#10000,d0
	andi.l	#$ffff,d0
	move.w	ai_ochar(pc),d1			; x the opponent's toughness / 100
	add.w	d1,d1
	lea	(dmg_tough).l,a0
	mulu.w	(a0,d1.w),d0
	divu.w	#100,d0
	andi.l	#$ffff,d0
	move.w	d4,d1				; + push x 32 / 5
	subq.w	#1,d1
	mulu.w	#3,d1
	add.w	d2,d1
	add.w	d1,d1
	lea	(dmg_push).l,a0
	move.w	(a0,d1.w),d1
	lsl.w	#5,d1
	ext.l	d1
	divu.w	#5,d1
	add.w	d1,d0
.w:	move.w	d0,(a1)+
	addq.w	#1,d2
	cmp.w	#3,d2
	bcs.w	.s
	addq.w	#1,d3
	ifnd	AV
	cmp.w	#A_JUMPIN,d3
	else
	cmp.w	#A_LASSO,d3
	endc
	bls.w	.m
	ifd	AV
	lea	ai_v16(pc),a1			; the lasso: the strong crouching punch it sets up, at
	move.w	((EM_CPUNCH-1)*3+2)*2(a1),d0	; any strength
	move.w	d0,((A_LASSO-1)*3)*2(a1)
	move.w	d0,((A_LASSO-1)*3+1)*2(a1)
	move.w	d0,((A_LASSO-1)*3+2)*2(a1)
	move.l	((EM_SPINSWEEP-1)*3)*2(a1),((A_HIP-1)*3)*2(a1)	; her hip check: the spin sweep's
	move.w	((EM_SPINSWEEP-1)*3+2)*2(a1),((A_HIP-1)*3+2)*2(a1)
	move.w	((EM_SWEEP-1)*3+2)*2(a1),d0	; her kiss: the strong side kick it sets up
	move.w	d0,((A_KISS-1)*3)*2(a1)
	move.w	d0,((A_KISS-1)*3+1)*2(a1)
	move.w	d0,((A_KISS-1)*3+2)*2(a1)
	move.w	((EM_SPINKICK-1)*3+1)*2(a1),d0	; Igor's throw: the spin kick's points at medium
	move.w	d0,((A_THROW-1)*3)*2(a1)	; (igor.i ig_damage), any press
	move.w	d0,((A_THROW-1)*3+1)*2(a1)
	move.w	d0,((A_THROW-1)*3+2)*2(a1)
	jsr	(ai_fz_v16).l			; (Franz's, the remaster: ai_fz.i)
	endc
	movem.l	(a7)+,d0-d4/a0-a1
	rts
	ifnd	AV
ai_dmove:	dc.b	0,1,2,3,4,5,6,0,0,0,10,0,11,11,8,0	; by attack: the damage row (the bottles: 11,
	else						; the jump-in: the flying kick, 8; the
ai_dmove:	dc.b	0,1,2,3,4,5,6,0,0,0,10,10,11,11,8,4	; remaster: Shepski's leap, the charge's;
						; Helga's lasso: the strong crouching punch it sets up, ai_v16_make)
	endc
	even

; d0 = d0 x d1 (unsigned: d0 up to 32 bits, d1 16)
ai_mul32:
	movem.l	d2-d3,-(a7)
	move.l	d0,d2
	swap	d2
	mulu.w	d1,d2				; high x d1
	mulu.w	d1,d0				; low x d1
	swap	d2
	clr.w	d2
	add.l	d2,d0
	movem.l	(a7)+,d2-d3
	rts

; ---- the decision (the model: AI.decide) ----------------------------------------------------------
; d0 = stick, d1 = press frames (0: none)
ai_decide:
	tst.w	ai_pn				; a plan: its next step (a blow cuts it short)
	beq.b	.np
	bsr.w	ai_free				; a bottle coming: drop the plan (not a press under way)
	bne.b	.pl
	tst.w	ai_left
	bne.b	.pl
	cmpi.b	#O_JUMPBOT,ai_last
	beq.b	.pl
	cmpi.b	#O_DUCKBOT,ai_last
	beq.b	.pl
	ifd	AV
	cmpi.b	#O_BLOCKKEG,ai_last
	beq.b	.pl
	cmpi.b	#O_JUMPKEG,ai_last
	beq.b	.pl
	endc
	bsr.w	ai_dodge
	beq.b	.pl
	clr.w	ai_pn
	bra.b	.np
.pl:
	ifd	AV
	jsr	(ai_mk_drop).l			; (Merkeva able to fire: dropped, fight_res.i; then Franz's keg
						; backoff, he jumping: dropped, ai_fz.i ai_fz_drop)
	beq.b	.np
	endc
	move.w	$3e(a6),d0
	or.w	$3c(a6),d0
	bne.b	.cut
	bra.w	ai_pop
.cut:	clr.w	ai_pn
.np:	movea.l	a6,a1
	bsr.w	ai_side
	moveq	#1,d1				; forward, back
	moveq	#2,d2
	tst.w	d0
	beq.b	.fb
	exg	d1,d2
.fb:	move.w	d1,ai_fwd
	move.w	d2,ai_back
	bsr.w	ai_free
	beq.b	.free
	moveq	#0,d1
	moveq	#0,d0
	cmpi.b	#O_BACKOFF,ai_last
	bne.b	.r0
	bsr.w	ai_char_a6
	ifd	AV
	cmp.w	#CHAR_FRANZ,d0			; (Franz's keg too: the remaster)
	beq.b	.bo
	endc
	cmp.w	#CHAR_BRUTUS,d0
	bne.b	.z
.bo:
	move.w	ai_back(pc),d0			; (the charge goes on building)
	rts
.z:	moveq	#0,d0
.r0:	rts
.free:	bsr.w	ai_temperament			; (near losing: desperation)
	bsr.w	ai_seen				; what it sees: ai_s* (and eq: he is down)
	bne.b	.see
	moveq	#0,d0
	moveq	#0,d1
	rts
.see:	clr.w	ai_nbest
	bsr.w	ai_attack_options
	bsr.w	ai_other_options
	jsr	(L_0015d4).l			; pick: the best, or one of the three
	move.w	d0,d1
	andi.w	#$ff,d1
	moveq	#0,d2
	cmp.w	ai_acc(pc),d1
	bcs.b	.pk
	lsr.w	#8,d0
	andi.l	#$ff,d0
	divu.w	ai_nbest(pc),d0
	swap	d0
	move.w	d0,d2
.pk:	mulu.w	#6,d2
	lea	ai_best(pc),a0
	adda.w	d2,a0
	move.b	2(a0),ai_last
	ifd	AV
	jsr	(ai_fz_pick).l			; (Franz's jump-in followed)
	endc
	bsr.w	ai_plan_make			; a0 -> the option: its plan
	bra.w	ai_pop

; eq if free (not in a move, recovering, reeling, falling, down, celebrating, in the air)
ai_free:
	move.w	$20(a6),d0
	or.w	$1e(a6),d0
	or.w	$36(a6),d0
	or.w	$3e(a6),d0
	or.w	$3c(a6),d0
	or.w	$40(a6),d0
	or.w	$42(a6),d0
	or.w	$1a(a6),d0
	or.w	$2a(a6),d0
	bne.b	.r
	cmpi.w	#EN_FLOOR,$2(a6)
.r:	rts

; what it sees, its reaction time ago: ai_spx, ai_sy, ai_sframe, ai_sflags, and
; ai_dist, ai_oair, ai_oatk, ai_oopen, ai_stance, ai_spammer, ai_bold, ai_threat, ai_myreach;
; eq if he is down or celebrating (nothing to do)
ai_seen:
	move.w	ai_react(pc),d0			; k = min(reaction, n - 1)
	move.w	ai_hn(pc),d1
	subq.w	#1,d1
	cmp.w	d1,d0
	bls.b	.k
	move.w	d1,d0
.k:	move.w	d0,d6				; (k)
	bsr.w	ai_snap				; a0 -> the k-th newest
	move.w	(a0)+,ai_spx
	move.w	(a0)+,ai_sy
	moveq	#0,d1
	move.b	(a0)+,d1
	move.w	d1,ai_sframe
	moveq	#0,d1
	move.b	(a0)+,d1
	move.w	d1,ai_sflags
	btst	#1,d1
	bne.w	.down
	btst	#2,d1
	bne.w	.down
	sf	ai_was				; any attack frame in the 6 before it
	moveq	#6-1,d5
	move.w	d6,d0
.w:	addq.w	#1,d0
	cmp.w	ai_hn(pc),d0
	bcc.b	.wd
	bsr.w	ai_snap
	moveq	#0,d1
	move.b	4(a0),d1
	bsr.w	ai_isatk
	beq.b	.wn
	st	ai_was
.wn:	dbf	d5,.w
.wd:	move.w	d6,d0				; his place 6 snapshots before (is he idle?)
	addq.w	#6,d0
	move.w	ai_hn(pc),d1
	subq.w	#1,d1
	cmp.w	d1,d0
	bls.b	.pk
	move.w	d1,d0
.pk:	bsr.w	ai_snap
	move.w	(a0),ai_ppx
	movea.l	a6,a1				; the distance
	bsr.w	ai_px
	lsr.w	#4,d1
	sub.w	ai_spx(pc),d1
	bpl.b	.ab
	neg.w	d1
.ab:	move.w	d1,ai_dist
	cmpi.w	#EN_FLOOR,ai_sy			; in the air
	sne	ai_oair
	sf	ai_oatk				; attacking (an attack frame, not reeling)
	move.w	ai_sframe(pc),d1
	bsr.w	ai_isatk
	ifnd	AV
	beq.b	.na
	else
	bne.b	.ak
	bsr.w	ai_shtell			; (the remaster: Shepski's tells too)
	beq.b	.na
.ak:
	endc
	btst	#0,ai_sflags+1
	bne.b	.na
	st	ai_oatk
.na:	sf	ai_oopen			; open: just whiffed, reeling, or his back turned
	btst	#0,ai_sflags+1
	bne.b	.op
	btst	#3,ai_sflags+1
	bne.b	.op
	tst.b	ai_was
	beq.b	.no
	tst.b	ai_oatk
	bne.b	.no
	tst.b	ai_oair
	bne.b	.no
.op:	st	ai_oopen
.no:	clr.w	ai_stance			; crouching
	move.w	ai_sframe(pc),d1
	ifnd	AV
	move.w	#AI_CROUCHES,d2
	else					; (a long: ai_inset tests frames past 15, the word
	move.l	#AI_CROUCHES,d2			; left d2's high bits: his frames 16+ crouching at
	endc					; random; user 2026-11-07, Maria's jump-ins)
	bsr.w	ai_inset
	beq.b	.st
	move.w	#1,ai_stance
.st:	cmpi.w	#AI_SPAM,ai_spam		; a spammer
	scc	ai_spammer
	moveq	#32,d0			; boldness: min(32, quiet x 16 / 60)
	move.w	ai_quiet(pc),d1
	cmp.w	#120,d1
	bcc.b	.bo
	lsl.w	#4,d1
	ext.l	d1
	divu.w	#60,d1
	move.w	d1,d0
.bo:	tst.b	ai_spammer
	beq.b	.bs
	lsr.w	#2,d0
.bs:	move.w	d0,ai_bold
	move.w	ai_dist(pc),d0			; threatened: within his reach
	cmp.w	ai_oreach(pc),d0
	sle	ai_threat
	ifd	AV
	jsr	(hg_ai_state).l			; (Helga's lasso out: a threat; her chain's victim: open)
	endc
	move.w	ai_stance(pc),d0
	add.w	d0,d0
	lea	ai_reach(pc),a0
	move.w	(a0,d0.w),ai_myreach
	moveq	#1,d0				; (ne)
	rts
.down:	moveq	#0,d0				; (eq)
	rts

; d0 = k: a0 -> the k-th newest snapshot
ai_snap:
	move.l	d0,-(a7)
	neg.w	d0
	add.w	ai_hpos(pc),d0
	subq.w	#1,d0
	andi.w	#AI_HIST-1,d0
	mulu.w	#AI_SNAP,d0
	lea	ai_hist(pc),a0
	adda.w	d0,a0
	move.l	(a7)+,d0
	rts

; d0 = score, d1 = option (attack or O_*), d2 = strength, d3 = fire tick: into the three best (a new
; one goes after those it ties with)
ai_offer:
	movem.l	d4-d5/a0-a1,-(a7)
	lea	ai_best(pc),a0
	move.w	ai_nbest(pc),d4
	moveq	#0,d5
.f:	cmp.w	d4,d5
	bcc.b	.end
	cmp.w	(a0),d0
	bgt.b	.ins
	addq.l	#6,a0
	addq.w	#1,d5
	bra.b	.f
.end:	cmp.w	#3,d4
	bcc.b	.r
	bra.b	.put
.ins:	lea	ai_best+2*6(pc),a1		; shift the rest down (the third falls off)
.sh:	cmpa.l	a0,a1
	bls.b	.put
	move.l	-6(a1),(a1)
	move.w	-2(a1),4(a1)
	subq.l	#6,a1
	bra.b	.sh
.put:	move.w	d0,(a0)+
	move.b	d1,(a0)+
	move.b	d2,(a0)+
	move.b	d3,(a0)+
	cmp.w	#3,d4
	bcc.b	.r
	addq.w	#1,ai_nbest
.r:	movem.l	(a7)+,d4-d5/a0-a1
	rts

; every attack that lands from here, at each strength (the model: the attacks loop in decide)
ai_attack_options:
	lea	ai_attacks(pc),a2
	move.w	ai_natt(pc),d7
	bra.w	.next
.att:	moveq	#0,d6
	move.b	(a2)+,d6			; the attack
	cmp.w	#A_BOTTLE_HI,d6			; bottles: not from near, not with one flying
	bcs.b	.nb
	cmp.w	#A_BOTTLE_LO,d6
	bhi.b	.nb
	cmpi.w	#AI_CLOSE,ai_dist
	bcs.w	.next
	tst.w	(D_002366+6).l
	bne.w	.next
	tst.w	(fr_cool).l			; (not before the throw's cooldown)
	bne.w	.next
.nb:
	ifd	AV
	cmp.w	#A_LEAP,d6			; Shepski's leap: not again within ai_leapc
	bne.b	.nlp
	tst.w	ai_leapc
	bne.w	.next
.nlp:	cmp.w	#A_LASSO,d6			; Helga's lasso: not out, nor cooling down
	bne.b	.nla
	jsr	(hg_ai_free).l
	beq.w	.next
.nla:	jsr	(ai_mk_veto).l			; (Merkeva able to fire: fight_res.i; then) Franz's (the
						; remaster, ai_fz.i ai_fz_opts): ne, not now
	bne.w	.next
	endc
	cmp.w	#A_CHARGE,d6			; the charge: only charged
	bne.b	.nc
	lea	(charge_frames+2).l,a0
	cmpi.w	#CHARGE_FRAMES,(a0)
	bcs.w	.next
.nc:	cmp.w	#A_JUMPIN,d6			; a jump-in: not at one in the air or attacking
	bne.b	.nj
	tst.b	ai_oair
	bne.w	.next
	ifd	AV
	cmpi.w	#AI_HSPAM,ai_hspam		; (nor against his high spam)
	bcc.w	.next
	moveq	#CHAR_HANS,d0			; (nor Hans's while ai_leapc runs: armed in its plan;
	cmp.w	ai_kchar(pc),d0			; user 2026-11-28, B2b: his elbow drop's spam; Hans
	bne.b	.hj				; never leaps, Shepski's own leaps' use unchanged)
	move.w	ai_leapc(pc),d0
	bne.b	.jn				; (ne: on to .next)
.hj:
	endc
	tst.b	ai_oatk
.jn:	bne.w	.next
.nj:	moveq	#0,d5				; strength
.str:
	ifd	AV
	cmp.w	#A_KEG,d6			; (Franz's keg, splash: one strength, the weight the
	bcs.b	.s0				; kind's)
	cmp.w	#A_SPLASH,d6
	bhi.b	.s0
	tst.w	d5
	bne.w	.ns
.s0:
	endc
	move.w	ai_dist(pc),d4			; eff: from no nearer than we can stand, for a hold
	move.w	d5,d0
	bsr.w	ai_reads			; d0 = updates from the press to the blow
	move.w	d0,ai_rd
	cmp.w	#1,d0
	beq.b	.eff
	cmp.w	#A_JUMPIN,d6
	beq.b	.eff
	cmp.w	#A_BOTTLE_HI,d6
	beq.b	.eff
	cmp.w	#A_BOTTLE_LO,d6
	beq.b	.eff
	ifd	AV
	cmp.w	#A_FZTHROW,d6			; (Franz's thrown ones)
	bcc.b	.eff
	endc
	cmp.w	ai_touch(pc),d4
	bge.b	.eff
	move.w	ai_touch(pc),d4
.eff:	move.w	d6,d0
	move.w	ai_stance(pc),d1
	move.w	d4,d2
	bsr.w	ai_lands			; ne: d3 = ticks, d4 = fire tick
	beq.w	.ns
	cmp.w	#A_JUMPIN,d6			; a jump-in: its press must go off 4 updates before
	bne.b	.jok				; the arc's end (else its blow comes out on the
	movem.l	d5/a3,-(a7)			; floor: aimed low, at the end of the arc, a
	bsr.w	ai_arc				; strong press went off after the landing, the
	move.w	d4,d0				; punch or the high kick on the floor; user: the
	add.w	ai_rd(pc),d0			; whiffs at Shepski)
	addq.w	#4,d0
	cmp.w	d5,d0
	movem.l	(a7)+,d5/a3			; (movem keeps the flags)
	bhi.w	.ns
.jok:	move.w	ai_rd(pc),d0			; latency (enhanced and up: user)
	cmp.w	#A_JUMPIN,d6
	beq.b	.lat
	add.w	d3,d0
.lat:	bsr.w	ai_chance			; d1 = p /256 (d0 latency, d5 strength, d6 attack)
	move.w	d6,d0				; value: p x v16 >> 8, x aggression >> 8
	subq.w	#1,d0
	mulu.w	#3,d0
	add.w	d5,d0
	add.w	d0,d0
	lea	ai_v16(pc),a0
	mulu.w	(a0,d0.w),d1
	lsr.l	#8,d1
	mulu.w	ai_aggr(pc),d1
	lsr.l	#8,d1
	move.w	d1,d0
	ifd	AV
	cmp.w	#A_FZTHROW,d6			; Franz's throws, lob, keg: likewise, by its kind
	bcs.b	.nfr
	cmp.w	#A_KEG,d6
	bhi.b	.nfr
	movem.l	d1-d2/a0,-(a7)
	moveq	#FR_LOB,d1
	cmp.w	#A_LOB,d6
	beq.b	.bk
	moveq	#FR_KEG,d1
	cmp.w	#A_KEG,d6
	beq.b	.bk
	moveq	#FR_MAT,d1
	add.w	d5,d1
	bra.b	.bk
.nfr:
	endc
	cmp.w	#A_BOTTLE_HI,d6			; a bottle: x its record so far (prior: even)
	beq.b	.bs
	cmp.w	#A_BOTTLE_LO,d6
	bne.b	.nbs
.bs:	movem.l	d1-d2/a0,-(a7)
	moveq	#FR_HIGH,d1
	cmp.w	#A_BOTTLE_HI,d6
	beq.b	.bk
	moveq	#FR_LOW,d1
.bk:	add.w	d1,d1
	lea	ai_landed(pc),a0
	moveq	#0,d2
	move.w	(a0,d1.w),d2
	addq.w	#1,d2
	lsl.l	#8,d2
	lea	ai_thrown(pc),a0
	move.w	(a0,d1.w),d1
	addq.w	#2,d1
	divu.w	d1,d2
	mulu.w	d2,d0
	lsr.l	#7,d0
	movem.l	(a7)+,d1-d2/a0
.nbs:
	ifd	AV
	jsr	(ai_fz_jrec).l			; (Franz's jump-ins: their record)
	endc
	move.w	ai_eager(pc),d1			; an eager temperament snaps at once: quick blows
	cmpi.w	#1,ai_rd
	beq.b	.eq
	lsr.w	#2,d1
.eq:	add.w	d1,d0
	tst.b	ai_oopen			; the risk of being punished (x caution)
	bne.b	.rk
	tst.b	ai_threat
	beq.b	.rk
	move.l	d0,-(a7)
	moveq	#14,d0
	tst.b	ai_oatk
	beq.b	.rs
	moveq	#24,d0
.rs:	bsr.w	ai_pct
	move.w	d0,d1
	move.l	(a7)+,d0
	sub.w	d1,d0
.rk:	move.w	ai_bold(pc),d1			; + boldness x 0.3
	mulu.w	#77,d1
	lsr.l	#8,d1
	add.w	d1,d0
	ifd	AV
	bsr.w	ai_blk_adj			; against a blocker
	bsr.w	ai_hs_low			; (under his high spam)
	endc
	cmp.b	ai_last(pc),d6			; the same again: less
	bne.b	.of
	subq.w	#6,d0
.of:	move.w	d6,d1
	move.w	d5,d2
	move.w	d4,d3
	bsr.w	ai_offer
.ns:	addq.w	#1,d5
	cmp.w	#3,d5
	bcs.w	.str
.next:	dbf	d7,.att
	rts

; d0 = strength: d0 = updates from the press to the blow (press frames / frames an update + 1)
ai_reads:
	move.l	d1,-(a7)
	bsr.w	ai_pressf
	ext.l	d0
	divu.w	(tm_frames).l,d0
	addq.w	#1,d0
	move.l	(a7)+,d1
	rts

; d0 = strength: d0 = its press frames (GAMEPLAY ENHANCED 2 / 10 / 16; TIERTEX 12 / 7 / 2)
ai_pressf:
	tst.w	(opt_gameplay).l
	beq.b	.t
	move.b	.e(pc,d0.w),d0
	ext.w	d0
	rts
.t:	move.b	.ti(pc,d0.w),d0
	ext.w	d0
	rts
.e:	dc.b	2,10,16
.ti:	dc.b	12,7,2
	even

; d0 = latency, d5 = strength, d6 = attack: d1 = the chance it lands, /256
ai_chance:
	tst.b	ai_oopen
	beq.b	.at
	move.w	d5,d1				; open: 230 if quick enough, else 115
	add.w	d1,d1
	mulu.w	ai_strong(pc),d1
	lsr.l	#8,d1
	addq.w	#4,d1
	cmp.w	d1,d0
	bgt.b	.slow
	move.w	#230,d1
	rts
.slow:	move.w	#115,d1
	rts
.at:	tst.b	ai_oatk
	beq.b	.air
	movem.l	d0/d2-d4,-(a7)			; attacking: does his blow reach me in my attack's frame?
	sf	ai_flag2
	cmp.w	#A_BOTTLE_HI,d6
	beq.b	.us
	cmp.w	#A_BOTTLE_LO,d6
	beq.b	.us
	ifd	AV
	cmp.w	#A_FZTHROW,d6			; (Franz's thrown ones: no frame of their own)
	bcc.b	.us
	endc
	move.w	d6,d3
	bsr.w	ai_fi
	moveq	#0,d4
	lea	ai_frames(pc),a0
	move.b	(a0,d3.w),d4			; my frame
	move.w	ai_ochar(pc),d0
	move.w	ai_sframe(pc),d1
	move.w	ai_kchar(pc),d2
	move.w	ai_dist(pc),d3
	bsr.w	ai_meets
	seq	ai_flag2			; safe: it doesn't
.us:	movem.l	(a7)+,d0/d2-d4
	tst.w	d5
	bne.b	.ah
	move.w	#64,d1
	tst.b	ai_flag2
	beq.b	.r
	move.w	#179,d1
	rts
.ah:	move.w	#26,d1
	tst.b	ai_flag2
	beq.b	.r
	move.w	#128,d1
.r:	rts
.air:	tst.b	ai_oair
	beq.b	.idle
	moveq	#51,d1
	rts
.idle:	move.w	#307,d1				; idle: max(26, 154 - 13 x latency x (307 - strong) >> 8)
	sub.w	ai_strong(pc),d1
	mulu.w	d0,d1
	mulu.w	#13,d1
	lsr.l	#8,d1
	neg.w	d1
	add.w	#154,d1
	cmp.w	#26,d1
	bge.b	.ok
	moveq	#26,d1
.ok:	rts

; d0 = attack, d1 = stance, d2 = distance: ne if it lands, d3 = ticks to the hit, d4 = the fire tick
; (a jump-in's) (the model: Know.lands)
ai_lands:
	movem.l	d0-d2/d5-d7/a0-a1,-(a7)
	sf	ai_flag
	moveq	#0,d4
	ifd	AV
	jsr	(fs_lands).l			; my slot's (spec.i: Shepski's dash and leap, Helga's
						; lasso): ne, decided there
	bne.w	.r
	endc
	cmp.w	#EM_SPINSWEEP,d0
	bhi.b	.ch
	bsr.w	ai_ivof				; a0 -> the interval (frame, stance)
	cmpi.w	#AI_NONE,(a0)
	beq.w	.r
	cmp.w	2(a0),d2
	bgt.w	.r
	moveq	#0,d3
	cmp.w	(a0),d2				; nearer than its near end: they push apart first
	bge.b	.yes
	moveq	#2,d3
.yes:	st	ai_flag
	bra.w	.r
.ch:	cmp.w	#A_CHARGE,d0
	bne.b	.bt
	bsr.w	ai_ivof
	cmpi.w	#AI_NONE,(a0)
	beq.w	.r
	move.w	(a0),d5				; from too near his horns are past
	sub.w	#32,d5
	cmp.w	d5,d2
	blt.w	.r
	move.w	2(a0),d5			; hi x 16
	lsl.w	#4,d5
	lsl.w	#4,d2				; dist x 16
	move.w	#2*EN_SPEED,d6			; a rush step: 2 walk steps
	moveq	#17-1,d7
	tst.b	(turbo).l
	bne.b	.ct
	move.w	#2*128,d6
	moveq	#11-1,d7
.ct:	moveq	#0,d3
.cl:	sub.w	d6,d2
	cmp.w	d5,d2
	ble.b	.yes
	addq.w	#1,d3
	dbf	d7,.cl
	bra.w	.r
.bt:	cmp.w	#A_BOTTLE_HI,d0
	beq.b	.bo
	cmp.w	#A_BOTTLE_LO,d0
	bne.b	.jp
.bo:	moveq	#FR_LOW_Y0,d5			; its box's height on his body (stance)
	moveq	#FR_LOW_Y1,d6
	cmp.w	#A_BOTTLE_HI,d0
	bne.b	.by
	moveq	#-FR_HIGH_Y-10,d5
	moveq	#-FR_HIGH_Y-2,d6
.by:	move.w	ai_ochar(pc),d0
	moveq	#$f,d7
	tst.w	d1
	beq.b	.bf
	tst.b	ai_dcrouch
	beq.b	.bf
	moveq	#$c,d7
.bf:	move.w	d7,d1
	bsr.w	ai_box
	moveq	#2-1,d7
.bb:	tst.b	1(a0)
	beq.b	.bn
	move.b	3(a0),d0			; y0 < by1 and by0 < y1
	ext.w	d0
	cmp.w	d0,d5
	bge.b	.bn
	move.b	2(a0),d0
	ext.w	d0
	cmp.w	d6,d0
	bge.b	.bn
	move.w	d2,d3				; its flight: 16 px a pass
	tst.b	(turbo).l
	beq.b	.bp
	mulu.w	#5,d3				; (5/3 ticks a pass)
	divu.w	#48,d3
	bra.w	.yes
.bp:	lsr.w	#4,d3
	bra.w	.yes
.bn:	addq.l	#4,a0
	dbf	d7,.bb
	bra.w	.r
.jp:	cmp.w	#A_JUMPIN,d0
	bne.w	.r
	lsl.w	#4,d2				; dist x 16
	ifd	AV
	jsr	(ai_jstep).l			; d6: my jump's step an update (fight_res.i: x my walk steps
	else					; an update, moves.txt [jump]: Shepski's 2, as the model's)
	move.w	#EN_SPEED,d6			; a jump's step an update
	tst.b	(turbo).l
	bne.b	.js
	move.w	#128,d6
.js:
	endc
	tst.w	(opt_gameplay).l
	bne.b	.je
	move.w	ai_tatt(pc),d3			; Tiertex's: shown at the top, hovering
	move.w	d3,d0
	bsr.w	ai_airhit
	beq.b	.r
	moveq	#1,d4
	bra.w	.yes
.je:	moveq	#1,d4				; ENHANCED: the first fire tick that lands
.jt:	move.w	d4,d3				; its frame for 3 updates (original: 2)
	moveq	#3,d7
	tst.b	(turbo).l
	bne.b	.jw
	moveq	#2,d7
.jw:	move.w	d3,d0
	bsr.w	ai_airhit
	bne.w	.yes
	addq.w	#1,d3
	subq.w	#1,d7
	bne.b	.jw
	addq.w	#1,d4
	cmp.w	#12,d4
	bcs.b	.jt
.r:	movem.l	(a7)+,d0-d2/d5-d7/a0-a1
	tst.b	ai_flag
	rts

; d0 = an update of the jump (t), d1 = stance, d2 = dist x 16, d6 = step: ne if the flying kick at
; the arc's height then meets him: iv_air[t] lo x 16 <= dist x 16 - step x (t + 1) <= hi x 16
ai_airhit:
	movem.l	d0-d5/a0,-(a7)
	move.l	d0,d3
	bsr.w	ai_arc				; d5 = length (a3)
	cmp.w	d5,d3
	bcc.b	.no
	move.w	d3,d0
	add.w	d0,d0
	add.w	d1,d0
	lsl.w	#2,d0				; (t x 2 + stance) x 4 bytes
	lea	ai_iv_air(pc),a0
	adda.w	d0,a0
	cmpi.w	#AI_NONE,(a0)
	beq.b	.no
	move.w	d3,d0
	addq.w	#1,d0
	mulu.w	d6,d0
	move.w	d2,d4
	sub.w	d0,d4				; dist x 16 - step x (t + 1)
	move.w	(a0),d0
	lsl.w	#4,d0
	cmp.w	d0,d4
	blt.b	.no
	move.w	2(a0),d0
	lsl.w	#4,d0
	cmp.w	d0,d4
	bgt.b	.no
	st	ai_flag3
	bra.b	.r
.no:	sf	ai_flag3
.r:	movem.l	(a7)+,d0-d5/a0
	tst.b	ai_flag3
	rts

; d0 = attack, d1 = stance: a0 -> its interval (lo.w, hi.w)
ai_ivof:
	movem.l	d1/d3,-(a7)
	move.w	d0,d3
	bsr.w	ai_fi
	add.w	d3,d3
	add.w	d1,d3
	lsl.w	#2,d3
	lea	ai_iv(pc),a0
	adda.w	d3,a0
	movem.l	(a7)+,d1/d3
	rts

; the other options (closing in, keeping away, dodging, corners, waiting)
ai_other_options:
	moveq	#0,d2
	moveq	#0,d3
	move.w	ai_dist(pc),d4
	cmp.w	ai_myreach(pc),d4		; closing in (not when he out-reaches me, attacks,
	ble.w	.nap				; is not open, and a step in would enter his reach)
	ifd	AV
	jsr	(ai_mk_rush).l			; (wary of Merkeva's launcher and he cannot fire: in, whatever
	bne.b	.go				; his reach: fight_res.i, user 2026-11-15)
	endc
	tst.b	ai_oopen
	bne.b	.go
	cmpi.w	#AI_HOVER,ai_spam
	bcs.b	.go
	move.w	ai_oreach(pc),d0
	cmp.w	ai_myreach(pc),d0
	blt.b	.go
	move.w	d4,d1
	subq.w	#EN_SPEED/16,d1
	cmp.w	d0,d1
	ble.w	.nap
.go:
	move.w	ai_bold(pc),d0
	add.w	#14,d0
	mulu.w	ai_aggr(pc),d0
	lsr.l	#8,d0
	tst.b	ai_spammer
	beq.b	.ns
	tst.b	ai_oopen
	beq.b	.sp
	add.w	#13,d0
	ifd	AV
	cmpi.w	#AI_HSPAM,ai_hspam		; (a step in as his high spam recovers)
	bcs.b	.fz
	add.w	#AI_HS_IN,d0
	endc
	bra.b	.fz
.sp:	sub.w	#32,d0
	bra.b	.fz
.ns:	tst.b	ai_oopen
	beq.b	.nt
	add.w	#13,d0
	bra.b	.fz
.nt:	tst.b	ai_threat
	beq.b	.fz
	move.l	d0,-(a7)
	moveq	#10,d0
	bsr.w	ai_pct
	move.w	d0,d1
	move.l	(a7)+,d0
	sub.w	d1,d0
.fz:	bsr.w	ai_char_a6x
	cmp.w	#CHAR_FRANZ,d1
	bne.b	.ap
	sub.w	#16,d0
.ap:
	ifd	AV
	jsr	(ai_mk_rushb).l			; (... and worth more: fight_res.i)
	endc
	moveq	#O_APPROACH,d1
	bsr.w	ai_offer
.nap:	bsr.w	ai_char_a6x			; Brutus backs off to charge
	cmp.w	#CHAR_BRUTUS,d1
	bne.b	.nbo
	lea	(charge_frames+2).l,a0
	cmpi.w	#CHARGE_FRAMES,(a0)
	bcc.b	.nbo
	cmp.w	#60,d4
	ble.b	.nbo
	move.w	ai_bold(pc),d0
	mulu.w	#77,d0
	lsr.l	#8,d0
	add.w	#18,d0
	moveq	#O_BACKOFF,d1
	bsr.w	ai_offer
.nbo:	bsr.w	ai_char_a6x			; Franz keeps away
	ifd	AV
	jsr	(ai_fz_backoff).l		; (Franz's keg, the remaster: ai_fz.i)
	endc
	cmp.w	#CHAR_FRANZ,d1
	bne.b	.nfr
	cmp.w	#AI_CLOSE,d4
	bge.b	.nfr
	tst.b	ai_oopen
	bne.b	.nfr
	moveq	#26,d0
	bsr.w	ai_pct
	moveq	#O_RETREAT6,d1
	bsr.w	ai_offer
.nfr:	tst.b	ai_threat			; keeping away
	beq.b	.nre
	tst.b	ai_oopen
	bne.b	.nre
	moveq	#6,d0
	tst.b	ai_spammer
	beq.b	.r1
	add.w	#19,d0
.r1:	tst.b	ai_oatk
	beq.b	.r2
	add.w	#13,d0
.r2:	move.w	ai_bold(pc),d1
	lsr.w	#1,d1
	sub.w	d1,d0
	ext.l	d0
	bsr.w	ai_pct
	moveq	#O_RETREAT,d1
	bsr.w	ai_offer
.nre:	tst.b	ai_oatk				; dodging
	beq.b	.nd
	tst.b	ai_threat
	beq.b	.nd
	move.w	ai_sframe(pc),d1
	ifnd	AV
	move.w	#AI_HIGHS,d2
	else
	move.l	#AI_HIGHS_L,d2
	endc
	bsr.w	ai_inset
	beq.b	.nh
	moveq	#CAN_CROUCH,d0
	ai_encan
	beq.b	.nh
	moveq	#35,d0
	ifd	AV
	bsr.w	ai_hs_duck			; (over a crouch only; more against his high spam)
	beq.b	.nh
	endc
	moveq	#O_CROUCH,d1
	moveq	#0,d2
	bsr.w	ai_offer
.nh:	move.w	ai_sframe(pc),d1
	ifnd	AV
	move.w	#AI_LOWS,d2
	else
	move.l	#AI_LOWS,d2
	endc
	bsr.w	ai_inset
	beq.b	.nd
	moveq	#CAN_JUMP,d0
	ai_encan
	beq.b	.nd
	moveq	#29,d0
	moveq	#O_JUMP,d1
	moveq	#0,d2
	bsr.w	ai_offer
.nd:
	ifd	AV
	bsr.w	ai_block_opts			; blocking
	endc
	moveq	#0,d2				; corners
	cmpi.w	#AI_PIN,ai_pinned
	bcs.b	.npi
	clr.w	ai_pinned
	move.w	#144,d0
	moveq	#O_LETOUT,d1
	bsr.w	ai_offer
.npi:	movea.l	a6,a1
	moveq	#16,d2
	bsr.w	ai_cornered
	beq.b	.njo
	moveq	#0,d2
	cmp.w	#110,d4
	bge.b	.njo
	tst.b	ai_oair
	bne.b	.njo
	moveq	#CAN_JUMP,d0
	ai_encan
	beq.b	.njo
	moveq	#22,d0
	tst.b	ai_oatk
	beq.b	.jo
	add.w	#16,d0
.jo:	moveq	#O_JUMPOVER,d1
	moveq	#0,d2
	bsr.w	ai_offer
.njo:	movea.l	a6,a1
	moveq	#24,d2
	bsr.w	ai_cornered
	beq.b	.nle
	moveq	#0,d2
	tst.b	ai_oatk
	bne.b	.nle
	tst.b	ai_threat
	beq.b	.le
	tst.b	ai_oopen
	beq.b	.nle
.le:	moveq	#24,d0
	moveq	#O_LEAVE,d1
	moveq	#0,d2
	bsr.w	ai_offer
.nle:	bsr.w	ai_dodge			; a bottle coming at me: jump a low one, duck a high one
	beq.b	.ndg
	moveq	#40,d0
	moveq	#0,d2
	move.w	ai_dodget(pc),d3
	bsr.w	ai_offer
	moveq	#0,d3
.ndg:	bsr.w	ai_char_a6x			; Shepski's rear-up at a jumper
	cmp.w	#CHAR_SHEPSKI,d1
	bne.b	.nan
	tst.b	ai_oair
	beq.b	.nan
	cmp.w	#100,d4
	bge.b	.nan
	moveq	#32,d0
	moveq	#O_ANTIAIR,d1
	moveq	#0,d2
	bsr.w	ai_offer
.nan:
	ifd	AV
	jsr	(ai_bark).l			; (Shepski's bark at a wind-up: fight_res.i; then Franz's
	endc					; anti-air, as ever: ai_fz.i ai_fz_aa)
	ifnd	AV
	bsr.w	ai_recover			; refilling (LIFEBAR RECHARGE BALANCED)
	else
	jsr	(ai_mk_rest).l			; (the same; not when wary of Merkeva's launcher: fight_res.i)
	endc
	moveq	#3,d0				; waiting (x caution)
	bsr.w	ai_pct
	moveq	#O_WAIT,d1
	moveq	#0,d2
	moveq	#0,d3
	bra.w	ai_offer

; Refilling (the model: AI.decide, 'recover' / 'step out'; user): only under LIFEBAR RECHARGE
; BALANCED, where a fighter refills only while it stands; RECOVER_MIN points short or more, under
; RECOVER_CAP refilled this round, not threatened, he neither open nor in the air. Worth the deficit x
; caution / 100 (its desperation in it) x 128 / aggression, half if he idles too (not attacking, where
; he was 6 snapshots before: both refill), less the boldness (no stalls). Beyond his reach by
; RECOVER_GAP: stand (a point's worth); nearer: step back out first.
ai_recover:
	cmpi.w	#1,(opt_recharge).l
	bne.b	.r
	moveq	#$2f,d0
	sub.w	$46(a6),d0
	cmp.w	#RECOVER_MIN,d0
	blt.b	.r
	cmpi.w	#RECOVER_CAP,ai_recov
	bcc.b	.r
	tst.b	ai_threat
	bne.b	.r
	tst.b	ai_oopen
	bne.b	.r
	tst.b	ai_oair
	bne.b	.r
	mulu.w	ai_caution(pc),d0
	divu.w	#100,d0
	andi.l	#$ffff,d0
	lsl.l	#7,d0
	divu.w	ai_aggr(pc),d0
	andi.l	#$ffff,d0
	tst.b	ai_oatk
	bne.b	.ni
	move.w	ai_ppx(pc),d1
	cmp.w	ai_spx(pc),d1
	bne.b	.ni
	lsr.w	#1,d0
.ni:	sub.w	ai_bold(pc),d0
	ble.b	.r
	moveq	#O_RECOVER,d1
	move.w	ai_oreach(pc),d2
	add.w	#RECOVER_GAP,d2
	cmp.w	ai_dist(pc),d2
	blt.b	.of
	moveq	#O_STEPOUT,d1
.of:	moveq	#0,d2
	moveq	#0,d3
	bra.w	ai_offer
.r:	rts

ai_char_a6x:					; d1 = my character (d0 kept)
	move.l	d0,-(a7)
	bsr.w	ai_char_a6
	move.w	d0,d1
	move.l	(a7)+,d0
	rts

; ne if a bottle coming at me (as seen, my reaction time ago) would hit me standing and I can jump it
; (a low one) or duck it (a high one) now: ai_dodgeo = O_JUMPBOT / O_DUCKBOT, ai_dodget = ticks to it
ai_dodge:
	movem.l	d0-d7/a0-a1,-(a7)
	sf	ai_flag
	move.w	ai_react(pc),d0			; the snapshot seen
	move.w	ai_hn(pc),d1
	subq.w	#1,d1
	bmi.w	.r
	cmp.w	d1,d0
	bls.b	.k
	move.w	d1,d0
.k:	bsr.w	ai_snap
	moveq	#0,d5
	move.b	10(a0),d5			; its kind
	beq.w	.r
	move.w	6(a0),d4			; ticks to me: the gap x 5 / 48 (16 px a pass)
	move.w	8(a0),d6
	sub.w	#EN_FLOOR,d6			; (its y from the floor)
	movea.l	a6,a1
	bsr.w	ai_px
	lsr.w	#4,d1
	ifd	AV
	cmp.w	#FR_MAT,d5			; Franz's (the remaster): by its speed and box, to its
	bcc.w	.fz				; contact
	endc
	sub.w	d1,d4
	bpl.b	.g
	neg.w	d4
.g:	mulu.w	#5,d4
	divu.w	#48,d4
	move.w	d4,d3
	ifd	AV
	move.w	d6,d7				; its box: y - 10 .. y - 2
	sub.w	#10,d6
	subq.w	#2,d7
.hy:
	endc
	moveq	#$f,d1				; would it hit me standing
	bsr.w	.hits
	beq.w	.r
	ifd	AV
	cmp.w	#FR_KEG,d5
	beq.w	.keg
	cmp.w	#FR_CAPE,d5			; (Miguel's cape: a crouching block too, ai_fz.i)
	beq.w	.keg
	endc
	cmp.w	#FR_LOW,d5
	bne.b	.hi
	moveq	#CAN_JUMP,d0			; a low one: jump it
	ai_encan
	beq.w	.r
	cmp.w	#2,d3
	blt.w	.r
	cmp.w	#8,d3
	bgt.w	.r
	moveq	#O_JUMPBOT,d1
	bra.b	.yes
.hi:	moveq	#CAN_CROUCH,d0			; a high one: duck it, if crouching clears it
	ai_encan
	beq.w	.r
	moveq	#$c,d1
	bsr.w	.hits
	bne.w	.r
	cmp.w	#7,d3
	bgt.w	.r
	moveq	#O_DUCKBOT,d1
.yes:	st	ai_flag
	move.w	d1,ai_dodgeo
	move.w	d3,ai_dodget
.r:	movem.l	(a7)+,d0-d7/a0-a1
	move.w	ai_dodgeo(pc),d1
	tst.b	ai_flag
	rts
	ifd	AV
.fz:	jsr	(ai_mk_seen).l			; (the missile at one tall crouched: fight_res.i; then) Franz's
						; (ai_fz.i ai_fz_seen): d3 ticks, d6 / d7 its box; eq: not
	beq.w	.r				; dodged
	bra.w	.hy
.keg:	jsr	(ai_fz_keg).l			; d1 the dodge, d3 its ticks; eq: none
	beq.w	.r
	bra.w	.yes
	endc
	ifnd	AV
.hits:						; d1 = my frame, d6 = its y: ne if its box (y - 10 .. y - 2)
	movem.l	d0-d2/a0,-(a7)			; meets one of my body boxes
	move.w	ai_kchar(pc),d0
	bsr.w	ai_box
	sf	ai_flag3
	moveq	#2-1,d2
.hb:	tst.b	1(a0)
	beq.b	.hn
	move.b	3(a0),d0			; y - 10 < by1
	ext.w	d0
	move.w	d6,d1
	sub.w	#10,d1
	cmp.w	d0,d1
	bge.b	.hn
	move.b	2(a0),d0			; by0 < y - 2
	ext.w	d0
	move.w	d6,d1
	subq.w	#2,d1
	cmp.w	d1,d0
	bge.b	.hn
	else
.hits:						; d1 = my frame, d6 / d7 = its box's rows (the remaster:
	movem.l	d0-d2/a0,-(a7)			; Franz's by kind): ne if it meets one of my body boxes
	move.w	ai_kchar(pc),d0
	bsr.w	ai_box
	sf	ai_flag3
	moveq	#2-1,d2
.hb:	tst.b	1(a0)
	beq.b	.hn
	move.b	3(a0),d0			; y0 < by1
	ext.w	d0
	cmp.w	d0,d6
	bge.b	.hn
	move.b	2(a0),d0			; by0 < y1
	ext.w	d0
	cmp.w	d7,d0
	bge.b	.hn
	endc
	st	ai_flag3
	bra.b	.hr
.hn:	addq.l	#4,a0
	dbf	d2,.hb
.hr:	movem.l	(a7)+,d0-d2/a0
	tst.b	ai_flag3
	rts

; ---- plans -----------------------------------------------------------------------------------
; a0 -> the option chosen (score.w, option.b, strength.b, fire tick.b): ai_plan, its steps
ai_plan_make:
	clr.w	ai_pn
	clr.w	ai_pp
	moveq	#0,d6
	move.b	2(a0),d6			; option
	moveq	#0,d5
	move.b	3(a0),d5			; strength
	moveq	#0,d4
	move.b	4(a0),d4			; fire tick
	move.w	ai_fwd(pc),d2
	move.w	ai_back(pc),d3
	ifd	AV
	cmp.w	#A_LASSO,d6			; Helga's lasso: forward, back, then fire with back
	bne.b	.nls				; held and let go (helga.i hg_motion, hg_start)
	move.w	d2,d0
	moveq	#0,d1
	bsr.w	ai_step
	move.w	d3,d0
	bsr.w	ai_step
	move.w	d3,d0
	move.w	d3,d1
	bra.w	ai_press
.nls:
	endc
	ifnd	AV
	cmp.w	#A_JUMPIN,d6
	bhi.w	.other
	else
	cmp.w	#O_APPROACH,d6			; (the remaster's attacks past the jump-in, 15-18, are
	bcc.w	.other				; attacks: their plans below; 2026-10-31: Maria's hip
	endc					; check and kiss had read ai_oplans at -4, -3)
	cmp.w	#A_JUMPIN,d6			; a jump-in: up and forward, the fire tick, the press
	bne.b	.nj
	ifd	AV
	moveq	#CHAR_HANS,d0			; Hans's: no other for 2 x tm_end against a reach no
	cmp.w	ai_kchar(pc),d0			; longer than his nor 12 px shorter (Kwon, Merkeva,
	bne.b	.hn				; Shepski; user 2026-11-28, B2b: his elbow drop's spam;
	move.w	ai_reach(pc),d0			; the model's HN_JC, ai.py; Shepski's ai_leapc reused)
	sub.w	ai_oreach(pc),d0
	cmp.w	#12,d0
	bhi.b	.hn
	bsr.w	en_jtab				; (his elbow drop's only there: SMOOTHER, ENHANCED;
	beq.b	.hn				; a0 free here, ai_pop sets it)
	move.w	(tm_end).l,d0
	add.w	d0,d0
	move.w	d0,ai_leapc
.hn:
	endc
	move.w	d2,d0
	ori.w	#8,d0
	moveq	#0,d1
	bsr.w	ai_step
	subq.w	#1,d4
	bra.b	.jz
.jw:	moveq	#0,d0
	moveq	#0,d1
	bsr.w	ai_step
.jz:	dbf	d4,.jw
	moveq	#0,d0				; (pre, stick)
	move.w	d2,d1
	bra.w	ai_press
.nj:
	ifd	AV
	cmp.w	#A_LEAP,d6			; Shepski's leap: forward, let go, then fire with
	bne.b	.nlp				; forward held and let go (shepski.i sh_motion);
	move.w	(tm_end).l,ai_leapc		; not again for 2 s (tm_end; user: 18 leaps in 48 s
						; without a rest, 3 s first, 2 s with the double tap)
	move.w	d2,d0
	moveq	#0,d1
	bsr.w	ai_step
	moveq	#0,d0
	bsr.w	ai_step
	move.w	d2,d0
	move.w	d2,d1
	bra.w	ai_press
.nlp:	cmp.w	#A_KISS,d6			; Maria's kiss: down, let go, down, let go, then
	bne.b	.nks				; fire with back held (maria.i mr_update)
	moveq	#4,d0
	moveq	#0,d1
	bsr.w	ai_step
	moveq	#0,d0
	bsr.w	ai_step
	moveq	#4,d0
	bsr.w	ai_step
	moveq	#0,d0
	bsr.w	ai_step
	move.w	d3,d0
	bsr.w	ai_step
	move.w	d3,d0
	move.w	d3,d1
	bra.w	ai_press
.nks:	jsr	(ai_fz_plan).l			; Franz's (the remaster: ai_fz.i): ne, made
	bne.w	.pr
	endc
	cmp.w	#A_CHARGE,d6
	bne.b	.nc
	moveq	#0,d0
	move.w	d2,d1
	bra.w	ai_press
.nc:	lea	ai_ipre(pc),a1			; floor attacks, bottles: pre (down), stick
	move.b	(a1,d6.w),d0
	ext.w	d0
	move.w	d0,d1
	lea	ai_idir(pc),a1
	move.b	(a1,d6.w),d7
	cmp.b	#1,d7
	bne.b	.nf
	or.w	d2,d1
.nf:	cmp.b	#2,d7
	bne.b	.nk
	or.w	d3,d1
.nk:	bra.w	ai_press
.other:	cmp.w	#O_JUMPBOT,d6			; the bottle: jump it (straight up) ...
	bne.b	.ndu
	moveq	#8,d0
	moveq	#0,d1
	bra.w	ai_step
.ndu:	cmp.w	#O_DUCKBOT,d6			; ... or duck it until it has passed
	bne.b	.nan
	addq.w	#4-1,d4
	moveq	#4,d0
	moveq	#0,d1
.dl:	bsr.w	ai_step
	dbf	d4,.dl
	rts
.nan:
	ifd	AV
	jsr	(ai_fz_plan).l			; (his keg's dodges: ai_fz.i)
	bne.w	.pr
	endc
	cmp.w	#O_ANTIAIR,d6			; anti-air: a light punch
	bne.b	.oo
	moveq	#0,d5
	moveq	#0,d0
	moveq	#0,d1
	bra.w	ai_press
.oo:
	lea	ai_oplans(pc),a1		; the others: (stick: 0 none, 1 fwd, 2 back, +4 down,
	move.w	d6,d0				; +8 up), steps
	sub.w	#O_APPROACH,d0
	add.w	d0,d0
	adda.w	d0,a1
	moveq	#0,d0
	move.b	(a1)+,d0
	moveq	#0,d7
	move.b	(a1),d7
	move.w	d0,d1				; the stick
	andi.w	#$c,d1
	btst	#0,d0
	beq.b	.o1
	or.w	d2,d1
.o1:	btst	#1,d0
	beq.b	.o2
	or.w	d3,d1
.o2:	move.w	d1,d0
	moveq	#0,d1
	subq.w	#1,d7
.ol:	bsr.w	ai_step
	dbf	d7,.ol
.pr:	rts
ai_ipre:	dc.b	0,0,0,0,4,4,4,0,0,0,0,0,0,4,0,0	; by attack: down for the crouching ones
	ifd	AV
		dc.b	0,0,0				; (Maria's hip check, kiss; Igor's throw)
	endc
ai_idir:	dc.b	0,0,1,2,0,1,2,0,0,0,0,0,1,1,0,0	; 1 forward, 2 back
	ifd	AV
		dc.b	1,0,2
	endc
ai_oplans:	dc.b	1,1, 2,14, 2,4, 4,4, 8+2,1, 2,AI_LET_OUT, 8+1,1, 1,4, 0,0, 0,2, 2,6, 0,0, 0,0
	dc.b	0,13, 2,4
	ifd	AV
	dc.b	2,AI_BLOCK_T, 4+2,AI_BLOCK_T	; (block, low block)
	endc
	even						; (approach, backoff, retreat, crouch, jump,
							; let out, jump over, leave, anti-air, wait,
							; Franz's retreat, (the bottle's dodges), recover:
							; stand a point's worth, step out)

; d0 = pre stick, d1 = stick, d5 = strength: press its frames, hold the pre stick until the read it
; goes off at, the stick then, nothing after
ai_press:
	movem.l	d0-d3,-(a7)
	move.w	d5,d0
	bsr.w	ai_pressf
	move.w	d0,d2				; frames
	move.w	d5,d0
	bsr.w	ai_reads
	move.w	d0,d3				; j
	movem.l	(a7),d0-d1
	move.w	d1,-(a7)
	move.w	d2,d1
	bsr.w	ai_step				; (pre, frames)
	moveq	#0,d1
	subq.w	#2,d3
	bmi.b	.st
.pw:	bsr.w	ai_step				; (pre, 0) x (j - 1)
	dbf	d3,.pw
.st:	move.w	(a7)+,d0
	moveq	#0,d1
	bsr.w	ai_step				; (stick, 0)
	moveq	#0,d0
	bsr.w	ai_step				; (0, 0)
	movem.l	(a7)+,d0-d3
	rts

; d0 = stick, d1 = press frames: one more plan step
ai_step:
	movem.l	d2/a0,-(a7)
	move.w	ai_pn(pc),d2
	cmp.w	#AI_PLAN,d2
	bcc.b	.r
	add.w	d2,d2
	lea	ai_plan(pc),a0
	move.b	d0,(a0,d2.w)
	move.b	d1,1(a0,d2.w)
	addq.w	#1,ai_pn
.r:	movem.l	(a7)+,d2/a0
	rts

; the plan's next step: d0 = stick, d1 = press frames
ai_pop:
	move.l	d2,-(a7)
	move.w	ai_pp(pc),d2
	add.w	d2,d2
	lea	ai_plan(pc),a0
	moveq	#0,d0
	move.b	(a0,d2.w),d0
	moveq	#0,d1
	move.b	1(a0,d2.w),d1
	move.l	(a7)+,d2
	addq.w	#1,ai_pp
	subq.w	#1,ai_pn
	bne.b	.r
	clr.w	ai_pp
.r:	rts

; ---- data -------------------------------------------------------------------------------------
AI_ARC_T	equ	14
AI_ARC_O	equ	8
ai_arc_t:	dc.b	17,31,43,52,59,63,64,63,59,52,43,31,17,0	; turbo: model/ticks.py JUMPS[1]
ai_arc_o:	dc.b	16,32,48,64,48,32,16,0			; original: 16 px a pass
	even
; skill by place (model/ai.py skill): reaction, accuracy /256, strong /256, aggression /256
ai_skills:	dc.w	8,141,51,205, 7,152,68,216, 7,164,85,228, 6,175,102,239, 6,186,119,250
		dc.w	5,198,137,262, 5,209,154,273, 4,220,171,284, 4,232,188,296, 3,243,205,307

	ifnd	AV
	include	"ai_res_vars.i"
	endc
ai_state:					; (cleared each round)
ai_recov:	dc.w	0			; energy refilled this round
	ifd	AV
ai_esc:		dc.b	0,0			; gripped (Igor's throw): 0 undecided, 1 held, 2 / 3 slipping
	endc
ai_preven:	dc.w	0			; my energy at the last update (0: not yet)
ai_ppx:		dc.w	0			; his px 6 snapshots before the one seen
ai_hist:	dcb.b	AI_HIST*AI_SNAP,0
ai_hpos:	dc.w	0
ai_hn:		dc.w	0
ai_plan:	dcb.b	AI_PLAN*2,0
ai_pn:		dc.w	0
ai_pp:		dc.w	0
ai_spam:	dc.w	0
ai_pinned:	dc.w	0
ai_quiet:	dc.w	0
ai_prev:	dc.w	0
ai_ohit:	dc.w	0
	ifd	AV
ai_blkhi:	dc.w	0			; his blocks seen lately: standing, crouching
ai_blklo:	dc.w	0
ai_oblk:	dc.w	0			; his block picture at the last update (bk_pic)
ai_hspam:	dc.w	0			; his high blows started lately (AI_HSPAM)
	endc
ai_mybot:	dc.w	0			; my bottle in flight: its kind (Franz)
	ifnd	AV
ai_thrown:	dc.w	0,0,0			; my bottles this round, by kind (FR_HIGH, FR_LOW)
ai_landed:	dc.w	0,0,0
	else
ai_thrown:	dcb.w	11,0			; (by kind: FR_KISS, FR_MARK, Maria's lips; FR_MAT ..
ai_landed:	dcb.w	11,0			; FR_SPLASH, Franz's)
ai_fzgap:	dc.w	0			; Franz: updates before his next throw (AI_FZ_GAP)
ai_jwon:	dc.w	0			; his jump-ins this round: won, lost (ai_fz.i ai_fz_tick)
ai_jlost:	dc.w	0
ai_jland:	dc.w	0			; updates since one landed
ai_jopen:	dc.b	0			; one under way: 1 in the air, 2 landed
ai_johit:	dc.b	0			; (he reeling as it was picked)
	endc
ai_last:	dc.b	0
ai_flag:	dc.b	0
ai_flag2:	dc.b	0
ai_flag3:	dc.b	0
ai_was:		dc.b	0
ai_oair:	dc.b	0
ai_oatk:	dc.b	0
ai_oopen:	dc.b	0
ai_spammer:	dc.b	0
ai_threat:	dc.b	0
ai_dcrouch:	dc.b	0
	even
ai_state_end:
	ifd	AV
ai_mkhits:	dc.w	0			; Merkeva's missiles that hit me this fight (fight_res.i ai_mk_tick: the
						; fight's half comes fresh from the disk each fight, ovl.i)
ai_mkfly:	dc.w	0			; my energy + 1 while one flew at me, an update ago (0: none)
ai_mkage:	dc.w	0			; the updates he has been able to fire and has not (to 255)
	endc
ai_kchar:	dc.w	-1			; the pairing known
ai_ochar:	dc.w	-1
ai_fwd:		dc.w	0
ai_back:	dc.w	0
ai_spx:		dc.w	0
ai_sy:		dc.w	0
ai_sframe:	dc.w	0
ai_sflags:	dc.w	0
ai_dist:	dc.w	0
ai_stance:	dc.w	0
ai_bold:	dc.w	0
ai_myreach:	dc.w	0
ai_rd:		dc.w	0
ai_react:	dc.w	0
ai_acc:		dc.w	0
ai_strong:	dc.w	0
ai_aggr:	dc.w	0
ai_caution:	dc.w	0
ai_saggr:	dc.w	0			; the skill's aggression; the temperament's three
ai_taggr:	dc.w	0
ai_tcaut:	dc.w	0
ai_tdesp:	dc.w	0
ai_eager:	dc.w	0
ai_natt:	dc.w	0
ai_attacks:	dcb.b	16,0
	ifd	AV
ai_leapc:	dc.w	0			; Shepski's leap: updates before another
	endc
ai_olist:	dcb.b	16,0
ai_touch:	dc.w	0
ai_reach:	dc.w	0,0
ai_oreach:	dc.w	0
ai_tatt:	dc.w	0
	ifnd	AV
ai_iv:		dcb.w	5*2*2,0			; by frame ($E, $A, 4, 5, 2), stance: lo, hi
	else
ai_iv:		dcb.w	7*2*2,0			; (and $11, $14: Maria's)
	endc
ai_iv_air:	dcb.w	AI_ARC_T*2*2,0		; by update of the jump, stance: lo, hi
	ifnd	AV
ai_v16:		dcb.w	14*3,0			; by attack (1-14), strength
	else
ai_v16:		dcb.w	22*3,0			; by attack (1-14; the remaster's lasso 15, Maria's hip
						; check and kiss 16, 17, Igor's throw 18, Franz's 19-22), strength
	endc
ai_nbest:	dc.w	0
ai_dodgeo:	dc.w	0
ai_dodget:	dc.w	0

ai_best:	dcb.b	3*6,0			; score.w, option, strength, fire tick, (pad)
	even
