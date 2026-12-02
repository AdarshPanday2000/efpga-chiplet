# Member 5 — System Integration, Verification and Physical Design

## 1. Responsibility

System integration, interface validation, system-level verification,
synthesis/resource analysis, and physical-design evaluation.

## 2. Verified Work

### 2.1 RISC-V SoC Verification

- RISC-V SoC simulation: PASS.
- Configuration start and data signals observed.
- Memory testbench: 5 checks passed.
- Control-register testbench: 6 checks passed.
- No CPU trap observed in the tested firmware flow.
- Non-fatal warning: firmware HEX contains fewer words than the
  allocated 1024-word memory range.

### 2.2 SoC-to-Fabric Integration

The `efpga_chiplet_top_tb` testbench verified:

`riscv_soc_top` -> `soc_fabric_adapter` -> `multi_tile_fabric`

Results:
- Configuration transaction completed.
- Tile 10 received `24'h345678`.
- Tiles 00, 01, and 11 remained unconfigured.
- CPU did not enter trap state.
- 3 checks passed, 0 failed.

Evidence:
- `integration/efpga_chiplet_top_simulation.log`
- `integration/efpga_chiplet_top.vcd`
- `images/soc_fabric_integration_waveform.png`

### 2.3 RISC-V to Secure eFPGA End-to-End Verification

Fresh Icarus Verilog simulation of
`tb/riscv_secure_efpga_top_tb.v`.

Verified path:

`PicoRV32 -> SoC configuration -> secure loader -> eFPGA fabric`

Results:
- CPU completed secure configuration.
- All four tile configuration memories matched expected values.
- T00 = `e4aaaa`
- T01 = `e45555`
- T10 = `e4aaaa`
- T11 = `e46666`
- CPU trap = 0.
- `cfg_done` = 1.
- `cfg_error` = 0.
- Simulation reported `ALL TESTS PASSED`.
- Completion reported at 140 CPU cycles.

A non-fatal `$readmemh` warning reported that the firmware
HEX contains fewer words than the allocated memory range.

Evidence:
- `integration/riscv_secure_efpga_simulation.log`

### 2.4 Secure Fabric Authentication and Replay Verification

Fresh simulation of `tb/secure_fabric_integration_tb.v`.

Generated packet fixtures using:
- `security/scripts/gen_tile_packet.py`
- `security/scripts/gen_tag.py`

The SipHash implementation self-test passed.

Verified:
1. Authenticated version 1 accepted; exactly four tile writes.
2. Replay of version 1 rejected; no fabric writes.
3. Authenticated malformed version 2 rejected; no fabric writes.
4. Valid version 2 accepted after malformed-packet cancellation.
5. All four tile configuration memories matched expected values
   after each applicable stage.

Result: `SECURE FABRIC INTEGRATION: ALL TESTS PASSED`.

Evidence:
- `integration/secure_fabric_integration_simulation.log`

### 2.5 Chiplet Interface Verification

The interface RTL includes the chiplet adapter, FIFO, and
valid/ready slice.

Freshly rerun interface regression using Icarus Verilog:

- FIFO configuration: 32-bit data, 8 entries.
- `sync_fifo`: ALL SYNC FIFO TESTS PASSED.
  - Reset, full condition, FIFO ordering, simultaneous read/write,
    drain, and clear verified.
- `vr_slice`: PASS — 231 transfers completed with no data loss.
- `chiplet_adapter`: PASS — 80 words received successfully.
  - Slow writes and burst writes with backpressure verified.
  - Extra words flagged; only the expected 16 words delivered.
  - Receiver rejection reported correctly.
  - Restart without global reset verified.
- `soc_fabric_adapter`: PASS — all 6 checks passed.
  - Configuration accepted for destination tiles 0, 1, 2, and 3.
  - Reserved-bit violations rejected.
  - Data without `cfg_start` rejected.

Evidence:
- `integration/sync_fifo_regression.log`
- `integration/vr_slice_regression.log`
- `integration/chiplet_adapter_regression.log`
- `integration/soc_fabric_adapter_regression.log`

The SoC fabric adapter test was compiled independently with
`soc_fabric_adapter.v`. The chiplet adapter test was compiled with
both `sync_fifo.v` and `chiplet_adapter.v`.

### 2.6 Physical Design

SKY130 HDLL mapped synthesis and constrained ABC timing analysis
are documented separately under `fabric/physical_design/`.

![SKY130 mapped area comparison](../../fabric/physical_design/images/sky130_mapped_area.png)

![ABC estimated combinational path delays](../../fabric/physical_design/images/abc_estimated_timing.png)

Mapped area is a synthesis-level estimate. ABC delay is a
pre-layout estimate, not routed or signoff timing.

Placement, routing, clock-tree synthesis, and signoff timing
are not claimed.

## 3. Combined Register-Level Test Limitation

`tb/soc_adapter_loader_tb.v` provides a combined register-block,
adapter, secure-loader, and fabric test.

A fresh independent rerun is currently blocked because the
referenced `sequential_16bit_en` module is not present in the
checked-out Verilog sources. The historical log under
`docs/interface_logs/` is not presented as a fresh run.

The PicoRV32-based end-to-end secure configuration test described
in Section 2.3 was compiled and run successfully independently.

## 4. Verification Scope and Limitations

The fresh tests establish the behavior exercised by their
respective testbenches. They do not establish:
- Full hardware-board validation or silicon operation.
- Physical placement, routing, or signoff timing closure.
- Exhaustive coverage of all possible bitstreams and configurations.
- A fresh passing run of the separate register-level combined test
  whose generated reference-fabric dependency is unavailable.

The firmware HEX short-file warning remains non-fatal and should
be resolved or explicitly accounted for in a future cleanup.
