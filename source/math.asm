; ============================================================================
;  3D maths
;
;  Camera space: x right, y up, z into the screen, 16-bit signed. There is no
;  world matrix: everything that exists is simply turned around the pilot every
;  frame by three small angles (1/512 rad), using n*n/8 tables.
;  Bank 0 (models and their tables) must be paged in.
; ============================================================================

; A * C / 2 = DE - HL (both signed, |A|+|C| < 128)                      71 T
    MACRO MUL16
        ld d,a
        add a,c
        ld l,a
        ld h,high SQLO
        ld e,(hl)
        inc h
        ld a,d
        ld d,(hl)
        sub c
        ld l,a
        ld a,(hl)
        dec h
        ld l,(hl)
        ld h,a
    ENDM

; A = A * C / 32, H = high SQ8, uses B, E, L                            42 T
    MACRO MUL7
        ld b,a
        add a,c
        ld l,a
        ld e,(hl)
        ld a,b
        sub c
        ld l,a
        ld a,e
        sub (hl)
    ENDM

; ---------------------------------------------------------------- turning
; camYaw, camPitch, camRoll -> immediates of rotVec
setTurn:
        ld a,(camYaw)
        ld (rotVec.y0+1),a
        ld (rotVec.y1+2),a
        ld (rotVec.y1+11),a
        ld (rotVec.y3+2),a
        ld (rotVec.y3+11),a
        ld a,(camPitch)
        ld (rotVec.p0+1),a
        ld (rotVec.p1+2),a
        ld (rotVec.p1+11),a
        ld (rotVec.p3+2),a
        ld (rotVec.p3+11),a
        ld a,(camRoll)
        ld (rotVec.r0+1),a
        ld (rotVec.r1+2),a
        ld (rotVec.r1+11),a
        ld (rotVec.r3+2),a
        ld (rotVec.r3+11),a
        ld hl,camYaw
        or (hl)
        inc l
        or (hl)
        ret                     ; Z = the view does not turn at all

    MACRO ROTMUL                ; A = component -> HL = q(a-n), DE = q(a+n)
        ld d,a                  ; the angle n sits at +2 and +11
        add a,0
        ld l,a
        ld h,high SQLO
        ld e,(hl)
        inc h
        ld a,d
        ld d,(hl)
        sub 0
        ld l,a
        ld a,(hl)
        dec h
        ld l,(hl)
        ld h,a
    ENDM

; turn the vector at HL (x,y,z). An interrupt may hit while SP points into the
; vector, so the two bytes in front of a vector must be unused.   ~950 T for 3 axes
rotVec:
        ld (.sp+1),sp
        ld sp,hl
        pop ix                  ; x
        pop iy                  ; y
        pop bc                  ; z
.y0:    ld a,0                  ; ---- yaw:   x -= a*z, z += a*x
        or a
        jr z,.pitch
        ld a,c
        rla
        ld a,b
        adc a,0
.y1: ROTMUL
        or a
        sbc hl,de
        ex de,hl
        add ix,de
        ld a,ixl
        rla
        ld a,ixh
        adc a,0
.y3: ROTMUL
        ex de,hl
        or a
        sbc hl,de
        add hl,bc
        ld b,h
        ld c,l
.pitch:
.p0:    ld a,0                  ; ---- pitch: y -= a*z, z += a*y
        or a
        jr z,.roll
        ld a,c
        rla
        ld a,b
        adc a,0
.p1: ROTMUL
        or a
        sbc hl,de
        ex de,hl
        add iy,de
        ld a,iyl
        rla
        ld a,iyh
        adc a,0
.p3: ROTMUL
        ex de,hl
        or a
        sbc hl,de
        add hl,bc
        ld b,h
        ld c,l
.roll:
.r0:    ld a,0                  ; ---- roll:  x -= a*y, y += a*x
        or a
        jr z,.done
        ld a,iyl
        rla
        ld a,iyh
        adc a,0
.r1: ROTMUL
        or a
        sbc hl,de
        ex de,hl
        add ix,de
        ld a,ixl
        rla
        ld a,ixh
        adc a,0
