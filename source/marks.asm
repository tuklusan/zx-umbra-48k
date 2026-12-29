; ============================================================================
;  Balls with a face (bank 0): the skull of the pirates, the eye of the aliens,
;  the hub of the station
;
;  The ball itself is a pre-rendered picture. What shows that it turns are the marks
;  on its surface: sockets, nose and teeth sit at fixed places of the ball, are turned
;  with the ship and drawn as ellipses that get thinner towards the rim. The outlines
;  of all ellipses exist in advance as one run of pixels per line.
; ============================================================================
SKV         EQU 52              ; first free vertex for the points of the skull

; C = radius, .no = its number; the axes for 1/8 of the radius. IX -> entry with x, y, radius
; IX -> entry: x, y, radius of a ball. The three axes in steps of 1/8 of the radius
ballSetup:
        ld a,(ix+3)
        cp 17
        jr c,.ok
        ld a,16
.ok:    add a,low markNo
        ld l,a
        ld h,high markNo
        ld a,(hl)
        ld (ballNo),a
        add a,low markR
        ld l,a
        ld c,(hl)               ; C = radius of the picture
        ld (ix+3),c
        ld a,(ballNo)
        add a,a
        add a,a
        add a,a
        add a,a
        add a,low markGrid
        ld (mark.gx+1),a
        ld (mark.gy+1),a
        ld a,(ix+1)
        ld (mark.bx+1),a
        ld a,(ix+2)
        ld (mark.by+1),a
        ret

ballNo: DB 0
skullBack: DB 0
TEETH   EQU 5                   ; the smallest size that has teeth

skull:  call ballSetup
        ld a,(ballNo)
        cp 2                    ; up to 3 pixels: the face would be dots that flicker
        jp c,.put
        ld a,(cNz)              ; it looks away from us: only the jaw is needed
        sub 30
        cp 63-30+2
        sbc a,a
        ld (skullBack),a
        SCALEP cRx,axR
        SCALEP cUx,axU
        SCALEP cNx,axN
        ld h,(ix+1)
        ld l,128
        ld (axO),hl
        push ix
        push bc
        ld ix,WX+SKV
        call SKULLPTS_path
        pop bc
        SCALEN cRy,axR
        SCALEN cUy,axU
        SCALEN cNy,axN
        pop ix
        ld h,(ix+2)
        ld l,128
        ld (axO),hl
        push ix
        ld ix,WY+SKV
        call SKULLPTS_path
        pop ix
        ; ---- the jaw first, but last when we look at the chin from below
        ld a,(cUz)
        cp 128
        jr nc,.top
        cp 28
        jr c,.top
        call .head
        call .jaw
        jr .teeth
.top:   ld b,(ix+1)
        ld c,(ix+2)
        ld d,(ix+3)
        push bc
        push de
        call .jaw
        pop de
        pop bc
        ld (ix+1),b
        ld (ix+2),c
        ld (ix+3),d
        call .head
.teeth: ret                     ; teeth cut for 48K

.jaw:   ld a,(WX+SKV)
        ld (ix+1),a
        ld a,(WY+SKV)
        ld (ix+2),a
        ld a,(ballNo)
        add a,low jawR
        ld l,a
        ld h,high jawR
        ld a,(hl)
        ld (ix+3),a
        jr .put
.head:  call .put
        ld a,(cUz)              ; depth of the sockets: 7n - u +- 4r
        ld c,a
        ld a,(cNz)
        ld b,a
        add a,c
        sra a
        sra a
        sra a
        neg
        add a,b
        ld e,a
        ld a,c                  ; and of the nose: 7n - 4u
        sra a
        ld d,a
        ld a,b
        sra a
        sra a
        sra a
        add a,d
        neg
        add a,b
        push af
        ld a,(cRz)
        sra a
        ld d,a
        ld a,e
        add a,d
        push de
        ld de,(WX+SKV+1)
        ld bc,(WY+SKV+1)
        ld b,low mksocket
        call .mark
        pop de
        ld a,e
        sub d
        ld de,(WX+SKV+2)
        ld bc,(WY+SKV+2)
        ld b,low mksocket
        call .mark
        pop af
        ld de,(WX+SKV+3)
        ld bc,(WY+SKV+3)
        ld b,low mknose
