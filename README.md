# Modular eFPGA Chiplet for a Secure RISC-V SoC

## M.Tech VLSI Design Project

This project focuses on the design and integration of a modular
eFPGA chiplet controlled by a RISC-V-based System-on-Chip (SoC),
with a dedicated chiplet communication interface and a security
subsystem.

The project is divided into five technical workstreams, with
individual module ownership and shared system-level integration.

---

# 1. Overall System Architecture

The proposed system consists of the following subsystems:

1. RISC-V SoC and firmware
2. Chiplet interface and protocol adapter
3. Security subsystem
4. Modular eFPGA fabric
5. System integration, verification and physical design

### Overall Configuration Data Flow

    RISC-V Processor
           |
           v
    SoC Bus and Address Decoder
           |
           v
    Memory-Mapped Control Registers
           |
           v
    Chiplet Interface / FIFO Adapter
           |
           v
    Security Subsystem
           |
           v
    eFPGA Configuration Interface
           |
           v
    Modular eFPGA Fabric

The final architecture and signal-level connections will be
updated after all subsystem interfaces are finalized.

---

# 2. Five-Member Team Work Distribution

## MEMBER 1 — AMAN BHATI
### RISC-V SoC Design and Firmware Development

**Primary responsibility:** Design and development of the RISC-V
host subsystem that controls and communicates with the eFPGA chiplet.

**Modules and implementation tasks:**

1. PicoRV32 processor core integration.
2. RISC-V SoC top-level RTL.
3. Instruction and data memory implementation.
4. SoC memory interface and bus logic.
5. Address decoder and memory map.
6. Memory-mapped control and status registers.
7. eFPGA configuration control from the CPU side.
8. Firmware and machine-code program development.
9. CPU-side interface with the chiplet protocol adapter.
10. CPU reset, memory handshake and trap handling.

**Verification responsibilities:**

- CPU instruction execution.
- Instruction fetch and memory access.
- RAM read and write operations.
- Byte-enable verification.
- Control and status register read/write.
- Configuration data transfer.
- Invalid address and reset testing.
- CPU-side integration testbench.
- GTKWave waveform analysis.

**Expected deliverables:**

- RISC-V SoC RTL source files.
- Firmware and program files.
- Memory map documentation.
- SoC block diagram.
- Module-level testbenches.
- Simulation logs and VCD waveforms.
- Thesis chapter: RISC-V SoC Architecture and Implementation.

---

## MEMBER 2 — SECURITY SUBSYSTEM DESIGN

**Primary responsibility:** Design and verification of the complete
security subsystem used to protect eFPGA configuration.

**Modules and implementation tasks:**

1. Secure bitstream loader.
2. Bitstream authentication mechanism.
3. Integrity verification mechanism.
4. Security controller and control logic.
5. Key handling and security configuration, as applicable.
6. Security status and error reporting.
7. Additional security mechanisms assigned to this workstream.
8. Interface definition for communication with the chiplet adapter.
9. Secure configuration release and rejection control.

**Verification responsibilities:**

- Valid configuration acceptance.
- Invalid authentication rejection.
- Payload tampering detection.
- Authentication tag tampering detection.
- Configuration blocking on security failure.
- Reset and error-state verification.
- Security module testbenches.
- Waveform and simulation analysis.

**Expected deliverables:**

- Complete security RTL modules.
- Security subsystem block diagram.
- Security interface specification.
- Individual module testbenches.
- Positive and negative test scenarios.
- Simulation logs and waveform screenshots.
- Security limitations and threat analysis.
- Thesis chapter: Security Architecture and Implementation.

---

## MEMBER 3 — MODULAR eFPGA FABRIC DESIGN

**Primary responsibility:** Development of the configurable FPGA fabric
and its configuration architecture.

**Modules and implementation tasks:**

1. FABulous framework setup and project organization.
2. eFPGA fabric architecture.
3. Configurable Logic Blocks (CLBs).
4. Programmable routing and interconnect resources.
5. Configuration memory elements.
6. Configuration shift/control mechanism.
7. Fabric top-level wrapper.
8. Configuration interface with the security subsystem.
9. Fabric resource and architecture analysis.

**Verification responsibilities:**

- Fabric RTL compilation.
- Configuration loading tests.
- Logic functionality tests.
- Routing and interconnect verification.
- Configuration memory verification.
- Fabric-level testbenches.
- Simulation and build result analysis.

**Expected deliverables:**

- FABulous project files.
- Fabric RTL and generated source files.
- Fabric block diagram.
- Configuration architecture documentation.
- Fabric testbenches.
- Simulation and build evidence.
- Resource information where available.
- Thesis chapter: Modular eFPGA Fabric Architecture.

---

## MEMBER 4 — CHIPLET INTERFACE AND PROTOCOL ADAPTER

**Primary responsibility:** Design of the communication path between
the RISC-V SoC, security subsystem and eFPGA fabric.

**Modules and implementation tasks:**

1. SoC-to-chiplet interface architecture.
2. Request and response protocol.
3. Configuration data transfer interface.
4. FIFO and buffering architecture.
5. Valid-ready handshake implementation.
6. Control and status signal transfer.
7. Interface adapter between SoC and security subsystem.
8. Interface adaptation between security subsystem and fabric.
9. Clock and reset handling.
10. Busy, done and error response handling.

**Verification responsibilities:**

- FIFO read/write verification.
- Data ordering and integrity checks.
- Valid-ready handshake verification.
- Backpressure testing.
- Reset behavior.
- Data loss and overflow testing.
- Interface protocol testbench.
- Simulation waveform analysis.

