; inflate.i - the remaster's deflated files (user 2026-11-16, disk compression "Outside fights": the title's
; picture and code, the menus' texts, the bio pages, the demo fights' data, the stages' animations; build.py
; pack_files, content/inflate.py): dz.i dz_out unpacks a file whose table entry is so marked with this, in
; place, front to back (content/inflate.py least: no output byte over one still to be read). A port of zlib's
; puff.c, as endscr.i es_inflate (the end screens' own, which draws as it goes); its tables in the track
; loader's buffer, free once the file's reads are done (trackload.i disk_load_go: dz_out after them).
;
; Altered from puff.c (zlib's contrib/puff), whose notice follows; this is an altered version, a 68000 port,
; not the original software. It stays under puff.c's licence (the zlib licence), not the project's MIT License.
;
;   Copyright (C) 2002-2013 Mark Adler, all rights reserved
;   version 2.3, 21 Jan 2013
;
;   This software is provided 'as-is', without any express or implied
;   warranty.  In no event will the author be held liable for any damages
;   arising from the use of this software.
;
;   Permission is granted to anyone to use this software for any purpose,
;   including commercial applications, and to alter it and redistribute it
;   freely, subject to the following restrictions:
;
;   1. The origin of this software must not be misrepresented; you must not
;      claim that you wrote the original software. If you use this software
;      in a product, an acknowledgment in the product documentation would be
;      appreciated but is not required.
;   2. Altered source versions must be plainly marked as such, and must not be
;      misrepresented as being the original software.
;   3. This notice may not be removed or altered from any source distribution.
;
;   Mark Adler    madler@alumni.caltech.edu
;
; a0 = a raw deflate stream, a1 = where its bytes go. Uses d0-d7/a2-a4/a6. The bits waiting: d7 (from bit
; 0), d6 of them (always under 8 between symbols).
INF_HLEN	equ	TL_MFMBUF		; the literal and length codes: 16 counts, 288 symbols (words)
INF_HDIST	equ	INF_HLEN+32+2*288	; the distance codes: 16 counts, 30 symbols
INF_HCL		equ	INF_HDIST+32+2*30	; the code lengths' codes: 16 counts, 19 symbols
INF_LENS	equ	INF_HCL+32+2*19		; the code lengths read: 288 + 32 bytes
INF_END		equ	INF_LENS+320
	ifgt	INF_END-TL_SECBUF
	fail	"inflate.i: its tables past the track loader's buffer"
	endc

inf_inflate:
	moveq	#0,d7
	moveq	#0,d6
.block:	moveq	#1,d0
	bsr.w	inf_bits
	move.w	d0,inf_last
	moveq	#2,d0
	bsr.w	inf_bits
	subq.w	#1,d0
	bmi.b	.stored
	beq.b	.fixed
	bsr.w	inf_dynamic
	bra.b	.codes
.fixed:	bsr.w	inf_fixed
.codes:	bsr.w	inf_codes
	bra.b	.next
.stored:
	moveq	#0,d7				; (the byte's other bits dropped)
	moveq	#0,d6
	moveq	#0,d0
	move.b	1(a0),d0
	lsl.w	#8,d0
	move.b	(a0),d0
	addq.l	#4,a0
	bra.b	.sc
.sl:	move.b	(a0)+,(a1)+
.sc:	dbf	d0,.sl
.next:	tst.w	inf_last
	beq.b	.block
	rts

; d0 = a number of bits (0-16): d0 = their value. Uses d1-d2.
inf_bits:
	cmp.w	d0,d6
	bcc.b	.have
.fill:	moveq	#0,d1
	move.b	(a0)+,d1
	lsl.l	d6,d1
	or.l	d1,d7
	addq.w	#8,d6
	cmp.w	d0,d6
	bcs.b	.fill
.have:	move.l	d7,d1
	lsr.l	d0,d7
	sub.w	d0,d6
	moveq	#-1,d2
	lsl.l	d0,d2
	not.l	d2
	and.l	d2,d1
	move.l	d1,d0
	rts

; a2 = a code's table (16 counts by length, then its symbols in the codes' order): d0 = the next symbol.
; Uses d1-d5/a3.
inf_decode:
	moveq	#0,d1				; the code so far
	moveq	#0,d2				; the first code of its length
	moveq	#0,d3				; that one's place among the symbols
	lea	2(a2),a3
	moveq	#15-1,d4
.l:	tst.w	d6
	bne.b	.b
	move.b	(a0)+,d7
	moveq	#8,d6
.b:	lsr.l	#1,d7
	addx.w	d1,d1
	subq.w	#1,d6
	move.w	(a3)+,d0			; the codes of this length
	move.w	d1,d5
	sub.w	d2,d5
	cmp.w	d0,d5
	bcs.b	.got
	add.w	d0,d3
	add.w	d0,d2
	add.w	d2,d2
	dbf	d4,.l
	moveq	#0,d0				; (no such code: not a stream of ours)
	rts
.got:	add.w	d5,d3
	add.w	d3,d3
	move.w	32(a2,d3.w),d0
	rts

; a2 = a table to make, a3 = its symbols' code lengths (bytes), d0 = how many. Keeps all.
inf_construct:
	movem.l	d0-d3/a3-a4/a6,-(a7)
	movea.l	a2,a4
	moveq	#16-1,d1
.z:	clr.w	(a4)+
	dbf	d1,.z
	movea.l	a3,a4
	move.w	d0,d1
	subq.w	#1,d1
.cnt:	moveq	#0,d2
	move.b	(a4)+,d2
	add.w	d2,d2
	addq.w	#1,(a2,d2.w)
	dbf	d1,.cnt
	clr.w	(a2)				; (length 0: no code)
	lea	inf_offs+2(pc),a4		; each length's first symbol's place
	lea	2(a2),a6
	moveq	#0,d2
	moveq	#15-1,d1
.off:	move.w	d2,(a4)+
	add.w	(a6)+,d2
	dbf	d1,.off
	lea	inf_offs(pc),a4
	moveq	#0,d1
.sym:	moveq	#0,d2
	move.b	(a3)+,d2
	beq.b	.nx
	add.w	d2,d2
	move.w	(a4,d2.w),d3
	addq.w	#1,(a4,d2.w)
	add.w	d3,d3
	move.w	d1,32(a2,d3.w)
.nx:	addq.w	#1,d1
	cmp.w	d0,d1
	bcs.b	.sym
	movem.l	(a7)+,d0-d3/a3-a4/a6
	rts

; The fixed codes' tables.
inf_fixed:
	lea	(INF_LENS).l,a3
	movea.l	a3,a4
	move.w	#144-1,d0
.a:	move.b	#8,(a4)+
	dbf	d0,.a
	moveq	#112-1,d0
.b:	move.b	#9,(a4)+
	dbf	d0,.b
	moveq	#24-1,d0
.c:	move.b	#7,(a4)+
	dbf	d0,.c
	moveq	#8-1,d0
.d:	move.b	#8,(a4)+
	dbf	d0,.d
	lea	(INF_HLEN).l,a2
	move.w	#288,d0
	bsr.w	inf_construct
	movea.l	a3,a4
	moveq	#30-1,d0
.e:	move.b	#5,(a4)+
	dbf	d0,.e
	lea	(INF_HDIST).l,a2
	moveq	#30,d0
	bra.w	inf_construct

; A dynamic block's tables, read from the stream.
inf_dynamic:
	moveq	#5,d0
	bsr.w	inf_bits
	add.w	#257,d0
	move.w	d0,inf_nlen
	moveq	#5,d0
	bsr.w	inf_bits
	addq.w	#1,d0
	move.w	d0,inf_ndist
	moveq	#4,d0
	bsr.w	inf_bits
	addq.w	#4-1,d0
	move.w	d0,d4				; (the code lengths' codes' lengths read: d4 + 1)
	lea	(INF_LENS).l,a3
	movea.l	a3,a4
	moveq	#19-1,d0
.z:	clr.b	(a4)+
	dbf	d0,.z
	lea	inf_order(pc),a4
.cl:	moveq	#3,d0
	bsr.w	inf_bits
	moveq	#0,d1
	move.b	(a4)+,d1
	move.b	d0,(a3,d1.w)
	dbf	d4,.cl
	lea	(INF_HCL).l,a2
	moveq	#19,d0
	bsr.w	inf_construct
	lea	(INF_LENS).l,a4			; the two codes' lengths: a4 the next, a6 their end
	move.w	inf_nlen(pc),d0
	add.w	inf_ndist(pc),d0
	lea	(a4,d0.w),a6
.len:	cmpa.l	a6,a4
	bcc.b	.done
	lea	(INF_HCL).l,a2
	bsr.w	inf_decode
	cmp.w	#16,d0
	bcc.b	.rep
	move.b	d0,(a4)+
	bra.b	.len
.rep:	bne.b	.r17
	moveq	#2,d0				; 16: the last length 3-6 times more
	bsr.w	inf_bits
	addq.w	#3,d0
	move.b	-1(a4),d1
	bra.b	.fill
.r17:	cmp.w	#17,d0
	bne.b	.r18
	moveq	#3,d0				; 17: 3-10 zeros
	bsr.w	inf_bits
	addq.w	#3,d0
	moveq	#0,d1
	bra.b	.fill
.r18:	moveq	#7,d0				; 18: 11-138 zeros
	bsr.w	inf_bits
	add.w	#11,d0
	moveq	#0,d1
.fill:	subq.w	#1,d0
.f:	move.b	d1,(a4)+
	dbf	d0,.f
	bra.b	.len
.done:	lea	(INF_LENS).l,a3
	lea	(INF_HLEN).l,a2
	move.w	inf_nlen(pc),d0
	bsr.w	inf_construct
	adda.w	inf_nlen(pc),a3
	lea	(INF_HDIST).l,a2
	move.w	inf_ndist(pc),d0
	bra.w	inf_construct

; A block's symbols: literals, lengths with their distances, to its end.
inf_codes:
.sym:	lea	(INF_HLEN).l,a2
	bsr.w	inf_decode
	cmp.w	#256,d0
	bcc.b	.len
	move.b	d0,(a1)+
	bra.b	.sym
.len:	beq.b	.end
	sub.w	#257,d0				; a length: its base, its extra bits
	lea	inf_lext(pc),a3
	moveq	#0,d3
	move.b	(a3,d0.w),d3
	add.w	d0,d0
	lea	inf_lbase(pc),a3
	move.w	(a3,d0.w),d4
	move.w	d3,d0
	bsr.w	inf_bits
	add.w	d0,d4
	movea.w	d4,a6				; (a6: the length)
	lea	(INF_HDIST).l,a2		; its distance
	bsr.w	inf_decode
	lea	inf_dext(pc),a3
	moveq	#0,d3
	move.b	(a3,d0.w),d3
	add.w	d0,d0
	lea	inf_dbase(pc),a3
	move.w	(a3,d0.w),d4
	move.w	d3,d0
	bsr.w	inf_bits
	add.w	d0,d4
	moveq	#0,d0
	move.w	d4,d0
	movea.l	a1,a4
	suba.l	d0,a4
	move.w	a6,d0
	subq.w	#1,d0
.cp:	move.b	(a4)+,(a1)+
	dbf	d0,.cp
	bra.b	.sym
.end:	rts

inf_lbase:	dc.w	3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258
inf_dbase:	dc.w	1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097
		dc.w	6145,8193,12289,16385,24577
inf_offs:	dcb.w	16,0			; (inf_construct: each length's next symbol's place)
inf_last:	dc.w	0			; the last block
inf_nlen:	dc.w	0			; a dynamic block's literal and length codes, its distance codes
inf_ndist:	dc.w	0
inf_lext:	dc.b	0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0
inf_dext:	dc.b	0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13
inf_order:	dc.b	16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15
	even
