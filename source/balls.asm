; ============================================================================
;  Balls and glows, 48K version
;
;  They go straight onto the screen at #4000 (colours at #5800), over the polygons
;  of their ship.  Nothing is paged: the single screen is always there, so sprBase
;  and dispbit are not read here any more.
;
;  The pictures are stored once, unshifted (data/sprites.inc, at BALLART).  On
;  every draw the picture is shifted into BALLSCR, column by column like the
;  stored pictures of the 128K game, and the mask is rebuilt there from the disc
;  rule dx*dx + dy*dy <= r*r + k (k in ballTab).  A glow goes in the first part
;  of BALLSCR with an #FF mask behind it, so one column loop draws both.
;  Big balls still move by two pixels, as before: the shift is
;  rounded down to even for solid radii from 6 and glow radii from 4.
;  Stamp marks get their mask bytes computed from the run instead of a table.
;
;  drawBalls and shipOut clobber AF, BC, DE, HL, the alternate registers and IYL,
;  and leave IX on the 255 at the end of the list.  IYH and the stack are kept.
; ============================================================================
; list of this ship (SPRLIST): kind, x, y in the buffer, radius; for marks: kind, left column,
; first line, lines and one run per line (first pixel * 8 + last pixel, 63 = empty); 255 = end
BK_TANK     EQU 0
BK_BONE     EQU 1               ; brighter
BK_SHINE    EQU 3               ; glow: only adds light
BK_HOLE     EQU 4               ; black mark
BK_SPOT     EQU 5               ; bright mark
BK_SKULL    EQU 8               ; (in the models only: marks.asm)
BK_EYE      EQU 9
BK_HUB      EQU 10

; A = colour of a ship or a fire: polyBlit and the balls draw in it, and glows in front of it know it
    MACRO LITON
        ld (polyBlit.attr+1),a
        and 7
        ld l,a
        ld h,high BITS
        ld a,(litSet)
        or (hl)
        ld (litSet),a
    ENDM
    MACRO NEXTROW
        ld a,l
        add a,32
        ld l,a
        jr c,$+6                ; into the next third: H is right already
        ld a,h
        sub 8
        ld h,a
    ENDM

shipOut:
        call polyBlit
drawBalls:
        ld ix,SPRLIST
        ld a,(ix+0)
        inc a
        ret z
.next:  ld a,(ix+0)
        cp BK_HOLE
        jr nc,.mark
        call ball
        ld a,4
        jr .adv
.mark:  inc a
        ret z
        call stamp
        ld a,(ix+3)
        add a,4
.adv:   ld c,a
        ld b,0
        add ix,bc
        jr .next

; IX -> ball.  The picture is expanded into BALLSCR first, then drawn like the
; stored pictures were: BC -> mask, DE -> picture, column by column.
ball:   ld a,(ix+3)             ; radius, at most 12: the 16 picture was cut for
        cp 13                   ; 48K, and a radius-16 ball expands to 5x33 bytes,
        jr c,.req               ; overrunning the 100-byte halves of BALLSCR into
        ld a,12                 ; the exp* variables and the stack
.req:   ld e,a
        ld hl,ballSize
        ld d,0
        add hl,de
        ld e,(hl)               ; way into ballTab (bone only to radius 12)
        ld a,(ix+0)
        cp BK_SHINE
        jr z,.glow
        xor a
        jr .glowSet
.glow:  ld a,e                  ; glows stop at radius 8
        cp 30
        jr c,.cap
        ld e,25
.cap:   ld a,2                  ; expGlow is 0 or 2, for the shift threshold
.glowSet:
        ld (expGlow),a
        ld hl,ballTab           ; radius, k, columns and way into the kind
        ld d,0
        add hl,de
        ld de,expR
        ld bc,5
        ldir
        ld a,(expR)
        add a,a
        inc a
        ld (expN),a             ; lines
        ld (.st2+1),a           ; (cornerSet reads it there)
        ld a,(ix+1)
        ld hl,expR
        sub (hl)
        ld (expFirst),a         ; first pixel in the buffer, signed
        and 7
        ld e,a                  ; position inside a cell
        ld a,6                  ; big ones move by two pixels: solid from
        ld hl,expGlow           ; radius 6, glows from radius 4
        sub (hl)
        ld c,a
        ld a,(expR)
        cp c
        ld a,e
        jr c,.shift
        and 6
