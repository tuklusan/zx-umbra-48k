; ============================================================================
;  Ship pipeline: object record -> lit polygons and pre-rendered balls (bank 0)
;
;  The hull is a set of points on a small integer lattice, so all vertices come
;  from adding the ship's three axis vectors along a precomputed path (one pass
;  per coordinate). Everything else are short lists.
; ============================================================================

WX          EQU FTAB+FT_X       ; screen coordinates of the vertices, +128
WY          EQU FTAB+FT_Y
WZ          EQU FTAB+64

; signed high byte of a word at HL, rounded, -64..63; HL += 2
    MACRO HIBYTE dest
        ld a,(hl)
        inc l
        rla
        ld a,(hl)
        inc l
        adc a,0
        add a,a                 ; while a ship turns, its axes are up to a tenth too long: that would be
        call pe,over            ; too much for the tables
        rra
        ld (dest),a
    ENDM

; dest = (m1*m2 - m3*m4) / 64, -64..63 (without the limit the right axis would point to the left now and then,
; and the ship would be drawn mirrored)
    MACRO CROSS dest,m1,m2,m3,m4
        ld a,(m3)
        ld c,a
        ld a,(m4)
        MUL7
        ld d,a
        ld a,(m1)
        ld c,a
        ld a,(m2)
        MUL7
        sub d
        call pe,satur
        sra a
        ld (dest),a
    ENDM

    MACRO SCALEP comp,dest      ; axis = comp * scale / 2, 8.8 pixels per lattice step
        ld a,(comp)
        MUL16
        ex de,hl
        or a
        sbc hl,de
        ld (dest),hl
    ENDM
    MACRO SCALEN comp,dest
        ld a,(comp)
        MUL16
        or a
        sbc hl,de
        ld (dest),hl
    ENDM

; light on one axis: (l . axis) / 4
    MACRO LIGHT c0,c1,c2
        ld a,(lightX)
        ld c,a
        ld a,(c0)
        MUL7
        ld d,a
        ld a,(lightY)
        ld c,a
        ld a,(c1)
        MUL7
        add a,d
        ld d,a
        ld a,(lightZ)
        ld c,a
        ld a,(c2)
        MUL7
        add a,d
        sra a
        sra a
    ENDM

; multiples -4..4 of the light on one axis (A) for the faces, HL -> table
lightTab:
        ld c,a
        add a,a
        add a,a
        neg
        DUP 8
        ld (hl),a
        inc l
        add a,c
        EDUP
        ld (hl),a
        inc l
        ret

DETSCALE    EQU 26              ; smaller ships do without the painted details
THIN        EQU 4               ; the two products of the winding test are nearly equal (18 = twice as much)

; IY -> object with O_SCALE, O_SX, O_SY set. Draws it.
drawShip:
        ld a,(iy+O_FLASH)       ; just hit: white
        or a
        ld a,(iy+O_STYLE)
        jr z,.col
        dec (iy+O_FLASH)
        ld a,#47
.col:   LITON
        ld a,(iy+O_DRAW)
        add a,a
        add a,low modelTab
        ld l,a
        ld h,high modelTab
        jr nc,.mt
        inc h
.mt:    ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        inc hl
        ld a,(hl)
        ld (nverts),a
        inc hl
        inc hl
        ld a,(hl)
        ld (nbox),a
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld (.path+1),de
        ld (.path2+1),de
        ld (.path3+1),de
        ld de,mdlFaces
        ld bc,10
        ldir

        ; ---- axes: nose and up are stored, right = up x nose
        push iy
        pop hl
        ld a,l
        add a,O_NOSE
        ld l,a
        HIBYTE cNx
        HIBYTE cNy
        HIBYTE cNz
        inc l
        inc l
        HIBYTE cUx
        HIBYTE cUy
        HIBYTE cUz
        ld h,high SQ8
        CROSS cRx,cUy,cNz,cUz,cNy
        CROSS cRy,cUz,cNx,cUx,cNz
        CROSS cRz,cUx,cNy,cUy,cNx

        ; ---- light in the ship's own axes
        LIGHT cRx,cRy,cRz
        ld hl,FTAB+LTAB
        call lightTab
        ld h,high SQ8
        LIGHT cUx,cUy,cUz
        ld hl,FTAB+LTAB+9
        call lightTab
        ld h,high SQ8
        LIGHT cNx,cNy,cNz
        ld hl,FTAB+LTAB+18
        call lightTab

        ; ---- x coordinates
        ld c,(iy+O_SCALE)
        SCALEP cRx,axR
        SCALEP cUx,axU
        SCALEP cNx,axN
        ld l,(iy+O_SX)          ; the centre goes to 64 + (x & 7) in the buffer
        ld a,(iy+O_SX+1)
        and 7
        add a,56
        ld (perspective.bx1+1),a
        ld (perspective.bx2+1),a
        ld h,a
        ld de,128
        add hl,de
        ld (axO),hl
        ld ix,WX
        push bc
