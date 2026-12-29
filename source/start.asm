; ============================================================================
;  Start (bank 5). This code runs once and lies where later the lists of the stars are
; ============================================================================
start:
        di
        ld sp,STACK
        call initSystem
        call testBus
        jp game

; does this machine have a floating bus? Look at it in the middle of the picture
testBus:
        ei
        halt
        in a,(31)               ; the beam is still above the picture: a port with
        cp 32                   ; nothing behind it reads #FF
        sbc a,a
        ld (hasJoy),a
        ret

; ---------------------------------------------------------------- start up
initSystem:
        ld hl,IM2TAB            ; interrupt mode 2: table filled with the ISR
        ld (hl),high isr        ; byte, isr is at #6C6C so the vector is isr
        ld de,IM2TAB+1
        ld bc,256
        ldir
        ld a,high IM2TAB
        ld i,a
        im 2
clearScreens:
        ld hl,#4000
        ld d,h
        ld e,l
        inc e
        ld bc,6143
        ld (hl),0
        ldir
        inc hl
        inc de
        ld bc,767
        ld (hl),SKY
        ldir
        xor a
        ld (DLIST),a
        ld (starCnt),a
        ret

