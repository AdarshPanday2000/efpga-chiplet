# Member 5 — System Integration, Verification and Physical Design

## 1. Responsibility

System integration, interface validation, system-level verification,
synthesis/resource analysis, and physical-design evaluation.

## 2. Verified Work

### 2.1 RISC-V SoC Verification

- RISC-V SoC simulation: PASS
- Configuration start signal: observed
- Configuration data: 0x12345678 observed
- Memory testbench: 5 checks passed
- Control-register testbench: 6 checks passed
- No CPU trap observed in the tested firmware flow.
- Non-fatal warning: firmware hex file contains fewer words than
  the allocated memory range.

### 2.2 Security Verification

- Version-check simulation: PASS
- Version 1 accepted.
- Version 2 accepted.
- Duplicate version 2 rejected as replay.
- Older version 1 rejected.
- Version 5 accepted.
- Secure-loader full integration test was not independently rerun
  because generated FABulous fabric dependencies are unavailable.

### 2.3 Chiplet Interface Verification

The interface RTL and testbenches were inspected from
`origin/feature/chiplet-interface`, without merging that branch.

- `sync_fifo`: PASS
- `vr_slice`: PASS
- FIFO configuration: 32-bit data, 8 entries.
- FIFO test checks ordering, overflow, and reset-empty behavior.
- VR slice test checks ordering under random backpressure.
- Both modules use active-low asynchronous reset.

### 2.4 Physical Design

Existing SKY130 HDLL mapped synthesis work is maintained separately
under `fabric/physical_design/`.

Mapped synthesis results are not equivalent to placement, routing,
clock-tree synthesis, or signoff timing results.

## 3. Interface Integration Analysis

The current SoC exposes:
- `cfg_start`
- `cfg_data[31:0]`
- `cfg_valid`
- `cfg_done`
- `cfg_error`

The secure loader expects:
- `in_strobe`
- `in_data[31:0]`
- An authenticated stream containing 4098 payload words
  and 2 tag words.
- Version-check acceptance/replay handshake.

The interface FIFO and register slice use valid/ready handshakes.
The current SoC interface does not expose an equivalent ready signal.

Therefore, a protocol adapter and a defined bitstream transfer
sequence are required before connecting these modules.

The configurable tile accepts a 24-bit configuration word,
while the secure loader provides 32-bit words. A defined
word-to-tile mapping is still required.

## 4. Current Integration Blockers

1. The `eFPGA_top` module and generated FABulous RTL are not present
   in the inspected main branch.
2. The complete fabric configuration format and mapping are not defined.
3. SoC configuration transfer and secure-loader stream protocols
   need an adapter and agreed handshake semantics.
4. Full-system integration simulation is pending.

## 5. Next Milestones

1. Obtain the generated fabric RTL and `eFPGA_top` definition.
2. Confirm the authenticated bitstream format with the team.
3. Define the SoC-to-secure-loader protocol adapter.
4. Define the 32-bit stream to 24-bit tile configuration mapping.
5. Build an integration-level testbench.
6. Run full-system regression.
7. Extend synthesis, timing, and physical-design analysis where tools
   and design dependencies are available.

## 6. Verification Scope and Limitations

PASS results in this report refer only to the individual simulations
listed above. They do not imply that the complete SoC, security,
chiplet interface, and FPGA fabric have been integrated or verified
together.

The chiplet-interface branch was inspected and its simulations were
run using temporary copies. It has not been merged into this branch.
