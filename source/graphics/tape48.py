#!/usr/bin/env python3
"""umbra48.bin -> umbra48.tap, the single-load 48K tape.

Usage: tape48.py umbra48.bin START [--out umbra48.tap] [--scr loading.scr]
       tape48.py umbra48.bin --sym umbra48.sym [--out ...] [--no-scr]
       tape48.py umbra48.bin --sym umbra48.sym --turbo [--out umbra48-turbo.tzx]
START is the entry address inside the image (decimal, 0x.. or #..), or read
from the sjasmplus symbol file as the label `start`. The image is the raw
bytes for #5B00 upwards, at most 41984 of them (the top 256 bytes of
RAM hold the resident loader while unpacking). The tape is written to the
repository root as umbra48.tap unless --out says otherwise. SJASMPLUS names
the assembler (default: sjasmplus on the PATH); it assembles ../loader.asm
with -DSTART and -DPACKED_LEN, so there is no generated include to keep in
step. Output is deterministic: same image and start, same tape.

Tape blocks: BASIC "UMBRA48" (CLEAR 24576, LOAD ""CODE, RANDOMIZE USR 23296),
CODE "LOADER" at #5B00, the loading picture as a headerless block to #4000
(unless --no-scr), then the packed game as one headerless block loaded to
end at #FF00 (the top 256 bytes hold the resident loader, clear of the
screen, so the picture displays untouched) and unpacked forwards to #5B00
in place.

With --turbo the same packed image and picture go on a TZX tape instead,
loaded at about twice cassette speed by the extracted Brian Bloodaxe
turbo loader (see ../turbo_loader48.asm and
https://github.com/tuklusan/zx-spectrum-48k-turbo-loader), relocated to
#6000 so the packed block and the resident unpacker cannot overwrite it.
The standard tape is unchanged.

The packed format and the cheapest-parse idea are from the upstream
zx-umbra graphics/tape.py by slvslvslv (MIT licence, see ../../LICENSE);
this is a reimplementation in plain Python, no numpy. Format: bit 0 = a
literal byte follows, bit 1 = Elias gamma length-1 then distance-1 (a byte,
or low 7 bits with the top bit set then gamma of the rest); a length beyond
16 bits ends the stream. See ../unpack.inc for the decoder.

In-place safety: while unpacking, the write head at #5B00+output must never
pass the first unread packed byte. The packed block ends at #FF00, so at
every item boundary output + unread packed bytes must be <= 42240 - 256. That is
checked by simulating the decoder on the finished stream. (A shorter
image has the extra slack of the RAM above it.) If a boundary
breaks the rule, the packer forbids item boundaries there and parses again,
which forces matches to jump over the unsafe point; if no parse can, it
stops with an error instead of writing a tape that would corrupt itself.
"""
import argparse
import os
import re
import subprocess
import sys
import tempfile
from operator import add

DEST = 0x5B00
MAX_IMAGE = 0x10000 - DEST          # 42240
RESIDENT = 256                      # top bytes kept for the resident loader
GB = [0] + [2 * v.bit_length() - 1 for v in range(1, 65537)]   # Elias gamma bits
MATCH_CAP = 512                     # longer matches are split; costs a few bits
CHAIN_LIMIT = 64                    # previous occurrences checked per position
INF = 1 << 40


class PackError(Exception):
    pass


def dist_price(dist):
    o = dist - 1
    return 8 if o < 128 else 8 + GB[o >> 7]


def match_len(data, i, j, cap):
    """Length of the match of data[i:] against data[j:], at most cap (>= 3 known)."""
    length = 3
    while length < cap:
        step = min(64, cap - length)
        x = (int.from_bytes(data[i + length:i + length + step], 'little')
             ^ int.from_bytes(data[j + length:j + length + step], 'little'))
        if x == 0:
            length += step
        else:
            length += ((x & -x).bit_length() - 1) // 8
            break
    return min(length, cap)


