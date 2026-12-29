; ============================================================================
;  Flight logic (bank 0): steering, sky bodies, objects
; ============================================================================

worldLogic:
        call lamps
        call steer
        call turnWorld
        call moveSky
        call moveObjs
        jp sortObjs

; ---------------------------------------------------------------- stick -> turning
; The rates follow the stick with some inertia; a turn banks the ship, so the world
; rolls while the turn builds up and rolls back when it ends.
steer:
        ld a,(frameTicks)
        cp 5
        jr c,.dt
        ld a,4
.dt:    ld (dt),a
        ld hl,rateX
        ld a,(stX)
        call .rest
        ld hl,rateY
        ld a,(stY)
        call .rest
        ; ---- nobody steers and nothing turns any more: done
        ld hl,(stX)             ; and stY
        ld de,(rateX)
        ld bc,(rateY)
        ld a,h
        or l
        or d
        or e
        or b
        or c
        jr nz,.turn
        ld hl,(bank_)           ; (it may rest at 0..-7)
        ld c,7
        add hl,bc
        or h
        jr nz,.turn
        ld a,l
        cp 8
        jr nc,.turn
        xor a
        ld hl,camYaw
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),a
        ret
.rest:  or a                    ; the stick is let go: the last -7/256 would never fade because of
        ret nz                  ; the rounding, and the view would creep on for ever
        ld a,(hl)
        cp -7
        ret c
        inc hl
        ld a,(hl)
        inc a
        ret nz
        ld (hl),a
        dec hl
        ld (hl),a
        ret
.turn:  ld a,(stX)
        call .curve
        ld (.tgX+1),hl
        ld a,(stY)
        call .curve
        ld (.tgY+1),hl
        ld a,(dt)
        ld b,a
.tick:  push bc
        ld hl,(rateX)
.tgX:   ld de,0
        call follow8
        ld (rateX),hl
        ex de,hl
        ld hl,(accX)
        add hl,de
        ld (accX),hl
        ; bank = 20 * rate; the difference to the bank we have fades by 1/8 per tick
        ld h,d
        ld l,e
        add hl,hl
        add hl,hl
        add hl,de
        add hl,hl
        add hl,hl
        ld de,(bank_)
        or a
        sbc hl,de
        sra h
        rr l
        sra h
        rr l
        sra h
        rr l
        ex de,hl
        add hl,de
        ld (bank_),hl
        ld hl,(accR)
        add hl,de
        ld (accR),hl
        ld hl,(rateY)
.tgY:   ld de,0
        call follow8
        ld (rateY),hl
        ex de,hl
        ld hl,(accY)
        add hl,de
        ld (accY),hl
        pop bc
        djnz .tick
        ; whole units turn the view, the fractions stay for the next frame
        ld hl,accX
        ld de,camYaw
        call .whole
        ld hl,accY
        inc e
        call .whole
        ld hl,accR
        inc e
.whole: ld a,(hl)
        ld (hl),0
        inc hl
        ld c,a
        ld a,(hl)
        ld (hl),0
        dec hl
        bit 7,c                 ; round to nearest, keep the signed rest
        jr z,.w1
        inc a
        inc hl
        ld (hl),#FF
        dec hl
.w1:    ld (hl),c
        cp 64                   ; limit +-60
        jr c,.w3
        cp -60
        jr nc,.w3
        rla
        ld a,60
        jr nc,.w3
        ld a,-60
.w3:    ld (de),a
        ret
.curve: ; A -> HL = rate in 8.8 units per tick: A*(24+|A|)*0.45, so small moves are fine
        ld c,a
        or a
        jp p,.cp
        neg
.cp:    add a,24
        ld b,a
        ld a,c
        ld c,b
        ld hl,0                 ; HL = A * C, A signed
        ld e,a
        rla
        sbc a,a
        ld d,a
        ld b,7
.cm:    srl c
        jr nc,.cn
        add hl,de
.cn:    sla e
        rl d
        djnz .cm
        sra h                   ; /2
        rr l
        ret
; HL += (DE - HL) / 8
follow8:
        ex de,hl
        or a
        sbc hl,de
        sra h
        rr l
        sra h
        rr l
        sra h
        rr l
        add hl,de
        ret

; ---------------------------------------------------------------- everything turns around us
turnWorld:
        call setTurn
        ld (turning),a
        ld a,(OBJS+O_TYPE)      ; the way to the station on the screen
        or a
        jr nz,.near
        ld hl,wayDir
        call project
        ld a,0
        jr nc,.hid
        ld hl,(pX+1)
        ld de,128
        add hl,de
        ld b,l
        ld a,h
        ld hl,(pY+1)
        ld e,VLINES/2
        add hl,de
        ld c,l
        or h
        jr nz,.off
        ld a,c
        cp VLINES
        jr nc,.off
        ld (wayScr),bc
        ld a,5
        jr .hid
.off:   xor a
.hid:   ld (waySeen),a
.near:
        ld a,(turning)
        or a
        jr z,.light
        ld a,(camYaw)           ; stars: 0.375 pixels per unit
        neg
        call .px
        push hl
        ld a,(camPitch)
        call .px
        ex de,hl
        pop hl
        call moveStars
.light: ld hl,sunDir+1          ; light of the ships: 15/16 of the high bytes
        ld de,lightX
        ld b,3
.li:    ld a,(hl)
        inc hl
        inc hl
        ld c,a
        sra a
        sra a
        sra a
        sra a
        neg
        add a,c
        ld (de),a
        inc e
        djnz .li
        ld a,(turning)
        or a
        ret z
        ld hl,wayDir
        jp rotVec
.px:    ld l,a                  ; A * 96
        rla
        sbc a,a
        ld h,a
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        DUP 5
        add hl,hl
        EDUP
        ret

; ---------------------------------------------------------------- sky bodies
SB_KIND     EQU 16              ; 0 = unused
SB_RAD      EQU 17              ; radius in pixels
SB_POS      EQU 20              ; direction, 16128 = 1.0 (the word in front stays unused)
SB_LAST     EQU 26              ; radius for which the rest was worked out last time, 0 = not yet
SB_SEEN     EQU 27              ; the same, or 0 when the body is not in view
SB_SKIP     EQU 28              ; <> 0: nothing to draw, it is on the screen already
SB_SIZE     EQU 32
SB_NEB      EQU SKYOBJ
SB_SUN      EQU SKYOBJ+SB_SIZE
SB_PLANET   EQU SKYOBJ+2*SB_SIZE
SB_GALAXY   EQU SKYOBJ+3*SB_SIZE
sunDir      EQU SB_SUN+SB_POS   ; the light comes from the sun

moveSky:
        ld ix,SB_NEB
        call .body
        ld ix,SB_GALAXY
        call .body
        ld ix,SB_SUN
        call .body
        ld ix,SB_PLANET
.body:  ld a,(ix+SB_KIND)
        or a
        ret z
        ld a,(turning)
        or a
        jr nz,.new
        ld a,(ix+SB_RAD)        ; nothing turned: everything is still there from last time
        cp (ix+SB_LAST)
        ld a,(ix+SB_SEEN)
        jr z,.same              ; (the flash of an explosion may have switched it off)
.new:   ld a,(ix+SB_RAD)
        ld (ix+SB_LAST),a
        push ix
        ld a,ixl
        add a,SB_POS
        ld l,a
        ld a,ixh
        ld h,a
        push hl
        ld a,(turning)
        or a
        call nz,rotVec
        pop hl
        pop ix
        call project
        sbc a,a
        and (ix+SB_RAD)
        ld (ix+SB_SEEN),a
