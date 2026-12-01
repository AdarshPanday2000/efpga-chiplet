# Physical Design and Technology Mapping Report

## 1. Project scope

This report documents the synthesis and SKY130 standard-cell technology
mapping of the LUT4 and LUT4 Tile modules in the eFPGA prototype.

The scope is limited to the available LUT4 RTL and LUT4 Tile RTL.
It does not represent a complete RISC-V SoC, a complete eFPGA fabric,
or a fabricated chiplet.

## 2. Design under test

The design contains:

- LUT4: a 4-input lookup table with 16 configuration bits.
- LUT4 Tile: a LUT4 instance with a 16-bit configuration memory.
- Configuration interface: clock, synchronous reset, write enable,
  and 16-bit configuration data.

The configuration memory is updated on the rising clock edge.
When reset is asserted, the configuration memory is synchronously cleared.

## 3. Functional verification

Simulation was performed using Icarus Verilog.

| Module | Tests | Passed | Failed | Result |
|---|---:|---:|---:|---|
| LUT4 | 64 | 64 | 0 | PASS |
| LUT4 Tile | 64 | 64 | 0 | PASS |

The LUT4 testbench exercised AND, OR, XOR, and NAND functions.

Waveform files:
- `results/lut4_waveform.vcd`
- `results/lut4_tile_waveform.vcd`

Waveforms can be inspected using GTKWave.

### Functional simulation waveforms

**LUT4 exhaustive functional test**

![LUT4 functional verification waveform](../../docs/member5/images/lut4_functional_waveform.png)

*Input combinations and configuration data are compared against the
expected output and DUT output during the 64 functional checks.*

**LUT4 Tile configuration and functional test**

![LUT4 Tile configuration waveform](../../docs/member5/images/lut4_tile_waveform.png)

*The waveform shows clock, reset, configuration write enable,
configuration data, LUT input, and LUT output.*

## 4. Generic synthesis

Generic synthesis was performed using Yosys 0.52.

| Design | Generic cell composition | Cell count |
|---|---|---:|
| LUT4 | Multiplexer cells | 15 |
| LUT4 Tile hierarchy | 16 sequential-enable/reset cells + LUT4 instance (15 mux cells) | 31 |

These are generic synthesis statistics, not physical transistor counts.

Logs and netlists:
- `results/lut4_synthesis.log`
- `results/lut4_generic_synth.v`
- `results/lut4_tile_synthesis.log`
- `results/lut4_tile_generic_synth.v`

## 5. SKY130 technology mapping

Technology mapping used the SKY130A PDK and the following Liberty file:

`sky130_fd_sc_hdll__tt_025C_1v80.lib`

Library corner:
- Process: Typical (TT)
- Temperature: 25 °C
- Supply voltage: 1.8 V
- Library variant: SKY130 HDLL

Yosys successfully imported 324 cell types from the Liberty library.

### 5.1 Standalone LUT4

| Metric | Result |
|---|---:|
| Mapped standard cells | 17 |
| Liberty-based cell area | 152.6464 µm² |

### 5.2 LUT4 Tile hierarchy

The final mapped hierarchy contains:

| Module | Mapped cells | Liberty-based area |
|---|---:|---:|
| LUT4 child module (in tile mapping run) | 19 | 153.8976 µm² |
| LUT4 Tile top module | 49 | 680.6528 µm² |
| Complete hierarchy | 67 | 834.5504 µm² |

The complete hierarchy total includes the LUT4 child module and
the LUT4 Tile top module, with the child-module instance counted once.

**SKY130 mapped-area comparison**

![SKY130 mapped area comparison](images/sky130_mapped_area.png)

*Unconstrained Liberty-based mapped cell-area totals for the standalone
LUT4 and complete LUT4 Tile hierarchy.*

The 16 configuration-memory flip-flops were mapped to:

`sky130_fd_sc_hdll__dfrtp_1`

The Liberty area attribute for this flip-flop is 26.2752 µm².

### 5.3 Reset and write-enable mapping check

The original RTL uses a synchronous reset and a write enable.

Inspection of the mapped netlist confirmed:
- The write-enable mux selects either new configuration data or
  the previous configuration bit.
- The reset logic forces the flip-flop data input to zero.
- The flip-flop asynchronous reset pin (`RESET_B`) is tied inactive
  at logic high.