.shift: ld (expShift),a
        ld hl,expN              ; columns that it touches there
        add a,(hl)
        add a,7
        rrca
        rrca
        rrca
        and 7
        ld (expCols),a
        ld a,(expWc)            ; one column more than the picture is past it
        ld hl,expCols
        cp (hl)
        ld a,#FF
        jr z,.lastMask
        xor a
.lastMask:
        ld (expLastMask),a
        ld hl,shiftChain        ; entered so the byte pair shifts by 8-expShift
        ld a,(expShift)
        add a,l
        ld l,a
        jr nc,.chain
        inc h
.chain: ld (expand.shiftJp+1),hl
        ld hl,ballBases         ; the unshifted picture of this kind and size
        ld a,(ix+0)
        add a,a
        ld e,a
        ld d,0
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld hl,(expOfs)
        add hl,de
        call expand
        ld hl,BALLSCR
        push hl                 ; -> mask (or glow)
        ld a,(expR)
        ld b,a                  ; B = radius
        ld a,(expN)
        ld e,a                  ; E = lines
        ld a,(expFirst)
        ld d,a
        ld a,(expCols)
        ld c,a                  ; C = columns
        ld a,d
        sra a
        sra a
        sra a
        ld hl,pbCol
        add a,(hl)
        ld d,a                  ; D = first column, signed
        jr .clip
.none:  pop hl
        ret
.clip:  ld a,(ix+2)
        sub b
        ld l,a
        rla
        sbc a,a
        ld h,a
        ld a,(pbRow)
        add a,a
        add a,a
        add a,a
        push de
        ld e,a
        rla
        sbc a,a
        ld d,a
        add hl,de
        pop de
        ld b,0                  ; B = lines above the view
        ld a,h
        rla
        jr nc,.top
        xor a
        sub l
        cp e
        jr nc,.none
        ld b,a
        ld a,e
        sub b
        ld e,a
        ld hl,0
.top:   ld a,h
        or a
        jr nz,.none
        ld a,l
        cp VLINES
        jr nc,.none
        add a,e
        cp VLINES+1
        jr c,.fits
        ld a,VLINES
        sub l
        ld e,a
.fits:  ld a,(.st2+1)
        sub e
        ld (.rest+1),a          ; bytes between two columns
        ld a,b                  ; first the lines above
        ex (sp),hl              ; HL -> picture, stack: line
        add a,l
        ld l,a
        jr nc,.s1
        inc h
.s1:    ld a,d                  ; ---- cut off on the left?
        or a
        jp p,.left
        neg
        cp c
        jr nc,.none
        ld b,a                  ; so many columns
        ld a,c
        sub b
        ld c,a
        push de
.st2:   ld de,0                 ; lines of the whole picture (set above)
.lc:    add hl,de
        djnz .lc
        pop de
        ld d,b
.left:  ld a,31                 ; ---- on the right?
        sub d
        jr c,.none
        inc a                   ; columns to the right edge
        cp c
        jr nc,.right
        ld c,a
.right: ex (sp),hl

        ; ---- L = first line, E = lines to draw, D = column, C = columns; stack: picture
.draw:  ld a,c
        ld iyl,a
        exx
        ld c,a                  ; C' = columns
        ld hl,(dlist)           ; HL' -> list of cells to hide
        exx
        ld a,l
        and #38
        add a,a
        add a,a
        or d
        ld c,a                  ; C = low byte of the addresses
        ld a,l
        and 7
        ld d,a                  ; D = line inside the first row
        ld a,l
        rlca
        rlca
        and 3
        ld b,a                  ; B = third of the screen
        add a,a
        add a,a
        add a,a
        or d
.page:  or #40                  ; the screen is at #4000
        ld h,a
        ld l,c
        ld (.scr+1),hl          ; first byte of the picture
        ld a,b
.attr:  or #58                  ; its colours at #5800
        ld b,a                  ; BC -> first cell
        ld a,e
        ld (.lines+1),a         ; lines of one column
        xor a
        ld (corner.ready+1),a
        ld h,b
        ld l,c
        ld a,d
        add a,e
        add a,7
        rrca
        rrca
        rrca
        and 31
        call cells
        ld a,(cells.kind+1)
        or a
        jr z,.shine
        pop bc                  ; BC -> mask, DE -> picture 100 bytes behind it
        ld h,b
        ld l,c
        ld de,100
        add hl,de
        ex de,hl
        jr .cols
.shine: pop de                  ; DE -> glow, BC -> the #FF mask behind it
        ld h,d
        ld l,e
        ld bc,100
        add hl,bc
        ld b,h
        ld c,l
.cols:  push ix
        ld a,iyl
        ld ixl,a                ; columns left
