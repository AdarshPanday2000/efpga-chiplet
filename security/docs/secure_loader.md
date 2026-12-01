# Secure Bitstream Loader

[Back to security overview](../README.md)

Authenticated configuration for a FABulous eFPGA fabric. The loader buffers the whole bitstream, computes a SipHash-2-4 tag with a 128-bit key, and releases data to the fabric only if the tag matches.

**Status:** passes RTL simulation. Not yet synthesized or tested on hardware.

## Verification waveform

![GTKWave view of the three test cases](../results/secure_loader_waveform.png)

| Case | Approx. time | Stimulus | Observed |
|---|---|---|---|
| 1 | 0 to 144 µs | One payload bit flipped (word 10, bit 3) | `reject` rises, no `cfg_strobe` |
| 2 | 144 to 288 µs | One tag bit flipped | `reject` rises, no `cfg_strobe` |
| 3 | 288 to 637 µs | Unmodified bitstream and tag | 4096 `cfg_strobe` pulses, then `done` |

`reject` looks like a thin pulse because the testbench resets the design before the next case. `state = 8` is the release state.

## How it works

```mermaid
flowchart LR
    H[Testbench / future host] -->|in_data, in_strobe| L[secure_loader]
    L -->|cfg_data, cfg_strobe| F[eFPGA_top, FABulous]
    L -->|busy, done, reject| H
```

1. Receive 4096 words (16 KB) into an internal buffer.
2. Receive the 64-bit tag as two words, upper half first.
3. Compute SipHash-2-4 over the buffered data.
4. If the tags match, write the buffer to the fabric. Otherwise reject.

In `secure_efpga_top`, the fabric's other configuration inputs are tied off (`Rx = 1`, `s_clk = 0`, `s_data = 0`), so configuration data comes from the loader.

## Files

| File | Purpose |
|---|---|
| [secure_loader.v](../rtl/secure_loader.v) | Buffer, SipHash engine and control state machine |
| [secure_efpga_top.v](../rtl/secure_efpga_top.v) | Connects the loader to `eFPGA_top` |
| [secure_loader_tb.v](../../tb/secure_loader_tb.v) | Self-checking testbench |
| [gen_tag.py](../scripts/gen_tag.py) | Reference SipHash-2-4 in Python; creates `tag.hex` |
| [run_loader.sh](../scripts/run_loader.sh) | Self-test, tag generation, compile and simulation |
| [waves.tcl](../scripts/waves.tcl) | Adds the main signals in GTKWave |

## Interface of `secure_loader`

| Port | Direction | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | Clock |
| `resetn` | in | 1 | Synchronous reset, active low |
| `in_strobe` | in | 1 | `in_data` is valid this cycle |
| `in_data` | in | 32 | Bitstream word or tag word |
| `cfg_data` | out | 32 | Verified word sent to the fabric |
| `cfg_strobe` | out | 1 | One-cycle write pulse |
| `busy` | out | 1 | Verifying or releasing |
| `done` | out | 1 | All words released; held until reset |
| `reject` | out | 1 | Tag mismatch; held until reset |

| Parameter | Default | Description |
|---|---|---|
| `WORDS` | 4096 | Bitstream length in 32-bit words; must be even, at most 32768 |
| `KEY` | `0x0f0e...0100` | 128-bit demo key |

There is no `ready` signal. Words sent while `busy`, `done` or `reject` is high are ignored.

## State machine

```mermaid
stateDiagram-v2
    [*] --> S_RX
    S_RX --> S_TAG: all words received
    S_TAG --> S_LOAD: two tag words received
    S_LOAD --> S_R1
    S_R1 --> S_R2
    S_R2 --> S_LOAD: more blocks
    S_R2 --> S_FIN: last block
    S_FIN --> S_F
    S_F --> S_CMP: 4 rounds done
    S_CMP --> S_REL: tag matches
    S_CMP --> S_REJ: mismatch
    S_REL --> S_DONE: all words released
```

| Value | State | Action |
|---|---|---|
| 0 | `S_RX` | Store incoming words |
| 1 | `S_TAG` | Store the tag and initialise `v0` to `v3` from the key |
| 2 | `S_LOAD` | XOR the 64-bit message block into `v3` |
| 3 | `S_R1` | First compression round |
| 4 | `S_R2` | Second round, then XOR the block into `v0` |
| 5 | `S_FIN` | XOR `0xff` into `v2` |
| 6 | `S_F` | Four finalisation rounds |
| 7 | `S_CMP` | Compare the computed and received tags |
| 8 | `S_REL` | Write verified words to the fabric |
| 9 | `S_DONE` | Success |
| 10 | `S_REJ` | Failure |

## SipHash details

