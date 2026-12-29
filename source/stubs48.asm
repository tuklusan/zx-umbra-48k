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
        ; gauge colours like the original: shield cyan, hull green, heat red,
        ; fuel yellow, speed green (attr low byte, colour)
        ld hl,.gcols
        ld b,5
.gc:    ld e,(hl)
        inc hl
        ld a,(hl)
        inc hl
        ld d,#5A
        push bc
        push hl
        ld b,3
.gd:    ld (de),a
        inc e
        djnz .gd
        pop hl
        pop bc
        djnz .gc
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
        call print              ; HL ends on the string's 0
        inc hl
        jr .lab
.frames:
        ; gauge frames: top/bottom lines of rows 17-20 cols 3-8, row 17 cols 26-31
        ld hl,.ftab
        ld b,10
.fr:    ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push hl
        push bc
        ld b,3
        ld a,#FF
.fw:    ld (de),a
        inc e
        djnz .fw
        pop bc
        pop hl
        djnz .fr
        ; radar ellipse (centre 127,164, radii 55x24), like the original.
        ; Blips XOR over it and XOR back, so the outline survives.
        ld b,0                  ; angle; SINE is 63*sin, x=127+cos*6/8, y=164+sin*3/8
.el:    ld h,high SINE
        ld a,b
        add a,64
        ld l,a
        ld a,(hl)
        ld c,a
        sra a
        sra a
        ld e,a
        ld a,c
        sub e
        add a,127
        ld e,a
        ld h,high SINE
        ld l,b
        ld a,(hl)
        ld c,a
        sra a
        sra a
        ld d,a
        ld a,c
        sub d
        sra a
        add a,164
        ld d,a
        call plotPix
        ld a,b
        add a,2
        ld b,a
        jr nz,.el
        ret
.gcols: DB #26,#45,#46,#44,#66,#42,#86,#46,#3D,#44
.ftab:  DW #5026,#5626,#5046,#5646,#5066,#5666,#5086,#5686,#503D,#563D
.labels:
        DB 17,0,"SHIELD",0, 18,0,"HULL",0, 19,0,"HEAT",0, 20,0,"FUEL",0
        DB 21,0,"RANGE",0, 17,22,"SPEED",0, 18,22,"ROCKET",0, 19,22,"CASH",0
        DB 20,22,"KILLS",0, 21,22,"CARGO",0, 22,22,"JUMP",0, 0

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