.mark:  cp -6                   ; A = depth, E = x, C = y, B = kind of the mark
        ret nc
        cp 128
        ret c
        ld d,e
        ld e,c
        ld a,b
        jp mark
.put:   ld (ix+0),BK_BONE
nextEntry:
        ld bc,4
        add ix,bc
        ret

; an eye: iris and pupil lie where the nose of the ship points
eye:    call ballSetup
        ld (ix+0),BK_BONE
        ld a,(cNz)
        cp -6
        jr nc,nextEntry
        cp 128
        jr c,nextEntry
        call .place
        call nextEntry
        push de
        ld a,low mkiris
        call mark
        ld a,low mkiris2
        call mark.half
        pop de
        ld a,(ballNo)
        cp 2
        ret c
        ld a,low mkpupil
        call mark
        ld (ix+0),255
        ld a,(mark.last+1)      ; the pupil is bright
        ld l,a
        ld h,high SPRLIST
        ld (hl),BK_SPOT
        ret
; D, E = point of the ball where the nose comes out
.place: call .x
        ld a,(ix+1)
        add a,h
        ld d,a
        push de
        call .y
        pop de
        ld a,(ix+2)
        add a,h
        ld e,a
        ret
.x:     ld a,(cNx)
        MUL16
        ex de,hl
        or a
        sbc hl,de
        jr .m8
.y:     ld a,(cNy)
        MUL16
        or a
        sbc hl,de
.m8:    add hl,hl
        add hl,hl
        add hl,hl
        ld de,128
        add hl,de
        ret

; the hub of the station: a docking port on both ends of the axis
hub:    call ballSetup
        ld (ix+0),BK_TANK
        call eye.place
        ld a,(cNz)
        rla
        jr c,.front
        ld a,(ix+1)             ; we see the other end
        add a,a
        sub d
        ld d,a
        ld a,(ix+2)
        add a,a
        sub e
        ld e,a
.front: call nextEntry
        push de
        ld a,low mkport
        call mark
        ld a,low mkport2
        call mark.half
        pop de
        ret

; a black mark: A = low address of its table, D, E = place. IX -> end of the list
mark:   ex af,af'
        ld a,d
.bx:    sub 0
        ld bc,0                 ; C = number of negative offsets
        jr nc,.xp
        neg
        inc c
.xp:    cp 16
        jr c,.x15
        ld a,15
.x15:
.gx:    add a,0
        ld l,a
        ld h,high markGrid
        ld b,(hl)
        ld a,e
.by:    sub 0
        jr nc,.yp
        neg
        inc c
.yp:    cp 16
        jr c,.y15
        ld a,15
.y15:
.gy:    add a,0
        ld l,a
        ld a,(hl)
        ld l,a
        add a,a
        add a,a
        add a,l
        add a,b
        ld (.ix+1),a            ; place * 5 + place
        ld a,c
        ld (.mir+1),a
        ex af,af'
.half:  ld hl,ballNo            ; (second half of a large one: the same place)
        add a,(hl)
        add a,(hl)
        ld l,a
        ld h,high mksocket
        ld a,(hl)
        inc l
        ld h,(hl)
        ld l,a                  ; HL -> outlines for this size
        or h
        ret z
        push de
        push hl
.ix:    ld de,0
        add hl,de
        ld a,(hl)
        pop hl
        ld e,25
        add hl,de
        ld e,a
        add hl,de
        add hl,de
        pop de                  ; HL -> way to the left, lines, runs
        ld a,d
        sub (hl)
        inc hl
        ld (ix+1),a
        ld b,(hl)
        ld a,b
        srl a
        neg
        add a,e
        ld (ix+2),a
        ld c,(hl)
        inc hl
.mir:   ld a,0
        rra
.runs:  push de                 ; carry: read the lines backwards
        ld (ix+0),BK_HOLE
        ld (ix+3),c
        ld a,ixl
        ld (.last+1),a
        ld d,ixh
        ld b,0
        jr c,.rev
        add a,4
        ld e,a
        ldir
        jr .end
.rev:   add a,4
        ld e,a
        add hl,bc
        ld b,c
.r1:    dec hl
        ld a,(hl)
        ld (de),a
        inc e
        djnz .r1
.end:   ld a,e
        ld ixl,a
        pop de
.last:  ld a,0
        ret

