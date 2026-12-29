#!/bin/sh
# Builds the 48K tape: assembles the game and packs it onto ../umbra48.tap.
# Run from anywhere; it works in source/.
#
# Needs python3 and sjasmplus (set SJASMPLUS to its path if it is not on the
# PATH). The data/ files in the repository are used as they are; the
# graphics scripts are not rerun (they draw the 128K original's art).
set -e
cd "$(dirname "$0")"
${SJASMPLUS:-sjasmplus} --nologo --sym=umbra48.sym main.asm
python3 graphics/tape48.py umbra48.bin --sym umbra48.sym
