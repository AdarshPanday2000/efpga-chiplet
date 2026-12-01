# eFPGA Chiplet Interface

## Architecture

RISC-V SoC -> Configuration Adapter -> 2x2 eFPGA Fabric

## Configuration Protocol

The interface uses a synchronous, single-clock configuration protocol.

### Transaction sequence

1. The SoC asserts `cfg_start` to arm the adapter.
2. The SoC presents a 32-bit word with `cfg_valid`.
3. The adapter checks the reserved bits and transaction state.
4. A valid transaction generates a one-cycle fabric configuration write.
5. The adapter asserts `cfg_done` for a successful write.
6. Invalid transactions generate a one-cycle `cfg_error`.

### Configuration word

| Bits | Description |
|---|---|
| [31:26] | Reserved; must be zero |
| [25:24] | Destination tile ID |
| [23:0] | Tile configuration payload |

### Tile configuration payload

| Bits | Description |
|---|---|
| [23:16] | Switch matrix configuration |
| [15:0] | LUT4 truth table |

### Tile selection

| Tile ID | Destination |
|---|---|
| 00 | Tile 0 |
| 01 | Tile 1 |
| 10 | Tile 2 |
| 11 | Tile 3 |

## RTL Modules

- `soc_fabric_adapter.v`: protocol validation and configuration control.
- `efpga_chiplet_top.v`: integration of SoC, adapter and fabric.

## Verification

The adapter testbench verifies:
- Configuration of all four tile IDs.
- Correct payload and tile decoding.
- Reserved-bit rejection.
- Rejection of data without a preceding start pulse.

The complete subsystem is compiled using Icarus Verilog.