def parse(data, forbidden):
    """Cheapest parse as a list of (length, distance); distance 0 = literal.
    No item may end at a position in `forbidden` (the end of the data aside)."""
    n = len(data)
    prev3 = [-1] * n
    last3 = {}
    for i in range(n - 2):
        key = data[i] << 16 | data[i + 1] << 8 | data[i + 2]
        prev3[i] = last3.get(key, -1)
        last3[key] = i
    prev2dist = [0] * n             # distance to the nearest previous same pair
    last2 = {}
    for i in range(n - 1):
        key = data[i] << 8 | data[i + 1]
        if key in last2:
            prev2dist[i] = i - last2[key]
        last2[key] = i

    cost = [0] * (n + 1)
    step_len = [0] * n
    step_dist = [0] * n
    for i in range(n - 1, 0, -1):
        best, best_len, best_dist = INF, 0, 0
        if i + 1 == n or i + 1 not in forbidden:
            best, best_len = cost[i + 1] + 9, 1
        if i + 1 < n:
            cap = min(MATCH_CAP, n - i)
            cand = {}               # price -> (longest match, its distance)
            if prev2dist[i]:
                cand[dist_price(prev2dist[i])] = (2, prev2dist[i])
            j, checked = prev3[i], 0
            while j >= 0 and checked < CHAIN_LIMIT:
                dist = i - j
                price = dist_price(dist)
                cur = cand.get(price)
                if cur is None or cur[0] < cap:
                    m = match_len(data, i, j, cap)
                    if cur is None or m > cur[0]:
                        cand[price] = (m, dist)
                        if price == 8 and m >= cap:
                            break   # cheapest class, longest allowed: cannot do better
                j = prev3[j]
                checked += 1
            longer = 1              # lengths up to here are covered at a lower price
            for price in sorted(cand):
                m, dist = cand[price]
                if m <= longer:
                    continue
                lo = max(2, longer + 1)
                vals = list(map(add, cost[i + lo:i + m + 1], GB[lo - 1:m]))
                if forbidden:
                    for k in range(len(vals)):
                        if i + lo + k in forbidden and i + lo + k < n:
                            vals[k] = INF
                k = min(range(len(vals)), key=vals.__getitem__)
                total = vals[k] + 1 + price
                if total < best:
                    best, best_len, best_dist = total, lo + k, dist
                longer = m
        cost[i], step_len[i], step_dist[i] = best, best_len, best_dist

    items, i = [], 1
    while i < n:
        length, dist = step_len[i], step_dist[i]
        if length == 0 or cost[i] >= INF:
            raise PackError('no parse avoids the unsafe unpack points; '
                            'the image is too incompressible for in-place unpacking')
        items.append((length, dist))
        i += length
    return items


def emit(data, items):
    out, pos = bytearray([data[0]]), [None, 0]     # pos = [flag byte place, bits left]

    def bit(b):
        if pos[1] == 0:
            pos[0] = len(out)
            out.append(0)
            pos[1] = 8
        pos[1] -= 1
        out[pos[0]] |= b << pos[1]

    def gamma(v):
        for k in range(v.bit_length() - 2, -1, -1):
            bit(0)
            bit(v >> k & 1)
        bit(1)

    i = 1
    for length, dist in items:
        if dist == 0:
            bit(0)
            out.append(data[i])
        else:
            bit(1)
            gamma(length - 1)
            o = dist - 1
            if o < 128:
                out.append(o)
            else:
                out.append(128 | o & 127)
                gamma(o >> 7)
        i += length
    bit(1)
    for _ in range(16):
        bit(0)
        bit(0)
    return bytes(out)


def simulate(packed):
    """Decode exactly as unpack.inc does. Returns (data, worst margin, bad
    boundaries): margin = 42240 - 256 - (output + unread packed bytes), so a
    negative margin means the write head would overwrite unread data."""
    out, i, acc, left = bytearray([packed[0]]), 1, 0, 0
    worst, bad = MAX_IMAGE, []

    def check():
        nonlocal worst
        margin = MAX_IMAGE - RESIDENT - (len(out) + (len(packed) - i))
        worst = min(worst, margin)
        if margin < 0:
            bad.append(len(out))

    def bit():
        nonlocal i, acc, left
        if not left:
            acc = packed[i]
            i += 1
            left = 8
        left -= 1
        return acc >> left & 1

    def gamma():
        v = 1
        while not bit():
            v = v * 2 + bit()
            if v > 65535:
                return 0
        return v

    check()
    while True:
        if not bit():
            out.append(packed[i])
            i += 1
            check()
            continue
        length = gamma()
        if not length:
            return bytes(out), worst, bad
        b = packed[i]
        i += 1
        off = b if b < 128 else gamma() * 128 + (b & 127)
        for _ in range(length + 1):
            out.append(out[-off - 1])
        check()


