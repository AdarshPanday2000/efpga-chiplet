# Environment setup (Ubuntu / WSL Ubuntu)

## 1. System packages
    sudo apt update
    sudo apt install -y git make python3-tk iverilog gtkwave curl

## 2. Install uv and FABulous
    curl -LsSf https://astral.sh/uv/install.sh | sh
    source ~/.bashrc
    uv tool install fabulous-fpga
    FABulous --help

FABulous needs Python 3.12 or newer; uv can fetch it automatically.

## 3. Install the CAD tools (Yosys + nextpnr)
    FABulous install oss-cad-suite
(If not recognized, check `FABulous --help`; older versions use install-oss-cad-suite.)

## 4. Run the demo
    FABulous create-project demo
    cd demo
    FABulous start
    # inside the shell:
    #   run_FABulous_fabric
    #   run_FABulous_bitstream user_design/sequential_16bit_en.v
    #   exit

## 5. Record your result
Write what you saw in docs/week1/<your-name>.md
