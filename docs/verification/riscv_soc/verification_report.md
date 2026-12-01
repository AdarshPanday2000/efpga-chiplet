# RISC-V SoC: Verification Report

## 1. Objective
To implement and verify a basic RISC-V based SoC that can communicate
with memory and eFPGA configuration control registers.

## 2. Design Components
- PicoRV32 RISC-V processor
- 1024 x 32-bit on-chip memory
- eFPGA control register interface
- Firmware program for configuration-register access

## 3. Memory Map

| Address Range | Description |
|---|---|
| 0x00000000 - 0x00000FFF | On-chip memory |
| 0x10000000 | Configuration control register |
| 0x10000004 | Configuration data register |
| 0x10000008 | Configuration status register |

## 4. Verification Environment
- Simulator: Icarus Verilog 12.0
- Waveform Viewer: GTKWave 3.3.126
- Synthesis Tool: Yosys 0.52
- HDL: Verilog

## 5. Test Results

### 5.1 RISC-V SoC Testbench
- Configuration start event detected.
- Configuration data value 0x12345678 observed.
- Result: PASS

### 5.2 Memory Testbench
- Full-word write/read verified.
- Byte-lane write operations verified.
- Second memory word access verified.
- Invalid memory address rejection verified.
- Result: 5 checks passed.

### 5.3 Control Register Testbench
- Configuration start pulse verified.
- Configuration data and valid pulse verified.
- Byte-strobe update verified.
- Status register reads verified.
- Reset behavior verified.
- Result: 6 checks passed.

## 6. Generic Synthesis Results

Yosys generic synthesis completed successfully.

| Module | Generic Cells |
|---|---:|
| soc_memory | 11518 |
| picorv32 | 685 |
| efpga_control_regs | 20 |
| Complete hierarchy | 12233 |

The top-level module count is not added separately because it
includes instantiated submodules.

## 7. Synthesis Limitations
- Generic cell statistics only; no technology mapping performed.
- Results do not represent actual standard-cell area.
- No placement, routing, or post-layout timing analysis performed.
- Dedicated SRAM macro inference has not been demonstrated.

## 8. Integration Limitations
The current control-register interface generates configuration
start and data-valid pulses. A downstream configuration-ready
handshake and complete secure configuration-loading path remain
subject to integration with the other project modules.

## 9. Verification Evidence
Simulation logs:
- soc/results/riscv_soc_sim.log
- soc/results/soc_memory_tb.log
- soc/results/efpga_control_regs_tb.log

Waveforms:
- docs/verification/riscv_soc/riscv_soc.vcd
- docs/verification/riscv_soc/soc_memory.vcd
- docs/verification/riscv_soc/efpga_control_regs.vcd

Synthesis:
- docs/reports/riscv_soc_synthesis.log
- docs/reports/riscv_soc_synthesis_summary.md
