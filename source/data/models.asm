; ---- KESTREL
M_KESTREL:
        DB 5,12,52,12
        DW KESTREL_path,KESTREL_faces,KESTREL_edges,KESTREL_det,KESTREL_dots,KESTREL_balls
KESTREL_path:                     ; 961 T per coordinate
        ld hl,(axN)
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        ld (axT+0),hl
        ld hl,(axR)
        add hl,hl
        add hl,hl
        add hl,hl
        ld (axT+2),hl
        ld hl,(axU)
        add hl,hl
        ld (axT+4),hl
        ld hl,(axN)
        add hl,hl
        add hl,hl
        ld (axT+6),hl
        ld hl,(axO)
        ld (ix+10),h
        ld bc,(axT+0)
        or a
        sbc hl,bc
        ld (ix+11),h
        ld bc,(axR)
        ld de,(axU)
        add hl,bc
        add hl,de
        ld (ix+1),h
        ld bc,(axT+2)
        or a
        sbc hl,bc
        add hl,de
        add hl,de
        ld (ix+7),h
        ld de,(axR)
        or a
        sbc hl,de
        or a
        sbc hl,de
        add hl,bc
        add hl,bc
        ld (ix+2),h
        ld de,(axT+4)
        or a
        sbc hl,bc
        or a
        sbc hl,de
        ld (ix+6),h
        ld bc,(axT+6)
        or a
        sbc hl,de
        add hl,bc
        ld (ix+5),h
        ld bc,(axR)
        add hl,bc
        add hl,bc
        ld (ix+0),h
        add hl,bc
        add hl,bc
        add hl,bc
        add hl,de
        ld (ix+4),h
        ld de,(axT+2)
        or a
        sbc hl,de
        ld (ix+9),h
        ld bc,(axT+0)
        add hl,bc
        add hl,bc
        ld (ix+8),h
        add hl,de
        ld (ix+3),h
        ret
KESTREL_faces:
        DB 1,FT_X+1,FT_X+3,FT_X+2,103,117,122,high shadeHull,1,high shadeDark,2
        DB 1,FT_X+6,FT_X+7,FT_X+8,105,117,122,high shadeHull,3,high shadeDark,4
        DB 0
KESTREL_edges:
        DB 1,2,FT_Y+4,FT_Y+3
        DB 1,2,FT_Y+3,FT_Y+2
        DB 1,2,FT_Y+2,FT_Y+1
        DB 1,2,FT_Y+1,FT_Y+0
        DB 1,2,FT_Y+0,FT_Y+4
        DB 3,4,FT_Y+5,FT_Y+6
        DB 3,4,FT_Y+6,FT_Y+7
        DB 3,4,FT_Y+7,FT_Y+8
        DB 3,4,FT_Y+8,FT_Y+9
        DB 3,4,FT_Y+9,FT_Y+5
        DB 255
KESTREL_det EQU 0
KESTREL_dots:
        DB 255
KESTREL_balls:
        DB 2
        DB FT_X+10,33,8,61
        DB FT_X+11,20,3,1
        DB FT_X+10,33,8,61
        DB FT_X+11,20,3,1
; ---- LANCER
M_LANCER:
        DB 5,6,50,6
        DW LANCER_path,LANCER_faces,LANCER_edges,LANCER_det,LANCER_dots,LANCER_balls
LANCER_path:                     ; 556 T per coordinate
        ld hl,(axR)
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        add hl,hl
        add hl,de
        ld (axT+0),hl
        ld hl,(axN)
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de
        ld (axT+2),hl
        ld hl,(axO)
        ld bc,(axT+0)
        ld de,(axT+2)
        or a
        sbc hl,bc
        or a
        sbc hl,de
        ld (ix+3),h
        add hl,bc
        add hl,bc
        ld (ix+1),h
        ld de,(axN)
        or a
        sbc hl,bc
        add hl,de
        add hl,de
        ld (ix+2),h
        ld bc,(axU)
        add hl,bc
        add hl,bc
        add hl,de
        add hl,de
        ld (ix+4),h
        or a
        sbc hl,bc
        or a
        sbc hl,de
        ld (ix+5),h
        ld de,(axT+2)
        or a
        sbc hl,bc
        add hl,de
        add hl,de
        ld (ix+0),h
        ret