.path:  call 0
        pop bc
        ; ---- y coordinates
        SCALEN cRy,axR
        SCALEN cUy,axU
        SCALEN cNy,axN
        ld l,(iy+O_SY)
        ld a,(iy+O_SY+1)
        and 7
        add a,56
        ld (perspective.by1+1),a
        ld (perspective.by2+1),a
        ld h,a
        ld de,128
        add hl,de
        ld (axO),hl
        ld ix,WY
        push bc
.path2: call 0
        pop bc
        ; ---- big ones get true perspective (the station is flat, nobody misses it there)
        ld a,c
        cp PERSPMIN
        jr c,.flat
        ld a,(iy+O_MODEL)
        cp MD_STATION
        jr z,.flat
        push bc
        SCALEP cRz,axR
        SCALEP cUz,axU
        SCALEP cNz,axN
        ld hl,#8080
        ld (axO),hl
        ld ix,WZ
.path3: call 0
        call perspective
        pop bc
.flat:
        ; ---- the balls: place and radius of each one
        ld a,255
        ld (SPRLIST),a
        ld hl,(mdlBalls)
        ld a,h
        or l
        call nz,balls
        ; ---- box in the buffer and on the screen
        ld hl,WY
        call minmax
        ld iy,(curobj)
        ld l,(iy+O_SY+1)
        ld h,(iy+O_SY+2)
        call boxY
        push af
        ld hl,WX
        call minmax
        ld l,(iy+O_SX+1)
        ld h,(iy+O_SX+2)
        call boxX
        jp nc,.noX
        pop af
        jp nc,drawBalls         ; no edge in view: maybe a ball at the end of a wing is
        ; ---- the box must fit the 15-column buffer (and its 128 lines): a ship
        ; whose axes have grown too long would otherwise draw over the tables
        ; behind the buffer. Skip its polygons this picture; the balls still show.
        ; The width and height are checked on their own as well as summed with
        ; the start: a vertex at x=0 makes pbC0=31 and pbW wrap negative, and
        ; the sum alone would pass with a width of 239 columns.
        ld hl,pbC0
        inc hl
        ld a,(hl)               ; pbW
        cp 16
        jp nc,drawBalls
        dec hl
        add a,(hl)              ; pbC0+pbW
        cp 16
        jp nc,drawBalls
        inc hl
        inc hl
        inc hl
        ld a,(hl)               ; pbH
        cp 17
        jp nc,drawBalls
        dec hl
        add a,(hl)              ; pbR0+pbH
        cp 17
        jp nc,drawBalls

        ; ---- faces: visible? how bright?
        ld hl,(mdlFaces)
        call faces
        ; painted details cut for 48K
        ld hl,(mdlEdges)
        call drawEdges
        ld hl,(mdlDots)
        call drawDots
        jp shipOut
.noX:   pop af
        jp drawBalls

; B = material (2 = hull, 3 = dark), C = signed light -> A = dither pattern
shadePat:
        ld a,c
        or a
        jp m,.p80
        ld a,b
        cp 3
        ld a,c
        jr z,.dark
        cp 10
        jr c,.p80
        cp 24
        jr c,.p82
        cp 38
        jr c,.pa1
        cp 53
        jr c,.pa5
        cp 67
        jr c,.pad
        cp 81
        jr c,.pd7
        ld a,#FF
        ret
.dark:  cp 25
        jr c,.p80
        cp 53
        jr c,.p82
        cp 80
        jr c,.pa1
        cp 108
        jr c,.pa5
.pad:   ld a,#AD
        ret
.p80:   ld a,#80
        ret
.p82:   ld a,#82
        ret
.pa1:   ld a,#A1
        ret
.pa5:   ld a,#A5
        ret
.pd7:   ld a,#D7
        ret

