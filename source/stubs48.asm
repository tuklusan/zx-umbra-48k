; ============================================================================
;  48K stubs: beeper sound, title ship, generated art placeholders
; ============================================================================
; ISR tick: short beeper bursts for sfxReq, song ignored (no AY on a 48K).
; Must preserve IX/IY/shadow set; ISR already saved AF/BC/DE/HL.
musicTick:
        ld a,(sfxReq)
        or a
        ret z
        dec a
        ld (sfxReq),a
        ; click: toggle speaker bit, keep border from (border)
        ld a,(border)
        xor #10
        out (#FE),a
        ld a,(border)
        out (#FE),a
        ret

; title parade cut: no ship parade on 48K
showShip:
        ret


SHOWNEXT    EQU 240

; ---------------------------------------------------------------- generated cockpit
; Panel rows 16-23: message row, gauges left/right, radar centre cols 9-22.
drawCockpit:
        call clearPanel
        ; attrs: message row cyan, radar green, rest cyan on black
        ld hl,#5A00
        ld b,32
.a1:    ld (hl),#45
        inc hl
        djnz .a1
        ld hl,#5A20+9
        ld de,32-14
        ld b,7
.a2:    push bc
        ld b,14
.a3:    ld (hl),#04
        inc hl
        djnz .a3
        add hl,de
        pop bc
        djnz .a2
        ; labels (3 letters fit the label cells; full names in README)
        ld hl,.labels
.lab:   ld a,(hl)
        or a
        jr z,.frames
        inc hl
        ld d,a
        ld a,(hl)
        inc hl
        ld e,a
        ld c,#45
        push hl
        call print
        pop hl
        jr .lab
.frames:
        ; gauge frames: rows 17-20 cols 3-8 and row 17 cols 26-31
        ld de,#1103
        call .gframe
        ld de,#1203
        call .gframe
        ld de,#1303
        call .gframe
        ld de,#1403
        call .gframe
        ld de,#111A
        call .gframe
        ; radar frame + cross + centre mark
        ld hl,#5029
        ld b,14
.r1:    ld (hl),#FF
        inc hl
        djnz .r1
        ld hl,#57E9
        ld b,14
.r2:    ld (hl),#FF
        inc hl
        djnz .r2
        ret
.gframe:                        ; DE = row, col of gauge bar area (6 cells)
        push de
        ld a,d
        add a,a
        add a,a
        add a,a
        ld d,a                  ; pixel line
        ld a,e
        add a,a
        add a,a
        add a,a
        ld e,a                  ; pixel x
        push de
        ld b,48
        call .hline
        pop de
        ld a,d
        add a,6
        ld d,a
        ld b,48
        call .hline
        pop de
        ret
.hline:                         ; D = line, E = x, B = length
        push bc
        push de
        call plotPix
        pop de
        pop bc
        inc e
        djnz .hline
        ret
.labels:
        DB 17,0,"SHD",0, 18,0,"HUL",0, 19,0,"HOT",0, 20,0,"FUE",0
        DB 21,0,"RNG",0, 17,23,"SPD",0, 18,23,"RKT",0, 19,23,"CSH",0
        DB 20,23,"KIL",0, 21,23,"CRG",0, 22,23,"JMP",0, 0

; plot one pixel: D = line 0..191, E = x 0..255. Preserves BC, DE.
plotPix:
        push bc
        push de
        ld a,d
        and #C0
        rrca
        rrca
        rrca
        or #40
        ld h,a
        ld a,d
        and 7
        or h
        ld h,a
        ld a,d
        and #38
        add a,a
        add a,a
        ld l,a
        ld a,e
        rrca
        rrca
        rrca
        and 31
        or l
        ld l,a
        ld a,e
        and 7
        ld b,a
        ld a,128
        jr z,.bit
.sh:    rrca
        djnz .sh
.bit:   or (hl)
        ld (hl),a
        pop de
        pop bc
        ret

; ---------------------------------------------------------------- generated logo
; UMBRA in ROM-font capitals scaled 4x, panel rows 17-20.
drawLogo:
        ld hl,.word
        ld de,#1104
.ch:    ld a,(hl)
        or a
        ret z
        inc hl
        push hl
        push de
        call .big
        pop de
        pop hl
        ld a,e
        add a,5
        ld e,a
        jr .ch
.word:  DB "UMBRA",0
.big:                           ; A = char, DE = row, col (top left, 4x4 cells)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,h
        add a,high FONT-1
        ld h,a                  ; HL -> glyph
        ld a,d
        add a,a
        add a,a
        add a,a
        ld d,a                  ; top pixel line
        ld a,e
        add a,a
        add a,a
        add a,a
        ld e,a                  ; left pixel x
        ld b,8                  ; glyph rows
.row:   push bc
        push de
        ld a,(hl)
        inc hl
        push hl
        ld (.bits+1),a
        ld c,8                  ; glyph cols
.col:   push bc
        push de
.bits:  ld a,0
        rlca
        ld (.bits+1),a
        jr nc,.skip
        ld b,4                  ; 4x4 block
.by:    push bc
        push de
        ld b,4
.bx:    push bc
        push de
        call plotPix
        pop de
        inc e
        pop bc
        djnz .bx
        pop de
        inc d
        pop bc
        djnz .by
.skip:  pop de
        pop bc
        ld a,e
        add a,4
        ld e,a
        dec c
        jr nz,.col
        pop hl
        pop de
        ld a,d
        add a,4
        ld d,a
        pop bc
        djnz .row
        ret
