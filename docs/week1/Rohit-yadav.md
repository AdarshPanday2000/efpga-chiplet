# Week 1 - Rohit Yadav (Member 4, Chiplet Interface)

## Environment
- OS: Ubuntu 26.04 (resolute)
- Python: 3.14
- FABulous: 2.3.1

## Commands run
- sudo apt install iverilog gtkwave verilator yosys ghdl python3-tk
- python3 -m venv ~/fab-env && pip install FABulous-FPGA
- FABulous install oss-cad-suite
- make fabric-demo
- FABulous start
- run_FABulous_fabric
- run_FABulous_bitstream user_design/sequential_16bit_en.v

## Result
- run_FABulous_fabric: completed ("FABulous fabric flow complete")
- run_FABulous_bitstream: (to be filled)

## Problems and fixes
- ModuleNotFoundError: No module named 'tkinter'
  Fix: sudo apt install python3-tk
- dpkg was interrupted
  Fix: sudo dpkg --configure -a
- Warnings: sta, klayout, openroad not found (only needed for physical design)
