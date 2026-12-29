; ============================================================================
;  Polygon buffer -> screen (the edges are in edges.asm)
; ============================================================================

; ---------------------------------------------------------------- buffer -> screen
; pbCol, pbRow = screen cell of the buffer's first cell (signed). pbC0, pbW = first
; column in use and their number (including the spare one), pbR0, pbH = the same for the
; rows. The ship's colour goes to .attr+1. Only cells the object
; really touches are written, and they are noted in the list of cells to hide when
; this screen is drawn next time.
    MACRO OR4
        or (hl)
        inc l
        or (hl)
        inc l
        or (hl)
        inc l
        or (hl)
    ENDM
polyBlit:
        ; ---- columns of the box (48K: the one screen is always there)
        ld a,(pbC0)
        add a,high POLYBUF
        ld (.first+1),a
        ld b,a
        ld a,(pbW)
        ld (.wid+1),a
        add a,b
        dec a
        ld (.last+1),a
        ld a,(pbCol)
        sub high POLYBUF
        ld (.kcol+1),a
        ld l,a
        ld de,.fast             ; does it cross the left or right edge of the screen?
        add a,b
        jp m,.edge
        ld c,a
        ld a,(pbW)
        add a,c
        cp 34
        jr c,.inside
.edge:  ld de,.clipx
.inside:
        ld (.sel+1),de
        ; ---- rows above and below the view are only wiped
        ld a,(pbR0)
        ld c,a                  ; C = row in the buffer
        ld a,(pbH)
        ld b,a                  ; B = rows
        ld a,(pbRow)
        add a,c                 ; A = row on the screen
        jp p,.top
        neg
        ld e,a                  ; so many are too high
        cp b
        jr c,.t1
        ld e,b
.t1:    ld a,b
        sub e
        ld b,a
        push bc
        ld b,e
        call .wipe
        ld a,c                  ; (C moved on)
        pop bc
        ld c,a
        xor a
.top:   ld e,a                  ; E = first row on the screen
        ld a,VROWS
        sub e
        jr c,.none
        cp b
        jr nc,.bottom           ; all of the others fit
        ld d,a                  ; D = rows that fit
        push bc
        ld a,c
        add a,d
        ld c,a
        ld a,b
        sub d
        ld b,a
        call .wipe
        pop bc
        ld b,d
.bottom:
        ld a,b
        or a
        jp z,.done
        ld ixh,b                ; IXH = rows to draw
        ld a,e
        and #18
        or high SCR
        ld (.page+1),a          ; page of the row's first line
        ld a,e
        and 7
        ld b,a
        ld a,8
        sub b
        ld iyl,a                ; IYL = rows left in this third of the screen
        ld a,(.kcol+1)          ; (the wiping needed HL)
        ld l,a
        ld a,b
        rrca
        rrca
        rrca
        add a,l
        ld (.off+1),a           ; low byte of the screen address = this + page of the column
        ld a,e
        rrca
        rrca
        rrca
        and 3
        or ATTRHI
        ld hl,(dlist)
        push hl
        exx
        pop hl                  ; HL' -> list of cells to hide
        ld d,a                  ; D' = page of the attributes
        exx
        ld a,c
        add a,a
        add a,a
        add a,a
        ld c,a                  ; C = line in the buffer
        jp .row
.none:  call .wipe
        jp .done

.row:   ; ---- first column with something in it
.wid:   ld b,0
.first: ld h,0
.ls:    ld l,c
        xor a
        OR4
        jr nz,.lf
        inc l
        OR4
        jr nz,.lf
        inc h
        djnz .ls
        jp .empty               ; nothing at all
.lf:    ld d,h
        ; ---- last one. It only closes the last face: its pixels are always blank
.last:  ld h,0
.rs:    ld l,c
        xor a
        OR4
        jr nz,.rf
        inc l
        OR4
        jr nz,.rf
        dec h
        jr .rs
.rf:    ld a,h
        sub d
        ld b,a                  ; D = first column, B = columns to draw
        dec a
        jp z,oneCell            ; perhaps only a lamp
        ld a,b
        cp 19                   ; .fast is unrolled for at most 18 columns;
        jp nc,.clipx            ; a wider row would enter before the loop
.sel:   jp .fast
.fast:  ; ---- the whole row is on the screen: entry points of the unrolled loops, 5 bytes per column
        ld a,b
        ld (.cols+1),a
        add a,a
        add a,a
        add a,b
        ld l,a
        ld a,low .lrend
        sub l
        ld (.jlr+1),a
        ld a,low .rlend
        sub l
        ld (.jrl+1),a
        ld h,d
        ld a,d
.off:   add a,0
        ld e,a
        ld l,c
.page:  ld d,0
        ld bc,4
        xor a
        jp .jlr
        IF (low $) > 256-190    ; the two loops must sit in one page
        ALIGN 256
        ENDIF
.jlr:   jp .lrend
        DUP 17                  ; left to right: 29 T per column
        xor (hl)
        ld (de),a
        ld (hl),b
        inc h
        inc e
        EDUP
