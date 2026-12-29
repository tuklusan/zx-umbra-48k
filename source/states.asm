; ============================================================================
;  The course of the game (bank 6): title, launch, flight, docking, station, end
;
;  This is an ordinary program; every "call flightFrame" is one picture. The kernel
;  calls the routine in (state) while it prepares that picture.
; ============================================================================
LV_DEAD     EQU 1
LV_DOCK     EQU 2
LV_HYPER    EQU 3
LV_GO       EQU 1

game:   ld hl,STARS             ; the same stars everywhere, but nobody has counted them
        ld b,STARGRP*4
.st:    push hl
        call rnd
        pop hl
        ld (hl),a
        inc hl
        djnz .st

; ---------------------------------------------------------------- title
title:  ld sp,STACK
        ld a,MUS_TITLE
        call song
        call titleScene
        call play
        call newGame
        ; falls into the launch

; ---------------------------------------------------------------- out of the station
launch: call cockpit
        ld hl,mLaunch
        ld c,#46
        call say
        call typeOut
        xor a
        ld (calmT),a
        ld a,MUS_SPACE
        call song
        ld a,SFX_TUNNEL
        call sfx
        xor a
        call corridor
        ld a,(sysNo)
        call loadSystem
        ld a,PL_NEAR
        call planetSize
        call clearSpace
        call stationBehind
        ld hl,300
        ld (waveT),hl
        ld a,2
        ld (waves),a
        ld a,(course)
        inc a
        ld hl,mFirst
        ld c,#45
        call nz,say
fly:    ld a,VF_CROSS|VF_DUST
        ld (viewFlags),a
        ld hl,stFlight
        ld (state),hl
        call play
        cp LV_DEAD
        jp z,dead
        cp LV_DOCK
        jp z,docking

; ---------------------------------------------------------------- to another star
        xor a
        ld (viewFlags),a
        ld a,SFX_TUNNEL
        call sfx
        call whirl
        ld hl,courseLy
        ld a,(fuel)
        sub (hl)
        ld (fuel),a
        ld a,(course)
        ld (sysNo),a
        ld a,255
        ld (course),a
        call newPrices
        ld a,(sysNo)
        call loadSystem
        call clearSpace
        ld hl,6500              ; * 16 units to go
        ld (wayDist),hl
        ld a,(sysNo)            ; the station keeps clear of planet and sun
        call sysPtr
        ld a,(ix+SY_SKY)
        add a,a
        ld c,a
        add a,a
        add a,c
        ld c,a
        ld b,0
        ld hl,ways-6            ; (arrangement 0 is not used here)
        add hl,bc
        ld de,wayDir
        ld c,6
        ldir
        ld a,(danger)
        add a,2
        ld (waves),a
        ld hl,250
        ld (waveT),hl
        ld de,LINEBUF
        ld hl,mWelcome
        call copyStr
        call sysName
        call copyStr
        call endStr
        ld hl,LINEBUF
        ld c,#47
        call say
        jp fly

; ---------------------------------------------------------------- the computer flies us in
docking:
        ld hl,rateX             ; it stops our turn at once: then the sky can stay
        ld de,rateX+1
        ld bc,accX-rateX-1
        ld (hl),0
        ldir
        ld a,STARGRP/2
        ld (starGroups),a
        xor a
        ld (viewFlags),a
        ld hl,mDocking
        ld c,#47
        call say
        ld a,MUS_WALTZ
        call song
        ld hl,stDocking
        ld (state),hl
        call play
        ld a,SFX_TUNNEL
        call sfx
        ld a,1
        call corridor

; ---------------------------------------------------------------- in the station
docked: call dockScene
        ld a,LV_GO
        call play
        jp launch

; pictures until somebody wants to leave: A = reason
play:   xor a
        ld (leave),a
.l:     call flightFrame
        ld a,(leave)
        or a
        jr z,.l
        ld hl,roar
        ld (hl),0
        ret

; ---------------------------------------------------------------- the end
dead:   xor a
        ld (viewFlags),a
        ld hl,mLost
        ld c,#42
        call say
        ld a,MUS_OVER
        call song
        ld hl,OBJS              ; nobody shoots any more
        ld de,O_SIZE
        ld b,NOBJ
.s:     ld a,(hl)
        cp OT_SHOT
        jr nz,.ns
        ld (hl),0
.ns:    add hl,de
        djnz .s
        ld b,3                  ; fire all around
        ld hl,.booms