Thus, the synchronous reset is implemented in the combinational
data path before the flip-flop, consistent with the RTL behavior.

### 5.4 Mapped netlist verification

The mapped LUT4 Tile netlist was checked for generic Yosys cell names.
No generic `$_...` cells or unmapped-cell markers were found.

The mapped netlist contains SKY130 HDLL standard-cell instances.

### 5.5 Constrained ABC timing estimates

Additional technology-mapping runs were performed using ABC input-driver
and output-load constraints:

- Input driver: `sky130_fd_sc_hdll__buf_1`
- Output load: 10 (ABC constraint setting)
- Wire-load model: none

| Design / path | Start point | End point | ABC delay |
|---|---|---|---:|
| Standalone LUT4 data path | `in[2]` | `out` | 899.28 ps |
| LUT4 Tile LUT data path | `in[2]` | `out` | 869.87 ps |
| LUT4 Tile configuration/control path | `cfg_we` | Internal mux output | 642.32 ps |

Constrained mapping area results:

| Design | Mapped cells / gates | Liberty-based area |
|---|---:|---:|
| Standalone LUT4 ABC mapping | 18 gates | 183.9264 µm² |
| LUT4 Tile complete hierarchy | 71 cells | 933.3952 µm² |

The LUT4 Tile control-path result ends at an internal mux signal.
It is not a complete register-to-output timing measurement. The ABC
delay values are pre-layout mapping estimates under the stated
constraints. They are not static timing analysis (STA), routed timing,
or signoff timing results.

**ABC estimated path-delay comparison**

![ABC estimated combinational path delays](images/abc_estimated_timing.png)

*Pre-layout ABC delay estimates. The configuration/control path ends
at an internal mux output and is not a full register-to-register STA result.*

The constrained mapping runs select a different cell implementation
from the original unconstrained mapping. Therefore, their area values
are reported separately and do not replace the original baseline.

Reproducibility files:
- `results/lut4_sky130_constrained_timing.log`
- `results/lut4_sky130_timing.constr`
- `results/lut4_tile_sky130_constrained_timing.log`
- `results/lut4_tile_sky130_timing.constr`

## 6. Results interpretation

The mapped cell area is calculated from the standard-cell area
attributes in the selected Liberty library.

The reported 834.5504 µm² is a synthesis-level mapped cell-area
estimate for the complete LUT4 Tile hierarchy.

It is not:
- Placed core area.
- Die area.
- Routed layout area.
- A complete chiplet area estimate.

Placement, routing, clock-tree synthesis, parasitic extraction,
and signoff analysis were not performed.

## 7. Physical-design tool limitations

The following tools were checked but were not available in the
working environment:

- OpenROAD
- OpenLane
- LibreLane

Therefore, this work does not claim:
- Placement and routing completion.
- Routed timing or signal integrity.
- Post-route area.
- Static timing analysis (STA).
- Power characterization.

No physical power values, post-layout timing values, or signoff STA results are claimed. The ABC estimates in Section 5.5 are pre-layout technology-mapping estimates only.

## 8. Tools and environment

| Tool / resource | Version or configuration |
|---|---|
| Icarus Verilog | 12.0 |
| GTKWave | Installed |
| Yosys | 0.52 |
| PDK | SKY130A |
| Standard-cell library | SKY130 HDLL |
| Liberty corner | TT, 25 °C, 1.8 V |

## 9. Reproducibility files

The `results/` directory contains:

- Generic synthesis netlists and logs.
- SKY130 mapped netlists and logs.
- SKY130 Liberty import check log.
- Constrained ABC timing logs and their driver/load constraint files.

Important files:

- `results/lut4_sky130_mapped.v`
- `results/lut4_sky130_mapping.log`
- `results/lut4_tile_sky130_mapped.v`
- `results/lut4_tile_sky130_mapping.log`
- `results/sky130_hdll_lib_check.log`

## 10. Conclusion

The LUT4 and LUT4 Tile passed their functional simulation tests.
Both designs were synthesized using Yosys, and the LUT4 Tile was
mapped to SKY130 HDLL standard cells.

The complete LUT4 Tile hierarchy contains 67 mapped standard cells
with a Liberty-based cell-area estimate of 834.5504 µm².

These results establish functional verification and technology-mapped
synthesis for the available LUT4 prototype. Full physical implementation
and signoff remain future work.