def pack(data):
    """Packed bytes, verified to decode to data and to unpack in place."""
    forbidden = set()
    for _ in range(16):
        packed = emit(data, parse(data, forbidden))
        if len(packed) > MAX_IMAGE:
            raise PackError(f'packed image is {len(packed)} bytes, more than the '
                            f'{MAX_IMAGE} bytes above #5B00; shrink the image')
        decoded, worst, bad = simulate(packed)
        if decoded != data:
            raise PackError('internal error: packed data does not decode to the image')
        if not bad:
            return packed, worst, len(forbidden)
        fresh = {v for v in bad if v < len(data)} - forbidden
        if not fresh:
            break
        forbidden |= fresh
    raise PackError('cannot unpack in place safely: the write head would catch '
                    'the unread packed data; shrink the image')


def block(flag, data):
    b = bytes([flag]) + data
    c = 0
    for x in b:
        c ^= x
    return len(b + bytes([c])).to_bytes(2, 'little') + b + bytes([c])


def head(kind, name, size, p1, p2):
    return block(0, bytes([kind]) + name.ljust(10).encode()
                 + b''.join(v.to_bytes(2, 'little') for v in (size, p1, p2)))


def basic_stub():
    num = lambda v: b'\xb0"' + str(v).encode() + b'"'       # VAL "n"
    # 10 CLEAR VAL"24576": BORDER VAL"0": PAPER VAL"0": INK VAL"0": CLS:
    #    LOAD ""CODE: RANDOMIZE USR VAL"23296"
    # CLEAR cannot go below the BASIC program itself (23755), so 23295 would
    # give "M RAMTOP no good"; 24576 leaves room for the program and stack.
    # The loader sits in the printer buffer at 23296, below the program, and
    # the game later unpacks over both.
    line = (b'\xfd' + num(24576) + b':\xe7' + num(0) + b':\xda' + num(0)
            + b':\xd9' + num(0) + b':\xfb:\xef""\xaf:\xf9\xc0' + num(23296) + b'\r')
    return (10).to_bytes(2, 'big') + len(line).to_bytes(2, 'little') + line


def assemble_loader(source_dir, start, packed_len, with_scr):
    sj = os.environ.get('SJASMPLUS', 'sjasmplus')
    with tempfile.TemporaryDirectory() as tmp:
        raw = os.path.join(tmp, 'loader48.bin')
        cmd = [sj, '--nologo', '--msg=war', f'-DSTART={start}',
               f'-DPACKED_LEN={packed_len}', f'--raw={raw}']
        if not with_scr:
            cmd.append('-DNOSCR')
        cmd.append('loader.asm')
        try:
            subprocess.run(cmd, cwd=source_dir, check=True)
        except FileNotFoundError:
            raise PackError(f'assembler not found: {sj} '
                            '(set SJASMPLUS to the sjasmplus executable)')
        return open(raw, 'rb').read()


# --- turbo tape (TZX) -------------------------------------------------------
# Timings of the Brian Bloodaxe turbo loader; the constants in
# ../turbo_loader48.asm are tuned for exactly these.
TURBO_PILOT_PULSE = 2042
TURBO_PILOT_COUNT = 494
TURBO_SYNC1 = 875
TURBO_SYNC2 = 613
TURBO_ZERO = 428                # a 0 bit is two of these (standard: 855)
TURBO_ONE = 855                 # a 1 bit is two of these (standard: 1710)
TURBO_LOADER_ADDR = 0x6000


def assemble_turbo_loader(source_dir, start, packed_len):
    sj = os.environ.get('SJASMPLUS', 'sjasmplus')
    with tempfile.TemporaryDirectory() as tmp:
        raw = os.path.join(tmp, 'turbo_loader48.bin')
        cmd = [sj, '--nologo', '--msg=war', f'-DSTART={start}',
               f'-DPACKED_LEN={packed_len}', f'--raw={raw}',
               'turbo_loader48.asm']
        try:
            subprocess.run(cmd, cwd=source_dir, check=True)
        except FileNotFoundError:
            raise PackError(f'assembler not found: {sj} '
                            '(set SJASMPLUS to the sjasmplus executable)')
        return open(raw, 'rb').read()