LANCER_faces:
        DB 2,FT_X+0,FT_X+1,FT_X+4,105,117,123,high shadeHull,1
        DB 2,FT_X+0,FT_X+4,FT_X+3,103,117,123,high shadeHull,2
        DB 2,FT_X+1,FT_X+2,FT_X+4,103,116,119,high shadeDark,3
        DB 2,FT_X+3,FT_X+4,FT_X+2,105,116,119,high shadeDark,4
        DB 2,FT_X+0,FT_X+3,FT_X+1,104,109,122,high shadeDark,5
        DB 0
LANCER_edges:
        DB 1,5,FT_Y+0,FT_Y+1
        DB 1,3,FT_Y+1,FT_Y+4
        DB 1,2,FT_Y+4,FT_Y+0
        DB 2,4,FT_Y+4,FT_Y+3
        DB 2,5,FT_Y+3,FT_Y+0
        DB 3,5,FT_Y+1,FT_Y+2
        DB 3,4,FT_Y+2,FT_Y+4
        DB 4,5,FT_Y+2,FT_Y+3
        DB 255
LANCER_det EQU 0
LANCER_dots:
        DB 61,FT_LAMP+3,FT_Y+1
        DB 61,FT_LAMP+4,FT_Y+3
        DB 255
LANCER_balls:
        DB 1
        DB FT_X+5,22,3,3
        DB FT_X+5,22,3,3
; ---- HAULER
M_HAULER:
        DB 5,13,33,13
        DW HAULER_path,HAULER_faces,HAULER_edges,HAULER_det,HAULER_dots,HAULER_balls
HAULER_path:                     ; 1163 T per coordinate
        ld hl,(axN)
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        add hl,hl
        add hl,de
        ld (axT+0),hl
        ld hl,(axU)
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        ld (axT+2),hl
        ld hl,(axR)
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        add hl,hl
        add hl,de
        ld (axT+4),hl
        ld hl,(axR)
        add hl,hl
        ld (axT+6),hl
        ld hl,(axO)
        ld bc,(axU)
        ld de,(axN)
        add hl,bc
        add hl,de
        ld (ix+8),h
        ld bc,(axR)
        or a
        sbc hl,bc
        add hl,de
        add hl,de
        ld (ix+6),h
        add hl,bc
        add hl,bc
        ld (ix+4),h
        ld de,(axU)
        or a
        sbc hl,bc
        add hl,de
        ld bc,(axT+0)
        or a
        sbc hl,bc
        ld (ix+3),h
        ld bc,(axT+2)
        ld de,(axN)
        add hl,bc
        or a
        sbc hl,de
        or a
        sbc hl,de
        ld (ix+9),h
        or a
        sbc hl,de
        or a
        sbc hl,de
        ld (ix+12),h
        or a
        sbc hl,bc
        or a
        sbc hl,bc
        add hl,de
        ld bc,(axT+4)
        or a
        sbc hl,bc
        ld (ix+11),h
        add hl,bc
        add hl,bc
        ld (ix+10),h
        add hl,de
        add hl,de
        ld (ix+5),h
        or a
        sbc hl,bc
        or a
        sbc hl,bc
        ld (ix+7),h
        ld de,(axU)
        add hl,bc
        add hl,de
        ld bc,(axT+0)
        add hl,bc
        add hl,bc
        ld (ix+0),h
        ld de,(axT+6)
        add hl,de
        or a
        sbc hl,bc
        or a
        sbc hl,bc
        ld (ix+1),h
        or a
        sbc hl,de
        or a
        sbc hl,de
        ld (ix+2),h
        ret
