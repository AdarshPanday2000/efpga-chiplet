# Chiplet Interface

## 1. Overview
Do valid/ready streaming blocks, both with 32-bit data and an active-low reset `rst_n`:
a synchronous FIFO (`sync_fifo`) and a one-stage valid/ready register slice (`vr_slice`).
RTL: `interface/sync_fifo.v`, `interface/vr_slice.v`. Testbenches: `tb/sync_fifo_tb.v`, `tb/vr_slice_tb.v`.

## 2. Handshake rule (both blocks)
A transfer happens on a rising `clk` edge when `valid` and `ready` are both high.
Data is ordered and must not be lost or duplicated.
Reset (`rst_n`) is active-low and asserts asynchronously in both blocks.
Recommended: release reset synchronously to `clk`.

## 3. sync_fifo
Parameters: `W` = 32 (data width), `DEPTH_LOG2` = 3 (depth = 2^3 = 8 entries).

| Signal   | Dir | Width | Description |
|----------|-----|-------|-------------|
| clk      | in  | 1     | Clock |
| rst_n    | in  | 1     | Active-low reset, FIFO empty after reset |
| wr_valid | in  | 1     | Write side has data |
| wr_ready | out | 1     | FIFO can accept data |
| wr_data  | in  | W     | Write data |
| rd_valid | out | 1     | FIFO has data |
| rd_ready | in  | 1     | Reader accepts data |
| rd_data  | out | W     | Read data |
| level    | out | 4     | Number of entries stored (0 to 8) |

Verification: random stalls on both sides, 291 transfers, order preserved, `level` never above 8,
`rd_valid` = 0 and `level` = 0 after reset. Result: PASS.
Waveform: `docs/interface_logs/sync_fifo_wave_full.png`
Sim log: `docs/interface_logs/sync_fifo_sim.txt`

## 4. vr_slice
Parameter: `W` = 32.

| Signal    | Dir | Width | Description |
|-----------|-----|-------|-------------|
| clk       | in  | 1     | Clock |
| rst_n     | in  | 1     | Active-low reset |
| in_valid  | in  | 1     | Upstream has data |
| in_ready  | out | 1     | Slice can accept data |
| in_data   | in  | W     | Input data |
| out_valid | out | 1     | Slice has data |
| out_ready | in  | 1     | Downstream accepts data |
| out_data  | out | W     | Output data |

Verification: random stalls on both sides, 231 transfers, in order, no loss. Result: PASS.
Sim log: `docs/interface_logs/vr_slice_sim.txt`

## 5. Implementation notes

### sync_fifo
- Asynchronous active-low reset; FIFO is empty after reset.
- `wr_ready` = (level != DEPTH), `rd_valid` = (level != 0).
- Read is combinational (`rd_data` = memory at read pointer). `rd_data` stays stable while `rd_valid` = 1 and `rd_ready` = 0, because the read pointer only moves on a pop.
- A written entry shows up on the read side (`rd_valid`) one cycle after the write.
- When full, a write is not accepted even if a read happens in the same cycle.

### vr_slice
- Asynchronous active-low reset on `out_valid`. `out_data` is not reset and is only meaningful while `out_valid` = 1.
- Latency 1 cycle, full throughput (1 transfer per cycle when `out_ready` = 1).
- Holds `out_data` and `out_valid` under backpressure.
- `in_ready` = !out_valid || out_ready, so `in_ready` depends combinationally on `out_ready`. Cascading many slices builds a long combinational ready path; check timing at the chiplet boundary.

## 6. Open Items
- Testbenches do not check data stability under backpressure, nor reset in the middle of traffic.
- Clock period of 10 ns in the testbenches is for simulation only, not a timing target.

## 7. chiplet_adapter
RTL: `interface/chiplet_adapter.v`. Testbench: `tb/chiplet_adapter_tb.v` (with `tb/sec_mock.v`). Sim log: `docs/interface_logs/chiplet_adapter_sim.txt`.
Connects `efpga_control_regs` (SoC) to `secure_efpga_top` (security + eFPGA). The loader drives the fabric configuration port inside `secure_efpga_top`, so the adapter has no fabric-side signals.

| Signal | Dir | Width | Connects to |
|--------|-----|-------|-------------|
| clk, resetn | in | 1 | SoC `clk`, `resetn` (active-low, also to `secure_efpga_top.resetn`) |
| cfg_start | in | 1 | `efpga_control_regs.cfg_start` (1-cycle pulse) |
| cfg_valid | in | 1 | `efpga_control_regs.cfg_valid` (1-cycle pulse per data write) |
| cfg_data | in | 32 | `efpga_control_regs.cfg_data` |
| cfg_done | out | 1 | `efpga_control_regs.cfg_done` (sticky) |
| cfg_error | out | 1 | `efpga_control_regs.cfg_error` (sticky) |
| in_strobe | out | 1 | `secure_efpga_top.in_strobe` |
| in_data | out | 32 | `secure_efpga_top.in_data` |
| sec_busy, sec_done, sec_reject, sec_reject_tag, sec_reject_replay | in | 1 | `secure_efpga_top` status outputs |

`por_n` of `secure_efpga_top` is not driven by the adapter (power-on reset, wired at top level).

Behaviour:
- SoC words go into a `sync_fifo` (depth 8) and are passed to the loader only while `sec_busy` = 0.
- `cfg_done` is set by `sec_done`. `cfg_error` is set by any reject flag or by FIFO overflow. Both are sticky and cleared by `cfg_start` or reset.
- The SoC side has no ready signal. Firmware must write `cfg_start`, then the data words, then poll the status register. If more than 8 words are written while the loader is busy, `cfg_error` is set and the extra words are lost.
- Latency: 1 cycle from SoC write to `in_strobe` when the loader is not busy.

Verification: PASS against a behavioural loader model (`tb/sec_mock.v`): normal packet, words queued while busy, overflow, reject, reset. Not yet tested with the real `secure_loader`.
