; ============================================================================
;  The game (bank 6): states, our ship, other ships, travelling
; ============================================================================
SPEED_CRUISE EQU 12             ; units per tick
SPEED_BOOST  EQU 68
FUELMAX     EQU 70              ; 0.1 light years
GMAX        EQU 44              ; length of a full gauge
MISSMAX     EQU 4

BT_FIRE     EQU 4
BT_MISSILE  EQU 5
BT_BOOST    EQU 6
BT_JUMP     EQU 7

gameLogic:
        ld hl,(state)
        jp (hl)

; ---------------------------------------------------------------- sound requests
sfx:    ld (sfxReq),a
        ret
; the music follows what happens, and we hear the engine when it works hard
mood:   ld a,(speed)
        sub SPEED_CRUISE+3
        jr nc,.fast
        xor a
.fast:  rrca
        rrca
        rrca
        and 31
        jr z,.idle
        inc a
.idle:  ld (roar),a
        ld hl,calmT
        ld a,(hostCnt)
        or a
        jr z,.calm
        ld (hl),200
        ld a,MUS_FIGHT
        jr song
.calm:  ld a,(dt)
        ld c,a
        ld a,(hl)
        sub c
        jr c,.quiet
        ld (hl),a
        ret
.quiet: ld a,MUS_SPACE
song:   ld (musReq),a
        ret

; ---------------------------------------------------------------- messages: HL -> text, C = colour
say:    ld a,c
        ld (msgCol),a
        ld de,MSGBUF
        ld b,MSGLEN
.c:     ld a,(hl)
        or a
        jr z,.pad
        ld (de),a
        inc hl
        inc de
        djnz .c
        jr .go
.pad:   ld a,NOTEXT
.p:     ld (de),a
        inc de
        djnz .p
.go:    xor a
        ld (msgPos),a
        ld a,200
        ld (msgTime),a
        ret
; empty display when a message is old
msgAge: ld hl,msgTime
        ld a,(hl)
        or a
        ret z
        ld c,a
        ld a,(dt)
        ld b,a
        ld a,c
        sub b
        jr nc,.ok
        xor a
.ok:    ld (hl),a
        ret nz
        ld hl,noText
        ld c,#45
        call say
        xor a
        ld (msgTime),a
        ret
noText: DB 0

; ---------------------------------------------------------------- the solar system
; A = number -> IX = record
sysPtr: ld l,a
        ld h,0
        DUP 4
        add hl,hl
        EDUP
        ld de,systems
        add hl,de
        push hl
        pop ix
        ret
SY_NAME     EQU 0
SY_ECO      EQU 9
SY_DANGER   EQU 10
SY_MAP      EQU 11
SY_PAL      EQU 12
SY_SUN      EQU 13
SY_NEB      EQU 14
SY_SKY      EQU 15

; planet, sun, nebula and galaxy of system A: maps, colours, directions
loadSystem:
        call sysPtr
        ld a,(ix+SY_DANGER)     ; how many come at a time, how well they aim, how hard they hit
        ld (danger),a
        ld hl,skyInit
        ld de,SB_SUN
        ld bc,SB_SIZE*2
        ldir
        ld a,(ix+SY_SKY)
        call arrange
        ld a,(ix+SY_SUN)
        ld d,high LUT_GLOW
        call .lut
        ld a,#46
        ld (fireCol),a
        ; falls into the planet
loadPlanet:
        xor a
        ld (SB_PLANET+SB_LAST),a
        dec a
        ld (skyOld+SO_R),a      ; the picture of the sky is no longer valid
        xor a
        ld (SB_PLANET+SO_BANK),a        ; kind 0 = planet
        ld hl,MAPBUF+528
        ld (SB_PLANET+SO_MAP),hl
        push ix
        pop hl
        ld de,-systems
        add hl,de
        DUP 4
        srl h
        rr l
        EDUP                            ; system number from the record
        ld a,l
        ld b,(ix+SY_MAP)
        call genPlanet
        ld a,(ix+SY_PAL)
        ld (planetPal),a
        ld a,255
        ld (planetLut),a
        ld a,(SB_PLANET+SB_RAD)
; A = radius of the planet. Small ones use one colour less, or the cells would show
PL_BIG      EQU 32
planetSize:
        ld (SB_PLANET+SB_RAD),a
        cp PL_BIG
        ld a,(planetPal)
        jr nc,.big
        add a,PAL_SMALL
.big:   ld hl,planetLut
        cp (hl)
        ret z
        ld (hl),a
        ld d,high LUT_PLANET
        ld c,0
        jp buildLut6
loadSystem.lut:
        ld c,0
        push ix
        call buildLut3
        pop ix
        ret
; where everything stands in the sky: arrangement A (all but IX and IY lost)
arrange:
        add a,a
        add a,a
        add a,a
        ld l,a
        ld h,0
        ld de,skies
        add hl,de
        ld de,SB_SUN+SB_RAD
        ld bc,2*256+255
.body:  ldi                     ; radius
        inc e
        inc e
        DUP 3
        xor a
        ld (de),a
        inc e
        ldi
        EDUP
        xor a                   ; SB_LAST: work everything out anew
        ld (de),a
        ld a,e
        add a,SB_SIZE+SB_RAD-SB_POS-6
        ld e,a
        djnz .body
        xor a                   ; nebula and galaxy cut for 48K
        ld (SB_NEB+SO_R),a
        ld (SB_GALAXY+SO_R),a
        ret
skyInit:
        ; ---- sun
        DW 0,0
        DB 0,0,1
        DW 0
        DB high LUT_GLOW
        DW 0,0
        DB high EXT_CLOUD,0
        DB 1
        DS 15
        ; ---- planet
        DW 0,0
        DB 0,1,0
        DW MAPBUF+528
        DB high LUT_PLANET
        DW 0,0
        DB high EXT_PLANET,0
        DB 1
        DS 15
PL_FAR      EQU 26              ; the planet when we arrive, and near the station
PL_NEAR     EQU 33

; empty space: no objects, no blips, everything points ahead
clearSpace:
        ld hl,OBJS
        ld de,OBJS+1
        ld bc,NOBJ*O_SIZE-1
        ld (hl),0
        ldir
        ld hl,BLIPS
        ld de,BLIPS+1
        ld bc,NOBJ*4-1
        ld (hl),0
        ldir
        ld hl,rateX
        ld de,rateX+1
        ld bc,ownStep+1-rateX
        ld (hl),0
        ldir
        ld hl,0
        ld (boltPic),hl
        ld (boltPic+2),hl
        ld hl,#FFFF
        ld (boltAge),hl
        xor a
        ld h,a
        ld l,a
        ld (skyEnds),hl
        ld (skyEnds+3),hl
        ld (skyStill),a
        ld (brkSize),a
        ld (border),a
        ld (hostCnt),a
        ld (reserve),a
        inc a
        ld (skyHurt),a
        dec a
        ld (dustNow),a
        ld a,STARGRP
        ld (starGroups),a
        ld a,255
        ld (target),a
        ld hl,DUST
        ld b,NDUST
        xor a
