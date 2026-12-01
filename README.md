# Modular eFPGA Chiplet for a Secure RISC-V SoC

## FPGA Design Project

This project focuses on the design and integration of a modular eFPGA chiplet controlled by a RISC-V-based System-on-Chip (SoC), with a dedicated chiplet communication interface and a security subsystem.

The project work is divided into five technical workstreams.

---

# Member 1 — RISC-V SoC and Firmware

## Tasks and Responsibilities

1. **RISC-V Processor Integration**
   - Integrate the PicoRV32 RISC-V processor into the SoC.
   - Configure processor interfaces and required signals.
   - Establish communication between the processor and SoC components.

2. **Memory Subsystem**
   - Design and integrate instruction and data memory.
   - Implement memory read and write operations.
   - Define the memory address map.

3. **SoC Bus and Address Decoder**
   - Design the SoC bus interface.
   - Implement address decoding for memory and memory-mapped peripherals.
   - Handle read and write transactions.

4. **Memory-Mapped Control and Status Registers**
   - Design control, data and status registers for eFPGA configuration.
   - Implement configuration start and data-valid control signals.
   - Provide processor access to configuration registers.

5. **Firmware Development**
   - Develop firmware programs to test the RISC-V SoC.
   - Generate instruction memory files.
   - Write programs to access and control eFPGA configuration registers.

6. **CPU-Side Chiplet Interface Integration**
   - Connect the RISC-V SoC to the chiplet interface.
   - Support transfer of configuration commands and data.
   - Coordinate with interface and security subsystem members.

7. **Verification and Simulation**
   - Develop Verilog testbenches for the RISC-V SoC.
   - Verify instruction fetching, memory access and register operations.
   - Run simulations using Icarus Verilog.
   - Analyze waveforms using GTKWave.
   - Record test results and debugging observations.

## Deliverables

- RISC-V SoC top-level RTL.
- PicoRV32 processor integration.
- Instruction and data memory modules.
- SoC bus and address decoder.
- eFPGA control and status register module.
- Firmware source files and memory initialization files.
- Verilog testbenches.
- Simulation logs and verification results.
- VCD waveform files and GTKWave screenshots.
- RISC-V SoC architecture and implementation documentation.

---

# Member 2 — Security Subsystem

## Tasks and Responsibilities

1. **Secure Configuration Loader**
   - Design and implement the secure configuration loader.
   - Receive configuration data from the SoC-side interface.
   - Buffer configuration data before releasing it to the eFPGA fabric.

2. **Configuration Authentication and Integrity**
   - Implement authentication and integrity verification of the configuration bitstream.
   - Integrate the selected cryptographic authentication mechanism.
   - Compare the received authentication tag with the locally calculated tag.

3. **Security Controller**
   - Control the configuration authentication process.
   - Generate authentication success and failure status signals.
   - Prevent unauthenticated configuration data from reaching the fabric.

4. **Key and Status Management**
   - Implement key handling required by the authentication mechanism.
   - Maintain security status and error indications.
   - Coordinate security control signals with the chiplet interface.

5. **Security Verification**
   - Develop testbenches for the secure loader.
   - Verify successful authentication and rejection of invalid data.
   - Test modified, corrupted and incorrect authentication tags.
   - Record security verification results.

## Deliverables

- Secure loader RTL.
- Authentication and integrity verification modules.
- Security controller and status logic.
- Key handling implementation.
- Security testbenches.
- Positive and negative authentication test results.
- Simulation logs and waveform screenshots.
- Security subsystem architecture and implementation documentation.

---

# Member 3 — Modular eFPGA Fabric Design

## Tasks and Responsibilities

1. **FABulous Framework Setup**
   - Set up and configure the FABulous eFPGA framework.
   - Organize the fabric design project and required configuration files.

2. **eFPGA Fabric Architecture**
   - Study and define the modular eFPGA fabric architecture.
   - Identify configurable logic blocks and routing resources.
   - Understand the fabric configuration mechanism.

3. **Configurable Logic Blocks**
   - Generate or integrate configurable logic blocks using FABulous.
   - Understand LUT-based logic implementation.
   - Verify basic configurable logic functionality.

