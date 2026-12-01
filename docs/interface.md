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
Parameters: `DEPTH_LOG2` = 3, `PKT_WORDS` = 4100 (loader `WORDS` 4098 + 2 tag words).

| Signal | Dir | Width | Connects to |
|--------|-----|-------|-------------|
| clk, resetn | in | 1 | SoC `clk`, `resetn` (active-low, also to `secure_efpga_top.resetn`) |
| cfg_valid | in | 1 | `efpga_control_regs.cfg_valid` (1-cycle pulse per data write) |
| cfg_data | in | 32 | `efpga_control_regs.cfg_data` |
| cfg_start | in | 1 | `efpga_control_regs.cfg_start` (unused, see below) |
| cfg_done | out | 1 | `efpga_control_regs.cfg_done` (= loader `done`) |
| cfg_error | out | 1 | `efpga_control_regs.cfg_error` |
| in_strobe | out | 1 | `secure_efpga_top.in_strobe` |
| in_data | out | 32 | `secure_efpga_top.in_data` |
| sec_busy, sec_done, sec_reject, sec_reject_tag, sec_reject_replay | in | 1 | `secure_efpga_top` status outputs (`sec_busy` unused) |

`por_n` of `secure_efpga_top` is not driven by the adapter (power-on reset, wired at top level).

Behaviour (based on `secure_loader.v`):
- The loader accepts every `in_strobe` in its receive and tag states (no backpressure) and ignores strobes in all later states. Its `busy` is high during the tag state, so the adapter must not gate on `busy`.
- The adapter passes each SoC data write through a `sync_fifo` to `in_strobe` and counts words. After `PKT_WORDS` words further words are blocked and set `cfg_error`.
- `cfg_done` follows the loader `done`. `cfg_error` is the loader reject flags (`reject`, `reject_tag`, `reject_replay`) OR a latched adapter error (extra words, FIFO overflow). `done` and the reject flags are levels held by the loader until `resetn`.
- The SoC side has no ready signal. Firmware writes the 4100 words to the data register, then polls the status register. `cfg_start` is not used.
- Latency: 1 cycle from SoC write to `in_strobe`.

Verification: PASS against a behavioural loader model (`tb/sec_mock.v`) built from the `secure_loader.v` behaviour above: normal packet (slow and back-to-back writes), extra words blocked and flagged, reject, reset and a new packet after reset.

Integration test (`tb/chiplet_integration_tb.v`, log `docs/interface_logs/chiplet_integration_sim.txt`): PASS with the real `secure_efpga_top` (`secure_loader`, `version_check`, FABulous fabric). One SoC word per clock, 4100 words per packet. Tampered payload gives `cfg_error` and nothing reaches the fabric, authentic v1 is accepted (4096 words to the fabric, output matches the reference design), replay of v1 is rejected, authentic v2 upgrade is accepted. It needs the FABulous demo build (`fabric/demo`, not tracked in git) and tags from `security/scripts/gen_tag.py`.

Open items for this block:
- Clock: decided by Member 5 (integration). The SoC `clk` and `secure_efpga_top.CLK` use the same clock source and frequency, so the adapter, `sync_fifo`, `secure_loader` and the eFPGA interface are in one clock domain. The single-clock `sync_fifo` is kept and no asynchronous FIFO is needed. Full clock connectivity will be verified during system integration.
- Reset: one common active-low `resetn` drives the operational logic, and `por_n` stays separate for the version-check power-on reset (it must not be tied to `resetn`, otherwise replay protection is cleared on every reset). `secure_loader` has a synchronous reset, so the clock must run while `resetn` is asserted. `sync_fifo` and `vr_slice` have an asynchronous reset. Reset connectivity will be verified during system integration.
- Reload: a second bitstream is loaded by a full `resetn` (as in `tb/secure_loader_tb.v`), which also resets the fabric. This is the tested path. Do not reset in the middle of a load. A loader-only reset (using `cfg_start`) is planned on the security side and does not exist yet. When it is added, the adapter must also clear `sent` and `err_q` on `cfg_start`, otherwise the next packet is blocked or flagged as an error. Today `cfg_start` is unused.
- `rd_ready` is tied high, so the FIFO level never exceeds 1 and overflow cannot happen with one clock.
- The adapter port names and widths (`cfg_start`, `cfg_valid`, `cfg_data`, `cfg_done`, `cfg_error`) match `soc/rtl/efpga_control_regs.v`. Firmware writes each word to the data register (offset 0x4, one `cfg_valid` pulse per write), there is no separate start step, and status is read at offset 0x8 (bit 0 = done, bit 1 = error). Combined test `tb/soc_adapter_loader_tb.v` (log `docs/interface_logs/soc_adapter_loader_sim.txt`) drives `efpga_control_regs` with CPU-style bus writes (one word per store, 2 idle cycles between stores) through the adapter into the real `secure_efpga_top` and polls the status register: tampered payload gives status error, authentic v1 gives done with 4096 strobes and the fabric matches the reference design, replay of v1 gives error, authentic v2 is accepted. PASS. This is a register-level model of the CPU; the PicoRV32 core and firmware are not part of this test.
