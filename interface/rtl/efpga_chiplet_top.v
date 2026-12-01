`timescale 1ns/1ps

// Complete synchronous eFPGA chiplet subsystem.
// RISC-V SoC -> Configuration Adapter -> 2x2 eFPGA Fabric

module efpga_chiplet_top #(
    parameter integer MEM_WORDS = 1024,
    parameter INIT_FILE = "soc/programs/efpga_test.hex"
) (
    input  wire        clk,
    input  wire        resetn,

    input  wire [11:0] ext_inputs,
    output wire [3:0]  tile_outputs,

    output wire        trap,
    output wire        cfg_done,
    output wire        cfg_error
);

    wire        cfg_start;
    wire [31:0] cfg_data;
    wire        cfg_valid;

    wire        fabric_cfg_we;
    wire [1:0]  fabric_cfg_tile;
    wire [23:0] fabric_cfg_data;

    // RISC-V SoC
    riscv_soc_top #(
        .MEM_WORDS(MEM_WORDS),
        .INIT_FILE(INIT_FILE)
    ) u_soc (
        .clk(clk),
        .resetn(resetn),
        .cfg_done(cfg_done),
        .cfg_error(cfg_error),
        .cfg_start(cfg_start),
        .cfg_data(cfg_data),
        .cfg_valid(cfg_valid),
        .trap(trap)
    );

    // SoC-to-Fabric Protocol Adapter
    soc_fabric_adapter u_adapter (
        .clk(clk),
        .rst(~resetn),
        .cfg_start(cfg_start),
        .cfg_data(cfg_data),
        .cfg_valid(cfg_valid),
        .cfg_done(cfg_done),
        .cfg_error(cfg_error),
        .fabric_cfg_we(fabric_cfg_we),
        .fabric_cfg_tile(fabric_cfg_tile),
        .fabric_cfg_data(fabric_cfg_data)
    );

    // 2x2 eFPGA Fabric
    multi_tile_fabric u_fabric (
        .clk(clk),
        .rst(~resetn),
        .cfg_we(fabric_cfg_we),
        .cfg_tile(fabric_cfg_tile),
        .cfg_data(fabric_cfg_data),
        .ext_inputs(ext_inputs),
        .tile_outputs(tile_outputs)
    );

endmodule