.same:  ld (ix+SO_R),a
        ret z
        ld hl,(pX+1)
        ld de,128
        add hl,de
        ld (ix+SO_CX),l
        ld (ix+SO_CX+1),h
        ld hl,(pY+1)
        ld de,VLINES/2
        add hl,de
        ld (ix+SO_CY),l
        ld (ix+SO_CY+1),h
        ; ---- step through the map: towards the sun = left side of the map
        bit 3,(ix+SO_FLAGS)     ; clouds have one size only
        ret nz
        ld l,(ix+SO_R)
        ld h,high RSTEP
        ld a,(hl)               ; scale of the map for this radius
        ld (.k+1),a
        bit 0,(ix+SO_FLAGS)
        jr nz,.disc
        call .glow              ; a glow does not roll
        ld (ix+SO_DVX),0
        ld (ix+SO_DVX+1),0
        ret
.glow:  ld e,a                  ; A * 63 (1.0 of the unit vectors)
        ld d,0
        ld h,a
        ld l,d
        srl h
        rr l
        srl h
        rr l
        or a
        sbc hl,de
        call .scale
        ld (ix+SO_DUX),l
        ld (ix+SO_DUX+1),h
        ret
.disc:  ld h,high SQLO          ; length of the sun's direction on the screen
        ld a,(sunDir+1)
        ld l,a
        ld c,(hl)
        inc h
        ld b,(hl)
        ld a,(sunDir+3)
        ld l,a
        ld d,(hl)
        dec h
        ld e,(hl)
        ex de,hl
        add hl,bc
        srl h
        rr l
        srl h
        rr l                    ; (x*x+y*y)/32: 124 = 1.0
        bit 7,l
        jr z,.norm
        ld l,127
.norm:  ld a,l
        cp 32
        jr nc,.n1
        ld a,32
.n1:    sub 32
        ld hl,NORMT
        add a,l
        ld l,a
        adc a,h
        sub l
        ld h,a
        ld e,(hl)
.k:     ld h,0
        call mul8
        add hl,hl               ; H = K / length
        ld a,h
        jr nc,.kok
        ld a,255
.kok:
        ld (.kn+1),a
        ld de,(sunDir)
        call .comp
        ld (ix+SO_DUX),l
        ld (ix+SO_DUX+1),h
        ld de,(sunDir+2)
        call .comp
        ld (ix+SO_DVX),l
        ld (ix+SO_DVX+1),h
        ret
.comp:  xor a                   ; -DE * K
        sub e
        ld e,a
        sbc a,a
        sub d
        ld d,a
.kn:    ld c,0
        call mulS
        sra h
        rr l                    ; planet map radius 13, not 26
.scale: ld a,(ix+SO_R)
        cp 27
        jr c,.s1
        sra h
        rr l
        sra h
        rr l
.s1:    sra h
        rr l
        ret

; HL = H * E
mul8:   ld d,0
        ld l,d
        DUP 8
        add hl,hl
        jr nc,$+3
        add hl,de
        EDUP
        ret

; ---------------------------------------------------------------- lamps and engines of the ships
lamps:  ld a,(ticks)
        ld c,a
        rrca
        rrca
        and 3                   ; chase lights: one of three
        ld hl,FTAB+FT_LAMP
        ld b,3
.l:     ld (hl),0
        jr nz,.o
        ld (hl),255
.o:     inc l
        dec a
        djnz .l
        ld a,c                  ; two that blink in turns
        and 16
        jr z,.b
        ld a,255
.b:     ld (hl),a
        inc l
        cpl
        ld (hl),a
        inc l
        ld (hl),255
        ld a,255
        ld (FTAB+61),a
        bit 1,c                 ; the engines flicker
        jr z,.e
        ld a,#D7
.e:     ld (engine),a
        ret

; ---------------------------------------------------------------- objects
moveObjs:
        ld a,VF_DUST
        ld (dustMask),a
        ld iy,OBJS
        ld b,NOBJ