def basic_stub_turbo():
    num = lambda v: b'\xb0"' + str(v).encode() + b'"'       # VAL "n"
    # 10 CLEAR VAL"24576": BORDER VAL"0": PAPER VAL"0": INK VAL"0": CLS:
    #    LOAD ""CODE: RANDOMIZE USR VAL"24576"
    # The turbo loader is too big for the printer buffer, so BASIC loads
    # it at #6000, just above RAMTOP, clear of program and stack.
    line = (b'\xfd' + num(24576) + b':\xe7' + num(0) + b':\xda' + num(0)
            + b':\xd9' + num(0) + b':\xfb:\xef""\xaf:\xf9\xc0'
            + num(TURBO_LOADER_ADDR) + b'\r')
    return (10).to_bytes(2, 'big') + len(line).to_bytes(2, 'little') + line


def raw_block(flag, data):
    b = bytes([flag]) + data
    c = 0
    for x in b:
        c ^= x
    return b + bytes([c])


def raw_head(kind, name, size, p1, p2):
    return raw_block(0, bytes([kind]) + name.ljust(10).encode()
                     + b''.join(v.to_bytes(2, 'little')
                                for v in (size, p1, p2)))


def tzx_standard(pause_ms, raw):
    return (b'\x10' + pause_ms.to_bytes(2, 'little')
            + len(raw).to_bytes(2, 'little') + raw)


def tzx_turbo(pause_ms, data):
    """TZX ID 0x11 turbo block: data plus XOR checksum, no flag byte."""
    c = 0
    for x in data:
        c ^= x
    raw = data + bytes([c])
    head = b''.join(v.to_bytes(2, 'little') for v in (
        TURBO_PILOT_PULSE, TURBO_SYNC1, TURBO_SYNC2, TURBO_ZERO,
        TURBO_ONE, TURBO_PILOT_COUNT))
    head += bytes([8]) + pause_ms.to_bytes(2, 'little')
    return b'\x11' + head + len(raw).to_bytes(3, 'little') + raw


def turbo_seconds(blocks):
    """Playing time of the turbo blocks, pilot included, at 3.5 MHz."""
    t = 0
    for data in blocks:
        t += TURBO_PILOT_COUNT * TURBO_PILOT_PULSE + TURBO_SYNC1 + TURBO_SYNC2
        ones = sum(bin(b).count('1') for b in data)
        bits = (len(data) + 1) * 8          # plus checksum byte
        t += ones * 2 * TURBO_ONE + (bits - ones) * 2 * TURBO_ZERO
    return t / 3500000


def standard_seconds(blocks):
    """Playing time of standard blocks (flag, data, checksum each)."""
    t = 0
    for flag, data in blocks:
        raw = bytes([flag]) + data
        c = 0
        for x in raw:
            c ^= x
        raw += bytes([c])
        pilot = 8063 if flag == 0 else 3223
        t += pilot * 2168 + 667 + 735
        ones = sum(bin(b).count('1') for b in raw)
        bits = len(raw) * 8
        t += ones * 2 * 1710 + (bits - ones) * 2 * 855
    return t / 3500000

def parse_start(text):
    return int(text[1:], 16) if text.startswith('#') else int(text, 0)


def start_from_sym(path):
    m = re.search(r'^start: EQU 0x([0-9A-Fa-f]+)', open(path).read(), re.M)
    if not m:
        raise PackError(f'no label `start` in {path}')
    return int(m[1], 16)


