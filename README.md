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

Download `umbra48-turbo.tzx` from [release 1.1.0](https://github.com/tuklusan/zx-umbra-48k/releases/tag/1.1.0). A standard-speed tape can also be built from source, as below.

![Umbra 48K flight on a ZX Spectrum 48K: shaded blue planet, stars, SHIELD HULL HEAT FUEL and RANGE gauges, green radar ellipse, SPEED, ROCKET, CASH 250, KILLS 0, CARGO 0/8, JUMP 3.0 LY to ISHTAR](docs/umbra48-flight.png "Umbra 48K flight")

*Umbra 48K in flight: shaded planet, full-word cockpit panel and radar. CASH 250, CARGO 0/8, course ISHTAR 3.0 LY.*

## How to start it

1. Open `umbra48-turbo.tzx` (or a standard-speed `umbra48.tap` built
   from source) in a ZX Spectrum emulator, for example
   [Fuse](https://fuse-emulator.sourceforge.net/), set to **Spectrum 48K**
   (it also runs on the 128K machines in 48K mode).
2. Type `LOAD ""` and press Enter, if the emulator does not start the tape
   by itself.
3. Press **Space** on the title screen.

## Controls

| Action | Keys |
|---|---|
| Steer | Q A O P, cursor keys or Kempston joystick |
| Fire, choose in menus | Space, 0 or joystick button |
| Rocket | M |
| Boost (not while enemies are near) | B or Enter |
| Jump to the chosen star | J or H |
| Invert up and down (in flight; press again to switch back) | I |

## How to play

Umbra 48K is a 3D space flight and trading game for the ZX Spectrum 48K.
You are a lone pilot working the 32 stars. The loop is simple: launch,
fight off pirates and aliens, scoop up the cargo they drop, dock at the
station, sell, repair and upgrade, then jump to the next star and do it
again for more money. Kills raise your rating from ROOKIE towards
LEGEND. There is no final win screen — you play until your hull gives
out, so the score is your kills, credits and rating.

### Starting out

Press **Space** on the title screen. You launch straight out of the
station through the tunnel and start in flight — the station menu only
appears when you dock back in. A new pilot starts at AURELIA, a SAFE
farming system, with 250 credits, a full tank of 7.0 light-years of
fuel, 2 rockets, an 8-unit cargo hold, and full shield and hull. A
course to the nearest star is already set, and the game prompts you to
press jump — but there is no hurry. Trade and fight here first, or jump
straight away.

### Flying

Steer with **Q/A** (up/down) and **O/P** (left/right), the cursor keys,
or a Kempston joystick. **I** swaps up and down in flight; press it
again to swap back. Your ship always moves forwards at cruise speed.
Hold **B** or **Enter** to boost to over five times cruise speed —
boost is locked while enemies are near, and pressing it then just
shows DRIVE LOCKED. Boost is how you cross a system quickly, so use it
whenever the sky is clear.

The planet and sun are scenery and landmarks; you cannot land on the
planet. The station is your only port. When nothing is targeted, the
aiming brackets mark the way to the station, and the green radar
ellipse in the panel centre shows nearby objects as blips, the station
included even when it is far away.

The panel gauges, left and right of the radar:

- **SHIELD** and **HULL**. The shield takes hits first and
  slowly recharges; damage past the shield eats the hull. Hull at zero
  is death.
- **HEAT** laser heat. Firing heats the laser; at full heat it locks
  with LASER HOT until it cools. Fire in bursts.
- **FUEL** gauge. A full tank is 7.0 light-years; jumps burn
  fuel, flying does not.
- **RANGE** to your target in kilometres. It turns green when the
  target is inside laser range. The target's name in yellow and its
  remaining hull as red blocks show at the bottom left of the panel.
- **SPEED**, **ROCKET** rockets carried (one mark each), **CASH** in
  credits, **KILLS**, **CARGO** aboard against hold size, and **JUMP**
  the star your course is set for and its distance, or NOT SET.

### Fighting

Pirates (KESTREL) hunt you in most systems. Aliens (SHADE) wait in the
dangerous ones — the higher a system's risk rating, the more fighters
come and the harder they hit. At most two attack at once; the rest of
a group follows as you down them. Traders (HAULER) and police (LANCER)
also pass through. They do not shoot first, but a trader flees if you
hit it and a police ship turns and fights. Asteroids drift in quiet
systems; flying into one hurts, so shoot or dodge them.

Put the target under the crosshair, wait for RANGE to turn green, and
fire with **Space**, **0** or the joystick button. Every hostile you
destroy pays a bounty straight into your credits — 80 for a pirate,
250 for an alien — and counts as a kill. About two ships in three
leave a cargo pod in the wreckage. Fly through the pod to scoop it
aboard; the message names the goods. If your hold is full you get
CARGO FULL and the pod stays where it is.

**M** launches a rocket. It homes on the bracketed target and usually
kills in one hit, but it needs a target in view, and you can carry at
most 4. Save rockets for aliens and for when your hull is low. Enemy
fire shakes your ship and flashes the border; ramming hurts both of
you. When HULL CRITICAL shows, break off and dock. If the hull reaches
zero your ship is DESTROYED, the GAME OVER page shows your rating,
kills and credits, and fire returns you to the title screen.

![Umbra 48K combat: red pirate ship and shaded blue planet, KESTREL target name with red hull blocks, RANGE 5 KM in green, full-word cockpit panel](docs/umbra48-combat.png "Umbra 48K combat")

*Combat: a KESTREL pirate at RANGE 5 KM (green, in laser range), its name and red hull blocks at bottom left.*

### Docking and the station

Follow the aiming brackets towards the station, boosting while the sky
is clear. When you are close, FLY INTO STATION shows and the station
appears ahead as a solid object. Centre it, fly straight at it, and
make sure nobody is shooting at you — the docking computer then takes
over by itself and flies you in. You cannot dock under fire, and
shooting the station does nothing but warn you.

In the station, **Q/A** moves the highlight and **Space** chooses:
LAUNCH, MARKET, SHIPYARD and STAR MAP. The main page also shows your
rating, kills, course, credits and cargo. On the other pages, move
down to BACK and press Space to return.

![Umbra 48K station menu: AURELIA STATION, LAUNCH highlighted, MARKET, SHIPYARD, STAR MAP, RATING ROOKIE, KILLS 0, COURSE ISHTAR 3.0 LY, CREDITS 250, CARGO 0/8, station and blue planet above](docs/umbra48-station.png "Umbra 48K station menu")

*Docked at AURELIA STATION: LAUNCH, MARKET, SHIPYARD, STAR MAP, course ISHTAR 3.0 LY, CREDITS 250, CARGO 0/8.*

### Market

Six goods trade everywhere: FOOD, ORE, MACHINES, MEDICINE, GEMS and
RELICS. The market page shows each price and how many you hold.
Highlight a good, press **P** or **Space** to buy one unit, **O** to
sell one. You cannot buy past your hold size or your credits.

Prices depend on the system economy — FARMING, MINING, INDUSTRY or
HIGH TECH — plus a little luck on each arrival, so the same good is cheap
in one system and dear in another. That gap is your living: buy where
a good is cheap, jump, and sell where it is dear. Cargo pods you
scooped are pure profit at any price. GEMS and RELICS swing the most,
so they pay best and bite hardest.

![Umbra 48K market: FOOD 8 highlighted, ORE 30, MACHINES 88, MEDICINE 109, GEMS 185, RELICS 210, CREDITS 250, CARGO 0/8, BACK](docs/umbra48-market.png "Umbra 48K market")

*The market at AURELIA: FOOD 8, ORE 30, MACHINES 88, MEDICINE 109, GEMS 185, RELICS 210.*

### Shipyard

Highlight an item and press **Space** to buy. Prices show on the page;
MAX means there is nothing more to buy.

- **REPAIR HULL** — full repair, 3 credits per hull point.
- **REFUEL** — fill the tank to 7.0 light-years, 1 credit per 0.1.
- **ROCKET** — 80 credits each, up to 4 carried.
- **LASER MK2 / MK3** — 900, then 2,600 credits. Each mark hits
  noticeably harder, so aliens die in fewer shots.
- **SHIELD MK2 / MK3** — 800, then 2,400 credits. The shield
  recharges faster at each mark.
- **CARGO BAY +8** — 700 credits to 16 units, then 1,600 to 24.

Repair and refuel before every jump. A laser or shield mark is worth
more than a bigger hold early on; the hold pays once you are trading
in GEMS and RELICS.

![Umbra 48K shipyard: REPAIR HULL MAX highlighted, REFUEL MAX, ROCKET 80, LASER MK2 900, SHIELD MK2 800, CARGO BAY +8 700, CREDITS 250, CARGO 0/8, BACK](docs/umbra48-shipyard.png "Umbra 48K shipyard")

*The shipyard: ROCKET 80, LASER MK2 900, SHIELD MK2 800, CARGO BAY +8 700; repair and refuel show MAX when full.*

### Star map and jumping

STAR MAP lists the six nearest stars: name, distance in light-years,
economy and risk — SAFE, RISKY, HOSTILE or DEADLY. The highlighted
star's planet shows above the list. Stars beyond your fuel are dimmed.
Move with **Q/A** and press **Space** to set your course; a `>` marks
the chosen star and you return to the station main page. Then LAUNCH,
and once in flight press **J** or **H** to jump.

The jump needs a course set, fuel at least the distance, and no
hostiles locking you; the game says which is missing. The drive
charges for about three seconds — JUMP IN 3..2..1.. — then the tunnel
takes you through. Fuel burned equals the distance jumped, and you
arrive far from the new station, with
fresh prices and trouble waiting. DEADLY systems are where
the aliens wait: rich bounties, hard fights. Stay in SAFE and RISKY
systems until you have a better laser and shield.

![Umbra 48K star map: FUEL 7.0, ISHTAR 3.0 INDUSTRY SAFE highlighted with a > marker, OSIRIS 4.0 MINING RISKY, PYRRHA 4.2 HIGH TECH RISKY, AMBER 4.6 FARMING SAFE, LYSARA 5.3 FARMING SAFE, NOVAROSA 5.4 MINING SAFE, CREDITS 250, CARGO 0/8, BACK, planet above](docs/umbra48-starmap.png "Umbra 48K star map")

*Star map from AURELIA: six neighbours with distance, economy and risk; ISHTAR 3.0 LY is marked as the course.*

## Speed and size

The game image is 41,709 bytes at `#5B00`–`#FDEC`, with the stack at
`#FF00`–`#FFFF` and 275 bytes spare. The screen is the only buffer;
drawing goes straight to `#4000`, so a moving picture can flicker a
little.

Measured from the game's own tick counters in an emulator: about
50 pictures per second in open flight and about 17–25 per second in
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
