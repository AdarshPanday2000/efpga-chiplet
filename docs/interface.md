# Chiplet Interface

## 1. Overview
TODO: ek-do line mein batao ye interface kya jodta hai (eFPGA <-> chiplet).

## 2. Sync FIFO
| Signal | Dir | Width | Description |
|--------|-----|-------|-------------|
| clk    | in  | 1     | TODO |
| rst_n  | in  | 1     | TODO |
| wr_en  | in  | 1     | TODO |
| din    | in  | TODO  | TODO |
| rd_en  | in  | 1     | TODO |
| dout   | out | TODO  | TODO |
| full   | out | 1     | TODO |
| empty  | out | 1     | TODO |

Depth: TODO
Waveform: `docs/interface_logs/sync_fifo_wave_full.png`
Sim log: `docs/interface_logs/sync_fifo_sim.txt`

## 3. Valid/Ready (VR) Slice
| Signal | Dir | Width | Description |
|--------|-----|-------|-------------|
| valid  | TODO | 1    | TODO |
| ready  | TODO | 1    | TODO |
| data   | TODO | TODO | TODO |

Sim log: `docs/interface_logs/vr_slice_sim.txt`

## 4. Timing / Handshake Rules
TODO

## 5. Open Items
TODO