.next:  ld a,(iy+O_TYPE)
        or a
        jp z,.free
        push bc
        ld (curobj),iy
        ld a,(turning)
        or a
        jr z,.still
        LEA O_POS
        call rotVec
        ld iy,(curobj)
        ld a,(iy+O_SCALE)       ; nobody sees how it is turned? then do not bother
        or (iy+O_FIXED)
        jr z,.still
        ld a,(iy+O_TYPE)
        cp OT_BOOM
        jr z,.still
        ld a,(iy+O_SPIN)        ; what tumbles does not have to follow our turn exactly
        dec a
        jp p,.still
        LEA O_NOSE
        call rotVec
        ld iy,(curobj)
        ld a,(iy+O_TYPE)        ; a ball needs its direction only
        dec a
        jr nz,.still
        LEA O_UP
        call rotVec
        ld iy,(curobj)
        bit 7,(iy+O_SPIN)       ; the station keeps its third axis as well
        jr z,.still
        LEA O_DU
        call rotVec
        ld iy,(curobj)
.still: ld a,(iy+O_SPEED)
        or a
        call nz,flyObj
        ld a,(iy+O_AI)
        or a
        call nz,turnObj
        ld a,(iy+O_SPIN)
        or a
        call nz,spinObj
        ; ---- we fly along z
        ld l,(iy+O_POS+4)
        ld h,(iy+O_POS+5)
        ld de,(ownStep)
        or a
        sbc hl,de
        ld (iy+O_POS+4),l
        ld (iy+O_POS+5),h
        ; ---- on the screen?
        LEA O_POS
        call project
        ld (iy+O_SCALE),0
        jr nc,.done
        ld a,(iy+O_TYPE)
        dec a
        jr z,.model
        dec a
        ld c,1                  ; plasma ball: 60 units across
        jr z,.ball
        xor a
        ld (dustMask),a
        ld a,(iy+O_AGE)         ; explosion: age -> way of its puffs, size of its fire
        rrca
        rrca
        and 15
        ld hl,boomWay
        add a,l
        ld l,a
        ld c,(hl)
        push hl
        call .radius
        pop hl
        ld a,(iy+O_SCALE)
        ld (iy+O_WAY),a
        set 4,l
        ld c,(hl)
        call .radius
        ld a,(iy+O_AGE)
        cp 34
        jr nc,.done
        ld a,(iy+O_SCALE)
        cp 20
        jr c,.done
        xor a                   ; the flash outshines the nebula and the galaxy
        ld (SB_NEB+SO_R),a
        ld (SB_GALAXY+SO_R),a
        jr .done
.ball:  ld a,10                 ; (shots: 10 pixels at most)
        call .capped
        jr .done
.model: call scaleObj
.done:  pop bc
.free:  ld de,O_SIZE
        add iy,de
        dec b
        jp nz,.next
        ret
        ; ---- O_SCALE = radius in pixels = C * (pS << pN) / 128, but at most 2.5 * C: a fire close
        ; to us must not cost too much, and it still grows and burns down like the others
.radius:
        ld a,c
        srl a
        add a,c
        add a,c
.capped:
        ld (.max+1),a
        ld a,(pS)
        ld e,a
        ld d,0
        ld hl,0
        ld b,5
.rm:    srl c
        jr nc,.ra
        add hl,de
.ra:    ex de,hl
        add hl,hl
        ex de,hl
        djnz .rm
        ld a,(pN)
        sub 7
.rs:    srl h
        rr l
        inc a
        jr nz,.rs
        ld a,h
        or a
.max:   ld a,0
        jr nz,.rok
        cp l
        jr c,.rok
        ld a,l
.rok:   cp 1
        adc a,0
        ld (iy+O_SCALE),a
        jp scaleObj.place
        ALIGN 32
