; song2_blk.i - song 2, the pre-fight jingle: its header and its patterns (out of hkm.s as they were, 2026-11-17:
; the remaster keeps the three songs together after song 1's place, the other editions where Tiertex had them).
song_hkmtwo:
	ifd	ORIGINAL
	incbin   "data/01a8c8.bin"                       ; $01a8c8, 512 bytes
	else						; fix (variant B): sample lengths in this song's header
	ifnd	QOL
	incbin	"data/01a8c8.bin",0,312
	else
	packed_loops	"data/01a8c8.bin"
	endc
	ifnd	AV
	ifnd	AV
	dc.w	6800				; sample 10: was 0 (= 64K words of memory on Paula);
						; now electom..bassdrum1, the real sample data
	else
	dc.w	EL_LEN/2			; (the remaster: what the songs play of it, samples.i)
	endc
	else
	dc.w	EL_LEN/2			; (the remaster: what the songs play of it, samples.i)
	endc
	ifnd	AV
	incbin	"data/01a8c8.bin",314,462-314
	dc.w	550				; sample 15 "bassdrum3": was 1700, only 1100 bytes exist
	else
	include	"../build/jingle_samples.i"		; (the jingle's own kick and chord, samples 11 and 12: user
	incbin	"data/01a8c8.bin",314,342-314		; 2026-11-17, content/jingle_remix.py own(), pfload.i jk_kick)
	dc.w	JK_KICK_LEN/2,64,0,1
	incbin	"data/01a8c8.bin",350,372-350
	dc.w	JK_OPEN_LEN/2,64,0,1
	incbin	"data/01a8c8.bin",380,432-380
s2_snare:	dc.w	SNARE_LEN/2			; (user 2026-11-13: its drums the new snare and kick,
	incbin	"data/01a8c8.bin",434,462-434	; in popsnare2's and bassdrum1's place: samples.i)
s2_kick:	dc.w	KICK_LEN/2			; (set with the fights' song till tune3 left, 2026-11-19)
	endc
	incbin	"data/01a8c8.bin",464
	endc
	dcb.b    88,0                                    ; $01aac8
	ifnd	AV
	incbin   "data/01ab20.bin"                       ; $01ab20, 1550 bytes
	else						; (its last hits on the new drums, user 2026-11-13:
	incbin	"../build/song2_patterns.bin"		; content/fight_variation.py jingle_end)
	endc
