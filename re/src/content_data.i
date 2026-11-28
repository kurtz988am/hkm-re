; content_data.i - content data (CONTENT builds), in the zero area after song 3's patterns
; ($1ED78-$21578, before the song table: watchpoint- and dump-tested free, see NOTES). Code in
; the gap reaches it pc-relative (under 32 KB away).

prompt_cache:	dcb.b	4*8*20,0		; content.i: the prompt's pixels; menu.i: START strip
	even
scores_copy:	dcb.b	13*32,' '		; content.i: scores page text; menu.i: START copper list
	even

	include	"disclaimer.i"			; generated from content/disclaimer.txt
	ifnd	AV				; (the remaster's: in song 1's place, hkm.s: the menus' half's
	include	"credits.i"			; room for the texts, user 2026-11-14)
	endc					; generated from content/credits.txt
	even
						; (bios.i, from content/bios.txt: in the freed
						; samples' block, samples.i)
	even
	ifd	AV				; (the remaster's: the same, their lines packed, content/textpack.py)
	include	"defeats_av.i"
	include	"quotes_av.i"
	else
	include	"defeats.i"			; generated from content/defeats.txt
	include	"quotes.i"			; generated from content/quotes.txt, prefight.txt (6f)
	endc
	even
