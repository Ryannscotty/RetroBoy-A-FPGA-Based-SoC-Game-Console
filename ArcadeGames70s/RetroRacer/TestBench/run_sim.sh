#!/bin/sh
# Compile, run and check the Retro Racer design with GHDL.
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
# Order matters: each file must come after everything it uses.
DESIGN="$FONT_PKG $LOGO_RAM $BTN_SYNC ../CarSpriteROM.vhd ../VGA_Controller.vhd ../Car-Sprite-Renderer.vhd ../GameMap.vhd ../toplevel.vhd"
STUB="Utils/unisim_stub.vhd"
TB=Car-Sprite-Renderer_tb.vhd
TB_ENTITY=RenderFrame_tb          # the entity name inside $TB, not the file name

# Stop early with a clear message if anything is missing.
missing=0
for f in $STUB $DESIGN $TB render_frame.py; do
    if [ ! -f "$f" ]; then
        echo "missing: $(pwd)/$f"
        missing=1
    fi
done
[ $missing -eq 0 ] || exit 1

# ---- Build and run -----------------------------------------------------
rm -f *.cf
ghdl -a --std=08 --work=unisim $STUB
ghdl -a --std=08 $DESIGN $TB
ghdl -e --std=08 $TB_ENTITY
ghdl -r --std=08 $TB_ENTITY
python3 render_frame.py
