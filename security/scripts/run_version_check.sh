#!/usr/bin/env bash
# Simulate the replay (version) check
set -eo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
SEC="$ROOT/security"
mkdir -p "$SEC/build" "$SEC/results"
cd "$SEC/build"
{
  iverilog -g2012 -o vc.vvp "$SEC/rtl/version_check.v" "$ROOT/tb/version_check_tb.v"
  vvp vc.vvp
} 2>&1 | tee "$SEC/results/version_check_sim.txt"
grep -q "ALL TESTS PASSED" "$SEC/results/version_check_sim.txt"
