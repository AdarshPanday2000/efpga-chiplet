`timescale 1ns/1ps
`default_nettype none

module secure_efpga_top #(
    parameter integer WORDS = 6,
    parameter [127:0] KEY = 128'h0f0e0d0c0b0a09080706050403020100
) (
    input  wire        CLK,
    input  wire        resetn,
    input  wire        por_n,

    input  wire        packet_start,
    input  wire        in_strobe,
    input  wire [31:0] in_data,
    output wire        in_ready,

    input  wire [11:0] ext_inputs,
    output wire [3:0]  tile_outputs,

    output wire        busy,
    output wire        done,
    output wire        reject,
    output wire        reject_tag,
    output wire        reject_replay,
    output wire        reject_format,
    output wire [2:0]  status,
    output wire        cfg_strobe_dbg
);

    wire [31:0] cfg_data;
    wire [31:0] vc_version;
    wire cfg_strobe;
    wire vc_check, vc_accept, vc_replay;
    wire vc_commit, vc_cancel;
    wire [31:0] last_version;
    wire candidate_valid;

    assign cfg_strobe_dbg = cfg_strobe;

    secure_loader #(
        .WORDS(WORDS),
        .KEY(KEY),
        .STRICT_TILE_FORMAT(1)
    ) loader (
        .clk(CLK),
        .resetn(resetn),
        .packet_start(packet_start),
        .in_strobe(in_strobe),
        .in_data(in_data),
        .in_ready(in_ready),
        .cfg_data(cfg_data),
        .cfg_strobe(cfg_strobe),
        .vc_check(vc_check),
        .vc_commit(vc_commit),
        .vc_cancel(vc_cancel),
        .vc_version(vc_version),
        .vc_accept(vc_accept),
        .vc_replay(vc_replay),
        .busy(busy),
        .done(done),
        .reject(reject),
        .reject_tag(reject_tag),
        .reject_replay(reject_replay),
        .reject_format(reject_format),
        .status(status)
    );

    version_check vcheck (
        .clk(CLK),
        .por_n(por_n),
        .resetn(resetn),
        .check(vc_check),
        .version(vc_version),
        .commit(vc_commit),
        .cancel(vc_cancel),
        .accept(vc_accept),
        .replay(vc_replay),
        .last_version(last_version),
        .candidate_valid(candidate_valid)
    );

    multi_tile_fabric fabric (
        .clk(CLK),
        .rst(~resetn),
        .cfg_we(cfg_strobe),
        .cfg_tile(cfg_data[25:24]),
        .cfg_data(cfg_data[23:0]),
        .ext_inputs(ext_inputs),
        .tile_outputs(tile_outputs)
    );

endmodule

`resetall
