; ============================================================================
;  UMBRA 48 - main file. Single load, single buffer, no paging, no AY.
;  Image #5B00-#FEFF, stack #FF00. See README.md for the memory map.
; ============================================================================
        IFDEF MEASURE
        DEVICE NONE
        ELSE
        DEVICE ZXSPECTRUM48
        ENDIF
        INCLUDE "defs.asm"
        INCLUDE "mem.asm"
        INCLUDE "data/pals.inc"

        ORG #5B00
imageStart:
        INCLUDE "start.asm"
        INCLUDE "cells.asm"
        INCLUDE "skygen.asm"
        INCLUDE "poly.asm"
        INCLUDE "balls.asm"
        INCLUDE "math.asm"
        INCLUDE "frame.asm"
        INCLUDE "overlay.asm"
        INCLUDE "hud.asm"
        INCLUDE "tunnel.asm"
        INCLUDE "corner.asm"
        INCLUDE "cornerset.asm"
        INCLUDE "ship.asm"
        INCLUDE "edges.asm"
        INCLUDE "invert.asm"
        INCLUDE "logic.asm"
        INCLUDE "data/models.asm"
        INCLUDE "luts.asm"
        INCLUDE "input.asm"
        INCLUDE "states.asm"
        INCLUDE "game.asm"
        INCLUDE "ai.asm"
        INCLUDE "boom.asm"
        INCLUDE "station.asm"
        INCLUDE "texts.asm"
        INCLUDE "gamevars.asm"
        INCLUDE "firecol.asm"
        INCLUDE "stubs48.asm"
        ALIGN 32
        INCLUDE "data/world.inc"

; attributes at DE := A. Entered so many cells before its end; it must not cross a page
; (40 bytes of body, so ALIGN 64 keeps it in one page; ALIGN 256 wasted most of one)
        ALIGN 64
MAXRUN      EQU 20
fillCells:
        DUP MAXRUN
        ld (de),a
        inc e
        EDUP
.end:   ret
        ASSERT high fillCells == high $

; for HIBYTE and CROSS (ship.asm)
satur:  rla
        ccf
over:   ld a,127
        ret nc
        inc a
        ret

; the colours of the view := A
viewFill:
        ld hl,#5800
        ld d,h
        ld e,l
        inc de
        ld bc,VROWS*32-1
        ld (hl),a
        ldir
        ret
codeEnd:

; ---------------------------------------------------------------- variables
        ALIGN 256
BITS:       DB 128,64,32,16,8,4,2,1
VARS:
skySP:      DW 0
rows:       DW 0
rowcnt:     DB 0
rowno:      DB 0
colend:     DB 0
bufno:      DB 0                ; always 0: one screen
dispbit:    DB 0
scrport:    DB 0
curbank:    DB 0
pbCol:      DB 0
pbRow:      DB 0
pbC0:       DB 0
pbW:        DB 0
pbR0:       DB 0
pbH:        DB 0
dlist:      DW DLIST
camYaw:     DB 0
camPitch:   DB 0
camRoll:    DB 0
pX:         DS 3
pY:         DS 3
pN:         DB 0
pS:         DB 0
nverts:     DB 0
nbox:       DB 0
curobj:     DW 0
axR:        DW 0
axU:        DW 0
axN:        DW 0
axO:        DW 0
axT:        DS 16
cNx:        DB 0
cNy:        DB 0
cNz:        DB 0
cUx:        DB 0
cUy:        DB 0
cUz:        DB 0
cRx:        DB 0
cRy:        DB 0
cRz:        DB 0
lightX:     DB 0
lightY:     DB 0
lightZ:     DB 0
engine:     DB 255
mdlFaces:   DW 0
mdlEdges:   DW 0
mdlDet:     DW 0
mdlDots:    DW 0
mdlBalls:   DW 0
dotList2:   DW 0
detail:     DB 1
        ASSERT $ < VARS+#80
        ORG VARS+#80
ROWTAB:     DS VROWS*2
sprBase:    DB #7F              ; screen at #4000, attrs #5800 (mask trick)
dustNow:    DB 0
waySeen:    DB 0
wayScr:     DW 0
sfxReq:     DB 0
musReq:     DB 0
roar:       DB 0
fireCol:    DB 0
        ASSERT $ <= VARS+256

        ALIGN 256
FTAB:       DS 256
        ALIGN 256
OBJS:       DS NOBJ*64
        ALIGN 256
        ALIGN 256