.du:    ld (hl),a               ; every grain starts anew
        inc hl
        inc a
        ld (hl),a
        dec a
        inc hl
        inc hl
        inc hl
        djnz .du
        ret

; ---------------------------------------------------------------- objects on the way
; HL -> description: type, model, colour, blip, hull, ai, side, worth, speed, spin; DE -> record
describe:
        ld ix,0
        add ix,de
        ld a,(hl)
        ld (ix+O_TYPE),a
        inc hl
        ld a,(hl)
        ld (ix+O_MODEL),a
        ld (ix+O_DRAW),a
        inc hl
        ld a,(hl)
        ld (ix+O_STYLE),a
        inc hl
        ld a,(hl)
        ld (ix+O_BLIP),a
        inc hl
        ld a,(hl)
        ld (ix+O_HULL),a
        inc hl
        ld a,(hl)
        ld (ix+O_AI),a
        ld (ix+O_FIXED),a
        inc hl
        ld a,(hl)
        ld (ix+O_SIDE),a
        inc hl
        ld a,(hl)
        ld (ix+O_WORTH),a
        inc hl
        ld a,(hl)
        ld (ix+O_SPEED),a
        inc hl
        ld a,(hl)
        ld (ix+O_SPIN),a
        ret
; IX -> new ship: somewhere ahead, looking at us
placeAhead:
        call rnd                ; x, y: +-3000
        call .side
        ld (ix+O_POS),l
        ld (ix+O_POS+1),h
        call rnd
        call .side
        sra h
        rr l
        ld (ix+O_POS+2),l
        ld (ix+O_POS+3),h
        call rnd
        and 7
        add a,34
        ld (ix+O_POS+5),a
        ld (ix+O_NOSE+5),-63
        call rnd                ; rolled at random
        ld l,a
        rla
        ld a,63
        jr c,.up
        ld a,-63
.up:    bit 0,l
        jr z,.uy
        ld (ix+O_UP+1),a
        ret
.uy:    ld (ix+O_UP+3),a
        ret
.side:  ld l,a                  ; HL = signed A * 24
        rla
        sbc a,a
        ld h,a
        add hl,hl
        add hl,hl
        add hl,hl
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        ret

dKestrel: DB OT_MODEL,MD_KESTREL,ST_PIRATE,#42,30,AI_ATTACK,1,8,10,0
dShade:   DB OT_MODEL,MD_SHADE,ST_ALIEN,#44,60,AI_ATTACK,1,25,12,0
dHauler:  DB OT_MODEL,MD_HAULER,ST_TRADER,#46,60,AI_CRUISE,0,0,7,0
dLancer:  DB OT_MODEL,MD_LANCER,ST_POLICE,#45,50,AI_CRUISE,0,0,11,0
dRock:    DB OT_MODEL,MD_ROCK,ST_ROCK,#07,36,AI_NONE,0,1,2,1
dPod:     DB OT_MODEL,MD_POD,ST_POD,#43,4,AI_NONE,0,0,2,2

; who turns up next?
MAXFOES     EQU 2               ; as many attack at a time: more of them would slow us down
GROUPT      EQU 75              ; ticks until the next one of a group takes the place of a lost one
director:
        ld a,(reserve)          ; the others of a group follow when one is down and the smoke clears
        or a
        jr z,.new
        ld a,(hostCnt)
        cp MAXFOES
        ret nc
        ld hl,groupT
        ld a,(dt)
        ld c,a
        ld a,(hl)
        sub c
        ld (hl),a
        ret nc
        ld (hl),0
        call newShip
        ret z
        ld hl,reserve
        dec (hl)
        ld hl,(group)
        call describe
        jp placeAhead
.new:   ld a,(hostCnt)
        or a
        ret nz
        ld a,(OBJS+O_TYPE)      ; not in sight of the station
        or a
        ret nz
        ld a,(wayDir+5)         ; and nobody new on the last stretch to it
        rla
        jr c,.leaving
        ld a,(wayDist+1)
        cp 6                    ; * 4096 units
        ret c
.leaving:
        ld hl,(waveT)
        ld a,(dt)
        ld e,a
        ld d,0
        or a
        sbc hl,de
        ld (waveT),hl
        ret nc
        call rnd
        and 127
        ld l,a
        ld h,1
        add hl,hl               ; next one in 10 to 15 seconds
        ld a,(waves)
        sub 1
        jr c,.rare              ; most of them are through: only now and then
        ld (waves),a
        jr .set
.rare:  ld d,h
        ld e,l
        add hl,hl
        add hl,de
.set:   ld (waveT),hl
        call rnd
        and 7
        ld c,a
        ld a,(danger)           ; 0..3: the higher, the more fighters
        add a,a
        add a,c
        cp 3
        jr c,.quiet
        cp 6
        ld b,1
        jr c,.pirates
        cp 9
        ld b,2
        jr c,.pirates
        cp 12
        ld b,3
        jr c,.pirates
        ld b,2                  ; aliens
        ld hl,dShade
        ld de,mAliens
        jr .spawn
.pirates:
        ld hl,dKestrel
        ld de,mPirates
.spawn: ld (group),hl
        push de
        ld a,b
        sub MAXFOES
        jr c,.sp
        ld (reserve),a
        ld b,MAXFOES
.sp:    push bc
        push hl
        push hl
        call newShip
        pop hl
        jr z,.full
        call describe
        call placeAhead
.full:  pop hl
        pop bc
        djnz .sp
        pop hl
        ld c,#42
        ld a,SFX_ALARM
        call sfx
        jp say
.quiet: or a
        jr z,.rocks
        dec a
        ld hl,dHauler
        ld de,mTrader
        ld b,1
        jr z,.friend
        ld hl,dLancer
        ld de,mPolice
.friend:
        push de
        push hl
        call newShip
        pop hl
        jr z,.nf
        call describe
        call placeAhead
        ld (ix+O_POS+5),30
        call rnd                ; passes by sideways
        and 31
        sub 16
        ld (ix+O_NOSE+1),a
        ld (ix+O_NOSE+5),-61