boomWay:  DB 1,3,5,7,8,9,10,11,12,12,13,13,14,14,15,15
boomSize: DB 5,8,10,12,13,14,14,14,13,12,10,8,6,4,2,1 ; read as boomWay+16 (set 4,l above): without it the fire size came from flyObj code bytes, up to scale 197

; position += nose * speed
flyObj: ld c,a
        ld a,(dt)
        ld b,a
        xor a
.m:     add a,c
        djnz .m
        ld c,a                  ; at most 64
        ld a,(iy+O_NOSE+1)
        call .part
        ld e,(iy+O_POS)
        ld d,(iy+O_POS+1)
        add hl,de
        ld (iy+O_POS),l
        ld (iy+O_POS+1),h
        ld a,(iy+O_NOSE+3)
        call .part
        ld e,(iy+O_POS+2)
        ld d,(iy+O_POS+3)
        add hl,de
        ld (iy+O_POS+2),l
        ld (iy+O_POS+3),h
        ld a,(iy+O_NOSE+5)
        call .part
        ld e,(iy+O_POS+4)
        ld d,(iy+O_POS+5)
        add hl,de
        ld (iy+O_POS+4),l
        ld (iy+O_POS+5),h
        ret
.part:  MUL16
        ex de,hl
        or a
        sbc hl,de
        bit 0,(iy+O_FAST)
        jr nz,.fast
        add hl,hl               ; /32
        add hl,hl
        add hl,hl
        ld a,h
        ld l,a
        rla
        sbc a,a
        ld h,a
        ret
.fast:  DUP 3                   ; four times as much
        sra h
        rr l
        EDUP
        ret

; the ship's own turning: nose and up change by a constant step per tick (see think)
turnObj:
        ld a,(dt)
        ld b,a
.tick:  LEA O_DN
        ex de,hl
        LEA O_NOSE
        DUP 3
        ld a,(de)
        add a,(hl)
        ld (hl),a
        inc l
        inc e
        ld a,(de)
        adc a,(hl)
        ld (hl),a
        inc l
        inc e
        EDUP
        inc l                   ; up follows two bytes behind nose
        inc l
        DUP 3
        ld a,(de)
        add a,(hl)
        ld (hl),a
        inc l
        inc e
        ld a,(de)
        adc a,(hl)
        ld (hl),a
        inc l
        inc e
        EDUP
        dec b
        jp nz,.tick
        ret

; tumbling rocks turn around their right axis, the station (bit 7) around its nose
spinObj:
        and #7F
        ld c,a
        ld a,(dt)
        ld b,a
        xor a
.m:     add a,c
        djnz .m
        ld c,a
        bit 7,(iy+O_SPIN)
        ld de,O_UP*256+O_NOSE   ; nose += up * s, up -= nose * s
        jr z,.go
        ld de,O_DU*256+O_UP     ; up += right * s, right -= up * s
.go:    push de
        call .add
        pop de
        ld a,d
        ld d,e
        ld e,a
        ld a,c
        neg
        ld c,a
.add:   ld a,iyl                ; vector E += vector D * C / 64
        add a,e
        ld e,a
        ld a,iyl
        add a,d
        inc a
        ld l,a
        ld b,3
.c:     push bc
        push hl
        push de
        ld a,iyh
        ld h,a
        ld a,(hl)
        MUL16
        ex de,hl
        or a
        sbc hl,de
        add hl,hl
        add hl,hl
        add hl,hl
        pop de
        ld a,iyh
        ld d,a
        ld a,(de)
        add a,l
        ld (de),a
        inc e
        ld a,(de)
        adc a,h
        ld (de),a
        inc e
        pop hl
        inc l
        inc l
        pop bc
        djnz .c
        ret

LODSCALE    EQU 22              ; smaller ships use their simple version
LODSCALE2   EQU 34              ; and all but the nearest one up to this size
; O_SCALE from pS, pN and the model's size; copies the centre
scaleObj:
        ld a,(iy+O_MODEL)
        add a,a
        add a,low modelTab
        ld l,a
        ld h,high modelTab
        jr nc,.mt
        inc h
