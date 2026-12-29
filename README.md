# Umbra 48K — a Muse AI-written 48K ZX Spectrum port of the Claude Code-written 128K upstream original

**Turbo Loader:** `umbra48-turbo.tzx` loads at about twice cassette speed using our turbo-loading template repo, [zx-spectrum-48k-turbo-loader](https://github.com/tuklusan/zx-spectrum-48k-turbo-loader) (extracted Brian Bloodaxe turbo loader, adapted for this game).

**Umbra** trimmed to run on a plain **ZX Spectrum 48K**: one tape, one
load, no bank paging. A 3D space flight game in the tradition of the great
8-bit space traders — solid ships, shaded planets and round explosions on
an unmodified 3.5 MHz machine.

The original game is by [slvslvslv](https://github.com/slvslvslv/zx-umbra)
for the Spectrum 128, +2, +2A and +3. This version keeps the same game in
the 42,240 bytes above the 48K screen. Licence: [MIT](LICENSE), as
upstream.

Launch, fight pirates and aliens, and collect the cargo they leave behind.
Fly to the station and dock, sell your cargo, repair and upgrade your
ship. Then pick one of 32 stars on the map and jump. The stars marked
**DEADLY** are where the aliens wait.

The ready-made tape `umbra48.tap` (30,292 bytes, about 186 seconds at
true tape speed) is delivered through Google Drive in
`muse.ai/zx-umbra-48k`, alongside a turbo version,
`umbra48-turbo.tzx` (30,513 bytes, about 102 seconds), which loads the
same game at about twice cassette speed using the extracted Brian
Bloodaxe turbo loader (see
[zx-spectrum-48k-turbo-loader](https://github.com/tuklusan/zx-spectrum-48k-turbo-loader)).
This repository holds text source only, so build the tapes from source
as below if you want your own copies.

## How to start it

1. Open `umbra48.tap` (or `umbra48-turbo.tzx` for the faster load) in a
   ZX Spectrum emulator, for example
   [Fuse](https://fuse-emulator.sourceforge.net/), set to **Spectrum 48K**
   (it also runs on the 128K machines in 48K mode).
2. Type `LOAD ""` and press Enter, if the emulator does not start the tape
   by itself.
3. Press **Space** on the title screen.

On a real 48K, load it the usual way from tape or a tape player
substitute. Most emulators can load faster than true tape speed.

## Controls

| Action | Keys |
|---|---|
| Steer | Q A O P, cursor keys or Kempston joystick |
| Fire, choose in menus | Space, 0 or joystick button |
| Rocket | M |
| Boost (not while enemies are near) | B or Enter |
| Jump to the chosen star | J or H |
| Invert up and down (in flight; press again to switch back) | I |

## Speed and size

The game image is 41,709 bytes at `#5B00`–`#FDEC`, with the stack at
`#FF00`–`#FFFF` and 275 bytes spare. The screen is the only buffer;
drawing goes straight to `#4000`, so a moving picture can flicker a
little.

Measured from the game's own tick counters in an emulator: about
50 pictures per second in open flight and about 25–17 per second in
combat, with brief dips when ships are close.

## What changed from the 128K original

Kept: the full game loop — title, launch, flight, combat, cargo,
docking, station market and shipyard, star map, hyperspace, death — and
every ship type.

Cut or made smaller to fit:

- No AY music; effects are short beeper clicks.
- Nebula and galaxy are gone. Planet, sun and fire remain.
- Planet maps are generated per system (32×32) instead of stored; the
  sun and fire are drawn from a radial rule. Colours come from generated
  ramps.
- Ball pictures are stored once, unshifted, and shifted as drawn; the
  mask is rebuilt from the disc rule. The largest ball is radius 12.
- Title parade, launch/docking corridor and hyperspace whirl art are
  gone; launch, docking and hyperspace use a generated colour tunnel,
  and the title logo and cockpit panel are drawn from lines and text.
- Far-away ship models, painted decals, skull teeth and wide iris/port
  marks are gone; ships are capped a little smaller on screen.
- Laser bolts are pixel streaks instead of pre-drawn cells.
- Kempston mouse support is gone; keyboard and Kempston joystick remain.
- Many lookup tables became formulas.
- Cockpit labels are shortened: SHD shield, HUL hull, HOT laser heat,
  RNG range, SPD speed, RKT rockets, CSH cash, KIL kills, CRG cargo,
  JMP jump distance.

## Building

You need Python 3 and the assembler
[sjasmplus](https://github.com/z00m128/sjasmplus): download a release for
your system from that page, or build it from source with CMake, and either
put `sjasmplus` on your PATH or point the `SJASMPLUS` environment
variable at it.

Then:

```sh
cd source
./build.sh
```

That assembles the game and packs it onto `umbra48.tap` in the repository
root, printing the image size, packed size and estimated loading time.
For the turbo tape, run
`python3 graphics/tape48.py umbra48.bin --sym umbra48.sym --turbo` from
`source/`; it writes `umbra48-turbo.tzx` in the repository root.
See [source/README.md](source/README.md) for how the tapes and the memory
map work.

## Limits

- Tested in emulators only, not yet on a real 48K.
- Cold load from both tapes was checked in Fuse 1.10.1 set to Spectrum
  48K, both with tape traps and with real pulse loading (traps and
  fastload off for the turbo tape): loading picture, title, then flight
  after pressing Space. Gameplay was also checked in ZEsarUX set to a
  48K machine.
- The turbo tape loads at about twice cassette speed, so it is more
  sensitive to tape speed and volume on real hardware than the standard
  tape; if it fails with `LD ERR`, use `umbra48.tap`.
- Single-buffer drawing can flicker a little, and there is no AY music.
