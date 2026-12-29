; ============================================================================
;  Tape loader, 48K version. graphics/tape48.py makes the tape and assembles
;  this file with -DSTART=<entry address> -DPACKED_LEN=<packed size>.
;  It must not be assembled on its own: those two numbers come from the
;  packed game image. Add -DNOSCR if the tape has no loading picture.
;
;  Tape layout (see tape48.py):
;    BASIC "UMBRA48"   CLEAR 24576, LOAD ""CODE, RANDOMIZE USR 23296
;    CODE "LOADER"     this stub, loaded at #5B00
;    headerless block  loading picture, 6912 bytes to #4000 (unless NOSCR)
;    headerless block  packed game, PACKED_LEN bytes ending at #FF00
;
;  The stub loads the picture first, then copies the resident part (loader +
;  unpacker, about 125 bytes) to #FF40, above both the packed block (which
;  ends at #FF00) and the unpacked image (which ends below #FF00), so the
;  picture on screen is never touched and displays exactly as drawn while
;  the game loads. The resident stack sits just below #FF40, clear of the
;  packed data and of the image. The packed block unpacks forwards to
;  #5B00 in place; tape48.py checks the write head never catches the unread
;  packed data. No bank paging anywhere: this is a plain 48K machine.
;
;  Entry to the game (jp START): interrupts disabled, SP=#FF40, border
;  black, screen holds the loading picture untouched, all other registers
;  undefined.
; ============================================================================
        DEVICE NONE
        ORG #5B00
        di
        ld sp,#5C00             ; stack in the printer buffer above this stub:
                                ; the picture load fills #4000-#5AFF, so a stack
                                ; in the screen would have its return addresses
                                ; overwritten by picture bytes
        IFNDEF NOSCR
        ld ix,#4000             ; the picture first, before the resident part
        ld de,6912              ; overwrites its attributes
        call stubLoad
        ENDIF
        ld hl,body
        ld de,#FF40
        ld bc,bodyEnd-bodyStart
        ldir
        jp #FF40
        IFNDEF NOSCR
; the ROM's own routine, entered behind the point where it prepares to return to BASIC
stubLoad:
        ld a,#FF
        scf
        inc d
        ex af,af'
        dec d
        di
        ld a,8
        out (#FE),a
        call #0562
        ret c
        rst 0                   ; tape loading error
        ENDIF
body:
        DISP #FF40
bodyStart:
        ld sp,#FF40             ; stack below the resident part, above #FF00
        ld ix,#FF00-PACKED_LEN  ; packed game ends at #FF00, below us
        ld de,PACKED_LEN
        call load
        ld hl,#FF00-PACKED_LEN
        ld de,#5B00             ; unpack forwards, in place, over the stub
        call unpack
        jp START

; the ROM's own routine, entered behind the point where it prepares to return to BASIC
load:   ld a,#FF
        scf
        inc d
        ex af,af'
        dec d
        di
        ld a,8
        out (#FE),a
        call #0562
        ret c
        rst 0                   ; tape loading error

        INCLUDE "unpack.inc"
bodyEnd:
        ASSERT bodyEnd <= #10000 ; resident part must fit above #FF40
        ENT
        OUTEND