.b:     push bc
        push hl
        call newThing
        pop hl
        jr z,.nb
        ld a,OT_BOOM
        ld (de),a
        push hl
        ld hl,O_AGE
        add hl,de
        ld c,b
        pop hl
        ld a,e
        add a,O_POS
        ld e,a
        ld bc,6
        ldir
.nb:    pop bc
        djnz .b
        ld a,SFX_BOOM
        call sfx
        ld a,7
        ld (border),a
        ld hl,0
        ld (timer),hl
        ld hl,stDead
        ld (state),hl
        call play
        jp title
.booms: DW -350,100,1300, 420,-160,1700, 0,260,1500
stDead: call timing
        ld hl,rateX
        ld de,rateX+1
        ld bc,3
        ld (hl),0
        ldir
        ld a,(border)
        or a
        jr z,.nb
        dec a
        ld (border),a
.nb:    ld a,3
        ld (stX),a
        xor a
        ld (stY),a
        call ageBooms
        call msgTick
        ld hl,(timer)
        ld de,110
        or a
        sbc hl,de
        ret c
        ld a,h
        or a
        jr nz,.wait
        ld a,l
        cp 5
        jr nc,.wait
        jp overPage
.wait:  call readInput
        ld a,(btnNew)
        and 1<<BT_FIRE
        ret z
        ld a,LV_GO
        ld (leave),a
        ret

; explosions get older, everything else stays as it is
ageBooms:
        ld iy,OBJS
        ld b,NOBJ
.n:     ld a,(iy+O_TYPE)
        cp OT_BOOM
        jr nz,.no
        ld a,(dt)
        add a,(iy+O_AGE)
        ld (iy+O_AGE),a
        cp 64
        jr c,.no
        ld (iy+O_TYPE),0
.no:    ld de,O_SIZE
        add iy,de
        djnz .n
        ret
; the time since the scene began
timing: ld hl,(timer)
        ld a,(dt)
        ld e,a
        ld d,0
        add hl,de
        ld (timer),hl
        ret

; ---------------------------------------------------------------- a new pilot
newGame:
        ld hl,gameVars
        ld de,gameVars+1
        ld bc,gameVarsEnd-gameVars-1
        ld (hl),0
        ldir
        ld hl,250
        ld (credits),hl
        ld a,GMAX
        ld (hull),a
        ld (shield),a
        ld a,FUELMAX
        ld (fuel),a
        ld a,2
        ld (missiles),a
        ld a,8
        ld (holdMax),a
        ld a,1
        ld (laser),a
        ld (shieldLv),a
        ld a,START_SYS
        ld (sysNo),a
        call newPrices
        xor a                   ; the first course is already set
setCourse:                      ; A = 0..5: one of the neighbours
        call nearPtr
        ld a,(hl)
        ld (course),a
        inc hl
        ld a,(hl)
        ld (courseLy),a
        ret
nearPtr:                        ; A = 0..5 -> HL -> neighbour, distance
        ld c,a
        ld a,(sysNo)
        add a,a
        ld l,a
        ld h,0
        ld d,h
        ld e,l
        add hl,hl
        add hl,de               ; sysNo*6
        ld a,c
        add a,l
        ld l,a                  ; entry 0..191
        ld c,l
        srl l
        ld h,0
        ld d,h
        ld e,l
        add hl,hl
        add hl,de               ; (entry/2)*3
        ld de,nearTab
        add hl,de
        bit 0,c
        jr nz,.odd
        ld a,(hl)
        inc hl
        ld b,(hl)
        ld a,b
        and 15
        ld d,a
        ld a,(hl)
        dec hl
        ld e,(hl)
        jr .unpack
.odd:   inc hl
        ld a,(hl)
        rrca
        rrca
        rrca
        rrca
        and 15
        ld e,a
        inc hl
        ld a,(hl)
        add a,a
        add a,a
        add a,a
        add a,a
        or e
        ld e,a
        ld a,(hl)
        rrca
        rrca
        rrca
        rrca
        and 15
        ld d,a
.unpack:                        ; DE = neighbour | distance<<5
        ld a,e
        and 31
        ld hl,nearTmp
        ld (hl),a
        inc hl
        ld a,e
        rrca
        rrca
        rrca
        rrca
        rrca
        and 7
        ld e,a
        ld a,d
        add a,a
        add a,a
        add a,a
        or e
        ld (hl),a
        dec hl
        ret
nearTmp: DB 0,0

