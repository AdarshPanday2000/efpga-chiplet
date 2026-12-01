#!/usr/bin/env bash
# Simulate the secure loader (tag + replay check) with the FABulous demo fabric
set -eo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
SEC="$ROOT/security"
BUILD="$SEC/build"
DEMO="${DEMO:-$HOME/efpga-chiplet/fabric/demo}"
HEX="$DEMO/Test/build/sequential_16bit_en.hex"
mkdir -p "$BUILD" "$SEC/results"
[ -f "$HEX" ] || { echo "Missing $HEX (build the FABulous demo first)"; exit 1; }
{
  python3 "$HERE/gen_tag.py" selftest
  python3 "$HERE/gen_tag.py" "$HEX" "$BUILD/tag_v1.hex" 1
  python3 "$HERE/gen_tag.py" "$HEX" "$BUILD/tag_v2.hex" 2
  iverilog -g2012 -o "$BUILD/sim.vvp" "$SEC/rtl/secure_loader.v" "$SEC/rtl/version_check.v" \
      "$SEC/rtl/secure_efpga_top.v" "$ROOT/tb/secure_loader_tb.v" \
      $(ls "$DEMO"/Test/build/fabric_files/*.v | grep -v latchmap) "$DEMO/user_design/sequential_16bit_en.v"
  vvp "$BUILD/sim.vvp" +bitstream_hex="$HEX" +tag1_hex="$BUILD/tag_v1.hex" +tag2_hex="$BUILD/tag_v2.hex" \
      +output_waveform="$BUILD/secure.vcd"
} 2>&1 | tee "$SEC/results/secure_loader_sim.txt"
grep -q "ALL TESTS PASSED" "$SEC/results/secure_loader_sim.txt"
