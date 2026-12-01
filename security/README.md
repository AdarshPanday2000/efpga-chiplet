# Security

Protects eFPGA configuration: only genuine bitstreams should reach the fabric.

## Module status

| Module | Function | Status | Documentation |
|---|---|---|---|
| `secure_loader` | Verifies a SipHash-2-4 tag before configuring the fabric | Passes RTL simulation | [Secure loader](docs/secure_loader.md) |
| `version_check` | Rejects same or older bitstream versions (replay) | Passes standalone simulation; not yet connected | [Version check](docs/version_check.md) |

## Architecture

Solid lines exist today. Dashed lines are planned.

```mermaid
flowchart LR
    H[Host / testbench] -->|bitstream and tag| L[secure_loader]
    L -->|verified words| F[eFPGA fabric]
    L -.->|version, after tag match| V[version_check]
    V -.->|accept or replay| L
```

The system does **not** block replayed bitstreams until `version_check` is connected and the version is covered by the tag.

## Folder structure

```
security/
├── README.md          this overview
├── rtl/               synthesizable Verilog
├── scripts/           simulation, tag generation and waveform scripts
├── docs/              module documentation and block diagrams
└── results/           waveforms and simulation logs
tb/
├── secure_loader_tb.v
└── version_check_tb.v
```

Simulation outputs are written to `security/build/`, which Git ignores.

## Quick start

From the repository root:

```bash
./security/scripts/run_version_check.sh    # needs Icarus Verilog only
./security/scripts/run_loader.sh           # also needs the built FABulous demo
```

Each script saves its log in `security/results/`.

## Known limitations

- The key is a public demo key and is not secure.
- The bitstream is not encrypted.
- Nothing has been synthesized or tested on hardware.
