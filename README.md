# Modular eFPGA Chiplet for a Secure RISC-V SoC

M.Tech VLSI project. Open-source flow: FABulous (eFPGA) + RISC-V host +
secure bitstream loading.

## Architecture
1. RISC-V host SoC (core + RAM + UART + bootloader)
2. eFPGA chiplet (FABulous-generated fabric)
3. Die-to-die interface between host and eFPGA
4. Security layer (bitstream authentication, secure boot)

## Repo layout
| Folder | Contents |
|---|---|
| fabric/ | FABulous project and generated fabric RTL |
| soc/ | RISC-V core, bus, memory |
| interface/ | chiplet link wrappers |
| security/ | crypto cores, secure-boot logic |
| firmware/ | C code, linker script |
| tb/ | testbenches |
| openlane/ | OpenLane configs |
| scripts/ | helper scripts |
| docs/ | diagrams, notes, report |

## Quick start
See docs/SETUP.md.

## Team
| Member | Area |
|---|---|
| A (lead) | integration, fabric |
| B | RISC-V host + firmware |
| C | chiplet interface + testbenches |
| D | security |
| E | physical design + report |
