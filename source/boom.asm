; ============================================================================
;  Explosions (bank 6): a round fire, from which puffs burst out and fly away as
;  embers. White at first, then yellow, then red
; ============================================================================
BOOMFIRE    EQU 24              ; (a smaller one would be a square of 3 x 3 cells)
; IY = explosion -> list of its puffs for drawBalls, block of the fire for drawSky.
; Carry: too small for a fire, only puffs
prepBoom:
        call fireColour
        LITON
        ; ---- where it is
        ld ix,boomSO
        ld l,(iy+O_SX+1)
        ld h,(iy+O_SX+2)
        ld de,128
        add hl,de
        ld (ix+SO_CX),l
        ld (ix+SO_CX+1),h
        call .cell
        ld (pbCol),a
        ld a,c
        ld (.cx+1),a
        ld l,(iy+O_SY+1)
        ld h,(iy+O_SY+2)
        ld de,VLINES/2
        add hl,de
        ld (ix+SO_CY),l
        ld (ix+SO_CY+1),h
        call .cell
        ld (pbRow),a
        ld a,c
        ld (.cy+1),a
        ; ---- six puffs around a fire, or five without one
        ld a,(iy+O_WAY)
        ld (puffWay+1),a
        ld a,(iy+O_SCALE)
        ld b,5
        cp BOOMFIRE
        jr c,.few
        ld b,4                  ; (the large ones cost most)
        bit 5,(iy+O_AGE)
        jr z,.few
        ld b,6
.few:   ld c,a
        ld a,(hostCnt)          ; while others attack we do not look that closely
        or a
        jr z,.all
        dec b
.all:   ld a,c
        srl a
        add a,2
        cp 9
        jr c,.rad
        ld a,8
.rad:   ld c,a                  ; they burn down
        ld a,(iy+O_AGE)
        sub 20
        jr c,.young
        rrca
        rrca
        rrca
        and 7
        neg
        add a,c
        cp 2
        jp p,.old
        ld a,2
.old:   ld c,a
.young: ld a,c
        ld (.r+1),a
        ld ix,SPRLIST
        ld hl,puffDir
.n:     push bc
        ld (ix+0),BK_SHINE
        ld a,(hl)
        inc hl
        push hl
        call puffWay
        ld a,l
.cx:    add a,0
        ld (ix+1),a
        pop hl
        ld a,(hl)
        inc hl
        push hl
        call puffWay
        ld a,l
.cy:    add a,0
        ld (ix+2),a
        pop hl
.r:     ld a,0
        sub (hl)
        inc hl
        ld (ix+3),a
        ld bc,4
        add ix,bc
        pop bc
        djnz .n
        ld (ix+0),255
        ; ---- the fire: 3/4 of the size
        ld a,(iy+O_SCALE)
        cp BOOMFIRE
        ret c
        ld c,a
        srl c
        srl c
        sub c
        ld ix,boomSO
        ld (ix+SO_R),a
        ld (ix+SO_FLAGS),3      ; an exact edge; the large ones fade out in dither anyway
        cp 21
        jr c,.edge
        ld (ix+SO_FLAGS),0
.edge:
        add a,low fireStep-15
        ld l,a
        ld h,high fireStep
        jr nc,.fs
        inc h
.fs:    ld l,(hl)
        ld h,0
        DUP 5
        add hl,hl
        EDUP
        ld (ix+SO_DUX),l
        ld (ix+SO_DUX+1),h
        ld a,(polyBlit.attr+1)  ; its colour in the lookup table
        ld hl,fireCol
        cp (hl)
        ret z
        ld (hl),a
        ld hl,LUT_GLOW+#178
        ld b,15*8
.fill:  ld (hl),a
        inc l
        djnz .fill
        or a
        ret
.cell:  ld a,l                  ; pixel HL -> cell A for the corner of the buffer, C = place in there
        and 7
        add a,56
        ld c,a
        DUP 5
        add hl,hl
        EDUP
        ld a,h
        sub 7
        ret
; the white-hot middle of the sun, a glow like the puffs. It is drawn before all ships (litSet = 0),
; so it only colours cells that the sun fills completely, and its edge never shows a cell
SUNC        EQU 8               ; radius
prepSun:
        ld hl,(SB_SUN+SO_CX)
        call prepBoom.cell
        ld (pbCol),a
        ld a,c
        ld (SPRLIST+1),a
        ld hl,(SB_SUN+SO_CY)
        call prepBoom.cell
        ld (pbRow),a
        ld a,c
        ld (SPRLIST+2),a
        ld a,BK_SHINE
        ld (SPRLIST),a
        ld a,SUNC
        ld (SPRLIST+3),a
        ld a,255
        ld (SPRLIST+4),a
        ld a,(LUT_GLOW+#100+14*8)
        and #47
        ld (polyBlit.attr+1),a
        ret
puffWay:
        ld c,0                  ; L = A * way / 32
        MUL16
        ex de,hl
        or a
        sbc hl,de
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld l,h
        ret
; direction (32 = as far as the way), how much smaller than the largest
puffDir: DB -5,-6,0, 25,8,1, -10,26,0, 8,-28,0, -27,-4,1, 31,-19,1, 19,29,2
fireStep:                       ; step in the map for one cell / 32, radius 15..30
r_=15
        DUP 16
        DB (1664+r_/2)/r_
r_=r_+1
        EDUP
