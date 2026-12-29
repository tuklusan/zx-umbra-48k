"""48K ball art: one unshifted picture per size and kind, as text in data/sprites.inc.

The 128K game stores every ball shifted by 0..7 pixels (big ones by 0, 2, 4, 6) plus a
mask per size: 7164 bytes, and a 1024-byte table of stamp masks.  The 48K game cannot
afford that, so balls.asm expands a picture into scratch on every draw instead:

  * tank and bone (radii 2,3,4,5,6,8,10,12; the radius-16 tank picture is
    cut, its scratch space pays for crash guards) and glow (2,3,4,5,6,8) are
    stored once, unshifted, column by column: 292+292+129 bytes.
  * the mask is not stored at all.  It is the outside of a disc, and the disc of
    graphics/sprites.py is dx*dx + dy*dy <= r*r + k with k = (7*r+1)//10, so
    balls.asm rebuilds the mask row by row from that rule (ballTab holds k).
  * stamp marks (eye sockets, teeth, ...) get their two mask bytes computed from
    the run and the position inside the cell, instead of the RUNS table.

This script takes the unshifted pictures out of the existing data/sprites.bin (the
first columns of each shift-0 picture), checks that shifting them again, with the
mask rebuilt from the disc rule, reproduces every stored shifted picture in
sprites.bin byte for byte, checks the stamp-mask rule against data/runs.bin, and
writes data/sprites.inc.  The build does not run this script; sprites.inc is the
committed data.  Run it by hand only to regenerate that file:

    python3 graphics/sprites48.py
"""
import math, os

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, '..', 'data')
SIZES = [2, 3, 4, 5, 6, 8, 10, 12, 16]          # radii of the solid balls, 16 only for tanks
GLOWS = [2, 3, 4, 5, 6, 8]
SHIFTS = lambda r, kind: range(8) if r < (4 if kind == 'glow' else 6) else range(0, 8, 2)
WIDTH = lambda r, kind: (2 * r + 1 + max(SHIFTS(r, kind)) + 7) // 8   # stored columns
CANON = lambda r: (2 * r + 1 + 7) // 8           # unshifted columns: ceil((2r+1)/8)
K = lambda r: (7 * r + 1) // 10                  # disc rule: dx*dx + dy*dy <= r*r + K(r)


def layout():
    """Where each stored picture sits in sprites.bin, as in graphics/sprites.py."""
    ptr, at = {}, 0
    def add(r, kind):
        nonlocal at
        for s in SHIFTS(r, kind):
            ptr[kind, r, s] = at
            at += WIDTH(r, kind) * (2 * r + 1)
    for kind in ('mask', 'tank'):
        add(SIZES[-1], kind)
        for r in SIZES[:-1]:
            add(r, kind)
    for r in SIZES[:-1]:
        add(r, 'bone')
    for r in GLOWS:
        add(r, 'glow')
    return ptr, at


def shifted(canon, r, s, fill):
    """Unshifted picture (column by column) moved right by s pixels, in stored form."""
    n, wc, w = 2 * r + 1, CANON(r), WIDTH(r, 'tank')
    out = bytearray()
    for c in range(w):
        for j in range(n):
            cur = canon[c * n + j] if c < wc else fill
            prev = canon[(c - 1) * n + j] if 0 < c <= wc else fill
            out.append(((cur >> s) | (prev << (8 - s)) if s else cur) & 255)
    return bytes(out)


def mask_canon(r):
    """The unshifted mask from the disc rule: 1 where the disc is not."""
    n, out = 2 * r + 1, bytearray()
    for c in range(CANON(r)):
        for j in range(n):
            dy, dx = r - j, math.isqrt(r * r + K(r) - (r - j) ** 2)
            byte = 0
            for p in range(8):
                i = c * 8 + p
                if not (r - dx <= i <= r + dx):
                    byte |= 1 << (7 - p)
            out.append(byte)
    return bytes(out)


