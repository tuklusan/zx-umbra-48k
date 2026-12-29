; ============================================================================
;  Pilots: how the other ships fly (bank 6)
;
;  Every fourth picture a ship thinks: it looks where we are, decides where it
;  wants to point its nose, and gets a small constant change of its nose and up
;  vectors for the ticks until it thinks again. The ship rolls until its up vector
;  points into the turn and pulls: it banks like an aeroplane.
; ============================================================================
AI_NONE     EQU 0
AI_CRUISE   EQU 1               ; minds its own business
AI_ATTACK   EQU 2
AI_EVADE    EQU 3               ; breaks away after a pass
AI_FLEE     EQU 4
AI_HOMING   EQU 5               ; our missile
WAITDIST    EQU 24              ; * 256: so far away a ship waits while another one attacks
BUSYDIST    EQU 13              ; ... or is so near

; HL -> x,y,z. VT = unit vector in that direction (16128 = 1), A = largest coordinate / 256
aimAt:  ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
aimVec: push hl                 ; DE = x, BC = y, HL = z
        ld a,h
        rla
        jr nc,.p1
        ld a,h
        cpl
        ld h,a
.p1:    ld a,d
        rla
        ld a,d
        jr nc,.p2
        cpl
.p2:    cp h
        jr c,.m1
        ld h,a
.m1:    ld a,b
        rla
        ld a,b
        jr nc,.p3
        cpl
.p3:    cp h
        jr c,.m2
        ld h,a
.m2:    ld a,h                  ; largest |high byte|
        pop hl
        ld (.dist+1),a
.up:    cp 32                   ; double it until it fills the byte
        jr nc,.full
        add a,a
        jr nz,.nz
        inc a
.nz:    add hl,hl
        sla e
        rl d
        sla c
        rl b
        jr .up
.full:  ld a,h
        ld (.z+1),a
        ld a,b
        ld (.y+1),a
        ld a,d
        ld (.x+1),a
        ld l,h                  ; sum of the squares / 8
        ld h,high SQLO
        ld c,(hl)
        inc h
        ld b,(hl)
        ld h,high SQLO
        ld a,(.y+1)
        ld l,a
        ld a,(hl)
        inc h
        ld h,(hl)
        ld l,a
        add hl,bc
        ld b,h
        ld c,l
        ld l,d
        ld h,high SQLO
        ld a,(hl)
        inc h
        ld h,(hl)
        ld l,a
        add hl,bc
        srl h
        rr l
        srl h
        rr l
        srl h
        rr l
        ld h,high invTab
        ld c,(hl)
.x:     ld a,0
        call .mul
        ld (VT),hl
.y:     ld a,0
        call .mul
        ld (VT+2),hl
.z:     ld a,0
        call .mul
        ld (VT+4),hl
.dist:  ld a,0
        ret
.mul:   MUL16                   ; A * C * 8
        ex de,hl
        or a
        sbc hl,de
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ret

; ---- small vector kit: three words each, 16128 = 1; a vector never crosses a page
; A = vector at HL . vector at DE, 62 = 1; right for lengths up to 1.3                  ~420 T
dot:    inc l
        inc e
        ld b,3
        exx
        ld h,high SQ8
        ld d,0
        exx
.l:     ld a,(de)
        inc e
        inc e
        sra a                   ; (half of one of them keeps the sum below 128)
        exx
        ld c,a
        exx
        ld a,(hl)
        inc l
        inc l
        exx
        MUL7
        add a,d
        ld d,a
        exx
        djnz .l
        exx
        ld a,d
        exx
        ret

; make up of IY perpendicular to nose
square: LEA O_UP
        ex de,hl
        LEA O_NOSE
; take the part along the unit vector at HL out of the vector at DE; A = that part, 62 = 1
across: push hl
        push de
        call dot
        pop de
        pop hl
        push af
        neg
        call nz,addVec
        pop af
        ret

; pull the length of the vector at HL towards 1
unit:   push hl                 ; a vector that has grown far past 1 first halves:
        inc l                   ; dot overflows there and would grow it further
        ld b,3
.chk:   ld a,(hl)
        inc l
        inc l
        add a,80
        cp 160
        jr nc,.halve
        djnz .chk
        pop hl
        jr .pull
.halve: pop hl
        push hl
        ld b,3
.h1:    inc l
        sra (hl)
        dec l
        rr (hl)
        inc l
        inc l
        djnz .h1
        pop hl
        jr unit
