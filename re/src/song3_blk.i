; song3_blk.i - song 3, the knockdown's and the win's: its header and its patterns (out of hkm.s as they were,
; 2026-11-17: see song2_blk.i; s3_pat: its patterns' start).
song_hkmthree:
	ifd	ORIGINAL
	incbin   "data/01df20.bin"                       ; $01df20, 512 bytes
	else						; fix (variant B): sample lengths in this song's header
	ifnd	QOL
	incbin	"data/01df20.bin",0,312
	else
	packed_loops	"data/01df20.bin"
	endc
	dc.w	6800				; sample 10: was 0 (= 64K words of memory on Paula);
						; now electom..bassdrum1, the real sample data
	incbin	"data/01df20.bin",314,462-314
	dc.w	550				; sample 15 "bassdrum3": was 1700, only 1100 bytes exist
	incbin	"data/01df20.bin",464
	endc
	dcb.b    88,0                                    ; $01e120
s3_pat:
	incbin   "data/01e178.bin"                       ; $01e178, 2063 bytes
	dcb.b    125,0                                   ; $01e987
	dc.b     $01,$7d,$a0                                                    ; $01ea04
