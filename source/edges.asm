; ============================================================================
;  EOR-dither edges (bank 0)
;
;  A solid, lit object is drawn without sorting and without filling a single
;  face: every edge between two faces drops the XOR of their two dither
;  patterns into a small buffer, once, at its x position on every line. One
;  running XOR over the line (polyBlit) then turns all of them into filled,
;  shaded faces. Faces turned away count as pattern 0.
;
;  The one-pixel outline is almost free: the same store also flips the pixel at
;  the edge itself, and because the second store repeats it, the flip cancels
;  out again in the next byte. On a silhouette it is made on the empty side, so
;  the ship gets a solid bright contour; between two faces it inverts the dither,
;  which gives a bright seam on dark faces and a dark one on bright faces.
;
;  The buffer is stored by columns (page = column, low byte = line), so the
;  column of an edge is simply the high byte of its position.
;  Safe with interrupts on.
; ============================================================================

; FTAB page: 0..47 patterns of the faces (left nibble = even lines, right nibble = odd
; lines, both repeated twice across a byte; 0 = not visible), 128.. y and 192.. x of
; the vertices in the buffer
FT_Y        EQU 128
FT_X        EQU 192

    MACRO EXPOS                 ; H = column page, A = mask from the edge to the right
        exx
        ld c,l
        ld a,h
        exx
        ld h,a
        exx
        ld a,c                  ; mask = #FF >> (pixel in cell), 8-byte table
        rrca
        rrca
        rrca
        and 7
        add a,low fmaskTab
        ld c,a
        ld b,high fmaskTab
        ld a,(bc)
        add hl,de
        exx
    ENDM

    MACRO EDGEPUT pat           ; 48 T: A = left byte, the rest of the pattern goes right of it
        ld e,a
        xor (hl)
        ld (hl),a
        inc h
        ld a,e
        xor pat
        xor (hl)
        ld (hl),a
        inc l
    ENDM
    MACRO LINEXOR pat           ; 118 T: pixel right of the edge inverted
        EXPOS
        ld e,a
        srl a
        xor pat
        cpl
        and e
        EDGEPUT pat
    ENDM
    MACRO LINEOR pat            ; 118 T: left side empty, first pixel always set
        EXPOS
        ld e,a
        srl a
        cpl
        or pat
        and e
        EDGEPUT pat
    ENDM
    MACRO STEPF pat             ; 146 T: close this line with the pattern, open the next one with 255
        EXPOS
        ld e,a
        and pat
        xor (hl)
        ld (hl),a
        inc h
        ld a,e
        cpl
        and pat
        xor (hl)
        ld (hl),a
        inc l
        ld a,e
        cpl
        xor (hl)
        ld (hl),a
        dec h
        ld a,e
        xor (hl)
        ld (hl),a
    ENDM
    MACRO STEPG pat             ; 146 T: close this line with 255, open the next one with the pattern
        EXPOS
        ld e,a
        xor (hl)
        ld (hl),a
        inc h
        ld a,e
        cpl
        xor (hl)
        ld (hl),a
        inc l
        ld a,e
        cpl
        and pat
        xor (hl)
        ld (hl),a
        dec h
        ld a,e
        and pat
        xor (hl)
        ld (hl),a
    ENDM
; HL -> list of (face A, face B, FT_Y+vertex P, FT_Y+vertex Q), ends with 255. P to Q is
; the direction in which the outline of face A runs (clockwise when A is visible).
; C = pattern, IXH = parity of last line -> B = pattern of the line before last,
; C = pattern of the last line. Even lines repeat the high nibble, odd the low.
expandPat:
        ld a,c
        and #F0
        ld b,a
        ld a,c
        rrca
        rrca
        rrca
        rrca
        and #0F
        or b
        ld b,a                  ; even expansion
        ld a,c
        and #0F
        ld c,a
        add a,a
        add a,a
        add a,a
        add a,a
        or c
        ld c,a                  ; odd expansion
        ld a,ixh
        or a
        ret nz                  ; last line odd: B = even (before), C = odd (last)
        ld a,b                  ; last line even: swap
        ld b,c
        ld c,a
        ret
drawEdges:
        ld a,(hl)               ; an empty list?
        inc a
        ret z
.next:  ld d,high FTAB
.nx2:   ld e,(hl)
        inc hl
        ld a,(de)
        ld b,a                  ; B = pattern of face A
        ld e,(hl)
        inc hl
        ld a,(de)
        ld c,a                  ; C = pattern of face B
        or b
        jp z,.skip
        ld a,(hl)
        inc hl
        ld e,(hl)
        inc hl
        push hl
        ld h,d
        ld l,a                  ; HL -> y of P, DE -> y of Q
        ld a,(de)
        sub (hl)
        jp z,.flat
        jr c,.up
        ex af,af'               ; A' = number of lines
        ld a,b                  ; B = pattern left of the edge, C = XOR of both
        xor c
        ld c,a
        jp .dir
.skip:  inc hl
        inc hl
        ld a,(hl)
        inc a
        jp nz,.nx2
        ret