.nf:    pop hl
        ld c,#46
        jp say
.rocks: ld b,2
.r:     push bc
        call newThing
        jr z,.nr
        ld hl,dRock
        call describe
        call placeAhead
.nr:    pop bc
        djnz .r
        ld hl,mRocks
        ld c,#46
        jp say

; ---------------------------------------------------------------- our own ship
; how fast, boost
engines:
        ld a,(btn)
        bit BT_BOOST,a
        ld c,SPEED_CRUISE
        jr z,.go
        ld a,(hostCnt)          ; like in the old days: not with enemies around
        or a
        jr z,.ok
        ld a,(btnNew)
        bit BT_BOOST,a
        jr z,.go
        ld hl,mLocked
        ld c,#46
        call say
        ld c,SPEED_CRUISE
        jr .go
.ok:    ld c,SPEED_BOOST
.go:    ld a,(dt)
        ld b,a
        ld a,(speed)
.t:     cp c
        jr z,.same
        jr c,.fast
        sub 3
        cp c
        jr nc,.n
        ld a,c
        jr .n
.fast:  add a,2
        cp c
        jr c,.n
        ld a,c
.n:     djnz .t
.same:  ld (speed),a
        ld e,a
        ld d,0
        ld hl,0
        ld a,(dt)
        ld b,a
.m:     add hl,de
        djnz .m
        ld (ownStep),hl
        ld a,l                  ; the dust leaves streaks when we are fast
        cp 60
        ccf
        sbc a,a
        or h
        jr z,.d
        ld a,1
.d:     ld (dustNow),a
        ret

; laser: two bolts per shot, at most two shots on their way
guns:   ld a,(dt)
        ld c,a
        ld hl,heatT             ; cooling
        ld a,(hl)
        add a,c
        ld (hl),a
        cp 5
        jr c,.nc
        sub 5
        ld (hl),a
        ld hl,heat
        ld a,(hl)
        or a
        jr z,.nc
        dec (hl)
.nc:    ld a,(heat)
        cp 18
        jr nc,.hot
        xor a
        ld (tooHot),a
.hot:   ld hl,gunT
        ld a,(hl)
        sub c
        jr nc,.w
        xor a
.w:     ld (hl),a
        jr nz,.fly
        ld a,(btn)
        bit BT_FIRE,a
        jr z,.fly
        ld a,(tooHot)
        or a
        jr nz,.fly
        ld de,boltAge
        ld a,(de)
        inc a
        jr z,.free
        inc de
        ld a,(de)
        inc a
        jr nz,.fly
.free:  ld (de),a               ; age 0
        ld (hl),9
        ld a,SFX_LASER
        call sfx
        ld hl,heat
        inc (hl)
        inc (hl)
        ld a,(hl)
        cp GMAX
        jr c,.fly
        ld (hl),GMAX
        ld a,1
        ld (tooHot),a
        ld hl,mHot
        ld c,#42
        call say
.fly:   ; ---- the bolts fly: one picture per two ticks
        ld a,(dt)
        ld hl,boltClk
        add a,(hl)
        ld c,a
        and 1
        ld (hl),a
        srl c                   ; steps to take
        ld hl,boltAge
        ld ix,boltPic
        call .one
        inc hl
        inc ix
        inc ix
.one:   ld a,(hl)
        cp 255
        ret z
        cp 8
        jr c,.show
        ld (hl),255
        ld (ix+1),0
        ret
.show:  ld (ix+0),a             ; age; frame.asm draws pixel bolts
        ld (ix+1),1
        ld b,a
        add a,c
        ld (hl),a
        cp 3                    ; at age 3 it arrives where the enemies are
        ret c
        ld a,b
        cp 3
        ret nc
        push hl
        push bc
        push ix
        call boltHits
        pop ix
        pop bc
        pop hl
        ret

; the nearest object under the crosshair
LASERZ      EQU 23              ; the laser reaches 8 km
boltHits:
        ld iy,OBJS
        ld b,NOBJ
        ld c,255                ; best depth
        ld ix,0
.next:  ld a,(iy+O_TYPE)
        dec a
        jr nz,.no
        ld a,(iy+O_SCALE)
        or a
        jr z,.no
        ld d,a                  ; radius on the screen, with some help for the gunner
        srl d
        srl d
        sub d
        add a,7
        ld d,a
        ld a,(iy+O_SX+2)
        ld e,(iy+O_SX+1)
        call .in
        jr nc,.no
        ld a,(iy+O_SY+2)
        ld e,(iy+O_SY+1)
        call .in
        jr nc,.no
        ld a,(iy+O_ZKEY)
        cp LASERZ               ; out of range
        jr nc,.no
        cp c
        jr nc,.no
        ld c,a
        push iy
        pop ix
.no:    ld de,O_SIZE
        add iy,de
        djnz .next
        ld a,ixh
        or a
        ret z
        push ix
        pop iy
        ld a,(laser)            ; 8, 13, 18
        ld c,a
        add a,a
        add a,a
        add a,c
        add a,3
        jr damage
.in:    or a                    ; carry: |A:E| < D
        jr z,.pos
        inc a
        ret nz
        sub e
        ret z                   ; (no carry)
        cp d
        ret
.pos:   ld a,e
        cp d
        ret

; object IY takes A points of damage from us
damage: ld (iy+O_FLASH),2
        ld c,a
        ld a,iyl                ; the station does not care
        or a
        jr nz,.go
        ld a,iyh
        cp high OBJS
        jr nz,.go
        ld hl,mHold
        ld c,#47
        jp say
.go:    ld a,(iy+O_HULL)
        sub c
        jr z,destroy
        jr c,destroy
        ld (iy+O_HULL),a
        ld a,SFX_HIT
        call sfx
        ld a,(iy+O_AI)          ; it did not expect that
        cp AI_CRUISE
        ret nz
        ld a,(iy+O_MODEL)
        cp MD_HAULER
        ld a,AI_FLEE
        jr z,.fl
        ld (iy+O_SIDE),1
        ld (iy+O_BLIP),#42
        ld a,AI_ATTACK
.fl:    ld (iy+O_AI),a
        ret

destroy:
        ld (iy+O_TYPE),OT_BOOM
        xor a
        ld (iy+O_AGE),a
        ld (iy+O_SPEED),a
        ld (iy+O_AI),a
        ld (iy+O_SPIN),a
        ld (iy+O_BLIP),a
        ld a,SFX_BOOM
        call sfx
        ld a,(iy+O_WORTH)       ; bounty
        ld l,a
        ld h,0
        add hl,hl
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de
        ld (bounty),hl
        ex de,hl
        ld hl,(credits)
        add hl,de
        jr nc,.cr
        ld hl,65535
.cr:    ld (credits),hl
        ld a,(iy+O_SIDE)
        or a
        jr z,.nokill
        ld hl,(kills)
        inc hl
        ld (kills),hl
        ld a,GROUPT
        ld (groupT),a
        ld a,(iy+O_MODEL)
        call modelName
        ld de,LINEBUF
        call copyStr
        ld hl,mDown
        call copyStr
        ld hl,(bounty)
        call putNum
        xor a
        ld (de),a
        ld hl,LINEBUF
        ld c,#46
        call say
.nokill:
        ; ---- something is left over from two of three ships; it shows when the fire is out
        ld (iy+O_TIMER),0
        ld a,(iy+O_MODEL)
        cp MD_ROCK
        ret z
        cp MD_POD
        ret z
        call rnd
        cp 170
        ret nc
        ld (iy+O_TIMER),1
        ret
leavePod:
        call newThing
        ret z
        push de
        LEA O_POS
        ld a,e
        add a,O_POS
        ld e,a
        ld bc,6
        ldir
        pop de
        ld hl,dPod
        call describe
        ld (ix+O_UP+3),63
        ld (ix+O_NOSE+1),63
        ret

; A points of damage for us
hurt:   ld c,a
        ld a,2
        ld (border),a
        ld a,(shield)
        sub c
        jr nc,.sh
        neg
        ld c,a
        ld a,(hull)
        sub c
        jr nc,.hu
        xor a
.hu:    ld (hull),a
        cp 13
        jr nc,.nw
        ld hl,mHull
        ld c,#42
        call say
.nw:    xor a
.sh:    ld (shield),a
        call rnd                ; the blow shakes the ship
        call .kick
        ld hl,(rateX)
        add hl,de
        ld (rateX),hl
        call rnd
        call .kick
        ld hl,(rateY)
        add hl,de
        ld (rateY),hl
        ld a,SFX_OUCH
        call sfx
        ld a,(hull)
        or a
        ret nz
        jp toDead
.kick:  ld e,a
        rla
        sbc a,a
        ld d,a
        sla e
        rl d
        sla e
        rl d
        ret

; ---------------------------------------------------------------- all objects, once per picture
SHOTAGE     EQU 145             ; ticks: by then a ball from the farthest gunner has reached us or missed
things: ld a,(border)           ; the flash fades
        or a
        jr z,.nb
        dec a
        ld (border),a
.nb:    xor a
        ld (hostNew),a
        ld a,(picNo)
        inc a
        ld (picNo),a
        ld iy,OBJS+O_SIZE       ; (the station is handled by travel)
        ld b,NOBJ-1
.next:  ld a,(iy+O_TYPE)
        or a
        jr z,.free
        push bc
        dec a
        jr z,.model
        dec a
        jr z,.shot
        ; ---- explosion
        ld a,(dt)
        add a,(iy+O_AGE)
        ld (iy+O_AGE),a
        cp 64
        jr c,.done
        ld a,(iy+O_TIMER)
        or a
        call nz,leavePod
.gone:  ld (iy+O_TYPE),0
.done:  pop bc
.free:  ld de,O_SIZE
        add iy,de
        djnz .next
        ld a,(hostNew)
        ld (hostCnt),a
        ret
.shot:  ld a,(iy+O_AI)
        cp AI_HOMING
        jp z,.missile
        ld a,(dt)               ; plasma ball: has it hit us?
        add a,(iy+O_AGE)
        ld (iy+O_AGE),a
        cp SHOTAGE
        jr nc,.gone
        ld a,(iy+O_POS+5)
        cp -4
        jr nc,.near
        cp 2
        jr c,.near
        rla
        jr nc,.done
        bit 7,(iy+O_NOSE+5)     ; behind us: gone, or still coming?
        jr nz,.gone
        jr .done
.near:  call closeXY
        cp 2
        jr nc,.done
        ld (iy+O_TYPE),0
        ld a,(danger)
        add a,6
        call hurt
        jr .done
.model: ld a,(iy+O_GUN)
        ld c,a
        ld a,(dt)
        ld b,a
        ld a,c
        sub b
        jr nc,.g
        xor a
.g:     ld (iy+O_GUN),a
        ld a,(iy+O_SIDE)
        or a
        jr z,.neutral
        ld hl,hostNew
        inc (hl)
.neutral:
        ld a,(iy+O_AI)
        or a
        jr z,.drift
        ld a,(picNo)            ; ships think in turns
        ld c,a
        ld a,iyl
        rlca
        rlca
        xor c
        and 3
        jr nz,.nothink
        call think
.nothink:
        call bigXY              ; lost in space
        cp 60
        jp nc,.gone
        cp 1
        jp nc,.done
        ld (iy+O_AI),AI_EVADE   ; we have rammed it
        ld (iy+O_TIMER),60
        ld a,(iy+O_POS+1)
        xor 4
        ld (iy+O_POS+1),a
        ld a,12
        call hurt
        jp .done
.drift: call bigXY
        cp 60
        jp nc,.gone
        ld a,(iy+O_MODEL)
        cp MD_POD
        jr z,.pod
        call bigXY
        cp 1
        jp nc,.done
        ld a,14                 ; a rock
        call hurt
        call destroy
        jp .done
.pod:   call bigXY
        cp 3
        jp nc,.done
        ld (iy+O_TYPE),0
        call scoop
        jp .done
.missile:
        ld a,(dt)
        add a,(iy+O_AGE)
        ld (iy+O_AGE),a
        cp 250
        jp nc,.gone
        ld a,(iy+O_TIMER)       ; its target
        call objPtr
        ld a,(ix+O_TYPE)
        dec a
        jp nz,.done
        ld l,(ix+O_POS+2)       ; way to go
        ld h,(ix+O_POS+3)
        ld e,(iy+O_POS+2)
        ld d,(iy+O_POS+3)
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ld l,(ix+O_POS)
        ld h,(ix+O_POS+1)
        ld e,(iy+O_POS)
        ld d,(iy+O_POS+1)
        or a
        sbc hl,de
        push hl
        ld l,(ix+O_POS+4)
        ld h,(ix+O_POS+5)
        ld e,(iy+O_POS+4)
        ld d,(iy+O_POS+5)
        or a
        sbc hl,de
        pop de
        push ix
        call aimVec
        pop ix
        cp 2
        jr c,.impact
        LEA O_NOSE              ; straight at it
        ex de,hl
        ld hl,VT
        ld bc,6
        ldir
        jp .done
