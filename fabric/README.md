
# Modular eFPGA Fabric

## 1. Overview

This module implements a modular LUT-based eFPGA fabric prototype using Verilog HDL.

The design demonstrates configurable logic, programmable switching resources and multi-tile connectivity.

## 2. Fabric Architecture

The fabric consists of the following components:

1. LUT4 configurable logic block
2. Configurable LUT-based tile
3. Programmable 4-input switch matrix
4. Multi-tile fabric interconnection

## 3. LUT4 Configurable Logic

- 4-bit input
- 16-bit configuration truth table
- 16-bit synchronous configuration register
- Configuration write enable
- Programmable Boolean output

Supported demonstration functions:
- AND
- OR
- XOR
- NAND

RTL:
- rtl/lut4.v
- rtl/lut4_tile.v

## 4. Configurable Tile

The configurable tile integrates LUT-based programmable logic and associated configuration functionality.

Verification:
- Testbench: tb/lut4_tile_tb.v
- Total tests: 64
- Passed: 64
- Failed: 0

## 5. Programmable Switch Matrix

Architecture:
- 4 input signals
- 4 independently configurable outputs
- 8 configuration bits
- Four 4:1 multiplexers
- Each output selects one of four inputs

Verification:
- Testbench: tb/switch_matrix_tb.v
- Total test cases: 4096
- Passed: 4096
- Failed: 0

Synthesis:
- Tool: Yosys
- Generic mux cells: 12
- Synthesized netlist: results/switch_matrix_synth.v

## 6. Multi-Tile Fabric

The multi-tile fabric demonstrates connectivity between multiple configurable logic tiles.

The architecture is intended to support modular expansion through inter-tile signal connections.

Verification:
- Testbench: tb/multi_tile_fabric_tb.v
- Simulation waveform: results/multi_tile_fabric_waveform.png
- Simulation log: results/multi_tile_fabric_simulation.log

Detailed test counts and functionality should be taken from the simulation log.

## 7. Simulation Tools

- Verilog HDL
- Icarus Verilog
- GTKWave
- Yosys

## 8. Project Scope and Limitations

This project is an RTL-based eFPGA fabric prototype.

The implementation demonstrates configurable LUT logic, programmable switching and multi-tile connectivity.

It is not yet a complete FABulous-generated FPGA implementation.

Physical implementation, silicon fabrication and hardware-board validation have not been demonstrated.


## 9. Verification Summary

All five fabric verification testbenches completed successfully.

| Module | Total Tests | Passed | Failed |
|---|---:|---:|---:|
| LUT4 | 64 | 64 | 0 |
| LUT4 Tile | 64 | 64 | 0 |
| Configurable Tile | 4160 | 4160 | 0 |
| Switch Matrix | 4096 | 4096 | 0 |
| Multi-Tile Fabric | 4096 | 4096 | 0 |
| **Total** | **12480** | **12480** | **0** |

All reported simulations completed with zero failures.

### Simulation Logs

- results/simulation.log
- results/tile_simulation.log
- results/configurable_tile_simulation.log
- results/switch_matrix_simulation.log
- results/multi_tile_fabric_simulation.log

### Verification Scope

The testbenches verify LUT functionality, tile configuration,
programmable input selection, and the implemented four-tile
feed-forward connectivity.

The multi-tile testbench verifies 4096 external input vectors
under one selected configuration of the four tiles. It does not
represent exhaustive testing of all possible multi-tile
configuration combinations.