.lrend: ld (hl),b
        inc l
        inc d
        ld a,(hl)
        ld (hl),b
.jrl:   jp .rlend
        DUP 17                  ; and back on the next line
        dec h
        dec e
        ld (de),a
        xor (hl)
        ld (hl),b
        EDUP
.rlend: inc l
        inc d
        dec c
        jp nz,.jlr
        ASSERT high .jlr == high .rlend
        ; ---- colours; the cells are noted in the list. One hue for the whole object: the dither
        ; does the shading, so no blocks can be seen
.tail:  ld c,l
        ld a,e
        exx
        ld (hl),d
        inc hl
        ld (hl),a
        inc hl
        ld e,a
.cols:  ld a,0
        ld (hl),a
        inc hl
        add a,a
        cpl
        add a,low fillCells.end+1
        ld (.aj+1),a
.attr:  ld a,0
.aj:    call fillCells
        exx
.adv:   ld hl,.off+1
        ld a,(hl)
        add a,32
        ld (hl),a
        dec iyl
        jr z,.third
.adv2:  dec ixh
        jp nz,.row
        exx
        ld (dlist),hl
        exx
.done:  ret
.empty: ld a,c
        add a,8
        ld c,a
        jr .adv
.third: ld iyl,8
        ld hl,.page+1
        ld a,(hl)
        add a,8
        ld (hl),a
        exx
        inc d
        exx
        jp .adv2

        ; ---- the object crosses the left or right edge
.clipx:
.kcol:  ld a,0
        add a,d                 ; first column on the screen
        ld l,a
        ld e,0                  ; E = hidden columns on the left
        bit 7,a
        jr z,.k1
        neg
        ld e,a
        cp b
        jr nc,.hide
        ld l,0
.k1:    ld a,l
        cp 32
        jr nc,.hide
        ld a,b                  ; columns left over
        sub e
        ld h,a
        ld a,32
        sub l                   ; room on the screen
        cp h
        jr c,.k2
        jr .k3                  ; fits, but .fast cannot take a wide row
.k2:    ld h,a
.k3:    ld a,h                  ; H = visible columns
        ld (.kv+1),a
        ld (.cols+1),a
        ld a,e
        ld (.kl+1),a
        add a,h
        ld h,a
        ld a,b
        inc a
        sub h
        ld (.kr+1),a            ; columns to clear on the right (at least the last one)
        ld a,(.off+1)
        add a,d
        add a,e
        ld (.ke+1),a
        ld a,d
        ld (.kh+1),a
        ld a,(.page+1)
        ld d,a
        ld l,c
        ld a,8
        ld (.kc+1),a
.kline:
.kh:    ld h,0
.ke:    ld e,0
        ld c,0
.kl:    ld a,0
        or a
        jr z,.kv
        ld b,a
.kl1:   ld a,c
        xor (hl)
        ld c,a
        ld (hl),0
        inc h
        djnz .kl1
.kv:    ld b,0
        ld a,c
.kv1:   xor (hl)
        ld (de),a
        ld (hl),0
        inc h
        inc e
        djnz .kv1
.kr:    ld b,0
.kr1:   ld (hl),0
        inc h
        djnz .kr1
        inc l
        inc d
.kc:    ld a,0
        dec a
        ld (.kc+1),a
        jr nz,.kline
        ld a,(.ke+1)
        ld e,a
        jp .tail
        ; ---- not visible: empty columns D .. D+B from line C on
.hide:  ld h,d
        inc b
        xor a
.h1:    ld l,c
        DUP 7
        ld (hl),a
        inc l
        EDUP
        ld (hl),a
        inc h
        djnz .h1
        jp .empty
        ; ---- B rows from row C on are outside of the view: empty the whole width of the box
.wipe:  ld a,b
        or a
        ret z
.w1:    push bc
        ld a,c
        add a,a
        add a,a
        add a,a
        ld c,a
        ld a,(.first+1)
        ld h,a
        ld a,(.wid+1)
        ld b,a
        xor a
.w2:    ld l,c
        DUP 7
        ld (hl),a
        inc l
        EDUP
        ld (hl),a
        inc h
        djnz .w2
        pop bc
        inc c
        djnz .w1
        ret

; ---------------------------------------------------------------- hiding the old picture
; Nothing is ever cleared: all cells that were drawn last time just turn black on black.
; Whoever draws there next overwrites all eight lines, and a star cleans the one cell
; it lands on. List: attribute page, low byte, number of cells; ends with page 0.
hideOld:
        ld hl,(dlist)           ; the new list starts here as well (set by keepSky)
.run:   ld a,(hl)
        inc hl
        or a
        ret z
        ld d,a
        ld e,(hl)
        inc hl
        ld a,low fillCells.end
        sub (hl)
        sub (hl)
        inc hl
        ld (.j+1),a
        ld a,DIRTY
.j:     call fillCells
        jp .run


endList:
        ld hl,(dlist)
        ld (hl),0
        ret