.pull:  ld d,h
        ld e,l
        push hl
        call dot
        pop hl
        ld d,h
        ld e,l
        sub 61
        sra a
        neg
        ret z
; vector at DE += vector at HL * A / 64 (they may be the same)                          ~690 T
addVec: inc l
        ld b,3
        exx
        ld c,a
        exx
.l:     ld a,(hl)
        inc l
        inc l
        exx
        MUL16
        ex de,hl
        or a
        sbc hl,de
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,l
        exx
        ex de,hl
        add a,(hl)
        ld (hl),a
        inc l
        exx
        ld a,h
        exx
        adc a,(hl)
        ld (hl),a
        inc l
        ex de,hl
        djnz .l
        ret

; new O_DN, O_DU: turn the nose of IY towards VT, the faster the further it has to go. Both vectors
; only move at right angles to themselves and so keep their length: what lies along the up vector is
; done by pulling the nose up (or down), and the rest makes the ship roll until it can pull.
turnTo: LEA O_NOSE
        ld de,VT
        call across
        push af                 ; cosine of the angle to go
        LEA O_UP
        ld de,VT
        call across             ; A = part to pull, VT = part to roll
        pop bc
        bit 7,b                 ; it looks the other way: pull up in any case
        jr z,.ahead
        sub b
.ahead: sra a
        ld c,a
        ld a,60                 ; both times 1 + (1 - cosine) / 2
        sub b
        sra a
        push af
        ld h,high SQ8
        MUL7
        sra a
        add a,c
        sra a
        pop bc
        push af                 ; 16 * pull
        ld a,b
        ld hl,VT
        ld d,h
        ld e,l
        call addVec
        push iy                 ; per tick: up += (2 * roll - nose * pull) / 64, nose += (roll + up * pull) / 64
        ld hl,VT
        ld b,3
.c:     ld e,(hl)
        inc l
        ld d,(hl)
        inc l
        sra d
        rr e
        ld (iy+O_DU),e
        ld (iy+O_DU+1),d
        sra d
        rr e
        ld (iy+O_DN),e
        ld (iy+O_DN+1),d
        inc iy
        inc iy
        djnz .c
        pop iy
        LEA O_DU
        ex de,hl
        LEA O_NOSE
        pop af
        push af
        neg
        call addVec
        LEA O_DN
        ex de,hl
        LEA O_UP
        pop af
        call addVec
        LEA O_DN
        ld b,6
.s:     ld e,(hl)
        inc l
        ld a,(hl)
        DUP 4
        sra a
        rr e
        EDUP
        ld (hl),a
        dec l
        ld (hl),e
        inc l
        inc l
        djnz .s
        ret

; ---------------------------------------------------------------- one ship thinks (IY)
think:  LEA O_NOSE
        call unit
        call square
        LEA O_UP
        call unit
        LEA O_POS
        call aimAt
        ld (iy+O_DIST),a
        LEA O_NOSE
        ld de,VT
        call dot
        ld (cosine),a           ; -62 = it points straight at us
        ld a,(iy+O_AI)
        cp AI_ATTACK
        jr z,.attack
        cp AI_EVADE
        jp z,.evade
        cp AI_FLEE
        jp z,.away
        ; ---- cruise: straight on
        LEA O_DN
        ld b,12
        xor a
.z:     ld (hl),a
        inc l
        djnz .z
        ret
.attack:
        ld a,(iy+O_DIST)
        cp 6                    ; close enough: break away
        ld b,50
        jr c,.break
.far:   cp WAITDIST             ; they attack one after the other: is a mate nearer and on its way to us?
        jr nc,.aim
        ld c,a
        ld ix,OBJS+O_SIZE
        ld de,O_SIZE
        ld b,3
.mate:  ld a,(ix+O_TYPE)
        dec a
        jr nz,.nomate
        ld a,(ix+O_SIDE)
        or a
        jr z,.nomate
        ld a,(ix+O_DIST)
        cp c
        jr c,.first
        jr nz,.nomate
        ld a,ixl                ; just as near: the one with the lower number goes first
        cp iyl
        jr nc,.nomate
        ld a,c
.first:
.close: cp BUSYDIST             ; it is close to us, even if it has just broken away
        jr c,.wait
        ld a,(ix+O_AI)
        cp AI_ATTACK
        jr z,.wait