; the station we have just left lies behind us
stationBehind:
        ld hl,dStation
        ld de,OBJS
        call describe
        ld (ix+O_FIXED),1
        ld (ix+O_POS+5),-10
        ld (ix+O_NOSE+5),63
        ld (ix+O_UP+3),63
        ld (ix+O_DU+1),63
        ret

; ---------------------------------------------------------------- flying in
stDocking:
        call timing
        ld hl,picNo
        inc (hl)
        xor a
        ld (stX),a
        ld (stY),a
        ld (dustNow),a
        ld h,a
        ld l,a
        ld (ownStep),hl
        ld ix,OBJS
        ld l,(ix+O_POS)         ; it slides into the middle
        ld h,(ix+O_POS+1)
        call .centre
        ld (ix+O_POS),l
        ld (ix+O_POS+1),h
        ld l,(ix+O_POS+2)
        ld h,(ix+O_POS+3)
        call .centre
        ld (ix+O_POS+2),l
        ld (ix+O_POS+3),h
        ld l,(ix+O_POS+4)       ; and comes nearer
        ld h,(ix+O_POS+5)
        ld a,(dt)
        ld b,a
        ld de,-40
.z:     add hl,de
        djnz .z
        ld (ix+O_POS+4),l
        ld (ix+O_POS+5),h
        ld a,h                  ; until it fills the view: then we dive into it
        cp 30
        jr nc,.go
        ld a,LV_GO
        ld (leave),a
.go:    call instruments
        call radar
        jp msgTick
.centre:
        ld d,h                  ; HL -= HL / 8
        ld e,l
        sra d
        rr e
        sra d
        rr e
        sra d
        rr e
        or a
        sbc hl,de
        ret

; ---------------------------------------------------------------- title
titleScene:
        ld a,(seed)
        and 31
        ld (sysNo),a
        call loadSystem
        xor a
        call arrange
        call clearSpace
        xor a
        ld (viewFlags),a
        ld (paradeNo),a
        ld (swing),a
        ld a,SHOWNEXT-1
        ld (showT),a
        ld hl,.light            ; the light comes from behind us
        ld de,sunDir
        ld bc,6
        ldir
        ld hl,.planet
        ld de,SB_PLANET+SB_POS
        ld bc,6
        ldir
        ld a,42
        call planetSize
        call clearPanel
        call drawLogo
        call titleText
        ld hl,stTitle
        ld (state),hl
        ret
.light: DW -10200,7600,-9900
.planet: DW 7600,2200,14055
TITLEX      EQU 232             ; there it stands on the screen
TITLEY      EQU 34

stTitle:
        call readInput
        ld a,(btnNew)
        and 1<<BT_FIRE
        jr z,.nf
        ld a,LV_GO
        ld (leave),a
.nf:    ld a,(picNo)            ; the view swings gently from side to side. We steer by the planet,
        inc a                   ; so it never drifts away
        ld (picNo),a
        ld hl,swing
        and 3
        jr nz,.sw
        inc (hl)
.sw:    ld l,(hl)
        ld h,high SINE
        ld a,(hl)
        sra a
        sra a
        add a,TITLEX
        ld b,a
        ld a,(SB_PLANET+SO_CX)
        sub b
        sra a
        ld (stX),a
        sla l
        ld a,(hl)
        sra a
        sra a
        sra a
        sra a
        add a,TITLEY
        ld hl,SB_PLANET+SO_CY
        sub (hl)
        sra a
        ld (stY),a
        jp showShip

; ---------------------------------------------------------------- text output
; HL -> text in this bank, DE = row, column, C = colour
printAt:
        push de
        push bc
        ld de,LINEBUF
        call copyStr
        call endStr
        pop bc
        pop de
        ld hl,LINEBUF
        jp print
copyStr:                        ; HL -> text, DE -> place; both behind it afterwards
        ld a,(hl)
        inc hl
        or a
        ret z
        ld (de),a
        inc de
        jr copyStr
endStr: xor a
        ld (de),a
        ret
; word A of a list at HL
word:   or a
        ret z
        ld b,a
.w:     ld a,(hl)
        inc hl
        or a
        jr nz,.w
        djnz .w
        ret
modelName:                      ; A = model -> HL
        srl a
        ld hl,names
        jr word
sysName:                        ; HL -> name of the system we are in
        ld a,(sysNo)
nameOf: ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld bc,systems
        add hl,bc
        ret
; HL = number, DE -> place: decimal digits, no zeros in front
putNum: ld ix,.tab
        ld b,0                  ; anything printed yet?
