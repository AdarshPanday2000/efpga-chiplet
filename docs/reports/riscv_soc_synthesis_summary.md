# RISC-V SoC Generic Synthesis Summary

## Tool
- Tool: Yosys
- Version: 0.52
- Top module: riscv_soc_top
- Flow: Generic RTL synthesis
- Technology mapping: Not performed

## Hierarchical Generic Cell Statistics

| Module | Generic Cells |
|---|---:|
| soc_memory | 11518 |
| picorv32 | 685 |
| efpga_control_regs | 20 |
| riscv_soc_top | 13 |
| Complete hierarchy | 12233 |

Note: Top-level module count includes instantiated submodules.
Do not add it again to the complete hierarchy count.

## Memory Observation
The 1024 x 32-bit memory is represented using 4096
generic DFFE cells in the reported memory module.

## Limitations
- These are generic synthesis statistics.
- They are not standard-cell area or physical area.
- No technology mapping has been performed.
- No placement, routing or post-layout timing analysis
  has been performed.
- Dedicated SRAM macro inference has not been demonstrated.

## Verification Reference
See:
- docs/verification/riscv_soc/
- soc/results/