; ---------------------------------------------------------------- faces
; HL -> records: type (0 = end, 1 = plate, 2 = face of a body), corners a, b, c, three entries
; of the light table, page of the material (0 = engine glow), number of the face; plates go
; on with material and number of the other side.                           ~430 T per face
faces:
.next:  ld a,(hl)
        inc hl
        or a
        ret z
        ex af,af'
        ld d,high FTAB
        ld e,(hl)               ; corner a
        inc hl
        ld a,(de)
        ld b,a
        res 6,e
        ld a,(de)
        ld c,a
        ld e,(hl)               ; corner b
        inc hl
        ld a,(de)
        sub b
        ld ixh,a
        res 6,e
        ld a,(de)
        sub c
        ld ixl,a
        ld e,(hl)               ; corner c
        inc hl
        ld a,(de)
        sub b
        res 6,e
        ld b,a
        ld a,(de)
        sub c
        ld d,a
        ld c,b
        ld b,ixh
        ld e,ixl
        push hl
        call winding
        pop hl
        ld ixl,a
        ld d,high FTAB
        jr nc,.hid
        ld e,(hl)               ; light
        inc hl
        ld a,(de)
        ld c,a
        ld e,(hl)
        inc hl
        ld a,(de)
        add a,c
        ld c,a
        ld e,(hl)
        inc hl
        ld a,(de)
        add a,c
        ld c,a
        ld a,(hl)
        inc hl
        or a
        jr z,.glow
        ld b,a
        call shadePat
.put:   ld e,(hl)
        inc hl
        ld (de),a
        ex af,af'
        dec a
        jp nz,.next
        inc hl                  ; the back of the plate is hidden
        ld e,(hl)
        inc hl
        ld (de),a
        dec e
.thin:  ld a,ixl                ; a plate seen from its edge: a clear line instead of a few dots
        add a,THIN
        cp 2*THIN+1
        jp nc,.next
        ld a,255
        ld (de),a
        jp .next
.glow:  ld a,(engine)
        jr .put
.hid:   ex af,af'
        dec a
        jr z,.back
        ld bc,4
        add hl,bc
        ld e,(hl)
        inc hl
        xor a
        ld (de),a
        jp .next
.back:  ld e,(hl)               ; the other side of a plate: light from the opposite direction
        inc hl
        ld a,(de)
        ld c,a
        ld e,(hl)
        inc hl
        ld a,(de)
        add a,c
        ld c,a
        ld e,(hl)
        inc hl
        ld a,(de)
        add a,c
        neg
        ld c,a
        inc hl
        ld e,(hl)
        inc hl
        xor a
        ld (de),a
        ld b,(hl)
        inc hl
        call shadePat
        ld e,(hl)
        inc hl
        ld (de),a
        jp .thin

; ---------------------------------------------------------------- balls
; HL -> number, then vertex, radius, kind, host face for each one: from the nose to the tail,
; and once more the other way round. C = scale. Writes the list for drawBalls.
; Glows need their host to be visible; that is only known from the axes here (tail first).
balls:  ld b,(hl)
        inc hl
        ld a,(cNz)
        rla
        jr nc,.order
        ld a,b                  ; we see the nose: begin with the tail
        add a,a
        add a,a
        add a,l
        ld l,a
        jr nc,.order
        inc h
.order: ld ix,SPRLIST
.next:  push bc
        ld e,(hl)
        inc hl
        ld d,high FTAB
        ld a,(de)
        ld (ix+1),a
        res 6,e
        ld a,(de)
        ld (ix+2),a
        ld a,(hl)               ; radius * scale / 128
        inc hl
        push hl
        MUL16
        ex de,hl
        or a
        sbc hl,de
        ld de,32
        add hl,de
        add hl,hl
        add hl,hl
        ld a,h
        cp 13                   ; the largest picture is 12 (16 cut for 48K)
        pop hl
        jr c,.fits
        ld a,(hl)
        cp BK_SKULL
        jr z,.r12
        cp BK_EYE
        jr z,.r12
        cp BK_BONE
        ld a,12
        jr nz,.fits
.r12:   ld a,12
.fits:  ld (ix+3),a
        ld a,(hl)
        inc hl
        ld (ix+0),a
        cp BK_SHINE
        ld a,(hl)
        inc hl
        jr c,.take
        jr nz,.face
        cp 61
        jr z,.shine
        ld a,(cNz)              ; engines only from behind
        cp 8
        jr c,.skip
        rla
        jr c,.skip
.shine: ld a,(ticks)            ; they flicker
        rrca
        and 1
        add a,(ix+3)
        ld (ix+3),a
        cp 9
        jr c,.take
        ld (ix+3),8
.take:  ld bc,4
        add ix,bc
.skip:  pop bc
        djnz .next
        ld (ix+0),255
        ret
.face:  push hl
        ld a,(ix+0)
        cp BK_EYE
        call c,skull
        call z,eye
        call nz,.hub
        pop hl
        jr .skip
.hub:   cp BK_HUB
        jp z,hub
        ret

