# System Architecture

## Project
Modular eFPGA Chiplet for a Secure RISC-V SoC

## 1. Overview

The project is an RTL-based prototype integrating a RISC-V-based
System-on-Chip (SoC) with a configurable four-tile eFPGA fabric.

The RISC-V processor executes firmware and initiates configuration
transactions through memory-mapped control registers. A configuration
adapter decodes the configuration word and generates the appropriate
write signals for the selected fabric tile.

The current integrated RTL demonstrates the SoC-to-adapter-to-fabric
configuration path.

## 2. Major Subsystems

### 2.1 RISC-V SoC

RTL:
- soc/rtl/riscv_soc_top.v
- soc/rtl/soc_memory.v
- soc/rtl/efpga_control_regs.v

Responsibilities:
- Execute firmware using the PicoRV32 processor.
- Provide instruction and data memory.
- Access memory-mapped eFPGA control registers.
- Generate configuration start, data and valid signals.
- Monitor configuration completion and error status.

### 2.2 Chiplet Configuration Interface

RTL:
- interface/rtl/soc_fabric_adapter.v
- interface/rtl/efpga_chiplet_top.v

The configuration adapter connects the SoC control interface to
the eFPGA fabric configuration interface.

The current protocol is synchronous and uses a one-shot
arm-and-valid transaction:

1. The SoC asserts cfg_start to arm the adapter.
2. The SoC presents a 32-bit configuration word with cfg_valid.
3. The adapter checks the transaction state and reserved bits.
4. A valid transaction generates a fabric configuration write.
5. The adapter generates cfg_done for a successful transaction
   or cfg_error for an invalid transaction.

Configuration word format:

| Bits | Description |
|---|---|
| [31:26] | Reserved bits; must be zero |
| [25:24] | Tile ID |
| [23:0] | Tile configuration payload |

Tile IDs:
- 2'b00: Tile T00
- 2'b01: Tile T01
- 2'b10: Tile T10
- 2'b11: Tile T11

The adapter uses a one-shot arm-and-valid protocol. It is not
a general-purpose ready/valid streaming interface.

### 2.3 eFPGA Fabric

RTL:
- fabric/rtl/lut4.v
- fabric/rtl/lut4_tile.v
- fabric/rtl/configurable_tile.v
- fabric/rtl/switch_matrix.v
- fabric/rtl/multi_tile_fabric.v

The fabric contains four configurable tiles arranged logically
as a 2x2 structure:

- T00
- T01
- T10
- T11

Each configurable tile contains:
- A 16-bit LUT truth-table configuration.
- An 8-bit switch-matrix configuration.
- A 24-bit configuration memory.

Configuration payload format:

| Bits | Description |
|---|---|
| [23:16] | Switch-matrix configuration |
| [15:0] | LUT truth table |

Each switch-matrix output independently selects one of four
tile inputs using a 2-bit selection field.

### 2.4 Inter-Tile Connectivity

The current multi-tile fabric uses fixed feed-forward connections
between tiles rather than a fully programmable inter-tile crossbar.

The current input connections are:

- T00 receives ext_inputs[3:0].
- T01 receives ext_inputs[6:4] and T00 output.
- T10 receives ext_inputs[9:7] and T00 output.
- T11 receives ext_inputs[11:10], T10 output and T01 output.

The four tiles have independent configuration write enables
selected by the tile ID.

### 2.5 Security Subsystem

Security-related RTL modules are present in the repository.
However, the current integrated top-level
(interface/rtl/efpga_chiplet_top.v) does not instantiate the
security subsystem in the SoC-to-fabric configuration path.

Therefore, secure configuration, authentication and integrity
verification must not be considered end-to-end integrated
or verified at this stage.

## 3. Current System Data Path

The implemented configuration path is:

RISC-V SoC
    |
    v
Memory-Mapped Control Registers
    |
    v
SoC Fabric Configuration Adapter
    |
    v
Four-Tile eFPGA Fabric
    |
    v
Tile Outputs

The security subsystem is a separate workstream and is not
currently in this integrated path.

## 4. Top-Level Integration

Top-level module:
- interface/rtl/efpga_chiplet_top.v

The top-level instantiates:
- riscv_soc_top
- soc_fabric_adapter
- multi_tile_fabric

The integrated design uses a common clock and reset interface.
The top-level exposes external fabric inputs, tile outputs,
configuration status and processor trap status.

## 5. Verification Status

### Fabric
- Four-tile configuration verified.
- 4096 external input combinations tested under the selected
  tile configurations.
- 4096 passed, 0 failed.

### Tile Configuration Isolation
- Independent tile configuration memory checked.
- 16 checks passed, 0 failed.

### SoC-to-Chiplet Integration
- Configuration transaction completed.
- Tile T10 configured with payload 24'h345678.
- Other three tiles remained unconfigured.
- Processor did not enter trap state.
- 3 end-to-end checks passed, 0 failed.

Simulation evidence is available under:
- fabric/results/
- interface/results/

## 6. Current Implementation Boundary

Implemented and simulated:
- RISC-V SoC configuration control.
- Four-tile configurable eFPGA fabric.
- SoC-to-fabric configuration adapter.
- Integrated SoC, adapter and fabric top-level.

Not yet established:
- Security subsystem integration into the complete configuration path.
- End-to-end authentication and integrity verification.
- Exhaustive testing of all possible tile configurations.
- Physical design, timing closure and chiplet implementation.
- Silicon fabrication or hardware-board validation.

## 7. Architecture Revision

This document describes the current RTL implementation.
Update it whenever module interfaces, connectivity or
system-level integration changes.
