#!/usr/bin/env bash
set -e
DEMO=~/efpga-chiplet/fabric/demo
HERE="$(cd "$(dirname "$0")" && pwd)"
python3 "$HERE/gen_tag.py" selftest
python3 "$HERE/gen_tag.py" "$DEMO/Test/build/sequential_16bit_en.hex" "$HERE/tag.hex"
iverilog -g2012 -o "$HERE/sim.vvp" "$HERE"/secure_loader.v "$HERE"/secure_efpga_top.v "$HERE"/secure_loader_tb.v \
    $(ls "$DEMO"/Test/build/fabric_files/*.v | grep -v latchmap) "$DEMO"/user_design/sequential_16bit_en.v
vvp "$HERE/sim.vvp" +bitstream_hex="$DEMO/Test/build/sequential_16bit_en.hex" +tag_hex="$HERE/tag.hex" +output_waveform="$HERE/secure.vcd"
