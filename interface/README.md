# eFPGA Chiplet Interface

## 1. Architecture

The current integrated RTL architecture is:

RISC-V SoC
    |
    v
Configuration Adapter
    |
    v
2x2 eFPGA Fabric
    |
    v
Four Tile Outputs

Top-level RTL:
- rtl/efpga_chiplet_top.v

## 2. Configuration Protocol

The interface uses a synchronous, single-clock,
one-shot arm-and-valid configuration protocol.

### Transaction sequence

1. The SoC asserts cfg_start to arm the adapter.
2. The SoC presents a 32-bit configuration word with cfg_valid.
3. The adapter checks the transaction state and reserved bits.
4. A valid transaction generates a fabric configuration write.
5. The adapter generates cfg_done for a successful transaction.
6. Invalid transactions generate cfg_error.

The cfg_done and cfg_error signals are one-cycle status pulses.

The protocol is not a general-purpose ready/valid streaming interface.

## 3. Configuration Word

| Bits | Description |
|---|---|
| [31:26] | Reserved; must be zero |
| [25:24] | Destination tile ID |
| [23:0] | Tile configuration payload |

### Tile Configuration Payload

| Bits | Description |
|---|---|
| [23:16] | Switch matrix configuration |
| [15:0] | LUT4 truth table |

### Tile Selection

| Tile ID | Destination |
|---|---|
| 00 | Tile T00 |
| 01 | Tile T01 |
| 10 | Tile T10 |
| 11 | Tile T11 |

## 4. RTL Modules

- rtl/soc_fabric_adapter.v:
  Configuration protocol validation, tile decoding and
  fabric configuration control.

- rtl/efpga_chiplet_top.v:
  Integration of the RISC-V SoC, configuration adapter
  and multi-tile fabric.

## 5. Adapter Verification

The adapter testbench verifies:
- Configuration of all four tile IDs.
- Correct payload and tile decoding.
- Reserved-bit rejection.
- Rejection of configuration data without a preceding start.

The adapter testbench is:
- tb/soc_fabric_adapter_tb.v

## 6. End-to-End SoC Integration Verification

The integrated top-level testbench exercises the configuration
path from the RISC-V SoC through the adapter to the eFPGA fabric.

Verified:
1. Configuration transaction completed.
2. Tile T10 received configuration payload 24'h345678.
3. The other three tiles remained unconfigured.
4. The RISC-V CPU did not enter trap state.

Results:
- Passed: 3
- Failed: 0

Evidence:
- results/efpga_chiplet_top_simulation.log
- results/efpga_chiplet_top.vcd

## 7. Current Implementation Boundary

The integrated top-level connects the SoC, configuration adapter
and four-tile fabric.

Security-related RTL modules exist elsewhere in the repository,
but the current integrated top-level does not instantiate the
security subsystem in this configuration path.

End-to-end authentication, integrity verification and secure
configuration are therefore not established by this integration test.

The project is currently an RTL simulation prototype.
Physical chiplet implementation, silicon fabrication and
hardware-board validation have not been demonstrated.

## 8. Simulation Tools

- Verilog HDL
- Icarus Verilog
- GTKWave
