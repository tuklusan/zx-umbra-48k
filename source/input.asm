; ---------------------------------------------------------------- stick and buttons
; stX, stY = -63..63 (right, up), btn = bit 0 fire
readInput:
        ld b,0                  ; B = up, down, left, right, fire as Kempston bits
        ld a,(hasJoy)
        or a
        jr z,.nojoy
        in a,(31)
        and 31
        ld b,a
.nojoy: ld a,#DF                ; P O
        in a,(#FE)
        rra
        jr c,.k1
        set 0,b
.k1:    rra
        jr c,.k2
        set 1,b
.k2:    ld a,#FB                ; Q
        in a,(#FE)
        rra
        jr c,.k3
        set 3,b
.k3:    ld a,#FD                ; A
        in a,(#FE)
        rra
        jr c,.k4
        set 2,b
.k4:    ld a,#7F                ; space
        in a,(#FE)
        rra
        jr c,.k5
        set 4,b
.k5:    ld a,#EF                ; 6 7 8 (cursor keys), 0
        in a,(#FE)
        ld c,a
        bit 2,c
        jr nz,.k6
        set 0,b
.k6:    bit 4,c
        jr nz,.k7
        set 2,b
.k7:    bit 3,c
        jr nz,.k8
        set 3,b
.k8:    bit 0,c
        jr nz,.k9
        set 4,b
.k9:    ld a,#F7                ; 5
        in a,(#FE)
        bit 4,a
        jr nz,.kb
        set 1,b
.kb:    ld a,#7F                ; M = rocket, B = boost
        in a,(#FE)
        bit 2,a
        jr nz,.kc
        set 5,b
.kc:    bit 4,a
        jr nz,.kd
        set 6,b
.kd:    ld a,#BF                ; ENTER = boost, J or H = jump
        in a,(#FE)
        bit 0,a
        jr nz,.ke
        set 6,b
.ke:    and #18
        cp #18
        jr z,.kf
        set 7,b
.kf:    ld hl,btn
        ld a,(hl)
        ld (hl),b
        cpl
        and b
        ld (btnNew),a           ; pressed just now
        xor a
        bit 0,b
        jr z,.d1
        ld a,52
.d1:    bit 1,b
        jr z,.d2
        ld a,-52
.d2:    ld (stX),a
        xor a
        bit 3,b
        jr z,.d3
        ld a,52
.d3:    bit 2,b
        jr z,.d4
        ld a,-52
.d4:    ld (stY),a
        ret
