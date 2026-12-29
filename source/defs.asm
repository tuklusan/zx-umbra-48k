; ============================================================================
;  Shared constants and macros
; ============================================================================
SCR         EQU #4000           ; the one screen, drawn direct (48K single buffer)
ATTRHI      EQU #58             ; first attribute page of the screen
SKY         EQU #47             ; attribute of open sky: clean cell, may hold stars
DIRTY       EQU #40             ; black on black: old picture still in the pixels
NIGHT       EQU #00             ; black on black as well: dark side of a planet
VROWS       EQU 16              ; character rows of the 3D view
VLINES      EQU VROWS*8
RADGREEN    EQU #04             ; colour of the radar. Nothing in the view may have it (see beamOut)

; colours of the ships
ST_PIRATE   EQU #42
ST_POLICE   EQU #45
ST_TRADER   EQU #46
ST_ALIEN    EQU #44
ST_ROCK     EQU #07
ST_STATION  EQU #47
ST_POD      EQU #43

; object records, 64 bytes each. The two bytes in front of every vector stay unused: an
; interrupt may overwrite them while rotVec reads the vector through SP
OT_NONE     EQU 0
OT_MODEL    EQU 1               ; polygons
OT_SHOT     EQU 2               ; plasma ball or missile
OT_BOOM     EQU 3               ; explosion

O_TYPE      EQU 0
O_MODEL     EQU 1
O_POS       EQU 4               ; x,y,z
O_NOSE      EQU 12              ; unit vectors, high byte +-63
O_UP        EQU 20
O_STYLE     EQU 26              ; its colour (attribute)
O_SCALE     EQU 27              ; size on the screen, 0 = not in view
O_SX        EQU 28              ; projected centre, 24 bits each
O_SY        EQU 31
O_SPEED     EQU 34              ; units per tick along the nose, at most 16
O_SPIN      EQU 35              ; tumbling per tick; bit 7: roll around the nose
O_ZKEY      EQU 36
O_FIXED     EQU 37              ; <> 0: keep the orientation exact even when out of view
O_DRAW      EQU 38              ; model in use for this picture
O_BLIP      EQU 39              ; colour on the radar, 0 = not there
O_HULL      EQU 40
O_AI        EQU 41              ; what it is up to; <> 0: turns by O_DN, O_DU
O_TIMER     EQU 42
O_GUN       EQU 43
O_FLASH     EQU 44              ; pictures to show it white: it was hit
O_WAY       EQU O_NOSE          ; explosion: way of the puffs in pixels
O_AGE       EQU 45
O_SIDE      EQU 46              ; 0 = neutral, 1 = hostile
O_DIST      EQU 47              ; largest coordinate / 256
O_DN        EQU 48              ; change of nose and up per tick
O_DU        EQU 54              ; (of the station: its right axis)
O_WORTH     EQU 60              ; bounty / 10
O_FAST      EQU 61              ; 1 = four times as fast
O_SIZE      EQU 64
NOBJ        EQU 8

; 48K: no paging. BANK/PAGEIN stay as no-ops so call sites keep their shape;
; no caller needs A or flags from them (checked 2026-12-29).
P_ROM       EQU 0
    MACRO PAGEIN
    ENDM
    MACRO BANK n
    ENDM

; HL -> field of the object at IY (records never cross a page)
    MACRO LEA field
        ld a,iyh
        ld h,a
        ld a,iyl
        add a,field
        ld l,a
    ENDM
