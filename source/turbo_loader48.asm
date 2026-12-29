; ============================================================================
;  Turbo tape loader for Umbra 48K. graphics/tape48.py --turbo makes the
;  TZX tape and assembles this file with -DSTART=<entry address>
;  -DPACKED_LEN=<packed size>. It must not be assembled on its own.
;
;  This is the extracted Brian Bloodaxe turbo loader (see
;  https://github.com/tuklusan/zx-spectrum-48k-turbo-loader, which
;  encourages exactly this kind of adaptation), relocated from its usual
;  home at #FE00 to #6000: the packed game block ends at #FF00 and the
;  resident unpacker sits at #FF40, so a loader at #FE00 would be
;  overwritten mid-load. At #6000 it is clear of the loading picture
;  (#4000-#5AFF), of the packed block (which starts above #A000) and of
;  the BASIC program and stack below #6000.
;
;  Tape layout (see tape48.py):
;    BASIC "UMBRA48T"  CLEAR 24576, LOAD ""CODE, RANDOMIZE USR 24576
;    CODE "LOADER"     this loader, loaded at #6000, standard speed
;    turbo block       loading picture, 6912 bytes to #4000
;    turbo block       packed game, PACKED_LEN bytes ending at #FF00
;
;  Turbo timings written by tape48.py: pilot pulse 2042 T-states x 494,
;  sync 875/613, zero bit 428+428, one bit 855+855 -- about twice
;  cassette speed. Each turbo block is the stored bytes plus one XOR
;  checksum byte, with no flag byte. On a checksum error the loader
;  prints LD ERR and stops; rewind and start again.
;
;  After both blocks load, the unpacker body below is copied to #FF40
;  (the same resident spot the standard loader uses) and jumped to; it
;  unpacks the game forwards to #5B00 in place and jumps to START with
;  interrupts disabled and SP at #FF40, exactly as the standard tape.
; ============================================================================
        DEVICE NONE
        ORG #6000

; --- support code ---
start:  di
        jp core

; Read one bit (two pulse edges) through the ROM edge routine.
; Carry clear on entry means load, as in the ROM loader.
read_bit:
        and a
        call #05ED
        ret nc
        and a
        jp #05ED

; A block loaded and checksummed. HL = its table entry, B = blocks left
; including this one, both pushed by the core.
next_block:
        pop hl
        pop bc
        dec b
        jr z,done
        push bc
        push hl
        dec b
        nop
        nop
        nop
        pop hl
        pop bc
        jp core_loop

; Both blocks are in: hand over to the resident unpacker at #FF40.
done:   di
        ld sp,#8000             ; clear of picture, packed block and us
        ld hl,body
        ld de,#FF40
        ld bc,bodyEnd-bodyStart
        ldir
        jp #FF40

; --- block table, read backwards from tableEnd, 6 bytes per block ---
; length, load address, unused word. First block loaded is last here.
        DW PACKED_LEN           ; packed game length
        DW #FF00-PACKED_LEN     ; packed game address (ends at #FF00)
        DW 0
        DW 6912                 ; picture length
        DW #4000                ; picture address
        DW 0
tableEnd:

; --- turbo core (Brian Bloodaxe loader core, constants unchanged) ---
core:   ld sp,#FFFF             ; stack in the top bytes, above the
                                ; packed block's end at #FF00
        ld hl,tableEnd          ; end of block table
        ld b,2                  ; blocks to load
core_loop:
        push bc
        ld de,#FFFA             ; -6: previous table entry
        add hl,de
        push hl
        ld e,(hl)               ; DE = block length
        inc hl
        ld d,(hl)
        inc hl
        ld c,(hl)               ; BC = load address
        inc hl
        ld b,(hl)
        push bc
        pop ix                  ; IX = load address
        di
        ld a,#0F
        out (#FE),a             ; white border
        in a,(#FE)
        rra
        and #20
        or #06
        ld c,a                  ; C = EAR level + border colour, ROM style
        cp a
pilot_wait:
        jp nz,load_error
pilot_call:
        call #05E7              ; ROM LD-EDGE-2: wait for pilot
        jr nc,pilot_wait
        ld l,#18
delay:  djnz delay
        dec l
        jr nz,delay
        call #05E3              ; ROM LD-EDGE-1
        jr nc,pilot_wait
        ld h,#C4
        ld l,#00
pilot:  ld b,#9C
        call #05E3
        jr nc,pilot_wait
        ld a,#C6
        cp b
        jr nc,pilot_call        ; pilot pulse too long/short: keep waiting
        inc h
        jr nz,pilot
sync1:  ld b,#C9
        call #05E7
        jr nc,pilot_wait
        ld a,b
        cp #D4
        jr nc,sync1
        call #05E7
        jr nc,load_error        ; second sync edge failed
        ld a,c
        xor #03                 ; swap border stripe colours
        ld c,a
        ld h,#00                ; H = running XOR checksum
        ld b,#B0
        jr first_bit
store:  ld (ix+0),l
        inc ix
        dec de
        ld b,#B2
first_bit:
        ld l,#01                ; sentinel bit
bit_loop:
        call read_bit
        jr nc,load_error
        ld a,#C2                ; pulse count threshold: 0 bit or 1 bit
        cp b
        rl l
        ld b,#B0
        jp nc,bit_loop
        ld a,h
        xor l                   ; checksum ^= byte
        ld h,a
        ld a,d
        or e
        jr nz,store
        ld a,h
        or a                    ; checksum byte must bring H to zero
        jr nz,load_error
        jp next_block

load_error:
        ld hl,error_text
        call print_text
error_halt:
        jr error_halt           ; stop here

print_text:
        push bc
        push de
        push hl
        ld b,#04
        call #0E44              ; ROM: open channel
        pop hl
print_loop:
        ld a,(hl)
        or a
        jr z,print_done
        rst #10                 ; ROM: print character
        inc hl
        jr print_loop
print_done:
        pop de
        pop bc
        ret

error_text:
        DB "LD ERR",0

; --- resident unpacker, copied to #FF40 once both blocks are in ---
body:
        DISP #FF40
bodyStart:
        ld sp,#FF40             ; stack below the resident part, above #FF00
        ld hl,#FF00-PACKED_LEN
        ld de,#5B00             ; unpack forwards, in place, over the stub
        call unpack
        jp START

        INCLUDE "unpack.inc"
bodyEnd:
        ASSERT bodyEnd <= #10000 ; resident part must fit above #FF40
        ENT
        OUTEND