HAULER_faces:
        DB 2,FT_X+0,FT_X+1,FT_X+3,107,116,122,high shadeHull,1
        DB 2,FT_X+0,FT_X+3,FT_X+2,101,116,122,high shadeHull,2
        DB 2,FT_X+0,FT_X+2,FT_X+1,104,109,122,high shadeDark,3
        DB 2,FT_X+1,FT_X+2,FT_X+3,104,115,119,high shadeDark,4
        DB 1,FT_X+4,FT_X+5,FT_X+1,105,117,122,high shadeHull,5,high shadeDark,6
        DB 1,FT_X+6,FT_X+2,FT_X+7,103,117,122,high shadeHull,7,high shadeDark,8
        DB 1,FT_X+8,FT_X+3,FT_X+9,108,113,122,high shadeHull,9,high shadeHull,10
        DB 0
HAULER_edges:
        DB 1,3,FT_Y+0,FT_Y+1
        DB 1,4,FT_Y+1,FT_Y+3
        DB 1,2,FT_Y+3,FT_Y+0
        DB 2,4,FT_Y+3,FT_Y+2
        DB 2,3,FT_Y+2,FT_Y+0
        DB 3,4,FT_Y+2,FT_Y+1
        DB 5,6,FT_Y+4,FT_Y+5
        DB 5,6,FT_Y+5,FT_Y+1
        DB 5,6,FT_Y+1,FT_Y+4
        DB 7,8,FT_Y+2,FT_Y+7
        DB 7,8,FT_Y+7,FT_Y+6
        DB 7,8,FT_Y+6,FT_Y+2
        DB 9,10,FT_Y+3,FT_Y+9
        DB 9,10,FT_Y+9,FT_Y+8
        DB 9,10,FT_Y+8,FT_Y+3
        DB 255
HAULER_det EQU 0
HAULER_dots:
        DB 255
HAULER_balls:
        DB 6
        DB FT_X+7,24,0,61
        DB FT_X+5,24,0,61
        DB FT_X+9,20,0,61
        DB FT_X+10,22,3,4
        DB FT_X+11,22,3,4
        DB FT_X+12,19,3,4
        DB FT_X+9,20,0,61
        DB FT_X+5,24,0,61
        DB FT_X+7,24,0,61
        DB FT_X+10,22,3,4
        DB FT_X+11,22,3,4
        DB FT_X+12,19,3,4
; ---- SHADE
M_SHADE:
        DB 5,13,53,13
        DW SHADE_path,SHADE_faces,SHADE_edges,SHADE_det,SHADE_dots,SHADE_balls
SHADE_path:                     ; 1007 T per coordinate
        ld hl,(axR)
        add hl,hl
        add hl,hl
        ld (axT+0),hl
        ld hl,(axN)
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        add hl,hl
        ld (axT+2),hl
        ld hl,(axN)
        add hl,hl
        add hl,hl
        ld (axT+4),hl
        ld hl,(axO)
        ld bc,(axT+0)
        or a
        sbc hl,bc
        or a
        sbc hl,bc
        ld (ix+4),h
        add hl,bc
        add hl,bc
        ld (ix+12),h
        ld de,(axT+2)
        add hl,bc
        add hl,de
        ld (ix+0),h
        or a
        sbc hl,de
        or a
        sbc hl,de
        ld (ix+2),h
        ld bc,(axR)
        or a
        sbc hl,bc
        add hl,de
        ld de,(axU)
        add hl,de
        ld (ix+7),h
        add hl,bc
        add hl,bc
        or a
        sbc hl,de
        ld (ix+1),h
        ld bc,(axT+0)
        or a
        sbc hl,bc
        or a
        sbc hl,bc
        add hl,de
        ld (ix+10),h
        ld bc,(axT+4)
        or a
        sbc hl,de
        add hl,bc
        ld (ix+5),h
        or a
        sbc hl,bc
        or a
        sbc hl,bc
        ld (ix+3),h
        ld bc,(axR)
        add hl,bc
        add hl,de
        ld bc,(axN)
        add hl,bc
        ld (ix+9),h
        ld de,(axT+2)
        add hl,de
        ld (ix+11),h
        ld bc,(axT+0)
        add hl,bc
        ld (ix+6),h
        or a
        sbc hl,de
        ld (ix+8),h
        ret
