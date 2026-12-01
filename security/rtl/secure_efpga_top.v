`timescale 1ns / 1ps
`default_nettype none
module secure_efpga_top #(
    parameter integer WORDS = 4098,
    parameter [127:0] KEY   = 128'h0f0e0d0c0b0a09080706050403020100
) (
    input  wire        CLK,
    input  wire        resetn,
    input  wire        por_n,      // power-on reset: only this clears the stored version
    input  wire        in_strobe,
    input  wire [31:0] in_data,
    output wire [27:0] I_top,
    output wire [27:0] T_top,
    input  wire [27:0] O_top,
    output wire        busy,
    output wire        done,
    output wire        reject,
    output wire        reject_tag,
    output wire        reject_replay,
    output wire [2:0]  status,
    output wire        cfg_strobe_dbg
);
    wire [31:0] cfg_data, vc_version;
    wire        cfg_strobe, vc_check, vc_accept, vc_replay;
    wire [55:0] A_cfg, B_cfg;
    assign cfg_strobe_dbg = cfg_strobe;

    secure_loader #(.WORDS(WORDS), .KEY(KEY)) loader (
        .clk(CLK), .resetn(resetn), .in_strobe(in_strobe), .in_data(in_data),
        .cfg_data(cfg_data), .cfg_strobe(cfg_strobe),
        .vc_check(vc_check), .vc_version(vc_version),
        .vc_accept(vc_accept), .vc_replay(vc_replay),
        .busy(busy), .done(done), .reject(reject),
        .reject_tag(reject_tag), .reject_replay(reject_replay),
        .status(status)
    );

    version_check vcheck (
        .clk(CLK), .por_n(por_n), .check(vc_check), .version(vc_version),
        .accept(vc_accept), .replay(vc_replay)
    );

    eFPGA_top fabric (
        .I_top(I_top), .T_top(T_top), .O_top(O_top),
        .A_config_C(A_cfg), .B_config_C(B_cfg),
        .CLK(CLK), .resetn(resetn),
        .SelfWriteStrobe(cfg_strobe), .SelfWriteData(cfg_data),
        .Rx(1'b1), .ComActive(), .ReceiveLED(),
        .s_clk(1'b0), .s_data(1'b0)
    );
endmodule
`resetall
