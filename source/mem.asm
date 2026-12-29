; ============================================================================
;  Memory map, 48K single load
;
;  #4000-#5AFF screen (drawn direct, single buffer)
;  #5B00-#FEFF code, data and buffers, one image (main.asm lays it out and
;              asserts the end; buffer labels live there, page aligned where
;              the code needs it)
;  #FF00-#FFFF stack
; ============================================================================

STACK       EQU #FF00
GAMEBANK    EQU 0               ; kept so BANK sites assemble; BANK is a no-op
ARTBANK     EQU 0
MAPS_A      EQU 0               ; SO_BANK is now a kind: 0 planet, 1 sun, 2 fire
MAPS_B      EQU 0

FT_LAMP     EQU 48
shadeHull   EQU #0200           ; material IDs in model records (was a table page)
shadeDark   EQU #0300