.impact:
        ld (iy+O_TYPE),0
        push iy
        push ix
        pop iy
        ld a,70
        call damage
        pop iy
        jp .done

; largest |coordinate| / 256 of IY; closeXY: only x and y
bigXY:  call closeXY
        ld a,(iy+O_POS+5)
        call absA
        cp c
        ret nc
        ld a,c
        ret
closeXY:
        ld a,(iy+O_POS+1)
        call absA
        ld c,a
        ld a,(iy+O_POS+3)
        call absA
        cp c
        jr nc,.m
        ld a,c
.m:     ld c,a
        ret
absA:   bit 7,a
        ret z
        cpl
        ret

; A = number of an object -> IX
objPtr: ld l,a
        ld h,0
        DUP 6
        add hl,hl
        EDUP
        ld de,OBJS
        add hl,de
        push hl
        pop ix
        ret

; a cargo pod comes aboard
scoop:  ld a,SFX_POD
        call sfx
        call cargoSum
        ld hl,holdMax
        cp (hl)
        ld hl,mFull
        ld c,#46
        jp nc,say
        call rnd
        and 7
        cp 6
        jr c,.k
        sub 5
.k:     ld e,a
        ld d,0
        ld hl,hold
        add hl,de
        inc (hl)
        ld a,e
        call goodPtr
        ld de,LINEBUF
        push hl
        ld hl,mScoop
        call copyStr
        pop hl
        call copyStr
        call endStr
        ld hl,LINEBUF
        ld c,#44
        jp say
cargoSum:
        ld hl,hold
        ld b,6
        xor a
.l:     add a,(hl)
        inc hl
        djnz .l
        ret
goodPtr:                        ; A = 0..5 -> HL
        ld l,a
        ld h,0
        add hl,hl
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,hl
        or a
        sbc hl,de               ; * 14
        ld de,goodsTab
        add hl,de
        ret

; ---------------------------------------------------------------- choice of the target, brackets
aiming: ld a,(target)
        cp NOBJ
        jr nc,.look
        call objPtr
        ld a,(ix+O_TYPE)
        dec a
        jr nz,.look
        ld a,(ix+O_SCALE)       ; keep it as long as it is in view and hostile
        or a
        jr z,.look
        ld a,(ix+O_SIDE)
        or a
        jr nz,.have
.look:  ; ---- the nearest one in view, enemies first
        ld ix,OBJS
        ld b,NOBJ
        ld c,0                  ; C = number, E = best key, D = best number
        ld de,#FFFF
.next:  ld a,(ix+O_TYPE)
        dec a
        jr nz,.no
        ld a,(ix+O_SCALE)
        or a
        jr z,.no
        ld a,(ix+O_SIDE)
        dec a
        and 128
        or (ix+O_ZKEY)
        cp e
        jr nc,.no
        ld e,a
        ld d,c
.no:    push de
        ld de,O_SIZE
        add ix,de
        pop de
        inc c
        djnz .next
        ld a,d
        ld (target),a
        cp NOBJ
        jr nc,.none
        call objPtr
.have:  ld a,(ix+O_SX+1)        ; brackets
        ld e,(ix+O_SX+2)
        ld c,a
        rla
        sbc a,a
        cp e
        jr nz,.none
        ld a,c
        add a,128
        ld (brkPos+1),a
        ld a,(ix+O_SY+1)
        add a,VLINES/2
        cp VLINES
        jr nc,.none
        ld (brkPos),a
        ld a,(ix+O_SCALE)
        ld c,a
        srl c
        srl c
        sub c
        add a,4
        cp 60
        jr c,.sz
        ld a,60
.sz:    ld (brkSize),a
        ret
.none:  ld hl,(wayScr)          ; nothing to aim at: they mark the way to the station
        ld (brkPos),hl
        ld a,(OBJS+O_TYPE)
        dec a
        ld a,(waySeen)
        jr nz,.w
        xor a
.w:     ld (brkSize),a
        ret

; missile button: needs a target
launchMissile:
        ld a,(btnNew)
        bit BT_MISSILE,a
        ret z
        ld a,(missiles)
        or a
        ld hl,mNoMiss
        jr z,.say
        ld a,(brkSize)
        or a
        ld hl,mNoTgt
        jr z,.say
        ld a,(target)
        cp 1
        jr c,.say
        cp 4
        jr nc,.say
        call newThing
        ret z
        ld ix,0
        add ix,de
        ld (ix+O_TYPE),OT_SHOT
        ld (ix+O_AI),AI_HOMING
        ld a,(target)
        ld (ix+O_TIMER),a
        ld (ix+O_STYLE),#46
        ld (ix+O_SPEED),12
        ld (ix+O_FAST),1
        ld (ix+O_BLIP),#47
        ld (ix+O_POS+3),-1
        ld (ix+O_POS+5),2
        ld (ix+O_NOSE+5),63
        ld (ix+O_UP+3),63
        ld hl,missiles
        dec (hl)
        ld a,SFX_MISSILE
        call sfx
        ld hl,mMissile
.say:   ld c,#46
        jp say

; the shield comes back slowly
recharge:
        ld hl,shieldT
        ld a,(dt)
        add a,(hl)
        ld (hl),a
        ld c,a
        ld a,(shieldLv)         ; 24, 16, 8 ticks per point
        add a,a
        add a,a
        add a,a
        sub 32
        neg
        cp c
        ret nc
        ld (hl),0
        ld hl,shield
        ld a,(hl)
        cp GMAX
        ret nc
        inc (hl)
        ret

; ---------------------------------------------------------------- the way to the station
; wayDir = direction, wayDist = distance / 16. When it is near enough it becomes an object
STATION_IN  EQU 14000
travel: ld a,(OBJS+O_TYPE)
        or a
        jp nz,.object
        ; ---- far away: only the part of our speed towards it counts
        ld hl,(ownStep)
        srl h
        rr l
        srl h
        rr l
        srl h
        rr l
        ld c,l
        ld a,(wayDir+5)
        MUL16
        ex de,hl
        or a
        sbc hl,de
        add hl,hl
        add hl,hl               ; way in 8.8 of the units of wayDist
        ex de,hl
        ld a,d
        rla
        sbc a,a
        ld b,a                  ; its sign
        ld hl,(wayFrac)
        or a
        sbc hl,de               ; 24 bits
        ld (wayFrac),hl
        ld a,(wayDist+1)
        sbc a,b
        jp p,.pos
        xor a