def main():
    sprites = open(os.path.join(DATA, 'sprites.bin'), 'rb').read()
    ptr, total = layout()
    assert total == len(sprites), (total, len(sprites))

    # ---- take the unshifted pictures out, and prove the expansion rule on all of them
    canon = {}
    for kind, radii in (('tank', SIZES), ('bone', SIZES[:-1]), ('glow', GLOWS)):
        for r in radii:
            n = 2 * r + 1
            canon[kind, r] = sprites[ptr[kind, r, 0]:ptr[kind, r, 0] + CANON(r) * n]
    for kind, radii in (('mask', SIZES), ('tank', SIZES), ('bone', SIZES[:-1]), ('glow', GLOWS)):
        for r in radii:
            n = 2 * r + 1
            pic = mask_canon(r) if kind == 'mask' else canon[kind, r]
            for s in SHIFTS(r, kind):
                stored = sprites[ptr[kind, r, s]:ptr[kind, r, s] + WIDTH(r, kind) * n]
                assert shifted(pic, r, s, 255 if kind == 'mask' else 0) == stored, (kind, r, s)
    print('every stored shifted picture reproduced from the unshifted one'
          ' (mask from the disc rule)')

    # ---- prove the stamp-mask rule against runs.bin: run = first*8+last, 63 or
    # last < first is an empty line; the two bytes clear the run's pixels, shifted
    # by the position of the mark's left column inside its cell
    runs = open(os.path.join(DATA, 'runs.bin'), 'rb').read()
    for s in range(8):
        for run in range(64):
            first, last = run >> 3, run & 7
            bits = 0 if run == 63 or last < first else \
                sum(0x8000 >> (s + x) for x in range(first, last + 1))
            at = (s >> 2) * 512 + (s & 3) * 64 + run
            assert runs[at] == ~(bits >> 8) & 255 and runs[at + 256] == ~bits & 255, (s, run)
    print('stamp masks reproduced from the run and the shift, all 8 x 64')

    # ---- write sprites.inc
    near = lambda r, l: min(l, key=lambda q: (abs(q - r), q))
    out_sizes = SIZES[:-1]      # radius 16 cut from the written art
    offs, at = [], 0
    for r in out_sizes:
        offs.append(at)
        at += CANON(r) * (2 * r + 1)
    o = ['; Ball art for the 48K game, generated by graphics/sprites48.py from the',
         '; unshifted pictures in sprites.bin.  One picture per size and kind, column',
         '; by column; balls.asm shifts it into BALLSCR on every draw and rebuilds the',
         '; mask from the disc rule dx*dx + dy*dy <= r*r + k.  Included at BALLART.',
         'ballPtr:                    ; start of the art (the old pointer table is gone)',
         'ballSize:                   ; radius 0..16 -> way into ballTab; glows stop at radius 8',
         '        DB ' + ','.join(str(5 * out_sizes.index(near(r, out_sizes))) for r in range(17)),
         'ballTab:                    ; per picture: radius, k, unshifted columns, way into its kind',
         ]
    for r, off in zip(out_sizes, offs):
        o.append(f'        DB {r},{K(r)},{CANON(r)},{off & 255},{off >> 8}')
    o += ['ballBases:                  ; where the pictures of a kind start, by kind',
          '        DW ballTank,ballBone,0,ballGlow',
          'prefixTab:                  ; bits before pixel n of a byte',
          '        DB 0,#80,#C0,#E0,#F0,#F8,#FC,#FE,#FF']
    for kind, radii, label in (('tank', out_sizes, 'ballTank'), ('bone', out_sizes, 'ballBone'),
                               ('glow', GLOWS, 'ballGlow')):
        o.append(f'{label}:{" " * (24 - len(label))}; radii {",".join(str(r) for r in radii)}')
        for r in radii:
            data = canon[kind, r]
            o.append(f'; r={r}, {len(data)} bytes')
            for i in range(0, len(data), 16):
                o.append('        DB ' + ','.join(str(b) for b in data[i:i + 16]))
    o += ['BALLSCR: DS 200             ; shifted mask (100) and picture (100); a glow the other way round',
          '; work space of balls.asm, kept here so it counts against the art, not the code',
          'expLeftB:   DB 0',
          'expRightB:  DB 0',
          'expLeftEdge: DB 0',
          'expRightEdge: DB 0',
          'stampShift: DB 0',
          'stampMask1: DB 0',
          'stampMask2: DB 0',
          'stampOr1:   DB 0',
          'stampOr2:   DB 0',
          'expLastMask: DB 0',
          'expFirst:   DB 0',
          'expRows:    DB 0',
          'expSpanB:   DB 0',
          'ballArtEnd:',
          '        ASSERT ballArtEnd - ballPtr <= 1300']
    open(os.path.join(DATA, 'sprites.inc'), 'w').write('\n'.join(o) + '\n')
    size = 17 + 45 + 8 + 9 + 13 + sum(len(canon[k, r]) for k, rs in
                                   (('tank', out_sizes), ('bone', out_sizes), ('glow', GLOWS))
                                   for r in rs) + 200
    print(f'sprites.inc: {size} bytes of tables, pictures and scratch (cap 1300)')


main()
