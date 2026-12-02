# Modular eFPGA Fabric

## 1. Overview

This module implements a modular LUT-based eFPGA fabric prototype
using Verilog HDL.

The design demonstrates configurable logic, programmable
switching resources, independent tile configuration and
four-tile feed-forward connectivity.

## 2. Fabric Architecture

The fabric contains four configurable tiles arranged logically
as a 2x2 structure:

- T00
- T01
- T10
- T11

Each tile contains:
1. LUT4 configurable logic.
2. A programmable 4-input switch matrix.
3. A 24-bit configuration memory.

Main RTL:
- rtl/lut4.v
- rtl/lut4_tile.v
- rtl/configurable_tile.v
- rtl/switch_matrix.v
- rtl/multi_tile_fabric.v

## 3. LUT4 Configurable Logic

Features:
- 4-bit input.
- 16-bit configuration truth table.
- Synchronous configuration register.
- Configuration write enable.
- Programmable Boolean output.

Demonstration functions:
- AND
- OR
- XOR
- NAND

RTL:
- rtl/lut4.v
- rtl/lut4_tile.v

## 4. Configurable Tile

Each configurable tile integrates:
- 8-bit switch-matrix configuration.
- 16-bit LUT truth-table configuration.
- 24-bit configuration memory.

Configuration payload:

| Bits | Description |
|---|---|
| [23:16] | Switch matrix configuration |
| [15:0] | LUT truth table |

Verification:
- Configurable tile testbench: tb/configurable_tile_tb.v
- Reported tests: 4160
- Passed: 4160
- Failed: 0

## 5. Programmable Switch Matrix

Architecture:
- 4 input signals.
- 4 independently configurable outputs.
- 8 configuration bits.
- Four 4:1 multiplexers.
- Each output selects one of four inputs.

Each output uses a 2-bit selection field.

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

The multi-tile fabric instantiates four configurable tiles.

The current inter-tile connectivity is fixed and feed-forward;
it is not a fully programmable inter-tile crossbar.

Input connections:

- T00 receives ext_inputs[3:0].
- T01 receives ext_inputs[6:4] and T00 output.
- T10 receives ext_inputs[9:7] and T00 output.
- T11 receives ext_inputs[11:10], T10 output and T01 output.

Each tile has an independently decoded configuration write enable.

Verification:
- Testbench: tb/multi_tile_fabric_tb.v
- All four tiles configured successfully.
- 4096 external input combinations tested under one selected
  configuration of the four tiles.
- Passed: 4096
- Failed: 0

Evidence:
- results/multi_tile_fabric_simulation.log
- results/multi_tile_fabric_waveform.vcd
- results/multi_tile_fabric_waveform.png

## 7. Tile Configuration Isolation

The isolation test checks that writing the configuration memory
of one tile does not overwrite the configuration memories
of the other tiles.

Results:
- Total checks: 16
- Passed: 16
- Failed: 0

Evidence:
- tb/tile_isolation_tb.v
- results/tile_isolation_simulation.log
- results/tile_isolation_waveform.vcd
- results/tile_isolation_waveform.png

This test verifies configuration memory isolation; it does not
by itself establish exhaustive functional output isolation.

## 8. Verification Summary

| Module | Total Tests | Passed | Failed |
|---|---:|---:|---:|
| LUT4 | 64 | 64 | 0 |
| LUT4 Tile | 64 | 64 | 0 |
| Configurable Tile | 4160 | 4160 | 0 |
| Switch Matrix | 4096 | 4096 | 0 |
| Multi-Tile Fabric | 4096 | 4096 | 0 |
| **Total** | **12480** | **12480** | **0** |

The tile-isolation test has an additional 16 checks and is
reported separately.

The 4096 multi-tile tests cover external input combinations
under one selected configuration. They do not cover every
possible combination of tile configurations.

## 9. Simulation Tools

- Verilog HDL
- Icarus Verilog
- GTKWave
- Yosys

## 10. Project Scope and Limitations

This project is an RTL-based eFPGA fabric prototype.

The implementation demonstrates configurable LUT logic,
programmable intra-tile switching, independent tile configuration
and fixed feed-forward multi-tile connectivity.

It is not a complete FABulous-generated FPGA implementation.

Physical implementation, timing closure, silicon fabrication
and hardware-board validation have not been demonstrated.