SHADE_faces:
        DB 1,FT_X+0,FT_X+1,FT_X+6,105,117,122,high shadeHull,1,high shadeDark,2
        DB 1,FT_X+1,FT_X+2,FT_X+8,105,117,122,high shadeHull,3,high shadeDark,4
        DB 1,FT_X+2,FT_X+3,FT_X+8,104,117,121,high shadeHull,5,high shadeDark,6
        DB 1,FT_X+3,FT_X+4,FT_X+10,103,117,121,high shadeHull,7,high shadeDark,8
        DB 1,FT_X+4,FT_X+5,FT_X+10,103,117,123,high shadeHull,9,high shadeDark,10
        DB 1,FT_X+5,FT_X+0,FT_X+6,104,117,123,high shadeHull,11,high shadeDark,12
        DB 0
SHADE_edges:
        DB 1,2,FT_Y+0,FT_Y+1
        DB 1,3,FT_Y+1,FT_Y+7
        DB 2,4,FT_Y+7,FT_Y+1
        DB 1,2,FT_Y+7,FT_Y+6
        DB 1,11,FT_Y+6,FT_Y+0
        DB 2,12,FT_Y+0,FT_Y+6
        DB 3,4,FT_Y+1,FT_Y+2
        DB 3,5,FT_Y+2,FT_Y+8
        DB 4,6,FT_Y+8,FT_Y+2
        DB 3,4,FT_Y+8,FT_Y+7
        DB 5,6,FT_Y+2,FT_Y+3
        DB 5,7,FT_Y+3,FT_Y+9
        DB 6,8,FT_Y+9,FT_Y+3
        DB 5,6,FT_Y+9,FT_Y+8
        DB 7,8,FT_Y+3,FT_Y+4
        DB 7,9,FT_Y+4,FT_Y+10
        DB 8,10,FT_Y+10,FT_Y+4
        DB 7,8,FT_Y+10,FT_Y+9
        DB 9,10,FT_Y+4,FT_Y+5
        DB 9,11,FT_Y+5,FT_Y+11
        DB 10,12,FT_Y+11,FT_Y+5
        DB 9,10,FT_Y+11,FT_Y+10
        DB 11,12,FT_Y+5,FT_Y+0
        DB 11,12,FT_Y+6,FT_Y+11
        DB 255
SHADE_det EQU 0
SHADE_dots:
        DB 61,FT_LAMP+0,FT_Y+0
        DB 61,FT_LAMP+1,FT_Y+1
        DB 61,FT_LAMP+2,FT_Y+2
        DB 61,FT_LAMP+0,FT_Y+3
        DB 61,FT_LAMP+1,FT_Y+4
        DB 61,FT_LAMP+2,FT_Y+5
        DB 255
SHADE_balls:
        DB 1
        DB FT_X+12,36,9,61
        DB FT_X+12,36,9,61
; ---- ROCK
M_ROCK:
        DB 5,6,64,6
        DW ROCK_path,ROCK_faces,ROCK_edges,ROCK_det,ROCK_dots,ROCK_balls