def main(argv=None):
    here = os.path.dirname(os.path.abspath(__file__))       # source/graphics
    source_dir = os.path.dirname(here)                      # source
    ap = argparse.ArgumentParser(description='Pack umbra48.bin onto a 48K tape.')
    ap.add_argument('image', help='raw game image for #5B00 upwards')
    ap.add_argument('start', nargs='?', help='entry address: decimal, 0x.. or #..')
    ap.add_argument('--sym', help='sjasmplus symbol file; entry is its `start` label')
    ap.add_argument('--out', default=None,
                    help='tape to write (default: umbra48.tap, or '
                         'umbra48-turbo.tzx with --turbo, in the repository root)')
    ap.add_argument('--scr', default=os.path.join(here, 'loading.scr'),
                    help='loading picture, 6912 bytes (default: graphics/loading.scr)')
    ap.add_argument('--no-scr', action='store_true', help='no loading picture block')
    ap.add_argument('--turbo', action='store_true',
                    help='write a turbo-loader TZX tape instead of the '
                         'standard TAP (default out: umbra48-turbo.tzx)')
    args = ap.parse_args(argv)

    try:
        image = open(args.image, 'rb').read()
        if not 1 <= len(image) <= MAX_IMAGE - RESIDENT:
            raise PackError(f'image is {len(image)} bytes; it must be '
                            f'1..{MAX_IMAGE - RESIDENT} to fit at #5B00-#FEFF, '
                            f'below the resident loader')
        if args.start is not None:
            start = parse_start(args.start)
        elif args.sym:
            start = start_from_sym(args.sym)
        else:
            ap.error('give the entry address or --sym')
        if not DEST <= start < DEST + len(image):
            raise PackError(f'entry #{start:04X} is outside the image '
                            f'#{DEST:04X}-#{DEST + len(image) - 1:04X}')
        scr = b''
        if not args.no_scr:
            scr = open(args.scr, 'rb').read()
            if len(scr) != 6912:
                raise PackError(f'{args.scr} is {len(scr)} bytes, not a 6912-byte screen')
        packed, margin, reparsed = pack(image)
        if args.turbo and args.no_scr:
            raise PackError('--turbo needs the loading picture block; '
                            'drop --no-scr')
        if args.turbo and 0x10000 - RESIDENT - len(packed) <= TURBO_LOADER_ADDR + 1024:
            raise PackError('packed block would reach the turbo loader '
                            'at #6000; shrink the image')
        loader = (assemble_turbo_loader(source_dir, start, len(packed))
                  if args.turbo else
                  assemble_loader(source_dir, start, len(packed),
                                  not args.no_scr))
    except (PackError, OSError) as e:
        print(f'tape48: {e}', file=sys.stderr)
        return 1

    out = args.out or os.path.join(
        source_dir, '..',
        'umbra48-turbo.tzx' if args.turbo else 'umbra48.tap')
    if args.turbo:
        basic = basic_stub_turbo()
        tap = (b'ZXTape!\x1a\x01\x14'
               + tzx_standard(500, raw_head(0, 'UMBRA48T', len(basic),
                                            10, len(basic)))
               + tzx_standard(1000, raw_block(255, basic))
               + tzx_standard(500, raw_head(3, 'LOADER', len(loader),
                                            TURBO_LOADER_ADDR,
                                            TURBO_LOADER_ADDR))
               + tzx_standard(1000, raw_block(255, loader))
               + tzx_turbo(0, scr)
               + tzx_turbo(1000, packed))
    else:
        basic = basic_stub()
        tap = (head(0, 'UMBRA48', len(basic), 10, len(basic)) + block(255, basic)
               + head(3, 'LOADER', len(loader), DEST, DEST) + block(255, loader))
        if scr:
            tap += block(255, scr)
        tap += block(255, packed)
    with open(out, 'wb') as f:
        f.write(tap)

    print(f'image {len(image)} bytes at #{DEST:04X}-#{DEST + len(image) - 1:04X}, '
          f'entry #{start:04X}')
    print(f'packed {len(packed)} bytes ({100.0 * len(packed) / len(image):.1f}% of image), '
          f'loaded at #{0x10000 - RESIDENT - len(packed):04X}, in-place margin {margin} bytes'
          + (f', {reparsed} unsafe boundaries reparsed around' if reparsed else ''))
    if args.turbo:
        std = standard_seconds([(0, b'x' * 17), (255, basic),
                                (0, b'x' * 17), (255, loader)])
        print(f'{os.path.normpath(out)}: {len(tap)} bytes, turbo loader '
              f'{len(loader)} bytes at #{TURBO_LOADER_ADDR:04X}')
        print(f'loading time about {std + turbo_seconds([scr, packed]) + 3:.0f} '
              f'seconds at real tape speed (standard tape about '
              f'{standard_seconds([(0, b"x" * 17), (255, basic_stub()), (0, b"x" * 17), (255, b"x" * 179), (255, scr), (255, packed)]) + 3:.0f} seconds)')
    else:
        print(f'{os.path.normpath(out)}: {len(tap)} bytes, '
              f'about {len(tap) * 8 / 1500 / 60 + 0.7:.1f} minutes at real tape speed')
    return 0


if __name__ == '__main__':
    sys.exit(main())
