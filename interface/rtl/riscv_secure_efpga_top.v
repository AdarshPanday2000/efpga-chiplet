`timescale 1ns/1ps
`default_nettype none

module riscv_secure_efpga_top #(
    parameter integer MEM_WORDS = 1024,
    parameter INIT_FILE = "soc/programs/efpga_test.hex",
    parameter integer FIFO_DEPTH_LOG2 = 3,
    parameter integer PACKET_WORDS = 8,
    parameter [127:0] KEY = 128'h0f0e0d0c0b0a09080706050403020100
) (
    input wire clk,
    input wire resetn,
    input wire por_n,
    input wire [11:0] ext_inputs,
    output wire [3:0] tile_outputs,
    output wire trap,
    output wire cfg_done,
    output wire cfg_error,
    output wire secure_busy,
    output wire secure_reject,
    output wire [2:0] secure_status
);
    wire cfg_start;
    wire [31:0] cfg_data;
    wire cfg_valid, cfg_ready;

    wire in_strobe;
    wire [31:0] in_data;
    wire sec_ready, sec_done;
    wire sec_busy, sec_reject;
    wire sec_reject_tag, sec_reject_replay, sec_reject_format;
    wire [2:0] sec_status;
    wire cfg_strobe_dbg;

    riscv_soc_top #(
        .MEM_WORDS(MEM_WORDS),
        .INIT_FILE(INIT_FILE)
    ) u_soc (
        .clk(clk),
        .resetn(resetn),
        .cfg_done(cfg_done),
        .cfg_error(cfg_error),
        .cfg_ready(cfg_ready),
        .cfg_start(cfg_start),
        .cfg_data(cfg_data),
        .cfg_valid(cfg_valid),
        .trap(trap)
    );

    chiplet_adapter #(
        .DEPTH_LOG2(FIFO_DEPTH_LOG2),
        .PKT_WORDS(PACKET_WORDS)
    ) u_adapter (
        .clk(clk),
        .resetn(resetn),
        .cfg_start(cfg_start),
        .cfg_valid(cfg_valid),
        .cfg_data(cfg_data),
        .cfg_ready(cfg_ready),
        .cfg_done(cfg_done),
        .cfg_error(cfg_error),
        .in_strobe(in_strobe),
        .in_data(in_data),
        .sec_ready(sec_ready),
        .sec_busy(sec_busy),
        .sec_done(sec_done),
        .sec_reject(sec_reject),
        .sec_reject_tag(sec_reject_tag),
        .sec_reject_replay(sec_reject_replay)
    );

    secure_efpga_top #(
        .WORDS(6),
        .KEY(KEY)
    ) u_secure (
        .CLK(clk),
        .resetn(resetn),
        .por_n(por_n),
        .packet_start(cfg_start),
        .in_strobe(in_strobe),
        .in_data(in_data),
        .in_ready(sec_ready),
        .ext_inputs(ext_inputs),
        .tile_outputs(tile_outputs),
        .busy(sec_busy),
        .done(sec_done),
        .reject(sec_reject),
        .reject_tag(sec_reject_tag),
        .reject_replay(sec_reject_replay),
        .reject_format(sec_reject_format),
        .status(sec_status),
        .cfg_strobe_dbg(cfg_strobe_dbg)
    );

    assign secure_busy = sec_busy;
    assign secure_reject = sec_reject;
    assign secure_status = sec_status;
endmodule

`resetall