.nomate:
        add ix,de
        djnz .mate
        jr .aim
.wait:  ld b,128+30             ; not our turn yet: a curve around the enemy (bit 7 says so)
.break: ld (iy+O_AI),AI_EVADE
        call rnd
        and 63
        add a,b
        ld (iy+O_TIMER),a
        jr .away
.aim:   call negVT              ; towards us
        call .guns
        jp turnTo
.evade: ld a,(iy+O_TIMER)
        ld c,a
        sub 8
        jr c,.again
        ld (iy+O_TIMER),a
        xor c                   ; is bit 7 used up?
        rla
        jr nc,.away
.again: ld (iy+O_AI),AI_ATTACK
        jr .aim
.away:  ld a,(iy+O_TIMER)       ; VT points away from us already
        rla
        jp nc,turnTo
        ld hl,VT+5              ; straight away in front of our guns would be dull, and unwise: a curve
        ld b,3
.half:  sra (hl)
        dec l
        rr (hl)
        dec l
        djnz .half
        LEA O_UP
        ld de,VT
        ld a,32
        call addVec
        jp turnTo
        ; ---- fire when it points at us
.guns:  ld a,(iy+O_GUN)
        or a
        ret nz
        ld a,(cosine)
        cp -57
        ret nc                  ; (as unsigned: -62..-58 are below)
        cp 128
        ret c
        ld a,(iy+O_DIST)
        cp 27
        ret nc
        call rnd
        and 31
        ld b,a
        ld a,(gunPause)
        add a,b
        ld (iy+O_GUN),a
        jp enemyShot

negVT:  ld hl,VT
        ld b,3
.l:     xor a
        sub (hl)
        ld (hl),a
        inc hl
        ld a,0
        sbc a,(hl)
        ld (hl),a
        inc hl
        djnz .l
        ret

; ---------------------------------------------------------------- free record among slots 4..7
; Z = none, otherwise DE -> cleared record (IY stays)
newThing:
        ld hl,OBJS+4*O_SIZE
        ld b,4
        jr newSlot
newShip:
        ld hl,OBJS+O_SIZE
        ld b,3
newSlot:
.l:     ld a,(hl)
        or a
        jr z,.free
        ld a,l
        add a,O_SIZE
        ld l,a
        jr nc,.nc
        inc h
.nc:    djnz .l
        xor a
        ret
.free:  push hl
        ld b,O_SIZE
.c:     ld (hl),0
        inc hl
        djnz .c
        pop de
        ld a,1
        or a
        ret

; a plasma ball from ship IY towards us (VT = direction)
enemyShot:
        call newThing
        ret z
        push de
        LEA O_POS
        ld a,e
        add a,O_POS
        ld e,a
        ld bc,6
        ldir
        ld a,e
        add a,O_NOSE-O_POS-6
        ld e,a
        ld hl,VT
        ld bc,6
        ldir
        bit 7,(iy+O_POS+5)      ; somebody in our back does not see so well: many shots fly past,
        jr z,.sure              ; and we see them go
        call rnd
        ld b,a
        ld h,d
        ld a,e
        sub 5
        ld l,a
        call .stray
        call .stray
.sure:  ; ---- good pilots aim ahead of us: the ball needs dist/48 ticks, we fly 12 per tick
        ld a,(danger)
        ld c,a
        call rnd
        and 3
        cp c
        jr nc,.nolead
        pop hl
        push hl
        ld a,l
        add a,O_NOSE+5
        ld l,a
        ld a,(hl)
        add a,14
        jp p,.lok
        cp 64
        jr c,.lok
        ld a,63
.lok:   ld (hl),a
.nolead:
        pop hl
        ld (hl),OT_SHOT
        ld a,l
        add a,O_STYLE
        ld l,a
        ld (hl),#43
        add a,O_SPEED-O_STYLE
        ld l,a
        ld (hl),12
        add a,O_FIXED-O_SPEED
        ld l,a
        ld (hl),a               ; (not 0)
        add a,O_BLIP-O_FIXED
        ld l,a
        ld (hl),0
        add a,O_FAST-O_BLIP
        ld l,a
        ld (hl),1
        ld a,SFX_SHOT
        jp sfx
.stray: ld a,b                  ; -16..15
        and 31
        sub 16
        add a,(hl)
        ld (hl),a
        inc l
        inc l
        rrc b
        rrc b
        rrc b
        ret
