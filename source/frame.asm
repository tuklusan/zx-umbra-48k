; ============================================================================
;  Interrupt, page flip, stars
; ============================================================================

; ---------------------------------------------------------------- interrupt
; The renderer reads tables through SP with interrupts on. The return address then
; lands on two bytes that were just read (or right in front of a table), and the
; way back is a jump instead of a RET.
; The entry sits at a repeated-byte address (#6C6C): the IM2 table is filled with
; that byte, so whatever byte the bus gives, the vector is this address itself.
; No jump trampoline in a data page (the old one at #CFCF, in the COLTAB/SPRLIST/
; ISR-stack page, was what a register sample at interrupt entry showed as PC).
        ORG #6C6C
isr:
        ld (isrHL),hl
        pop hl
        ld (.back+1),hl
        ld (.sp+1),sp
        ld sp,ISRSTK
        push af
        push bc
        push de
        ld hl,ticks
        inc (hl)
        inc l
        inc (hl)                ; frames since the last picture boundary
        call musicTick
        pop de
        pop bc
        pop af
        ld hl,(isrHL)
.sp:    ld sp,0
        ei
.back:  jp 0

; one picture boundary: wait until minTicks frames have passed, then account
nextScreen:
        ld hl,quick
        ld a,(sinceFlip)
        inc a
        cp 2
        jr nc,.late
        ld a,(flipReq)
        or a
        jr z,.late
        inc (hl)
        ld a,(hl)
        cp 12
        jr c,.wait
        dec (hl)
        ld a,1
        jr .rate
.late:  ld (hl),0
        ld a,2
.rate:  ld (minTicks),a
.wait:  ld a,(flipReq)
        or a
        jr z,.go
        ld a,(sinceFlip)
        ld hl,minTicks
        cp (hl)
        jr nc,.go
        halt
        jr .wait
.go:    ld a,(sinceFlip)
        or a
        jr nz,.t
        inc a
.t:     ld (frameTicks),a
        xor a
        ld (sinceFlip),a
        ld (flipReq),a
        ret

; ---------------------------------------------------------------- stars
; The sky is 256 x 128 pixels and wraps around. Groups of four stars move together:
; turning is a shift, rolling a rotation of the group's centre around the middle of
; the view.  STARS: per group x, y (8.8)
STARGRP     EQU 6
STARSPG     EQU 4

; HL = shift per frame in x, DE = in y (8.8); camRoll = roll
moveStars:
        ld (.sx+1),hl
        ld (.sy+1),de
        ld a,(starGroups)
        ld b,a
        ld a,(camRoll)
        ld (.r1+1),a
        or a
        ld ix,STARS
        jr nz,.roll
.shift: ld l,(ix+0)
        ld h,(ix+1)
        ld de,(.sx+1)
        add hl,de
        ld (ix+0),l
        ld (ix+1),h
        ld l,(ix+2)
        ld h,(ix+3)
        ld de,(.sy+1)
        add hl,de
        call .wrap
        ld de,4
        add ix,de
        djnz .shift
        ret
.roll:  push bc
.r1:    ld c,0
        ld a,(ix+3)             ; x += roll * (y-64)
        and 127
        sub VLINES/2
        sra a
        MUL16
        ex de,hl
        or a
        sbc hl,de
        add hl,hl
.sx:    ld de,0
        add hl,de
        ld e,(ix+0)
        ld d,(ix+1)
        add hl,de
        ld (ix+0),l
        ld (ix+1),h
        ld a,d                  ; y -= roll * (x-128)
        sub 128
        sra a
        MUL16
        or a
        sbc hl,de
        add hl,hl
.sy:    ld de,0
        add hl,de
        ld e,(ix+2)
        ld d,(ix+3)
        add hl,de
        call .wrap
        ld de,4
        add ix,de
        pop bc
        djnz .roll
        ret
.wrap:  ld (ix+2),l
        ld (ix+3),h             ; (the tables ignore bit 7)
        ret

; remove the stars and dots of the last picture on this screen
; (48K: one screen, bufno is always 0)
eraseStars:
        ld a,(starCnt)
        or a
        ret z
        ld (.sp+1),sp
        ld b,a                  ; list: entries grow down from STARLST+128,
        add a,a                 ; so the lowest is at low byte -2*count
        neg
        ld l,a
        ld h,high STARLST
        ld sp,hl
        xor a
.l:     pop hl
        ld (hl),a
        djnz .l
.sp:    ld sp,0
        ret

; plot all groups; the screen must be paged in. 192 T per visible star
drawStars:
        ld (.sp+1),sp
        ld hl,STARLST+128       ; 48K: the list is 128 bytes, entries grow down from its top
        ld sp,hl
        ld iy,STARS
        ld hl,STAROFS
        ld a,(starGroups)
.group: ld (.cnt+1),a
        ld a,(iy+1)
        ld ixh,a
        ld a,(iy+3)
        ld ixl,a
        ld bc,4
        add iy,bc
        DUP STARSPG
        ld a,(hl)
        inc l
        add a,ixl
        ld e,a
        ld a,(hl)
        inc l
        add a,ixh
        ld c,a
        ex de,hl                ; DE = STAROFS, L = y
        ld a,l
        and #7F
        ld l,a
        ld a,c
        rrca
        rrca
        rrca
        and 31
        ld b,a                  ; column
        ld a,l
        and #38
        add a,a
        add a,a
        or b
        ld b,a                  ; low byte of the cell
        ld a,l
        and 7
        ld h,a
        ld a,l
        rrca
        rrca
        rrca
        and #18
        or h
        or #40
        ld h,a                  ; page of the pixel line
        ld a,l
        rlca
        rlca
        and 1
        or #58
        ld l,b
        ld b,h
        ld h,a                  ; HL = attributes, B = pixel page
        ld a,(hl)
        cp SKY
        call nz,.other
        jr nz,1F
        ld h,b
        ld a,(hl)               ; the bright edge of a planet has the colour of open sky
        or a
        jr nz,1F
        ld a,c
        and 7
        ld c,a
        ld b,high BITS
        ld a,(bc)
        ld (hl),a
        push hl
1:      ex de,hl
        EDUP
.cnt:   ld a,0
        dec a
        jp nz,.group
        ld (dotPtr),sp          ; single dots are added to the list by plot
.sp:    ld sp,0
        ret
; number of entries in the finished list
endStars:
        ld a,(dotPtr)
        neg
        rrca
        and 127
        ld (starCnt),a
        ret
drawStars.other:
        cp DIRTY                ; an old picture that was hidden: clean the cell first
        ret nz
cleanCell:
        ld (hl),SKY
        ld a,b
        and #F8
        ld h,a
        xor a
        DUP 7
        ld (hl),a
        inc h
        EDUP
        ld (hl),a
        or a
        ret                     ; Z

; ---------------------------------------------------------------- random byte in A (HL lost)
rnd:    ld hl,(seed)
        ld a,h
        rra
        ld a,l
        rra
        xor h
        ld h,a
        ld a,l
        rra
        ld a,h
        rra
        xor l
        ld l,a
        xor h
        ld h,a
        ld (seed),hl
        ret

; ---------------------------------------------------------------- one picture
; viewFlags: what lies over the scene
VF_CROSS    EQU 1               ; crosshair and brackets
VF_DUST     EQU 2

flightFrame:
        call gameLogic
        call worldLogic
        call nextScreen
        call keepSky            ; carry = planets and clouds can stay as they are
        push af
        call hideOld
        call eraseStars
        pop af
        jr c,.sameSky
        ld a,(viewFlags)
        rra
        call nc,hideCross
        ld ix,SB_GALAXY
        call .sky
        ld ix,SB_NEB
        call .sky
        ld ix,SB_SUN
        call .sky
        ld a,(SB_SUN+SO_R)
        or a
        jr z,.night
        ld a,(SB_SUN+SB_SKIP)
        or a
        jr nz,.night
        call prepSun            ; its white-hot middle
        call drawBalls
.night:
        ld ix,SB_PLANET
        call .sky
        ld hl,drawSky.mode+1
        ld a,(hl)
        ld (hl),0
        or a
        ld hl,(dlist)
        jr z,.newSky
.sameSky:                       ; what was repaired is in the list already
        ld hl,(skyEnd)
        ld (dlist),hl
.newSky:
        ld (skyEnd),hl
        ld a,(ticks)
        ld (tick0),a
        ld hl,ORDER+1
.obj:   ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        inc hl
        ld a,d
        or a
        jr z,.objEnd
        push hl
        ld (curobj),de
        ld iyl,e
        ld iyh,d
        ld a,(iy+O_TYPE)
        dec a
        jr z,.model
        dec a
        jr z,.shot
        call prepBoom
        call nc,drawSky
        call drawBalls
        jr .next
.shot:  call drawShot
        jr .next
.model: call drawShip
.next:  pop hl
        jr .obj
.objEnd:
        ld a,(viewFlags)
        ld hl,dustMask
        and (hl)
        push af
        jr z,.nd
        ld a,(ticks)
        ld (tick0),a
.nd:    call drawStars
        pop af
        call nz,drawDust
        ld a,(boltPic)          ; bolt age, 0 = none to draw
        or a
        call nz,drawBolt
        ld a,(boltPic+2)
        or a
        call nz,drawBolt
        ld a,(viewFlags)
        rra
        jr nc,.nocross
        call crosshair
        ld de,(brkPos)
        ld a,(brkSize)
        ld c,a
        or a
        call nz,brackets
.nocross:
        call endStars
        call endList
        ld a,1
        ld (flipReq),a
        ld a,(border)
        out (#FE),a
        ret
.sky:   ld a,(ix+SB_SKIP)
        or a
        ret nz
        jp drawSky

hideCross:                      ; the marks of the crosshair do not stay when it is switched off
        ld a,DIRTY
        ld (CATT-32),a
        ld (CATT-1),a
        ld (CATT),a
        ret