.up:    neg
        ex de,hl
        ex af,af'
        ld a,b
        ld b,c
        xor c
        ld c,a
.dir:   ; ---- HL -> upper vertex, DE -> lower one
        ld a,(de)
        rra
        ld a,0
        adc a,0                 ; parity of the last line: which pattern ends it
        ld ixh,a
        ld a,(hl)
        ld ixl,a                ; IXL = first line
        set 6,l
        set 6,e
        ld a,(de)
        ld e,(hl)               ; E = x of the upper vertex
        sub e
        add a,64
        jp m,.far               ; more than 64 pixels across
        or 128
        ld l,a
        ex af,af'
        ld d,a                  ; D = number of lines
        cp 17
        jp nc,.long
        add a,high SLOPES       ; step in 1/32 pixels per line from the table
        ld h,a
        ld a,(hl)
.step:  ld h,a
        add a,64
        jp m,.wide              ; two pixels per line or more: the outline needs runs
        ; ---- steep edge: position and step
        ld a,e
        exx
        rrca
        rrca
        rrca
        ld l,a
        and #1F
        add a,high POLYBUF
        ld h,a
        ld a,l
        and #E0
        or #10
        ld l,a                  ; HL' = position: page of the column, x fraction
        exx
        ld a,h
        exx
        ld e,a
        rla
        sbc a,a
        ld d,a                  ; DE' = step
        exx
        ; ---- kernel: the outline goes to the empty side
        ld a,b
        or a
        ld (.or+1),a            ; 0 = linesOr, else linesXor
        call expandPat          ; patterns of the two kinds of lines
        ld a,ixl
        ld l,a
.kernel:
        ld a,d
        rra
        jp c,.odd
.or:    ld a,0
        or a
        jp z,.evenOr
.evenX: LINEXOR b
        dec d
        jp z,.passEnd
        LINEXOR c
        dec d
        jp nz,.evenX
        jp .passEnd
.odd:   ld a,(.or+1)
        or a
        jp z,.oddOr
.oddX:  LINEXOR c
        dec d
        jp z,.passEnd
        LINEXOR b
        dec d
        jp nz,.oddX
        jp .passEnd
.evenOr: LINEOR b
        dec d
        jp z,.passEnd
        LINEOR c
        dec d
        jp nz,.evenOr
        jp .passEnd
.oddOr: LINEOR c
        dec d
        jp z,.passEnd
        LINEOR b
        dec d
        jp nz,.oddOr
.passEnd:
        ld a,(edgeLeft)
        or a
        jr z,.back
        cp 33
        jr c,.lastPass
        sub 32
        ld (edgeLeft),a
        ld d,32
        jp .kernel
.lastPass:
        ld d,a
        xor a
        ld (edgeLeft),a
        jp .kernel
.back:  pop hl
        ld a,(hl)
        inc a
        jp nz,.next
        ret

        ; ---- everything the table does not cover
.far:   sub 64                  ; more than 64 pixels across. A = dx
        ld h,a
        ex af,af'
        ld d,a                  ; D = lines
        cp 17
        ld a,h
        jp c,.big1
        sra a                   ; many lines: twice the step for half the way
        call .recip
        ld l,a
        rla
        sbc a,a
        ld h,a
        add hl,hl
        or a
        ld a,l
        jr z,.fp
        cp 192
        jr nc,.long2
        jp .wgo
.fp:    cp 64
        jr c,.long2
        jp .wgo
        ; ---- step = dx * (n / lines), with n so that the products stay exact
.recip: ex af,af'
        ld l,d
        ld h,high RCPT
        ld a,(hl)
        exx
        ld c,a
        ex af,af'
        MUL16
        ex de,hl
        or a
        sbc hl,de
        add hl,hl
        add hl,hl
        exx
        ld a,d
        exx
        cp 65
        jr nc,.rd
        add hl,hl
        cp 33
        jr nc,.rd
        add hl,hl
.rd:    ld a,l
        rla
        ld a,h
        adc a,0
        exx
        ret
.long:  ld a,l                  ; more than 16 lines
        sub 192
        call .recip
.long2: ld h,a
        add a,64
        jp m,.wide
        ld a,d
        cp 33
        ld a,h
        jp c,.step
        ; more than 32 lines: the kernel runs in passes of 32
        ld a,d
        sub 32
        ld (edgeLeft),a
        ld d,32
        ld a,h
        jp .step

        ; ---- flat edge: at every line the outline covers the run from x(i) to x(i+1).
        ; One end of the run gets a full pattern, the other one the inverted XOR.
.wide:  ld a,h                  ; from the table
        cp #80
        jr z,.big
        ld l,a
        rla
        sbc a,a
        ld h,a
        jr .wgo
        ; ---- four pixels per line or more: halve dx until the table can do it, then double
        ; the result as often. L = 192 + dx
.big:   ld a,l
        sub 192
.big1:  ex af,af'
        ld a,d
        add a,high SLOPES
        ld h,a
        ex af,af'
        push de
        push bc
        ld bc,0                 ; B = how often, C = bits lost