ROWBUF:     DS 32
GVARS:
ticks:      DB 0
sinceFlip:  DB 0
flipReq:    DB 0
frameTicks: DB 1
busOK:      DB 0
tick0:      DB 0
beamSeen:   DB 0
quick:      DB 0
minTicks:   DB 2
isrHL:      DW 0
starCnt:    DB 0,0
dotPtr:     DW 0
msgPos:     DB 24
msgCol:     DB #47
radarNo:    DB 0
boltPic:    DW 0,0
skyEnd:     DW 0
viewFlags:  DB VF_CROSS|VF_DUST
dustMask:   DB VF_DUST
border:     DB 0
brkPos:     DW 0
brkSize:    DB 0
starGroups: DB STARGRP
seed:       DW #1234
hasJoy:     DB 0
hasMouse:   DB 0
mouseX:     DB 0
mouseY:     DB 0
vstX:       DB 0
vstY:       DB 0
stX:        DB 0
stY:        DB 0
btn:        DB 0
btnNew:     DB 0
dt:         DB 1
turning:    DB 0
rateX:      DW 0
rateY:      DW 0
bank_:      DW 0
accX:       DW 0
accY:       DW 0
accR:       DW 0
speed:      DB 0
ownStep:    DW 0
litSet:     DB 0
            DB 0,0,0            ; two unused bytes in front of wayDir: an
                                ; interrupt in rotVec overwrites them
wayDir:     DW 0,0,0
ORDER:      DS NOBJ*3+3
NORMT:      INCBIN "data/normt.bin",32,96 ; in the ROWBUF page gap
        ASSERT $ <= ROWBUF+256
        ALIGN 256
COLTAB:     DS 64
SPRLIST:    DS 128              ; COLTAB page
DMG:        DS 32              ; low byte #C0 (keepSky.hurt), set 4,l = second half;
                                ; 32 bytes above it are left for the ISR stack
IM2TAB      EQU COLTAB+256
ISRSTK      EQU IM2TAB          ; grows down into COLTAB page gap
        ORG IM2TAB
        DS 256+1                ; IM2 table, 257 bytes of the ISR byte
        ASSERT high isr == low isr
boomSO:     DW 0,0
            DB 0,3,2            ; kind 2 = fire
            DW 0
            DB high LUT_GLOW
            DW 0,0
            DB high EXT_FIRE,0
STARS:      DS STARGRP*4
        ORG IM2TAB+384
SKYOBJ:     DS 128

; ---------------------------------------------------------------- buffers
        ALIGN 256
LUT_PLANET: DS 768
LUT_GLOW:   DS 768
LUT_NEBULA  EQU LUT_GLOW       ; nebula/galaxy cut for 48K budget
TILES:                          ; 9 densities (even ones of the 17), 576 bytes
        INCBIN "data/tiles.bin",0,64
        INCBIN "data/tiles.bin",128,64
        INCBIN "data/tiles.bin",256,64
        INCBIN "data/tiles.bin",384,64
        INCBIN "data/tiles.bin",512,64
        INCBIN "data/tiles.bin",640,64
        INCBIN "data/tiles.bin",768,64
        INCBIN "data/tiles.bin",896,64
        INCBIN "data/tiles.bin",1024,64
DUST:       DS 64
MSGBUF:     DS 32
BLIPS:      DS 32
LINEBUF:    DS 64
EXT_PLANET: DS 256              ; one shared limb table, rebuilt per radius
EXT_FIRE    EQU EXT_PLANET
EXT_CLOUD   EQU EXT_PLANET
MAPBUF:     DS 1024
        ALIGN 256
DLIST:      DS 384
STAROFS:    INCBIN "data/starofs.bin"
DUSTK:      INCBIN "data/dustk.bin",0,128
STARLST:    DS 128              ; entries grow down from the next page
POLYBUF:
SLOPES      EQU POLYBUF
sp_=0
        DUP 15
        ORG POLYBUF+sp_*256+128
        INCBIN "data/slopes.bin",sp_*128,128
sp_=sp_+1
        EDUP
        ORG POLYBUF+15*256
SQLO:       INCBIN "data/sqlo.bin"
SQHI:       INCBIN "data/sqhi.bin"
SQ8:        INCBIN "data/sq8.bin"
MASKL:      INCBIN "data/maskl.bin"
        ALIGN 256
RCPT:       INCBIN "data/rcpt.bin"
RCS:        INCBIN "data/rcs.bin"
        ALIGN 256
RSTEP:      INCBIN "data/rstep.bin",0,47
LOGT:       INCBIN "data/logt.bin",0,129
fmaskTab:   DB 255,127,63,31,15,7,3,1
FONT        EQU #3D00          ; ROM font, glyph 32 at #3D00
        ALIGN 256
SINE:       INCBIN "data/sin.bin"
        ALIGN 256
BALLART:    INCLUDE "data/sprites.inc"
imageEnd:
        DISPLAY "codeEnd ",/H,codeEnd," image ",/D,imageEnd-imageStart," spare ",/D,STACK-imageEnd
        IFNDEF MEASURE
        ASSERT imageEnd <= STACK
        SAVESNA "umbra48.sna",start
        SAVEBIN "umbra48.bin",imageStart,imageEnd-imageStart
        ENDIF
