; ============================================================================
;  Launch, docking and hyperspace tunnel, generated (48K: no whirl/corridor art)
;  Concentric bands by cell distance from the centre, colours cycling.
; ============================================================================
BANDS       EQU 18
HOLE        EQU 31

; A = 0 launch, 1 docking (corridor replacement)
corridor:
        ld a,40
        jr tunnelRun
; hyperspace
whirl:
        ld a,90
tunnelRun:
        ld (.frames+1),a
        ld a,DIRTY
        call viewFill
        call tunDraw
.frames: ld b,0
.frame: push bc
        halt
        call tunCycle
        pop bc
        djnz .frame
        ; leave the view dirty for hideOld, clear lists like the old tunnelEnd
        ld a,DIRTY
        call viewFill
        xor a
        ld (DLIST),a
        ld (starCnt),a
        ret

; band number per cell into POLYBUF (32x16), from squared distance to centre
tunDraw:
        ld hl,POLYBUF
        ld d,0                  ; row
.row:   ld e,0                  ; col
.col:   ld a,e
        sub 16
        jr nc,.px
        neg
.px:    ld c,a                  ; |dx| cells
        ld a,d
        sub 8
        jr nc,.py
        neg
.py:    add a,a                 ; |dy|*2, cells are taller than wide in effect
        cp c
        jr nc,.mx
        ld a,c
.mx:    ; A = ring 0..15ish; store band
        and 15
        ld (hl),a
        inc hl
        inc e
        ld a,e
        cp 32
        jr nz,.col
        inc d
        ld a,d
        cp VROWS
        jr nz,.row
        ; fall into cycle to paint
tunCycle:
        ld a,(tunPhase)
        inc a
        ld (tunPhase),a
        and 7
        ld (.ph+1),a
        ld hl,POLYBUF
        ld de,#5800
        ld bc,VROWS*32
.cell:  ld a,(hl)
.ph:    add a,0
        and 7
        ; colour ramp: black, blue, magenta, red, cyan, green, yellow, white paper
        ld (.tmp+1),a
        push hl
        ld hl,tunCols
.tmp:   ld a,0
        add a,l
        ld l,a
        ld a,(hl)
        pop hl
        ld (de),a
        inc hl
        inc de
        dec bc
        ld a,b
        or c
        jr nz,.cell
        ret
tunPhase: DB 0
tunCols: DB #00,#08,#10,#18,#28,#20,#30,#38
