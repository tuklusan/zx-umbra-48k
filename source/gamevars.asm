; ============================================================================
;  Variables of the game (bank 6)
; ============================================================================
SFX_SHOT    EQU 1
SFX_LASER   EQU 2
SFX_HIT     EQU 3
SFX_BOOM    EQU 4
SFX_OUCH    EQU 5
SFX_POD     EQU 6
SFX_ALARM   EQU 7
SFX_MISSILE EQU 8
SFX_CHARGE  EQU 9
SFX_TUNNEL  EQU 10
SFX_CLICK   EQU 11
SFX_NO      EQU 12
MUS_TITLE   EQU 1
MUS_SPACE   EQU 2
MUS_FIGHT   EQU 3
MUS_WALTZ   EQU 4
MUS_OVER    EQU 5

state:      DW 0                ; what to do while a picture is prepared
leave:      DB 0                ; <> 0: the scene is over
timer:      DW 0                ; ticks since the scene began
picNo:      DB 0
swing:      DB 0
paradeNo:   DB 0
showT:      DB 0
msgTime:    DB 0
instNo:     DB 0
last:       DS 15               ; what the instruments show
lastEnd:
; ---- menus
page:       DB 0
sel:        DB 0
item:       DB 0
stickX:     DB 0
stickY:     DB 0
keyLast:    DB 0
keyTime:    DB 0
; ---- pilots
VT:         DS 6
cosine:     DB 0
gunPause:   DB 50
danger:     DB 0
hostCnt:    DB 0
hostNew:    DB 0
reserve:    DB 0                ; ships of a group that are still to come
group:      DW 0                ; what they are
groupT:     DB 0                ; ticks until the next one comes
calmT:      DB 0                ; ticks until the music calms down after a fight
planetPal:  DB 0                ; colours of the planet when it is big
planetLut:  DB 255              ; and the ones in its lookup table
skyStill:   DB 0                ; pictures in a row before this one that had the same sky, up to 2
skyHurt:    DB 1                ; <> 0: something lies over the sky in this picture
skyEnds:    DS 6                ; for both screens: end of the sky's cells in the list, 0 = draw all of it;
                                ; <> 0: something was drawn over them
skyMark:    DS 4                ; marks of the far station if they lie over a cloud: y, x, size; crosshair
skyOld:     DS 4*(SO_FLAGS+1)+4 ; the sky of the last picture, and these marks
; ---- everything up to gameVarsEnd is cleared for a new game
gameVars:
sysNo:      DB 0
course:     DB 0
courseLy:   DB 0
credits:    DW 0
kills:      DW 0
bounty:     DW 0
hold:       DS 6
holdMax:    DB 0
prices:     DS 12
missiles:   DB 0
laser:      DB 0
shield:     DB 0
shieldT:    DB 0
shieldLv:   DB 0
hull:       DB 0
fuel:       DB 0
heat:       DB 0
heatT:      DB 0
gunT:       DB 0
tooHot:     DB 0
boltClk:    DB 0
boltAge:    DB 255,255
target:     DB 255
waves:      DB 0
waveT:      DW 0
wayFrac:    DB 0                ; one number of 24 bits: fraction and
wayDist:    DW 0                ; distance to the station / 16
jumpT:      DB 0
glare:      DB 0                ; how much the station outshines the clouds
crowd:      DB 0                ; not 0: two attack or a ship is near
gameVarsEnd:
