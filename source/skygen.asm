; ============================================================================
;  Procedural planet map, 48K version
;
;  genPlanet: A = system number, B = SY_MAP (0..3).
;  Fills MAPBUF (32x32, stride 32, centre MAPBUF+528) with materials
;  level*8+4 (gradient direction west, towards the light).
;  Disc radius 13; light from the left, terminator just right of centre.
;  SY_MAP 0 and 3: continents. SY_MAP 1 and 2: bands.
;  The pattern is a sum of two sine waves (SINE table, 63*sin),
;  phases seeded from the system number, so each system keeps its own
;  planet and regenerating it gives the same map. Modulation fades
;  towards the terminator, as albedo under falling light should.
;  IX and IY are preserved; AF,BC,DE,HL are clobbered.
;  Cost is 1024 cells of simple work: a few frames at most,
;  called from loadPlanet, not per frame.
; ============================================================================

genPlanet:
        ld c,a                  ; seed from system and map type
        add a,a
        add a,a
        add a,c
        add a,b
        add a,90
        push af
        ld a,b
        dec a
        cp 2
        ld hl,coefCont          ; SY_MAP 0,3 (and anything else)
        jr nc,.coef
        ld hl,coefBand          ; SY_MAP 1,2
.coef:  ld (gCoefPtr),hl
        pop af                  ; two phases from the seed (LCG)
        ld hl,gRowPh
        ld b,2
.ph:    ld c,a
        add a,a
        add a,a
        add a,a
        add a,c                 ; 9*seed
        add a,a
        add a,a
        add a,a
        add a,c                 ; 73*seed
        add a,41
        ld (hl),a
        inc hl
        djnz .ph
        ld a,-16
        ld (gY),a
        ld hl,MAPBUF            ; centre is MAPBUF+528, x/y run -16..15
        ld (gPtr),hl
.row:   ld hl,(gRowPh)          ; phases at the start of this row
        ld (gPh),hl
        ld a,(gY)               ; y*y/8 for the disc test
        ld l,a
        ld h,high SQLO
        ld a,(hl)
        ld (gYsq),a
        ld a,-16
        ld (gX),a
.cell:  ld hl,(gPtr)
        push hl
        ld a,(gX)               ; inside the disc? (x*x+y*y)/8 <= 21
        ld l,a
        ld h,high SQLO
        ld a,(hl)
        ld hl,gYsq
        add a,(hl)
        cp 22
        jr nc,.skip
        ld a,(gX)               ; base light level: 5-x-x/4, night at x>=4
        add a,128
        cp 132
        jr nc,.skip
        ld a,(gX)
        ld b,a
        sra a
        sra a
        ld c,a
        ld a,5
        sub b
        sub c
        ld (gBase),a
        ld a,(gPh)              ; sine sum, -126..126
        call sineDE
        push de
        ld a,(gPh+1)
        call sineDE
        pop hl
        add hl,de
        ld a,l                  ; modulation -8..7 (sum fits a signed byte)
        sra a
        sra a
        sra a
        sra a
        ld l,a
        ld a,(gX)               ; fade it towards the terminator
        or a
        jp p,.quarter
        cp -8
        jr c,.full
        sra l
        jr .full
.quarter:
        sra l
        sra l
.full:  ld a,(gBase)
        add a,l
        jp m,.skip
        or a
        jr z,.skip
        cp 32
        jr c,.lev
        ld a,31
.lev:   add a,a                 ; material = level*8 + 4 (west)
        add a,a
        add a,a
        add a,4
        pop hl
        ld (hl),a
        jr .next
.skip:  xor a
        pop hl
        ld (hl),a
.next:  inc hl
        ld (gPtr),hl
        ld hl,gPh               ; advance phases along the row
        ld de,(gCoefPtr)
        call advancePh
        ld hl,gX
        inc (hl)
        ld a,(hl)
        cp 16
        jp nz,.cell
        ld hl,gRowPh            ; advance row phases
        ld de,(gCoefPtr)
        inc de
        call advancePh
        ld hl,gY
        inc (hl)
        ld a,(hl)
        cp 16
        jp nz,.row
        ret

; A = phase -> DE = 63*sin(phase), sign extended. Clobbers AF,HL.
sineDE: ld l,a
        ld h,high SINE
        ld a,(hl)
        ld e,a
        add a,a
        sbc a,a
        ld d,a
        ret

; HL -> 2 phase bytes, DE -> coefficients (every other byte): add them
advancePh:
        ld b,2
.l:     ld a,(de)
        add a,(hl)
        ld (hl),a
        inc hl
        inc de
        inc de
        djnz .l
        ret

gX:     DB 0
gY:     DB 0
gYsq:   DB 0
gBase:  DB 0
gPtr:   DW 0
gPh:    DS 2
gRowPh: DS 2
gCoefPtr: DW 0
coefCont: DB 7,5,-3,9          ; continents
coefBand: DB 4,30,9,61         ; bands: strong y terms, slight tilt
