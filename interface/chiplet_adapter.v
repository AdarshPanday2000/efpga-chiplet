`timescale 1ns/1ps
`default_nettype none

module chiplet_adapter #(
    parameter integer DEPTH_LOG2 = 3,
    parameter integer PKT_WORDS  = 4100
) (
    input  wire        clk,
    input  wire        resetn,

    input  wire        cfg_start,
    input  wire        cfg_valid,
    input  wire [31:0] cfg_data,
    output wire        cfg_ready,

    output wire        cfg_done,
    output wire        cfg_error,

    output wire        in_strobe,
    output wire [31:0] in_data,
    input  wire        sec_ready,

    input  wire        sec_busy,
    input  wire        sec_done,
    input  wire        sec_reject,
    input  wire        sec_reject_tag,
    input  wire        sec_reject_replay
);

    wire wr_ready;
    wire rd_valid;
    wire [DEPTH_LOG2:0] level;

    reg [15:0] accepted_words;
    reg err_q;

    wire packet_has_space = (accepted_words < PKT_WORDS);

    // Accept extra source words but discard them and flag the packet.
    // This avoids permanently stalling the CPU on an oversized packet.
    assign cfg_ready = resetn && !cfg_start &&
                       (!packet_has_space || wr_ready);

    wire fifo_wr_valid = cfg_valid && cfg_ready && packet_has_space;

    assign in_strobe = rd_valid && sec_ready;

    sync_fifo #(
        .W(32),
        .DEPTH_LOG2(DEPTH_LOG2)
    ) u_fifo (
        .clk(clk),
        .rst_n(resetn),
        .clear(cfg_start),

        .wr_valid(fifo_wr_valid),
        .wr_ready(wr_ready),
        .wr_data(cfg_data),

        .rd_valid(rd_valid),
        .rd_ready(sec_ready),
        .rd_data(in_data),

        .level(level)
    );

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            accepted_words <= 0;
            err_q <= 1'b0;
        end else if (cfg_start) begin
            accepted_words <= 0;
            err_q <= 1'b0;
        end else begin
            if (cfg_valid && cfg_ready) begin
                if (packet_has_space)
                    accepted_words <= accepted_words + 1'b1;
                else
                    err_q <= 1'b1;
            end
        end
    end

    assign cfg_done = sec_done;

    assign cfg_error = err_q |
                       sec_reject |
                       sec_reject_tag |
                       sec_reject_replay;

endmodule

`resetall