.mt:    ld e,(hl)
        inc hl
        ld d,(hl)
        ld a,(de)               ; lattice step = 2016 >> m
        inc de
        inc de
        dec a
        ld b,a
        ld a,(de)
        ld c,a                  ; largest scale the model allows
        ld a,(pN)
        sub b
        ld b,a                  ; scale = pS << (pN - m + 1)
        ld a,(pS)
        jr z,.lim
        jp p,.up
.dn:    srl a
        inc b
        jr nz,.dn
        adc a,0
        jr .lim
.up:    add a,a
        jr c,.max
        djnz .up
.lim:   cp c
        jr nc,.max
        cp 46
        jr c,.ok
        ld a,45
        jr .ok
.max:   ld a,c
        cp 46
        jr c,.ok
        ld a,45
.ok:    ld (iy+O_SCALE),a
        ld c,(iy+O_MODEL)       ; far away: the simple version
        cp LODSCALE
        ld a,c
        adc a,0
        ld (iy+O_DRAW),a
.place: ld a,(iy+O_POS+5)
        ld (iy+O_ZKEY),a
        ld hl,(pX)
        ld (iy+O_SX),l
        ld (iy+O_SX+1),h
        ld a,(pX+2)
        ld (iy+O_SX+2),a
        ld hl,(pY)
        ld (iy+O_SY),l
        ld (iy+O_SY+1),h
        ld a,(pY+2)
        ld (iy+O_SY+2),a
        ret

; list of visible objects in ORDER, farthest first: address low, high; ends with 0,0
sortObjs:
        ld iy,OBJS
        ld hl,ORDER
        ld bc,NOBJ*256
.next:  ld a,(iy+O_TYPE)
        or a
        jr z,.skip
        ld a,(iy+O_SCALE)
        or a
        jr z,.skip
        ld a,(iy+O_ZKEY)        ; insert: entries are key, low, high
        ld d,a
        push bc
        push hl
        ld a,c
        or a
        jr z,.put
        ld b,a
.cmp:   dec hl
        dec hl
        dec hl
        ld a,(hl)
        cp d
        jr nc,.after            ; that one is farther away: stay behind it
        push de                 ; move it back by one
        ld d,h
        ld e,l
        inc de
        inc de
        inc de
        ldi
        ldi
        ldi
        dec hl
        dec hl
        dec hl
        pop de
        inc bc                  ; (LDI counted BC down by 3)
        inc bc
        inc bc
        djnz .cmp
        jr .put
.after: inc hl
        inc hl
        inc hl
.put:   ld (hl),d
        inc hl
        ld a,iyl
        ld (hl),a
        inc hl
        ld a,iyh
        ld (hl),a
        pop hl
        inc hl
        inc hl
        inc hl
        pop bc
        inc c
.skip:  ld de,O_SIZE
        add iy,de
        djnz .next
        ld (hl),255
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0
        ; ---- only the nearest ship is worth the full model (unless the others are large as well),
        ; and none of them while there is an explosion
        ld a,(dustMask)
        xor VF_DUST
        rlca
        rlca
        rlca
        inc a
        ld c,a
.lod:   dec hl
        dec hl
        dec hl                  ; page of an object, from the last one on
        ld a,l
        cp low ORDER
        ret c
        ld a,(hl)
        ld iyh,a
        dec hl
        ld a,(hl)
        ld iyl,a
        inc hl
        ld a,(iy+O_TYPE)
        dec a
        jr nz,.lod
        dec c
        jr z,.lod
        ld a,(iy+O_SCALE)
        cp LODSCALE2
        jr nc,.lod
        ld a,(iy+O_MODEL)
        cp MD_STATION
        jr z,.lod
        inc a
        ld (iy+O_DRAW),a
        jr .lod
