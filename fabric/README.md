# Programmable LUT-Based eFPGA Prototype

## Overview
This module demonstrates a configurable 4-input Look-Up Table (LUT)
with a 16-bit configuration register.

## Architecture
- 4-bit LUT input
- 16-bit configuration truth table
- 16-bit synchronous configuration register
- Configuration write enable
- Programmable Boolean output

## Supported demonstration functions
1. AND
2. OR
3. XOR
4. NAND

## RTL
- rtl/lut4.v
- rtl/lut4_tile.v

## Testbenches
- tb/lut4_tb.v
- tb/lut4_tile_tb.v

## Simulation
Run:
iverilog -g2012 -o fabric/results/tile.vvp \
fabric/rtl/lut4.v fabric/rtl/lut4_tile.v \
fabric/tb/lut4_tile_tb.v

vvp fabric/results/tile.vvp

## Synthesis
Tool: Yosys

The synthesis reports provide generic logic statistics.
No physical area, timing or power characterization is claimed.

## Scope
This is a small LUT-based programmable logic prototype.
It is not a complete FABulous-generated FPGA fabric.
Programmable routing and full fabric integration remain future work.