ROCK_path:                     ; 749 T per coordinate
        ld hl,(axU)
        add hl,hl
        add hl,hl
        ld (axT+0),hl
        ld hl,(axN)
        add hl,hl
        add hl,hl
        ld (axT+2),hl
        ld hl,(axR)
        add hl,hl
        add hl,hl
        ld (axT+4),hl
        ld hl,(axO)
        ld bc,(axR)
        ld de,(axT+0)
        or a
        sbc hl,bc
        or a
        sbc hl,de
        ld (ix+3),h
        add hl,bc
        add hl,bc
        add hl,de
        ld de,(axT+2)
        add hl,de
        ld (ix+4),h
        or a
        sbc hl,bc
        or a
        sbc hl,de
        or a
        sbc hl,de
        ld bc,(axU)
        or a
        sbc hl,bc
        ld (ix+5),h
        ld de,(axT+4)
        or a
        sbc hl,de
        add hl,bc
        add hl,bc
        ld bc,(axN)
        add hl,bc
        add hl,bc
        add hl,bc
        ld (ix+2),h
        add hl,de
        add hl,de
        add hl,bc
        add hl,bc
        ld (ix+0),h
        ld bc,(axU)
        or a
        sbc hl,de
        add hl,bc
        add hl,bc
        add hl,bc
        ld (ix+1),h
        ret
ROCK_faces:
        DB 2,FT_X+4,FT_X+0,FT_X+1,106,115,125,high shadeHull,1
        DB 2,FT_X+1,FT_X+0,FT_X+5,106,115,119,high shadeHull,2
        DB 2,FT_X+3,FT_X+0,FT_X+4,106,110,124,high shadeHull,3
        DB 2,FT_X+5,FT_X+0,FT_X+3,107,110,121,high shadeHull,4
        DB 2,FT_X+4,FT_X+1,FT_X+2,101,114,125,high shadeHull,5
        DB 2,FT_X+2,FT_X+1,FT_X+5,103,116,119,high shadeHull,6
        DB 2,FT_X+4,FT_X+2,FT_X+3,101,112,125,high shadeHull,7
        DB 2,FT_X+3,FT_X+2,FT_X+5,101,111,120,high shadeHull,8
        DB 0
ROCK_edges:
        DB 1,3,FT_Y+4,FT_Y+0
        DB 1,2,FT_Y+0,FT_Y+1
        DB 1,5,FT_Y+1,FT_Y+4
        DB 2,4,FT_Y+0,FT_Y+5
        DB 2,6,FT_Y+5,FT_Y+1
        DB 3,4,FT_Y+3,FT_Y+0
        DB 3,7,FT_Y+4,FT_Y+3
        DB 4,8,FT_Y+3,FT_Y+5
        DB 5,6,FT_Y+1,FT_Y+2
        DB 5,7,FT_Y+2,FT_Y+4
        DB 6,8,FT_Y+5,FT_Y+2
        DB 7,8,FT_Y+2,FT_Y+3
        DB 255
ROCK_det EQU 0
ROCK_dots:
        DB 255
ROCK_balls EQU 0
; ---- POD
M_POD:
        DB 6,7,64,7
        DW POD_path,POD_faces,POD_edges,POD_det,POD_dots,POD_balls
POD_path:                     ; 521 T per coordinate
        ld hl,(axN)
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de
        ld (axT+0),hl
        ld hl,(axR)
        add hl,hl
        add hl,hl
        ld (axT+2),hl
        ld hl,(axN)
        add hl,hl
        ld (axT+4),hl
        ld hl,(axO)
        ld bc,(axT+0)
        add hl,bc
        ld (ix+4),h
        or a
        sbc hl,bc
        or a
        sbc hl,bc
        ld (ix+5),h
        add hl,bc
        ld (ix+6),h
        ld bc,(axT+2)
        ld de,(axT+4)
        add hl,bc
        or a
        sbc hl,de
        ld (ix+1),h
        or a
        sbc hl,bc
        or a
        sbc hl,bc
        ld (ix+3),h
        add hl,de
        add hl,de
        ld (ix+2),h
        add hl,bc
        add hl,bc
        ld (ix+0),h
        ret
POD_faces:
        DB 1,FT_X+4,FT_X+1,FT_X+3,104,117,122,high shadeHull,1,high shadeDark,2
        DB 0
POD_edges:
        DB 1,2,FT_Y+4,FT_Y+0
        DB 1,2,FT_Y+0,FT_Y+1
        DB 1,2,FT_Y+1,FT_Y+5
        DB 1,2,FT_Y+5,FT_Y+3
        DB 1,2,FT_Y+3,FT_Y+2
        DB 1,2,FT_Y+2,FT_Y+4
        DB 255