.pos:   ld (wayDist+1),a
        ld hl,(wayDist)
        push hl
        ld a,PL_NEAR+(STATION_IN/4096)  ; the planet grows
        sub h
        jr c,.min
        cp PL_FAR
        jr nc,.r
.min:   ld a,PL_FAR
.r:     call planetSize
        ; ---- the radar shows the way
        ld hl,wayDir
        ld de,OBJS+O_POS
        ld b,3
.w:     push bc
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        push hl
        ld h,b
        ld l,c
        DUP 3
        sra b
        rr c
        EDUP
        or a
        sbc hl,bc
        ex de,hl
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ex de,hl
        pop hl
        pop bc
        djnz .w
        ld a,#47
        ld (OBJS+O_BLIP),a
        pop hl
        ld de,STATION_IN/16
        or a
        sbc hl,de
        ret nc
        ; ---- here it is
        ld de,OBJS
        ld hl,dStation
        call describe
        ld (ix+O_FIXED),1
        ld hl,wayDir
        call aimAt
        ld hl,VT                ; position = direction * 14000, rounded to 7/8
        ld de,OBJS+O_POS
        ld b,3
.c:     push bc
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        push hl
        ld h,b
        ld l,c
        sra b
        rr c
        sra b
        rr c
        sra b
        rr c
        or a
        sbc hl,bc
        ex de,hl
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ex de,hl
        pop hl
        pop bc
        djnz .c
        ; ---- it turns its slot towards us: nose = -direction, up and right perpendicular
        call negVT
        ld hl,VT
        ld de,OBJS+O_NOSE
        ld bc,6
        ldir
        ld iy,OBJS
        ld (iy+O_UP+3),63       ; up, made perpendicular below
        ld (iy+O_UP+1),20
        call square
        LEA O_UP
        call unit
        call square
        LEA O_UP
        call unit
        call rightAxis
        ld hl,mStation
        ld c,#47
        call say
        ld a,SFX_POD
        jp sfx
.object:
        ld iy,OBJS
        call bigXY
        ld (iy+O_DIST),a
        cp 62
        jr c,.near
        ; ---- too far away again
        LEA O_POS
        call aimAt
        ld l,a                  ; distance / 256 -> / 16
        ld h,0
        DUP 4
        add hl,hl
        EDUP
        ld (wayDist),hl
        ld hl,VT
        ld de,wayDir
        ld bc,6
        ldir
        ld (iy+O_TYPE),0
        ret
.near:  ld a,(picNo)            ; keep its axes straight
        and 31
        jr nz,.nk
        LEA O_NOSE
        call unit
        call square
        LEA O_UP
        call unit
        call rightAxis
.nk:    ; ---- close, ahead of us and nobody shooting: the docking computer takes over
        ld a,(iy+O_POS+5)
        cp 35
        ret nc
        cp 8
        ret c
        ld a,(hostCnt)
        or a
        ret nz
        call closeXY
        cp 11
        ret nc
        jp toDocking
dStation: DB OT_MODEL,MD_STATION,ST_STATION,#47,255,AI_NONE,0,0,0,#81

; right axis of IY (O_DU) = up x nose
rightAxis:
        ld h,high SQ8
        CROSS cRx,iy+O_UP+3,iy+O_NOSE+5,iy+O_UP+5,iy+O_NOSE+3
        CROSS cRy,iy+O_UP+5,iy+O_NOSE+1,iy+O_UP+1,iy+O_NOSE+5
        CROSS cRz,iy+O_UP+1,iy+O_NOSE+3,iy+O_UP+3,iy+O_NOSE+1
        LEA O_DU
        ld de,cRx
        ld b,3
.l:     ld (hl),0
        inc hl
        ld a,(de)
        ld (hl),a
        inc hl
        inc de
        djnz .l
        ret

; the jump to another system
jumpDrive:
        ld a,(jumpT)
        or a
        jr nz,.count
        ld a,(btnNew)
        bit BT_JUMP,a
        ret z
        ld a,(course)
        cp 255
        ld hl,mNoCourse
        jr z,.say
        ld a,(hostCnt)
        or a
        ld hl,mLocked
        jr nz,.say
        ld a,(courseLy)
        ld c,a
        ld a,(fuel)
        cp c
        ld hl,mNoFuel
        jr c,.say
        ld a,150
        ld (jumpT),a
        ld a,SFX_CHARGE
        call sfx
        ld hl,mJump
.say:   ld c,#46
        jp say
.count: ld c,a
        ld a,(dt)
        ld b,a
        ld a,c
        sub b
        jr z,.now
        jr c,.now
        ld (jumpT),a
        ret
.now:   xor a
        ld (jumpT),a
        jp toHyper

; ---------------------------------------------------------------- a sky that stands still
; As long as we fly straight on, planets and clouds stay where they are, so they simply remain on
; the screen. Their cells come first in the list of cells to hide: hideOld only has to start behind
; them. Whatever flew over them is found in the rest of that list, and only those cells are drawn
; again. Sets (dlist); carry = nothing of the sky has to be drawn
keepSky:
        xor a
        ld (litSet),a
        ; ---- one screen: where does its sky end, and was something over it?
        ld hl,(skyEnd)
        ld (skyEnds),hl
        ld a,(skyHurt)
        ld (skyEnds+2),a
        xor a
        ld (SB_NEB+SB_SKIP),a
        ld (SB_SUN+SB_SKIP),a
        ld (SB_PLANET+SB_SKIP),a
        ld (SB_GALAXY+SB_SKIP),a
        ld (plot.note),a
        call .cover
        ld (skyHurt),a
        ; ---- did the sky move?
        ld a,(turning)
        or a
        jr nz,.moved
        ld hl,SKYOBJ
        ld de,skyOld
        ld c,4
.body:  ld b,SO_FLAGS+1         ; place, radius, brightness: nothing else changes without a turn
.cmp:   ld a,(de)
        cp (hl)
        jp nz,.new
        inc de
        inc l
        djnz .cmp
        ld a,l
        add a,SB_SIZE-SO_FLAGS-1
        ld l,a
        dec c
        jr nz,.body
        ld hl,skyMark
        ld b,4
.cmpm:  ld a,(de)
        cp (hl)
        jr nz,.new
        inc de
        inc hl
        djnz .cmpm
        ld a,(skyStill)         ; the sky on the screen is the last picture's
        inc a
        cp 2
        jr c,.count
        ld a,1