4. **Routing and Interconnect**
   - Work on programmable routing resources.
   - Integrate connections between configurable logic blocks.
   - Verify signal connectivity within the fabric.

5. **Configuration Interface**
   - Identify fabric configuration input and control requirements.
   - Define configuration data, clock, reset and control signals.
   - Coordinate the interface with the security and chiplet interface members.

6. **Fabric Verification**
   - Develop testbenches for fabric functionality.
   - Verify basic logic operations and configuration behavior.
   - Record simulation results and observations.

## Deliverables

- FABulous project setup and configuration files.
- Generated eFPGA fabric RTL.
- Configurable logic block implementation.
- Routing and interconnect implementation.
- Fabric wrapper and configuration interface.
- Fabric testbenches.
- Simulation logs and waveform screenshots.
- eFPGA fabric architecture and implementation documentation.

---

# Member 4 — Chiplet Interface and Protocol Adapter

## Tasks and Responsibilities

1. **SoC-to-Chiplet Communication**
   - Design the communication interface between the RISC-V SoC and eFPGA chiplet.
   - Define request and response signals.
   - Establish the data transfer protocol.

2. **Protocol Adapter**
   - Implement the protocol adapter between the SoC and chiplet subsystems.
   - Handle control, configuration data and status transfers.
   - Ensure compatibility between subsystem interfaces.

3. **Handshake Mechanism**
   - Implement valid-ready handshake signals.
   - Handle transfer acceptance and completion.
   - Manage backpressure and data flow control.

4. **FIFO and Buffering**
   - Implement buffering or FIFO logic where required.
   - Handle data transfer between subsystems operating with different timing requirements.
   - Prevent data loss during transfers.

5. **Subsystem Connectivity**
   - Connect the SoC-side interface with the security subsystem.
   - Connect the security subsystem output with the eFPGA fabric configuration interface.
   - Coordinate signal definitions with all relevant members.

6. **Interface Verification**
   - Develop testbenches for request, response and data transfer.
   - Verify handshake behavior and buffering.
   - Test reset, invalid transactions and boundary conditions.
   - Record simulation results.

## Deliverables

- Chiplet interface RTL.
- Protocol adapter RTL.
- Request-response and handshake logic.
- FIFO or buffering modules, where required.
- Interface signal and protocol documentation.
- Interface testbenches.
- Simulation logs and waveform screenshots.
- Chiplet interface architecture and implementation documentation.

---

# Member 5 — System Integration, Verification and Physical Design

## Tasks and Responsibilities

1. **Top-Level System Integration**
   - Integrate the RISC-V SoC, chiplet interface, security subsystem and eFPGA fabric.
   - Develop the complete system top-level module.
   - Resolve subsystem connectivity and compatibility issues.

2. **Interface and Signal Validation**
   - Verify module ports, signal widths and control connections.
   - Check clock and reset connectivity.
   - Validate data flow across subsystem boundaries.

3. **System-Level Verification**
   - Develop complete system-level testbenches.
   - Verify configuration data flow from the RISC-V SoC to the eFPGA fabric.
   - Verify successful and unsuccessful security authentication cases.
   - Run integrated simulations and regression tests.

4. **Synthesis and Resource Analysis**
   - Perform RTL synthesis using Yosys.
   - Analyze logic utilization and hardware resource requirements.
   - Collect cell counts and area estimates where supported.

5. **Timing and Physical Design Analysis**
   - Perform timing analysis using available synthesis and physical design tools.
   - Explore the OpenLane flow where the design and supported technology permit.
   - Record timing, area and implementation limitations.

6. **Final System Evaluation**
   - Consolidate subsystem verification results.
   - Identify integration issues and design limitations.
   - Prepare system-level architecture and evaluation documentation.

## Deliverables

- Integrated system top-level RTL.
- System-level testbenches.
- Integration and regression test results.
- Simulation logs and waveform screenshots.
- Yosys synthesis reports.
- Area and resource utilization reports.
- Timing analysis reports.
- OpenLane results, where supported.
- System integration and evaluation documentation.
