; ============================================================================
;  Cockpit: text, gauges, radar (bank 5, contended, but none of it is urgent)
;
;  All of this is drawn on both screens at once: while bank 7 is paged in, they
;  lie at #4000 and #C000, so SET 7,D switches between them. The routines are
;  called from the game logic and leave its bank paged in.
; ============================================================================
PANEL       EQU 16              ; first row of the cockpit

; the text at HL (not in a paged bank, ends with 0) at row D, column E in colour C
print:
.ch:    ld a,(hl)
        or a
        ret z
        inc hl
        push hl
        call putChar
        pop hl
        inc e
        jr .ch

; one letter: A, row D, column E, colour C. Bank 7 must be paged in
putChar:
        push de
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,h
        add a,high FONT-1
        ld h,a
        ld a,d                  ; D, E = row, column -> address of the colour
        rrca
        rrca
        rrca
        ld b,a
        and #E0
        or e
        ld e,a
        ld a,b
        and 3
        or #58
        ld b,d
        ld d,a
        ld a,c
        ld (de),a
        ld a,b                  ; -> first pixel line
        and #18
        or #40
        ld d,a
        ld a,(hl)
        ld (de),a
        inc d
        inc l
        call .low
        pop de
        ret
.low:   DUP 7                   ; the other seven lines
        ld a,(hl)
        ld (de),a
        inc d
        inc l
        EDUP
        ret

; ---------------------------------------------------------------- message display
; Types the message in MSGBUF letter by letter. It stands in the edge of the console: the edge
; is the first line of this row, so the letters are one line lower, and it makes room for the
; whole text. Behind the text (NOTEXT) it goes on, in its own colour.
MSGLEN      EQU 24
NOTEXT      EQU 92              ; its picture in the font is empty
EDGECOL     EQU #45
        ASSERT PANEL == 16
msgTick:
        ld a,(msgPos)
        cp MSGLEN
        ret nc
        or a
        call z,.wipe
        ld b,2
.two:   push bc
        ld hl,msgPos
        ld a,(hl)
        cp MSGLEN
        jr nc,.end
        inc (hl)
        ld e,a
        ld hl,MSGBUF
        ld d,0
        add hl,de
        add a,4                 ; column
        ld e,a
        ld a,(hl)
        ld l,a
        ld bc,#FF00+EDGECOL
        cp NOTEXT
        jr z,.edge
        ld a,(msgCol)
        ld c,a
        ld b,0
.edge:  ld a,b
        inc a
        jr nz,.glyph
        ld l,32                 ; NOTEXT: empty picture (ROM font has a backslash there)
.glyph: ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,h
        add a,high FONT-1
        ld h,a
        ld a,c
        ld d,#5A
        ld (de),a
        ld a,b
        ld d,#50
        ld (de),a
        inc d
        call putChar.low
.end:   pop bc
        djnz .two
        ret
.wipe:  ld a,(MSGBUF)           ; a new message: the old one goes at once, or both would mix.
        cp NOTEXT               ; Nothing new to say: it goes letter by letter
        ret z
        ld hl,#5004             ; first letter
        ld b,MSGLEN
.col:   call .cell
        ld h,#50
        inc l
        djnz .col
        ret
.cell:  ld (hl),#FF
        xor a
        DUP 7
        inc h
        ld (hl),a
        EDUP
        inc h
        inc h
        inc h
        ld (hl),EDGECOL
        ret

; ---------------------------------------------------------------- bar of a gauge
; A = length 0..44, D, E = row, column of the frame
gauge:  srl a
        add a,2
        ld (.len+1),a
        ld c,#44
        ld a,d
        rrca
        rrca
        rrca
        and #E0
        or e
        ld e,a
        ld a,d
        and #18
        or #42                  ; lines 2, 3, 4
        ld h,a
        ld l,e
.len:   ld c,0
        ld b,3
.cell:  ld a,8
        sub c
        ld e,a
        ld d,high MASKL
        ld a,(de)
        cpl
        ld e,a
        ld a,b
        cp 3
        jr nz,.nf
        ld a,e
        and #1F
        or #40
        ld e,a
.nf:    dec a
        jr nz,.nl
        ld a,e
        and #FC
        or #01
        ld e,a