.r3: ROTMUL
        ex de,hl
        or a
        sbc hl,de
        ex de,hl
        add iy,de
.done:  push bc
        push iy
        push ix
.sp:    ld sp,0
        ret

; ---------------------------------------------------------------- projection
; HL -> x,y,z. Carry = in front of the camera and not far outside of the view:
; pX, pY = position on the screen relative to its centre (8.8 in 24 bits, y down),
; pS = reciprocal mantissa, pN = shift; size of an object = pS << pN
project:
        ld e,(hl)
        inc l
        ld d,(hl)
        inc l
        ld c,(hl)
        inc l
        ld b,(hl)
        inc l
        ld a,(hl)
        inc l
        ld h,(hl)
        ld l,a                  ; DE = x, BC = y, HL = z
        ld a,h
        dec a
        cp 63
        ret nc                  ; behind, or closer than 256
        or a                    ; |x| < z ?
        sbc hl,de
        bit 7,h
        jr nz,.out
        add hl,de
        add hl,de
        bit 7,h
        jr nz,.out
        sbc hl,de
        or a                    ; |y| < z ?
        sbc hl,bc
        bit 7,h
        jr nz,.out
        add hl,bc
        add hl,bc
        bit 7,h
        jr nz,.out
        or a
        sbc hl,bc
        xor a
        bit 5,h                 ; scale up until z is in 8192..16383
        jr nz,.norm
.up:    inc a
        add hl,hl
        sla e
        rl d
        sla c
        rl b
        bit 5,h
        jr z,.up
.norm:  ld (pN),a
        add hl,hl
        add hl,hl
        ld l,h
        ld h,high RCS
        ld a,(hl)
        ld (pS),a
        push bc
        ld c,a
        call mulS               ; x * s / 256 is in 1/32 pixels
        call .fix
        ld (pX),hl
        ld (pX+2),a
        ld a,(pS)
        ld c,a
        pop hl
        xor a                   ; screen y grows downwards
        sub l
        ld e,a
        sbc a,a
        sub h
        ld d,a
        call mulS
        call .fix
        ld (pY),hl
        ld (pY+2),a
        scf
        ret
.out:   or a
        ret
.fix:   add hl,hl               ; 1/32 pixels -> A:H.L
        sbc a,a
        add hl,hl
        rla
        add hl,hl
        rla
        ret

; HL = DE (signed, |DE| < 16384) * C / 256
mulS:   ld hl,0
        DUP 8
        srl c
        jr nc,$+3
        add hl,de
        sra h
        rr l
        EDUP
        ret

; ---------------------------------------------------------------- which way does a face look?
; corners a,b,c on the screen: B = bx-ax, E = by-ay, C = cx-ax, D = cy-ay
; carry = visible (B*D > C*E). The products are compared by their logarithms.
winding:
        ld a,b
        xor d
        ld l,a                  ; sign of B*D
        ld a,c
        xor e
        xor l
        jp m,.diff
        push af                 ; sign of B*D
        ld a,b
        call logAbs
        ld b,a
        ld a,d
        call logAbs
        ld d,a
        ld a,c
        call logAbs
        ld c,a
        ld a,e
        call logAbs
        ld e,a
        pop af
        rla                     ; both negative: the smaller product wins
        jr c,.neg
        ld a,c
        add a,e
        ld c,a
        ld a,b
        add a,d
        ld b,a
        ld a,c
        sub b                   ; carry: C*E < B*D
        ret
.neg:   ld a,c
        add a,e
        ld c,a
        ld a,b
        add a,d
        sub c                   ; carry: |B*D| < |C*E|
        ret
.diff:  ld a,l                  ; B*D is the positive one: visible
        cpl
        rla
        ld a,64
        ret

; A = signed byte -> A = log table of |A| (129 entries at LOGT)
logAbs: push hl
        or a
        jp p,.p
        neg
.p:     ld hl,LOGT
        add a,l
        ld l,a
        adc a,h
        sub l
        ld h,a
        ld a,(hl)
        pop hl
        ret