.half:  inc b
        sra a
        rl c
        ld e,a
        add a,192
        ld l,a
        ld a,(hl)
        cp #80
        ld a,e
        jr z,.half
        ld a,(hl)
        ld l,193
        ld e,(hl)               ; step for one pixel
        ld d,0
        ld l,a
        rla
        sbc a,a
        ld h,a
.dbl:   add hl,hl
        srl c
        jr nc,.nb
        add hl,de
.nb:    djnz .dbl
        pop bc
        pop de
.wgo:   ; HL = step, D = lines, E = x, B = left pattern, C = XOR
        ld a,h
        ex af,af'               ; sign of the step
        ld a,e
        push hl
        exx
        pop de
        rrca
        rrca
        rrca
        ld l,a
        and #1F
        add a,high POLYBUF
        ld h,a
        ld a,l
        and #E0
        or #10
        ld l,a
        ld c,l                  ; first position: C' = fraction, A = mask
        ld a,(bc)
        exx
        ld e,a                  ; E = mask of the first position
        ld a,b                  ; left side empty and running right, or neither:
        sub 1                   ; the full pattern opens the run
        sbc a,a
        ld b,a
        ex af,af'
        xor b
        add a,a
        ld a,c
        cpl                     ; inverted XOR pattern
        jr nc,.kindG

        ; --- F: open with 255, close with the inverted pattern
        ld c,a
        call expandPat          ; C = last line, B = the one before
        exx
        ld a,h
        add hl,de
        exx
        ld h,a
        ld a,ixl
        ld l,a
        ld a,e
        xor (hl)
        ld (hl),a
        inc h
        ld a,e
        cpl
        xor (hl)
        ld (hl),a
        dec d
        jp nz,stepsF
.fend:  ; --- last line closes with C
        EXPOS
        ld e,a
        and c
        xor (hl)
        ld (hl),a
        inc h
        ld a,e
        cpl
        and c
        xor (hl)
        ld (hl),a
        jp .back

        ; --- G: open with the inverted pattern, close with 255
.kindG: ld c,a
        call expandPat          ; C = last line, B = the one before
        exx
        ld a,h
        add hl,de
        exx
        ld h,a
        ld a,ixl
        ld l,a
        ld a,d                  ; pattern of the first line: C when the count is odd
        rra
        ld a,c
        jr c,.g1
        ld a,b
.g1:    ld ixh,a
        and e
        xor (hl)
        ld (hl),a
        inc h
        ld a,e
        cpl
        and ixh
        xor (hl)
        ld (hl),a
        dec d
        jp nz,stepsG
.gend:  EXPOS
        ld e,a
        xor (hl)
        ld (hl),a
        inc h
        ld a,e
        cpl
        xor (hl)
        ld (hl),a
        jp .back

        ; ---- level edge: one line, inverted from one vertex to the other
.flat:  ld a,(hl)
        ld (.fy+1),a
        set 6,l
        set 6,e
        ld a,(de)
        ld c,a
        ld a,(hl)
        cp c
        jp z,.back
        call .fdot
        ld a,c
        call .fdot
        jp .back
.fdot:  rrca
        rrca
        rrca
        ld e,a
        and #1F
        add a,high POLYBUF
        ld h,a
        ld a,e
        rrca
        rrca
        rrca
        and 7
        add a,low fmaskTab
        ld e,a
        ld d,high fmaskTab
        ld a,(de)
        ld e,a
.fy:    ld l,0
        xor (hl)
        ld (hl),a
        inc h
        ld a,e
        cpl
        xor (hl)
        ld (hl),a
        ret

edgeLeft: DB 0

; D steps, the last one uses pattern B (F) or C (G)
stepsF: bit 0,d
        jr z,.even
        STEPF b
        dec d
        jp z,drawEdges.fend
.even:  srl d
.l:     STEPF c
        STEPF b
        dec d
        jp nz,.l
        jp drawEdges.fend
stepsG: bit 0,d
        jr z,.even
        STEPG c
        dec d
        jp z,drawEdges.gend
.even:  srl d
.l:     STEPG b
        STEPG c
        dec d
        jp nz,.l
        jp drawEdges.gend

; ---------------------------------------------------------------- single lit pixels
; HL -> list of (face, lamp, FT_Y+point), ends with 255. A dot flips its pixel, so it is
; seen on bright and on dark faces.
drawDots:
        ld d,high FTAB
.next:  ld e,(hl)
        ld a,e
        inc a
        ret z
        inc hl
        ld a,(de)
        ld e,(hl)
        inc hl
        ld c,(hl)
        inc hl
        or a                    ; its face is turned away
        jr z,.next
        ld a,(de)
        or a                    ; the lamp is off
        jr z,.next
        push hl
        ld e,c
        ld a,(de)
        ld l,a                  ; line
        set 6,e
        ld a,(de)
        ld c,a
        rrca
        rrca
        rrca
        and #1F
        add a,high POLYBUF
        ld h,a
        ld a,c
        and 7
        ld c,a
        ld b,high BITS
        ld a,(bc)
        ld c,a
        xor (hl)
        ld (hl),a
        inc h
        ld a,c
        xor (hl)
        ld (hl),a
        pop hl
        jr .next