.nl:    ld a,e
        DUP 3
        ld (hl),a
        inc h
        EDUP
        dec h
        dec h
        dec h
        inc l
        ld a,c
        sub 8
        ld c,a
        jp p,.pos
        ld c,0
.pos:   djnz .cell
        ret

; ---------------------------------------------------------------- radar
; Every call looks after one object: its old blip is rubbed out (XOR), the new one drawn.
; BLIPS: per object x, line of the head, line of its foot in the plane, colour (0 = none)
RADX        EQU 127
RADY        EQU 164
radar:  ld a,(radarNo)
        inc a
        and NOBJ-1
        ld (radarNo),a
        ld l,a
        add a,a
        add a,a
        add a,low BLIPS
        ld ixl,a
        ld ixh,high BLIPS
        ld h,0                  ; IY -> object
        DUP 6
        add hl,hl
        EDUP
        ld a,h
        add a,high OBJS
        ld iyh,a
        ld a,l
        ld iyl,a
        ld a,(ix+3)
        or a
        jr z,.new
        ld a,RADGREEN
        call .draw
        ld (ix+3),0
.new:   ld a,(iy+O_TYPE)
        or a
        jr nz,.there
        ld a,(radarNo)          ; number 0 is the station: also when it is far away
        or a
        jr nz,.out
.there:
        ld a,(iy+O_BLIP)
        or a
        jr z,.out
        ld h,high SQ8           ; inside the disc?
        ld l,(iy+O_POS+1)
        ld a,(hl)
        ld l,(iy+O_POS+5)
        add a,(hl)
        cp 27
        jr nc,.out
        ld a,(iy+O_POS+1)       ; x * 13/16
        ld c,a
        sra a
        sra a
        ld b,a
        sra a
        sra a
        add a,c
        sub b
        add a,RADX
        ld (ix+0),a
        ld a,(iy+O_POS+5)       ; z * 3/8
        ld c,a
        sra a
        add a,c
        sra a
        sra a
        neg
        add a,RADY
        ld (ix+2),a
        ld c,a
        ld a,(iy+O_POS+3)       ; height * 1/4, at most 10
        sra a
        sra a
        cp 11
        jr c,.hp
        cp -10
        jr nc,.hp
        rla
        ld a,10
        jr nc,.hp
        ld a,-10
.hp:    neg
        add a,c
        cp 190
        jr c,.hq
        ld a,190
.hq:    ld (ix+1),a
        ld a,(iy+O_BLIP)
        ld (ix+3),a
        call .draw
.out:   ret
.draw:  ; ---- XOR the blip IX, colour A
        ld (.col+1),a
        ld a,(ix+0)
        ld l,a
        and 7
        ld e,a
        ld d,high BITS
        ld a,(de)
        ld c,a                  ; C = pixel
        ld a,l
        rrca
        rrca
        rrca
        and 31
        ld (.cx+1),a
        ld a,(ix+1)             ; ---- the head, two lines of two pixels
        call .addr
        ld a,h                  ; colour of its cell
        rrca
        rrca
        rrca
        and 3
        or #58
        ld d,a
        ld e,l
.col:   ld a,0
        ld (de),a
        ld a,c
        rrca
        jr nc,.w
        xor a                   ; (does not cross into the next cell)
.w:     or c
        ld b,a
        call .xor
        ld a,(ix+1)
        inc a
        call .addr
        call .xor
        ld b,c                  ; ---- the stalk down (or up) to the plane
        ld a,(ix+2)
        ld d,(ix+1)
        cp d
        ret z
        jr c,.up
        sub d
        sub 2
        ret c
        ret z
        ld e,a
        inc d
        inc d
        jr .st
.up:    ld e,a
        ld a,d
        ld d,e
        sub e
        ld e,a
.st:    ld a,d
        call .addr
        call .xor
        inc d
        dec e
        jr nz,.st
        ret
.xor:   ld a,(hl)
        xor b
        ld (hl),a
        ret
.addr:  ld h,a                  ; line A (in the last third) -> HL, column from .cx
        and #38
        add a,a
        add a,a
.cx:    or 0
        ld l,a
        ld a,h
        and 7
        or #50
        ld h,a
        ret
