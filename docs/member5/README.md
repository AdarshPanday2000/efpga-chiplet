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

**SKY130 mapped-area and ABC timing graphs**

![SKY130 mapped area comparison](../../fabric/physical_design/images/sky130_mapped_area.png)

![ABC estimated combinational path delays](../../fabric/physical_design/images/abc_estimated_timing.png)

*Area values are synthesis-level mapped estimates. ABC delays are
pre-layout estimates, not routed or signoff timing.*

### 2.5 SoC-to-Fabric End-to-End Integration

The `efpga_chiplet_top_tb` testbench was compiled and simulated
successfully using Icarus Verilog.

Verified path:

`riscv_soc_top` → `soc_fabric_adapter` → `multi_tile_fabric`

Results:
- Configuration transaction completed successfully.
- Tile 10 received configuration word `24'h345678`.
- Tiles 00, 01, and 11 remained unconfigured.
- RISC-V CPU did not enter trap state.
- End-to-end checks: 3 passed, 0 failed.

Evidence:
- `integration/efpga_chiplet_top_simulation.log`
- `integration/efpga_chiplet_top.vcd`

**SoC-to-Fabric integration waveform**

![SoC-to-Fabric configuration transaction waveform](images/soc_fabric_integration_waveform.png)

*The waveform shows the configuration request, adapter/fabric write,
target tile configuration, completion, error status, and CPU trap signal.*

This verifies the SoC-to-fabric configuration path. It does not
verify the separate authenticated secure-loader-to-fabric path.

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
- An authenticated stream containing 4096 payload words
  and 2 tag words (4098 words total).
- Version-check acceptance/replay handshake.

The interface FIFO and register slice use valid/ready handshakes.
The SoC-to-fabric path has a separate `soc_fabric_adapter` and has
passed its end-to-end simulation.

The authenticated secure-loader path is not yet connected to this
SoC configuration path. Its transfer protocol and handshake still
need to be defined.

The configurable tile accepts a 24-bit configuration word, while
the secure loader provides 32-bit words. The mapping for the
authenticated bitstream path remains to be defined.

## 4. Remaining Secure-Loader Integration Work

1. The generated FABulous fabric dependencies required by the
   authenticated secure-loader integration test are not currently
   available in the inspected workspace.
2. The authenticated bitstream format and its mapping to 24-bit
   tile configuration words still need to be confirmed.
3. The SoC-to-secure-loader transfer protocol and handshake
   semantics still need to be defined.
4. The separate authenticated secure-loader-to-fabric integration
   test remains pending. The SoC-to-fabric integration test has passed.

## 5. Next Milestones

1. Obtain or generate the FABulous dependencies needed by the
   authenticated secure-loader integration test.
2. Confirm the authenticated bitstream format with the team.
3. Define the SoC-to-secure-loader protocol and handshake.
4. Define the 32-bit stream to 24-bit tile configuration mapping.
5. Build and run the authenticated secure-loader integration testbench.
6. Run the available system-level regression.
7. Extend synthesis, timing, and physical-design analysis where tools
   and design dependencies are available.

## 6. Verification Scope and Limitations

PASS results in this report apply only to the specific tests listed.
The SoC-to-fabric path through `soc_fabric_adapter` and the 2x2 fabric
has passed its end-to-end simulation. This does not establish that the
separate authenticated secure-loader, version-check, chiplet transport,
SoC, and fabric path has been integrated and verified together.

The chiplet-interface branch was inspected and its simulations were
run using temporary copies. It has not been merged into this branch.
