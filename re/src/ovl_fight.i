; ovl_fight.i - the remaster's fight half of the overlay (samples.i, OVL_FIGHT: build.py assembles it in the
; overlay's area and writes it to the disk; ovl.i loads it after the pre-fight talk, the menus' half back
; after the fight; the fighters' own code after it, in the area's end: spec.i): code the front end never
; runs (tools_callgraph.py). Its own data travels with it, fresh
; each fight (the AI's memory of the pairing too: worked out again). Whole modules, then the overlay parts
; of those with a resident part too (OVL_PART; their resident parts in hkm.s); the ones whose resident
; parts lie past $1B400 last, for their pc-relative reach.
RES_PART	set	0
	include	"ai.i"				; the new AI (DIFFICULTY BALANCED; its per-frame hook
	even					; resident, ai_res_code.i)
	include	"blocks.i"			; blocking (step 7)
	even
	include	"damage.i"			; the enhanced's damage (and moves.i, generated)
	even
	include	"jumps.i"			; the remaster's own jumps (step 7)
	even
	include	"gameplay.i"			; fight changes: arena, one hit per attack
	even
	include	"guard.i"			; the guard
	even
	include	"engine.i"			; data-driven fighter update
	even
RES_PART	set	1