- Variant: SipHash-2-4 (2 rounds per block, 4 final rounds), 64-bit tag.
- Each 64-bit block is two buffered words, byte-swapped to little-endian order.
- A 16 KB message gives 2048 data blocks plus one length block.

## Cycle count (4096 words)

Derived from the state machine. Time assumes the testbench's 100 MHz clock, which is not a synthesis result.

| Phase | Cycles | Time |
|---|---|---|
| Receive, at the testbench rate of one word per 2 cycles | 8196 | 82 µs |
| Verify | 6153 | 61.5 µs |
| Release, 5 cycles per word | 20480 | 204.8 µs |

## Running the simulation

**Tools:** Ubuntu or WSL, Python 3, Icarus Verilog, GTKWave and FABulous. See [docs/SETUP.md](../../docs/SETUP.md).

`run_loader.sh` looks for the FABulous demo in `~/efpga-chiplet/fabric/demo` (set `DEMO` to use another path). These files must already be built there:

- `Test/build/sequential_16bit_en.hex`
- `Test/build/fabric_files/*.v`
- `user_design/sequential_16bit_en.v`

From the repository root:

```bash
./security/scripts/run_loader.sh
gtkwave -S security/scripts/waves.tcl security/build/secure.vcd
```

The script leaves out the `latchmap` file, which needs a GF180 cell library and is not used in this RTL simulation.

Expected result:

```
selftest OK
PASS: tampered payload rejected, 0 words reached fabric
PASS: bad tag rejected, 0 words reached fabric
PASS: authentic bitstream accepted, 4096 words loaded
ALL TESTS PASSED
```

## What is verified

- The Python model matches the SipHash-2-4 test vector `0xa129ca6149be45e5`.
- The RTL accepts the tag produced by the Python model.
- Both tampered cases are rejected with no write to the fabric.
- After loading, `I_top` and `T_top` match the reference design `sequential_16bit_en` for 100 cycles.

## Limitations

- **Demo key:** the key is public in this repository. It must not be used for real security.
- **No encryption:** the bitstream can still be read.
- **No replay protection:** an older, correctly tagged bitstream is accepted.
- **Fixed length:** exactly `WORDS` words, with no header or version field.
- **Reset needed:** `resetn` must be applied before another load.
- **Buffer cost:** the 16 KB buffer is read two words at a time without a clock. Synthesis is likely to build it from flip-flops, so it should be reworked for SRAM.
- **Not evaluated:** timing, area, side-channel and fault attacks.

## Planned work

1. Connect [version_check](version_check.md) and cover the version with the tag.
2. Key storage outside the source code.
3. Synchronous SRAM buffer, then synthesis for area and timing.
4. RISC-V host interface and chiplet link.

## Credits

The eFPGA fabric and reference design come from the open-source FABulous project. SipHash was designed by Jean-Philippe Aumasson and Daniel J. Bernstein.

## Replay protection (version check)

### Input format
The loader receives words in this order:

    [version] [0] [4096 bitstream words] [tag high] [tag low]

The tag is a SipHash-2-4 MAC over the first 4098 words (version, zero word and bitstream), so the version number cannot be changed without invalidating the tag.

### Order of checks
1. Tag check: the received tag is compared with the locally computed one. A mismatch ends in `reject_tag`.
2. Version check: the version must be newer than the last accepted one. Otherwise the result is `reject_replay`.
3. Only if both pass are the bitstream words released to the fabric, and then `done` goes high.

No word reaches the fabric before both checks pass.

### New ports
| Port | Direction | Meaning |
|------|-----------|---------|
| `por_n` | input | Power-on reset. Only this clears the stored version. `resetn` does not. |
| `reject_tag` | output | The tag did not match. |
| `reject_replay` | output | The tag matched, but the version was the same or older. |

### Verification
Tests in `tb/secure_loader_tb.v`: altered version, flipped payload bit, flipped tag bit, authentic v1, replay of v1, authentic v2 upgrade, and older v1 after v2. Results: `security/results/secure_loader_sim.txt`. Waveform: `security/results/replay_waveform.png`.

## Status output

`status[2:0]` gives one code for the security state. It stays at OK or a failure code until `resetn`.

| Code | Name | Meaning |
|------|------|---------|
| 0 | IDLE | Waiting, nothing received |
| 1 | BUSY | Receiving, checking or loading |
| 2 | OK | Bitstream accepted and loaded |
| 3 | TAG FAIL | Authentication failed |
| 4 | REPLAY FAIL | Tag valid, version same or older |

Mapping to the SoC status register (`efpga_control_regs`): `done` drives `cfg_done`, `reject` drives `cfg_error`. The input side matches `cfg_valid` and `cfg_data` directly: one valid pulse per 32-bit word.
