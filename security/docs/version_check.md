# Version Check (Replay Protection)

[Back to security overview](../README.md)

Accepts a bitstream version only if it is **strictly newer** than the last accepted one.

**Status:** passes standalone RTL simulation. Not yet connected to `secure_loader`.

## Block diagram

![Block diagram of version_check](images/version_check_block.svg)

A comparator checks the new version against the stored one. If it is newer while `check` is high, `accept` pulses and the register loads the new value. Otherwise `replay` pulses and the stored value is kept.

## Interface

| Port | Direction | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | Clock |
| `por_n` | in | 1 | Power-on reset, active low, synchronous |
| `check` | in | 1 | One-cycle request to check `version` |
| `version` | in | 32 | Version of the new bitstream |
| `accept` | out | 1 | One-cycle pulse: version is newer |
| `replay` | out | 1 | One-cycle pulse: version is same or older |

## Behaviour

| Condition at the rising clock edge | `accept` | `replay` | `last_version` |
|---|---|---|---|
| `por_n = 0` | 0 | 0 | cleared to 0 |
| `check = 0` | 0 | 0 | unchanged |
| `check = 1`, `version > last_version` | 1 | 0 | loads `version` |
| `check = 1`, `version <= last_version` | 0 | 1 | unchanged |

`por_n` is separate from the loader's `resetn`, so that resetting the loader does not erase the stored version.

## Verification

![GTKWave view of version_check](../results/version_check_waveform.png)

| Time | Version | Expected and observed | Stored after |
|---|---|---|---|
| 45 ns | 1 | `accept` | 1 |
| 75 ns | 2 | `accept` | 2 |
| 105 ns | 2 | `replay` | 2 |
| 135 ns | 1 | `replay` | 2 |
| 165 ns | 5 | `accept` | 5 |

The testbench also checks that both outputs return to 0 after one cycle.

## Run

From the repository root:

```bash
./security/scripts/run_version_check.sh
gtkwave -S security/scripts/version_waves.tcl security/build/vc.vcd
```

Source: [version_check.v](../rtl/version_check.v). Testbench: [version_check_tb.v](../../tb/version_check_tb.v).

## Limitations

- The stored version is lost at power-off; real hardware needs non-volatile storage.
- Version 0 is always rejected after reset.
- After `0xFFFFFFFF` is accepted, every later version is rejected.
- If `check` stays high for a second cycle with the same version, that cycle reports `replay`.
- Not yet tested: version 0, the maximum value, a held `check`, and reset during operation.

## Integration plan

1. Send the version with the bitstream.
2. Include it in the SipHash tag.
3. Pulse `check` only after the tag matches.
4. Release data to the fabric only on `accept`.
5. Handle load failures, so a version is not used up by an incomplete load.