.d:     push de
        ld e,(ix+0)
        ld d,(ix+1)
        inc ix
        inc ix
        ld a,'0'-1
.s:     inc a
        or a
        sbc hl,de
        jr nc,.s
        add hl,de
        pop de
        ld c,a
        cp '0'
        jr nz,.p
        ld a,b
        or a
        jr nz,.p
        ld a,ixl                ; the last digit always shows
        cp low .tabEnd
        jr nz,.n
.p:     ld a,c
        ld (de),a
        inc de
        inc b
.n:     ld a,ixl
        cp low .tabEnd
        jr nz,.d
        ret
.tab:   DW 10000,1000,100,10,1
.tabEnd:
; A tenths -> "n.n"
putTenths:
        ld c,'0'-1
.t:     inc c
        sub 10
        jr nc,.t
        add a,10+'0'
        ex de,hl
        ld (hl),c
        inc hl
        ld (hl),'.'
        inc hl
        ld (hl),a
        inc hl
        ex de,hl
        ret

; a whole line of 32 letters is put together in LINEBUF
newLine:
        push hl
        push bc
        ld hl,LINEBUF
        ld de,LINEBUF+1
        ld bc,31
        ld (hl),' '
        ldir
        xor a
        ld (de),a
        pop bc
        pop hl
        ret
centred:                        ; HL -> text: a new line with it in the middle
        call newLine
        push hl
        ld b,255
.l:     ld a,(hl)
        inc hl
        inc b
        or a
        jr nz,.l
        pop hl
        ld a,32
        sub b
        rra
inLine:                         ; HL -> text, A = column
        call at
        jp copyStr
at:     add a,low LINEBUF       ; A = column -> DE
        ld e,a
        ld d,high LINEBUF
        ret
showLine:                       ; A = row, C = colour
        ld d,a
        ld e,0
        ld hl,LINEBUF
        jp print
clearPanel:
        ld a,PANEL
.r:     push af
        call newLine
        pop af
        push af
        ld c,#45
        call showLine
        pop af
        inc a
        cp 24
        jr c,.r
        ret
; types the message out before something without a console begins
typeOut:
        ld b,MSGLEN/2
.t:     push bc
        call msgTick
        pop bc
        djnz .t
        ret

; ---------------------------------------------------------------- cockpit
cockpit:
        call drawCockpit
        ld hl,BLIPS             ; the radar is empty
        ld de,BLIPS+1
        ld bc,NOBJ*4-1
        ld (hl),0
        ldir
        ld hl,last              ; and all instruments have to be drawn
        ld de,last+1
        ld bc,lastEnd-last-1
        ld (hl),255
        ldir
        ld b,13
.i:     push bc
        call instruments
        pop bc
        djnz .i
        ret

; two instruments per picture; they are only drawn when they have changed
instruments:
        ld a,(instNo)
        rra
        ld hl,iShield
        jr nc,.f
        ld hl,iHeat
.f:     call .go
        ld a,(instNo)
        inc a
        cp 11
        jr c,.n
        xor a
.n:     ld (instNo),a
        add a,a
        ld l,a
        ld h,0
        ld de,.tab
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
.go:    jp (hl)
.tab:   DW iHull,iSpeed,iFuel,iRockets,iCredits,iKills,iCargo,iRange,iTarget,iTgtHull,iCourse

iShield: ld a,(shield)
        ld hl,last+0
        ld de,#1106
iGauge: cp (hl)
        ret z
        ld (hl),a
        jp gauge
iHeat:  ld a,(heat)
        ld hl,last+1
        ld de,#1306
        jr iGauge
iHull:  ld a,(hull)
        ld hl,last+2
        ld de,#1206
        jr iGauge
iSpeed: ld a,(speed)            ; * 5/8
        call .s
        ld hl,last+3
        ld de,#111D
        jr iGauge
.s:     ld c,a
        srl a
        srl a
        srl a
        ld b,a
        ld a,c
        srl a
        add a,b
        cp GMAX
        ret c
        ld a,GMAX
        ret
iFuel:  ld a,(fuel)
        call iSpeed.s
        ld hl,last+4
        ld de,#1406
        jr iGauge
iRockets:
        ld a,(missiles)
        ld hl,last+5
        cp (hl)
        ret z
        ld (hl),a
        ld c,a
        call blank6
        ld a,c
        or a
        jr z,.p
        ld b,a
        ld hl,LINEBUF
.r:     ld (hl),'#'
        inc l
        djnz .r
.p:     ld de,#121C
        ld c,#46
        ld a,4                  ; four rocket marks fit cols 28-31
        jp printN
