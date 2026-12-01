# Project Status and Verification Log

## Project
Modular e-FPGA Chiplet for a Secure RISC-V SoC

## Current Workstreams
- RISC-V SoC
- Modular eFPGA Fabric
- Chiplet Interface

## Environment
- OS: Ubuntu / WSL
- RTL language: Verilog
- Simulator: Icarus Verilog
- Waveform viewer: GTKWave
- Processor IP: PicoRV32

## Implemented RTL
- soc/rtl/soc_memory.v
- soc/rtl/efpga_control_regs.v
- soc/rtl/riscv_soc_top.v

## Firmware
- soc/programs/efpga_test.hex

## Testbench
- soc/tb/riscv_soc_tb.v

## Verified Results
1. Top-level RTL compilation completed successfully.
2. Icarus Verilog returned exit code 0.
3. PicoRV32 executed the test program in simulation.
4. CONTROL register write was observed at address 0x10000000.
5. DATA register write was observed at address 0x10000004.
6. Configuration data observed: 0x12345678.
7. cfg_start and cfg_valid pulses were observed in GTKWave.
8. No CPU trap was observed during the test.

## Evidence
- Waveform file: soc/results/riscv_soc.vcd
- Waveform screenshot: to be copied into docs/assets/waveforms/
- GTKWave setup: to be saved as a .gtkw file

## Not Yet Implemented / Verified
- Secure Loader integration with the RISC-V SoC
- Full security subsystem integration
- Chiplet interface integration
- eFPGA fabric integration
- Full-system verification
- Synthesis and physical implementation

## Important Notes
This is an RTL simulation prototype. No FPGA board or silicon implementation
has been demonstrated at this stage. Security properties must only be claimed
after their respective modules and tests have been reviewed and verified.