POD_det EQU 0
POD_dots:
        DB 61,FT_LAMP+3,FT_Y+4
        DB 61,FT_LAMP+4,FT_Y+5
        DB 255
POD_balls:
        DB 1
        DB FT_X+6,43,0,61
        DB FT_X+6,43,0,61
; ---- STATION
M_STATION:
        DB 3,25,56,8
        DW STATION_path,STATION_faces,STATION_edges,STATION_det,STATION_dots,STATION_balls
STATION_path:                     ; 1624 T per coordinate
        ld hl,(axR)
        add hl,hl
        ld (axT+0),hl
        ld hl,(axU)
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de
        ld (axT+2),hl
        ld hl,(axR)
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de
        ld (axT+4),hl
        ld hl,(axU)
        add hl,hl
        ld (axT+6),hl
        ld hl,(axR)
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        add hl,hl
        add hl,de
        ld (axT+8),hl
        ld hl,(axU)
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        add hl,hl
        add hl,de
        ld (axT+10),hl
        ld hl,(axO)
        ld bc,(axT+0)
        ld de,(axT+2)
        add hl,bc
        add hl,de
        ld (ix+8),h
        or a
        sbc hl,bc
        ld (ix+16),h
        or a
        sbc hl,bc
        ld (ix+15),h
        or a
        sbc hl,de
        ld (ix+23),h
        add hl,bc
        add hl,bc
        ld (ix+21),h
        or a
        sbc hl,de
        ld (ix+11),h
        or a
        sbc hl,bc
        or a
        sbc hl,bc
        ld (ix+12),h
        add hl,bc
        ld (ix+18),h
        add hl,de
        ld (ix+24),h
        ld bc,(axT+4)
        ld de,(axT+6)
        or a
        sbc hl,bc
        add hl,de
        ld (ix+14),h
        or a
        sbc hl,de
        or a
        sbc hl,de
        ld (ix+13),h
        add hl,bc
        ld (ix+19),h
        add hl,bc
        ld (ix+10),h
        add hl,de
        ld (ix+20),h
        add hl,de
        ld (ix+9),h
        ld bc,(axT+0)
        ld de,(axT+2)
        add hl,bc
        or a
        sbc hl,de
        ld (ix+2),h
        ld bc,(axU)
        add hl,bc
        add hl,de
        ld (ix+1),h
        ld de,(axT+8)
        or a
        sbc hl,de
        or a
        sbc hl,de
        ld (ix+6),h
        add hl,de
        or a
        sbc hl,bc
        ld (ix+17),h
        ld bc,(axT+2)
        or a
        sbc hl,de
        or a
        sbc hl,bc
        ld (ix+5),h
        ld bc,(axT+0)
        ld de,(axU)
        add hl,bc
        add hl,de
        add hl,de
        add hl,de
        ld (ix+22),h
        ld de,(axT+10)
        add hl,bc
        or a
        sbc hl,de
        ld (ix+4),h
        add hl,de
        add hl,de
        ld (ix+7),h
        add hl,bc
        add hl,bc
        add hl,bc
        ld (ix+0),h
        or a
        sbc hl,de
        or a
        sbc hl,de
        ld (ix+3),h
        ret
STATION_faces:
        DB 1,FT_X+0,FT_X+5,FT_X+2,104,113,126,high shadeHull,1,high shadeDark,2
        DB 0