print6: ld hl,LINEBUF
        jp print
blank6: ld hl,LINEBUF           ; six blanks
        ld b,6
.b:     ld (hl),' '
        inc l
        djnz .b
        ld (hl),0
        ret
iCredits:
        ld hl,(credits)
        ld de,(last+6)
        or a
        sbc hl,de
        ret z
        add hl,de
        ld (last+6),hl
        ld de,#131A
        ld c,#46
iNumber:                        ; HL = number, DE = place, C = colour
        push de
        push bc
        push hl
        call blank6
        pop hl
        ld de,LINEBUF
        call putNum
        pop bc
        pop de
        ld a,e                  ; cols 27-31 hold five, cols 26-31 six
        cp 27
        ld a,6
        jr c,.w
        ld a,5
.w:     jp printN
iKills: ld hl,(kills)
        ld de,(last+8)
        or a
        sbc hl,de
        ret z
        add hl,de
        ld (last+8),hl
        ld de,#141B
        ld c,#47
        jr iNumber
iCargo: call cargoSum
        ld hl,last+10
        cp (hl)
        ret z
        ld (hl),a
        ld c,a
        call blank6
        ld de,LINEBUF
        call putCargo
        ld de,#151B
        ld c,#47
        ld a,5
        jp printN
putCargo:                       ; C = used -> "3/8" at DE
        ld l,c
        ld h,0
        call putNum
        ld a,'/'
        ld (de),a
        inc de
        ld a,(holdMax)
        ld l,a
        ld h,0
        jp putNum
; ---- what we aim at
iRange: call targetPtr
        ld a,255
        jr nc,.none
        push ix
        pop iy
        call bigXY
        ld c,a
        srl a
        srl a
        srl a
        ld b,a
        ld a,c
        srl a
        sub b                   ; about 3/8
.none:  ld hl,last+11
        cp (hl)
        ret z
        ld (hl),a
        ld c,a
        call blank6
        ld a,c
        inc a
        jr z,.p
        ld l,c
        ld h,0
        ld de,LINEBUF
        call putNum
        ld a,'K'
        ld (de),a
        inc e
        ld a,'M'
        ld (de),a
.p:     ld de,#1506
        ld a,(last+11)          ; green: the laser reaches it
        cp LASERZ*3/8+1
        ld c,#44
        jr c,.pr
        ld c,#42
.pr:    jp print6
iTarget:
        call targetPtr
        ld a,254
        jr nc,.none
        ld a,(ix+O_MODEL)
.none:  ld hl,last+12
        cp (hl)
        ret z
        ld (hl),a
        push af
        call newLine
        pop af
        cp 254
        jr z,.p
        call modelName
        xor a
        call inLine
.p:     ld de,#1600
        ld a,9
        ld c,#46
; the first A letters of LINEBUF at DE
printN: ld hl,LINEBUF
        push hl
        add a,l
        ld l,a
        ld (hl),0
        pop hl
        jp print
iTgtHull:
        call targetPtr
        ld a,0
        jr nc,.none
        ld a,(ix+O_HULL)
        add a,6
        srl a
        srl a
        srl a
        cp 9
        jr c,.none
        ld a,9
.none:  ld hl,last+13
        cp (hl)
        ret z
        ld (hl),a
        push af
        call newLine
        pop af
        or a
        jr z,.p
        ld b,a
        ld hl,LINEBUF
.b:     ld (hl),']'
        inc l
        djnz .b
.p:     ld de,#1700
        ld a,9
        ld c,#42
        jr printN
targetPtr:                      ; carry: IX -> target
        ld a,(target)
        cp NOBJ
        ret nc
        call objPtr
        ld a,(ix+O_TYPE)
        dec a
        jr nz,.no
        scf
        ret
.no:    or a
        ret
; ---- where we want to go
iCourse:
        ld a,(course)
        ld hl,last+14
        cp (hl)
        ret z
        ld (hl),a
        push af
        call newLine
        pop af
        cp 255
        ld hl,tNone
        jr z,.n
        call nameOf
.n:     xor a
        call inLine
        ld de,#1716
        ld a,10
        ld c,#46
        call printN
        call blank6
        ld a,(course)
        inc a
        jr z,.p
        ld a,(courseLy)
        ld de,LINEBUF
        call putTenths
        ld a,'L'
        ld (de),a
        inc de
        ld a,'Y'
        ld (de),a
.p:     ld de,#161A
        ld c,#46
        jp print6