.count: ld (skyStill),a
        cp 1
        jr c,.all
        ld hl,skyEnds
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,d
        or a
        jr z,.all
        ld (dlist),de
        ld (skyEnd),de
        ld a,(hl)
        or a
        jr nz,.hurt
        scf
        ret
.moved: ld a,255                ; that is never the same as anything
        ld (skyOld+SO_R),a
        jr .zero
.new:   ld hl,SKYOBJ
        ld de,skyOld
        ld a,4
.copy:  ld bc,SO_FLAGS+1
        ldir
        ld c,SB_SIZE-SO_FLAGS-1
        add hl,bc
        dec a
        jr nz,.copy
        ld hl,skyMark
        ld c,4
        ldir
.zero:  xor a
        ld (skyStill),a
.all:   ld hl,DLIST             ; hide everything
        ld (dlist),hl
        ret                     ; no carry

; which cells have been drawn over? DE -> their part of the list
.hurt:  ld (.sp+1),sp           ; 16 rows: first column, last + 1
        ld sp,DMG+32
        ld hl,0
        DUP 8
        push hl
        EDUP
        dec hl
        DUP 8
        push hl
        EDUP
.sp:    ld sp,0
        ld b,high DMG
.run:   ld a,(de)               ; page of the colours: #58 or #59
        or a
        jr z,.found
        inc de
        ld h,a
        ld a,(de)
        inc de
        ld l,a
        and 31
        ld c,a                  ; first column
        add hl,hl
        add hl,hl
        add hl,hl
        ld l,h                  ; #C0 + row = low DMG + row
        ld h,b
        ld a,(hl)
        cp c
        jr c,.n1
        ld (hl),c
.n1:    set 4,l
        ld a,(de)
        inc de
        add a,c
        cp (hl)
        jr c,.run
        ld (hl),a
        jr .run
        ; ---- which planets and clouds are concerned?
.found: ld ix,SKYOBJ
        ld bc,4*256
.look:  push bc
        call .touch
        pop bc
        sbc a,a
        inc a                   ; 0 = yes
        ld (ix+SB_SKIP),a
        jr nz,.no
        inc c
.no:    ld de,SB_SIZE
        add ix,de
        djnz .look
        ld a,c
        or a
        scf
        ret z
        ld a,drawSky.fix-drawSky.draw
        ld (drawSky.mode+1),a
        or a
        ret
.touch: ld a,(ix+SO_R)          ; carry = body IX lies under one of these cells
        or a
        ret z
        ld l,(ix+SO_CX)
        ld h,(ix+SO_CX+1)
        ld b,32
        call .span
        push bc
        ld l,(ix+SO_CY)
        ld h,(ix+SO_CY+1)
        ld b,VROWS
        call .span
        pop de                  ; E, D = columns, C, B = rows
        ld a,b
        sub c
        ret z
        ld b,a
        ld a,c
        add a,low DMG
        ld l,a
        ld h,high DMG
.row:   ld a,(hl)
        cp d
        jr nc,.out
        set 4,l
        ld a,e
        cp (hl)
        ret c
        res 4,l
.out:   inc l
        djnz .row
        or a
        ret
.span:  ld e,(ix+SO_R)          ; HL = centre, B = limit -> C = first cell, B = last + 1
        ld d,0
        push hl
        or a
        sbc hl,de
        call .cell
        ld c,a
        pop hl
        ld a,e
        add a,8
        ld e,a
        add hl,de
        call .cell
        ld b,a
        ret
.cell:  DUP 5
        add hl,hl
        EDUP
        ld a,h
        or a
        jp p,.lim
        xor a
.lim:   cp b
        ret c
        ld a,b
        ret

; will something be drawn over planets and clouds in this picture? A <> 0: yes
.cover: ld hl,0
        ld (skyMark),hl
        ld a,(viewFlags)        ; the crosshair comes or goes: draw everything
        and VF_CROSS
        ld h,a
        ld (skyMark+2),hl
        ld a,(turning)          ; do not bother
        or a
        ret nz
        ld hl,(boltPic)
        ld a,(boltPic+3)
        or h
        ret nz                  ; laser bolts
        ld hl,ORDER+1
.obj:   ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        inc hl
        ld a,d
        or a
        jr z,.marks
        push hl
        ld iyl,e
        ld iyh,d
        ld l,(iy+O_SX+1)
        ld h,(iy+O_SX+2)
        ld de,128
        add hl,de
        ld (.cx+1),hl
        ld l,(iy+O_SY+1)
        ld h,(iy+O_SY+2)
        ld de,VLINES/2
        add hl,de
        ld (.cy+1),hl
        ld a,(iy+O_TYPE)
        cp OT_BOOM
        ld a,(iy+O_SCALE)       ; more than its radius
        call nz,.size
        pop hl
        or a
        ret nz
        jr .obj
.marks: ld a,(brkSize)          ; the brackets
        or a
        ret z
        ld hl,(brkPos)
        ld d,0
        ld e,h
        ld (.cx+1),de
        ld e,l
        ld (.cy+1),de
        ex af,af'
        ld a,#C9                ; they stand in the corners of their box
        ld (.round),a
        ex af,af'
        call .box
        or a
        ret z
        ld a,(ORDER+2)
        or a
        ret nz
        ld hl,(brkPos)          ; nothing but the marks of the far station: they may stay
        ld (skyMark),hl         ; as well until they move
        ld a,(brkSize)
        ld (skyMark+2),a
        ld a,#C9
        ld (plot.note),a
        xor a
        ret
.size:  ld c,a                  ; the station is worth a closer look: 3/4 + 4 like its brackets
        xor a
        ld (.round),a
        ld a,iyh
        sub high OBJS
        or iyl
        ld a,c
        jr nz,.box
        srl c
        srl c
        sub c
        add a,4
; box or circle round .cx, .cy with the half size A: does it touch a body? A <> 0: yes
.box:   add a,12                ; whole cells, and the brackets come a little late
        ld c,a
        ld ix,SKYOBJ
        ld b,4
.next:  push bc
        call .near
        pop bc
        ld a,1
        ret c
        ld de,SB_SIZE
        add ix,de
        djnz .next
        xor a
        ret
.near:  ld a,(ix+SB_KIND)
        or a
        ret z
        ld a,(ix+SO_R)
        or a
        ret z
        add a,c
        ld b,a
        ld l,(ix+SO_CX)
        ld h,(ix+SO_CX+1)
.cx:    ld de,0
        call .gap
        ret nc
        ld (.dx+1),a
        ld l,(ix+SO_CY)
        ld h,(ix+SO_CY+1)
