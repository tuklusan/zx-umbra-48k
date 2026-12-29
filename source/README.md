# Umbra 48K — a Muse AI-written 48K ZX Spectrum port of the Claude Code-written 128K upstream original

**Turbo Loader:** `umbra48-turbo.tzx` loads at about twice cassette speed using our turbo-loading template repo, [zx-spectrum-48k-turbo-loader](https://github.com/tuklusan/zx-spectrum-48k-turbo-loader) (extracted Brian Bloodaxe turbo loader, adapted for this game).

A version of **Umbra** trimmed to run on a plain **ZX Spectrum 48K**: one
tape, one load, no bank paging. The original game is by
[slvslvslv](https://github.com/slvslvslv/zx-umbra) for the Spectrum 128,
+2, +2A and +3; this version keeps the same game in the 42240 bytes above
the screen. Licence: [MIT](../LICENSE), as upstream.

The ready-made tape `umbra48.tap` (30,292 bytes, about 186 seconds at
true tape speed) is delivered through Google Drive
(`muse.ai/zx-umbra-48k`), alongside `umbra48-turbo.tzx` (30,513
bytes, about 102 seconds), the same game loaded at about twice cassette
speed by the extracted Brian Bloodaxe turbo loader. This repository
holds text only, so build the tapes from source as below if you want
your own copies.

## How to start it

1. Open `umbra48.tap` (or `umbra48-turbo.tzx`) in a ZX Spectrum
   emulator, for example
   [Fuse](https://fuse-emulator.sourceforge.net/), set to **Spectrum 48K**
   (it also runs on the 128K machines in 48K mode).
2. Type `LOAD ""` and press Enter, if the emulator does not start the tape
   by itself.
3. Press **Space** on the title screen.

On a real 48K, load it the usual way from tape or a tape player substitute.
Loading takes a few minutes at true tape speed; most emulators load faster.

## Controls

| Action | Keys |
|---|---|
| Steer | Q A O P, cursor keys or Kempston joystick |
| Fire, choose in menus | Space, 0 or joystick button |
| Rocket | M |
| Boost (not while enemies are near) | B or Enter |
| Jump to the chosen star | J or H |
| Invert up and down (in flight; press again to switch back) | I |


## Building

You need Python 3 and the assembler
[sjasmplus](https://github.com/z00m128/sjasmplus): download a release for
your system from that page, or build it from source with CMake, and either
put `sjasmplus` on your PATH or point the `SJASMPLUS` environment variable
at it, for example `SJASMPLUS=/opt/sjasmplus/sjasmplus ./build.sh`.

Then, from this folder:

```sh
./build.sh
```

That assembles the game and packs it onto `umbra48.tap` in the repository
root, printing the image size, packed size and estimated loading time. The
`data/` files are used as they are. For the turbo tape:
`python3 graphics/tape48.py umbra48.bin --sym umbra48.sym --turbo`
writes `umbra48-turbo.tzx` in the repository root.

## How the tape works

- `main.asm` assembles the whole game as one raw image, `umbra48.bin`: the
  bytes for `#5B00` upwards, at most 41984 of them (the top 256 bytes of
  RAM hold the resident loader while unpacking), entry point labelled
  `start`. That is the only rule the game code has to follow; everything
  else is the loader's problem.
- `graphics/tape48.py` packs the image (the same LZ77 format as upstream,
  cheapest parse, plain Python — no numpy), checks that it can unpack in
  place without the write head catching the unread packed data, assembles
  `loader.asm` with the entry address and packed size, and writes the tape:
  a BASIC stub (`CLEAR 24576`, `LOAD ""CODE`, `RANDOMIZE USR 23296`), the
  loader at `#5B00`, the loading picture as a headerless block to `#4000`,
  and the packed game as one headerless block.
- `loader.asm` loads the picture, copies itself (about 125 bytes with the
  unpacker) to `#FF40` at the top of RAM, clear of the screen, so the
  picture displays exactly as drawn while the game loads. It loads the
  packed game to end at `#FF00`, unpacks it forwards to `#5B00` in place,
  and jumps to `start` with interrupts disabled and SP at `#FF40`.
- With `--turbo`, `tape48.py` writes a TZX instead: a BASIC stub
  (`CLEAR 24576`, `LOAD ""CODE`, `RANDOMIZE USR 24576`), the turbo loader
  at `#6000` at standard speed, then the picture and the packed game as
  turbo blocks (pilot 2042 T-states x 494, sync 875/613, zero 428+428,
  one 855+855, bytes plus XOR checksum, no flag byte). The loader is the
  extracted Brian Bloodaxe turbo loader from
  [zx-spectrum-48k-turbo-loader](https://github.com/tuklusan/zx-spectrum-48k-turbo-loader),
  relocated from its usual `#FE00` to `#6000` in `turbo_loader48.asm`
  because the packed block ends at `#FF00` and the resident unpacker
  sits at `#FF40`; at `#6000` it is clear of the picture, the packed
  block (starting at `#A4C1`) and BASIC. After both turbo blocks it
  copies the same unpacker to `#FF40` and hands over exactly as the
  standard tape does. The game image is byte-identical on both tapes.

To pack an image by hand:
`python3 graphics/tape48.py umbra48.bin '#5B00'` (entry address as decimal,
`0x..` or `#..`), or `--sym umbra48.sym` to take the `start` label from a
sjasmplus symbol file. `--out` chooses the tape file, `--no-scr` leaves the
loading picture off the tape.

- `*.asm` – the program; `main.asm` includes everything else, `mem.asm`
  shows the memory map
- `graphics/` – scripts that draw the graphics, the loading picture
  (`loading.scr`, a plain Spectrum screen) and the tape maker `tape48.py`
- `data/` – what the program includes: the drawn graphics, 3D models,
  stars and tables

## Memory map

The game image is 41,709 bytes at `#5B00-#FDEC`, with the stack at
`#FF00-#FFFF` (275 bytes spare). The screen is the only buffer; drawing
goes straight to `#4000`, so a moving picture can flicker a little.

| Address | Size | What |
|---|---:|---|
| `#5B00-#C93C` | 28,477 | code, models, texts, world data |
| `#CA00-#CFFF` | 1,536 | variables, face table, objects, row buffer, colour table, interrupt table, sky objects |
| `#D200-#D7FF` | 1,536 | planet and sun/fire colour lookup tables |
| `#D800-#DA3F` | 576 | dither tiles (9 densities) |
| `#DB00-#DBFF` | 256 | shared limb table |
| `#DC00-#DFFF` | 1,024 | generated planet map, 32x32 |
| `#E000-#E2FF` | 768 | cell lists, star offsets, dust table, star list |
| `#E300-#F1FF` | 3,840 | polygon buffer, 15 columns |
| `#F200-#F8FF` | 1,792 | maths tables, sine table |
| `#F900-#FDEC` | 1,261 | ball pictures, tables and scratch |

## What changed from the 128K original

Kept: the full game loop — title, launch, flight, combat, cargo, docking,
station market and shipyard, star map, hyperspace, death — and every ship
type.

Cut or made smaller to fit:

- No AY music; effects are short beeper clicks.
- Nebula and galaxy are gone. Planet, sun and fire remain.
- Planet maps are generated per system (32x32) instead of stored; the sun
  and fire are drawn from a radial rule. Colours come from generated ramps.
- Ball pictures are stored once, unshifted, and shifted as drawn; the mask
  is rebuilt from the disc rule. The largest ball is radius 12.
- Title parade, launch/docking corridor and hyperspace whirl art are gone;
  launch, docking and hyperspace use a generated colour tunnel, the title
  logo and cockpit panel are drawn from lines and text.
- Far-away ship models, painted decals, skull teeth and wide iris/port
  marks are gone; ships are capped a little smaller on screen.
- Laser bolts are pixel streaks instead of pre-drawn cells.
- Kempston mouse support is gone; keyboard and Kempston joystick remain.
- Many lookup tables became formulas (edge patterns, screen addresses,
  shading, perspective, dust, logarithms, sine quarters in the planet
  generator's table, and others).
- Cockpit labels are shortened: SHD shield, HUL hull, HOT laser heat,
  RNG range, SPD speed, RKT rockets, CSH cash, KIL kills, CRG cargo,
  JMP jump distance.

## Limits

Tested in emulators only, not yet on a real 48K. Cold load from both
tapes was checked in Fuse 1.10.1 set to Spectrum 48K, both with tape
traps and with real pulse loading (traps and fastload off for the turbo
tape): loading picture, title, then flight after pressing Space.
Gameplay was also checked in ZEsarUX set to a 48K machine. The turbo
tape is more sensitive to tape speed and volume on real hardware; on
`LD ERR`, fall back to the standard tape.
