; ============================================================================
;  Lookup tables of the sky objects, 48K version
;
;  Each palette is a ramp type plus three colours, expanded straight
;  into 3 LUT pages: tile low, attr, tile high. Index = material-8,
;  so level 0 has no entries and drawSky finds it by the borrow of
;  that subtraction. (The old rotLut entry is gone: nothing outside
;  this file used it, and the octant is a buildLut argument.)
;
;  Ramp types (segment counts, densities and colour roles are in the
;  templates below): 0 planet big, 1 planet small / teal / lava,
;  2 sun (levels 16-30 are the fire range, patched with the fire
;  colour by prepBoom; level 14 is the sun colour, 15 solid).
;  Nebula palettes 22-26 map onto sun ramps while those bodies are
;  disabled. Density rises by step code/4 per level, capped at 16.
;
;  Tiles hold 9 densities (0,2,4,...,16), 64 bytes each: TILES is
;  576 bytes, density d uses tile (d+1)/2. The coordinator's TILES
;  data must be the even densities of the old tiles.bin, in order.
;
;  Only full-cell pages are stored (3 per object). Limb colours are
;  derived from the full table at draw time in cells.asm, so
;  buildLut6 now builds the same 3 pages as buildLut3 and the planet
;  LUT buffer can shrink from 1536 to 768 bytes.
;
;  Palette numbers stay compatible with world.inc: planet big 0-8,
;  planet small 9-17, sun 18-21, nebula 22-26 (mapped to sun ramps).
;
;  Entry: A = palette, D = first LUT page, C = octant the picture is
;  rolled by. IX is preserved; IY and AF,BC,DE,HL are clobbered.
; ============================================================================

buildLut6:                      ; was 6 pages, now full cells only (see above)
buildLut3:
        push ix
        ld b,a
        ld a,c
        ld (octNo),a
        ld a,b                  ; expand palette A into LUT pages at D
        ; palette entry: type<<4|c0, c1<<4|c2
        add a,a
        ld hl,palTab
        add a,l
        ld l,a
        jr nc,.pe
        inc h
.pe:    ld a,(hl)
        inc hl
        ld c,(hl)
        ld b,a
        and 15
        ld (colTab+1),a         ; c0
        ld a,b
        srl a
        srl a
        srl a
        srl a                   ; type: scan past that many templates
        ld b,a
        ld hl,templates
        or a
        jr z,.te
.scan:  ld a,(hl)
        inc hl
        or a
        jr nz,.scan
        djnz .scan
.te:    push hl
        pop ix                  ; IX -> segment template
        ld a,c
        and 15
        ld (colTab+3),a         ; c2
        ld a,c
        srl a
        srl a
        srl a
        srl a
        ld (colTab+2),a         ; c1
        xor a
        ld (colTab),a           ; colour selector 0 = black
        ld e,0                  ; E = material - 8, level 1 first
.seg:   ld b,(ix+0)             ; segment: count, density/step, attr code
        inc ix
        ld a,b
        or a
        jr nz,.segok
        pop ix
        ret
.segok: ld a,(ix+0)
        inc ix
        ld c,a
        and 7
        add a,a
        add a,a                 ; density rise per level, /16 (step code * 4)
        ld (segStep),a
        ld a,c
        rrca
        rrca
        rrca
        and 31                  ; start density
        ld l,a
        ld h,0
        DUP 4
        add hl,hl
        EDUP
        ld (densAcc),hl         ; density * 16
        ld a,(ix+0)             ; attr code: bright<<6 | paper sel<<3 | ink sel
        inc ix
        push de
        call attrFromCode
        pop de
        ld (segAttr),a
.lev:   ld hl,(densAcc)         ; density, capped at 16
        DUP 4
        srl h
        rr l
        EDUP
        ld a,l
        cp 17
        jr c,.dok
        ld a,16
.dok:   inc a
        srl a                   ; tile density 0..8 (9 densities)
        ld c,a
        rrca
        rrca
        and #3F
        add a,high TILES
        ld (tileHi),a
        ld a,c
        rrca
        rrca
        and #C0
        ld (tileLo),a           ; low byte of the density's first tile
        ld a,(octNo)
        ld c,a
        ld iyl,8
.dir:   ld a,c                  ; tile low, attr, tile high for this direction
        and 7
        add a,a
        add a,a
        add a,a
        ld hl,tileLo
        add a,(hl)
        ld (de),a
        inc d
        inc hl
        ld a,(hl)
        ld (de),a
        inc d
        inc hl
        ld a,(hl)
        ld (de),a
        dec d
        dec d
        inc e
        inc c
        dec iyl
        jr nz,.dir
        ld hl,(densAcc)
        ld a,(segStep)
        add a,l
        ld l,a
        jr nc,.acc
        inc h
.acc:   ld (densAcc),hl
        djnz .lev
        jp .seg

; A = attr code -> A = attr, from colTab (0, c0, c1, c2). Preserves B.
attrFromCode:
        ld c,a
        and #40
        ld d,a                  ; bright bit
        ld a,c
        rrca
        rrca
        rrca
        and 7                   ; paper selector
        ld hl,colTab
        add a,l
        ld l,a
        ld a,(hl)
        add a,a
        add a,a
        add a,a
        or d
        ld d,a
        ld a,c
        and 7                   ; ink selector
        ld hl,colTab
        add a,l
        ld l,a
        ld a,(hl)
        or d
        ret

octNo:    DB 0
tileLo:   DB 0
segAttr:  DB 0
tileHi:   DB 0
segStep:  DB 0
densAcc:  DW 0
        ALIGN 4
colTab:   DS 4                  ; 0, c0, c1, c2 (aligned: selector adds to low byte)

; ---------------------------------------------------------------- palette data
; palette entry: DB type<<4|c0, c1<<4|c2
palTab: DB #01,#57, #12,#60, #01,#37, #01,#46, #02,#67, #02,#37
        DB #11,#50, #04,#67, #15,#70
        DB #11,#50, #12,#60, #11,#30, #11,#40, #12,#60, #12,#30
        DB #11,#50, #14,#60, #15,#70
        DB #26,#07, #22,#07, #21,#07, #25,#07
        DB #23,#07, #23,#07, #21,#07, #23,#07, #25,#07

; segment: DB count, (start density<<3)|step code, bright<<6|paper sel<<3|ink sel
; selectors: 0 black, 1 c0, 2 c1, 3 c2. Density rise = step code * 4 / 16.
templates:
   DB 11,0<<3|6,1        ; planet big: black->c0->c1->c2->bright c2
        DB 10,1<<3|6,1<<3|2
        DB 5,1<<3|6,2<<3|3
        DB 6,9<<3|6,64|2<<3|3
        DB 0
   DB 16,0<<3|4,1        ; planet small / teal / ice
        DB 8,1<<3|5,1<<3|2
        DB 8,9<<3|4,64|1<<3|2
        DB 0
   DB 1,0,0              ; sun + fire range
        DB 13,1<<3|5,64|1
        DB 1,16<<3|0,64|1<<3|1
        DB 1,16<<3|0,64|3<<3|3
        DB 15,1<<3|3,64|1
        DB 1,16<<3|0,64|3<<3|3
        DB 0
