#!/bin/sh
set -e

# Work from the folder this script is in, wherever it's run from,
# so every path below is relative to this script.
cd "$(dirname "$0")"

# ---- Files -------------------------------------------------------------
# The two files GameMap.vhd needs: the font package (ascii_rom_pkg) and the
# logo RAM entity (logoram). Change these names if your files are called something else.
FONT_PKG=../ASCII_ROM.vhd
LOGO_RAM=../LogoRAM.vhd
BTN_SYNC=../button-sync.vhd



# ---- Build and run -----------------------------------------------------
rm -f *.cf
rm -rf Test/TestBench/build
rm -rf Test/TestBench/Report/*.xml
python3 Test/TestBench/RunSimulationSuite.py --junit Test/TestBench/Report/report.xml --strict 