.scr:   ld hl,0
.col:   push hl
        call drawCol
.rest:  ld a,0
        ld l,a
        add a,c
        ld c,a
        jr nc,.r1
        inc b
.r1:    ld a,l
        add a,e
        ld e,a
        jr nc,.r2
        inc d
.r2:    pop hl
        inc l
        dec ixl
        jr nz,.col
        pop ix
        ret
.lines: ld a,0                  ; (the operand is the lines of one column)

; one column: BC -> mask, DE -> picture, HL -> screen.  A glow has an #FF mask,
; so the same code only adds its light.
drawCol:
        ld a,(ball.lines+1)
        ld ixh,a                ; lines left
.inner: ld a,(bc)
        and (hl)
        ex de,hl
        or (hl)
        ex de,hl
        ld (hl),a
        inc h
        inc bc
        inc de
        dec ixh
        ret z
        ld a,h
        and 7
        jr nz,.inner            ; still in the same character row
        NEXTROW
        jr .inner

; ---- expand the unshifted picture into BALLSCR, shifted by expShift pixels.
; Row by row: the mask row is three parts (outside, edge, inside), the picture
; byte of a column is cut out of this column and the one before it.
expand:
        push ix
        push iy
        ld ix,BALLSCR           ; mask, picture behind it; a glow the other way
        ld iy,BALLSCR+100       ; round, with an #FF mask
        ld a,(expGlow)
        or a
        jr z,.kindSolid
        push ix                 ; a glow: picture first, #FF mask behind it
        push iy
        pop ix
        pop iy
        xor a
        jr .kind
.kindSolid:
        ld a,cells.solid-cells.kind-2
.kind:  ld (cells.kind+1),a     ; a ball gets black surroundings, a glow does not
        ld a,(expN)
        ld (expRows),a
        exx                     ; B' = half width of the disc row, C' = its height
        ld b,0                  ; over the centre, D' = r*r + k - dx*dx - dy*dy
        ld hl,(expR)            ; L = radius, H = k
        ld c,l
        ld d,h
        exx
        ld a,(expN)
        ld e,a
        ld d,0                  ; DE = bytes between two columns, kept all through
.row:   ld a,(expGlow)
        or a
        call z,expSpan
        exx
        ld e,0                  ; no byte before the first column
        exx
        push hl                 ; this row of the picture, mask and screen copy
        push ix
        push iy
        ld a,(expCols)
        ld b,a                  ; B = columns left
        ld a,#FF
        ld (.and+1),a           ; past the unshifted picture the byte is 0
.col:   ld a,(hl)
.and:   and #FF
        exx                     ; HL' = byte before : this byte, E' = this byte
        ld l,a                  ; for the next column
        ld h,e
        ld e,a
.shiftJp:
        jp 0                    ; HL' shifted left by 8-expShift: H' is the byte
.back:  ld a,h
        exx
        ld (iy+0),a
        ld a,(expGlow)
        or a
        jr nz,.ff               ; a glow's mask lets everything through
        ld a,(expLeftB)         ; where this column stands in the mask row:
        cp b                    ; B counts the columns down from expCols
        jr z,.left
        jr c,.ff                ; left of the disc
        ld a,(expRightB)
        cp b
        jr z,.right
        jr c,.zero              ; inside the disc
.ff:    ld a,#FF                ; right of the disc, or a glow
        jr .mask
.left:  ld a,(expRightB)
        cp b
        ld a,(expLeftEdge)
        jr nz,.mask
        ld c,a                  ; the whole disc row is in this one column
        ld a,(expRightEdge)
        or c
        jr .mask
.right: ld a,(expRightEdge)
        jr .mask
.zero:  xor a
.mask:  ld (ix+0),a
        add hl,de
        add ix,de
        add iy,de
        ld a,b
        cp 2                    ; the last column may be past the picture
        jr nz,.next
        ld a,(expLastMask)
        ld (.and+1),a
.next:  djnz .col
        pop iy
        pop ix
        pop hl
        inc hl
        inc ix
        inc iy
        ld a,(expRows)
        dec a
        ld (expRows),a
        jp nz,.row
        pop iy
        pop ix
        ret

; the mask row for this line of the disc: its first and last pixel, and the
; bytes at its two edges.  The half width only grows, then only shrinks.
expSpan:
        exx
        ld a,d
        or a
        jp p,.grow
.shrink:
        ld a,b
        add a,a
        dec a                   ; dx*dx falls by 2*dx-1
        add a,d
        ld d,a
        dec b
        ld a,d
        or a
        jp m,.shrink
.grow:  ld a,b
        add a,a
        inc a                   ; dx*dx would grow by 2*dx+1
        cp d
        jr z,.doGrow
        jr nc,.done
.doGrow:
        ld e,a
        ld a,d
        sub e
        ld d,a
        inc b
        jr .grow
.done:  ld a,(expR)             ; first and last pixel of the row, shifted:
        ld hl,expShift          ; centre +- half width
        add a,(hl)
        ld e,a
        add a,b
        ld h,a                  ; H' = last pixel
        ld a,e
        sub b
        ld e,a                  ; E' = first pixel
        ld a,h
        ld (expSpanB),a
        ld a,c                  ; the next row is one line lower
        add a,a
        dec a
        add a,d
        ld d,a
        dec c
        ld a,e                  ; columns of the first and last pixel, counted
        call expSpanColB        ; down from expCols like the column loop does
        ld (expLeftB),a
        ld a,h
        call expSpanColB
        ld (expRightB),a
        push de                 ; D' and E' are still needed
        ld a,e
        and 7
        call prefLookup         ; bits before the first pixel
        ld (expLeftEdge),a
        ld a,(expSpanB)
        and 7
        inc a
        call prefLookup
        cpl                     ; bits after the last pixel
        ld (expRightEdge),a
        pop de
        exx
        ret

; A = pixel -> expCols - its column.  L is lost.
expSpanColB:
        rrca
        rrca
        rrca
        and 7
        ld l,a
        ld a,(expCols)
        sub l
        ret

; A = pixel in a byte -> bits before it.  HL is lost.
prefLookup:
        ld hl,prefixTab
        add a,l
        ld l,a
        jr nc,.p
        inc h
.p:     ld a,(hl)
        ret

; The byte pair shifted left, entered part way down (set up in ball), so that
; the high byte is the picture byte of this column.
shiftChain:
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        jp expand.back

expGlow:    DB 0
expR:       DB 0                ; the five bytes of ballTab land here
expK:       DB 0
expWc:      DB 0
expOfs:     DW 0
expN:       DB 0
expCols:    DB 0
expShift:   DB 0

; the cells of a ball: noted for hideOld, coloured, and cleared where something else was.
; HL -> first cell, A = rows, C' = columns, HL' -> list
cells:  ld c,a                  ; C = rows left
        ld a,(polyBlit.attr+1)
        ld e,a                  ; E = colour of the ship
.row:   ld a,h                  ; attribute page #58/#59 as it is (48K screen)
        exx
        ld (hl),a
        inc hl
        exx
        ld a,l
        exx
        ld (hl),a
        inc hl
        ld (hl),c
        inc hl
        ld a,c
        exx
        ld b,a
        ld a,h
        and 3
        add a,a
        add a,a
        add a,a
.page:  or #40
        ld d,a                  ; D = page of the row's first line
.cell:  ld a,(hl)
        cp e                    ; part of the ship already
        jr z,.next
        cp DIRTY
        jr z,.blank
.kind:  jr .solid               ; (glows go on here)
.sky:   cp SKY
        jr nz,.onsky
        ld a,(litSet)           ; open sky is empty, but it looks like something white
        rrca
        jr c,.onsky
        ld (hl),e
.next:  inc l
        djnz .cell
.end:   ld a,l
        exx
        sub c
        exx
        add a,32
        ld l,a
        jr nc,.same
        inc h
.same:  dec c
        jp nz,.row
        exx
        ld (dlist),hl
        exx
        ret
.leave: pop bc                  ; (the middle of a sun leaves such a cell as it is)
        jr .next
.black: pop bc
        jr .blank
.solid: cp SKY                  ; in front of a planet, a sun or a cloud: a corner of the box that
        call nz,corner          ; the ball does not touch stays as it is
        jr nz,.next
.blank: ld (hl),e
.clear: ld a,h
        ld h,d
        ex af,af'
        xor a
        push bc
        ld b,8
.cl:    ld (hl),a
        inc h
        djnz .cl
        pop bc
        ex af,af'
        ld h,a
        inc l
        djnz .cell
        jr .end
        ; ---- a glow does not cut a black hole into a planet or a fireball: the cell gets flat,
        ; in the colour that was the strongest there
.onsky: or a                    ; nothing there
        jr z,.blank
        call corner
        jr nz,.next
        push bc
        ld c,(hl)               ; C = old colours
        call litCell
        jr c,.leave             ; in front of a ship or an explosion it is light in light
        ld a,c
        xor e
        and #47
        jr z,.leave             ; another glow was here
        ld a,c
        and #38
        jr nz,.pap              ; the paper
        push hl
        ld h,d
        ld b,4
