; ovl_text.i - the remaster's menus' half of the overlay (samples.i: in the image; ovl.i loads it back after
; a fight or at Esc): the texts, then the overlay parts of the front end's modules (OVL_PART; their
; resident parts in samples.i and hkm.s), code a fight never runs (tools_callgraph.py). The ones whose
; resident parts lie past $1B400 last, for their pc-relative reach.
RES_PART	set	0
	include	"content_data.i"		; disclaimer, credits, defeats, quotes; buffers
	even
	include	"menu.i"			; START GAME / OPTIONS menu
	even
	include	"talk.i"			; quotes, endings, the pre-fight text
	even
	include	"select.i"			; the character-select screen
	even
	include	"scores.i"			; the scores page
	even
	include	"frames.i"			; the remaster's frame machinery
	even
	include	"memory.i"			; one region for both fighters
	even
	include	"pack.i"			; packed fighter frames
	even
	include	"content.i"			; story and bio pages
	even
	include	"preload.i"			; files read ahead into the extra RAM
	even
	include	"pfload.i"			; the fight's loads during the pre-fight screen
	even
	include	"bios.i"			; the pages' font (its equates resident)
	even
	include	"title_res.i"			; the title's file, the boot's loads
	even
RES_PART	set	1