; D..E = columns in use (pixels), HL = centre on the screen; carry = visible
boxX:   ld bc,128
        add hl,bc
        call cell8
        ld (pbCol),a
        ld b,a
        ld a,d
        dec a                   ; a long edge may bend out by one pixel
        rrca
        rrca
        rrca
        and #1F
        ld (pbC0),a
        ld c,a
        ld a,e
        rrca
        rrca
        rrca
        and #1F
        ld d,a
        sub c
        add a,2                 ; one more for the right part of the last pattern
        ld (pbW),a
        ld a,b                  ; anything on the screen?
        add a,d
        jp m,.no
        ld a,b
        add a,c
        jp m,.yes
        cp 32
        ret                     ; carry = it starts left of the right edge
.yes:   scf
        ret
.no:    or a
        ret
boxY:   ld bc,VLINES/2
        add hl,bc
        call cell8
        ld (pbRow),a
        ld b,a
        ld a,d
        rrca
        rrca
        rrca
        and #1F
        ld (pbR0),a
        ld c,a
        ld a,e                  ; (level edges draw their outline on the last line + 1)
        rrca
        rrca
        rrca
        and #1F
        ld d,a
        sub c
        inc a
        ld (pbH),a
        ld a,b
        add a,d
        jp m,boxX.no
        ld a,b
        add a,c
        jp m,boxX.yes
        cp VROWS
        ret
cell8:  DUP 5                   ; HL / 8 - 7 (buffer centre is 56)
        add hl,hl
        EDUP
        ld a,h
        sub 7
        ret

; ---------------------------------------------------------------- plasma ball, missile (IY)
drawShot:
        ld a,(iy+O_STYLE)
        ld (polyBlit.attr+1),a
        ld ix,SPRLIST
        ld a,(iy+O_SX+1)
        and 7
        add a,56
        ld (ix+1),a
        ld l,(iy+O_SX+1)
        ld h,(iy+O_SX+2)
        ld bc,128
        add hl,bc
        call cell8
        ld (pbCol),a
        ld a,(iy+O_SY+1)
        and 7
        add a,56
        ld (ix+2),a
        ld l,(iy+O_SY+1)
        ld h,(iy+O_SY+2)
        ld bc,VLINES/2
        add hl,bc
        call cell8
        ld (pbRow),a
        ld a,(iy+O_SCALE)
        ld (ix+3),a
        ld (ix+0),BK_SHINE
        ld (ix+4),255
        jp drawBalls

; smallest (D) and largest (E) of the vertex coordinates at HL
minmax: ld a,(nbox)
        ld b,a
        ld d,(hl)
        ld e,d
.l:     ld a,(hl)
        inc l
        cp d
        jr nc,.a
        ld d,a
.a:     cp e
        jr c,.b
        ld e,a
.b:     djnz .l
        ret

; x' = x * 192/(192+z), the same for y. The factor comes as (f-1)*128 from a table
perspective:
        ld a,(nverts)
        ld ixl,a
        exx
        ld hl,WZ
        ld d,high RCS
        ld bc,WX
        exx
.v:     exx
        ld e,(hl)
        inc l
        ld a,e
        add a,64                ; m = 192+z, z = index-128
        jr c,.pbig
        cp 129
        jr c,.pmax
        ld e,a
        ld a,(de)               ; RCS[m] = 24576/m
        sub 128
        jr .pgot
.pmax:  ld a,63
        jr .pgot
.pbig:  srl a
        add a,128
        ld e,a
        ld a,(de)
        srl a
        sub 128
.pgot:  exx
        or a
        jp z,.same
        ld c,a
        exx
        ld a,(bc)
        exx
.bx1:   sub 0
        ld b,a
        MUL16
        ex de,hl
        or a
        sbc hl,de
        add hl,hl
        add hl,hl
        ld a,l
        add a,128
        ld a,h
        adc a,b
.bx2:   add a,0
        cp 127                  ; one pixel more, and the edge would reach the tables behind the buffer
        jr c,.xin
        ld a,126
.xin:
        exx
        ld (bc),a
        ld a,c                  ; the other coordinate is 64 bytes away
        xor FT_X^FT_Y
        ld c,a
        ld a,(bc)
        exx
.by1:   sub 0
        ld b,a
        MUL16
        ex de,hl
        or a
        sbc hl,de
        add hl,hl
        add hl,hl
        ld a,l
        add a,128
        ld a,h
        adc a,b
.by2:   add a,0
        cp 127                  ; the same downwards
        jr c,.yin
        ld a,126
.yin:
        exx
        ld (bc),a
        ld a,c                  ; the other coordinate is 64 bytes away
        xor FT_X^FT_Y
        ld c,a
        exx
.same:  exx
        inc c
        exx
        dec ixl
        jp nz,.v
        ret

PERSPMIN    EQU 40
        INCLUDE "marks.asm"
        INCLUDE "data/marks.inc"