.dense: ld a,(hl)
        inc h
        or (hl)
        inc h
        inc a
        jr nz,.thin
        djnz .dense
.thin:  pop hl
        jr nz,.weak             ; a thin dither, or a ship: black
        ld a,c                  ; a dense one: the ink
        add a,a
        add a,a
        add a,a
        and #38
.pap:   ld b,a
        rrca
        rrca
        rrca
        xor e
        and 7
        jr z,.black             ; it would not be seen
        ld a,c
        and #40
        or b
        ld c,a
        ld a,e
        and 7
        or c
        ld (hl),a
        pop bc
        jp .clear
.weak:  ld a,(litSet)           ; (nothing but the sun so far: this is its white-hot middle)
        or a
        jr nz,.black
        jr .leave

; IX -> mark. Left out when it is not completely between the left and the right edge.
; The two mask bytes of a line are worked out from its run: first pixel * 8 + last
; pixel, 63 or last before first is an empty line.
stamp:  ld a,(ix+1)
        ld c,a
        rrca
        rrca
        rrca
        and 31
        ld hl,pbCol
        add a,(hl)
        cp 31
        ret nc
        ld e,a                  ; E = column
        ld a,c
        and 7
        ld (stampShift),a       ; position inside the cell
        ld a,(pbRow)
        add a,a
        add a,a
        add a,a
        add a,(ix+2)
        ld d,a                  ; D = first line, 128..255 = outside
        ld b,(ix+3)
        ld a,ixl
        add a,4
        ld c,a                  ; -> runs
        ld a,d
        or a
        jp p,.top
        add a,b                 ; lines above the view
        ret m
        ret z
        ld l,a                  ; so many remain
        ld a,b
        sub l
        add a,c
        ld c,a
        ld b,l
        ld d,0
.top:   ld a,128                ; and below
        sub d
        cp b
        jr nc,.bot
        ld b,a
.bot:   ld iyl,b
        ld a,d
        and #38
        add a,a
        add a,a
        or e
        ld e,a
        ld a,d
        rrca
        rrca
        rrca
        and #18
        ld b,a
        ld a,d
        and 7
        or b
        or #40                  ; the screen is at #4000
        ld d,a                  ; DE -> screen
        ld b,ixh
        bit 0,(ix+0)
        ld a,#A6                ; AND (HL): a black mark clears its pixels
        ld hl,stampMask1
        jr z,.kind
        ld a,#B6                ; OR (HL): a bright mark sets them
        ld hl,stampOr1
.kind:  ld (.op1),a
        ld (.op2),a
.l:     ld a,(bc)
        inc c
        call runMasks
        ld a,(de)
.op1:   and (hl)
        ld (de),a
        inc e
        inc hl
        ld a,(de)
.op2:   and (hl)
        ld (de),a
        dec hl
        dec e
        inc d
        ld a,d
        and 7
        jr nz,.same
        ld a,e                  ; next character row
        add a,32
        ld e,a
        jr c,.same
        ld a,d
        sub 8
        ld d,a
.same:  dec iyl
        jp nz,.l
        ret

; A = run -> stampMask1/2 clear its pixels, stampOr1/2 set them, shifted by
; stampShift.  BC, DE and HL are kept (the work is in the alternate registers).
runMasks:
        exx
        cp 63
        jr z,.empty
        ld b,a
        rrca
        rrca
        rrca
        and 7
        ld c,a                  ; first pixel
        ld a,b
        and 7                   ; last pixel
        cp c
        jr c,.empty
        sub c
        inc a
        ld b,a                  ; B = pixels in the run
        ld a,(stampShift)
        add a,c
        ld c,a                  ; first pixel inside the two cells
        ld hl,#8000
        ld a,c
        or a
        jr z,.pos
.posL:  srl h
        rr l
        dec a
        jr nz,.posL
.pos:   ld de,0
.loop:  ld a,d
        or h
        ld d,a
        ld a,e
        or l
        ld e,a
        srl h
        rr l
        djnz .loop
        ld hl,stampMask1
        ld a,d
        cpl
        ld (hl),a
        inc hl
        ld a,e
        cpl
        ld (hl),a
        inc hl
        ld (hl),d
        inc hl
        ld (hl),e
        exx
        ret
.empty: ld hl,stampMask1
        ld (hl),#FF
        inc hl
        ld (hl),#FF
        inc hl
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        exx
        ret