STATION_edges:
        DB 1,2,FT_Y+7,FT_Y+6
        DB 1,2,FT_Y+6,FT_Y+5
        DB 1,2,FT_Y+5,FT_Y+4
        DB 1,2,FT_Y+4,FT_Y+3
        DB 1,2,FT_Y+3,FT_Y+2
        DB 1,2,FT_Y+2,FT_Y+1
        DB 1,2,FT_Y+1,FT_Y+0
        DB 1,2,FT_Y+0,FT_Y+7
        DB 1,2,FT_Y+8,FT_Y+9
        DB 1,2,FT_Y+9,FT_Y+10
        DB 1,2,FT_Y+10,FT_Y+11
        DB 1,2,FT_Y+11,FT_Y+12
        DB 1,2,FT_Y+12,FT_Y+13
        DB 1,2,FT_Y+13,FT_Y+14
        DB 1,2,FT_Y+14,FT_Y+15
        DB 1,2,FT_Y+15,FT_Y+8
        DB 61,61,FT_Y+16,FT_Y+17
        DB 61,61,FT_Y+18,FT_Y+19
        DB 61,61,FT_Y+20,FT_Y+21
        DB 61,61,FT_Y+22,FT_Y+23
        DB 255
STATION_det EQU 0
STATION_dots:
        DB 255
STATION_balls:
        DB 1
        DB FT_X+24,41,10,61
        DB FT_X+24,41,10,61
SKULLPTS_path:                     ; 180 + 379 + 536 T per coordinate
        ld hl,(axU)
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        add hl,hl
        add hl,de
        ld (axT+0),hl
        ld hl,(axO)
        ld bc,(axT+0)
        ld de,(axN)
        or a
        sbc hl,bc
        add hl,de
        add hl,de
        add hl,de
        ld (ix+0),h
        ld a,(skullBack)
        or a
        ret nz
        ld (axO),hl
        ld hl,(axU)
        ld d,h
        ld e,l
        add hl,hl
        add hl,de
        ld (axT+0),hl
        ld hl,(axN)
        add hl,hl
        add hl,hl
        ld (axT+2),hl
        ld hl,(axR)
        add hl,hl
        add hl,hl
        ld (axT+4),hl
        ld hl,(axO)
        ld bc,(axT+0)
        ld de,(axT+2)
        add hl,bc
        add hl,de
        ld (ix+3),h
        ld de,(axT+4)
        or a
        sbc hl,de
        add hl,bc
        ld (ix+2),h
        add hl,de
        add hl,de
        ld (ix+1),h
        ld a,(ballNo)
        cp TEETH
        ret c
        ld (axO),hl
        ld hl,(axR)
        add hl,hl
        ld (axT+0),hl
        ld hl,(axU)
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de
        add hl,hl
        ld (axT+2),hl
        ld hl,(axO)
        ld bc,(axT+0)
        ld de,(axT+2)
        or a
        sbc hl,bc
        or a
        sbc hl,de
        ld de,(axN)
        or a
        sbc hl,de
        ld (ix+5),h
        or a
        sbc hl,bc
        ld (ix+7),h
        or a
        sbc hl,bc
        ld (ix+9),h
        ld bc,(axU)
        add hl,bc
        add hl,bc
        add hl,bc
        add hl,de
        add hl,de
        ld (ix+8),h
        ld bc,(axT+0)
        add hl,bc
        ld (ix+6),h
        add hl,bc
        ld (ix+4),h
        ret
modelTab:
        DW M_KESTREL
        DW M_KESTREL   ; far model cut for 48K
        DW M_LANCER
        DW M_LANCER   ; far model cut for 48K
        DW M_HAULER
        DW M_HAULER   ; far model cut for 48K
        DW M_SHADE
        DW M_SHADE   ; far model cut for 48K
        DW M_ROCK
        DW M_ROCK   ; far model cut for 48K
        DW M_POD
        DW M_POD   ; far model cut for 48K
        DW M_STATION
MD_KESTREL EQU 0
MD_KESTREL_L EQU 1
MD_LANCER EQU 2
MD_LANCER_L EQU 3
MD_HAULER EQU 4
MD_HAULER_L EQU 5
MD_SHADE EQU 6
MD_SHADE_L EQU 7
MD_ROCK EQU 8
MD_ROCK_L EQU 9
MD_POD EQU 10
MD_POD_L EQU 11
MD_STATION EQU 12
LTAB EQU 100
