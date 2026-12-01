#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

mkdir -p soc/results docs/verification/riscv_soc

echo "======================================"
echo " MEMBER 1 - RISC-V SoC VERIFICATION"
echo "======================================"

echo "[1/3] Compiling and running SoC test"

iverilog -g2012 -s riscv_soc_tb \
-o soc/results/riscv_soc_sim \
soc/third_party/picorv32/picorv32.v \
soc/rtl/soc_memory.v \
soc/rtl/efpga_control_regs.v \
soc/rtl/riscv_soc_top.v \
soc/tb/riscv_soc_tb.v

vvp soc/results/riscv_soc_sim \
| tee soc/results/riscv_soc_sim.log

echo "[2/3] Compiling and running memory test"

iverilog -g2012 -s soc_memory_tb \
-o soc/results/soc_memory_tb \
soc/rtl/soc_memory.v \
soc/tb/soc_memory_tb.v

vvp soc/results/soc_memory_tb \
| tee soc/results/soc_memory_tb.log

echo "[3/3] Compiling and running control register test"

iverilog -g2012 -s efpga_control_regs_tb \
-o soc/results/efpga_control_regs_tb \
soc/rtl/efpga_control_regs.v \
soc/tb/efpga_control_regs_tb.v

vvp soc/results/efpga_control_regs_tb \
| tee soc/results/efpga_control_regs_tb.log

cp soc/results/riscv_soc.vcd docs/verification/riscv_soc/
cp soc/results/soc_memory.vcd docs/verification/riscv_soc/
cp soc/results/efpga_control_regs.vcd docs/verification/riscv_soc/

cp soc/results/riscv_soc_sim.log docs/verification/riscv_soc/
cp soc/results/soc_memory_tb.log docs/verification/riscv_soc/
cp soc/results/efpga_control_regs_tb.log docs/verification/riscv_soc/

echo "======================================"
echo " ALL MEMBER 1 TESTS COMPLETED"
echo "======================================"
