# System Architecture

## Project
Modular e-FPGA Chiplet for a Secure RISC-V SoC

## 1. Overview

The proposed system integrates a RISC-V-based SoC with a modular
eFPGA chiplet through a dedicated interface and a security subsystem.

The RISC-V processor acts as the system controller. It executes firmware,
accesses memory-mapped control registers and initiates configuration
operations.

## 2. Major Subsystems

### 2.1 RISC-V SoC
- PicoRV32 processor core
- Instruction and data memory
- Memory transaction interface
- Address decoder
- Memory-mapped eFPGA control and status registers

### 2.2 Chiplet Interface
- Request and response handling
- Configuration data transfer
- Control and status communication
- Protocol adaptation between the SoC and security subsystem

### 2.3 Security Subsystem
The security subsystem is under development and integration.
Its final architecture will be documented after reviewing all
security RTL modules and their interfaces.

### 2.4 eFPGA Fabric
The fabric provides configurable logic resources and routing.
The final fabric architecture and configuration interface will be
documented after integration of the selected fabric implementation.

## 3. Configuration Data Path

RISC-V firmware
  -> SoC memory-mapped registers
  -> Chiplet interface
  -> Security subsystem
  -> eFPGA configuration interface
  -> eFPGA fabric

## 4. Current Implementation Boundary

The RISC-V CPU, RAM and initial eFPGA control registers have been
compiled and simulated independently.

The complete chiplet, security and fabric integration is pending.

## 5. Architecture Revision

This document is a working architecture specification.
Update it whenever module interfaces or system-level connections change.