.cy:    ld de,0
        call .gap
        ret nc
.round: ret                     ; or NOP: the box is round, so are planets and suns
        ld l,a
        ld h,high SQLO
        ld e,(hl)
        inc h
        ld d,(hl)               ; DE = dy * dy / 8
.dx:    ld l,0
        ld a,(hl)
        dec h
        ld l,(hl)
        ld h,a
        add hl,de               ; HL = distance * distance / 8
        ld a,b
        add a,3                 ; cells can meet at their corners as well
        scf
        ret m
        ex de,hl
        ld l,a
        ld h,high SQLO
        ld a,(hl)
        inc h
        ld h,(hl)
        ld l,a
        ex de,hl
        or a
        sbc hl,de
        ret
.gap:   or a                    ; carry = HL and DE are less than B apart
        sbc hl,de
        ld a,h
        or a
        ld a,l
        jr z,.pos
        inc h
        ret nz
        neg
.pos:   cp b
        ret

; ---------------------------------------------------------------- exposure
; Bright things near us outshine the faint clouds: like in a camera they fade while the big white station
; is in view, a little when a ship comes close or two attack us, and after an explosion they come back
; slowly. (That also pays for drawing all this.)
cloudR:     DB 36,36,36,35,34,32,30,26,24,22,20,17,0    ; no light farther out, by steps of brightness
GLARE_MAX   EQU 12*16           ; no cloud has more than 12 steps of brightness
GLARE_BOOM  EQU 6*16
GLARE_NEAR  EQU 8*16
GLARE_TWO   EQU 4*16
NEAR_ON     EQU 22              ; so big (radius in pixels) a ship starts to outshine the sky ...
NEAR_OFF    EQU 18              ; ... and so small it ends
NEAR_BIG    EQU 31
exposure:
        ld ix,OBJS+O_SIZE       ; C = size of the biggest ship in view
        ld de,O_SIZE
        ld bc,#0300
.ship:  ld a,(ix+O_TYPE)
        dec a
        jr nz,.next
        ld a,(ix+O_SCALE)
        cp c
        jr c,.next
        ld c,a
.next:  add ix,de
        djnz .ship
        ld hl,crowd             ; one near ship is as much as two far ones
        ld a,(hl)
        or a
        ld a,NEAR_ON
        jr z,.near
        ld a,NEAR_OFF
.near:  cp c
        ld a,1
        jr c,.crowd
        ld a,(hostCnt)
        srl a
.crowd: ld (hl),a
        or a
        jr z,.seen              ; B = where the glare goes, still 0
        ld b,GLARE_TWO
        ld a,c
        cp NEAR_BIG
        jr c,.seen
        ld b,GLARE_NEAR
.seen:  ld hl,glare
        ld a,(dustMask)         ; an explosion? (Without a turn the sky had better stay as it is)
        or a
        jr nz,.calm
        ld b,(hl)
        ld a,(turning)
        or a
        jr z,.calm
        ld b,GLARE_BOOM
.calm:  ld a,(OBJS+O_TYPE)
        or a
        jr z,.go
        ld a,(OBJS+O_SCALE)
        or a
        jr z,.go
        ld b,GLARE_MAX
.go:    ld a,(dt)
        ld c,a
        ld a,(hl)
        cp b
        jr nc,.down
        add a,c                 ; quickly there
        add a,c
        add a,c
        cp b
        jr c,.set
        jr .lim
.down:  sub c                   ; slowly back
        jr c,.lim
        cp b
        jr nc,.set
.lim:   ld a,b
.set:   ld (hl),a
        and #F0
        ld b,a
        or 8
        ld (SB_NEB+SO_FLAGS),a
        ld (SB_GALAXY+SO_FLAGS),a
        ; ---- what is left of the clouds is smaller, the halo of a sun shrinks
        ld a,b
        rrca
        rrca
        rrca
        rrca
        ld c,a
        add a,low cloudR
        ld l,a
        ld h,high cloudR
        jr nc,.nc
        inc h
.nc:    ld a,(hl)
        ld (SB_NEB+SB_RAD),a
        ld (SB_GALAXY+SB_RAD),a
        srl c
        ld a,SUN_R
        sub c
        ld (SB_SUN+SB_RAD),a
        ; ---- and we have no eyes for dust
        ld a,b
        cp GLARE_MAX/3
        jr nc,.still
        ld a,(crowd)            ; nor in a fight against two
        or a
        ld a,VF_CROSS|VF_DUST
        jr z,.dust
.still: ld a,VF_CROSS
.dust:  ld (viewFlags),a
        ; ---- half of the stars vanish in the light of an explosion, or one group after the other when a
        ; ship is close or two attack; they come back in the same way
        ld hl,starGroups
        ld a,(dustMask)
        or a
        ld a,STARGRP/2
        jr z,.few
        ld a,(picNo)
        and 7
        ret nz
        ld a,(crowd)
        or a
        ld a,(hl)
        jr z,.more
        cp STARGRP/2
        ret z
        dec a
        jr .few
.more:  cp STARGRP
        ret z
        inc a
.few:   ld (hl),a
        ret

; ---------------------------------------------------------------- flight
stFlight:
        call flyInput
        call engines
        call guns
        call launchMissile
        call jumpDrive
        call recharge
        call things
        call aiming
        call director
        call travel
        call exposure
        call instruments
        call blip
        call mood
        call msgAge
        jp msgTick

; one blip of the radar per picture: the next object that is there, or was there
blip:   ld a,(radarNo)
        ld c,a
        ld b,NOBJ
.next:  inc c
        ld a,c
        and NOBJ-1
        jr z,.this              ; (number 0, the station, is always shown)
        ld c,a
        add a,a
        add a,a
        add a,low BLIPS+3
        ld l,a
        ld h,high BLIPS
        ld a,(hl)
        or a
        jr nz,.this
        ld a,c
        rrca
        rrca
        ld l,a
        and 1
        add a,high OBJS
        ld h,a
        ld a,l
        and #C0
        ld l,a
        ld a,(hl)
        or a
        jr nz,.this
        djnz .next
.this:  dec c                   ; (radar begins with the one after this)
        ld a,c
        and NOBJ-1
        ld (radarNo),a
        jp radar
toDead:   ld a,LV_DEAD
        jr toLeave
toDocking: ld a,LV_DOCK
        jr toLeave
toHyper:  ld a,LV_HYPER
toLeave: ld hl,leave            ; the first reason counts
        inc (hl)
        dec (hl)
        ret nz
        ld (hl),a
        ret