**Expected deliverables:**

- Chiplet interface RTL.
- FIFO and protocol adapter RTL.
- Interface block diagram.
- Signal and protocol specification.
- Timing diagrams.
- Interface testbenches.
- Simulation logs and waveforms.
- Thesis chapter: Chiplet Interface Architecture.

---

## MEMBER 5 — SYSTEM INTEGRATION, VERIFICATION AND PHYSICAL DESIGN

**Primary responsibility:** Integration of all subsystem modules
and verification of the complete project.

**Modules and implementation tasks:**

1. Overall system integration planning.
2. Top-level system architecture and integration RTL.
3. Integration of RISC-V SoC, interface, security and fabric.
4. Subsystem port and signal compatibility checks.
5. Full-system testbench development.
6. Functional regression test development.
7. Yosys synthesis flow.
8. Logic resource and area estimation.
9. Timing analysis and critical path investigation.
10. OpenLane flow preparation and execution where supported.
11. Physical design result analysis.
12. Consolidation of final project documentation and thesis report.

**Verification responsibilities:**

- Complete system compilation.
- Subsystem integration testing.
- End-to-end configuration flow.
- Valid configuration scenario.
- Invalid configuration/security rejection scenario.
- Reset and error handling.
- Regression testing.
- Synthesis and timing report analysis.

**Expected deliverables:**

- Top-level integration RTL.
- Integration testbenches.
- System-level block diagrams.
- Regression logs and simulation waveforms.
- Yosys synthesis results.
- Area and timing reports.
- OpenLane configuration and results where applicable.
- Final thesis compilation and formatting.

---

# 3. Shared Responsibilities of All Members

Every member is responsible for:

1. Writing and maintaining their assigned RTL.
2. Understanding the complete operation of their modules.
3. Preparing module-level block diagrams.
4. Documenting all input and output signals.
5. Developing appropriate testbenches.
6. Running compilation and simulation.
7. Saving important waveform screenshots.
8. Maintaining simulation logs and test results.
9. Documenting design limitations.
10. Contributing technical content to the final thesis.

Each member must provide verified technical evidence for their
assigned subsystem.

Member 5 coordinates final report compilation, but every member
must prepare their own technical documentation and results.

---

# 4. Repository Structure

| Directory | Purpose |
|---|---|
| soc/ | RISC-V SoC RTL, memory, bus and control logic |
| interface/ | Chiplet interface, FIFO and protocol adapters |
| security/ | Secure loader and security RTL modules |
| fabric/ | FABulous eFPGA fabric and configuration resources |
| firmware/ | Firmware source and program images |
| tb/ | Testbenches |
| openlane/ | Physical design configuration |
| scripts/ | Simulation and build scripts |
| docs/architecture/ | Overall and subsystem architecture |
| docs/modules/ | Module descriptions and interface documentation |
| docs/verification/ | Test plans, logs and waveforms |
| docs/assets/diagrams/ | Architecture and block diagram sources |
| docs/assets/waveforms/ | Thesis-ready waveform screenshots |
| docs/thesis/ | Final thesis material |

---

# 5. Development and GitHub Contribution Rules

1. Each member works on an independent feature branch.
2. Direct commits to main are not allowed.
3. Use descriptive commit messages.
4. Every RTL module must have an appropriate testbench.
5. Run compilation and simulation before submitting changes.
6. Open a Pull Request for review before merging.
7. At least one teammate should review each Pull Request.
8. Do not commit temporary executables or unrelated build files.
9. Update documentation whenever an interface or architecture changes.

### Suggested Feature Branches

- feature/riscv-soc
- feature/security-subsystem
- feature/efpga-fabric
- feature/chiplet-interface
- feature/system-integration

---

# 6. Verification and Evidence Policy

For each subsystem, preserve:

- RTL source code.
- Testbench source code.
- Test-case descriptions.
- Compilation and simulation commands.
- Simulation pass/fail logs.
- VCD waveform files.
- GTKWave setup files.
- PNG waveform screenshots.
- Architecture diagrams.
- Verification summary.
- Known limitations.

Compilation success, module-level simulation, subsystem integration
and complete system verification must be reported separately.

---

# 7. Current Project Status

### RISC-V SoC

Initial RTL prototype implemented and simulated:

- PicoRV32 integration.
- 4 KB unified RAM.
- Initial eFPGA control and data registers.
- Firmware instruction execution.
- Control register write.
- Data register write with value 0x12345678.
- GTKWave observation of CPU transactions.

### Pending Work

- Complete RISC-V subsystem refinement.
- Chiplet interface integration.
- Complete security subsystem integration.
- eFPGA fabric integration.
- Full-system verification.
- Synthesis and timing analysis.
- Physical design evaluation.

Only implemented and verified features will be reported as completed.

---

# 8. Thesis Report Structure

The final thesis will include:

1. Introduction and Motivation
2. Literature Review
3. Problem Statement and Objectives
4. Proposed System Architecture
5. RISC-V SoC Design and Implementation
6. Chiplet Interface Design
7. Security Architecture and Implementation
8. Modular eFPGA Fabric Design
9. RTL Implementation and Verification
10. System Integration and Simulation Results
11. Synthesis and Physical Design Analysis
12. Conclusion and Future Scope
13. References
14. Appendices

Every member must contribute the technical content, diagrams,
verification evidence and results for their assigned subsystem.

---

# 9. Quick Start

Refer to docs/SETUP.md for environment setup and simulation instructions.
